-- What a comment points at, gone to.
--
-- A review comment is half made of things that are not words: a person
-- to ask, a commit to read, a page to open, another argument to go and
-- read first. Drawn, each of them is already in a colour of its own --
-- and until now that was the whole of what the plugin did about them,
-- which left the reader copying eight digits out of a floating window
-- by hand.
--
-- So `<C-]>` in the windows that draw a conversation. The same key vim
-- has always used for "go to the thing under the cursor", because that
-- is what it is: a tag jump, into a forge instead of a tags file.
--
-- What it does when it gets there is the reader's to decide, and that
-- is why this is a setting rather than a keymap: a commit is
-- `:DiffviewOpen` for one reviewer, `:Git show` for another and a
-- terminal for a third, and a mention is worth a message to somebody on
-- a team that reads its messages somewhere else.
--
-- So the default is the quietest thing that is still an answer: it says
-- what the thing under the cursor is, and puts a link on the clipboard.
-- Nothing is opened and no window moves -- a key that took the editor
-- somewhere would be a key pressed once by accident and never again --
-- and the URL a reader is given is worked out the same way whatever
-- they do with it. `config.comments.follow` is the kinds, and `true` in
-- any of them is that.
--
-- With four exceptions, which are the destinations that are not a
-- page somewhere else. A link to another comment on this merge request
-- is a link to a conversation this editor already has open, and `true`
-- goes to it. And a link to a file of this repository -- the
-- `/-/blob/<ref>/<path>#L12` the forge's own "copy permalink" writes,
-- or `doc/design.md` written bare -- is a link to a file this editor
-- can open, and `true` opens it on the line. Nothing is opened that
-- was not on the disk already, no browser is raised, and the reader
-- who pressed the key on "see !7 (comment 1234)" or on "the check in
-- `src/app.lua#L40`" asked for exactly this. And an issue of this
-- project -- `#12`, or a link to it -- is a tab this editor can open
-- (`nemeton.issue`), and `true` opens it there. And a merge request of
-- this project -- `!12` -- is a window this editor can draw, and `true`
-- reads it in a float (`nemeton.linked`).
--
-- The refs themselves come from `threads.render`, which puts what a run
-- points at beside the run: this module only remembers where they
-- landed in a buffer it did not draw.

local config = require("nemeton.config")

local M = {}

-- Buffer -> the references drawn in it, as `threads.flatten` hands
-- them over, and the way out of the window drawing them. Replaced
-- whole on every render, because every render replaces the whole
-- buffer.
local drawn = {}

--- Remembers what `buf` now has in it. Called by every window that
--- draws a conversation, straight after it writes the lines.
---
--- `leave` is that window's way out, for the one kind of reference
--- whose destination is inside this editor: a float has to close before
--- anything else can be shown, since `:edit` from inside one opens the
--- file in the float. The window that is a split rather than a float
--- passes what it does instead, and one with nowhere to go passes
--- nothing.
---
--- `on` is what the conversation in it hangs off, where that is not
--- the merge request under review: an issue, whose page is where its
--- `#12` and its uploads are measured from. See `nemeton.edit`.
---
--- ...and forgets the buffers that have gone away, here rather than on
--- an autocommand of their own: these windows wipe their buffer when
--- they close, buffer numbers are reused, and there are never more than
--- three of them to walk.
function M.set(buf, refs, leave, on)
  for other in pairs(drawn) do
    if not vim.api.nvim_buf_is_valid(other) then
      drawn[other] = nil
    end
  end
  drawn[buf] = { refs = refs or {}, leave = leave, on = on }
end

--- What the conversation drawn in `buf` hangs off: what `M.set` was
--- told, or the merge request under review.
function M.subject(buf)
  local on = (drawn[buf] or {}).on
  if on then
    return on
  end
  return require("nemeton.session").current
end

