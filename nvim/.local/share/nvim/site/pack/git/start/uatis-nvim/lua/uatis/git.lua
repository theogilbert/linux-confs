-- Async git. Every call goes through vim.system() and reports back via a
-- callback; nothing here blocks the UI.
--
-- The repo root is resolved once, up front, and then passed explicitly to
-- every function -- a comparison is scoped to one repository, so there
-- is no per-buffer path bookkeeping to do.
--
-- Reads are cheap to repeat and expensive to get wrong, so blobs and
-- commit patches are cached content-addressably (by revision + path). The
-- caches are never evicted; an editing session is short-lived and the whole
-- point is that stepping back to a commit you already looked at is
-- instant.

local M = {}

local blob_cache = {}  -- "root\0rev:path" -> string | false (confirmed miss)
local patch_cache = {} -- "root\0sha"      -> string

local function key(...)
  return table.concat({ ... }, "\0")
end

--- The start of every git command line here.
---
--- `core.quotepath=false` because git escapes any byte outside ASCII in
--- the paths it prints -- `"caf\303\251.lua"`, quotes and all -- and a
--- path that has been through that matches no buffer name we could look
--- it up by, so the file silently drops out of everything downstream.
---
--- `log.showSignature=false` because, set, git prints the verdict on a
--- signed commit's signature on STDOUT ahead of the `--format` asked for:
--- a commit read as "git said nothing about it", and the `Good
--- signature` line taken for the first line of its message.
local function git_cmd(root)
  return { "git", "--no-pager", "-c", "core.quotepath=false",
    "-c", "log.showSignature=false", "-C", root }
end

--- Runs git and hands (ok, stdout, stderr) back on the main loop.
local function run(root, args, cb)
  local cmd = git_cmd(root)
  vim.list_extend(cmd, args)
  -- `text = true` is load-bearing beyond the type it returns: it also
  -- turns CRLF into LF. A repository that stores its line endings the
  -- Windows way hands back a blob whose every line ends in `\r`, while
  -- the buffer beside it has them stripped into `fileformat=dos` -- so
  -- without this every line of every file would differ from itself and
  -- the whole review would be one wholesale rewrite.
  vim.system(cmd, { text = true }, function(res)
    vim.schedule(function()
      cb(res.code == 0, res.stdout or "", res.stderr or "")
    end)
  end)
end

M.run = run

--- Repo root containing `path` (a file or directory). cb(root|nil).
---
--- Treats empty stdout as a failure independently of the exit code: an
--- interrupted git call can exit 0 with nothing on stdout, and an empty
--- root is not nil, so a plain `if not root` guard downstream would let it
--- through and produce garbage paths with nothing pointing at the cause.
function M.root(path, cb)
  local dir = vim.fn.isdirectory(path) == 1 and path or vim.fn.fnamemodify(path, ":h")
  vim.system({ "git", "-C", dir, "rev-parse", "--show-toplevel" }, { text = true }, function(res)
    vim.schedule(function()
      local out = res.code == 0 and vim.trim(res.stdout or "") or ""
      cb(out ~= "" and out or nil)
    end)
  end)
end

--- `git rev-parse --abbrev-ref <ref>`. Returns the literal string "HEAD"
--- when HEAD is detached, a branch name otherwise.
function M.abbrev_ref(root, ref, cb)
  run(root, { "rev-parse", "--abbrev-ref", ref }, function(ok, out)
    cb(ok and vim.trim(out) or nil)
  end)
end

--- `git rev-parse <rev>` -- full sha for any rev expression.
function M.rev_parse(root, rev, cb)
  run(root, { "rev-parse", rev }, function(ok, out)
    cb(ok and vim.trim(out) or nil)
  end)
end

--- Fork point of the two refs. A comparison is "everything src added since it
--- diverged from target", which is the merge base, not target's tip.
function M.merge_base(root, a, b, cb)
  run(root, { "merge-base", a, b }, function(ok, out)
    cb(ok and vim.trim(out) or nil)
  end)
end

