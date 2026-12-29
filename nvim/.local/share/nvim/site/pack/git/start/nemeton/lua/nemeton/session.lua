-- One merge request at a time, and everything hanging off it.
--
-- "Reviewing MR 42" is a mode the editor is in, not a property of any
-- one buffer: the branch is checked out, the threads are fetched once,
-- and every file you open from then on is drawn against them. That mode
-- is this module.

local config = require("nemeton.config")
local detail = require("nemeton.detail")
local glab = require("nemeton.glab")
local log = require("nemeton.log")
local marks = require("nemeton.marks")
local threads = require("nemeton.threads")

local M = {}

-- nil when no merge request is open.
M.current = nil

local root_cache = nil

--- The repository root, resolved once per editor session.
---
--- Synchronous, alone in this file: it is a `rev-parse` on a local
--- directory, it is needed before any of the asynchronous calls can be
--- made at all, and threading a callback through every entry point to
--- save a millisecond buys nothing.
function M.root()
  if root_cache then
    return root_cache
  end
  local cwd = vim.fn.getcwd()
  local done = log.exec({ "git", "rev-parse", "--show-toplevel" }, { cwd = cwd })
  local out = vim
    .system({ "git", "rev-parse", "--show-toplevel" }, { text = true, cwd = cwd })
    :wait()
  done(out.code, out.stderr)
  local root = out.code == 0 and vim.trim(out.stdout or "") or ""
  root_cache = root ~= "" and root or nil
  return root_cache
end

--- Which forge to ask for what is yours rather than a project's --
--- the to-do list, the merge requests you are in: the repository's, when the editor is in one the
--- forge knows as a project, and `glab.home_host` otherwise.
--- `cb(where, project)`, or `cb(nil)` with neither.
function M.locate(cb)
  local function backup()
    glab.home_host(function(host)
      cb(host and { host = host } or nil)
    end)
  end
  local root = M.root()
  if not root then
    backup()
    return
  end
  -- Asked once a repository and kept, so this is a round trip on the
  -- first keypress only.
  glab.project_path(root, function(path)
    if path then
      cb({ root = root }, path)
    else
      backup()
    end
  end)
end

--- `notify(msg, level)`, "nemeton: " in front (common.notify).
local notify = require("common.notify").new("nemeton")

M.notify = notify

-- What the message line is currently saying this plugin is doing, so
-- that a call finishing does not wipe a line a later one has since put
-- there.
local working = nil

--- Says what is being waited for, and hands back the function that
--- takes it away again.
---
--- Not `vim.notify`. A notification is a thing that *happened*: it
--- stacks, it is a line of history, and half the plugins that replace
--- it keep what they are given on the screen for several seconds after
--- the thing it was about is over. This is a sentence that is true
--- while a subprocess runs and false afterwards, which is what the
--- message line is for.
---
--- Only for the places with no window to say it in themselves. The
--- queue writes "fetching opened merge requests…" into its own buffer,
--- and the pane and the floats do the same, because a window that is
--- up and empty is a window that has to explain itself. A prompt and a
--- checkout have nowhere to put that.
function M.working(said)
  working = said
  vim.api.nvim_echo({ { "nemeton: " .. said, "NemetonMeta" } }, false, {})
  return function()
    if working == said then
      working = nil
      vim.api.nvim_echo({ { "" } }, false, {})
    end
  end
end

--- The branch HEAD is on, or nil on a detached one.
---
--- Read out of `.git` rather than asked of git: see `seen.head`.
function M.branch()
  local root = M.root()
  return root and require("nemeton.seen").head(root)
end