--- The reference the cursor is inside at (row, col) of `buf` -- 0-based,
--- the way the cursor is reported once the row is taken off it -- and
--- nothing from anywhere else on the line. What a hover wants: the
--- thing the cursor is *on*, not the nearest.
function M.under(buf, row, col)
  for _, ref in ipairs((drawn[buf] or {}).refs or {}) do
    if ref.row == row and col >= ref.col and col < ref.end_col then
      return ref.ref
    end
  end
  return nil
end

--- The reference at (row, col) of `buf`, for a key.
---
--- The one the cursor is inside, and otherwise the next one along on
--- the same line: `<C-]>` pressed at the start of a line that carries
--- one link should follow it rather than say there is nothing here.
--- Nothing at all from a line that carries none, which is most of them.
function M.at(buf, row, col)
  local inside = M.under(buf, row, col)
  if inside then
    return inside
  end
  local best = nil
  for _, ref in ipairs((drawn[buf] or {}).refs or {}) do
    if ref.row == row then
      if ref.col > col and (not best or ref.col < best.col) then
        best = ref
      end
    end
  end
  return best and best.ref or nil
end

--- The forge this review is on, as the front of a URL: everything
--- before the project. Read out of the merge request's own page rather
--- than asked for, because that is a string this plugin already has and
--- is right even where `glab` is reading its host from somewhere this
--- does not know about. `on` is the page to read it off where that is
--- not the review's: an issue's.
local function forge(on)
  on = on or require("nemeton.session").current
  local url = on and on.web_url
  if not url then
    return nil, nil
  end
  local project = url:match("^(.*)/%-/[%w_]+/%d+")
  return url:match("^(https?://[^/]+)"), project
end

--- The branch a relative link is measured against: the one the merge
--- request goes into, or for an issue the project's default.
---
--- `main` where neither is known, which is only reached by a caller
--- asking about a link it cannot have read anywhere.
local function branch(on)
  on = on or require("nemeton.session").current
  return (on and on.target_branch) or "main"
end

--- Where a reference points, as a URL, or nil for one that has nowhere
--- to point on this forge.
---
--- A link written in a comment is followed as it was written, except
--- for the ones that were never a URL: a reference to another merge
--- request on the same project is a path and not a URL, and a path
--- opened in a browser is a file that is not there.
---
--- What a path is measured from is the forge's decision and not this
--- one, and the forge measures three of them differently. A path from
--- the root is a page on the forge and is one. An upload -- which is
--- what GitLab writes when a file is dragged into a comment -- is
--- served off the project rather than off the root. And a link that is
--- relative to nothing at all is relative to the *repository*: GitLab
--- sends a reader who clicks `doc/design.md` to that file on the
--- branch, not to a page of that name on the forge, which is the one
--- this used to hand over and it was always a 404.
---
--- Against the target branch, where GitLab would use the project's
--- default. They are the same branch on all but a merge request
--- stacked on another one -- and on that one, the file as the branch
--- under review has it is the file being talked about.
---
--- `on` is what the link was written on, where that is not the review
--- (`M.subject`).
function M.href(ref, on)
  if not ref then
    return nil
  end
  local host, project = forge(on)
  -- The three that carry where they point: a page, a page on this forge
  -- written as the path to one, and a comment anchored on a page.
  if ref.kind == "url" or ref.kind == "path" or ref.kind == "thread" then
    local href = ref.href or ""
    if href:match("^https?://") then
      return href
    end
    -- A fragment on its own is somewhere on the page it was written on,
    -- which is this merge request.
    if href:sub(1, 1) == "#" then
      local page = (on or require("nemeton.session").current or {}).web_url
      return page and (page .. href) or nil
    end
    if href:match("^/uploads/") then
      return project and (project .. href) or nil
    end
    if href:sub(1, 1) == "/" then
      return host and (host .. href) or nil
    end
    return project and ("%s/-/blob/%s/%s"):format(project, branch(on), href) or nil
  end
  if ref.kind == "commit" then
    return project and (project .. "/-/commit/" .. ref.text) or nil
  end
  -- `#12` is an issue of this project and `group/proj#12` one of that
  -- project, which is a path from the root of the forge: the same two
  -- places a path is measured from above.
  if ref.kind == "issue" or ref.kind == "mr" then
    local elsewhere, number = ref.text:match("^(.-)[#!](%d+)$")
    local page = ref.kind == "issue" and "/-/issues/" or "/-/merge_requests/"
    if elsewhere and elsewhere ~= "" then
      return host and (host .. "/" .. elsewhere .. page .. number) or nil
    end
    return project and number and (project .. page .. number) or nil
  end
  if ref.kind == "label" then
    -- The project's issues with that label on them, which is the page
    -- the forge's own chip goes to.
    return project and (project .. "/-/issues?label_name[]=" .. vim.uri_encode(ref.text)) or nil
  end
  if ref.kind == "mention" then
    -- A username is a page at the root of the forge, which is the one
    -- shape of GitLab URL that has stayed the same since it had one.
    return host and (host .. "/" .. ref.text) or nil
  end
  -- A pipeline carries its own page: the forge said where it is.
  if ref.kind == "pipeline" then
    return ref.url
  end
  return nil
