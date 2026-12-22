-- What a user touches: three commands, eight functions, four mappings.
--
--   :Uatis [<gitref>]         annotate this buffer against a revision
--   :UatisShow [<rev>]        what one commit did, in a tab of its own
--   :[range]UatisHistory [<path>]  every commit that touched a file,
--                             a directory, or the lines in range
--   :UatisAt [<rev>]          the project as it was at a revision
--   :UatisBlame               who last wrote each line of this buffer
--   :UatisColors              tune the colours against your scheme, live
--   require("uatis").setup([opts])
--   require("uatis").toggle_diff()
--   require("uatis").set_base_branch([name])
--   require("uatis").toggle_pane() / open_pane() / close_pane()
--   require("uatis").show_commit([rev])
--   require("uatis").since_commit([rev])
--   require("uatis").history([opts])
--   require("uatis").at([rev])
--   require("uatis").blame()
--   require("uatis").colors()
--
-- The command and the functions are not two ways to do one thing. A
-- command is what you type when you know the ref you want and you are
-- typing anyway; a function is what a keymap calls, and reviewing your
-- own branch is something you do a hundred times a day.

local config = require("uatis.config")
local base = require("uatis.base")
local git = require("uatis.git")
local overlay = require("uatis.overlay")
local pane = require("uatis.pane")
local prompt = require("uatis.prompt")
local read = require("uatis.read")
local view = require("uatis.view")
local notify = require("uatis.notify")

local M = {}

-- Neovim 0.12 is the floor, and it is a real one rather than caution: the
-- rendering leans on `virt_lines` with `leftcol`, inline virtual text,
-- multiline `hl_eol` ranges, `statuscolumn`, `nvim_win_text_height` and
-- `vim.uv`. On anything older this does not degrade, it errors.
local FLOOR = { 0, 12, 0 }

local function supported()
  local v = vim.version()
  return vim.version.ge({ v.major, v.minor, v.patch }, FLOOR)
end

--- The changed-file list, once the view is up.
---
--- Read either way, and shown when `config.pane.auto_open` says so: the
--- list is what a review is made of, not merely a window onto one. It
--- holds which files the branch touched and the revision they are measured
--- against, it is what `]f` steps, and it is what annotates the next file
--- you open. `auto_open` decides whether you are looking at it.
---
--- "What have I changed" is a question about the branch, not about one
--- file, and the answer to "which file next" should be on screen before
--- you ask it. Passed to the view as `on_open` rather than called after
--- it: opening a view is two git subprocesses deep, and the pane takes
--- its revision from a view that does not exist yet.
---
--- A list already running is kept, as a rule: `:Uatis <ref>` compares
--- one file and leaves the review where it was, a view pointed by hand
--- beside a list measuring something else. `replace` is the exception,
--- for a request about the whole review (`since_commit`): "changes since
--- v1.0", then "since v2.0", re-pointed the buffer and left the list on
--- `v1.0`, annotating every other file at the revision the reader had
--- just moved off -- the second request looking as though it did
--- nothing. So the old review goes, its other views with it, and the
--- list is read again from this view; its window comes back if it had
--- one. A conflict review is measured against no revision, and one in a
--- tab of its own takes the tab with it when it closes -- the window
--- this view is in -- so both are left alone.
local function follow(replace)
  return function(v)
    local p = pane.get()
    local shown = false
    if p then
      if not replace or not v or p.conflicts or p.owns_tab
        or p.root ~= v.root or p.rev == v.rev then
        return
      end
      shown = p.list_win ~= nil and vim.api.nvim_win_is_valid(p.list_win)
      view.close_all(p.root, p.rev, p.standalone)
      pane.close(p)
    end
    if shown or config.pane.auto_open then
      pane.open({ focus = false })
    else
      pane.list()
    end
  end
end
local follow_up = follow(false)

--- Opens the list from a buffer with nothing to annotate -- and, from
--- the empty buffer nvim started in, walks straight into the first file
--- it names.
---
--- A terminal, a help page, another plugin's pane: somewhere the reader
--- went for its own sake, so the list goes up beside it and takes the
--- cursor, and which file to open is their call. The buffer nvim opens
--- on when started with no file is not that. Nobody is there for it, it
--- holds nothing, and a reader who starts nvim in a repository and
--- presses the key wants to read the branch -- which begins at its first
--- file, the same place `]f` from the top of the list would take them,
--- one press later. So the list is read, and the first file opens in
--- the window the empty buffer was in, with the list beside it, exactly
--- as a review begun from a file lands.
---
--- Unnamed AND unmodified: a buffer typed into is one someone is using,
--- whatever it is called.
local function blank(bufnr)
  return vim.api.nvim_buf_get_name(bufnr) == "" and vim.bo[bufnr].buftype == ""
    and not vim.bo[bufnr].modified
end

local function open_list(opts)
  local bufnr = vim.api.nvim_get_current_buf()
  if not blank(bufnr) then
    return pane.open(opts)
  end
  return pane.open(vim.tbl_extend("force", opts or {}, {
    focus = false,
    on_ready = function(p)
      if pane.get(p.tab) == p and #p.files > 0 then
        pane.goto_file(p, 1)
      end
    end,
  }))
end

