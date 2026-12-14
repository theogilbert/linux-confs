-- The built doc sets on disk. Reads files only: JSON indexes and
-- markdown pages, nothing executed.
local config = require("lebor.config")

local M = {}

local indexes = {}
local anchors = {}

local function plugin_root()
  local src = debug.getinfo(1, "S").source:sub(2)
  -- <root>/lua/lebor/store.lua
  return vim.fs.dirname(vim.fs.dirname(vim.fs.dirname(vim.fs.normalize(src))))
end

function M.dist()
  return config.dist or vim.fs.joinpath(plugin_root(), "dist")
end

local function read(path)
  local f = io.open(path, "rb")
  if not f then
    return nil
  end
  local s = f:read("*a")
  f:close()
  return s
end

local NAME = "^[%w][%w%._%-]*$"

--- Whether `page` is a page id that stays inside its doc set: no `..`,
--- no absolute path, nothing but path-ish characters.
function M.valid_page(page)
  return type(page) == "string"
    and page ~= ""
    and not page:find("%.%.")
    and not page:find("^/")
    and not page:find("//", 1, true)
    and page:match("^[%w%._%-/]+$") ~= nil
end

--- -1, 0 or 1, comparing "3.9" and "3.12" as numbers.
function M.compare(a, b)
  local pa, pb = vim.split(a, ".", { plain = true }), vim.split(b, ".", { plain = true })
  for i = 1, math.max(#pa, #pb) do
    local x, y = tonumber(pa[i]) or 0, tonumber(pb[i]) or 0
    if x ~= y then
      return x < y and -1 or 1
    end
  end
  return 0
end

--- `{ python = { "3.12", "3.15" } }`, versions oldest first.
function M.docsets()
  local dist = M.dist()
  local out = {}
  if not vim.uv.fs_stat(dist) then
    return out
  end
  for slug, kind in vim.fs.dir(dist) do
    if kind == "directory" and slug:match(NAME) then
      local versions = {}
      for version, k in vim.fs.dir(vim.fs.joinpath(dist, slug)) do
        local index = vim.fs.joinpath(dist, slug, version, "index.json")
        if k == "directory" and version:match(NAME) and vim.uv.fs_stat(index) then
          table.insert(versions, version)
        end
      end
      if #versions > 0 then
        table.sort(versions, function(a, b)
          return M.compare(a, b) < 0
        end)
        out[slug] = versions
      end
    end
  end
  return out
end

--- nil when there are docs to read, else the message saying how to
--- build them.
function M.missing()
  if next(M.docsets()) then
    return nil
  end
  return ("lebor: no docs built in %s; run `python3 -I tools/build.py` in %s"):format(
    M.dist(),
    plugin_root()
  )
end

function M.latest(slug)
  local versions = M.docsets()[slug]
  return versions and versions[#versions]
end

local function decode(path)
  local s = read(path)
  if not s then
    return nil
  end
  local ok, value = pcall(vim.json.decode, s, { luanil = { object = true, array = true } })
  return ok and value or nil
end

--- The decoded `index.json` of a doc set version, or nil.
function M.index(slug, version)
  if not (slug and version and slug:match(NAME) and version:match(NAME)) then
    return nil
  end
  local key = slug .. "/" .. version
  if indexes[key] == nil then
    indexes[key] = decode(vim.fs.joinpath(M.dist(), slug, version, "index.json")) or false
  end
  return indexes[key] or nil
end

function M.path(slug, version, page, ext)
  if not (M.valid_page(page) and slug:match(NAME) and version:match(NAME)) then
    return nil
  end
  return vim.fs.joinpath(M.dist(), slug, version, page .. ext)
end

--- `{ id = { start, end, kind } }` of a page, or {}.
function M.anchors(slug, version, page)
  local path = M.path(slug, version, page, ".anchors.json")
  if not path then
    return {}
  end
  if anchors[path] == nil then
    anchors[path] = decode(path) or false
  end
  return anchors[path] or {}
end

--- The lines of a page, or nil.
function M.read_page(slug, version, page)
  local path = M.path(slug, version, page, ".md")
  local s = path and read(path)
  if not s then
    return nil
  end
  local lines = vim.split(s, "\n", { plain = true })
  if lines[#lines] == "" then
    table.remove(lines)
  end
  return lines
end

--- Forgets everything read, for a rebuilt `dist/`.
function M.reset()
  indexes, anchors = {}, {}
end

return M