end

--- The other direction: a link to a line of this branch, for pasting
--- into a comment about code somewhere else.
---
--- Against the head sha rather than the branch name. A link to a branch
--- says whatever that branch says next week, and a review comment is
--- about the code as it was argued over -- which is the whole reason
--- the forge offers a permalink on the page. `#L3-4` is GitLab's own
--- spelling of a span.
---
--- `at` and `project` are the revision and the project's page where
--- the caller knows better than the review does -- the revision an old
--- side is showing, or both, with no review open at all. Nil where
--- there is no page to point at: no review open and nothing given
--- instead, or a merge request this plugin never learned the URL of.
function M.line_link(path, first, last, at, project)
  local session = require("nemeton.session")
  local mr = session.current
  local sha = at or (mr and mr.diff_refs and mr.diff_refs.head_sha)
  project = project or select(2, forge())
  if not (path and sha and project) then
    return nil
  end
  local lines = (last and last > first) and ("#L%d-%d"):format(first, last)
    or ("#L%d"):format(first)
  return ("%s/-/blob/%s/%s%s"):format(project, sha, path, lines)
end

--- A link to `note`, as the forge's own "copy link" on a comment writes
--- it: the merge request's page with `#note_<id>` on the end, which is
--- the anchor |nemeton-follow| reads back. Nil for a comment the forge
--- has not got -- a draft, or one still on its way -- and for a merge
--- request this plugin never learned the URL of. `on` is the page the
--- note is on, where that is not the review's.
function M.note_link(note, on)
  on = on or require("nemeton.session").current
  local page = on and on.web_url
  if not (page and note and note.id) or note.draft or note.sending then
    return nil
  end
  return ("%s#note_%s"):format(page, note.id)
end

--- Puts a link to `note` -- or, given none, to the opening comment of
--- `thread` -- on the clipboard, and says so. The verb behind the link
--- key in the three windows that draw a conversation: the same key as
--- on a line of code, since it is the same gesture, and what is under
--- the cursor in here is a comment rather than a line.
---
--- The opening comment where the cursor is on no comment in
--- particular -- the blank between two threads, the code one was
--- written against, or a window that lists each thread by its head --
--- because a link to a thread is a link to its first note.
function M.copy_note(thread, note)
  local session = require("nemeton.session")
  note = note or (thread and thread.notes and thread.notes[1])
  if not note then
    return
  end
  local url = M.note_link(note, thread and thread.on)
  if not url then
    session.notify(
      (note.draft or note.sending) and "not sent yet — nothing on the forge to link to"
        or "no page to link to — the merge request has no url",
      vim.log.levels.WARN
    )
    return
  end
  M.copy(url)
  session.notify(("comment by %s — link copied"):format(note.author or "?"))
end

