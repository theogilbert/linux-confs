-- The file a buffer shows, and which lines of it, through common.nvim's
-- `source`: render's reader is the file it draws, uatis's copy of a
-- file at a commit is that file at that commit, and relay names neither
-- plugin. What relay sends, yanks and edits is what this says.
local M = {}

-- Buffers of files read from git, by `rev:path`: the old side of a
-- diff laid out with padding has no buffer numbered as the file is.
local read = {}

-- `root`'s file `rel` at `rev`, in a scratch buffer; nil where git has
-- no such thing.
local function at_rev(root, rel, rev)
  local key = rev .. ":" .. rel
  local buf = read[key]
  if buf and vim.api.nvim_buf_is_valid(buf) then
    return buf
  end
  local out = vim.system({ "git", "-C", root, "show", key }, { text = true }):wait(10000)
  if out.code ~= 0 then
    return nil
  end
  buf = vim.api.nvim_create_buf(false, true)
  local lines = vim.split(out.stdout or "", "\n", { plain = true })
  if lines[#lines] == "" then
    table.remove(lines)
  end
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].filetype = vim.filetype.match({ filename = rel, buf = buf }) or ""
  read[key] = buf
  return buf
end

-- `path` as relay names a file to the agent: from nvim's working
-- directory where it is under it, else whole.
local function shown(path)
  local cwd = vim.fs.normalize(vim.fn.getcwd())
  if path:sub(1, #cwd + 1) == cwd .. "/" then
    return path:sub(#cwd + 2)
  end
  return path
end

--- What lines `first`-`last` of `buf` (0: the current one) are:
---   buf       a buffer holding the file as it is at `rev`, numbered as
---             the file is; nil where there is none to be had
---   first     its lines; nil where the rows are none of the file's
---   last
---   file      the file, absolute, in the working tree; nil where the
---             buffer is no file's
---   path      as the agent is told it: relative to nvim's directory
---             where it can be, " at <rev>" after it for a commit's
---   name      the same without the commit
---   rev       the commit; nil for the working tree
---   root      the repository, where known
---   editable  `buf` is the file itself
function M.at(buf, first, last)
  buf = (buf == nil or buf == 0) and vim.api.nvim_get_current_buf() or buf
  local ok, source = pcall(require, "common.source")
  local info = ok and source.of(buf, first, last) or {}
  if not ok then
    local name = vim.api.nvim_buf_get_name(buf)
    info = {
      path = name ~= "" and vim.fs.normalize(vim.fn.fnamemodify(name, ":p")) or nil,
      first = first,
      last = last,
      buf = buf,
      editable = vim.bo[buf].buftype == "" and name ~= "",
    }
  end
  local out = {
    buf = info.buf,
    first = info.first,
    last = info.last,
    file = info.path,
    rev = info.rev,
    root = info.root,
    editable = info.editable == true,
  }
  if not out.buf and info.rev and info.root and info.path then
    local rel = info.path:sub(#vim.fs.normalize(info.root) + 2)
    out.buf = at_rev(info.root, rel, info.rev)
  end
  out.name = info.path and shown(info.path) or "[No Name]"
  out.path = info.rev and ("%s at %s"):format(out.name, info.rev) or out.name
  return out
end

return M
