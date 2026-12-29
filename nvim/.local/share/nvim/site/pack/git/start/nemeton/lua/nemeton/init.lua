-- nemeton: review merge requests where you read the code.
--
--   :Nemeton                open the merge request list
--   :Nemeton open 42        check !42 out and load its threads
--   :Nemeton description    what it says it is for
--   :Nemeton notes          every thread on it, whole
--   :Nemeton comment        a new thread on the line under the cursor
--   :Nemeton reply          a reply into the thread under the cursor
--
-- The commands and the Lua functions are not two ways to do one thing. A
-- command is what you type when you know the number; a function is what
-- a keymap calls, and every one of these is pressed dozens of times in a
-- review.

local config = require("nemeton.config")
local glab = require("nemeton.glab")
local marks = require("nemeton.marks")
local session = require("nemeton.session")
local threads = require("nemeton.threads")

local M = {}

-- vim.system, vim.ui.open and extmark `sign_text` are all 0.10-or-later,
-- and none of them degrade: on anything older this errors rather than
-- doing less.
local FLOOR = { 0, 10, 0 }

local function supported()
  local v = vim.version()
  return vim.version.ge({ v.major, v.minor, v.patch }, FLOOR)
end

--- Every entry point that needs a merge request open goes through this,
--- so "there is nothing to do that to" is said once and said the same
--- way each time.
local function with_session(fn)
  return function(...)
    if not session.current then
      session.notify("no merge request open — :Nemeton to pick one", vim.log.levels.WARN)
      return
    end
    return fn(...)
  end
end

--- Wires the plugin if nothing has yet.
---
--- `setup{}` is how a plugin manager passes a table in, and it is also
--- the only thing that creates the autocommands and the highlight
--- groups. Nobody has to call it: the command and the global key are
--- registered without loading anything, so the first of them to be used
--- is the moment the rest has to exist.
local wired = false

local function ready()
  if not wired then
    M.setup()
  end
end

function M.list()
  ready()
  require("nemeton.list").open()
end

--- The project's issues, searched as you type. Not `with_session`
--- either: they are the project's.
function M.issues()
  ready()
  require("nemeton.issue_list").open()
end

--- Your to-do list on the forge, a kind at a time. Not `with_session`:
--- it is yours, across every project.
function M.todos()
  ready()
  require("nemeton.todos").open()
end

--- The open merge requests you are in, across every project. Not
--- `with_session`: like the to-do list, it is yours.
function M.involved()
  ready()
  require("nemeton.involved").open()
end

-- What the issue prompt completes over: the issues the cache has, as it
-- had them when the prompt opened.
local issue_store = nil

--- The issues the prompt offers for what has been typed, for `v:lua`:
--- the search the list runs (`nemeton.issues`), over the open ones
--- unless it says otherwise, best first -- so "proxy" offers the proxy
--- one, and `assignee:@me` the ones that are yours.
function M.issue_omnifunc(findstart, base)
  if findstart == 1 then
    return 0
  end
  if not issue_store then
    return {}
  end
  local text = vim.trim(base or "")
  -- An answer already chosen out of the menu is a number and a title:
  -- that is the issue, not a search for its title.
  if text:match("^#?%d+%s%s") then
    return {}
  end
  local out = {}
  for _, hit in ipairs(require("nemeton.issues").search(issue_store, text, { state = "opened" })) do
    table.insert(out, ("%d  %s"):format(hit.issue.iid, hit.issue.title))
    if #out >= 50 then
      break
    end
  end
  return out
end

--- Which issue to open, asked rather than typed: `:Nemeton issue 12`
--- for the one you know the number of, and this for "the proxy one".
--- Up on the keypress, on what the cache has; the number is taken off
--- the front of whatever comes back, so `12`, `#12` and a row of the
--- menu accepted whole are one answer.
function M.ask_issue()
  ready()
  local root = session.root()
  if not root then
    session.notify("not inside a git repository", vim.log.levels.ERROR)
    return
  end
  local cache = require("nemeton.issue_cache")
  issue_store = cache.peek(root)
  local prompt = require("nemeton.prompt")
  prompt.open({
    title = "open issue",
    omnifunc = "v:lua.require'nemeton'.issue_omnifunc",
    items = function(line)
      return M.issue_omnifunc(0, line)
    end,
  }, function(answer)
    answer = vim.trim(answer or "")
    local iid = tonumber(answer:match("^#?(%d+)"))
    if not iid then
      if answer ~= "" then
        session.notify("no issue number in " .. answer, vim.log.levels.WARN)
      end
      return
    end
    require("nemeton.issue").open(iid)
  end)
  -- ...and read off the disk, where this editor has not yet, with the
  -- menu put up again on it; the forge is asked behind that, as the
  -- list asks it.
  cache.get(root, function(store)
    issue_store = store
    prompt.refresh()
    cache.sync(root, nil, function()
      issue_store = cache.peek(root)
      prompt.refresh()
    end)
  end)
end

--- Issue `iid` of this project, in a tab of its own, or the prompt that
--- asks which. Not `with_session`: an issue is the project's, and needs
--- no review open to be read.
function M.issue(iid)
  ready()
  if not tonumber(iid) then
    return M.ask_issue()
  end
  return require("nemeton.issue").open(iid)
end

-- What the prompt below completes over, from the fetch that opened it.
-- Module-local because `vim.fn.input`'s completion is the name of a
-- function, and a name has nowhere to carry a list.
local candidates = {}

--- The merge requests the prompt offers, for `v:lua`.
---
--- Offered for what a row contains as well as for what it starts with,
--- like the names in the composer: somebody typing `proxy` is reaching
--- for the proxy one and does not know its number, which is the whole
--- reason they are at this prompt.
function M.complete_open(arg_lead)
  return vim.tbl_filter(function(row)
    return arg_lead == "" or row:find(arg_lead, 1, true) ~= nil
  end, candidates)
end

--- The same rows, for the window that asks |nemeton-prompt|: the whole
--- line is the word, since what is being typed is an answer and not a
--- word in a sentence.
function M.open_omnifunc(findstart, base)
  if findstart == 1 then
    return 0
  end
  return M.complete_open(base or "")
end

--- The rows the prompt completes over, out of whole merge requests.
local function rows_of(mrs)
  local out = {}
  for _, mr in ipairs(mrs or {}) do
    table.insert(out, ("%d  %s"):format(mr.iid, mr.title or ""))
  end
  return out
end