--- Whether `sha` names a commit this checkout has.
---
--- Synchronous, on a keypress: `cat-file -e` on a local object store
--- is a millisecond, and it is asked only of a link that has already
--- failed the cheaper test.
local function have_commit(root, sha)
  local log = require("nemeton.log")
  local cmd = { "git", "cat-file", "-e", sha .. "^{commit}" }
  local done = log.exec(cmd, { cwd = root })
  local out = vim.system(cmd, { text = true, cwd = root }):wait()
  done(out.code, out.stderr)
  return out.code == 0
end

--- The file of this repository a link names, as `{ path, line, last }`,
--- or nil for a link to anything else: another project, a page of this
--- one that is not a file, or a file the checkout has not got.
---
--- What `href` is by the time this reads it: `M.href` has already put
--- a bare `doc/design.md` on the target branch of this project, so a
--- link to a file is always `<project>/-/blob/<ref>/<path>`, and the
--- forge's own permalink is that with the head sha for `ref` and
--- `#L12` or `#L12-14` on the end.
---
--- Which project is this one is asked two ways. By name first: the
--- project of the link is the project of the merge request, however
--- the host was spelled and whatever the case. And, where the name is
--- another, by the commit: a project that has been moved is linked to
--- under the name it had, a fork is linked to under its upstream's,
--- and in both the link's sha is a commit this checkout has and no
--- other repository does. A branch name is no such evidence -- every
--- repository has a `main` -- so only a sha is asked about.
---
--- Where the ref stops and the path starts is not something the URL
--- says: `feat/x/src/app.lua` is `src/app.lua` on `feat/x` or
--- `x/src/app.lua` on `feat`, and only a list of the branches can tell
--- them apart. The checkout is the list this has: the path is tried
--- from the shortest ref up, and the first spelling that is a file
--- here is the file. A link to a file that is nowhere in the checkout
--- is a page on the forge, which is what it always was.
---
--- The line is as the link says it, against whatever ref the link
--- named. A permalink to a sha behind the branch can be a line off, the
--- same way a thread written against last week's push can -- and the
--- alternative, refusing every link not written against the head, is a
--- key that works on half the links in a review and says nothing about
--- which half.
function M.file_of(href, on)
  on = on or require("nemeton.session").current
  local _, project = forge(on)
  local root = on and on.root
  if not (href and project and root) then
    return nil
  end
  local theirs, rest = href:match("^https?://[^/]+/(.-)/%-/blob/(.+)$")
  if not rest then
    return nil
  end
  local mine = project:match("^https?://[^/]+/(.*)$") or ""
  local same = theirs:lower() == mine:lower()
  local named, fragment = rest:match("^([^#?]*)[^#]*#?(.*)$")
  named = vim.uri_decode(named or "")
  local first, last = fragment:match("^L(%d+)%-?(%d*)")
  for at in named:gmatch("()/") do
    local ref, path = named:sub(1, at - 1), named:sub(at + 1)
    local stat = path ~= "" and vim.uv.fs_stat(root .. "/" .. path)
    if stat and stat.type == "file" then
      if same or (#ref >= 7 and ref:match("^%x+$") and have_commit(root, ref)) then
        return {
          path = path,
          line = tonumber(first),
          last = tonumber(last) or tonumber(first),
        }
      end
      -- The file is here and the project is not this one by either
      -- test: a file of somebody else's project that happens to share
      -- a path with one of ours, which is a page.
      return nil
    end
  end
  return nil
end

--- The number of the issue of *this* project a reference names, or nil
--- for one of another project or for anything that is not an issue.
---
--- `#12` is one of this project's; `group/proj#12` is one where that
--- is this project's path, however it is cased; and a link to
--- `…/group/proj/-/issues/12` -- or `/-/work_items/12`, which is what
--- the forge's own pages call one since 18 -- with or without an anchor
--- on the end, is one too. `href` is `M.href(ref)`, worked out already.
function M.issue_of(ref, href, on)
  if not ref then
    return nil
  end
  local _, project = forge(on)
  local mine = project and project:match("^https?://[^/]+/(.*)$")
  if ref.kind == "issue" then
    local elsewhere, number = (ref.text or ""):match("^(.-)#(%d+)$")
    if not number then
      return nil
    end
    if elsewhere == "" or (mine and elsewhere:lower() == mine:lower()) then
      return tonumber(number)
    end
    return nil
  end
  if (ref.kind == "url" or ref.kind == "path") and href and project then
    for _, noun in ipairs({ "issues", "work_items" }) do
      local number = href:lower():match(
        "^" .. vim.pesc(project:lower()) .. "/%-/" .. noun .. "/(%d+)[#?]?[^/]*$"
      )
      if number then
        return tonumber(number)
      end
    end
  end
  return nil
end

--- The number of the merge request of this project `ref` names -- `!12`,
--- `group/proj!12` where that is this project, or a link to its page --
--- or nil for one of another project, or a reference to something else.
--- A link to a comment on one is a `thread`, not this.
function M.mr_of(ref, href, on)
  if not ref then
    return nil
  end
  local _, project = forge(on)
  local mine = project and project:match("^https?://[^/]+/(.*)$")
  if ref.kind == "mr" then
    local elsewhere, number = (ref.text or ""):match("^(.-)!(%d+)$")
    if number and (elsewhere == "" or (mine and elsewhere:lower() == mine:lower())) then
      return tonumber(number)
    end
    return nil
  end
  if (ref.kind == "url" or ref.kind == "path") and href and project then
    local number = href:lower():match(
      "^" .. vim.pesc(project:lower()) .. "/%-/merge_requests/(%d+)/?[?]?[^/#]*$"
    )
    return tonumber(number)
  end
  return nil
end

--- Whether `href` is a merge request of the project `on` is on (or the
--- review's): a comment on one of them can be read with this checkout.
function M.ours(href, on)
  local _, project = forge(on)
  if not (href and project) then
    return false
  end
  return href:lower():find(project:lower() .. "/-/merge_requests/", 1, true) == 1
end

--- Puts `text` where a paste will find it.
---
--- `config.clipboard` where there is one: the reader whose paste is on
--- another machine knows how to reach it and this does not. Otherwise
--- common.yank: the unnamed register, the `+` register where the editor
--- has a clipboard -- which is where "copied" means what a reader outside
--- this editor thinks it means -- and the terminal's own by OSC 52 where
--- it has none, or always with `vim.g.common_yank_osc52 = true`.
function M.copy(text)
  if type(config.clipboard) == "function" then
    config.clipboard(text)
    return
  end
  require("common.yank").copy(text)
end

--- What the `o` keys do with a page on the forge: `config.browser`.
---
--- Opened by default, and copied where there is nothing to open it
--- with -- the editor at the far end of an ssh session, which has no
--- browser and whose `vim.ui.open` says so -- rather than an error for
--- a key that has a perfectly good link in hand. `"copy"` copies
--- always, for the machine where an opener exists and opens a browser
--- nobody is sitting in front of.
function M.browse(url)
  if not url then
    return
  end
  local how = config.browser
  if type(how) == "function" then
    how(url)
    return
  end
  if how ~= "copy" then
    local ok, opened = pcall(vim.ui.open, url)
    if ok and opened then
      return
    end
  end
  M.copy(url)
  require("nemeton.session").notify(
    (how == "copy" and "link copied — " or "no browser to open it in — link copied: ") .. url
  )
end

--- ...and what the hint under a window calls that key.
function M.browse_hint()
  return config.browser == "copy" and "copy link" or "browser"
end

--- Which merge request is open, or nil for none.
local function mine()
  local session = require("nemeton.session")
  return session.current and session.current.iid or nil
end

--- Shows `thread`, wherever this plugin shows one of its sort, and
--- leaves the window the link was read in first.
---
--- Two destinations because there are two sorts. A thread on a line is
--- read beside the code it is about -- `goto_thread` opens the file,
--- puts the cursor on the line and the pane on the thread -- and a
--- comment on the merge request itself is about no line and has no code
--- to be read beside: it is shown in the comments window, which is
--- where it was written and where the rest of them are.
local function shown(thread, leave)
  local session = require("nemeton.session")
  if thread.path and thread.line then
    return session.goto_thread(thread, leave)
  end
  if leave then
    leave()
  end
  require("nemeton.notes").open(thread)
  return true
end

--- What `true` does with each kind: say what it is, and leave what to
--- do about it to you.
---
--- Deliberately the quietest thing that is still an answer. `<C-]>` is
--- pressed in the middle of reading a comment, and a key that takes the
--- editor somewhere -- a browser window over the top of it, a buffer in
--- the window you were reading in -- is a key pressed once by accident
--- and then never again. What the reader wanted is usually the string:
--- the sha to `git show`, the name to ask around about, the URL to send
--- to somebody. So the default hands over the string.
---
--- The link goes to the clipboard as well as to the message, for every
--- kind that has one, because a URL is the one of them that is never
--- typed out again by hand -- and a name said out loud with nothing
--- copied is a key that seemed to do half of what it was pressed for.
--- Nowhere to point -- a mention with no review open to read the
--- forge off -- is the name alone.
local function said(ref, href)
  local what = nil
  if ref.kind == "mention" then
    what = ("User %s"):format(ref.text)
  elseif ref.kind == "commit" then
    what = ("commit %s"):format(ref.text)
  elseif ref.kind == "label" then
    what = ("label %s"):format(ref.text)
  elseif ref.kind == "issue" then
    what = ("issue %s"):format(ref.text)
  elseif ref.kind == "mr" then
    what = ("merge request %s"):format(ref.text)
  elseif ref.kind == "pipeline" then
    what = ("pipeline #%s"):format(ref.id or "?")
  elseif ref.kind == "thread" then
    -- A comment this review cannot show. Said out loud rather than
    -- passed over in silence: the reader pressed the key expecting to
    -- be taken there, and "link copied" on its own reads as the plugin
    -- having decided not to bother.
    what = ref.iid ~= mine() and ("comment %s is on !%s"):format(ref.text, ref.iid)
      -- Resolved while resolved threads are not being drawn, deleted
      -- since somebody linked it, or written on a merge request this
      -- editor has not got open.
      or ("comment %s is not in this review"):format(ref.text)
  end
  local url = href or ref.href
  if not url then
    return what
  end
  M.copy(url)
  return what and (what .. " — link copied") or "Link copied to clipboard"
end

--- Follows `ref`: whatever `config.comments.follow` says to do with one
--- of its kind. False where there is nothing set for that kind.
---
--- A function of yours is called with the URL as well as the text, and
--- with it nil where this plugin cannot work one out: what to do with
--- `a1b2c3d4` is a question `git` can answer without a forge, and this
--- is not the module to decide it cannot be answered.
function M.go(ref, leave, on)
  if not ref then
    return false
  end
  local follow = config.comments.follow or {}
  local how = follow[ref.kind]
  -- `url` and `path` were one `link` until they were two, and a config
  -- written while they were one means both of them. The default table
  -- has no `link` in it any more, so anything there is the reader's own
  -- and is honoured; saying `link` and `url` both is a migration
  -- half-done, and the specific one is the one to write.
  if follow.link ~= nil and (ref.kind == "url" or ref.kind == "path") then
    how = follow.link
  end
  if not how then
    return false
  end
  local href = M.href(ref, on)
  -- The thread the comment named, where it is one this review has open:
  -- worked out before anything is done about it, because it is the
  -- difference between a place to go and a link to copy -- and it is
  -- handed to a function of yours as well, which is the whole of what
  -- one would otherwise have to go and look up.
  local thread = nil
  if ref.kind == "thread" and ref.iid == mine() then
    thread = require("nemeton.session").thread_of(ref.text)
  end
  -- ...and the file of this repository the link names, for the same
  -- reason: a file on the disk is a place to go, and the function of
  -- yours that would otherwise have to work out which file is handed
  -- the answer.
  local file = nil
  if ref.kind == "url" or ref.kind == "path" then
    file = M.file_of(href, on)
  end
  if type(how) == "function" then
    -- A commit is made sure of first: what a function of yours does
    -- with one is almost always ask git about it, and a commit of a
    -- branch this clone has not pulled -- or of a push since rebased
    -- away -- is one the forge has and git does not. Fetched, and then
    -- handed over whole; called all the same where it could not be,
    -- since the function may only want the page.
    local subject = on or require("nemeton.session").current
    if ref.kind == "commit" and subject and subject.root then
      local session = require("nemeton.session")
      local short = ref.text:sub(1, 8)
      session.ensure_commit(
        subject.root,
        ref.text,
        function(full, why)
          if not full then
            session.notify(
              ("could not fetch %s: %s"):format(short, why or "?"),
              vim.log.levels.WARN
            )
          end
          how(full or ref.text, href, thread, file)
        end,
        subject,
        function()
          session.notify(("fetching %s…"):format(short))
        end
      )
      return true
    end
    how(ref.text, href, thread, file)
    return true
  end
  if thread then
    return shown(thread, leave)
  end
  -- ...and the pipeline of the review open, whose jobs are a window
  -- this editor draws: the stages, the logs, a retry. Any other merge
  -- request's is a page on the forge, since that window is the open
  -- review's.
  if ref.kind == "pipeline" then
    local current = require("nemeton.session").current
    if current and current.iid == ref.iid and not (on and on.root and on.root ~= current.root) then
      if leave then
        leave()
      end
      require("nemeton.jobs").open()
      return true
    end
  end
  -- ...and a comment this project has that this review does not -- on
  -- another merge request, linked to from an issue or from a thread
  -- here -- is fetched and read where the link is (`nemeton.linked`),
  -- with the review it is in a key away.
  if ref.kind == "thread" and ref.iid and M.ours(href, on) then
    require("nemeton.linked").show(ref.iid, ref.text, href, on and on.root)
    return true
  end
  -- ...and an issue of this project, which is a tab this editor can
  -- open rather than a page to send somebody to: the third destination
  -- that is not somewhere else. One of another project is a link, as
  -- it always was.
  local issue = M.issue_of(ref, href, on)
  if issue and (ref.kind == "issue" or follow.issue ~= false) then
    if leave then
      leave()
    end
    require("nemeton.issue").open(issue)
    return true
  end
  -- ...and a merge request of this project, which is a window this
  -- editor can draw: its own, where it is the review open, and the same
  -- window read in a float otherwise (`nemeton.linked`), with the review
  -- of it a key away. One of another project is a link.
  local other = M.mr_of(ref, href, on)
  if other and (ref.kind == "mr" or follow.mr ~= false) then
    if leave then
      leave()
    end
    local session = require("nemeton.session")
    local root = on and on.root or session.root()
    if session.current and session.current.iid == other and session.current.root == root then
      require("nemeton.overview").open()
    else
      require("nemeton.linked").describe(other, root)
    end
    return true
  end
  if file then
    return require("nemeton.session").goto_file(file.path, file.line, leave)
  end
  local message = said(ref, href)
  if not message then
    return false
  end
  require("nemeton.session").notify(message)
  return true
end

--- Follows whatever the cursor in the current window is on.
---
--- Quiet on a line with nothing on it to follow: `<C-]>` is pressed
--- while reading, and a window that says "no" every time the cursor was
--- somewhere else is a window that has to be read past.
function M.here()
  local buf = vim.api.nvim_get_current_buf()
  local pos = vim.api.nvim_win_get_cursor(0)
  return M.go(M.at(buf, pos[1] - 1, pos[2]), (drawn[buf] or {}).leave, (drawn[buf] or {}).on)
end

return M
