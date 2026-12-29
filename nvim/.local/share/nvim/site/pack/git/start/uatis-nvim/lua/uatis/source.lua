-- What a buffer of uatis's shows, told to common.nvim's `source`: a
-- plugin acting on "the file under the cursor" -- sending it to an LLM,
-- yanking a reference to it -- learns that a commit's copy is that file
-- at that commit, and where in the repository it is, rather than a path
-- under a cache directory or a `uatis://` name.
--
-- Answered for what is not the working tree only: a buffer under
-- review is your own file, which needs no telling.

local M = {}

local function under(path, dir)
  path = vim.fs.normalize(path or "")
  dir = vim.fs.normalize(dir)
  if path:sub(1, #dir + 1) == dir .. "/" then
    return path:sub(#dir + 2)
  end
end

local function join(root, rel)
  return vim.fs.normalize(root .. "/" .. rel)
end

-- The file's lines that old-side rows `first`-`last` show: the first
-- and last row that is a line, padding between left out.
local function old_lines(sh, first, last)
  local a, b
  for row = first, last do
    local line = sh.line(row)
    if line then
      a = a or line
      b = line
    end
  end
  return a, b
end

-- The commit whose change `sh`, an old side, is the before of: the one
-- on show in this tab, where it is that commit's parent being compared
-- with. Asked of the review rather than kept on the view, which stays
-- open where a walk ends on the revision it was at.
local function change_of(sh)
  local pane = package.loaded["uatis.pane"] and require("uatis.pane").get()
  if pane and pane.commit and pane.rev == sh.rev and pane.root == sh.root then
    return pane.commit.sha
  end
end

--- What `buf` shows of rows `first`-`last`, or nil for a buffer that is
--- not a revision's: as `common.source` takes it.
function M.resolve(buf, first, last)
  local v = require("uatis.view").get(buf)
  if v then
    if not v.at_commit then
      return nil
    end
    return {
      path = join(v.root, v.relpath),
      root = v.root,
      rev = v.at_commit,
      first = first,
      last = last,
      buf = buf,
      editable = false,
    }
  end
  local sh = require("uatis").showing(buf)
  if sh and sh.side == "old" then
    local a, b = old_lines(sh, first, last)
    -- Laid out beside your side, the buffer has rows of padding: its
    -- line numbers are not the file's, and the text is read from git.
    local plain = sh.line(1) == 1 and sh.line(vim.api.nvim_buf_line_count(buf))
      == vim.api.nvim_buf_line_count(buf)
    return {
      path = join(sh.root, sh.path),
      root = sh.root,
      rev = sh.rev,
      change = change_of(sh),
      first = a,
      last = b,
      buf = plain and buf or nil,
      editable = false,
    }
  end
  -- A file of a read-only checkout at a commit: `:UatisAt`'s, or a
  -- commit walk's with no comparison on it.
  local name = vim.api.nvim_buf_get_name(buf)
  if name == "" then
    return nil
  end
  local owners = { require("uatis.at").owner_of(name) }
  local co = package.loaded["uatis.checkout"] and require("uatis.checkout").owner_of(name)
  if co then
    table.insert(owners, co)
  end
  for _, o in ipairs(owners) do
    local rel = o.dir and o.root and under(name, o.dir)
    if rel then
      return {
        path = join(o.root, rel),
        root = o.root,
        rev = o.short or (o.sha and o.sha:sub(1, 12)),
        first = first,
        last = last,
        buf = buf,
        editable = false,
      }
    end
  end
  return nil
end

local registered = false

--- Tells common.nvim's `source`, where it has one; once.
function M.register()
  if registered then
    return
  end
  registered = true
  local ok, source = pcall(require, "common.source")
  if ok then
    source.register("uatis", M.resolve)
  end
end

return M