--- Which merge request to open, asked rather than typed.
---
--- `:Nemeton open 42` is what you type when you know the number. This
--- is the other half of it: you know it is "the proxy one", and the
--- number is the thing you would have to go and look up. The queue
--- answers that too -- it is a window of rows to pick from -- but a
--- window is the long way round for a reviewer who already knows which
--- one and only wants it open.
---
--- The number is taken off the front of whatever comes back, so a
--- candidate accepted whole and a number typed over the top of it are
--- the same answer. `!7` too, which is how the forge writes one and so
--- how it arrives pasted from somewhere else.
---
--- The window opens before the forge is asked, not after |nemeton-open|.
--- It used to be the other way round -- the list is what the prompt is
--- for, so it waited for one -- and the result was a key that did
--- nothing for a second or five while a subprocess talked to a server,
--- which is the long way round this exists to avoid. So it comes up on
--- what was open last time |nemeton-seen|, immediately, and the fetch
--- that goes out behind it replaces the list under the menu when it
--- lands.
function M.ask_open(opts)
  ready()
  local root = session.root()
  if not root then
    session.notify("not inside a git repository", vim.log.levels.ERROR)
    return
  end
  local seen = require("nemeton.seen")
  local prompt = require("nemeton.prompt")
  -- What was written down last time, which is the list until the forge
  -- says otherwise -- and nothing at all on a repository this plugin
  -- has never opened, where the prompt is still a prompt and the number
  -- can still be typed.
  candidates = rows_of(seen.get(root))
  local warm = #candidates

  -- A window of this plugin's own and not `vim.ui.input`
  -- |nemeton-prompt|: the list is the whole reason this asks rather
  -- than opening the queue, and `completion` is the half of that hook's
  -- contract half its replacements quietly drop. Here the menu is up
  -- before a key is pressed -- which for "which one was the proxy one?"
  -- is the question already answered.
  prompt.open({
    title = "open merge request",
    omnifunc = "v:lua.require'nemeton'.open_omnifunc",
    items = function(line)
      return M.open_omnifunc(0, line)
    end,
  }, function(answer)
    answer = vim.trim(answer or "")
    local iid = tonumber(answer:match("^!?(%d+)"))
    if not iid then
      if answer ~= "" then
        session.notify("no merge request number in " .. answer, vim.log.levels.WARN)
      end
      return
    end
    M.open(iid, opts)
  end)

  glab.mr_list(root, nil, function(mrs, err)
    if not mrs then
      -- Loud where there was nothing to offer, because then the prompt
      -- is a prompt with no list behind it and the reader should know
      -- why. Quiet where there was: the menu is answering, it is only
      -- answering out of yesterday.
      session.notify(
        "could not list merge requests: " .. tostring(err),
        warm > 0 and vim.log.levels.WARN or vim.log.levels.ERROR
      )
      return
    end
    candidates = rows_of(mrs)
    seen.set(root, mrs)
    -- ...and under the menu, where the prompt is still open on the list
    -- this replaces.
    prompt.refresh()
  end)
end

--- `opts.on_open` / `opts.on_error` are the list's: it keeps its window
--- up, saying what it is waiting for, until one of them fires.
---
--- Without a number it asks for one. `:Nemeton open` used to open the
--- queue, which is what `:Nemeton` on its own already does.
function M.open(iid, opts)
  ready()
  iid = tonumber(iid)
  if not iid then
    return M.ask_open(opts)
  end
  opts = opts or {}
  session.open(iid, {
    on_open = function()
      M.attach_all()
      if opts.on_open then
        opts.on_open()
      end
    end,
    on_error = opts.on_error,
  })
end

--- The review of `iid`, opened with nothing said about it: the merge
--- request the branch the editor started on was last known to have
--- (`seen.here`). On the branch already, so nothing is checked out.
--- What is shown first is what the forge answered last time, where
--- that was kept (`snapshot.lua`), and the forge's answer replaces it
--- as it lands -- or takes it down again, if the merge request has
--- been merged, closed or moved off the branch since.
function M.resume(iid, branch, root)
  ready()
  if session.current then
    return
  end
  root = root or session.root()
  session.open(iid, {
    checkout = false,
    quiet = true,
    branch = branch,
    snapshot = root and require("nemeton.snapshot").read(root, iid, branch),
    on_open = M.attach_all,
    on_gone = function(why)
      M.close()
      session.notify(why .. " — its review is closed", vim.log.levels.WARN)
    end,
  })
end

function M.close()
  M.detach_all()
  session.close()
end

M.toggle = session.toggle
M.expand = session.toggle_expanded
M.refresh = function()
  if not session.current then
    return
  end
  local spin = require("nemeton.spin")
  local done = spin.after(2, spin.busy(0))
  session.refresh(done)
  session.refresh_mr(done)
end

M.peek = with_session(function()
  local at = session.threads_at_cursor()
  if #at == 0 then
    session.notify("no thread on this line")
    return
  end
  require("nemeton.peek").show(at)
end)

M.next = with_session(function()
  session.jump(1)
end)
M.prev = with_session(function()
  session.jump(-1)
end)

--- Picks one thread out of the several that can sit on a line, then
--- calls `fn(thread)`. Silent when there is exactly one, which is the
--- overwhelmingly common case -- a prompt you always answer the same
--- way is a prompt that should not have been asked.
local function pick_thread(fn)
  local at = session.threads_at_cursor()
  if #at == 0 then
    session.notify("no thread on this line", vim.log.levels.WARN)
    return
  end
  if #at == 1 then
    return fn(at[1])
  end
  vim.ui.select(at, {
    prompt = "thread",
    format_item = function(t)
      return ("%s: %s"):format(
        t.notes[1].author,
        vim.split(threads.drawn(t.notes[1].body), "\n", { plain = true })[1]
      )
    end,
  }, function(choice)
    if choice then
      fn(choice)
    end
  end)
end

--- Where a comment is going, as a reviewer would say it: "app.lua:12",
--- or "app.lua:12-15" when it is about more than one line.
local function span(path, first, last)
  if last > first then
    return ("%s:%d-%d"):format(path, first, last)
  end
  return ("%s:%d"):format(path, first)
end

-- What a row of blank lines beside the branch's own gets said of it.
local PADDING = "that row is padding — the old side has no line there"

--- What rows `first`..`last` of a buffer show, for the verbs that act on
--- the line under the cursor:
---
---   `path`           the file, as the forge names it
---   `side`           "new" or "old": which file the lines are lines of
---   `first`, `last`  those lines. The rows, but for an old side laid out
---                    against the branch: a side-by-side diff pads the old
---                    revision with blank rows where the branch has lines
---                    it has not. Padding at either end of a selection is
---                    stepped over
---   `sha`            the revision, where it is not the branch
---   `commit`         the one commit whose change is being read, where it
---                    is not the merge request's as a whole
---
--- A revision is asked about first. Something that says outright "this
--- buffer is src/app.lua at a1b2c3d4" -- the plugin that drew it, your
--- own `comments.old_side`, or the buffer's own `b:nemeton_old` -- knows
--- better than a file name does, and a buffer of a revision is usually
--- not a file in the repository at all. And the plugin before your
--- `comments.old_side`, which has no way of saying that the old side it
--- names is one commit's.
---
--- Nil and a sentence for a buffer there is nothing to be said about,
--- which the caller says out loud: a key pressed in the wrong window
--- should explain itself rather than do nothing.
local function reading(bufnr, first, last)
  local at = session.revision(bufnr, first, last)
  if at then
    if not at.first then
      return nil, PADDING
    end
    -- The revision the merge request is compared with is its old side,
    -- and any other a commit: its copy of the file, or what was there
    -- before it.
    local whole = not at.change and session.against(at.sha)
    at.side = (whole or at.change) and "old" or "new"
    at.commit = not whole and (at.change or at.sha) or nil
    return at
  end

  local old = session.old_side(bufnr)
  if not old then
    local path = session.relpath(bufnr)
    if not path then
      return nil, "this buffer is not a file in the repository"
    end
    return { path = path, side = "new", first = first, last = last }
  end
  -- A revision that is not the one the review compares with is a
  -- revision no thread can be anchored to. With no review open there
  -- is nothing to compare with, and a link to it is a link to it.
  if session.current and not session.against(old.sha) then
    return nil,
      ("that buffer is %s at %s, which is not what this merge request is compared with"):format(
        old.path,
        old.sha:sub(1, 8)
      )
  end
  local from, to = first, last
  if old.line then
    from, to = nil, nil
    for row = first, last do
      local line = old.line(row)
      if line then
        from, to = from or line, line
      end
    end
  end
  if not from then
    return nil, PADDING
  end
  return { path = old.path, side = "old", sha = old.sha, first = from, last = to }
