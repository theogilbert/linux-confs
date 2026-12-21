-- What a turn changed in the project, as git sees it: the working tree
-- written as a tree object when the turn starts and again when it
-- ends, through a copy of the index so the user's own is never
-- touched. Whatever wrote the files -- an edit tool, a command, a
-- formatter it ran -- the two trees tell. Outside a git work tree
-- there is nothing to compare, and nothing is shown.
local notify = require("common.notify").new("relay")

local M = {}

local function git(args, opts)
  opts = opts or {}
  local cmd = vim.list_extend({ "git" }, args)
  local ok, res = pcall(function()
    return vim.system(cmd, { cwd = opts.cwd, env = opts.env, text = true }):wait(10000)
  end)
  if not ok or res.code ~= 0 then
    return nil, ok and vim.trim(res.stderr or "") or res
  end
  return res.stdout
end

--- The top of the work tree `dir` is in, or nil outside one.
function M.root(dir)
  local out = git({ "rev-parse", "--show-toplevel" }, { cwd = dir or vim.fn.getcwd() })
  return out and vim.trim(out) or nil
end

--- The work tree under `root` as it is on disk, ignored files left
--- out, as the id of a tree object; nil where git cannot write it.
function M.snapshot(root)
  local index = git(
    { "rev-parse", "--path-format=absolute", "--git-path", "index" },
    { cwd = root }
  )
  if not index then
    return nil
  end
  -- From a copy of the index, so only the files changed since it was
  -- written are read again.
  local tmp = vim.fn.tempname()
  index = vim.trim(index)
  vim.uv.fs_copyfile(index, tmp)
  -- With the index's own times: git takes a file whose stat data matches
  -- its entry as unchanged, unless the entry is as new as the index
  -- ("racily clean"). A copy dated now would hide an edit of the same
  -- size made in the second the index was written.
  local st = vim.uv.fs_stat(index)
  if st then
    local function at(t)
      return t.sec + t.nsec / 1e9
    end
    vim.uv.fs_utime(tmp, at(st.atime), at(st.mtime))
  end
  local env = { GIT_INDEX_FILE = tmp }
  local tree
  if git({ "add", "--all", "--", "." }, { cwd = root, env = env }) then
    tree = git({ "write-tree" }, { cwd = root, env = env })
  end
  os.remove(tmp)
  return tree and vim.trim(tree) or nil
end

--- What differs between trees `before` and `after` under `root`:
--- `{ status, path, added, removed }` for each file, its status `A`,
--- `M` or `D` and its path from `root`; the counts nil for a binary
--- file.
function M.diff(root, before, after)
  local status = git(
    { "diff", "--no-renames", "--name-status", "-z", before, after },
    { cwd = root }
  )
  local counts = git({ "diff", "--no-renames", "--numstat", "-z", before, after }, { cwd = root })
  if not status or not counts then
    return {}
  end
  local by_path = {}
  local fields = vim.split(counts, "\0", { plain = true })
  for _, f in ipairs(fields) do
    local added, removed, path = f:match("^(%S+)\t(%S+)\t(.+)$")
    if path then
      by_path[path] = { tonumber(added), tonumber(removed) }
    end
  end
  local files = {}
  fields = vim.split(status, "\0", { plain = true })
  for i = 1, #fields - 1, 2 do
    local path = fields[i + 1]
    local n = by_path[path] or {}
    table.insert(files, { status = fields[i]:sub(1, 1), path = path, added = n[1], removed = n[2] })
  end
  return files
end

--- A turn starting in the current directory: `{ root, before }`, or
--- nil outside a git work tree.
function M.start()
  local root = M.root()
  local before = root and M.snapshot(root)
  return before and { root = root, before = before } or nil
end

