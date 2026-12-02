-- A tool an agent calls, as the answers buffer shows it: the call on a
-- line (`Read lua/x.lua:40-88`), what it is doing while it runs
-- ("reading lua/x.lua"), and what it gave back in a few words ("49
-- lines"). The output itself is the agent's to read, not yours.
local M = {}

-- `path` from where nvim is; nil for there itself, which a search of
-- the whole project need not say.
local function rel(path)
  if type(path) ~= "string" or path == "" then
    return nil
  end
  local here = vim.fs.normalize(vim.fn.getcwd())
  if vim.fs.normalize(path) == here or path == "." then
    return nil
  end
  return vim.fn.fnamemodify(path, ":.")
end

local function short(s, n)
  s = tostring(s or ""):gsub("%s+", " ")
  if vim.fn.strchars(s) > n then
    return vim.fn.strcharpart(s, 0, n - 1) .. "…"
  end
  return s
end

-- `{ call, doing, ref, code }` for `{ name, input }`; `ref` is the file
-- and line `<C-]>` on the call goes to, for a read; `code` is
-- `{ from, lang }`, where in `call` a command starts and its language,
-- for colouring it.
function M.describe(call)
  local name, input = call.name or "?", call.input or {}
  if name == "Read" then
    local path = rel(input.file_path) or "?"
    local where = path
    local from = tonumber(input.offset)
    local limit = tonumber(input.limit)
    from = (from and from > 0) and from or 1
    if limit then
      where = ("%s:%d-%d"):format(path, from, from + limit - 1)
    elseif input.offset then
      where = ("%s:%d"):format(path, from)
    end
    return {
      call = "Read  " .. where,
      doing = "reading " .. path,
      ref = input.file_path and { file = input.file_path, line = from } or nil,
    }
  elseif name == "Grep" then
    local what = ('"%s"'):format(short(input.pattern, 60))
    local within = rel(input.path)
    local line = "Grep  " .. what .. (within and (" in " .. within) or "")
    if input.glob then
      line = line .. " (" .. input.glob .. ")"
    end
    return { call = line, doing = "searching for " .. what }
  elseif name == "Glob" then
    local within = rel(input.path)
    local pattern = tostring(input.pattern or "?")
    return {
      call = "Glob  " .. pattern .. (within and (" in " .. within) or ""),
      doing = "listing " .. pattern,
    }
  elseif name == "Bash" then
    local command = short(input.command, 70)
    return {
      call = "Bash  " .. command,
      doing = "running " .. short(input.command, 40),
      code = { from = #"Bash  ", lang = "bash" },
    }
  elseif name == "Edit" or name == "MultiEdit" or name == "Write" then
    local path = rel(input.file_path) or "?"
    return {
      call = name .. "  " .. path,
      doing = (name == "Write" and "writing " or "editing ") .. path,
      ref = input.file_path and { file = input.file_path, line = 1 } or nil,
    }
  end
  -- A tool of an MCP server the CLI is configured with:
  -- `mcp__<server>__<tool>`, said as `server · tool`.
  local server, tool = name:match("^mcp__(.-)__(.+)$")
  if server then
    local ok, json = pcall(vim.json.encode, input)
    local what = server .. " · " .. tool
    return {
      call = what .. "  " .. short(ok and json or "", 60),
      doing = "calling " .. what,
    }
  end
  -- An ACP agent's tool: its own title, and the first place it names.
  if call.title then
    local loc = type(call.locations) == "table" and call.locations[1] or nil
    local ref = loc and loc.path and { file = loc.path, line = tonumber(loc.line) or 1 } or nil
    return {
      call = call.title,
      doing = (call.title:gsub("^%u", string.lower)),
      ref = ref,
    }
  end
  local ok, json = pcall(vim.json.encode, input)
  return {
    call = name .. "  " .. short(ok and json or "", 70),
    doing = "running " .. name,
  }
end

local function count_lines(text)
  local n = 0
  for line in (text or ""):gmatch("[^\n]+") do
    if vim.trim(line) ~= "" then
      n = n + 1
    end
  end
  return n
end

local function plural(n, one, many)
  return ("%d %s"):format(n, n == 1 and one or many)
end

-- A few words for what `name` gave back: `result` is `{ error,
-- content, meta }`, `meta` claude's own account where it has one.
function M.summary(name, result)
  local content, meta = result.content or "", result.meta or {}
  if result.error then
    local first = content:match("[^\n]+") or "failed"
    return "error: " .. short(first, 70)
  end
  if name == "Read" then
    local file = type(meta.file) == "table" and meta.file or {}
    local n = tonumber(file.numLines) or count_lines(content)
    return plural(n, "line", "lines")
  elseif name == "Grep" then
    if
      meta.mode == "files_with_matches" or (not meta.mode and meta.numFiles and not meta.numLines)
    then
      return plural(tonumber(meta.numFiles) or count_lines(content), "file", "files")
    end
    local n = tonumber(meta.numLines) or count_lines(content)
    if n == 0 then
      return "no matches"
    end
    local files = tonumber(meta.numFiles)
    return plural(n, "match", "matches")
      .. (files and files > 0 and (" in " .. plural(files, "file", "files")) or "")
  elseif name == "Glob" then
    local n = tonumber(meta.numFiles) or count_lines(content)
    return n == 0 and "no files" or plural(n, "file", "files")
  elseif name == "Edit" or name == "MultiEdit" then
    return "edited"
  elseif name == "Write" then
    return "written"
  end
  local n = count_lines(content)
  if n > 1 then
    return plural(n, "line", "lines")
  end
  local first = content:match("[^\n]+")
  return first and short(first, 70) or "done"
end

return M
