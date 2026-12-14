-- The Python version of a buffer's project, read from its files. Never
-- runs `python`.
local config = require("lebor.config")
local store = require("lebor.store")

local M = {}

local warned = {}

local function read_lines(path)
  local f = path and io.open(path, "r")
  if not f then
    return nil
  end
  local lines = {}
  for l in f:lines() do
    table.insert(lines, l)
  end
  f:close()
  return lines
end

--- "3.13" out of "3.13.1", "cpython-3.13.1", ">=3.12,<4"; nil if none.
function M.minor(text)
  local major, minor = (text or ""):match("(%d+)%.(%d+)")
  return major and (major .. "." .. minor) or nil
end

local function pyvenv(path)
  for _, l in ipairs(read_lines(path) or {}) do
    local key, value = l:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
    if key == "version_info" or key == "version" then
      return M.minor(value)
    end
  end
end

local function python_version_file(path)
  for _, l in ipairs(read_lines(path) or {}) do
    local v = not l:match("^%s*#") and M.minor(l)
    if v then
      return v
    end
  end
end

--- `[tool.ty.environment] python-version`, else the lower bound of
--- `requires-python`.
local function pyproject(path)
  local lines = read_lines(path)
  if not lines then
    return nil
  end
  local section, requires
  for _, l in ipairs(lines) do
    local s = l:match("^%s*%[([^%]]+)%]%s*$")
    if s then
      section = s
    else
      local key, value = l:match("^%s*([%w_%-]+)%s*=%s*(.-)%s*$")
      if key == "python-version" and section == "tool.ty.environment" then
        return M.minor(value)
      elseif key == "requires-python" and section == "project" then
        -- The bound the project promises to run on: `>=`, `~=` or `==`.
        local bound = value:match(">=%s*(%d+%.%d+)")
          or value:match("~=%s*(%d+%.%d+)")
          or value:match("==%s*(%d+%.%d+)")
        requires = requires or M.minor(bound or value)
      end
    end
  end
  return requires
end

--- The project's Python version and what said so, or nil.
function M.detect(buf)
  buf = buf or vim.api.nvim_get_current_buf()
  local root = vim.fs.root(buf, { "pyproject.toml", ".python-version", ".git" })
  local candidates = {
    vim.env.VIRTUAL_ENV and { vim.fs.joinpath(vim.env.VIRTUAL_ENV, "pyvenv.cfg"), pyvenv },
    root and { vim.fs.joinpath(root, ".venv", "pyvenv.cfg"), pyvenv },
    root and { vim.fs.joinpath(root, ".python-version"), python_version_file },
    root and { vim.fs.joinpath(root, "pyproject.toml"), pyproject },
  }
  for i = 1, 4 do
    local c = candidates[i]
    if c then
      local v = c[2](c[1])
      if v then
        return v, c[1], root
      end
    end
  end
  return nil, nil, root
end

--- The built Python docs version for a buffer: the project's where it
--- is built, else `config.python`, else the newest, with a warning once
--- per project and version.
function M.pick(buf)
  local versions = store.docsets().python
  if not versions then
    return nil
  end
  local wanted, source, root = M.detect(buf)
  wanted = wanted or config.python
  if not wanted then
    return versions[#versions]
  end
  if vim.tbl_contains(versions, wanted) then
    return wanted
  end
  local latest = versions[#versions]
  local key = (root or "") .. "@" .. wanted
  if not warned[key] then
    warned[key] = true
    vim.notify(
      ("lebor: Python %s docs not built%s, showing %s"):format(
        wanted,
        source and (" (from " .. vim.fn.fnamemodify(source, ":~:.") .. ")") or "",
        latest
      ),
      vim.log.levels.WARN
    )
  end
  return latest
end

return M