--- Annotates the current buffer against `ref`, or against the base branch
--- when none is given -- which is the answer to "what have I changed", and
--- what you want often enough that typing a ref for it is a tax.
function M.run(opts)
  local args = opts.fargs or {}
  if #args > 1 then
    notify.error(":Uatis [<gitref>]")
    return
  end
  if #args == 0 then
    return M.toggle_diff()
  end
  -- Nothing here to annotate -- a scratch buffer, a terminal, the empty
  -- buffer nvim started in -- but the question is still a good one, and
  -- the file list answers it. Pick a file from it and you are in a view.
  if not view.can_open() then
    return open_list({ resolve = view.ref_resolver(args[1]) })
  end
  -- `replace` is not the command's: it is `since_commit` saying the
  -- revision is for the whole review, not for this file.
  view.open(args[1], { on_open = opts.replace and follow(true) or follow_up })
end

--- Everything already open against the base branch, re-pointed at the
--- fork point it now means.
---
--- Resolved once and handed to both, rather than letting each view and
--- each list work it out for itself: one choice of base branch is one
--- fork point, and two answers to that question on screen at once is the
--- disagreement this plugin exists not to have.
---
--- Views named by hand -- `:Uatis <gitref>` -- are left alone. They were
--- pointed at a revision by someone who meant that revision.
local function repoint(root)
  -- The scope first, and without waiting: it needs no revision to be
  -- resolved, and a list that re-drew its files before it re-drew its
  -- shape would show the old subtree's rows for as long as git takes.
  pane.rescope(root, base.dir(root))
  base.resolve(root, function(label, sha)
    if label and sha then
      view.repoint(root, label, sha)
      pane.repoint(root, label, sha)
    end
  end)
end

--- Chooses the branch every diff view measures against.
---
--- With a name, sets it. Without one, asks through `vim.ui.select` --
--- whatever picker the user already has. Until it is called the base
--- branch is detected: `origin/HEAD`, then the conventional names in
--- `config.base.fallbacks`, so on almost every repository it never has to
--- be called at all.
---
--- One choice per repository, held for the editing session -- and what is
--- on screen follows it. Choosing a base branch is choosing what you are
--- reviewing against, and a view that went on measuring against the last
--- one until you closed and reopened it would be answering the question
--- you stopped asking.
--- Two entries in one panel, because they are two halves of one
--- statement: what am I reviewing against, and how much of the tree am I
--- reviewing. A branch that touched two hundred files across a monorepo
--- is not one review, and "main, under services/billing" is a sentence
--- -- where "main", and then later "services/billing", is two decisions
--- that happen to have been taken in a row.
---
--- So `scope.lua` puts both on the screen at once, each answered by the
--- picker or the prompt it already had, and nothing is applied until it
--- closes. Changing the base and then thinking better of the subtree
--- cannot have re-pointed every view in the repository on the way past,
--- and the reader gets to look at the pair before committing to it.
---
--- With a name given, no panel. That call is the API rather than the
--- key, and a caller that said which base it wanted did not ask to be
--- shown anything.
function M.set_base_branch(name)
  if name and name ~= "" then
    return base.select(name, function(picked, root)
      if picked then
        repoint(root)
      end
    end)
  end
  require("uatis.scope").open({ on_save = repoint })
end

--- Starts a review of the branch, or ends the one that is running.
---
--- The buffer stays yours -- same window, same undo history, still
--- writable -- and what it replaced is drawn around it, or beside it. The
--- comparison is against `merge-base(base branch, HEAD)`, so it says "what
--- have I changed since I branched" and goes on saying it when someone
--- else pushes to the base branch.
---
--- A review, and not one annotated buffer, because that is the unit the
--- reader is working in: while it is on, every file of the branch you open
--- is annotated as you arrive -- through the list, through `gd`, through a
--- picker -- and this key turns all of it off again in one press.
function M.toggle_diff()
  local bufnr = vim.api.nvim_get_current_buf()
  local current = view.get(bufnr)
  if current then
    view.stop(current)
    return false
  end
  -- The review in this tab is of the merge: this key ends it, being
  -- the key that ends the review in this tab whichever kind it is.
  local list = pane.get()
  if list and list.conflicts then
    pane.close(list)
    return false
  end
  -- No file here to annotate: the list is the whole answer, and toggling
  -- it is what the key means from a buffer that has nothing to compare.
  --
  -- Toggling it OFF is ending the review, not taking its window away.
  -- The list is what a review is made of -- close the window alone and
  -- every file already annotated stays annotated, with nothing left on
  -- screen to turn them off by. `q` in the list is the key for putting
  -- the window away.
  --
  -- ...but a list with no window is a review the reader cannot see, and
  -- ending it is a press that changes nothing on screen. A session reset
  -- (`only!`, then every buffer deleted) leaves exactly that: the list
  -- hidden, its views gone with their buffers, and `<leader>gu` from the
  -- empty buffer ended the review silently, so it took a second press to
  -- get one. Shown first, then ended on the next press, as with a list
  -- that was on screen all along.
  if not view.can_open(bufnr) then
    local list = pane.get()
    if list and not (list.list_win and vim.api.nvim_win_is_valid(list.list_win)) then
      pane.open()
      return true
    end
    if list then
      view.close_all(list.root, list.rev, list.standalone)
      pane.close(list)
      return false
    end
    open_list()
    return true
  end
  -- A review already running takes this file in at ITS revision, rather
  -- than working out a second one that could differ by whatever landed in
  -- between.
  if pane.include(bufnr, vim.api.nvim_get_current_win()) then
    return true
  end
  view.open(nil, { resolve = base.resolve, tracks_base = true, on_open = follow_up })
  return true
