-- The symbol under the cursor, as a docs entry. The LSP's definition
-- of it lands in a typeshed stub (or CPython's own Lib/): the stub's
-- path names the module, its enclosing classes the rest, which is what
-- the docs call it: `builtins.pyi` at `class dict: def fromkeys` is
-- `dict.fromkeys`.
local M = {}

-- typeshed's private modules, by the public name the docs use.
M.aliases = {
  posixpath = "os.path",
  ntpath = "os.path",
  genericpath = "os.path",
  _collections_abc = "collections.abc",
  _io = "io",
  _pyio = "io",
  _thread = "threading",
  _socket = "socket",
  _ssl = "ssl",
  _decimal = "decimal",
  _pydecimal = "decimal",
  _operator = "operator",
  _functools = "functools",
  _heapq = "heapq",
  _bisect = "bisect",
  _random = "random",
  _sqlite3 = "sqlite3",
  _csv = "csv",
  _struct = "struct",
  _weakref = "weakref",
  _weakrefset = "weakref",
  _contextvars = "contextvars",
  _datetime = "datetime",
  _pydatetime = "datetime",
  _stat = "stat",
  _locale = "locale",
  _warnings = "warnings",
  _ast = "ast",
  _asyncio = "asyncio",
  _json = "json",
  _pickle = "pickle",
  _codecs = "codecs",
}

--- The module a definition's file is, or nil where it is not the
--- standard library: `.../typeshed/.../stdlib/collections/__init__.pyi`
--- is `collections`, `.../lib/python3.13/os.py` is `os`.
function M.module_of(path)
  path = (path or ""):gsub("\\", "/")
  local rel
  if path:find("typeshed", 1, true) then
    rel = path:match("/stdlib/(.+)%.pyi$")
  end
  if
    not rel
    and not path:find("/site-packages/", 1, true)
    and not path:find("/dist-packages/", 1, true)
  then
    rel = path:match("/lib/python%d+%.%d+/(.+)%.py$")
  end
  if not rel then
    return nil
  end
  rel = rel:gsub("/__init__$", "")
  return (rel:gsub("/", "."))
end

--- `Class.Inner.name` for `name` defined on line `row` (1-based) of a
--- stub: the enclosing classes, found upward by indentation. Steps over
--- `if sys.version_info ...:` blocks, which typeshed nests in classes;
--- stops at a `def`, a nested function being nothing the docs name.
function M.qualname(lines, row, name)
  local parts = { name }
  local indent = #((lines[row] or ""):match("^%s*"))
  for i = row - 1, 1, -1 do
    if indent == 0 then
      break
    end
    local l = lines[i]
    local ind, rest = l:match("^(%s*)(%S.*)$")
    if ind and #ind < indent and not rest:match("^#") then
      local cls = rest:match("^class%s+([%a_][%w_]*)")
      if cls then
        table.insert(parts, 1, cls)
      elseif rest:match("^def%s") or rest:match("^async%s+def%s") then
        return nil
      elseif
        not (
          rest:match("^if%s")
          or rest:match("^elif%s")
          or rest:match("^else%s*:")
          or rest:match("^@")
        )
      then
        break
      end
      indent = #ind
    end
  end
  return table.concat(parts, ".")
end

--- The names the docs may give `qual` of `module`, most likely first.
function M.candidates(module, qual)
  local out, seen = {}, {}
  local function add(name)
    if name and not seen[name] then
      seen[name] = true
      table.insert(out, name)
    end
  end
  if not qual then
    add(module)
    add(M.aliases[module])
    return out
  end
  -- In order, no holes: `_json` is `json`; `json.decoder.JSONDecoder`
  -- is `json.JSONDecoder`.
  local mods = { module }
  for _, m in ipairs({
    M.aliases[module] or false,
    module:match("^_") and module:sub(2) or false,
    module:match("^([^.]+)%.") or false,
  }) do
    if m then
      table.insert(mods, m)
    end
  end
  for _, m in ipairs(mods) do
    if m == "builtins" then
      add(qual)
    end
  end
  for _, m in ipairs(mods) do
    add(m .. "." .. qual)
  end
  return out
end

local names = setmetatable({}, { __mode = "k" })

--- `{ name = { symbol... } }` of an index, sections and pages left out.
local function by_name(index)
  if not names[index] then
    local map = {}
    for _, s in ipairs(index.symbols) do
      if s[2] ~= "section" and s[2] ~= "page" then
        map[s[1]] = map[s[1]] or {}
        table.insert(map[s[1]], s)
      end
    end
    names[index] = map
  end
  return names[index]
end

--- The symbols of `index` named by one of `candidates`, the first that
--- names any; else those whose name ends in `.<suffix>`.
function M.lookup(index, candidates, suffix)
  local map = by_name(index)
  for _, c in ipairs(candidates) do
    if map[c] then
      return map[c]
    end
  end
  local out = {}
  if suffix then
    local tail = "." .. suffix
    for name, list in pairs(map) do
      if name:sub(-#tail) == tail then
        vim.list_extend(out, list)
      end
    end
    table.sort(out, function(a, b)
      return a[1] < b[1]
    end)
  end
  return out
end

--- What a definition location is: `{ module, qual }` (`qual` nil for a
--- module itself), or nil where it is not in the standard library.
function M.from_location(loc)
  local uri = loc.targetUri or loc.uri
  local range = loc.targetSelectionRange or loc.range
  if not (uri and range) then
    return nil
  end
  local path = vim.uri_to_fname(uri)
  local module = M.module_of(path)
  if not module then
    return nil
  end
  local ok, lines = pcall(vim.fn.readfile, path)
  if not ok then
    return nil
  end
  local row = range.start.line + 1
  local line = lines[row] or ""
  local name
  if range["end"].line == range.start.line then
    name = line:sub(range.start.character + 1, range["end"].character)
  end
  if not (name and name:match("^[%a_][%w_]*$")) then
    name = line:sub(range.start.character + 1):match("^[%a_][%w_]*")
  end
  -- A module's own definition is its file, at the top.
  if
    not name
    or (
      row == 1
      and range.start.character == 0
      and not line:match("^%s*class%s")
      and not line:match("^%s*def%s")
    )
  then
    return { module = module }
  end
  return { module = module, qual = M.qualname(lines, row, name) }
end

--- Asks the LSP where the symbol under the cursor is defined; `cb`
--- gets `from_location`'s answer, or nil.
function M.at_cursor(buf, cb)
  local clients = vim.lsp.get_clients({ bufnr = buf, method = "textDocument/definition" })
  if #clients == 0 then
    cb(nil)
    return
  end
  local win = vim.api.nvim_get_current_win()
  vim.lsp.buf_request_all(buf, "textDocument/definition", function(client)
    return vim.lsp.util.make_position_params(win, client.offset_encoding)
  end, function(results)
    for _, r in pairs(results or {}) do
      local res = r.result
      if res and not r.err then
        local loc = res.uri and res or res.targetUri and res or res[1]
        if loc then
          cb(M.from_location(loc))
          return
        end
      end
    end
    cb(nil)
  end)
end

return M