--- File content at a revision, cached. cb(text|nil) -- nil means the path
--- did not exist at that revision, which is a normal answer (a file added
--- by the branch has no base-side blob), not an error.
function M.blob(root, rev, path, cb)
  local k = key(root, rev .. ":" .. path)
  local hit = blob_cache[k]
  if hit ~= nil then
    -- Deferred for the same reason as commit_patch: a cache hit must not
    -- answer sooner than a miss, or callbacks land out of order.
    vim.schedule(function()
      cb(hit or nil)
    end)
    return
  end
  run(root, { "show", rev .. ":" .. path }, function(ok, out)
    if not ok then
      blob_cache[k] = false
      cb(nil)
      return
    end
    -- git appends a trailing newline; splitting on \n without stripping it
    -- first manufactures a phantom empty final line, which then reads as a
    -- spurious one-line diff between two byte-identical revisions.
    local text = (out:gsub("\n$", ""))
    blob_cache[k] = text
    cb(text)
  end)
end

-- ------------------------------------------------------------------
-- A merge in progress
-- ------------------------------------------------------------------

--- The paths with unmerged entries in the index: the files a merge, a
--- rebase or a cherry-pick stopped on. cb({ path, ... }).
function M.unmerged(root, cb)
  run(root, { "diff", "--name-only", "--diff-filter=U", "-z" }, function(ok, out)
    if not ok then
      cb({})
      return
    end
    local paths = {}
    for path in out:gmatch("([^%z]+)") do
      table.insert(paths, path)
    end
    cb(paths)
  end)
end

--- One side of an unmerged path, out of the index: stage 1 is the
--- base, 2 ours, 3 theirs. cb(text|nil) -- nil where the stage does not
--- exist, as the base does not for a file both sides added.
---
--- Not through `blob`: that cache is content-addressed by revision and
--- never evicted, and `:1:path` names whatever the index holds at the
--- moment, which the next merge replaces.
function M.stage(root, n, path, cb)
  run(root, { "show", ":" .. n .. ":" .. path }, function(ok, out)
    if not ok then
      cb(nil)
      return
    end
    cb((out:gsub("\n$", "")))
  end)
end

--- The last commit at or before `rev` that touched lines `from`..`to`
--- of `path` as they stand AT `rev`: `git log -L`, which follows the
--- lines back through the edits that moved them. cb(commit|nil, err).
--- Only the header is read; `-L` prints the diff as well and there is
--- no flag that stops it.
function M.touched(root, rev, path, from, to, cb)
  run(root, { "log", "-1", "--date=short", "--no-patch",
    "--format=%H%x09%h%x09%ad%x09%an%x09%s",
    "-L", string.format("%d,%d:%s", from, to, path), rev }, function(ok, out, err)
    if not ok then
      cb(nil, vim.trim(err or ""))
      return
    end
    local sha, short, date, author, subject =
      out:match("^(%S+)\t(%S+)\t([^\t]*)\t([^\t]*)\t([^\r\n]*)")
    if not sha then
      cb(nil, "git said nothing about those lines")
      return
    end
    cb({ sha = sha, short = short, date = date, author = author, subject = subject })
  end)
end