end

--- The line under the cursor, as a link to it on the forge.
---
--- What you paste into a comment to point at code the comment is not
--- on: "the same thing we did in src/parse.lua:88". GitLab's own copy
--- permalink is three clicks into a page you are not reading, and this
--- is a key on the line you are already standing on.
---
--- Over a selection it links to the span, which is what GitLab draws as
--- a block of highlighted lines. Nothing is opened and nothing is
--- posted: it goes to the clipboard, because pasting it is the next
--- thing that happens to it -- into a comment here, or into a message
--- to somebody somewhere else.
---
--- With no review open as well -- the one verb here that is. The page
--- it links to is the project's and not a merge request's, and the
--- line somebody wants to point at from a chat window is on whatever
--- they happen to be reading. So the project is asked of the forge,
--- once, and the revision is the checkout's own HEAD: the commit the
--- line is being read at, which is what a permalink is for. A HEAD
--- the forge has not been sent is a link that works once it has.
--- A permalink to `first`..`last` of the file in `bufnr`, worked out the
--- way the link key works it out: `cb(url, path)`, or `cb(nil, why)`.
local function permalink(bufnr, first, last, cb)
  local at, why = reading(bufnr, first, last)
  if not at then
    cb(nil, why)
    return
  end
  local path, sha = at.path, at.sha
  first, last = at.first, at.last
  local follow = require("nemeton.follow")
  -- On the old side, a link against the revision that buffer is
  -- showing: the line numbers are that file's, and against the head
  -- they would point at whatever happens to be there now.
  if session.current then
    local url = follow.line_link(path, first, last, sha)
    cb(url, url and path or "no page to link to — the merge request has no url")
    return
  end
  local root = session.root()
  require("nemeton.glab").project_url(root, function(project, err)
    if not project then
      cb(nil, "no page to link to — " .. (err or "the forge did not say which project this is"))
      return
    end
    if sha then
      cb(follow.line_link(path, first, last, sha, project), path)
      return
    end
    session.head(root, function(head)
      local url = head and follow.line_link(path, first, last, head, project)
      cb(url, url and path or "no page to link to — this checkout is at no commit")
    end)
  end)
end

--- The push of the branch's merge request you last reviewed, for
--- another plugin to offer as a base to compare from: `{ sha, at, iid,
--- label }`, or nil.
---
--- `dir` is anywhere in the repository, the current directory when
--- nil. Off the disk and nothing else (`seen.lua`), so it answers at
--- once and with no review open -- it is what the last review of the
--- merge request found the forge saying: your newest comment or
--- approval, and the head it was written on.
function M.reviewed(dir)
  local seen = require("nemeton.seen")
  local iid, root = seen.here(dir)
  local last = iid and seen.last_review(root, iid)
  if not last then
    return nil
  end
  local ago = require("nemeton.detail").ago(last.at)
  return {
    sha = last.sha,
    at = last.at,
    iid = iid,
    label = ("last reviewed !%d%s"):format(iid, ago ~= "" and (" · " .. ago) or ""),
  }
end

--- The branches the forge protects on this repository's project, the
--- default branch first, for another plugin to offer as a base to
--- compare against: `cb({ name, ... })`, `{}` for none or no answer.
---
--- `dir` is anywhere in the repository, the current directory when
--- nil. The answer kept from last time comes back at once, and the
--- forge is asked again once per session (`protected.lua`); only a
--- repository never asked about waits on it.
function M.protected_branches(dir, cb)
  local found = vim.fs.root(dir or vim.fn.getcwd(), ".git")
  local root = found and vim.uv.fs_realpath(found)
  if not (root and require("nemeton.glab").available()) then
    cb({})
    return
  end
  require("nemeton.protected").get(root, cb)
end

function M.link(first, last)
  ready()
  first = first or vim.api.nvim_win_get_cursor(0)[1]
  last = math.max(last or first, first)
  permalink(vim.api.nvim_get_current_buf(), first, last, function(url, path_or_why)
    if not url then
      session.notify(path_or_why, vim.log.levels.WARN)
      return
    end
    require("nemeton.follow").copy(url)
    session.notify(span(path_or_why, first, last) .. " — link copied")
  end)
end

--- A window for an issue of your own. Over `first`..`last` -- a range
--- or a selection -- its description starts with a link to those lines
--- and the lines themselves, fenced in the language of the buffer: what
--- an issue filed from the code it is about begins with.
function M.new_issue(first, last)
  ready()
  local create = require("nemeton.issue_create")
  if not first then
    return create.open()
  end
  local bufnr = vim.api.nvim_get_current_buf()
  last = math.max(last or first, first)
  local lines = vim.api.nvim_buf_get_lines(bufnr, first - 1, last, false)
  -- The buffer's filetype, or what its name says where nothing has set
  -- one: a fence with no language is a block of one colour on the page.
  local fence = vim.bo[bufnr].filetype
  if not fence or fence == "" then
    fence = vim.filetype.match({ buf = bufnr }) or ""
  end
  permalink(bufnr, first, last, function(url, path_or_why)
    local body = {}
    if url then
      vim.list_extend(body, { url, "" })
    else
      -- The lines without the link, and why: an issue about some code
      -- is still worth filing with the code in it.
      session.notify(path_or_why, vim.log.levels.WARN)
    end
    table.insert(body, "```" .. fence)
    vim.list_extend(body, lines)
    table.insert(body, "```")
    create.open({ description = table.concat(body, "\n") })
  end)
end