--- The turn `start` began, ended: the change it made, `{ root,
--- before, after, files }`, or nil where it changed nothing.
function M.finish(turn)
  local after = M.snapshot(turn.root)
  if not after or after == turn.before then
    return nil
  end
  local files = M.diff(turn.root, turn.before, after)
  if #files == 0 then
    return nil
  end
  return { root = turn.root, before = turn.before, after = after, files = files }
end

-- The lines of `path` in tree `tree`, empty where it has no such file.
local function lines_in(root, tree, path)
  local out = git({ "show", tree .. ":" .. path }, { cwd = root })
  if not out then
    return {}
  end
  local lines = vim.split(out, "\n", { plain = true })
  if lines[#lines] == "" then
    table.remove(lines)
  end
  return lines
end

-- A scratch buffer that cannot be written, named `name`.
local function scratch(name, lines, ft)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  pcall(vim.api.nvim_buf_set_name, buf, name)
  if ft then
    vim.bo[buf].filetype = ft
  end
  return buf
end

--- A tab with `path` as it was before the turn on the left, the file
--- as it is now on the right, in diff mode. `q` on the left closes it.
function M.open(change, path)
  local before = lines_in(change.root, change.before, path)
  local file = change.root .. "/" .. path
  vim.cmd("tabnew")
  local tab = vim.api.nvim_get_current_tabpage()
  vim.cmd.edit(vim.fn.fnameescape(file))
  local right = vim.api.nvim_get_current_win()
  local ft = vim.bo.filetype ~= "" and vim.bo.filetype or nil
  vim.cmd("leftabove vnew")
  local left = vim.api.nvim_get_current_win()
  local buf = scratch("relay://before/" .. path, before, ft)
  vim.api.nvim_win_set_buf(left, buf)
  for _, win in ipairs({ left, right }) do
    vim.api.nvim_win_call(win, function()
      vim.cmd("diffthis")
    end)
  end
  vim.wo[left].winbar = ("before the turn: %s  q close"):format(path:gsub("%%", "%%%%"))
  vim.wo[right].winbar = ("now: %s"):format(path:gsub("%%", "%%%%"))
  vim.keymap.set("n", "q", function()
    if vim.api.nvim_tabpage_is_valid(tab) and #vim.api.nvim_list_tabpages() > 1 then
      vim.cmd.tabclose(vim.api.nvim_tabpage_get_number(tab))
    end
  end, { buffer = buf, desc = "relay: close the comparison" })
  vim.api.nvim_set_current_win(right)
  vim.cmd("normal! gg]c")
end

-- Where line `row` (1-based) of a unified diff points in the new
-- file: its path from the root and line, or nil.
local function diff_target(lines, row)
  local path, line, at
  for r = row, 1, -1 do
    local l = lines[r]
    if not at and l:match("^@@") then
      at = r
      line = tonumber(l:match("^@@ %-%S+ %+(%d+)"))
    end
    local p = l:match("^%+%+%+ b/(.+)$") or l:match("^%-%-%- a/(.+)$")
    if p and at then
      path = p
      break
    elseif l:match("^diff %-%-git ") then
      path = l:match(" b/(.+)$")
      break
    end
  end
  if not path then
    return nil
  end
  if not at then
    return path, 1
  end
  for r = at + 1, row - 1 do
    if not lines[r]:match("^%-") then
      line = line + 1
    end
  end
  return path, math.max(line, 1)
end

--- What the turn changed as the lines of a unified diff: in `path`
--- alone where given, else in every file.
function M.patch(change, path)
  local args = { "diff", "--no-renames", "--no-color", change.before, change.after }
  if path then
    vim.list_extend(args, { "--", path })
  end
  local lines = vim.split(git(args, { cwd = change.root }) or "", "\n", { plain = true })
  if lines[#lines] == "" then
    table.remove(lines)
  end
  return lines
end

--- A tab with the whole of what the turn changed, as one diff.
--- `<CR>` on a line goes to it in its file; `q` closes the tab.
function M.show(change)
  local lines = M.patch(change)
  vim.cmd("tabnew")
  local tab = vim.api.nvim_get_current_tabpage()
  local buf = scratch("relay://changes/" .. change.after:sub(1, 8), lines, "diff")
  vim.api.nvim_win_set_buf(0, buf)
  vim.wo.winbar = ("what the turn changed: %d files  <CR> go to  q close"):format(#change.files)
  vim.keymap.set("n", "<CR>", function()
    local path, line = diff_target(lines, vim.api.nvim_win_get_cursor(0)[1])
    if not path then
      return
    end
    vim.cmd("wincmd p")
    if vim.api.nvim_get_current_tabpage() ~= tab or vim.api.nvim_get_current_buf() == buf then
      vim.cmd("vsplit")
    end
    vim.cmd.edit(vim.fn.fnameescape(change.root .. "/" .. path))
    pcall(vim.api.nvim_win_set_cursor, 0, { line, 0 })
  end, { buffer = buf, desc = "relay: go to this line in its file" })
  vim.keymap.set("n", "q", function()
    if vim.api.nvim_tabpage_is_valid(tab) and #vim.api.nvim_list_tabpages() > 1 then
      vim.cmd.tabclose(vim.api.nvim_tabpage_get_number(tab))
    else
      vim.api.nvim_buf_delete(buf, { force = true })
    end
  end, { buffer = buf, desc = "relay: close the diff" })
end

-- The buffer of `file` where one is loaded, else nil.
local function loaded(file)
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(b) and vim.api.nvim_buf_get_name(b) == file then
      return b
    end
  end
end

--- Puts the files `paths` (all the turn changed where nil) back as
--- they were before it, after asking. Those open with changes of
--- their own are left alone. `done(reverted)` gets the paths put back.
function M.revert(change, paths, done)
  local want = {}
  for _, p in ipairs(paths or {}) do
    want[p] = true
  end
  local files, kept = {}, {}
  for _, f in ipairs(change.files) do
    if not paths or want[f.path] then
      local b = loaded(change.root .. "/" .. f.path)
      if b and vim.bo[b].modified then
        table.insert(kept, f.path)
      else
        table.insert(files, f)
      end
    end
  end
  if #kept > 0 then
    notify.warn("unsaved changes, not reverted: " .. table.concat(kept, ", "))
  end
  if #files == 0 then
    return
  end
  -- Changed again since the turn (by the user, or a later turn): what
  -- would be lost, said in the question.
  local now = M.snapshot(change.root)
  local since = {}
  if now and now ~= change.after then
    for _, f in ipairs(M.diff(change.root, change.after, now)) do
      since[f.path] = true
    end
  end
  local detail = vim.tbl_map(function(f)
    return f.status .. " " .. f.path .. (since[f.path] and "  (changed since)" or "")
  end, files)
  local question = #files == 1 and "Put this file back as it was before the turn?"
    or ("Put these %d files back as they were before the turn?"):format(#files)
  require("common.confirm").ask(question, function(choice)
    if choice ~= 2 then
      return
    end
    local restore, reverted = {}, {}
    for _, f in ipairs(files) do
      if f.status == "A" then
        local file = change.root .. "/" .. f.path
        os.remove(file)
        local b = loaded(file)
        if b then
          pcall(vim.api.nvim_buf_delete, b, {})
        end
        table.insert(reverted, f.path)
      else
        table.insert(restore, f.path)
      end
    end
    if #restore > 0 then
      local args = { "restore", "--source=" .. change.before, "--worktree", "--" }
      local ok, err = git(vim.list_extend(args, restore), {
        cwd = change.root,
        env = { GIT_LITERAL_PATHSPECS = "1" },
      })
      if not ok then
        notify.error("revert failed: " .. (err or "git restore"))
      else
        vim.list_extend(reverted, restore)
      end
    end
    require("relay.thread").refresh()
    done(reverted)
  end, {
    choices = { "&No", "&Revert" },
    title = " relay ",
    detail = detail,
  })
end

return M