--- Diff from a revision to the WORKING TREE, `git diff <rev>` with no
--- second revision. Not a range: the in-place view measures the live
--- buffer against a revision, so the file list beside it has to count the
--- same thing -- committed and uncommitted changes together. A range would
--- list a file whose edit is still unsaved as unchanged.
---
--- Untracked files are absent, which is what `git diff` means; a file git
--- has never seen has no revision to be measured against.
---
--- cb(text|nil, err) -- nil is a failed call, and `err` is git's own
--- complaint about it.
--- Spelled out against the reader's own git config, which is allowed to
--- make `git diff` print something no unified-diff parser can read. This
--- is the only place the plugin parses git's own diff output rather than
--- diffing text itself, so it is the only place that breaks -- and it
--- breaks silently, as an empty file list beside a buffer visibly full
--- of changes. `diff.external`/`GIT_EXTERNAL_DIFF` (difftastic, very
--- plausibly, on a machine that has it) replaces the output wholesale;
--- `color.ui = always` wraps every line in escapes; `diff.noprefix` and
--- `diff.mnemonicPrefix` rename the `a/`/`b/` the header is found by.
---
--- No context, because the hunks are the review's CHUNKS -- what a mark
--- is on, what the bar counts, what a `]c` leaves. With context, two
--- changes six lines apart are one hunk to git and two stops to the
--- reader, a chunk's fingerprint moves when a line beside it does, and
--- the reader's own `diff.context` decides how coarse all of that is.
--- Without it a hunk is a run of changed lines and nothing else -- and
--- `--inter-hunk-context=0` keeps it so: `diff.interHunkContext` joins
--- hunks fewer than N lines apart even at `--unified=0`, printing the
--- unchanged lines between them as context inside one chunk.
--- `--find-renames` for the same reason against `diff.renames=false`,
--- which turns every rename into a deletion and an addition.
local DIFF_FLAGS = { "--no-ext-diff", "--no-color", "--no-textconv", "--unified=0",
  "--inter-hunk-context=0", "--find-renames", "--src-prefix=a/", "--dst-prefix=b/" }

local function diff(root, revs, cb)
  local args = { "diff" }
  vim.list_extend(args, DIFF_FLAGS)
  vim.list_extend(args, revs)
  run(root, args, function(ok, out, err)
    -- The error text is handed back rather than swallowed: the caller
    -- draws an empty list either way, and "no files changed" and "git
    -- refused to answer" look identical on screen unless it can say so.
    if ok then
      cb(out)
    else
      cb(nil, vim.trim(err or ""))
    end
  end)
end

function M.diff_since(root, rev, cb)
  diff(root, { rev }, cb)
end

--- Diff BETWEEN two revisions, `git diff <a> <b>`. What one commit did,
--- when `a` is its parent -- the working tree has no part in it, which is
--- the whole difference from `diff_since`: a commit is finished, and what
--- it changed cannot depend on what is unsaved now.
function M.diff_range(root, a, b, cb)
  diff(root, { a, b }, cb)
end

--- The commits of `from..to`, oldest first: cb({ { sha, short, date,
--- author, subject }, ... }).
---
--- `--first-parent`, so a branch that merged the base back into itself
--- is a list of the commits its author wrote rather than of everything
--- that has ever been merged into it. Reviewing means reading what
--- somebody did, in the order they did it, and the merges they took in
--- along the way are not that.
---
--- Oldest first because that is the order the work happened in, and the
--- order `12/17` has to count in for the number to mean anything.
function M.commits_between(root, from, to, cb)
  run(root, { "log", "--first-parent", "--reverse", "--date=short",
    "--format=%H%x09%h%x09%ad%x09%an%x09%P%x09%s", from .. ".." .. to },
    function(ok, out)
      if not ok then
        cb({})
        return
      end
      local commits = {}
      for line in out:gmatch("[^\r\n]+") do
        local sha, short, date, author, parents, subject =
          line:match("^(%S+)\t(%S+)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t(.*)$")
        if sha then
          -- The first parent, each commit's own: the first commit's is
          -- not `from` where `from` is the base's tip and the base has
          -- moved on since the branch left it.
          table.insert(commits, {
            sha = sha, short = short, date = date,
            author = author, subject = subject,
            parent = parents:match("^(%S+)"),
          })
        end
      end
      cb(commits)
    end)
end

--- The empty tree's name in this repository: cb(sha|nil, err). What a
--- commit with no parent is measured against.
local function empty_tree(root, cb)
  run(root, { "hash-object", "-t", "tree", "/dev/null" }, function(made, tree, why)
    if not made or vim.trim(tree) == "" then
      cb(nil, "the empty tree has no name here: " .. vim.trim(why or ""))
      return
    end
    cb(vim.trim(tree))
  end)
end