--- A new thread against the line under the cursor, or against the lines
--- of a visual selection.
---
--- The line is taken from the cursor, not from a diff hunk: you comment
--- on the code you are reading, and whether that line happens to be part
--- of the change is GitLab's business, not the editor's. (GitLab refuses
--- a position on a line outside the diff, and says so; that message is
--- passed through rather than pre-empted.)
---
--- A selection is anchored to its *last* line, which is where GitLab
--- puts a multi-line thread and where the reviewer's cursor already is.
local function comment_on(bufnr, first, last)
  local at, why = reading(bufnr, first, math.max(last or first, first))
  if not at then
    session.notify(why, vim.log.levels.WARN)
    return
  end
  local path, side, commit = at.path, at.side, at.commit
  first, last = at.first, at.last
  local mr = session.current
  if not mr.diff_refs or not mr.diff_refs.head_sha then
    session.notify(
      "!" .. mr.iid .. " has no diff refs to anchor a comment to",
      vim.log.levels.ERROR
    )
    return
  end

  local where = span(path, first, last)
  -- Worked out before the composer opens rather than after it is
  -- written: a line GitLab will not take a comment on is a paragraph
  -- you should not have been invited to type.
  local refs, lines = mr.diff_refs, mr.lines
  if commit then
    where = ("%s at %s"):format(where, commit:sub(1, 8))
    refs, lines = session.commit_diff(commit, path, side)
    if not refs then
      session.notify(lines, vim.log.levels.WARN)
      return
    end
  end
  local position = threads.position(refs, path, last, lines, first, side)
  if not position then
    local tail = side == "old" and " — on the old side that is a line the change removed"
      or " — GitLab anchors a comment to lines the change touches"
    session.notify(
      ("%s is not in %s diff"):format(where, commit and "that commit's" or "this merge request's")
        .. tail,
      vim.log.levels.WARN
    )
    return
  end
  require("nemeton.compose").open({
    title = ("!%d  %s"):format(mr.iid, where),
    -- What an unfinished one is filed under: the merge request and the
    -- lines, which is what makes it the same comment when it is opened
    -- again. See `nemeton.kept`.
    remember = ("!%d %s"):format(mr.iid, where),
    -- What the composer's `suggest` key would put in the block, and the
    -- colours to draw it in once it is there. Only on the new side: a
    -- suggestion is a patch, and what it patches is the branch.
    suggest = side ~= "old"
        and not commit
        and vim.api.nvim_buf_get_lines(bufnr, first - 1, last, false)
      or nil,
    lang = side ~= "old" and require("nemeton.syntax").of_buf(bufnr) or nil,
    on_submit = function(body)
      -- Drawn on its line before the forge has it, with the head of it
      -- saying so: posting is a round trip, and half a second of
      -- nothing is half a second of wondering whether the key worked.
      local sent = session.sending({ body = body, position = position, commit_id = commit })
      glab.create_discussion(mr.root, mr.iid, body, position, function(data, err)
        if not data then
          sent(false)
          session.refused("could not post", err)
          return
        end
        session.notify("posted on " .. where)
        sent(true)
        session.refresh()
      end, commit)
    end,
    on_draft = M.keep("kept for " .. where, position, nil, commit),
  })
end

-- Taken where the cursor is when the key is pressed, and anchored to
-- the head the checkout is at (`session.caught_up`), which after a
-- pull is a round trip later.
M.comment = with_session(function(first, last)
  local bufnr = vim.api.nvim_get_current_buf()
  first = first or vim.api.nvim_win_get_cursor(0)[1]
  session.caught_up(function()
    comment_on(bufnr, first, last)
  end)
end)

--- What the composer does with a comment that is kept rather than
--- sent: one draft note, which goes out with the rest of the review
--- when you publish it. `commit` is the one commit it is on, if it is
--- on one.
function M.keep(said, position, discussion_id, commit)
  return function(body)
    local mr = session.current
    -- Kept is a round trip like posted is: the draft lives on the forge
    -- until the review goes out, so it is on its way there too.
    local sent = session.sending({
      body = body,
      position = position,
      discussion_id = discussion_id,
      commit_id = commit,
    })
    glab.create_draft(mr.root, mr.iid, body, position, discussion_id, function(data, err)
      if not data then
        sent(false)
        session.refused("could not keep", err)
        return
      end
      session.notify(said)
      sent(true)
      session.refresh()
    end, commit)
  end
end

--- Opens a merge request for the branch you are on.
---
--- A window rather than a prompt, and a window rather than the
--- composer it used to be: everything `glab mr create` would ask -- the
--- title, whether it is a draft, the description, the branch it goes
--- to, the labels -- on one screen, in any order, and still there after
--- you close it. See `nemeton.create`.
---
--- No session needed and none started: this is what you do *before*
--- there is a review, and what comes back is a row in the list.
function M.create()
  require("nemeton.create").open()
end

--- Sends every comment you have written and not sent -- which is what
--- submitting a review is.
--- `cb` is the merge request's own window redrawing itself: what it
--- says is unsent is what GitLab says is unsent, once this has landed.
M.publish = with_session(function(cb)
  local mr = session.current
  -- One at a time. A publish is a round trip of seconds with nothing to
  -- show for it until it lands, and the key pressed again in that time
  -- was a second `bulk_publish` of the same drafts -- which the forge
  -- takes, and posts every comment again. Held until the forge's answer
  -- has been read back, the settling after a 500 included: the drafts
  -- are still listed until then, and sending them is what made this.
  if mr.publishing then
    session.notify("already publishing — wait for it to land")
    if cb then
      cb()
    end
    return
  end
  local n = #session.drafts()
  if n == 0 then
    session.notify("nothing kept unsent")
    if cb then
      cb()
    end
    return
  end
  mr.publishing = true
  local function done()
    mr.publishing = nil
    if cb then
      cb()
    end
  end
  session.notify(("publishing %d comment%s on !%d…"):format(n, n == 1 and "" or "s", mr.iid))
  local before = session.posted()
  glab.publish_drafts(mr.root, mr.iid, function(ok, err)
    if not ok then
      session.refused("could not publish", err)
      -- A 500 is not a no. GitLab posts each draft and then deletes
      -- it, and falls over between the two -- a notification, a
      -- webhook, a to-do -- with the note posted and the draft still
      -- there: the review reads as unsent, and publishing it again
      -- posts every comment twice. The refresh `refused` just ran can
      -- also have read the drafts before the forge had finished with
      -- them at all. So it is asked again once it has had time to, and
      -- the drafts it posted and kept are taken away here, which is
      -- the half of the publish it did not get to.
      if glab.is_server_error(err) then
        vim.defer_fn(function()
          if session.current ~= mr then
            done()
            return
          end
          M.settle_publish(mr, n, done, before)
        end, 3000)
      else
        done()
      end
      return
    end
    session.notify(("published %d comment%s on !%d"):format(n, n == 1 and "" or "s", mr.iid))
    session.refresh(done)
  end)
end)

--- What a publish the forge fell over on comes to: a refresh, the
--- drafts it posted and kept deleted, and a word about how many went.
--- `n` is how many were being sent, and `before` the notes that were
--- posted already when they went (`session.posted`).
function M.settle_publish(mr, n, cb, before)
  session.refresh(function()
    if session.current ~= mr then
      return
    end
    local stale = session.leftovers(before)
    local function said()
      local left = #session.drafts()
      if left < n then
        session.notify(
          ("!%d took %d comment%s after all"):format(mr.iid, n - left, n - left == 1 and "" or "s")
        )
      end
      if cb then
        cb()
      end
    end
    if #stale == 0 then
      said()
      return
    end
    local pending = #stale
    for _, d in ipairs(stale) do
      glab.delete_draft(mr.root, mr.iid, d.id, function()
        pending = pending - 1
        if pending == 0 and session.current == mr then
          session.refresh(said)
        end
      end)
    end
  end)
end