--- A buffer's path as GitLab names it: relative to the repository root,
--- forward slashes, no leading `./`. Returns nil for anything that is
--- not a file in this repository -- terminals, help, the MR list itself.
function M.relpath(bufnr)
  local root = M.root()
  if not root then
    return nil
  end
  local name = vim.api.nvim_buf_get_name(bufnr)
  if name == "" or vim.bo[bufnr].buftype ~= "" then
    return nil
  end
  local full = vim.fn.fnamemodify(name, ":p")
  local prefix = root:gsub("/*$", "") .. "/"
  if full:sub(1, #prefix) ~= prefix then
    return nil
  end
  return full:sub(#prefix + 1)
end

--- Whether `bufnr` shows a file this merge request changes or has a
--- conversation on, either side of it. False with no review open.
function M.in_review(bufnr)
  local mr = M.current
  if not mr then
    return false
  end
  local path = M.relpath(bufnr)
  if not path then
    local old = M.old_side(bufnr)
    path = old and old.path
  end
  if not path then
    return false
  end
  return (mr.lines and mr.lines[path] ~= nil) or (mr.by_file and mr.by_file[path] ~= nil) or false
end

-- One git command in the checkout, waited for: what it wrote, or nil and
-- what it said instead. Only for what a keypress asks and is a few
-- milliseconds, like the `git rev-parse` of `M.caught_up`.
local function git_now(root, args)
  local cmd = vim.list_extend({ "git" }, args)
  local done = log.exec(cmd, { cwd = root })
  local res = vim.system(cmd, { text = true, cwd = root }):wait()
  done(res.code, res.stderr)
  if res.code ~= 0 then
    return nil, vim.trim(res.stderr or "")
  end
  return res.stdout or ""
end

--- What of a revision rows `first`-`last` of `bufnr` show, as whoever
--- drew the buffer told common.nvim's `source`: uatis does, of its copy
--- of a file at a commit and of its old side. Nil for a buffer nobody
--- claims, and for one showing the working tree or another repository.
---
---   `path`           the file, as the repository names it there
---   `sha`            the commit it is at, whole
---   `change`         on the old side of what one commit did, that commit
---   `first`, `last`  the lines of the file; nil where the rows are
---                    padding
function M.revision(bufnr, first, last)
  local ok, source = pcall(require, "common.source")
  local info = ok and source.of(bufnr, first, last or first)
  local root = M.root()
  if not (info and info.rev and info.root and info.path and root) then
    return nil
  end
  if vim.uv.fs_realpath(info.root) ~= vim.uv.fs_realpath(root) then
    return nil
  end
  local under = vim.fs.normalize(info.root):gsub("/*$", "") .. "/"
  if info.path:sub(1, #under) ~= under then
    return nil
  end
  -- Abbreviated, as often as not, and a position names a commit whole.
  local sha = info.rev
  if #sha ~= 40 then
    sha = vim.trim(git_now(root, { "rev-parse", "--verify", "--quiet", sha .. "^{commit}" }) or "")
    if sha == "" then
      return nil
    end
  end
  return {
    path = info.path:sub(#under + 1),
    sha = sha,
    change = info.change,
    first = info.first,
    last = info.last,
  }
end

--- What a comment on `path` as commit `sha` left it is anchored with:
--- the refs of that commit's own diff, which is measured from its
--- parent, and the line map of the file in it. `path` is the name on
--- `side`, "old" or "new". Nil and a sentence where there is nothing to
--- anchor to: a commit that is not one of the merge request's, or a file
--- it does not change.
---
--- Out of the checkout rather than off the forge: the commit is one of
--- the branch's, and the branch is checked out. The diff is asked for as
--- GitLab takes it, whatever the reader's git config says, since the
--- line codes are counted out of it.
function M.commit_diff(sha, path, side)
  local mr = M.current
  local short = sha:sub(1, 8)
  local refs = mr.diff_refs or {}
  local listed, err =
    git_now(mr.root, { "rev-list", "--parents", ("%s..%s"):format(refs.base_sha, refs.head_sha) })
  if not listed then
    return nil, ("could not read the commits of !%d: %s"):format(mr.iid, err)
  end
  local parent = ("\n" .. listed):match("\n" .. sha .. " (%x+)")
  if not parent then
    return nil, ("%s is not a commit of !%d"):format(short, mr.iid)
  end

  local diff = { "diff", "--no-color", "--no-ext-diff", "--no-textconv", "-M" }
  local function ask(...)
    return git_now(mr.root, vim.list_extend(vim.list_slice(diff), { ... }))
  end
  -- The names first: a file the commit renamed has two, and asked for by
  -- one of them git answers with a file added or a file deleted.
  local fields = vim.split(ask("--name-status", "-z", parent, sha) or "", "\0", { plain = true })
  local i, old_path, new_path = 1, nil, nil
  while fields[i] and fields[i] ~= "" and not old_path do
    local renamed = fields[i]:match("^[RC]") ~= nil
    local was, now = fields[i + 1], fields[renamed and i + 2 or i + 1]
    if path == (side == "old" and was or now) then
      old_path, new_path = was, now
    end
    i = i + (renamed and 3 or 2)
  end
  local text = old_path
    and ask("-U3", "--diff-algorithm=default", parent, sha, "--", old_path, new_path)
  local map = text
    and threads.line_map({ { old_path = old_path, new_path = new_path, diff = text } })
  if not (map and map[new_path]) then
    return nil, ("%s does not change the text of %s"):format(short, path)
  end
  return { base_sha = parent, start_sha = parent, head_sha = sha }, map
end

--- The old revision of a file, as some buffer that is showing one.
---
--- A line the change deleted is in no buffer of the branch -- that is
--- what "deleted" means -- so the only way to say anything about one is
--- from a buffer holding the file as it was. This plugin does not draw
--- that buffer: reviewing in the file you are editing is its whole
--- shape, and a second rendering of the same file is the thing it exists
--- not to be. What it does instead is take one from whoever drew it.
---
--- Four ways of knowing, in the order they are believed:
---
---   `comments.old_side`   your own function, asked with the buffer
---   `b:nemeton_old`       `{ path = ..., sha = ... }` on the buffer
---   common.nvim's source  what the plugin that drew it told `M.revision`
---   the buffer's name     a 40-character sha in it, and a path after
---
--- The last is what makes fugitive, diffview and gitsigns work with no
--- configuration at all: all three name such a buffer `<scheme>://…/
--- <sha>/<path>`, and reading a name is a convention rather than a list
--- of plugins. It is also a guess, so it is taken only when the sha is
--- one this merge request is measured against -- otherwise an ordinary
--- file living under a directory named like a sha would be read as a
--- revision of something.
---
--- The others are told, not guessed, and are handed back whatever
--- they said: a caller that gets a revision this review knows nothing
--- about should say so rather than quietly do nothing.
function M.old_side(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local ask = config.comments.old_side
  local told = (type(ask) == "function" and ask(bufnr)) or vim.b[bufnr].nemeton_old
  if type(told) == "table" and told.path and told.sha then
    return {
      path = told.path,
      sha = told.sha,
      line = type(told.line) == "function" and told.line or nil,
    }
  end
  local shown = M.revision(bufnr, 1)
  if shown then
    return {
      path = shown.path,
      sha = shown.sha,
      line = function(row)
        return (M.revision(bufnr, row) or {}).first
      end,
    }
  end
  local name = vim.api.nvim_buf_get_name(bufnr)
  local at = 1
  while true do
    local from, to = name:find("%x+", at)
    if not from then
      return nil
    end
    at = to + 1
    local sha = name:sub(from, to)
    if #sha == 40 and M.against(sha) then
      local path = name:sub(to + 1):gsub("^[/:]+", "")
      if path ~= "" then
        return { path = path, sha = sha }
      end
    end
  end
end

--- Whether `sha` is the revision this merge request is measured
--- against.
---
--- Both of them, because GitLab has two: `base_sha` is where the
--- branches parted and `start_sha` is where the target branch was when
--- the diff was taken. They are the same commit on a merge request
--- nobody has rebased, and either is a fair thing for a diff view to
--- have compared against.
---
--- What it is for: a buffer showing a file at some *other* revision --
--- one commit's parent, a stash, a tag -- would build a position
--- against a diff GitLab has never seen, and a comment anchored to one
--- of those either bounces or lands somewhere nobody meant.
function M.against(sha)
  local refs = M.current and M.current.diff_refs
  if not (refs and sha) then
    return false
  end
  return sha == refs.base_sha or sha == refs.start_sha
end

--- The line -> threads table for a buffer, or nil if there is nothing
--- for it: no session, or no thread in this file.
function M.by_line(bufnr)
  if not M.current or M.current.mode == "off" then
    return nil
  end
  local path = M.relpath(bufnr)
  return path and M.current.by_file[path] or nil
end

function M.redraw(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end
  local by_line = M.by_line(bufnr)
  if not by_line then
    marks.clear(bufnr)
    return
  end
  -- The buffer is drawn the same way expanded or not: one marker per
  -- line, and the words next door in the pane. Expanding is where the
  -- conversation is read, not what the code looks like.
  marks.render(bufnr, by_line, {
    show_resolved = require("nemeton.config").comments.show_resolved,
    row = M.placer(bufnr, M.relpath(bufnr)),
  })
end

function M.redraw_all()
  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(bufnr) then
      M.redraw(bufnr)
    end
  end
  -- The pane is drawn from the same threads and goes stale for the same
  -- reasons -- a refresh, a resize, a marker moved by an edit -- so it
  -- is redrawn wherever the buffers are. It does nothing when it is not
  -- open, which is most of the time.
  require("nemeton.pane").redraw()
end

--- Re-reads the discussions and redraws. Called after posting anything,
--- because the forge is the source of truth and a locally invented note
--- is a note with no id to reply to.
--- The gutter's index, rebuilt out of what has been fetched and what
--- is on its way.
---
--- Its own function because two callers need it: the refresh, which has
--- just replaced every table under it, and `M.sending`, which has put
--- one more comment into them between refreshes.
local function index(mr)
  threads.attach_sending(mr.inline, mr.overview, mr.sending)
  local all = vim.list_extend(vim.list_slice(mr.inline or {}), mr.drafts or {})
  -- The threads on lines the change took away, put where the branch
  -- has a row for them -- once the diff has said where that is, which
  -- is the third caller: the map lands on its own round trip.
  threads.place(all, mr.lines)
  mr.by_file = threads.index(all)
end

--- Puts what `gather` brought in together: the drafts, reactions and
--- pushes onto the threads, and the threads into the index the
--- buffers are drawn from.
local function settle(mr)
  -- The unsent replies go back into the threads they answer before
  -- anything is drawn from them; the threads themselves are rebuilt
  -- from the forge on every refresh, so this cannot double up.
  threads.attach_drafts(mr.inline, mr.draft_replies)
  threads.attach_drafts(mr.overview, mr.draft_replies)
  -- ...and the reactions onto the notes they were given to. After the
  -- drafts, for the same reason they are after the threads: what is
  -- unsent has never been reacted to, and has no id on the forge to
  -- have been reacted to by.
  threads.attach_reactions(mr.inline, mr.reactions, mr.me)
  threads.attach_reactions(mr.overview, mr.reactions, mr.me)
  -- ...and the push each was written on, which the note's own
  -- position stopped saying the first time the branch moved.
  threads.attach_commits(mr.inline, mr.versions)
  -- ...and whatever is still in flight, which the refresh that
  -- carries it home is the one to take away: a comment that vanished
  -- for the length of a round trip and then came back is a comment
  -- that flickered.
  mr.sending = vim.tbl_filter(function(one)
    return not one.landed
  end, mr.sending or {})
  mr.fetched = true
  index(mr)
end

--- The discussions, onto `mr`: what `gather` does with the forge's
--- answer and `M.open` with the one kept on disk (`snapshot.lua`), so
--- that both are the same review.
local function take_discussions(mr, data)
  local parsed = threads.parse(data)
  mr.overview = parsed.overview
  mr.inline = parsed.inline
  if mr.raw then
    mr.raw.discussions = data
  end
end

--- ...and the drafts.
local function take_drafts(mr, data)
  data = type(data) == "table" and data or {}
  local parsed = threads.parse_drafts(data)
  mr.drafts = parsed.inline
  mr.draft_overview = parsed.overview
  mr.draft_replies = parsed.replies
  if mr.raw then
    mr.raw.draft_notes = data
  end
end

--- Asks the forge for everything a review is drawn from, onto `mr`,
--- and `cb(ok)` once all of it is in. Draws nothing and does not need
--- `mr` to be the open review yet: `M.open` sends it out while the
--- branch is still being checked out.
local function gather(mr, cb)
  -- All at once. The drafts are a second round trip and a refresh runs
  -- after everything that posts anything, so they go out together and
  -- the buffers are redrawn once, when all four are in.
  local pending, ok = 4, true
  local function done()
    pending = pending - 1
    if pending == 0 then
      cb(ok)
    end
  end

  glab.discussions(mr.root, mr.iid, function(data, err)
    if not data then
      notify("could not fetch discussions: " .. tostring(err), vim.log.levels.ERROR)
      ok = false
    else
      take_discussions(mr, data)
    end
    done()
  end)

  -- ...and the reactions, the approvals and whose token this is, in
  -- one call for the whole review. Quietly, and for a softer reason
  -- than the drafts below: the reactions are decoration, and a forge
  -- whose GraphQL will not answer is a review drawn without pictures.
  -- What cannot be done without -- the approvals, and who you are --
  -- is asked of REST instead.
  glab.review_facts(
    mr.root,
    mr.iid,
    { reactions = config.comments.reactions, approvals = true },
    function(facts)
      if facts then
        mr.me = facts.me
        mr.reactions = facts.reactions or {}
        if facts.approvals then
          mr.approvals = facts.approvals
        end
        done()
        return
      end
      mr.reactions = {}
      -- Not waited for, as it was not when it rode in the query: the
      -- review is drawn without them, and again when they land.
      glab.approvals(mr.root, mr.iid, function(data)
        if data then
          mr.approvals = data
          if M.current == mr then
            M.redraw_all()
          end
        end
      end)
      glab.me(mr.root, function(who)
        mr.me = who and who.username or nil
        done()
      end)
    end
  )

  -- ...and the pushes, for the commit in the head of each note.
  -- Quietly as well: a forge that will not list them leaves the
  -- position's head to stand in, which is what was drawn before.
  if not config.comments.head_commit then
    done()
  else
    glab.versions(mr.root, mr.iid, function(data)
      mr.versions = type(data) == "table" and data or nil
      done()
    end)
  end

  -- Quietly: draft notes arrived in GitLab 15.x and the endpoint 404s
  -- on anything older, where the right answer is "you have no drafts"
  -- rather than an error on every refresh.
  glab.draft_notes(mr.root, mr.iid, function(data)
    take_drafts(mr, data)
    done()
  end)
end

function M.refresh(cb)
  local mr = M.current
  if not mr then
    return
  end
  -- The pane is what a refresh redraws under the reader's eyes, from
  -- wherever it was asked for -- a key, or a comment just posted.
  local pane = require("nemeton.pane")
  local done = pane.is_open() and require("nemeton.spin").busy(pane.buf) or function() end
  gather(mr, function(ok)
    done()
    if M.current ~= mr then
      return
    end
    settle(mr)
    M.redraw_all()
    if cb then
      cb(ok)
    end
  end)
end

--- What a write that came back a failure does: says so, and asks the
--- forge anyway.
---
--- Because "it failed" and "nothing happened" are not the same thing. A
--- call can land, be written down, and still come back an error -- a
--- timeout after the note was created, a proxy that gave up on the way
--- home, a 4xx about something the forge did *after* creating it. The
--- editor is then holding a picture the forge does not agree with, and
--- the comment you can see in `glab` is the one that is not on your
--- screen.
---
--- Everything that posts refreshes when it succeeds, for the reason
--- written at the top of `M.refresh`: the forge is the source of truth.
--- This is that reason applied to the other half. It costs one call on
--- a path that is rare, and it is the only thing that can tell the
--- difference.
function M.refused(said, err)
  notify(said .. ": " .. tostring(err), vim.log.levels.ERROR)
  M.refresh()
end

-- "<sha>:<path>" -> the file's lines as of that commit, or false for
-- one this checkout cannot show. Keyed by content, so it survives a
-- refresh; emptied when the session closes, because a review of another
-- merge request is another set of files.
local blobs = {}
-- sha -> true once the checkout has been asked to fetch it: once per
-- session, whatever came of it, so a commit the forge will not hand
-- over is not asked for on every redraw.
local fetching = {}

--- A file as it was at `sha`, or nil while that is not known yet.
---
--- `git show` in the checkout rather than a call to the forge: the
--- commit is one this repository already has -- it is the head the
--- merge request was at when the note was written, and the branch is
--- checked out -- and this is asked once per thread on the screen,
--- which is not a question to answer over the network.
---
--- Asynchronous, like everything else that spawns anything, so the
--- first draw goes out without it and the answer brings a redraw of its
--- own. Remembered either way: a blob this checkout does not have --
--- the commit was force-pushed away -- is asked about once rather than
--- on every redraw for the rest of the session.
---
--- ...except when the checkout does not have the commit at all, which
--- is not rare: a thread written against the target branch as it was
--- before your last pull, or a push the branch has since been rebased
--- past. git says the same thing for that as for a file the commit does
--- not contain, so the commit is asked about, and a missing one is
--- fetched from the remote and the file asked for again.
local function blob(root, sha, path)
  local key = sha .. ":" .. path
  local have = blobs[key]
  if have ~= nil then
    return have or nil
  end
  blobs[key] = false
  local cmd = { "git", "show", key }
  local done = log.exec(cmd, { cwd = root })
  vim.system(cmd, { text = true, cwd = root }, function(res)
    done(res.code, res.stderr)
    if res.code ~= 0 then
      if not fetching[sha] then
        vim.schedule(function()
          M.fetch_commit(root, sha, function(got)
            if got then
              blobs[key] = nil
              if M.current then
                M.redraw_all()
              end
            end
          end)
        end)
      end
      return
    end
    local lines = vim.split(res.stdout or "", "\n", { plain = true })
    -- The split's last element is what follows the final newline,
    -- which for a file is nothing; kept, it is a blank line the
    -- file does not have.
    if lines[#lines] == "" then
      table.remove(lines)
    end
    blobs[key] = lines
    vim.schedule(function()
      if M.current then
        M.redraw_all()
      end
    end)
  end)
  return nil
end

--- `blob`, but answered before it returns when the commit is here:
--- for drawing the markers, where a first draw on the old numbers and a
--- second on the right ones is a jump that lands on the first. A `git
--- show` of a commit the checkout has is a few milliseconds, once per
--- file and commit for the session. One it does not have goes the
--- asynchronous way, which is the way that knows to fetch it.
local function blob_now(root, sha, path)
  local key = sha .. ":" .. path
  if blobs[key] ~= nil then
    return blobs[key] or nil
  end
  local cmd = { "git", "show", key }
  local done = log.exec(cmd, { cwd = root })
  local res = vim.system(cmd, { text = true, cwd = root }):wait()
  done(res.code, res.stderr)
  if res.code ~= 0 then
    return blob(root, sha, path)
  end
  local lines = vim.split(res.stdout or "", "\n", { plain = true })
  if lines[#lines] == "" then
    table.remove(lines)
  end
  blobs[key] = lines
  return lines
end

-- bufnr -> { tick, by sha -> `threads.shift` }: the diff of a file
-- against a commit is redone when the buffer changes, not on every
-- redraw.
local shifts = {}

-- The file a thread's line is a number in: the commit, and the name the
-- file has there. A thread on a line one commit took out is numbered in
-- that commit's parent, nothing having placed it on the branch's side.
local function numbered(mr, t)
  if t.side ~= "old" then
    return t.head_sha, t.path
  end
  if t.commit_id then
    return t.base_sha, t.old_path or t.path
  end
  return (mr.diff_refs or {}).head_sha, t.path
end

--- `opts.row` for `marks.render`: where each line of the index is in
--- this buffer.
---
--- The commit a thread's number belongs to is its position's head --
--- which the forge moves onto every push the line survives, and leaves
--- on the push it was outdated by -- or, for a thread on a deleted
--- line, the merge request's head, whose diff `threads.place` put it on
--- the branch's side of. Diffed against the buffer rather than against
--- HEAD, so that lines typed above a thread move it as a pull does.
function M.placer(bufnr, path)
  local mr = M.current
  if not (mr and path) then
    return nil
  end
  local tick = vim.api.nvim_buf_get_changedtick(bufnr)
  local cache = shifts[bufnr]
  if not cache or cache.tick ~= tick then
    cache = { tick = tick, by_sha = {} }
    shifts[bufnr] = cache
  end
  local here
  return function(line, list)
    local sha, was = numbered(mr, list[1])
    if not sha then
      return line
    end
    local key = sha .. ":" .. was
    local shift = cache.by_sha[key]
    if shift == nil then
      local old = blob_now(mr.root, sha, was)
      if old then
        here = here or vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
        shift = threads.shift(old, here)
        cache.by_sha[key] = shift
      end
    end
    return shift and (shift(line)) or line
  end
end

--- Where a thread's line is in the file now, for a list that names it
--- by number: the marker's row in a buffer that has the file open, and
--- otherwise the same reckoning against the file on disk.
function M.row(thread)
  local mr = M.current
  if not (mr and thread.path and thread.line) then
    return thread.line
  end
  local full = mr.root .. "/" .. thread.path
  local bufnr = vim.fn.bufnr(full)
  if bufnr ~= -1 and vim.api.nvim_buf_is_loaded(bufnr) then
    return marks.rows(bufnr)[thread.line] or thread.line
  end
  local sha, was = numbered(mr, thread)
  if not sha then
    return thread.line
  end
  -- One reading and one diff for all the threads of a push on a file,
  -- until the file is written again.
  local stat = vim.uv.fs_stat(full)
  local stamp = stat and ("%d.%d:%d"):format(stat.mtime.sec, stat.mtime.nsec, stat.size)
  mr.disk_shifts = mr.disk_shifts or {}
  local key = sha .. ":" .. was .. ":" .. thread.path
  local at = mr.disk_shifts[key]
  if not (at and at.stamp == stamp) then
    local old = blob_now(mr.root, sha, was)
    local ok, now = pcall(vim.fn.readfile, full)
    if not (old and ok) then
      return thread.line
    end
    at = { stamp = stamp, shift = threads.shift(old, now) }
    mr.disk_shifts[key] = at
  end
  return (at.shift(thread.line))
end

--- The revision a thread is read against: the head the merge request
--- was at when the note was written, or the base for a thread on a
--- line the change took away.
local function revision(thread)
  if not (thread and thread.path and thread.line) then
    return nil
  end
  return thread.side == "old" and (thread.base_sha or thread.head_sha) or thread.head_sha
end

--- Where in that revision the thread's code is: the file's name there
--- and the first and last line of it. On the branch's side those are
--- the thread's own; on the old side the thread sits on the row of the
--- branch its line was taken out of, and the code it is about is at
--- the number it had in the base, under the name it had there.
local function about(thread)
  if thread.side == "old" and thread.old_line then
    return thread.old_path or thread.path, thread.old_first or thread.old_line, thread.old_line
  end
  return thread.path, thread.first_line or thread.line, thread.line
end

--- The file a thread is about as *it* saw it: `above` lines up from the
--- line it sits on, and `below` down. Nil where the blob has not
--- arrived or never will.
---
--- Which is the half a suggestion needs. What GitLab's `-` half shows
--- is the code the suggestion would replace, and it would replace the
--- code it was written against: read out of the buffer instead, a
--- suggestion posted last week against a line since edited draws the
--- edit as the thing it takes away, and the diff it shows never
--- happened.
function M.original(thread, above, below)
  local mr = M.current
  local sha = mr and revision(thread)
  if not sha then
    return nil
  end
  local path, _, last = about(thread)
  local lines = blob(mr.root, sha, path)
  if not lines then
    return nil
  end
  local out = vim.list_slice(lines, math.max(last - (above or 0), 1), last + (below or 0))
  return #out > 0 and out or nil
end

--- Which lines of `old` the file still has, as `old line -> line of
--- now`, by the diff between the two. A line the diff pairs off
--- unchanged is there, at the number it has on the other side; one the
--- diff takes away, edited or removed, is not in the map at all.
---
--- Kept for as long as both tables are: a list of threads asks it once
--- per thread, and the threads of one push on one file are one diff.
local survivors = setmetatable({}, { __mode = "k" })
local function survived(old, now)
  local of_now = survivors[now] or setmetatable({}, { __mode = "k" })
  survivors[now] = of_now
  if of_now[old] then
    return of_now[old]
  end
  local ok, hunks =
    pcall(vim.diff, table.concat(old, "\n") .. "\n", table.concat(now, "\n") .. "\n", {
      result_type = "indices",
    })
  if not (ok and hunks) then
    return {}
  end
  local at = {}
  local a, b = 1, 1
  for _, h in ipairs(hunks) do
    -- `vim.diff` counts an insertion as starting *after* the line it
    -- follows, so the run of untouched lines before it reaches one
    -- further on than for a change.
    local until_a = h[2] == 0 and h[1] + 1 or h[1]
    while a < until_a do
      at[a], a, b = b, a + 1, b + 1
    end
    a, b = a + h[2], b + h[4]
  end
  while a <= #old do
    at[a], a, b = b, a + 1, b + 1
  end
  of_now[old] = at
  return at
end

--- The code a thread is about, quoted as the thread saw it, with
--- which lines of it the file still has.
---
--- A comment is half of a pair, and the code is the half that moves:
--- someone pushes while you are reading, or you edit the file you are
--- reviewing, and the note stays on line 42 while line 42 comes to say
--- something else. Quoted from the file as it is now, the comment then
--- reads as a remark about whatever happens to be under it, which is
--- worse than no comment at all. So the quotation is what the author
--- was looking at -- the revision the note was written against -- and
--- the verdict is on the lines rather than on the block: a line the
--- file still has says nothing, and a line it no longer has is drawn
--- gone. One question, asked one line at a time, which is the one a
--- reader actually has ("is the thing they are talking about still
--- here?").
---
--- "Still has" is by the diff between that revision and the file, not
--- by the number: a block that has moved down because something was
--- added above it is the same block, and a verdict on it would be a
--- verdict on the file's numbering. What the diff pairs off is still
--- there, at whatever number it is at now; what it takes away is gone,
--- and a line edited since is gone as it was, which is the thing being
--- quoted.
---
--- `now` is the whole file as it is at this moment, read by whichever
--- window is drawing -- the buffer under the marker, the file on disk.
--- `row` is where the marker is in it, one-based, and is only for the
--- file's own lines to be quoted from around it, with no verdict on
--- any of them, where there is nothing to quote the revision's from: a
--- blob that has not arrived or never will. Nil for a thread with no
--- position, which is about no code.
---
--- Every line that is still in the file is handed back with its
--- `line` -- the number a reader of the quotation finds it under out
--- on the code. A line that has gone has no number: it is under none.
function M.quoted(thread, now, context, row)
  if not (thread and thread.path and thread.line) then
    return nil
  end
  local mr = M.current
  local sha = mr and revision(thread)
  local path, first, last = about(thread)
  local lines = sha and blob(mr.root, sha, path)
  if not lines then
    if not (now and row) then
      return nil
    end
    local out = {}
    local from = row - threads.span(thread)
    for n = math.max(from - (context or 0), 1), math.min(row, #now) do
      table.insert(out, { text = now[n], line = n, covered = n >= from })
    end
    return #out > 0 and out or nil
  end

  local lo = math.max(first - (context or 0), 1)
  local was = vim.list_slice(lines, lo, last)
  if #was == 0 then
    return nil
  end
  local out = {}
  local at = now and survived(lines, now) or {}
  for i, text in ipairs(was) do
    local n = at[lo + i - 1]
    table.insert(out, {
      text = text,
      line = n,
      state = not n and "gone" or nil,
      covered = lo + i - 1 >= first,
    })
  end
  return out
end

--- Says that a comment is on its way to the forge, and hands back the
--- function that says it has arrived.
---
--- A comment posted from the composer used to be a keypress and then
--- nothing: the window closed, a round trip happened, and half a second
--- later the refresh brought the comment back from the forge. Half a
--- second is long enough to wonder whether the key worked.
---
--- So it is drawn where it is going, straight away, with `sending` on
--- the head of it |nemeton-sending|. Not as a comment that exists --
--- it does not, and until the forge says otherwise it has no id to
--- reply to, resolve, rewrite or delete, which is why every key that
--- would do one of those refuses while this is on it. It is a comment
--- that has been asked for.
---
--- `what` is where it is going and what it says:
---
---   `body`          the words
---   `author`        who wrote it, which is you
---   `note_id`       the note being rewritten, for an edit
---   `discussion_id` the thread being answered, for a reply
---   `position`      the lines it is anchored to, for a new thread
---   `commit_id`     the commit it is on, where that is one of them
---                   rather than the whole merge request
---
--- The function it returns is called with whether the forge took it.
--- `true` leaves the comment on the screen and lets the refresh that
--- follows take it off, since that refresh is what puts the real one
--- there; `false` takes it off now, because nothing else is going to.
function M.sending(what)
  local mr = M.current
  if not mr or not what or not what.body then
    return function() end
  end
  local one = vim.tbl_extend("keep", { id = "sending:" .. tostring(vim.uv.hrtime()) }, what)
  -- Under your own name where this plugin has been told it -- the
  -- reactions ask, and the answer is kept -- so that the note does not
  -- change who wrote it the moment it lands. "you" where nothing has
  -- asked, which is what an unsent draft is drawn as.
  one.author = one.author or mr.me or "you"
  table.insert(mr.sending, one)
  index(mr)
  M.redraw_all()
  return function(ok)
    if M.current ~= mr then
      return
    end
    if ok then
      -- Kept until the refresh, which is where the real one comes from.
      one.landed = true
      return
    end
    for i, other in ipairs(mr.sending) do
      if other == one then
        table.remove(mr.sending, i)
        break
      end
    end
    -- The threads still carry it: they are only rebuilt by a refresh,
    -- and a refusal is the one ending that does not run one.
    threads.detach_sending(mr.inline, mr.overview, one)
    index(mr)
    M.redraw_all()
  end
end

--- The conversation on the merge request itself with this id, sent
--- or not, as the refresh last left it. By id rather than by table
--- because a refresh replaces every table: what a window holds on to
--- across one is the name of a thread, not the thread.
function M.overall(id)
  local mr = M.current
  if not (mr and id) then
    return nil
  end
  for _, list in ipairs({ mr.overview or {}, mr.draft_overview or {} }) do
    for _, t in ipairs(list) do
      if t.id == id then
        return t
      end
    end
  end
  return nil
end

--- Every unsent comment, wherever it sits -- on a line, on the merge
--- request, or inside somebody's thread as an answer you have not sent.
--- Counted rather than read: this is what `publish` sends and what the
--- windows say is still owed.
function M.drafts()
  local mr = M.current
  if not mr then
    return {}
  end
  local all = vim.list_extend(vim.list_slice(mr.drafts or {}), mr.draft_overview or {})
  return vim.list_extend(all, mr.draft_replies or {})
end

--- The ids of every note posted on the merge request, as the last
--- refresh left them: what `M.leftovers` is told was there already.
function M.posted()
  local mr = M.current
  local ids = {}
  for _, list in ipairs({ mr and mr.inline or {}, mr and mr.overview or {} }) do
    for _, t in ipairs(list) do
      for _, n in ipairs(t.draft and {} or t.notes or {}) do
        if not (n.draft or n.sending) then
          ids[n.id] = true
        end
      end
    end
  end
  return ids
end

--- The unsent comments the forge has posted anyway: the same words,
--- under your name, on the merge request already.
---
--- What a publish GitLab fell over on leaves behind. It posts each
--- draft as a note and then deletes the draft, and a 500 between the
--- two -- a notification, a webhook, a to-do -- leaves the note posted
--- and the draft still there, so that the review reads as unsent and
--- publishing it again posts every one of them twice. The words are
--- the match: a draft is one thing you wrote, and the same thing under
--- your name on the forge is that draft, sent. Your name where the
--- forge has said what it is, and the words alone where it has not
--- said -- this is only ever asked after a publish went wrong, about
--- the drafts that publish was sending.
---
--- ...and only words the forge has posted since `before`, the ids
--- `M.posted` gave as the publish went out. A draft that reads "Done."
--- or "Thanks!" is one you have very likely posted before, on another
--- thread; matched against that, a draft the failed publish never got
--- to would be deleted, and with it the only copy of what was written.
function M.leftovers(before)
  local mr = M.current
  if not mr then
    return {}
  end
  before = before or {}
  local posted = {}
  for _, list in ipairs({ mr.inline or {}, mr.overview or {} }) do
    for _, t in ipairs(list) do
      if not t.draft then
        for _, n in ipairs(t.notes or {}) do
          if not (n.draft or n.sending or before[n.id]) and (mr.me == nil or n.author == mr.me) then
            posted[vim.trim(n.body or "")] = true
          end
        end
      end
    end
  end
  local out = {}
  for _, d in ipairs(M.drafts()) do
    local body = d.body or (d.notes and d.notes[1] and d.notes[1].body) or ""
    if posted[vim.trim(body)] then
      table.insert(out, d)
    end
  end
  return out
end

--- What the forge answered a change of state with, kept: the merge
--- request as it now stands, so the window that asked can say so
--- without asking again. True when its head has moved.
function M.took(mr, data)
  if type(data) ~= "table" then
    return
  end
  mr.state = data.state or mr.state
  mr.title = data.title or mr.title
  mr.description = data.description or mr.description
  if data.merge_when_pipeline_succeeds ~= nil then
    mr.merge_when_pipeline_succeeds = data.merge_when_pipeline_succeeds
  end
  if type(data.reviewers) == "table" then
    mr.reviewers = data.reviewers
  end
  if type(data.labels) == "table" then
    mr.labels, mr.label_details = data.labels, data.label_details
    require("nemeton.labels").know(data.label_details)
  end
  if data.draft ~= nil or data.work_in_progress ~= nil then
    mr.draft = data.draft or data.work_in_progress or false
  end
  -- Only when the answer names one: a payload without the field is
  -- not news that the branch was never built.
  if type(data.head_pipeline) == "table" then
    mr.head_pipeline = data.head_pipeline
  end
  -- The commits a new comment is anchored to. Taken from every answer
  -- that names them: a position sent with the head the review opened
  -- at, after a push, is a thread GitLab files under "an old version
  -- of the diff" -- on lines that may not be the ones you read.
  local refs, moved = data.diff_refs, false
  if type(refs) == "table" and refs.head_sha then
    moved = refs.head_sha ~= (mr.diff_refs or {}).head_sha
    mr.diff_refs = refs
    if mr.raw and type(mr.raw.mr) == "table" then
      mr.raw.mr.diff_refs = refs
    end
  end
  -- ...and one that is not open any more is not one to open as the
  -- editor starts, nor to keep the review of |nemeton-resume|.
  if mr.root and mr.iid and mr.state ~= "opened" then
    require("nemeton.seen").note(mr.root, {
      iid = mr.iid,
      title = mr.title,
      source_branch = mr.source_branch,
      state = mr.state,
    })
    require("nemeton.snapshot").drop(mr.root, mr.iid)
  end
  return moved
end

--- That the review in front of you was seen as it is drawn: the head
--- it shows and the comments it holds, for the queue to tell a push or
--- a comment since by (`seen.visit`). What is drawn rather than what
--- the forge has: a push that landed while the review was open and was
--- never fetched into it has not been seen.
local function visited(review)
  local notes = 0
  for _, d in ipairs(review.raw and review.raw.discussions or {}) do
    for _, n in ipairs(d.notes or {}) do
      if not n.system then
        notes = notes + 1
      end
    end
  end
  local sha = review.diff_refs and review.diff_refs.head_sha
    or (review.raw and review.raw.mr or {}).sha
  local have = review.raw and review.raw.discussions ~= nil
  require("nemeton.seen").visit(review.root, review.iid, sha, have and notes or nil)
  -- ...and the push you last reviewed, by what you last said or
  -- approved: wherever that was done, the forge has it.
  local mine = have and threads.reviewed(review.raw.discussions, review.versions, review.me)
  if mine then
    require("nemeton.seen").reviewed(review.root, review.iid, mine.sha, mine.at)
  end
end

--- The open review, written down for the next editor started on its
--- branch (`snapshot.lua`).
function M.keep()
  if M.current then
    require("nemeton.snapshot").write(M.current)
    visited(M.current)
  end
end

--- The merge request itself, asked for again: its state and, above
--- all, its pipeline, which moves on while nothing else about the
--- merge request does -- a build that was running when the review
--- opened has finished since, or been replaced by the one a push
--- started. Not a passenger on `M.refresh`, for the reason the
--- approvals are not: posting a note cannot change it.
function M.refresh_mr(cb)
  local mr = M.current
  if not mr then
    if cb then
      cb(nil, "no merge request open")
    end
    return
  end
  glab.mr_get(mr.root, mr.iid, function(data, err)
    local moved = data and M.current == mr and M.took(mr, data)
    if data and M.current == mr then
      M.redraw_all()
    end
    -- A new head is a new diff, and the line map is what says which
    -- lines of it a comment can go on: the caller is told once that
    -- is in too, not before.
    if moved then
      M.refresh_changes(function()
        if cb then
          cb(data, err)
        end
      end)
    elseif cb then
      cb(data, err)
    end
  end)
end

--- Who has approved it, and how many more it needs.
---
--- Its own call and its own refresh rather than a passenger on the one
--- above: posting a comment cannot change an approval, and the path
--- that runs after every note is not where a second round trip belongs.
---
--- A failure here is quiet. Approvals are a paid feature on gitlab.com
--- and the endpoint 404s where they are not enabled; a warning every
--- time a merge request opens would be a warning nobody reads.
function M.refresh_approvals(cb)
  local mr = M.current
  if not mr then
    if cb then
      cb(nil, "no merge request open")
    end
    return
  end
  glab.approvals(mr.root, mr.iid, function(data, err)
    if data and M.current == mr then
      mr.approvals = data
      M.redraw_all()
    end
    if cb then
      cb(data, err)
    end
  end)
end

--- Whether a change came back without its diff: what GitLab sends for
--- a patch past its size cap, and the one kind of entry the line map
--- can do nothing with.
local function capped(data)
  for _, change in ipairs(type(data) == "table" and data.changes or {}) do
    if (change.diff or "") == "" then
      return true
    end
  end
  return false
end

--- The diffs: how big the change is, and which lines of which files it
--- touches. One call, when the merge request opens -- the diffs are the
--- largest thing this plugin ever asks GitLab for, so it asks once.
---
--- Both facts come out of the same payload, which is why one call
--- serves the heading and the comment-anchoring both.
---
--- Twice, when once was not the whole of it. GitLab leaves the diff
--- out of a file whose patch is past its cap, and a file with no diff
--- is a file with no line map: a comment on it goes out with the line
--- numbers alone, which on the branch's side is a guess that happens
--- to be right for an added line -- and a comment over several of
--- them goes out with a range that has no line codes, which is the
--- one shape a GitLab older than 18.6 refuses and there is nothing
--- to send instead of. So the raw diffs are asked for, and only then:
--- a merge request with nothing past the cap, which is most of them,
--- costs one call as before.
function M.refresh_changes(cb)
  local mr = M.current
  if not mr then
    return
  end
  local function take(data, err)
    if data and M.current == mr then
      mr.diff_stats = detail.diff_stats(data)
      mr.lines = threads.line_map(data)
      if mr.raw then
        mr.raw.changes = data
        M.keep()
      end
      -- The threads on removed lines can now be put where those lines
      -- went. Only once a refresh has been through: before that the
      -- index is half of one, and drawing it would draw the threads
      -- without the drafts for the length of a round trip.
      if mr.fetched then
        index(mr)
      end
      M.redraw_all()
    end
    if cb then
      cb(data, err)
    end
  end
  glab.mr_changes(mr.root, mr.iid, function(data, err)
    if not (data and M.current == mr and capped(data)) then
      take(data, err)
      return
    end
    glab.mr_changes(mr.root, mr.iid, function(raw, raw_err)
      -- The capped answer is still an answer: a forge that will not
      -- serve the raw diffs leaves the map as it was, holes and all.
      if raw then
        take(raw, nil)
      else
        log.note("raw diffs refused, keeping the capped ones: " .. tostring(raw_err))
        take(data, err)
      end
    end, { raw = true })
  end)
end

--- A git URL as `host/path`, however it was spelled -- `https://` with
--- or without a user in front, `ssh://` with or without a port,
--- `git@host:path` -- so that a remote and the forge's own page for the
--- project can be asked whether they are the same repository.
local function address(url)
  local u = url:gsub("%.git/?$", ""):gsub("/+$", "")
  local host, path = u:match("^%a[%w+.%-]*://[^/@]*@?([^/:]+):?%d*/(.+)$")
  if not host then
    host, path = u:match("^[^@/]+@([^:/]+):(.+)$")
  end
  return host and (host .. "/" .. path) or nil
end

local function git_in(root, args, next)
  local cmd = vim.list_extend({ "git" }, args)
  local done = log.exec(cmd, { cwd = root })
  vim.system(cmd, { text = true, cwd = root }, function(res)
    done(res.code, res.stderr)
    vim.schedule(function()
      next(res)
    end)
  end)
end

--- The remote the merge request's project is: the one whose URL names
--- it -- a fork's remote has merge requests of its own under the same
--- numbers -- then `origin`, then any. `cb(nil)` for a checkout with no
--- remote at all.
local function remote_for(root, mr, cb)
  local project = mr
    and mr.web_url
    and address((mr.web_url:match("^(.-)/%-/merge_requests/") or ""))
  git_in(root, { "config", "--get-regexp", "^remote\\..*\\.url$" }, function(all)
    local remote, first = nil, nil
    for line in (all.stdout or ""):gmatch("[^\n]+") do
      local name, url = line:match("^remote%.(.+)%.url%s+(%S+)")
      if name then
        first = first or name
        if name == "origin" and not remote then
          remote = name
        end
        if project and address(url) == project then
          remote = name
          break
        end
      end
    end
    cb(remote or first)
  end)
end

--- Checks the merge request's head out by the ref the forge keeps for
--- it, for a merge request whose branch is gone.
---
--- `glab mr checkout` fetches the source branch by name, and the
--- branch of a merged merge request is usually deleted with the merge
--- -- which is exactly the merge request you open to find out how
--- something came to be done that way. GitLab keeps
--- `refs/merge-requests/<iid>/head` on the project for as long as the
--- merge request exists, so the commits are still there under the one
--- name that does not go away.
---
--- Detached, on purpose. A branch of the deleted one's name would be a
--- branch nobody can push, and one the reviewer may still have local
--- commits on that a reset would throw away; a review of history is
--- read, not written to.
---
--- From the remote whose URL names the merge request's project, which
--- is where the ref lives -- a fork's remote has merge requests of its
--- own under the same numbers -- and from `origin` where no remote's
--- address can be read. `cb(true)` once checked out, or `cb(false,
--- why, fetched)`: `fetched` says the ref was there and the checkout
--- itself is what failed, which is a different sentence.
function M.checkout_ref(root, mr, cb)
  local function git(args, next)
    git_in(root, args, next)
  end
  remote_for(root, mr, function(remote)
    if not remote then
      cb(false, "no remote to fetch from")
      return
    end
    local ref = ("refs/merge-requests/%d/head"):format(mr.iid)
    git({ "fetch", remote, ref }, function(res)
      if res.code ~= 0 then
        cb(false, vim.trim(res.stderr or ""))
        return
      end
      git({ "checkout", "--detach", "FETCH_HEAD" }, function(out)
        if out.code ~= 0 then
          cb(false, vim.trim(out.stderr or ""), true)
          return
        end
        cb(true)
      end)
    end)
  end)
end

--- Fetches one commit this checkout has not got: `cb(true)` once it is
--- here, `cb(false)` where it was here all along or could not be got.
---
--- By its sha, which GitLab serves for anything it still keeps --
--- branches, the merge request's own refs, and the keep-around refs it
--- holds for every push a merge request has had -- so this works for
--- the target branch you have not pulled and for a push since rebased
--- away alike. Quietly: what depends on it is a quotation of the code a
--- thread was written against, and the thread is drawn without one.
---
--- `mr` is the merge request whose remote to fetch from, where that is
--- not the open review's: a comment linked to from an issue.
function M.fetch_commit(root, sha, cb, mr)
  if fetching[sha] then
    cb(false)
    return
  end
  fetching[sha] = true
  git_in(root, { "cat-file", "-e", sha .. "^{commit}" }, function(have)
    if have.code == 0 then
      cb(false)
      return
    end
    remote_for(root, mr or M.current, function(remote)
      if not remote then
        cb(false)
        return
      end
      git_in(root, { "fetch", "--no-tags", "--quiet", remote, sha }, function(res)
        cb(res.code == 0)
      end)
    end)
  end)
end

--- Makes sure `sha` is a commit this clone has, fetching it where it
--- is not: `cb(full)` with the whole sha once it is here, `cb(nil,
--- why)` where it could not be got. `going()` is called if, and
--- only if, it has to go to the forge for it, so that a caller can say
--- so -- the fetch is a round trip, and a key that is quiet for one is
--- a key that looks like it did nothing.
---
--- For the key that hands a commit to a function of yours: `:Git show`
--- or a diff view on a commit of a branch you have not pulled was an
--- error from git, about a commit the forge has. A short sha is made
--- whole by the forge first, because git fetches a commit only by all
--- of it.
---
--- `mr` is the merge request whose remote to fetch from, where that is
--- not the open review's.
function M.ensure_commit(root, sha, cb, mr, going)
  git_in(root, { "rev-parse", "--verify", "--quiet", sha .. "^{commit}" }, function(have)
    if have.code == 0 then
      cb(vim.trim(have.stdout or ""))
      return
    end
    if going then
      going()
    end
    local function fetch(full)
      remote_for(root, mr or M.current, function(remote)
        if not remote then
          cb(nil, "no remote to fetch from")
          return
        end
        git_in(root, { "fetch", "--no-tags", "--quiet", remote, full }, function(res)
          if res.code ~= 0 then
            cb(nil, vim.trim(res.stderr or ""))
            return
          end
          cb(full)
        end)
      end)
    end
    if #sha == 40 then
      fetch(sha)
      return
    end
    glab.commit(root, sha, function(data, err)
      if type(data) == "table" and type(data.id) == "string" then
        fetch(data.id)
      else
        cb(nil, err or "the forge does not know it")
      end
    end)
  end)
end

--- Puts the editor on the branch a checkout just left the disk on.
---
--- `checktime` alone does that for a file the branch changed, and for
--- one it has not got at all says E211 over the top of the review
--- being opened -- the ordinary case of two branches off the same
--- main, one adding a file the other has never heard of. That buffer
--- is the other branch's copy of a file this one does not have, and
--- reading it as part of this review is reading the wrong code; so it
--- is closed, its windows kept on whatever they showed before it. One
--- with edits in it is the exception: what you typed has nowhere else
--- to be, so it stays, and says why.
function M.reload_buffers(root)
  local prefix = vim.fs.normalize(root) .. "/"
  local gone, kept = {}, {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    local name = vim.api.nvim_buf_get_name(buf)
    if
      vim.api.nvim_buf_is_loaded(buf)
      and vim.bo[buf].buftype == ""
      and name:sub(1, #prefix) == prefix
    then
      if vim.uv.fs_stat(name) then
        vim.cmd.checktime(buf)
      elseif vim.bo[buf].modified then
        table.insert(kept, name:sub(#prefix + 1))
      else
        gone[buf] = name:sub(#prefix + 1)
      end
    end
  end
  local said = {}
  for buf, path in pairs(gone) do
    for _, w in ipairs(vim.fn.win_findbuf(buf)) do
      vim.api.nvim_win_call(w, function()
        local alt = vim.fn.bufnr("#")
        -- Not one whose file is missing too, kept or not: Vim says
        -- E211 on entering that as well.
        local name = alt > 0 and vim.api.nvim_buf_get_name(alt) or ""
        if
          alt > 0
          and alt ~= buf
          and vim.fn.buflisted(alt) == 1
          and (name == "" or vim.bo[alt].buftype ~= "" or vim.uv.fs_stat(name))
        then
          vim.api.nvim_win_set_buf(w, alt)
        else
          vim.cmd("enew")
        end
      end)
    end
    pcall(vim.api.nvim_buf_delete, buf, {})
    table.insert(said, path)
  end
  if #said > 0 then
    table.sort(said)
    notify("not on this branch, closed: " .. table.concat(said, ", "))
  end
  if #kept > 0 then
    notify(
      "not on this branch, kept for its unsaved changes: " .. table.concat(kept, ", "),
      vim.log.levels.WARN
    )
  end
end

--- Opens a merge request: fetch it, check its branch out, fetch the
--- threads, draw them.
---
--- The metadata and the checkout go out together, because neither needs
--- the other -- `glab mr checkout` is given the number, not the payload
--- -- and one of them is a fetch over the network and the other is a
--- fetch over the network followed by a git checkout. Run in sequence
--- they are the whole of the wait before a review starts.
---
--- What is *not* parallel is the drawing: the threads are drawn onto
--- buffers the checkout is about to change under us, so nothing is
--- drawn until both have landed. The threads themselves are asked for
--- the moment the merge request is in, and are usually back before
--- the checkout is.
-- What of a review the merge request itself says, and so what the
-- forge's answer replaces of one drawn off the disk: everything but
-- the threads, which `gather` brings, and the editor's own state.
local FRESH = {
  title = true,
  description = true,
  author = true,
  source_branch = true,
  target_branch = true,
  web_url = true,
  state = true,
  merge_when_pipeline_succeeds = true,
  draft = true,
  labels = true,
  reviewers = true,
  label_details = true,
  head_pipeline = true,
  diff_refs = true,
}

function M.open(iid, opts)
  opts = opts or {}
  local root = M.root()
  if not root then
    notify("not inside a git repository", vim.log.levels.ERROR)
    return
  end

  -- The review already open is not opened again: that was a checkout
  -- of the branch it is on and a session built from nothing over the
  -- one in front of you, folding the pane and losing the place. Nor is
  -- it refetched: that is `:Nemeton refresh`, and a key pressed out of
  -- habit is not a question about the forge. It is said, so the key
  -- does not look ignored.
  local open = M.current
  if open and open.iid == tonumber(iid) and open.root == root then
    notify(("!%d is already open"):format(open.iid))
    if opts.on_open then
      opts.on_open()
    end
    return
  end

  local mr, checked_out, failed = nil, opts.checkout == false, false
  -- What glab said when it could not check the branch out, kept until
  -- the merge request has arrived and can say whether that is the
  -- branch being gone -- and nil again once it has been acted on.
  local checkout_error = nil
  -- ...and that it was: said once the review is open, since a HEAD
  -- that is on no branch is a thing to know before the first edit.
  local detached = false

  -- Something is happening, and until the branch is checked out and the
  -- discussions are in there is nothing on the screen to say so: two
  -- subprocesses against a forge over a network, and an editor that
  -- looks like it ignored the key. Not when the caller has a window of
  -- its own up -- the queue says it in itself, and this would be the
  -- second copy of a sentence already in front of you.
  --
  -- Nor when nobody asked: `opts.quiet` is the review opened as the
  -- editor starts (`nemeton.resume`), which says nothing while it is
  -- on its way and nothing when it could not -- a failure there is
  -- written to the log and is otherwise the editor you would have had
  -- without it. That it opened is said, as any review's opening is:
  -- the gutter filling up by itself is a thing to be told the reason
  -- for.
  local quiet = opts.quiet
  local said = (opts.on_error or quiet) and function() end
    or M.working(("opening !%d…"):format(iid))

  --- Gives up, once: either half can be the one that fails, and the
  --- caller waiting to hear must not hear it twice.
  ---
  --- A caller that passed `on_error` is a caller with a window open
  --- and somebody looking at it -- the list. It says so there, and a
  --- notification saying the same thing over the top of it is the
  --- second copy of a message that was already in front of you.
  local function fail(msg)
    if failed then
      return
    end
    failed = true
    said()
    if quiet then
      log.note("not opened quietly: " .. msg)
    elseif opts.on_error then
      opts.on_error(msg)
    else
      notify(msg, vim.log.levels.ERROR)
    end
  end

  --- The review, built as soon as the merge request is in rather than
  --- once the branch is: what it is drawn from is asked for then, and
  --- the checkout -- the longer of the two halves -- is waited out
  --- with those calls in flight instead of in front of them.
  local function review()
    return {
      root = root,
      -- The payloads it was built from, as they came: what
      -- `snapshot.lua` writes down for an editor started on its branch.
      raw = { mr = mr },
      iid = mr.iid,
      title = mr.title,
      description = mr.description or "",
      author = mr.author and mr.author.username,
      source_branch = mr.source_branch,
      target_branch = mr.target_branch,
      web_url = mr.web_url,
      -- Opened, closed, merged -- and whether it is waiting on its
      -- pipeline to merge itself. What the keys that end a merge
      -- request ask before they offer to.
      state = mr.state,
      merge_when_pipeline_succeeds = mr.merge_when_pipeline_succeeds,
      -- ...and whether it is a draft, which nothing can merge.
      -- `work_in_progress` is the same fact on a forge before 14.0.
      draft = mr.draft or mr.work_in_progress or false,
      labels = mr.labels,
      reviewers = mr.reviewers,
      label_details = mr.label_details,
      -- What CI last said about the branch. Kept whole rather than as
      -- a status string: the pipeline's own URL is the next thing you
      -- want after "failed".
      head_pipeline = mr.head_pipeline or mr.pipeline,
      -- Filled in by the approvals call below; nil until it answers,
      -- and nil forever on a forge that refuses the endpoint, which
      -- every reader of it treats as "unknown" rather than "none".
      approvals = nil,
      diff_refs = mr.diff_refs or {},
      by_file = {},
      inline = {},
      overview = {},
      -- Whether a refresh has been through once: before that the
      -- threads are half fetched, and nothing else should index them.
      fetched = false,
      -- The comments you have written and not sent: drawn like any
      -- other, counted apart, and gone from here the moment they are
      -- published.
      drafts = {},
      -- ...and the ones that are neither written nor arrived: on their
      -- way to the forge this second. Drawn where they are going, with
      -- the head of each saying so, and taken off again by the refresh
      -- that brings back the real one. See `M.sending`.
      sending = {},
      draft_overview = {},
      draft_replies = {},
      mode = "signs",
    }
  end

  -- ...and whether what it is drawn from is in: nil until it is, then
  -- whether all of it came.
  local staged, gathered = nil, nil

  -- The review drawn off the disk, while the forge is asked
  -- (`opts.snapshot`); nil otherwise, and once the forge has answered.
  local shown = nil

  local function loaded()
    -- A review opened by hand while this one was quietly on its way is
    -- the one that was asked for.
    if quiet and M.current then
      return fail("another review opened first")
    end
    -- A review opened over another starts folded, and the pane is the
    -- last one's conversation: left up, it is a pane on the screen in a
    -- session that says "signs", and the key that closes it opens it.
    if M.current and M.current ~= staged then
      require("nemeton.pane").close()
    end
    M.current = staged
    M.refresh_changes()
    settle(staged)
    M.redraw_all()
    local n = #(staged.inline or {})
    said()
    notify(
      ("!%d %s — %d inline thread%s"):format(mr.iid, mr.title or "", n, n == 1 and "" or "s")
    )
    require("nemeton.seen").note(root, mr)
    visited(staged)
    if not shown then
      M.keep()
    end
    if detached then
      notify(
        ("its branch %s is gone from the remote — checked out detached at the merge request's head"):format(
          mr.source_branch or "?"
        ),
        vim.log.levels.WARN
      )
    end
    if opts.on_open then
      opts.on_open()
    end
    M.check_head(root, staged, opts.checkout == false)
    if opts.checkout ~= false then
      M.track(root, mr)
    end
  end

  --- Called by each of the three -- the merge request, the checkout,
  --- what the review is drawn from; the last one through does the work.
  ---
  --- A checkout glab gave up on is not the end of it. The branch of a
  --- merged merge request is usually deleted with the merge, and the
  --- forge keeps the commits under a ref of its own -- so once the
  --- merge request has arrived and says it is merged or closed, or
  --- glab's own words say the branch is what was missing, the head is
  --- fetched by that ref instead. Anything else glab refused -- a
  --- dirty working tree on an open merge request -- is refused here
  --- too, in glab's words.
  local function ready()
    if failed or not mr then
      return
    end
    if checkout_error then
      local why = checkout_error
      checkout_error = nil
      if mr.state ~= "opened" or why:match("couldn't find remote ref") then
        M.checkout_ref(root, mr, function(ok, err, fetched)
          if not ok then
            fail("checkout failed\n" .. (fetched and err or why))
            return
          end
          M.reload_buffers(root)
          checked_out, detached = true, true
          ready()
        end)
      else
        fail("checkout failed\n" .. why)
      end
      return
    end
    if not checked_out or gathered == nil then
      return
    end
    loaded()
  end

  -- What the forge said last time, drawn now: the review as it was
  -- when this editor's predecessor quit, up before anything is asked.
  -- The calls below go out all the same and replace it as they land.
  local snap = opts.snapshot
  if quiet and snap and not M.current then
    mr = snap.mr
    staged = review()
    take_discussions(staged, snap.discussions or {})
    take_drafts(staged, snap.draft_notes)
    staged.versions = snap.versions
    staged.me = snap.me
    staged.reactions = snap.reactions or {}
    staged.approvals = snap.approvals
    if snap.changes then
      staged.raw.changes = snap.changes
      staged.diff_stats = detail.diff_stats(snap.changes)
      staged.lines = threads.line_map(snap.changes)
    end
    shown = staged
    loaded()
    mr = nil
  end

  glab.mr_get(root, iid, function(data, err)
    if not data then
      fail(("could not read !%d: %s"):format(iid, tostring(err)))
      return
    end
    -- What the disk said was open on this branch, it may no longer be:
    -- merged since, or the branch moved to another merge request. Not
    -- opened then, rather than opened on what it no longer is.
    if quiet and (data.state ~= "opened" or data.source_branch ~= opts.branch) then
      require("nemeton.seen").note(root, data)
      require("nemeton.snapshot").drop(root, iid)
      local why = ("!%d is %s, from %s"):format(
        iid,
        tostring(data.state),
        tostring(data.source_branch)
      )
      -- Drawn off the disk already, it is taken down again, and that
      -- is said: the gutter emptying by itself wants a reason as much
      -- as its filling did.
      if shown and M.current == shown and opts.on_gone then
        log.note("closed what the disk said: " .. why)
        opts.on_gone(why)
        return
      end
      fail(why)
      return
    end
    if shown then
      -- What was drawn off the disk becomes the forge's answer in
      -- place, rather than a review closed and another opened: the
      -- buffers, the pane and the mode are this one's.
      local was = shown
      shown = nil
      if M.current ~= was then
        return
      end
      mr = data
      local fresh = review()
      for k, v in pairs(fresh) do
        if k == "raw" then
          was.raw.mr = data
        elseif FRESH[k] then
          was[k] = v
        end
      end
      gather(was, function()
        if M.current ~= was then
          return
        end
        settle(was)
        M.redraw_all()
        M.keep()
      end)
      return
    end
    mr = data
    staged = review()
    gather(staged, function(ok)
      gathered = ok
      ready()
    end)
    ready()
  end)

  if opts.checkout ~= false then
    glab.checkout(root, iid, function(ok, out)
      if not ok then
        -- On its own line: what follows is git's own sentence, often
        -- beginning "error:", and "checkout failed: error: ..." reads
        -- as a failure inside a failure. Not yet a failure, though --
        -- `ready` decides that, with the merge request in hand.
        checkout_error = out
        ready()
        return
      end
      -- Neovim is still showing the files from the branch we left.
      M.reload_buffers(root)
      checked_out = true
      ready()
    end)
  end
end

--- The thread a comment id belongs to, and the note itself -- or nil
--- for one this review has not got open.
---
--- What a link to another comment is resolved through. Nil is an
--- ordinary answer and not a failure: the comment may be on another
--- merge request, or in a thread that was resolved while resolved
--- threads are not being drawn, or deleted since somebody linked it.
---
--- Drafts are not searched. A draft note's id is a draft note's id --
--- its own sequence, on its own endpoint -- and nobody can link to a
--- comment that GitLab shows to nobody but you, so a match in there
--- would be two different numbers that happened to be equal.
function M.thread_of(id)
  if not (M.current and id) then
    return nil
  end
  id = tostring(id)
  for _, list in ipairs({ M.current.inline or {}, M.current.overview or {} }) do
    for _, thread in ipairs(list) do
      for _, note in ipairs(thread.notes or {}) do
        if not note.draft and tostring(note.id) == id then
          return thread, note
        end
      end
    end
  end
  return nil
end

--- Scrolls `win` so that the code the threads on `line` of `path` are
--- about is in the middle of it, and not the anchor line wherever the
--- scroll happened to leave it: a reader arrives on a line to read
--- what is around it, and a comment written over a selection is about
--- the lines above the anchor as much as the anchor. Called after the
--- pane has opened, since that is what decides how tall the window is.
--- `row` is where that line's marker is now, if an edit has moved it.
local function centre(win, path, line, row)
  row = row or line
  local span = 0
  for _, t in ipairs(((M.current.by_file or {})[path] or {})[line] or {}) do
    span = math.max(span, threads.span(t))
  end
  local height = vim.api.nvim_win_get_height(win)
  local top = math.max(math.floor((row - span + row) / 2) - math.floor(height / 2), 1)
  vim.api.nvim_win_call(win, function()
    vim.fn.winrestview({ topline = top })
  end)
end

--- Shows the pane the thread the cursor has just been put on, opening
--- it when it is shut. Arriving at a conversation -- by `]r`, from a
--- list, down a link -- is asking to read it, and a gutter marker
--- answers only that there is one. The mode goes with the pane, as it
--- does everywhere the pane is opened.
---
--- `line` is the place in the index, where the caller knows it: the
--- walk does, and the cursor cannot always say (see `pane.show`).
local function read_here(line)
  local pane = require("nemeton.pane")
  local win = vim.api.nvim_get_current_win()
  if pane.is_open() then
    pane.show(win, line)
    return
  end
  M.current.mode = "expanded"
  pane.open(line and { buf = vim.api.nvim_win_get_buf(win), line = line } or nil)
  M.redraw_all()
end

--- To the code a thread is about, from whatever window is showing it.
---
--- `before` runs once the thread turns out to have somewhere to go and
--- before anything moves: every window that offers this is a float over
--- the middle of the editor, and closing it is what has to happen first
--- -- `:edit` from inside a float opens the file in the float.
---
--- Returns false for a thread that is about no line, which is not a
--- failure: the comments window lists those beside the ones on code,
--- and pressing the key on one is a fair thing to do.
function M.goto_thread(thread, before)
  if not (thread and thread.path and thread.line) then
    notify("that comment is about no line — it is on the merge request itself")
    return false
  end
  M.goto_file(thread.path, thread.line, before)
  -- The marker, not the number: the number is the forge's, of the
  -- commit the comment was written on, and the marker is where that
  -- line is in the file now.
  local landed = marks.rows(vim.api.nvim_get_current_buf())[thread.line]
  if landed then
    vim.api.nvim_win_set_cursor(0, { landed, 0 })
  end
  -- Going to a thread is asking to be shown it, whichever window asked
  -- -- the every-thread window, the comments window, the quickfix list.
  read_here()
  -- ...and to be shown the code it is about, the way the walk lands:
  -- the whole span in the middle of the window, so that `<CR>` in the
  -- pane on a comment written over twelve lines shows the twelve and
  -- not the last of them at the bottom of the screen.
  local win = vim.api.nvim_get_current_win()
  centre(win, thread.path, thread.line, vim.api.nvim_win_get_cursor(win)[1])
  return true
end

--- To a file of the repository, `path` relative to its root, with the
--- cursor on `line` -- or left where the buffer had it, for a link to
--- the file and not to a line of it. `before` is as `goto_thread` has
--- it, and runs first.
---
--- The trip `goto_thread` makes before it asks to be shown the thread,
--- on its own: a link in a comment to a line of this repository is the
--- same trip with nothing at the end of it but the line.
function M.goto_file(path, line, before)
  if before then
    before()
  end
  -- A buffer that is already open is switched to rather than re-read:
  -- `:edit` on the file you are looking at reloads it, and reloading a
  -- file somebody is halfway through changing is either a refusal or a
  -- loss. Reviewing means editing the code you are reading.
  local full = M.current.root .. "/" .. path
  local bufnr = vim.fn.bufnr(full)
  if bufnr ~= -1 and vim.api.nvim_buf_is_loaded(bufnr) then
    local showing = vim.fn.win_findbuf(bufnr)
    if #showing > 0 then
      vim.api.nvim_set_current_win(showing[1])
    else
      vim.api.nvim_win_set_buf(0, bufnr)
    end
  else
    vim.cmd.edit(vim.fn.fnameescape(full))
  end
  if line then
    local last = vim.api.nvim_buf_line_count(0)
    vim.api.nvim_win_set_cursor(0, { math.min(line, last), 0 })
  end
  return true
end

--- Two URLs for the same repository, near enough.
---
--- `remote.origin.url` and what glab wrote are the same remote spelled
--- two ways: one carries a `.git`, or a trailing slash, or the username
--- glab authenticated as in front of the host -- and none of the three
--- is a different repository. Compared after those come off, and left
--- alone otherwise: an scp-style `git@host:path` has no scheme, and
--- taking `git@` off that one would be taking off part of the address.
local function same_remote(a, b)
  local function bare(u)
    u = u:gsub("%.git$", ""):gsub("/+$", "")
    return (u:gsub("^(%a[%w+.%-]*://)[^/@]*@", "%1"))
  end
  return bare(a) == bare(b)
end

--- What glab wrote in `branch.<name>.remote`, as a name git will take.
---
--- It writes the remote's URL there about as often as its name, and the
--- difference matters twice over: `git fetch <url>` updates no
--- remote-tracking branch, and `--set-upstream-to=<url>/<branch>` is
--- refused outright -- "the requested upstream branch does not exist",
--- which is the whole of this function's reason to exist. So a value
--- that is not already a remote is looked for among the URLs the
--- remotes have.
---
--- `nil` when it belongs to no remote here, which is a branch to leave
--- alone rather than one to guess at.
local function named(git, wrote, cb)
  git({ "config", "--get", ("remote.%s.url"):format(wrote) }, function(res)
    if res.code == 0 and vim.trim(res.stdout or "") ~= "" then
      cb(wrote)
      return
    end
    git({ "config", "--get-regexp", "^remote\\..*\\.url$" }, function(all)
      for line in (all.stdout or ""):gmatch("[^\n]+") do
        local name, url = line:match("^remote%.(.+)%.url%s+(%S+)")
        if name and same_remote(url, wrote) then
          cb(name)
          return
        end
      end
      cb(nil)
    end)
  end)
end

--- Points the branch a checkout left you on at the branch it came
--- from, rather than at the merge request ref glab tracked it against.
---
--- `glab mr checkout` sets `branch.<name>.merge` to
--- `refs/merge-requests/<iid>/head` so that `git pull` follows the
--- merge request. The cost is that there is no remote-tracking ref
--- behind that: git answers "no upstream" to every question about being
--- ahead or behind, and so does everything that reads git -- a
--- statusline, lazygit, which draws such a branch with a question mark
--- where the counts go.
---
--- Only for a merge request from this project, where the two are the
--- same commits under two names. The source branch of one from a fork
--- is not on this remote at all, and a branch of the same name that
--- happens to be is a different branch entirely.
---
--- Best effort and quiet: the remote is read back from what glab just
--- wrote rather than guessed at, and every step of it is allowed to
--- fail -- the review works either way, and this is a convenience for
--- the other tools looking at the same repository.
function M.track(root, mr)
  local branch = mr.source_branch
  if not (require("nemeton.config").glab.track and branch) then
    return
  end
  if
    mr.source_project_id
    and mr.target_project_id
    and mr.source_project_id ~= mr.target_project_id
  then
    return
  end
  local function git(args, cb)
    local cmd = vim.list_extend({ "git" }, args)
    local done = log.exec(cmd, { cwd = root })
    vim.system(cmd, { text = true, cwd = root }, function(res)
      done(res.code, res.stderr)
      cb(res)
    end)
  end
  -- Whichever remote glab used -- read back rather than assumed to be
  -- "origin", and its absence is how "this is not a branch glab checked
  -- out" is told from one that is.
  git({ "config", "--get", ("branch.%s.remote"):format(branch) }, function(res)
    local wrote = vim.trim(res.stdout or "")
    if res.code ~= 0 or wrote == "" then
      return
    end
    named(git, wrote, function(remote)
      if not remote then
        return
      end
      -- The fetch is not the checkout's: glab fetched the merge request
      -- ref, which updates no remote-tracking branch, and it is the
      -- remote-tracking branch that "two ahead, one behind" is counted
      -- against. By name, not by URL: a fetch from a URL writes
      -- FETCH_HEAD and nothing else.
      git({ "fetch", remote, branch }, function()
        git(
          { "branch", ("--set-upstream-to=%s/%s"):format(remote, branch), branch },
          function() end
        )
      end)
    end)
  end)
end

--- The commit the checkout is at, or nil for a directory git has no
--- answer for.
function M.head(root, cb)
  local cmd = { "git", "rev-parse", "HEAD" }
  local done = log.exec(cmd, { cwd = root })
  vim.system(cmd, { text = true, cwd = root }, function(res)
    done(res.code, res.stderr)
    local head = vim.trim(res.stdout or "")
    vim.schedule(function()
      cb(res.code == 0 and head ~= "" and head or nil)
    end)
  end)
end

--- The same, there and then, for a question about to be asked that
--- depends on it: a `rev-parse` is a couple of milliseconds, and the
--- question waiting a round trip on it would be a keypress that did
--- nothing for a moment.
function M.head_now(root)
  local cmd = { "git", "rev-parse", "HEAD" }
  local done = log.exec(cmd, { cwd = root })
  local res = vim.system(cmd, { text = true, cwd = root }):wait()
  done(res.code, res.stderr)
  local head = vim.trim(res.stdout or "")
  return res.code == 0 and head ~= "" and head or nil
end

--- Warns when the local HEAD is not the revision the threads were
--- written against, and writes down which one it is (`M.caught_up`).
---
--- It happens constantly -- someone pushes while you are reviewing --
--- and the consequence is specific: every line number in every thread
--- refers to a file you are no longer looking at. Better to say so than
--- to draw markers next to the wrong code. `quiet` writes it down and
--- says nothing, for a review that was not checked out.
function M.check_head(root, mr, quiet)
  M.head(root, function(head)
    mr.local_head = mr.local_head or head
    local head_sha = mr.diff_refs and mr.diff_refs.head_sha
    if quiet or not (head and head_sha) or head == head_sha then
      return
    end
    notify(
      ("local HEAD (%s) is not the MR head (%s) — thread lines may be off"):format(
        head:sub(1, 8),
        head_sha:sub(1, 8)
      ),
      vim.log.levels.WARN
    )
  end)
end

--- `cb()` once the review is anchored where the checkout is: called
--- before a comment's position is worked out.
---
--- The diff refs are the forge's as the review opened, and the
--- checkout moves under them -- a pull in a terminal, a `glab mr
--- checkout` of the same branch -- without the review being told. A
--- comment written on a line a pulled commit changed, sent with the
--- head from before it, is a comment GitLab puts on an old version of
--- the diff. So when HEAD is not the commit it was, the merge request
--- is asked for again first; when it is, nothing is asked and `cb`
--- runs at once, which is every comment but the first after a pull.
---
--- Synchronous on that path, which is the reason for the `wait`: a
--- `git rev-parse` is a couple of milliseconds, and a composer that
--- opened a round trip late on every comment would be worse than one
--- that opens a couple of milliseconds late.
function M.caught_up(cb)
  local mr = M.current
  local cmd = { "git", "rev-parse", "HEAD" }
  local done = log.exec(cmd, { cwd = mr.root })
  local res = vim.system(cmd, { text = true, cwd = mr.root }):wait()
  done(res.code, res.stderr)
  local head = res.code == 0 and vim.trim(res.stdout or "") or ""
  if head == "" or head == mr.local_head or not mr.local_head then
    mr.local_head = mr.local_head or (head ~= "" and head or nil)
    return cb()
  end
  mr.local_head = head
  notify("HEAD moved — asking for !" .. mr.iid .. " as it now stands")
  M.refresh_mr(function(data, err)
    if M.current ~= mr then
      return
    end
    if not data then
      notify(
        "could not ask for !"
          .. mr.iid
          .. " again, anchoring to its head as it was: "
          .. tostring(err),
        vim.log.levels.WARN
      )
    elseif head ~= (mr.diff_refs or {}).head_sha then
      -- Behind the forge, or ahead of it: either way the lines you are
      -- reading are not the ones the comment will be numbered against.
      notify(
        ("local HEAD (%s) is not the MR head (%s) — the comment may land on another line"):format(
          head:sub(1, 8),
          ((mr.diff_refs or {}).head_sha or "?"):sub(1, 8)
        ),
        vim.log.levels.WARN
      )
    end
    cb()
  end)
end

function M.close()
  if not M.current then
    return
  end
  visited(M.current)
  M.current = nil
  blobs, fetching, shifts = {}, {}, {}
  require("nemeton.pane").close()
  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    marks.clear(bufnr)
  end
  notify("closed")
end

--- Comments on or off. The threads stay fetched either way: this is a
--- redraw, and it has to be instant, because it is pressed to read the
--- code underneath and pressed again a second later.
function M.toggle()
  if not M.current then
    notify("no merge request open", vim.log.levels.WARN)
    return
  end
  M.current.mode = M.current.mode == "off" and "signs" or "off"
  -- Comments off is comments off: the pane is the conversations, and
  -- the key that takes them away takes it with them.
  require("nemeton.pane").close()
  M.redraw_all()
  return M.current.mode
end

--- The conversations themselves rather than only a mark in the gutter:
--- in a pane beside the code, on the side `comments.expand` says.
---
--- ...and, with the pane already open and the cursor standing inside a
--- conversation that is not the one in it, the key that means "show me
--- the conversations" means that one. The pane holds still while the
--- cursor wanders -- which is the whole of why it is pleasant to read
--- beside -- so there has to be a way of saying "this one now", and
--- the key that is already in the hand for it is the one that opened
--- the pane. Closing it and opening it again on the comment you were
--- already standing on is two keypresses for something asked once.
---
--- Pressed anywhere else -- on the conversation already being read, on
--- a line with none, inside the pane itself -- it is the toggle it has
--- always been.
function M.toggle_expanded()
  if not M.current then
    notify("no merge request open", vim.log.levels.WARN)
    return
  end
  local pane = require("nemeton.pane")
  if M.current.mode == "expanded" and pane.switch() then
    return M.current.mode
  end
  -- Which way it goes is read off the screen, not off the mode: the
  -- mode is a record of the pane, and where the two disagree -- a pane
  -- that went away without saying so, or one left up by something that
  -- forgot it -- the key is pressed at what is in front of you.
  if pane.is_open() then
    pane.close()
    M.current.mode = "signs"
  else
    pane.open()
    M.current.mode = "expanded"
  end
  M.redraw_all()
  return M.current.mode
end

--- The threads under the cursor, in the current window.
function M.threads_at_cursor()
  local bufnr = vim.api.nvim_get_current_buf()
  local by_line = M.by_line(bufnr)
  if not by_line then
    return {}
  end
  local row = vim.api.nvim_win_get_cursor(0)[1]
  return marks.threads_at(bufnr, row, by_line)
end

--- Whether the walk stops at a settled conversation too. Off unless
--- `comments.walk_resolved` says otherwise, and changed for the rest of
--- the editor session from the pane, whose header says which it is.
function M.walks_resolved()
  if M.walk_resolved == nil then
    return require("nemeton.config").comments.walk_resolved and true or false
  end
  return M.walk_resolved
end

--- ...and at a conversation on the merge request as a whole. On unless
--- `comments.walk_overall` says otherwise, and changed the same way.
function M.walks_overall()
  if M.walk_overall == nil then
    return require("nemeton.config").comments.walk_overall ~= false
  end
  return M.walk_overall
end

--- ...and at a conversation of yours that somebody else resolved, when
--- it does not stop at the resolved ones anyway. On unless
--- `comments.walk_mine_resolved` says otherwise, and changed the same
--- way.
function M.walks_mine_resolved()
  if M.walk_mine_resolved == nil then
    return require("nemeton.config").comments.walk_mine_resolved ~= false
  end
  return M.walk_mine_resolved
end

--- ...and only at the conversations you started, out of those the rest
--- lets through. Off unless `comments.walk_started` says otherwise, and
--- changed the same way.
function M.walks_started()
  if M.walk_started == nil then
    return require("nemeton.config").comments.walk_started and true or false
  end
  return M.walk_started
end

--- ...and in which order: `"owed"`, what is waiting on you first, or
--- `"file"`, the order of the files. `comments.walk_order` to start
--- with, and changed the same way.
function M.walk_order()
  if M.walk_by == nil then
    return require("nemeton.config").comments.walk_order == "file" and "file" or "owed"
  end
  return M.walk_by
end

--- Says what the walk stops at, for the rest of the editor session:
--- `{ resolved = bool, overall = bool, mine = bool, started = bool,
--- order = string }`. `mine`, `started` or `order` left out keeps what
--- it was.
function M.set_walk(on)
  M.walk_resolved = on.resolved and true or false
  M.walk_overall = on.overall and true or false
  if on.mine ~= nil then
    M.walk_mine_resolved = on.mine and true or false
  end
  if on.started ~= nil then
    M.walk_started = on.started and true or false
  end
  if on.order ~= nil then
    M.walk_by = on.order == "file" and "file" or "owed"
  end
  require("nemeton.pane").redraw()
end

--- Every stop `]r` makes, in the order it makes them: what is waiting
--- on you first (`threads.owed`), and within each of those the
--- conversations on the merge request as a whole, then by file, then
--- by row. A review is walked to be unblocked, and the reply somebody
--- is waiting on in the last file is worth more than the first file's
--- conversation you already answered. `M.walk_order() == "file"` drops
--- the first of those, for a pass that reads the change top to bottom.
---
--- The overall ones first because they are what a review is opened
--- with -- "why is this split in two", "can this wait for the next
--- release" -- and are answered before the code is, if at all. They
--- move no cursor: there is no line to put it on, and the pane is
--- where they are read.
---
--- Not the overall ones at all where `M.walks_overall()` says so: a
--- pass over the code is a pass over the code.
---
--- Unresolved only, unless `M.walks_resolved()`. `]r` is how a reviewer
--- walks a review, and a settled conversation is, most of the time,
--- not a stop on that walk -- it is history, still drawn in the gutter
--- for whoever wants to read it. Most of the time: reading what was
--- settled is how you find out what a second pass has to check, and
--- that is what the toggle is for. An unsent comment of your own is
--- always a stop: it is owed a send. So, unless `M.walks_mine_resolved()`
--- says not, is a conversation you started that somebody else resolved:
--- settled for them, but you have not seen how.
---
--- Where `M.walks_started()` says so, only the ones you started, and
--- that goes for all of the above: an unsent reply in somebody else's
--- conversation is not a stop then. Until the forge has said who you
--- are nothing is narrowed, since an empty walk would read as a review
--- with nothing left in it.
---
--- By the row the marker is on now, not the line the thread was written
--- against. An edit above a thread moves its marker and not the index,
--- and a walk ordered by the index lands beside the markers and then
--- steps over the next one from there. Threads pinned past the end of a
--- file that has since got shorter share one row, and are kept apart by
--- the line they were written on.
---
--- A thread on a file that is not on disk -- one written against a
--- file the branch no longer has -- is not a stop. There is nowhere to
--- put the cursor, and `:edit` on it would answer the key with an
--- empty buffer.
local function stops()
  local walk_settled = M.walks_resolved()
  local me = M.walks_mine_resolved() and M.current.me or nil
  local owner = M.current.me
  local only_started = M.walks_started() and owner ~= nil
  local function owed(list)
    for _, t in ipairs(list) do
      local due = walk_settled
        or not t.resolved
        or threads.unsent(t)
        or threads.resolved_by_other(t, me)
      if due and (not only_started or threads.started_by(t, owner)) then
        return true
      end
    end
    return false
  end

  local function rank(list)
    local best = math.huge
    for _, t in ipairs(list) do
      if owed({ t }) then
        best = math.min(best, threads.owed(t, owner))
      end
    end
    return best
  end

  local out = {}
  local overall = M.walks_overall() and { M.current.overview or {}, M.current.draft_overview or {} }
    or {}
  for _, list in ipairs(overall) do
    for _, t in ipairs(list) do
      if owed({ t }) then
        table.insert(out, { thread = t, rank = rank({ t }) })
      end
    end
  end

  local open = {}
  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(bufnr) then
      local path = M.relpath(bufnr)
      if path then
        open[path] = bufnr
      end
    end
  end

  local root = M.root()
  local code = {}
  for path, by_line in pairs(M.current.by_file or {}) do
    if root and vim.uv.fs_stat(root .. "/" .. path) then
      local bufnr = open[path]
      local rows = bufnr and marks.rows(bufnr) or {}
      local last = bufnr and vim.api.nvim_buf_line_count(bufnr) or math.huge
      for line, at in pairs(by_line) do
        if owed(at) then
          table.insert(code, {
            path = path,
            line = line,
            row = rows[line] or math.min(line, last),
            rank = rank(at),
          })
        end
      end
    end
  end
  table.sort(code, function(a, b)
    if a.path ~= b.path then
      return a.path < b.path
    end
    if a.row ~= b.row then
      return a.row < b.row
    end
    return a.line < b.line
  end)
  out = vim.list_extend(out, code)
  if M.walk_order() == "owed" then
    -- Stable on the order above: a tie in rank is the file order.
    for i, s in ipairs(out) do
      s.at = i
    end
    table.sort(out, function(a, b)
      if a.rank ~= b.rank then
        return a.rank < b.rank
      end
      return a.at < b.at
    end)
  end
  return out
end

--- Where the cursor was when the walk last landed on a conversation on
--- the merge request as a whole, which moves no cursor: see `standing`.
local left_at

--- Which stop the walk is standing on, if it is standing on one: the
--- one the pane holds, while the cursor is still where the walk left
--- it. The pane holds still while the cursor wanders, so a cursor that
--- has wandered off is asked instead -- see `M.jump`. That goes for a
--- conversation on no line too: the cursor did not move to get there,
--- so one that has moved since has gone somewhere to walk on from.
local function standing(list, path, row)
  local pane = require("nemeton.pane")
  local at = pane.is_open() and pane.at
  if not at then
    return nil
  end
  if at.thread and path then
    if
      not left_at
      or left_at.thread ~= at.thread
      or left_at.buf ~= vim.api.nvim_get_current_buf()
      or left_at.row ~= row
    then
      return nil
    end
  end
  for i, s in ipairs(list) do
    if at.thread then
      if s.thread and s.thread.id == at.thread then
        return i
      end
    elseif
      s.path
      and s.path == path
      and s.line == at.line
      and s.row == row
      and at.buf == vim.api.nvim_get_current_buf()
    then
      return i
    end
  end
  return nil
end

--- The next thread still owed something, in `dir` (1 or -1), wrapping.
--- Returns the line it landed on -- true for a conversation on no line
--- -- or nil when the merge request has no stop to make.
---
--- Across files, not just down this one. A review is a walk through a
--- change, and the change is not one file: `]r` stopping at the last
--- comment in app.lua and then going back to the first one in app.lua
--- is a key that says "you are done here" when there are eleven threads
--- in the next file. What it means is "the next thing owed an answer",
--- and the file that is in is a detail.
---
--- From the stop the pane is holding where there is one, and from the
--- cursor otherwise. The pane is the walk's memory: a conversation on
--- the merge request as a whole has no row for the cursor to be on,
--- and two threads pinned to one row are one row to a cursor.
---
--- The jump goes through `m'` and `:edit`, so it lands in the jumplist:
--- `<C-o>` is how you get back from a key that moved the whole window
--- somewhere else, and a jump that cannot be undone is one people learn
--- not to press.
function M.jump(dir)
  if not M.current or M.current.mode == "off" then
    return nil
  end
  local list = stops()
  if #list == 0 then
    return nil
  end

  -- Where the walk is now. A buffer that is not a file of this
  -- repository -- the quickfix window, a terminal -- is before the
  -- first stop rather than nowhere: the key still has an obvious next.
  local path = M.relpath(vim.api.nvim_get_current_buf())
  local row = path and vim.api.nvim_win_get_cursor(0)[1] or 0

  local target
  local i = standing(list, path, row)
  local by_owed = M.walk_order() == "owed"
  if not i and path and by_owed then
    -- Ordered by what is owed, on a marker the walk goes on from it.
    for j, s in ipairs(list) do
      if s.path == path and s.row == row then
        i = j
        break
      end
    end
  end
  if i then
    target = list[(i - 1 + dir) % #list + 1]
  elseif not path then
    target = dir > 0 and list[1] or list[#list]
  else
    -- Anywhere else the cursor says where to start, whatever the
    -- order: `[r` is the conversation above where you are, and one
    -- that is the most owed but three files away is not that. From
    -- there the walk goes on in its own order.
    if by_owed then
      list = vim.list_slice(list)
      table.sort(list, function(a, b)
        return a.at < b.at
      end)
    end
    -- The overall conversations are before every file.
    local function after(s)
      return s.path and (s.path > path or (s.path == path and s.row > row))
    end
    local function before(s)
      return not s.path or s.path < path or (s.path == path and s.row < row)
    end
    if dir > 0 then
      for _, s in ipairs(list) do
        if after(s) then
          target = s
          break
        end
      end
      target = target or list[1]
    else
      for j = #list, 1, -1 do
        if before(list[j]) then
          target = list[j]
          break
        end
      end
      target = target or list[#list]
    end
  end

  if target.thread then
    local pane = require("nemeton.pane")
    local at = { thread = target.thread.id }
    left_at = { thread = at.thread, buf = vim.api.nvim_get_current_buf(), row = row }
    if pane.is_open() then
      pane.at = at
      pane.render()
    else
      M.current.mode = "expanded"
      pane.open(at)
      M.redraw_all()
    end
    return true
  end

  vim.cmd("normal! m'")
  if target.path ~= path then
    vim.cmd.edit(vim.fn.fnameescape(M.root() .. "/" .. target.path))
  end
  local win = vim.api.nvim_get_current_win()
  local bufnr = vim.api.nvim_get_current_buf()
  -- Asked again: the file may only now be open, and its markers only
  -- now drawn.
  local landed = marks.rows(bufnr)[target.line]
    or math.min(target.line, vim.api.nvim_buf_line_count(bufnr))
  vim.api.nvim_win_set_cursor(win, { landed, 0 })
  -- The walk is what the pane reads: it holds still while the cursor
  -- wanders through the code, and moves when the reviewer says "the
  -- next thing owed an answer" -- and opens on that, if it was shut.
  read_here(target.line)
  centre(win, target.path, target.line, landed)
  return target.line
end

--- Another conversation on the line `thread` is on that is still open,
--- if there is one.
function M.open_beside(thread)
  for _, by_line in pairs(M.current and M.current.by_file or {}) do
    for _, list in pairs(by_line) do
      if vim.tbl_contains(list, thread) then
        for _, t in ipairs(list) do
          if t ~= thread and not t.resolved then
            return t
          end
        end
        return nil
      end
    end
  end
  return nil
end

--- `]r` from wherever the review is being read: the window the cursor
--- is in, or, in the pane, the window the pane was opened from -- the
--- pane has no cursor on the code to walk, and its own `]r` makes the
--- same trip.
function M.walk_on()
  local pane = require("nemeton.pane")
  local win = vim.api.nvim_get_current_win()
  if win == pane.win and pane.source and vim.api.nvim_win_is_valid(pane.source) then
    return vim.api.nvim_win_call(pane.source, function()
      return M.jump(1)
    end)
  end
  return M.jump(1)
end

return M