--- One commit, and the revision its diff is measured against:
--- cb({ sha, short, date, author, subject }, parent) -- or cb(nil, nil,
--- err) for a rev git will not resolve.
---
--- The FIRST parent, which is the same choice `--first-parent` makes
--- above: what a merge commit did is what it brought in, and that is its
--- diff against the branch it landed on rather than against the branch
--- it merged.
---
--- A commit with no parent at all -- the first in the repository -- is
--- measured against the empty tree, and git is asked to name that rather
--- than the constant being written in here: the one everybody quotes is
--- the sha1 empty tree, and a repository built with sha256 objects has a
--- different one.
---
--- `^{commit}` so a tag resolves to what it points at, and so a string
--- that is merely hex-shaped is refused here rather than three calls
--- later.
function M.commit(root, rev, cb)
  run(root, { "log", "-1", "--no-walk", "--date=short",
    "--format=%H%x09%h%x09%ad%x09%an%x09%P%x09%s", rev .. "^{commit}" },
    function(ok, out, err)
      if not ok then
        cb(nil, nil, vim.trim(err or ""))
        return
      end
      local sha, short, date, author, parents, subject =
        out:match("^(%S+)\t(%S+)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\r\n]*)")
      if not sha then
        cb(nil, nil, "git said nothing about " .. rev)
        return
      end
      local commit = {
        sha = sha, short = short, date = date, author = author, subject = subject,
      }
      local first = parents:match("^(%S+)")
      if first then
        cb(commit, first)
        return
      end
      -- Said on the commit itself as well as answered here, because
      -- what a caller does about it is not only which revision to diff
      -- against: there is no `<sha>^` to name in a header either.
      commit.orphan = true
      empty_tree(root, function(tree, why)
        if not tree then
          cb(nil, nil, why)
          return
        end
        cb(commit, tree)
      end)
    end)
end

--- The commits that touched part of the tree, oldest first -- what
--- `git log` says about one file, one directory, or a run of lines in a
--- file. cb(commits|nil, err), each commit carrying `parent`: the
--- revision it is measured against, as `commit` above answers it.
---
--- `subject` is { path, dir, from, to, rev }: `path` inside the
--- repository ("" with `dir` for all of it), `from`..`to` the lines of
--- it as they stand at `rev` (HEAD when nil).
---
--- A FILE is followed across renames (`--follow`), since the history of
--- a file is not over the day it was moved, and each commit is told what
--- the file was called in it (`path`) -- which is how the list finds its
--- row in a commit's diff. A run of lines is `git log -L`, which follows
--- the lines themselves, through the edits that moved them; the first
--- hunk git prints for a commit says where they stood in it (`row`), so
--- the reader lands on the lines rather than at the top of the file.
--- `-L` prints that diff whether asked or not, and it is the only place
--- the answer is. A directory is neither: `--follow` takes one path.
---
--- Oldest first, like `commits_between`: the walk counts that way, and
--- `]C` means forward in time wherever it is pressed.
function M.history(root, subject, cb)
  local fmt = "--format=%x01%H%x09%h%x09%ad%x09%an%x09%P%x09%s"
  local rev = subject.rev or "HEAD"
  local args
  if subject.from then
    args = { "log", "--date=short", fmt, "-L",
      string.format("%d,%d:%s", subject.from, subject.to, subject.path), rev }
  elseif subject.dir then
    args = { "log", "--date=short", fmt, rev }
    if subject.path ~= "" then
      vim.list_extend(args, { "--", subject.path })
    end
  else
    args = { "log", "--date=short", "--follow", "--name-status", fmt, rev,
      "--", subject.path }
  end
  run(root, args, function(ok, out, err)
    if not ok then
      cb(nil, vim.trim(err or ""))
      return
    end
    local newest_first, cur = {}, nil
    for line in out:gmatch("[^\n]+") do
      if line:sub(1, 1) == "\1" then
        local sha, short, date, author, parents, subj =
          line:sub(2):match("^(%S+)\t(%S+)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\r]*)")
        cur = sha and {
          sha = sha, short = short, date = date, author = author,
          subject = subj, parent = parents:match("^(%S+)"),
        } or nil
        table.insert(newest_first, cur)
      elseif cur and subject.from then
        -- The first of each, and only the first: after them come the
        -- lines of the diff, and an added line that reads `++ b/x` is
        -- `+++ b/x` in the patch.
        if not cur.path then
          cur.path = line:match("^%+%+%+ b/(.+)$")
        end
        if not cur.row then
          cur.row = tonumber(line:match("^@@ %-%S+ %+(%d+)"))
        end
      elseif cur and not subject.dir then
        -- `R100<TAB>old<TAB>new`, `M<TAB>path`: the name it has after
        -- the commit is the last field.
        local status, rest = line:match("^(%u)%d*\t(.+)$")
        if status then
          cur.path = rest:match("([^\t]+)$")
        end
      end
    end
    local commits = {}
    for i = #newest_first, 1, -1 do
      table.insert(commits, newest_first[i])
    end
    local orphans = vim.tbl_filter(function(c) return not c.parent end, commits)
    if #orphans == 0 then
      cb(commits)
      return
    end
    empty_tree(root, function(tree, why)
      if not tree then
        cb(nil, why)
        return
      end
      for _, c in ipairs(orphans) do
        c.parent, c.orphan = tree, true
      end
      cb(commits)
    end)
  end)