--- A suggestion: a thread on the selected lines, carrying the code that
--- would replace them.
---
--- The composer opens on the lines themselves rather than on an empty
--- fence. A suggestion is an edit of what is there, and retyping four
--- lines to change one word is how a reviewer decides not to suggest
--- anything at all.
local function suggest_on(bufnr, first, last)
  local at, why = reading(bufnr, first, math.max(last or first, first))
  if not at then
    session.notify(why, vim.log.levels.WARN)
    return
  end
  local path = at.path
  -- A suggestion is a patch the author can apply with a button, and
  -- what it would patch is the branch. There is nothing on the old side
  -- for one to replace -- GitLab will not take it, and the answer to
  -- "this deleted line should have said X" is a comment.
  -- Nor on a commit's copy, whose lines the branch may have changed
  -- since.
  if at.side == "old" or at.commit then
    session.notify(
      "a suggestion replaces code on the branch — say it in a comment instead",
      vim.log.levels.WARN
    )
    return
  end
  local mr = session.current
  if not mr.diff_refs or not mr.diff_refs.head_sha then
    session.notify(
      "!" .. mr.iid .. " has no diff refs to anchor a comment to",
      vim.log.levels.ERROR
    )
    return
  end

  last = math.max(last or first, first)
  local where = span(path, first, last)
  -- Anchored at the last line of the selection: that is the line the
  -- `-N+0` in the fence is measured back from, and the line GitLab
  -- anchors a thread on a span to.
  local position = threads.position(mr.diff_refs, path, last, mr.lines, first)
  if not position then
    local because = "%s is not in this merge request's diff"
      .. " — GitLab anchors a suggestion to lines the change touches"
    session.notify(because:format(where), vim.log.levels.WARN)
    return
  end
  local lines = vim.api.nvim_buf_get_lines(bufnr, first - 1, last, false)
  require("nemeton.compose").open({
    title = ("!%d  suggest %s"):format(mr.iid, where),
    -- Its own key, not the plain comment's on the same lines: a
    -- suggestion and a remark about the same three lines are two
    -- different things half-written.
    remember = ("!%d suggest %s"):format(mr.iid, where),
    body = threads.suggestion_body(lines),
    -- The block is already in it; the key is still bound, for the
    -- reviewer who deletes it and wants it back.
    suggest = lines,
    -- The code inside the fence, in the colours of the file it came
    -- out of: markdown has one colour for a fenced block whose
    -- language it does not know, and `suggestion` is GitLab's word
    -- rather than a language, so it never knows this one.
    lang = require("nemeton.syntax").of_buf(bufnr),
    on_draft = M.keep("kept for " .. where, position),
    on_submit = function(body)
      local sent = session.sending({ body = body, position = position })
      glab.create_discussion(mr.root, mr.iid, body, position, function(data, err)
        if not data then
          sent(false)
          session.refused("could not post", err)
          return
        end
        session.notify("suggested on " .. where)
        sent(true)
        session.refresh()
      end)
    end,
  })
end

M.suggest = with_session(function(first, last)
  local bufnr = vim.api.nvim_get_current_buf()
  first = first or vim.api.nvim_win_get_cursor(0)[1]
  session.caught_up(function()
    suggest_on(bufnr, first, last)
  end)
end)

M.reply = with_session(function()
  pick_thread(function(thread)
    require("nemeton.edit").reply(thread)
  end)
end)

M.resolve = with_session(function()
  pick_thread(require("nemeton.edit").resolve)
end)

--- An issue to follow the thread here up, resolving it as it is filed:
--- the pane's `I`, from the line the thread sits on.
M.follow_up = with_session(function()
  pick_thread(require("nemeton.edit").issue)
end)

--- What the merge request says it is for, in a float over the code.
---
--- Fetched with the merge request itself rather than on demand: it is
--- one field of a call that has already happened, and a review is full
--- of moments where you need the description again three files in.
M.description = with_session(function()
  require("nemeton.overview").open()
end)

--- Every thread on the merge request, whole, in a window with the keys
--- to answer them and to start a new one. `:Nemeton conversation` is
--- the same threads by file.
M.notes = with_session(function()
  require("nemeton.notes").open()
end)

--- Rewrites a comment already posted, from the line it sits on.
M.edit = with_session(function()
  pick_thread(function(thread)
    require("nemeton.edit").thread(thread)
  end)
end)

--- Deletes a comment already posted, after asking.
M.delete = with_session(function()
  pick_thread(function(thread)
    require("nemeton.edit").delete(thread)
  end)
end)

--- Approves the merge request, or takes the approval back.
---
--- One key for both, because it is one fact with two states and the
--- keyboard should not need two of them -- the same shape as the
--- resolve key on a thread. Which way it goes is read from
--- `user_has_approved`; a GitLab too old to send it is assumed not to
--- have your approval yet, and `:Nemeton unapprove` says so outright.
---
--- Asked of the forge at the keypress rather than read off what this
--- editor last heard: an approval withdrawn on the web page -- or taken
--- away by a push, on a project that resets approvals -- is still on
--- the screen here, and a toggle that trusted it would withdraw an
--- approval that is not there instead of giving the one you meant to.
--- Where the forge will not say, what was last heard decides.
---
--- The key asks before it approves, as `m` asks before it merges: an
--- approval is a notification to the author and, on a project that
--- needs one, the thing that lets it merge, and `a` is one stray
--- keypress away in a window of prose. It asks before it takes one
--- back too: that is a notification as well, and on a project that
--- needs the approval it is a merge request that cannot merge until
--- somebody gives it again. The typed `:Nemeton approve` and
--- `:Nemeton unapprove` have been asked already, by being typed.
M.approve = with_session(function(want, cb)
  local mr = session.current
  if want == nil then
    session.refresh_approvals(function()
      if session.current ~= mr then
        return
      end
      local approval = require("nemeton.detail").approval(mr.approvals)
      local give = not (approval and approval.mine)
      -- Nothing but the question: the key is pressed on the merge
      -- request's own window, which is already saying which one it is.
      require("nemeton.edit").confirm(
        give and "Are you sure you want to approve this MR?"
          or "Are you sure you want to take back your approval of this MR?",
        function(yes)
          if yes and session.current == mr then
            M.approve(give, cb)
          end
        end,
        give and "Approve" or "Unapprove"
      )
    end)
    return
  end
  glab.approve(mr.root, mr.iid, want, function(data, err)
    if not data then
      session.notify(
        ("could not %s: %s"):format(want and "approve" or "unapprove", tostring(err)),
        vim.log.levels.ERROR
      )
      return
    end
    session.notify(want and ("approved !" .. mr.iid) or ("approval withdrawn from !" .. mr.iid))
    -- Both endpoints answer with the approvals as they now stand, which
    -- is what a second call would fetch. Asked for anyway where the
    -- answer is something else -- a forge that sends nothing back.
    if type(data) == "table" and data.user_has_approved ~= nil then
      if session.current == mr then
        mr.approvals = data
        session.redraw_all()
      end
      if cb then
        cb(data)
      end
      return
    end
    session.refresh_approvals(cb)
  end)
end)