end

--- The files a merge stopped on, listed and annotated -- or, pressed
--- with that review already running in this tab, the end of it.
---
--- A review of the branch running in this tab is ended first, and said
--- so: a tab holds one list, and a reader asking about the merge is
--- asking about the tree they stand in, not the branch. `<leader>gu`
--- ends either kind, since it ends "the review in this tab".
function M.conflicts()
  local list = pane.get()
  if list and list.conflicts then
    pane.close(list)
    return false
  end
  if list then
    notify.info("ending the review of " .. tostring(list.ref) .. " for the conflicts")
    view.close_all(list.root, list.rev, list.standalone)
    pane.close(list)
  end
  pane.review_conflicts()
  return true
end

--- Opens the side pane on its own, for when `auto_open` is off or it has
--- been closed. A no-op when the current buffer has no diff view: the
--- pane takes what it lists, and the revision it lists against, from
--- that view.
function M.open_pane()
  return pane.open()
end

--- Puts the window away again. `q` in the pane does this too; a mapping
--- that opens something wants a mapping that shuts it.
---
--- The window, not the review: the list goes on listing, `]f` goes on
--- stepping it and the files you open go on being annotated. `toggle_diff`
--- is what ends a review.
--- Picks a file of the review in this tab by name and opens it, as the
--- list's own row would. A review or a conflict review; outside one it
--- says so.
function M.pick_file()
  require("uatis.pick").files()
end

function M.close_pane()
  return pane.hide()
end

--- Both of those on one key, which is what `keys.view.files` is bound to:
--- a window you asked for is a window you can ask to go away again,
--- without having to remember which of the two you are looking at. Open
--- means open and focused; anything else closes -- see `pane.toggle`.
function M.toggle_pane()
  return pane.toggle()
end

--- Which revision, asked through `prompt.lua`.
---
--- The one question two of the keys here ask -- `<leader>gA` about a
--- commit, `<leader>gS` about everything since one -- and they ask it
--- the same way, over the same candidates `<leader>gp` types into:
--- every ref and the recent commits, each carrying its subject line,
--- because nobody has a sha memorised and a commit is found by what it
--- did.
local function ask_revision(label, cb)
  base.root(function(root, path)
    if not root then
      notify.error(path .. " is not inside a git repository")
      return
    end
    base.candidates(root, function(items)
      prompt.open({ prompt = label, items = items }, function(text)
        if text and text ~= "" then
          cb(text)
        end
      end)
    end)
  end)
end

--- What one commit did, in a tab of its own.
---
--- The other question about history. `<leader>gh` reads the commits YOU
--- wrote since you forked, in order, inside the review of your own
--- branch; this one is about a commit that has nothing to do with what
--- you are working on -- the one a colleague pointed at, the one a
--- bisect landed on, the one that broke the build -- and it is as likely
--- to be on a branch this checkout is nowhere near.
---
--- The comparison is the commit against its parent, its own files, each
--- shown as it was at that commit. The reader's buffer is not part of
--- it: a finished commit is finished, and drawing its diff on a file
--- five commits younger would be describing neither.
---
--- Without a rev it asks, through `prompt.lua` over every ref and the
--- recent commits -- the same candidates `<leader>gp` types into, which
--- carry their subject line, because nobody has a sha memorised and a
--- commit is found by what it did.
function M.show_commit(rev)
  if rev and rev ~= "" then
    return pane.show_commit(rev)
  end
  ask_revision("uatis: show commit", pane.show_commit)
end

--- The lines `a`..`b` of the buffer's text, as rows of the committed
--- text `old` -- or nil where every one of them is still uncommitted.
---
--- `git log -L` counts lines in a commit, and the buffer is the working
--- tree: an edit above the selection moves every row of it, and asked
--- about by the buffer's numbers git would answer about some other
--- lines. An end that sits on an uncommitted line is moved inwards to
--- one that is not, since a line with no history cannot anchor one.
local function committed_rows(old, new, a, b)
  if old == new then
    return a, b
  end
  local hunks = vim.diff(old .. "\n", new .. "\n",
    { result_type = "indices", algorithm = "histogram" })
  local function fresh(r)
    for _, h in ipairs(hunks) do
      if h[4] > 0 and r >= h[3] and r < h[3] + h[4] then
        return true
      end
    end
    return false
  end
  while a <= b and fresh(a) do
    a = a + 1
  end
  while b >= a and fresh(b) do
    b = b - 1
  end
  if a > b then
    return nil
  end
  local function back(r)
    local shift = 0
    for _, h in ipairs(hunks) do
      -- A pure deletion sits AFTER row h[3]; anything else ends on its
      -- last new row.
      local last = h[4] > 0 and (h[3] + h[4] - 1) or h[3]
      if last < r then
        shift = shift + h[4] - h[2]
      end
    end
    return r - shift
  end
  return back(a), back(b)