end

--- One commit's whole message, subject and body: cb(text).
---
--- Not fetched with the commit itself. A walk reads a thousand of them
--- and a body is the one field nothing draws until it is asked for --
--- the header has room for a subject and no more.
function M.commit_message(root, sha, cb)
  run(root, { "log", "-1", "--no-walk", "--format=%B", sha }, function(ok, out)
    cb(ok and vim.trim(out or "") or "")
  end)
end

--- Who last wrote each line of `path`: cb(runs|nil, err), `runs` in
--- order of row, each { from, to, path, orig, commit } -- `from`..`to`
--- rows of the text blamed, `path`/`orig` the name and row its first
--- line had IN that commit (a rename and an edit above it both move
--- it), and `commit` one table per sha, shared by its runs: { sha,
--- short, author, time, summary, uncommitted, boundary }.
---
--- `text`, where given, is blamed in place of the file on disk --
--- `--contents -` -- which is what lets the reader's own buffer be
--- blamed with its unsaved edits: git answers about exactly these
--- lines, the ones it has never seen as `uncommitted`, and no row has
--- to be mapped back from the disk's numbering to the buffer's. `rev`
--- blames as of that revision instead of the working tree.
---
--- `-M` and not `-C`: a line moved within the file keeps the commit
--- that wrote it, but lines found again in ANOTHER file are git's guess
--- by similarity, and a guess that names the wrong author is worse than
--- naming the commit that did the copying. `blame.ignoreRevsFile` is
--- git's own to apply, and it does.
---
--- `--incremental` for its shape rather than for streaming: each commit's
--- headers come once, beside a run of lines and not one entry per line.
function M.blame(root, rev, path, text, cb)
  local cmd = git_cmd(root)
  vim.list_extend(cmd, { "blame", "--incremental", "-M" })
  if text then
    vim.list_extend(cmd, { "--contents", "-" })
  end
  if rev then
    table.insert(cmd, rev)
  end
  vim.list_extend(cmd, { "--", path })
  -- A trailing newline, as the file on disk has one: without it git
  -- reads the last line as changed from a version that ended in one.
  local stdin = text and (text:sub(-1) == "\n" and text or (text .. "\n")) or nil
  vim.system(cmd, { text = true, stdin = stdin }, function(res)
    vim.schedule(function()
      if res.code ~= 0 then
        return cb(nil, vim.trim(res.stderr or ""))
      end
      local commits, runs, cur = {}, {}, nil
      for line in (res.stdout or ""):gmatch("[^\n]+") do
        local sha, orig, final, n = line:match("^(%x+) (%d+) (%d+) (%d+)$")
        if sha and #sha >= 40 then
          local c = commits[sha]
          if not c then
            c = { sha = sha, short = sha:sub(1, 7), uncommitted = sha:match("^0+$") ~= nil }
            commits[sha] = c
          end
          cur = { from = tonumber(final), to = tonumber(final) + tonumber(n) - 1,
            commit = c, orig = tonumber(orig) }
          table.insert(runs, cur)
        elseif cur then
          local k, v = line:match("^(%S+) ?(.*)$")
          local c = cur.commit
          if k == "author" then
            c.author = v
          elseif k == "author-time" then
            c.time = tonumber(v)
          elseif k == "summary" then
            c.summary = v
          elseif k == "boundary" then
            c.boundary = true
          elseif k == "filename" then
            -- Per run, not per commit: a commit may hold the lines under
            -- two names when a rename and an edit happened in it.
            cur.path = v
          end
        end
      end
      table.sort(runs, function(a, b) return a.from < b.from end)
      -- git hands one commit's adjacent lines back in pieces wherever it
      -- found them in separate passes; drawn, that would label the same
      -- run twice.
      local out = {}
      for _, r in ipairs(runs) do
        local last = out[#out]
        if last and last.commit == r.commit and last.to + 1 == r.from then
          last.to = r.to
        else
          table.insert(out, r)
        end
      end
      cb(out)
    end)
  end)
end

--- What commit `sha` did to lines `from`..`to` of `path` as it left
--- them: cb(lines), the hunks of `git log -L` from the first `@@` on,
--- `{}` where git says nothing. `-1` from `sha` itself, so the commit
--- shown is that one -- `-L` would otherwise walk on to every earlier
--- commit that touched the lines.
function M.line_patch(root, sha, path, from, to, cb)
  run(root, { "log", "-1", "--format=", "--no-color", "--no-ext-diff",
    "-L", string.format("%d,%d:%s", from, to, path), sha }, function(ok, out)
    local lines, started = {}, false
    -- `vim.split`, not `gmatch("[^\n]*")`: LuaJIT's gmatch also yields
    -- the empty match at every newline, a blank row under each line.
    for _, line in ipairs(vim.split((ok and out) or "", "\n", { plain = true })) do
      started = started or line:match("^@@") ~= nil
      if started then
        table.insert(lines, line)
      end
    end
    while #lines > 0 and lines[#lines] == "" do
      table.remove(lines)
    end
    cb(lines)
  end)
end

--- When `sha` was made, to the second and with its offset: cb({ author,
--- committer, epoch }), `committer` nil where it is the same moment --
--- it differs after a rebase or a cherry-pick, and says when this copy
--- of the work came to be. `epoch` is the author date's, for "how long
--- ago".
function M.commit_times(root, sha, cb)
  run(root, { "log", "-1", "--no-walk", "--date=format:%Y-%m-%d %H:%M:%S %z",
    "--format=%ad%x00%cd%x00%at", sha }, function(ok, out)
    local author, committer, epoch = (ok and out or ""):match("^([^%z]*)%z([^%z]*)%z(%d+)")
    if not author then
      return cb(nil)
    end
    cb({ author = author, committer = committer ~= author and committer or nil,
      epoch = tonumber(epoch) })
  end)
end

--- What a file shown at a commit carries above its first line:
--- cb(datetime, message), the author date to the second and the whole
--- message. The author date, as everywhere else here: it is when the work
--- was done, where the committer's is when it was last rebased.
function M.commit_card(root, sha, cb)
  run(root, { "log", "-1", "--no-walk", "--date=format:%Y-%m-%d %H:%M:%S",
    "--format=%ad%x00%B", sha }, function(ok, out)
    local date, message = (ok and out or ""):match("^([^%z]*)%z(.*)$")
    cb(date or "", vim.trim(message or ""))
  end)
end

--- Files git has never been told about: `ls-files --others
--- --exclude-standard`, so what `.gitignore` covers is not in it.
--- cb({ path, ... }), repo-relative.
---
--- `-z`, because this is the one list whose entries are paths straight
--- from the filesystem: a newline is a legal character in a filename and
--- splitting on it would turn one file into two that do not exist.
function M.untracked(root, cb)
  run(root, { "ls-files", "--others", "--exclude-standard", "-z" }, function(ok, out)
    if not ok then
      cb({})
      return
    end
    local paths = {}
    for path in out:gmatch("([^%z]+)") do
      table.insert(paths, path)
    end
    cb(paths)
  end)
end

--- Every directory git tracks something under, in path order:
--- cb({ "lua", "lua/uatis", ... }).
---
--- Derived from `ls-files` rather than asked for outright, because git
--- has no command that lists directories: `ls-tree -d -r` comes closest
--- and answers about a COMMIT, where a directory added and not yet
--- committed is exactly one someone might want to scope a review to.
function M.dirs(root, cb)
  run(root, { "ls-files", "-z" }, function(ok, out)
    if not ok then
      cb({})
      return
    end
    local seen, dirs = {}, {}
    for path in out:gmatch("([^%z]+)") do
      local at = path:find("/", 1, true)
      while at do
        local d = path:sub(1, at - 1)
        if not seen[d] then
          seen[d] = true
          table.insert(dirs, d)
        end
        at = path:find("/", at + 1, true)
      end
    end
    table.sort(dirs)
    cb(dirs)
  end)
end

--- Where HEAD is, and whether the working tree has moved off it:
--- cb({ branch = "main"|nil, dirty = true|false }).
---
--- One call for both, which is what `--branch` is for: they are asked
--- together and answering them apart is two subprocesses per re-read of
--- the list.
---
--- `branch` is nil on a detached HEAD -- git says `## HEAD (no branch)`,
--- which matches neither pattern here -- and on a repository with no
--- commits yet, where there is a branch name but nothing on it.
---
--- Dirty means anything at all: a modification, a staged change, a file
--- git has never been told about. The question is whether the working
--- tree IS the branch, and an untracked file is one of the ways it is
--- not.
function M.head_state(root, cb)
  run(root, { "status", "--porcelain=v1", "--branch" }, function(ok, out)
    if not ok then
      cb({ branch = nil, dirty = true })
      return
    end
    local lines = vim.split(out, "\n", { plain = true })
    local head = lines[1] or ""
    -- `## main...origin/main [ahead 1]` where there is an upstream and
    -- `## main` where there is not. Matched up to the `...` rather than
    -- by a character class, since a branch may be called `v1.2.x`.
    local branch = head:match("^## (.-)%.%.%.") or head:match("^## (%S+)%s*$")
    local dirty = false
    for i = 2, #lines do
      if lines[i] ~= "" then
        dirty = true
        break
      end
    end
    cb({ branch = branch, dirty = dirty })
  end)
end

--- The default branch, read off `origin/HEAD`. cb("origin/main"|nil).
---
--- Kept remote-qualified rather than trimmed to `main`. It is the ref that
--- is guaranteed to exist -- a clone need not have a local branch of that
--- name at all -- and it is the tip a forge would compare against, so a
--- local branch that has drifted cannot quietly change what this means.
function M.origin_head(root, cb)
  run(root, { "symbolic-ref", "--short", "refs/remotes/origin/HEAD" }, function(ok, out)
    local name = ok and vim.trim(out) or ""
    cb(name ~= "" and name or nil)
  end)
end

--- Does `name` name something? cb(true|false).
function M.verify_ref(root, name, cb)
  run(root, { "rev-parse", "--verify", "--quiet", name .. "^{commit}" }, function(ok, out)
    cb(ok and vim.trim(out) ~= "")
  end)
end

--- Is `name` a remote-tracking branch? cb(true|false).
---
--- By what git resolves it to rather than by its spelling: a local
--- branch may be called `origin/x`, and a remote need not be `origin`.
function M.is_remote_ref(root, name, cb)
  run(root, { "rev-parse", "--verify", "--quiet", "--symbolic-full-name", name },
    function(ok, out)
      cb(ok and vim.startswith(vim.trim(out), "refs/remotes/"))
    end)
end

--- Runs git and WAITS, up to `timeout` ms. Returns stdout, or nil.
---
--- The one synchronous call in this module, and it exists for the
--- command line: `:Uatis <Tab>` is a question with a deadline -- an
--- answer that arrives after the reader has finished typing is not an
--- answer. Everything else here is a callback for the good reason that
--- nothing else is waiting on a keypress.
local function sync(dir, args, timeout)
  local cmd = git_cmd(dir)
  vim.list_extend(cmd, args)
  local ok, res = pcall(function()
    return vim.system(cmd, { text = true }):wait(timeout or 300)
  end)
  if not ok or not res or res.code ~= 0 then
    return nil
  end
  return res.stdout or ""
end

local REFS = { "for-each-ref",
  "--format=%(refname)%09%(refname:short)%09%(creatordate:short)",
  "refs/heads", "refs/tags", "refs/remotes" }

--- `%x09`, not `%09`: `git log` takes the hex escape, and `%09` reaches
--- the output as the two characters it looks like -- which is one field,
--- and no commits at all by the time it has been split.
---
--- The author date rather than the committer's: it is the date the work
--- was done, which is the one the reader is remembering, and a rebase
--- does not move it.
local function log_args(limit)
  return { "log", "--all", "--date=short", "--format=%h%x09%ad%x09%s",
    "-n", tostring(limit) }
end

local function parse_refs(out)
  local groups = { branch = {}, tag = {}, remote = {} }
  for line in (out or ""):gmatch("[^\r\n]+") do
    local full, short, date = line:match("^(%S+)\t([^\t]+)\t?(.*)$")
    if full then
      local kind = full:match("^refs/tags/") and "tag"
        or full:match("^refs/remotes/") and "remote"
        or "branch"
      table.insert(groups[kind], { name = short, kind = kind, date = date })
    end
  end
  local refs = {}
  for _, kind in ipairs({ "branch", "tag", "remote" }) do
    vim.list_extend(refs, groups[kind])
  end
  return refs
end

local function parse_commits(out)
  local commits = {}
  for line in (out or ""):gmatch("[^\r\n]+") do
    local sha, date, subject = line:match("^(%S+)\t([^\t]*)\t(.*)$")
    if sha then
      table.insert(commits, { sha = sha, date = date, subject = subject })
    end
  end
  return commits
end

--- Every ref, with what each one is and when it was made:
--- cb({ { name, kind, date }, ... }), where kind is "branch", "tag" or
--- "remote" and date is `YYYY-MM-DD`.
---
--- `creatordate`, not `committerdate`: an annotated tag is an object of
--- its own, with a tagger and no committer, so the column comes back
--- empty for exactly the refs a date is most wanted on.
---
--- Ordered by kind rather than by name. git answers in refname order,
--- which is `refs/heads`, then `refs/remotes`, then `refs/tags` -- so in
--- a repository with a few hundred branches the tags are past the end of
--- any list anyone looks at, and the reader concludes there are none.
--- Local branches first, then tags, then the remote-tracking refs, which
--- are the many and the least often typed.
function M.refs(root, cb)
  run(root, REFS, function(ok, out)
    cb(ok and parse_refs(out) or {})
  end)
end

--- ...and the same answer without waiting, for the command line. `dir`
--- need not be the repository root: git resolves it from anywhere
--- inside one.
function M.refs_sync(dir, timeout)
  return parse_refs(sync(dir, REFS, timeout))
end

--- Recent commits, newest first: cb({ { sha, date, subject }, ... }),
--- with the date as `YYYY-MM-DD`.
---
--- `--all` rather than HEAD: the commit worth comparing against is as
--- likely to be on the branch you are about to review as on the one you
--- are standing on. Abbreviated shas, because that is what a reader
--- copies out of a forge page or a `git log` and what git resolves back.
function M.commits(root, limit, cb)
  run(root, log_args(limit), function(ok, out)
    cb(ok and parse_commits(out) or {})
  end)
end

--- ...and the waiting version, for the command line.
function M.commits_sync(dir, limit, timeout)
  return parse_commits(sync(dir, log_args(limit), timeout))
end

return M