--- Merges `mr` when its pipeline succeeds -- or, where that is already
--- set, takes it back. Asked about first either way. `mr` is a review,
--- or as much of one as this reads, and is kept up with the answer;
--- `sent` the head to merge; `ask(when)` the question, given when the
--- merge would happen; `cb()` once the forge has done it.
local function merge(mr, sent, ask, cb)
  if mr.state ~= "opened" then
    session.notify(("!%d is %s"):format(mr.iid, mr.state or "not open"), vim.log.levels.WARN)
    return
  end
  local confirm = require("nemeton.edit").confirm
  if mr.merge_when_pipeline_succeeds then
    confirm(("Take back the merge of !%d waiting on its pipeline"):format(mr.iid), function(yes)
      if not yes then
        return
      end
      glab.cancel_merge(mr.root, mr.iid, function(data, err)
        if not data then
          session.notify("could not take the merge back: " .. tostring(err), vim.log.levels.ERROR)
          return
        end
        session.took(mr, data)
        mr.merge_when_pipeline_succeeds = false
        session.notify(("!%d will not merge on its own"):format(mr.iid))
        if cb then
          cb()
        end
      end)
    end, "Take it back")
    return
  end
  -- Said as the forge will do it: a pipeline still going is waited
  -- for, and one that is over -- or none at all -- is no reason to
  -- wait, so the merge happens on the answer. A question that says
  -- "when it succeeds" and merges at once has asked about something
  -- else.
  local pipeline = mr.head_pipeline or {}
  local waits = vim.tbl_contains({
    "created",
    "waiting_for_resource",
    "preparing",
    "pending",
    "running",
    "scheduled",
  }, pipeline.status)
  confirm(ask(waits and "when its pipeline succeeds" or "now"), function(yes)
    if not yes then
      return
    end
    glab.merge(mr.root, mr.iid, sent, function(data, err)
      if not data then
        session.notify("could not merge: " .. tostring(err), vim.log.levels.ERROR)
        return
      end
      session.took(mr, data)
      session.notify(
        mr.state == "merged" and ("merged !" .. mr.iid)
          or ("!%d will merge when its pipeline succeeds"):format(mr.iid)
      )
      if cb then
        cb()
      end
    end)
  end, "Merge")
end

--- Merges the open review, after asking: `m` in a window of prose is
--- one stray keypress from a merge nobody meant.
M.merge = with_session(function(cb)
  local mr = session.current
  -- The sha sent is the head the forge last told this editor of, and
  -- any refresh moves it -- the jobs window asks on opening -- so a
  -- push since the checkout is a head nobody here has read, and the
  -- sha guard would wave it through. Said in the question, where it
  -- can still be answered no.
  local sent = (mr.diff_refs or {}).head_sha
  merge(mr, sent, function(when)
    local here = session.head_now(mr.root)
    if sent and here and sent ~= here then
      return ("!%d is at %s, not the %s checked out here. Merge it into %s %s"):format(
        mr.iid,
        sent:sub(1, 8),
        here:sub(1, 8),
        mr.target_branch or "?",
        when
      )
    end
    return ("Merge !%d into %s %s"):format(mr.iid, mr.target_branch or "?", when)
  end, cb)
end)

--- Merges `iid` of the repository at `root` with no review of it open,
--- for the queue. `cb(mr)` with how it now stands, once that is known to
--- differ from a row that offered it.
---
--- Asked of the forge before the question: a row may be last time's, and
--- what the question says -- which pipeline it waits on, that it is
--- still open -- has to be so now. The head is then the latest one, which
--- the sha guard would wave through whoever pushed it, so a push since
--- you last had its review open here is named in the question.
function M.merge_listed(root, iid, cb)
  glab.mr_get(root, iid, function(data, err)
    if not data then
      session.notify(("could not read !%d: %s"):format(iid, tostring(err)), vim.log.levels.ERROR)
      return
    end
    local mr = {
      root = root,
      iid = iid,
      title = data.title,
      source_branch = data.source_branch,
      target_branch = data.target_branch,
      state = data.state,
      merge_when_pipeline_succeeds = data.merge_when_pipeline_succeeds,
      head_pipeline = data.head_pipeline,
      diff_refs = data.diff_refs,
    }
    if mr.state == "opened" and (data.draft or data.work_in_progress) then
      session.notify(("!%d is a draft, which cannot be merged"):format(iid), vim.log.levels.WARN)
      return
    end
    if mr.state ~= "opened" then
      cb(mr)
    end
    local sent = (mr.diff_refs or {}).head_sha or data.sha
    merge(mr, sent, function(when)
      local question = ('Merge !%d "%s" into %s %s'):format(
        iid,
        mr.title or "",
        mr.target_branch or "?",
        when
      )
      local was = (require("nemeton.seen").visited(root)[iid] or {}).sha
      if was and sent and was ~= sent then
        question = ("!%d was at %s when you last had it open, and is at %s now. "):format(
          iid,
          was:sub(1, 8),
          sent:sub(1, 8)
        ) .. question
      end
      return question
    end, function()
      -- The review of it, where that is open behind the list.
      local open = session.current
      if open and open.root == root and open.iid == iid then
        open.state = mr.state
        open.merge_when_pipeline_succeeds = mr.merge_when_pipeline_succeeds
      end
      cb(mr)
    end)
  end)
end

--- Closes it, or reopens it where it is closed. Asked about first: a
--- close is a notification to everybody watching the merge request.
M.close_or_reopen = with_session(function(cb)
  local mr = session.current
  if mr.state == "merged" or mr.state == "locked" then
    session.notify(("!%d is %s"):format(mr.iid, mr.state), vim.log.levels.WARN)
    return
  end
  local event = mr.state == "closed" and "reopen" or "close"
  require("nemeton.edit").confirm(
    ("%s !%d: %s"):format(event == "close" and "Close" or "Reopen", mr.iid, mr.title or ""),
    function(yes)
      if not yes then
        return
      end
      glab.set_state(mr.root, mr.iid, event, function(data, err)
        if not data then
          session.notify(("could not %s: %s"):format(event, tostring(err)), vim.log.levels.ERROR)
          return
        end
        session.took(mr, data)
        session.notify(("%s !%d"):format(event == "close" and "closed" or "reopened", mr.iid))
        if cb then
          cb()
        end
      end)
    end,
    event == "close" and "Close" or "Reopen"
  )
end)

--- What it is called, whether it is a draft, where it goes, how it is
--- labelled, who reviews it and what it says: the window it was opened
--- with, filled in from the forge, and one request for what was
--- changed. `done` once the forge has taken it, `closed` once the
--- window is gone. See `nemeton.create`.
M.update = with_session(function(done, closed)
  require("nemeton.create").edit(session.current, done, closed)
end)

--- What CI did, job by job, in a float.
M.jobs = with_session(function()
  require("nemeton.jobs").open()
end)

--- The commits that have touched the file in front of you, and what
--- each did to it -- or, over `first` to `last`, the ones that touched
--- those lines. Not `with_session`: the history is the checkout's,
--- and the question is asked about a file, whether or not a review is
--- open on it.
function M.history(first, last)
  ready()
  require("nemeton.history").open(nil, first, last)
end

--- Every thread on the merge request, in the quickfix list.
---
--- The counterpart to the gutter: the gutter says what is on the line
--- in front of you, and this says what is left everywhere else. A list
--- of *places*; `M.conversation` is the same threads read as what was
--- said, which is a different question.
M.threads = with_session(function()
  require("nemeton.qf").open()
end)

--- ...and the same threads to read rather than to walk.
M.conversation = with_session(function()
  require("nemeton.conversation").open()
end)

--- An overall comment -- on the merge request rather than on a line.
M.note = with_session(function()
  local mr = session.current
  require("nemeton.compose").open({
    title = ("!%d  overall comment"):format(mr.iid),
    on_draft = M.keep("kept for !" .. mr.iid, nil),
    on_submit = function(body)
      glab.create_note(mr.root, mr.iid, body, function(data, err)
        if not data then
          session.refused("could not post", err)
          return
        end
        session.notify("posted")
        session.refresh()
      end)
    end,
  })
end)