end

--- The rows `a`..`b` of an old side's buffer, as lines of the revision
--- it holds -- or nil where every one of them is padding.
---
--- Side by side, that buffer is the revision laid out against the new
--- side, with blank rows opposite lines only the new side has: below the
--- first of them, row and line number part company, and `git log -L`
--- asked by row answers about other lines or refuses outright. An end on
--- a blank row moves inwards to a real one, as `committed_rows` does for
--- an uncommitted line.
local function revision_lines(old, a, b)
  a, b = math.min(a, b), math.max(a, b)
  if not old.old_of_row then
    return a, b
  end
  local of = old.old_of_row
  while a <= b and not of[a] do
    a = a + 1
  end
  while b >= a and not of[b] do
    b = b - 1
  end
  if a > b then
    return nil
  end
  return of[a], of[b]
end

--- Every commit that touched something, back to the one that made it.
---
--- `opts.path` names a file or a directory (relative to the working
--- directory, as `:UatisHistory` is typed); without it, the file in this
--- buffer. `opts.range` > 0 narrows that to the lines `opts.line1`..
--- `opts.line2` -- what Visual mode hands the key -- and then the
--- history is of those lines, followed through the edits that moved
--- them, rather than of everything else that happened to the file.
---
--- A buffer holding a file as it was -- a commit on show, or the old
--- side of a comparison -- is asked about AT that revision: its lines
--- are that revision's lines, and a file since deleted has a history up
--- to where it stands. The reader's own file is asked about at HEAD,
--- its rows put back where HEAD has them first.
function M.history(opts)
  opts = opts or {}
  local region = (opts.range or 0) > 0 and opts.line1 and opts.line2
  local bufnr = vim.api.nvim_get_current_buf()

  if opts.path and opts.path ~= "" then
    local full = vim.fs.normalize(vim.fn.fnamemodify(vim.fn.expand(opts.path), ":p"))
    local dir = vim.fn.isdirectory(full) == 1
    git.root(full, function(root)
      if not root then
        notify.error(opts.path .. " is not inside a git repository")
        return
      end
      local rel = full == vim.fs.normalize(root) and "" or view.relpath(root, full)
      if not rel then
        notify.error(opts.path .. " is not inside " .. root)
        return
      end
      pane.show_history({ root = root, path = rel, dir = dir })
    end)
    return
  end

  -- In the list, the row: what else "this" can mean there.
  local list = pane.get()
  if list and bufnr == list.list_buf then
    pane.history_at_cursor(list)
    return
  end

  local function go(root, rel, rev)
    local subject = { root = root, path = rel, rev = rev }
    if not region then
      return pane.show_history(subject)
    end
    subject.from, subject.to = math.min(opts.line1, opts.line2), math.max(opts.line1, opts.line2)
    if rev then
      return pane.show_history(subject)
    end
    -- Not `git.blob`: its cache is keyed on the revision as spelled, and
    -- HEAD is the one spelling that moves.
    git.run(root, { "show", "HEAD:" .. rel }, function(ok, out)
      if not ok then
        notify.info(rel .. " has not been committed")
        return
      end
      local new = vim.api.nvim_buf_is_valid(bufnr)
        and table.concat(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false), "\n") or ""
      local a, b = committed_rows((out:gsub("\n$", "")), new, subject.from, subject.to)
      if not a then
        notify.info("those lines have not been committed")
        return
      end
      subject.from, subject.to = a, b
      pane.show_history(subject)
    end)
  end

  local v = view.get(bufnr)
  if v then
    -- `at_commit` where the buffer is a commit's copy of the file.
    return go(v.root, v.relpath, v.at_commit)
  end
  local old = require("uatis.oldside").view_for(bufnr)
  if old then
    if region then
      local a, b = revision_lines(old, opts.line1, opts.line2)
      if not a then
        notify.info("those rows are padding: the revision has no lines there")
        return
      end
      opts.line1, opts.line2 = a, b
    end
    return go(old.root, old.old_path or old.relpath, old.rev)
  end
  if vim.bo[bufnr].buftype ~= "" or vim.api.nvim_buf_get_name(bufnr) == "" then
    notify.error("not a file buffer")
    return
  end
  local file = vim.api.nvim_buf_get_name(bufnr)
  git.root(file, function(root)
    if not root then
      notify.error(file .. " is not inside a git repository")
      return
    end
    local rel = view.relpath(root, file)
    if rel then
      go(root, rel, nil)
    end
  end)
end