--- Types a token in, for this editor session only.
---
--- Rarely needed on purpose -- an expired token prompts by itself, at
--- the moment it fails -- but "I pasted the wrong one" and "I want to
--- review as the other account for a minute" both want a way to say so
--- without restarting Neovim.
function M.token()
  glab.set_token()
end

--- Drops it again, back to whatever the config and glab's keyring say.
function M.forget_token()
  glab.forget_token()
  session.notify("session token forgotten")
end

function M.status()
  local mr = session.current
  if not mr then
    session.notify("no merge request open")
    return
  end
  local open_count = 0
  for _, t in ipairs(mr.inline or {}) do
    if not t.resolved then
      open_count = open_count + 1
    end
  end
  local detail = require("nemeton.detail")
  local ci = detail.ci(mr)
  local approval = detail.approval(mr.approvals)
  local stats = detail.stats_text(mr.diff_stats)
  session.notify(
    ("!%d %s — %s → %s%s%s%s — %d inline (%d open), %d overall — comments %s"):format(
      mr.iid,
      mr.title or "",
      mr.source_branch or "?",
      mr.target_branch or "?",
      stats and (" — " .. stats) or "",
      ci and (" — CI " .. ci.word) or "",
      approval and (" — " .. approval.text) or "",
      #(mr.inline or {}),
      open_count,
      #(mr.overview or {}),
      mr.mode
    )
  )
end

-- The review keymaps, and the bookkeeping to take them away again.
--
-- Bound twice over while a review is on: globally, and again on every
-- file of the repository.
--
-- Globally, because of where a review is actually conducted from. `]r`
-- means "the next thing owed an answer" and the thing it walks to is in
-- whichever file it is in -- so the key has to work from the quickfix
-- list you were reading the threads in, from the terminal you ran the
-- tests in, from the commit message you were writing, from a file of
-- another repository entirely. A key that only works once you are
-- already standing on the code is a key for a place you have to get to
-- some other way first. The verbs that *are* about the line under the
-- cursor are bound out there too, and say what they always said when
-- there is no line to be about: this buffer is not a file of the
-- repository, or there is no thread here.
--
-- And again per buffer, because a global mapping is the weakest kind
-- there is: a filetype plugin maps into the buffer it is loaded for,
-- and Neovim's own ftplugin/python.vim takes `]m` and `[m` -- which
-- is why the walk is not on those -- and any other is free to take
-- these. Only a buffer-local mapping wins that, which is why
-- the per-file half of this is not redundant.
--
-- Nothing of this is bound when no review is on.
local attached = {}
-- The same list, bound with no buffer -- so `detach_all` takes away
-- exactly what `attach_all` put there, whatever the config says by then.
local globally = nil

--- Wraps a verb that takes a span of lines for use from an `x` mapping.
---
--- The selection is still live inside the callback: `v` is where it
--- started and `.` is where the cursor is, in either order. Left with
--- `<Esc>` first, because what opens next is a window and leaving
--- visual mode from inside it is not something the reviewer can do.
local function over_selection(fn)
  return function()
    local a, b = vim.fn.line("v"), vim.fn.line(".")
    vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
    fn(math.min(a, b), math.max(a, b))
  end
end

--- `M.link` over the lines of a visual selection, for the global key
--- the plugin file binds in that mode.
M.link_lines = over_selection(M.link)

--- ...and `M.history` over them, for the same key in that mode.
M.history_lines = over_selection(M.history)

--- Every review key, and the verb behind it. One list, bound twice.
local function bindings()
  local k = config.keys.session
  return {
    { k.toggle, M.toggle, "comments on/off" },
    { k.expand, M.expand, "the conversations themselves" },
    { k.peek, M.peek, "peek at the thread here" },
    { k.comment, M.comment, "comment on this line" },
    { k.comment, over_selection(M.comment), "comment on these lines", "x" },
    { k.reply, M.reply, "reply to the thread here" },
    { k.edit, M.edit, "edit a comment in the thread here" },
    { k.delete, M.delete, "delete a comment in the thread here" },
    { k.suggest, over_selection(M.suggest), "suggest a change to these lines", "x" },
    { k.link, M.link, "copy a link to this line" },
    { k.link, M.link_lines, "copy a link to these lines", "x" },
    { k.resolve, M.resolve, "resolve the thread here" },
    { k.issue, M.follow_up, "file an issue to follow the thread here up" },
    { k.description, M.description, "what this merge request is for" },
    { k.notes, M.notes, "every comment on the merge request" },
    { k.threads, M.threads, "every thread on the merge request" },
    { k.jobs, M.jobs, "what CI did, job by job" },
    {
      k.publish,
      function()
        M.publish()
      end,
      "send every comment kept unsent",
    },
    {
      k.approve,
      function()
        M.approve()
      end,
      "approve, or take it back",
    },
    { k.close, M.close, "end the review" },
    { k.next, M.next, "next comment" },
    { k.prev, M.prev, "previous comment" },
  }
end

--- Binds `list`, buffer-locally when `bufnr` is given and globally when
--- it is not.
local function bind(list, bufnr)
  for _, b in ipairs(list) do
    if b[1] and b[1] ~= "" then
      vim.keymap.set(b[4] or "n", b[1], b[2], {
        buffer = bufnr,
        silent = true,
        desc = "nemeton: " .. b[3],
      })
    end
  end
end

local function unbind(list, bufnr)
  for _, b in ipairs(list or {}) do
    if b[1] and b[1] ~= "" then
      pcall(vim.keymap.del, b[4] or "n", b[1], bufnr and { buffer = bufnr } or nil)
    end
  end
end

--- Binds the review keys on a file of the repository, and binds them
--- again every time something else has had a turn at that buffer.
---
--- Again, rather than once: a filetype plugin maps into the buffer it
--- is loaded for, and Neovim's own ftplugin/python.vim took `]m` and
--- `[m`, which the walk was on then. It runs on every FileType -- which
--- means on every re-read, and a checkout is a re-read of every file it
--- changed, which is most of the ones you had open. Attaching once left
--- the ftplugin with the last word: `]m` walked functions again, and
--- the marker in the gutter it was supposed to walk to sat there being
--- ignored. Rebinding is eighteen `keymap.set` calls, which is cheaper
--- than being wrong.
---
--- The global half of these needs none of that -- nothing shadows a
--- mapping by binding it globally a second time -- so it is bound once,
--- when the review opens.
local function attach(bufnr)
  if not session.current then
    return
  end
  if not session.relpath(bufnr) then
    return
  end
  local list = bindings()
  bind(list, bufnr)
  attached[bufnr] = list
  session.redraw(bufnr)
end

local function detach(bufnr)
  if not attached[bufnr] then
    return
  end
  unbind(attached[bufnr], bufnr)
  attached[bufnr] = nil
  marks.clear(bufnr)
end

--- The review keys everywhere, for as long as a review is on.
---
--- Bound when it opens and taken away when it closes, so that nothing
--- of this plugin is on a key when there is no review: an editor with
--- no merge request open should be an editor with `]r` meaning what it
--- has always meant.
--- Taken away before they are put back, rather than only when they are
--- being taken away for good: `setup{}` called in the middle of a
--- review is a new set of keys, and the old ones have to stop being
--- bound to anything.
local function global_keys(want)
  if globally then
    unbind(globally, nil)
    globally = nil
  end
  if want then
    globally = bindings()
    bind(globally, nil)
  end
end

function M.attach_all()
  global_keys(true)
  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(bufnr) then
      attach(bufnr)
    end
  end
end

function M.detach_all()
  global_keys(false)
  for bufnr in pairs(vim.deepcopy(attached)) do
    detach(bufnr)
  end
end

local SUBCOMMANDS = {
  list = M.list,
  open = M.open,
  close = M.close,
  comments = M.toggle,
  expand = M.expand,
  peek = M.peek,
  create = M.create,
  comment = function()
    M.comment()
  end,
  reply = M.reply,
  resolve = M.resolve,
  ["follow-up"] = M.follow_up,
  note = M.note,
  refresh = M.refresh,
  status = M.status,
  edit = M.edit,
  delete = M.delete,
  suggest = function()
    M.suggest()
  end,
  link = function()
    M.link()
  end,
  jobs = M.jobs,
  history = function()
    M.history()
  end,
  conversation = M.conversation,
  publish = function()
    M.publish()
  end,
  description = M.description,
  update = function()
    M.update()
  end,
  notes = M.notes,
  threads = M.threads,
  merge = function()
    M.merge()
  end,
  approve = function()
    M.approve(true)
  end,
  unapprove = function()
    M.approve(false)
  end,
  token = M.token,
  ["forget-token"] = M.forget_token,
  issue = M.issue,
  issues = M.issues,
  todos = M.todos,
  involved = M.involved,
  ["new-issue"] = function()
    M.new_issue()
  end,
}

function M.command(opts)
  ready()
  local args = opts.fargs or {}
  if #args == 0 then
    return M.list()
  end
  local fn = SUBCOMMANDS[args[1]]
  if not fn then
    session.notify(
      "unknown: " .. args[1] .. " — try " .. table.concat(vim.tbl_keys(SUBCOMMANDS), ", "),
      vim.log.levels.ERROR
    )
    return
  end
  -- The range, for the two verbs that take lines: `:'<,'>Nemeton
  -- history` is the history of the selection.
  if args[1] == "history" and (opts.range or 0) > 0 then
    return M.history(opts.line1, opts.line2)
  end
  -- ...and `:'<,'>Nemeton new-issue`, an issue about the selection.
  if args[1] == "new-issue" and (opts.range or 0) > 0 then
    return M.new_issue(opts.line1, opts.line2)
  end
  return fn(args[2])
end

function M.complete(arg_lead)
  return vim.tbl_filter(function(s)
    return s:find(arg_lead, 1, true) == 1
  end, vim.tbl_keys(SUBCOMMANDS))
end

-- Options whose default is nil, and so absent from `config`.
local OPTIONAL = {
  "list.remember_path",
  "issues.cache_dir",
  "comments.old_side",
  "compose.remember_path",
  "clipboard",
  "browser",
  "log.path",
  "glab.host",
  "glab.backup_host",
  "glab.token",
}

--- `require("nemeton").setup { ... }` -- anything in `config.lua`, in the
--- same shape. The common one is a self-managed host and where to find a
--- token:
---
---   require("nemeton").setup({
---     glab = {
---       host = "gitlab.example.com",
---       token = function() return vim.trim(vim.fn.system("pass show gitlab")) end,
---     },
---   })
---
--- Safe to call twice, and safe not to call at all: `:Nemeton` and the
--- global key call it themselves if a plugin manager has not.
function M.setup(opts)
  wired = true
  if opts then
    require("common.config").merge(config, opts, { name = "nemeton", optional = OPTIONAL })
    -- The host and the token are resolved once and cached, and this is
    -- the moment they changed.
    glab.reset_credentials()
  end

  if not supported() then
    session.notify(("needs Neovim %d.%d or newer"):format(FLOOR[1], FLOOR[2]), vim.log.levels.ERROR)
    return
  end

  require("common.hl").watch("nemeton", marks.setup_highlights)
  local group = vim.api.nvim_create_augroup("Nemeton", { clear = true })
  -- Every file opened while a review is on gets its markers and its
  -- keys, whether it was opened before the session or three minutes
  -- into it -- which is the whole point of a session being a mode the
  -- editor is in rather than a property of one buffer.
  --
  -- FileType among them, and last on purpose: it is the event a
  -- filetype plugin maps on, and this autocommand is created after the
  -- runtime's, so what it binds is what is left standing.
  vim.api.nvim_create_autocmd({ "BufReadPost", "BufWinEnter", "FileType" }, {
    group = group,
    callback = function(ev)
      if session.current then
        attach(ev.buf)
        session.redraw(ev.buf)
      end
    end,
  })
  -- The conversations are drawn to the width of the editor, so that
  -- band is the wrong length the moment the editor is another width --
  -- and they are wrapped to the width of the window, which a split or a
  -- drag changes without the editor changing size at all.
  vim.api.nvim_create_autocmd({ "VimResized", "WinResized" }, {
    group = group,
    callback = function()
      if session.current then
        session.redraw_all()
      end
    end,
  })
  vim.api.nvim_create_autocmd("BufDelete", {
    group = group,
    callback = function(ev)
      attached[ev.buf] = nil
    end,
  })

  -- The plugin file bound the defaults; a `setup{}` that moves a key
  -- takes that one back rather than leaving the editor with both.
  --- `name` is the key's name in `keys.global` and in the `vim.g`
  --- variable the plugin file left it in; `modes` are the modes it is
  --- bound in, with the function for each.
  local function global(name, modes)
    local var = "nemeton_global_" .. name
    local bound = vim.g[var]
    local k = config.keys.global[name]
    if bound and bound ~= k then
      for mode in pairs(modes) do
        pcall(vim.keymap.del, mode, bound)
      end
      vim.g[var] = nil
    end
    if k and k ~= "" and vim.g[var] ~= k then
      for mode, fn in pairs(modes) do
        vim.keymap.set(mode, k, fn[1], { silent = true, desc = "nemeton: " .. fn[2] })
      end
      vim.g[var] = k
    end
  end
  global("list", { n = { M.list, "merge requests" } })
  global("issues", { n = { M.issues, "issues" } })
  global("todos", { n = { M.todos, "to-do list" } })
  global("involved", { n = { M.involved, "merge requests you are in" } })
  global("link", {
    n = { M.link, "copy a link to this line" },
    x = { M.link_lines, "copy a link to these lines" },
  })
  global("history", {
    n = { M.history, "the commits that touched this file" },
    x = { M.history_lines, "the commits that touched these lines" },
  })
  -- The other way in. Nothing in `plugin/` binds
  -- this one, so there is no earlier key to take back -- and rebinding
  -- it in a second `setup{}` is `keymap.set` over `keymap.set`, which
  -- is what it already is.
  local ask = config.keys.global.open
  if ask and ask ~= "" then
    vim.keymap.set("n", ask, function()
      M.ask_open()
    end, { silent = true, desc = "nemeton: open a merge request by number" })
  end
  -- ...and its issue twin, beside it under `<leader>mo`.
  local ask_issue = config.keys.global.issue
  if ask_issue and ask_issue ~= "" then
    vim.keymap.set("n", ask_issue, function()
      M.ask_issue()
    end, { silent = true, desc = "nemeton: open an issue by number" })
  end
end

return M