--- The project as it was at a revision -- a real checkout of it, in a
--- tab of its own, with the file under the cursor opened as it was then.
--- Not a comparison: the past to read, with everything that reading
--- code in the present has, a language server included. See `at.lua`.
---
--- Without a rev it asks, over the same candidates `<leader>gA` does.
--- The file is whichever this buffer is -- the reader's own, a commit's
--- copy of it, the old side of a comparison, or a file of another
--- checkout of the past -- and nothing where the buffer is not a file.
function M.at(rev)
  local bufnr = vim.api.nvim_get_current_buf()
  local at = require("uatis.at")

  local function go(root, path)
    local function open(r)
      at.open(r, { root = root, path = path })
    end
    if rev and rev ~= "" then
      return open(rev)
    end
    base.candidates(root, function(items)
      prompt.open({ prompt = "uatis: the project at", items = items }, function(text)
        if text and text ~= "" then
          open(text)
        end
      end)
    end)
  end

  local v = view.get(bufnr)
  if v then
    return go(v.root, v.relpath)
  end
  local old = require("uatis.oldside").view_for(bufnr)
  if old then
    return go(old.root, old.old_path or old.relpath)
  end
  local list = pane.get()
  if list and bufnr == list.list_buf then
    local f = (list.files or {})[list.file_idx or 0]
    return go(list.root, f and f.path or nil)
  end
  local name = vim.api.nvim_buf_get_name(bufnr)
  -- A file of a checkout already open: the same repository, asked about
  -- by its real root -- the checkout is a worktree of it, and a worktree
  -- of a worktree is a second copy of the same objects for nothing.
  local inside = at.owner_of(name)
  if inside then
    return go(inside.root, vim.fs.normalize(name):sub(#inside.dir + 2))
  end
  if vim.bo[bufnr].buftype == "" and name ~= "" then
    return git.root(name, function(root)
      if not root then
        notify.error(name .. " is not inside a git repository")
        return
      end
      go(root, view.relpath(root, name))
    end)
  end
  base.root(function(root, path)
    if not root then
      notify.error(path .. " is not inside a git repository")
      return
    end
    go(root, nil)
  end)
end

--- Everything that has changed since a commit -- `:Uatis <rev>`, asked
--- rather than typed.
---
--- The other half of `<leader>gA`, and the difference is what is being
--- measured: that one reads what a single commit DID, against its
--- parent; this one reads where the tree has got to SINCE one, against
--- your live buffers -- the review `<leader>gu` opens, pointed at a
--- revision you name instead of at the fork point. "What has moved
--- since the release tag", "what has this branch done since the commit
--- that broke it".
---
--- Pinned, like every `:Uatis <ref>` view: a revision chosen by hand is
--- not re-pointed when the base branch changes.
function M.since_commit(rev)
  if rev and rev ~= "" then
    return M.run({ fargs = { rev }, replace = true })
  end
  ask_revision("uatis: changes since", function(text)
    M.run({ fargs = { text }, replace = true })
  end)
end

--- The colour dial: every number in `config.highlight`, turned against
--- your own colourscheme with the review redrawing behind it.
---
--- No mapping. It is a thing you do once, when you install this against
--- a scheme it has never met -- or when a tint reads wrong on the file
--- in front of you -- and a key kept for it would be a key kept for
--- something nobody presses twice in a year.
--- Who last wrote each line of this buffer, named beside it -- or the
--- labels taken off again. See `blame.lua`.
function M.blame()
  require("uatis.blame").toggle(vim.api.nvim_get_current_buf())
end

--- Two selections compared: `:'<,'>UatisRegion` takes the lines as A
--- where none is held and as B, compared against A, where one is.
--- `cancel` ends the comparison in this buffer, else drops the A
--- waiting for B. See `region.lua`.
---   opts   { line1, line2, arg } as a command hands them over
function M.region(opts)
  local region = require("uatis.region")
  if opts.arg == "cancel" then
    return region.cancel()
  end
  if opts.arg and opts.arg ~= "" then
    notify.error("unknown argument '" .. opts.arg .. "'; :UatisRegion takes only cancel")
    return
  end
  return region.select(opts.line1, opts.line2)
end

--- Compares `bufnr` against `old_lines` -- any text, no git involved --
--- as `:UatisRegion` compares two selections, in a tab of its own:
--- `]c`/`[c`, `<leader>go` and `<leader>gm` work in it, and `q` ends it.
--- For a plugin that has an old and a new version of something to show.
---   opts.name      what the old side is called, "before" by default
---   opts.first, opts.last
---                  the rows of `bufnr` compared, all of them by default
---   opts.live      an edit inside the rows redraws the comparison
---                  rather than ending it
---   opts.on_close  called once when it ends, however it ends
--- Returns a handle `{ bufnr, tab, close }`, or nil where it cannot
--- compare (an older Neovim, an empty buffer).
function M.compare(bufnr, old_lines, opts)
  if not supported() then
    return nil
  end
  local region = require("uatis.region")
  local r = region.compare(bufnr, old_lines, opts)
  if not r then
    return nil
  end
  return {
    bufnr = bufnr,
    tab = r.tab,
    close = function()
      region.close(bufnr)
    end,
  }
end

function M.colors()
  return require("uatis.colors").open()
end

--- Which file, and which side of the comparison, `bufnr` is showing --
--- as data. nil for a buffer this plugin has nothing to do with.
---
---   side             "new", the live buffer being annotated, or "old",
---                    the window `<leader>go` opens
---   path             inside the repository, as that side names it: the
---                    old name on the old side of a renamed file
---   rev              the sha being compared against, the fork point
---   root             the repository
---   line(row)        on the old side, the line of the file at `rev` that
---                    a row of the buffer shows -- nil for a row of
---                    padding. The two differ side by side
---
--- For anything outside this plugin that has to know what a buffer is
--- before it acts on the line under the cursor -- a review tool wanting
--- to say something about a line this branch deleted, which is a line
--- that exists in no buffer but the one `<leader>go` opens.
---
--- `status` above answers for the new side already and answers with
--- more, being shaped for a statusline; this answers for both sides and
--- with the four things an outside caller needs to identify a line. Its
--- field names are contract, like `status`'s and `review`'s: reading
--- `view.lua` or `oldside.lua` instead means reading private tables
--- whose names are free to change.
function M.showing(bufnr)
  bufnr = (bufnr == nil or bufnr == 0) and vim.api.nvim_get_current_buf() or bufnr
  local v = view.get(bufnr)
  if v then
    return { side = "new", path = v.relpath, rev = v.rev, root = v.root }
  end
  -- Required here rather than at the top: the old side is a window the
  -- reader opens now and then, and an editor that starts is an editor
  -- that has not loaded it.
  v = require("uatis.oldside").view_for(bufnr)
  -- Region A's window is no file at any revision: nothing to identify.
  if v and not v.region then
    return {
      side = "old",
      path = v.old_path or v.relpath,
      rev = v.rev,
      root = v.root,
      -- Side by side, the buffer is the revision laid out against your
      -- side, with blank rows where your side has lines it has not:
      -- row and line number part company at the first of them. Asked
      -- of the view each time, because a relayout redoes the rows.
      line = function(row)
        if v.old_of_row then
          return v.old_of_row[row]
        end
        return not v.align and row or nil
      end,
    }
  end
  return nil
end

--- What is being compared in `bufnr`, as data. nil when nothing is.
---
--- For a statusline, and shaped for one: numbers and strings, no
--- highlight groups and no formatting. The winbar this plugin draws is
--- for the window a review is in, and a reader who wants `+12 -3 · main`
--- in lualine had no way to it that did not mean reading `view.lua` --
--- which is a private table whose field names are free to change.
--- These are not.
---
---   added, removed   lines, counting the unsaved buffer
---   base             what the winbar calls it: a branch, or a revision
---   rev              the sha actually compared against, the fork point
---                    where `base` is a branch
---   path, old_path   inside the repository; `old_path` on a rename
---   backend          "struct" | "line"
---   layout           "inline" | "side"
---   tracks_base      follows the base branch, rather than pinned by
---                    `:Uatis <ref>`
---   degraded         difftastic was asked for and could not answer
---   pending          a structural diff is running: the counts are the
---                    last answer, not this one
---
--- A buffer in a conflict review answers differently -- there is no
--- comparison in it -- and says so with `mode`:
---
---   mode             "conflicts"
---   conflicts        blocks still in the file
---   resolved         blocks settled since the file was opened
---   conflict         which block the cursor is in, or nil
---   path, root       as above
---
--- A buffer two selections are compared in (`:UatisRegion`) has no
--- revision either:
---
---   mode             "region"
---   region           "active"
---   a, b             where each region is, as `file:first–last`
---   added, removed   lines, B against A
---   backend, layout  as above
---   pending          as above
---   degraded         as above
---
--- ...and while a region is held as A, waiting for B, EVERY buffer
--- otherwise answering nil answers { mode = "region", region =
--- "pending", a }: B is chosen somewhere A is often not on screen.
function M.status(bufnr)
  bufnr = (bufnr == nil or bufnr == 0) and vim.api.nvim_get_current_buf() or bufnr
  local v = view.get(bufnr)
  if not v then
    local region = require("uatis.region")
    local r = region.get(bufnr)
    if r then
      local st = region.state(r)
      st.mode, st.region, st.layout = "region", "active", r.layout
      return st
    end
    local conflict = require("uatis.conflict")
    local c = conflict.get(bufnr)
    if not c then
      -- A region held as A, waiting for B: said from any buffer, since
      -- B is chosen somewhere A is often not on screen.
      local held = region.pending()
      if held then
        return {
          mode = "region",
          region = "pending",
          a = region.name_of(held.bufnr, held.first, held.last),
        }
      end
      return nil
    end
    local st = conflict.state(c)
    st.mode = "conflicts"
    st.root, st.path = c.root, c.relpath
    return st
  end
  return {
    added = v.added or 0,
    removed = v.removed or 0,
    base = v.ref,
    rev = v.rev,
    root = v.root,
    path = v.relpath,
    old_path = v.old_path,
    backend = v.backend,
    layout = v.layout,
    tracks_base = v.tracks_base == true,
    degraded = v.unavailable == true,
    -- A structural diff that has not come back yet. A statusline that
    -- shows the counts needs this for the same reason the winbar does:
    -- `+0 -0` while a subprocess is out is not "nothing changed".
    pending = v.pending == true,
  }
end

--- ...and the review this tab is in, as data. nil when none is running.
---
--- The list is what a review IS, so this answers about it and not about
--- whichever buffer is on screen: it is there while every window in the
--- tab shows something else.
---
---   base, rev        as above, for the whole review
---   files            how many the branch changed
---   added, removed   across all of them
---   file             the one the list is standing on, if any
---   window           true while the list has a window up
---   mode             "branch", "commit", "history" or "conflicts"
---   conflicts        in a conflict review: blocks left across the files
---   resolved         ...and blocks settled since the review began
--- How many of a list's files the reader has marked read -- and still
--- has, a file edited since being no longer one of them.
local function read_count(list)
  local n = 0
  for _, f in ipairs(list.files or {}) do
    if read.is_read(list, f) then
      n = n + 1
    end
  end
  return n
end

function M.review()
  local list = pane.get()
  if not list then
    return nil
  end
  local current = list.files and list.files[list.file_idx]
  return {
    base = list.ref,
    rev = list.rev,
    root = list.root,
    files = #(list.files or {}),
    read = read_count(list),
    added = list.stat_added or 0,
    removed = list.stat_removed or 0,
    file = current and current.path or nil,
    tracks_base = list.tracks_base == true,
    window = list.list_win ~= nil and vim.api.nvim_win_is_valid(list.list_win),
    mode = list.conflicts and "conflicts" or (list.history and "history")
      or (list.commit and "commit" or "branch"),
    conflicts = list.conflicts and (list.stat_conflicts or 0) or nil,
    resolved = list.conflicts and (list.stat_resolved or 0) or nil,
  }
end

--- Completion for `:Uatis`, over the same candidates the base prompt
--- offers -- every ref, and the recent commits.
---
--- The first press used to answer with nothing. Refs were fetched
--- asynchronously and cached, which is right for everything else in this
--- plugin and wrong here: a completion that arrives after the reader has
--- stopped pressing `<Tab>` is not an answer, and the reader learns that
--- the command does not complete. So the first call waits for git, with
--- a short deadline, and every call after it is served from the cache
--- and refreshes it behind the reader for the next one.
---
--- Commits only for a lead that looks like a sha. They are candidates
--- here for the same reason they are in the prompt -- a base is often a
--- commit nobody has memorised -- but the command line has no menu
--- column to show a subject line in, and a thousand bare hashes ahead of
--- the branch names would bury them.
local candidates = nil

local function refresh_candidates()
  local dir = vim.fn.getcwd()
  git.root(dir, function(root)
    if root then
      base.candidates(root, function(items)
        candidates = items
      end)
    end
  end)
end

local function completions(arg_lead, want_commits)
  if candidates == nil then
    candidates = base.candidates_sync(vim.fn.getcwd())
  else
    refresh_candidates()
  end

  local out = {}
  if arg_lead == "" then
    -- Nothing typed: the refs, which is what someone pressing `<Tab>`
    -- straight after the command is asking to be shown. Commits are not
    -- a list -- there are a thousand of them and no menu column to say
    -- which is which -- so even the command that is about commits waits
    -- for something to narrow them by.
    for _, item in ipairs(candidates) do
      if item.kind ~= "commit" then
        table.insert(out, item.word)
      end
    end
    return out
  end

  for _, item in ipairs(prompt.rank(candidates, arg_lead)) do
    if item.kind ~= "commit" or want_commits(arg_lead) then
      table.insert(out, item.word)
    end
  end
  return out
end

function M.complete(arg_lead)
  return completions(arg_lead, function(lead)
    return lead:match("^%x%x+$") ~= nil
  end)
end

--- ...and for `:UatisShow`, where a commit is the whole point.
---
--- Every commit ranks, not only the hex-shaped leads: `:Uatis` takes a
--- revision and is usually given a branch, so bare hashes ahead of the
--- branch names would bury them; here the branch names are the unusual
--- answer. Ranking matches a commit's subject line too (see
--- `prompt.rank`), so `:UatisShow rena<Tab>` finds the commit that
--- renamed something -- which is how anyone actually remembers one.
function M.complete_show(arg_lead)
  return completions(arg_lead, function()
    return true
  end)
end

--- The global mappings, from `config.keys.global`.
---
--- Global rather than buffer-local because of when they are pressed: you
--- pick a base branch and turn a diff view on from a buffer that has
--- nothing to do with uatis yet, so there is no buffer for the plugin to
--- have attached anything to. An entry set to `false` is skipped, for
--- anyone who would rather bind the functions themselves.
---
--- What the last call bound is deleted first, because `setup` runs twice
--- on a normal install: `plugin/uatis.lua` sources with the defaults and
--- the user's own call arrives after it. Rebinding without undoing would
--- leave a default still mapped after it had been turned off -- which is
--- the one outcome someone setting a key to `false` is trying to avoid.
local mapped = {}

--- Refuses in the command-line window.
---
--- `q:` is a normal-mode window like any other, so these mappings fire
--- in it -- and every one of them ends in opening a window or leaving
--- the buffer, both of which Neovim forbids there (`E11`). Since the
--- window is two git calls past the keypress, the refusal arrives as a
--- traceback out of a `vim.schedule` callback rather than as an answer
--- to anything the reader did. Say it at the key instead.
local function outside_cmdwin(fn)
  return function()
    if vim.fn.getcmdwintype() ~= "" then
      notify.warn("not from the command-line window")
      return
    end
    fn()
  end
end

local function setup_keymaps()
  for _, m in ipairs(mapped) do
    pcall(vim.keymap.del, m[1], m[2])
  end
  mapped = {}

  local k = config.keys.global
  local mappings = {
    { lhs = k.base_branch, rhs = M.set_base_branch, desc = "[G]it - Set review [B]ase branch and subtree" },
    { lhs = k.toggle_diff, rhs = M.toggle_diff, desc = "[G]it - Toggle [u]atis diff view" },
    { lhs = k.open_pane, rhs = M.open_pane, desc = "[G]it - Open changed files list" },
    { lhs = k.pick_file, rhs = function() M.pick_file() end,
      desc = "[G]it - [P]ick a file of the review" },
    { lhs = k.show_commit, rhs = function() M.show_commit() end,
      desc = "[G]it - Show one commit ([A]gainst its parent)" },
    { lhs = k.at, rhs = function() M.at() end,
      desc = "[G]it - Open project as it was at a revision ([w]orktree)" },
    { lhs = k.history, rhs = function() M.history() end,
      desc = "[G]it - [L]og of commits that touched this file" },
    { lhs = k.since_commit, rhs = function() M.since_commit() end,
      desc = "[G]it - Review everything [S]ince a revision" },
    { lhs = k.conflicts, rhs = function() M.conflicts() end,
      desc = "[G]it - Toggle merge conflicts review" },
    { lhs = k.blame, rhs = function() M.blame() end,
      desc = "[G]it - Toggle who wrote each line (blame)" },
    { lhs = k.region, rhs = function() M.region({ arg = "cancel" }) end,
      desc = "[G]it - End the region comparison, or drop region A" },
  }
  for _, m in ipairs(mappings) do
    if m.lhs and m.lhs ~= "" then
      vim.keymap.set("n", m.lhs, outside_cmdwin(m.rhs), { silent = true, desc = m.desc })
      table.insert(mapped, { "n", m.lhs })
    end
  end

  -- ...and the one key that means something over a selection: the
  -- history of those lines. Read while Visual mode is still on, and the
  -- mode left afterwards, as any key that acts on a selection does.
  -- ...and the selection taken as a region to compare, the same way.
  if k.region and k.region ~= "" then
    vim.keymap.set("x", k.region, outside_cmdwin(function()
      local a, b = vim.fn.line("v"), vim.fn.line(".")
      vim.cmd([[execute "normal! \<Esc>"]])
      M.region({ line1 = math.min(a, b), line2 = math.max(a, b) })
    end), { silent = true, desc = "[G]it - Take these lines as region A, or compare them as B" })
    table.insert(mapped, { "x", k.region })
  end

  if k.history and k.history ~= "" then
    vim.keymap.set("x", k.history, outside_cmdwin(function()
      local a, b = vim.fn.line("v"), vim.fn.line(".")
      vim.cmd([[execute "normal! \<Esc>"]])
      M.history({ range = 2, line1 = math.min(a, b), line2 = math.max(a, b) })
    end), { silent = true, desc = "[G]it - [L]og of commits that touched these lines" })
    table.insert(mapped, { "x", k.history })
  end
end

-- Options whose default is nil, and so absent from `config`.
local OPTIONAL = {
  "diff.struct.graph_limit",
  "diff.struct.parse_error_limit",
  "highlight.delete_bg",
  "highlight.delete_dim_bg",
  "highlight.add_dim_bg",
  "highlight.ours_bg",
  "highlight.theirs_bg",
}

--- Applies `opts` over `config`, then installs the command's neighbours:
--- the global keys and the highlight groups.
---
--- Called for you by `plugin/uatis.lua`, so the plugin works with nothing
--- in your config at all. Calling it yourself with a table is how you
--- change anything -- naming only the keys you mean, at any depth:
---
---   require("uatis").setup({
---     keys = { global = { toggle_diff = "<leader>dr", base_branch = false } },
---     pane = { auto_open = false },
---     diff = { default_backend = "line" },
---   })
---
--- Safe to call more than once, and expected to be: the second call is the
--- user's, arriving after the one that ran with the defaults, and it
--- re-points the mappings rather than adding to them.
function M.setup(opts)
  if opts ~= nil then
    if type(opts) ~= "table" then
      notify.error("setup() takes a table of options")
      return
    end
    require("common.config").merge(config, opts, { name = "uatis", optional = OPTIONAL })
  end

  if not supported() then
    notify.error(
      ("needs Neovim %d.%d or newer"):format(FLOOR[1], FLOOR[2]))
    return
  end

  local group = vim.api.nvim_create_augroup("Uatis", { clear = true })
  setup_keymaps()
  require("common.hl").watch("uatis", function()
    overlay.setup_highlights()
    require("uatis.blame").setup_highlights()
  end)
  -- The tabs this plugin opened for itself go before the editor does.
  -- `ExitPre` and not `VimLeavePre`: a session is saved on
  -- `VimLeavePre`, and whoever registered theirs first runs first --
  -- which, for a config that sets one up in `init.lua`, is before any
  -- plugin has been loaded at all. `ExitPre` comes ahead of all of it.
  -- It fires on an exit that is then refused over a modified buffer, and
  -- the reviews are gone then too; they cost a key to open again, and
  -- the file the reader was asked to save does not. How the tabs go
  -- matters here -- see `pane.close_owned`.
  vim.api.nvim_create_autocmd("ExitPre", {
    group = group,
    callback = function()
      pcall(pane.close_owned)
    end,
  })
end


-- What a commit's copy is, for a plugin acting on the file under the
-- cursor: every buffer of a revision is made through this module.
require("uatis.source").register()

return M
