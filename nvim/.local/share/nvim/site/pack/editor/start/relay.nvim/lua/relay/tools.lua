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

-- `{ call, doing, ref, code, agent }` for `{ name, input }`; `ref` is the file
-- and line `<C-]>` on the call goes to, for a read; `code` is
-- `{ from, lang }`, where in `call` a command starts and its language,
-- for colouring it. `opts.whole`: a command as it is, line breaks and
-- all, rather than cut to fit a line (asking whether it may run).
-- `agent` is what a subagent is started for.
function M.describe(call, opts)
  local name, input = call.name or "?", call.input or {}
  local whole = opts and opts.whole
  local function cut(s, n)
    return whole and tostring(s or "") or short(s, n)
  end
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
    local command = cut(input.command, 70)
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
  -- A subagent, by what it is for: what it calls is shown under it.
  if (name == "Agent" or name == "Task") and type(input.description) == "string" then
    local what = short(input.description, 60)
    return { call = "Agent  " .. what, doing = "agent: " .. what, agent = what }
  end
  -- claude loading tools it was not given up front: the tools by name,
  -- or what it looked for.
  if name == "ToolSearch" and type(input.query) == "string" then
    local picked = input.query:match("^select:(.*)$")
    local what = picked and picked:gsub(",%s*", ", ") or ('"' .. short(input.query, 60) .. '"')
    return { call = "ToolSearch  " .. what, doing = "loading tools" }
  end
  -- claude writing to another conversation, by its name.
  if name == "SendMessage" and type(input.to) == "string" then
    local to = short(input.to, 40)
    local said = type(input.message) == "string" and input.message or input.summary or ""
    return {
      call = ("Tell %s  %s"):format(to, short(said, 60)),
      doing = "telling " .. to,
      told = said ~= "" and said or nil,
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
  -- A command it runs, coloured as claude's are.
  if call.kind == "execute" and type(input.command) == "string" then
    return {
      call = "Run  " .. cut(input.command, 70),
      doing = "running " .. short(input.command, 40),
      code = { from = #"Run  ", lang = "bash" },
    }
  end
  -- A page it fetches, by its address: copilot's title for asking
  -- ("Fetch content from this URL.") does not say which.
  if call.kind == "fetch" and type(input.url) == "string" then
    return {
      call = "Fetch  " .. cut(input.url, 70),
      doing = "fetching " .. short(input.url, 40),
    }
  end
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

-- How many lines of a change an edit's fold shows.
local CHANGE = 40

local function with_newline(s)
  s = tostring(s or "")
  return (s == "" or s:sub(-1) == "\n") and s or s .. "\n"
end

local function split(s)
  local lines = vim.split(s, "\n", { plain = true })
  if lines[#lines] == "" then
    table.remove(lines)
  end
  return lines
end

--- What an edit changed, the lines it took out and put in:
--- `{ lang, lines = { { sign, text } }, more }`, `sign` "-", "+" or
--- "…" between two hunks apart, `more` the lines left out past the
--- first `CHANGE`. From claude's input (`Edit`, `MultiEdit`, `Write`)
--- or an ACP agent's diffs (`call.diffs`). Nil for a tool that edits
--- nothing.
function M.change(call)
  local input, name = call.input or {}, call.name
  local path = input.file_path
  local pairs_ = {}
  if name == "Edit" then
    table.insert(pairs_, { input.old_string, input.new_string })
  elseif name == "MultiEdit" then
    for _, e in ipairs(type(input.edits) == "table" and input.edits or {}) do
      table.insert(pairs_, { e.old_string, e.new_string })
    end
  elseif name == "Write" then
    table.insert(pairs_, { "", input.content })
  end
  for _, d in ipairs(call.diffs or {}) do
    path = path or d.path
    table.insert(pairs_, { d.old or "", d.new })
  end
  if #pairs_ == 0 then
    return nil
  end
  local diff = vim.text and vim.text.diff or vim.diff
  local out = {}
  for _, p in ipairs(pairs_) do
    local old, new = with_newline(p[1]), with_newline(p[2])
    local a, b = split(old), split(new)
    local hunks = diff(old, new, { result_type = "indices" }) or {}
    for _, h in ipairs(hunks) do
      if #out > 0 then
        table.insert(out, { "…", "" })
      end
      for i = h[1], h[1] + h[2] - 1 do
        table.insert(out, { "-", a[i] or "" })
      end
      for i = h[3], h[3] + h[4] - 1 do
        table.insert(out, { "+", b[i] or "" })
      end
    end
  end
  if #out == 0 then
    return nil
  end
  local ft = type(path) == "string" and vim.filetype.match({ filename = path }) or nil
  local lang = ft and (vim.treesitter.language.get_lang(ft) or ft) or nil
  local more = math.max(#out - CHANGE, 0)
  return { lang = lang, lines = vim.list_slice(out, 1, math.min(#out, CHANGE)), more = more }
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

-- The sort of a tool, for saying what a run of them did: claude's by
-- name, an ACP agent's by its kind.
local SORTS = {
  Read = "read",
  NotebookRead = "read",
  Edit = "edit",
  MultiEdit = "edit",
  Write = "edit",
  NotebookEdit = "edit",
  Grep = "search",
  Glob = "search",
  WebSearch = "search",
  Bash = "run",
  WebFetch = "fetch",
}
local KINDS = {
  read = "read",
  edit = "edit",
  delete = "edit",
  move = "edit",
  search = "search",
  execute = "run",
  fetch = "fetch",
}
local SAID = {
  read = { "read", "file", "files" },
  edit = { "edited", "file", "files" },
  search = { "searched for", "pattern", "patterns" },
  run = { "ran", "command", "commands" },
  fetch = { "fetched", "page", "pages" },
  other = { "called", "tool", "tools" },
}

--- What a run of tool calls did, in a few words, as Claude Code says
--- it: "Read 2 files, ran 3 commands", each sort in the order it first
--- came. `calls` is `{ name, kind, pattern, file, error }` each,
--- `pattern` true for a call searching for one; a file read or
--- edited twice counts once, and a call that failed or was refused
--- only as one of those that failed: "Read 1 file, 1 failed".
function M.group(calls)
  local order, seen = {}, {}
  local failed = 0
  for _, c in ipairs(calls) do
    local sort = SORTS[c.name] or (c.pattern and "search") or KINDS[c.kind] or "other"
    if c.error then
      failed = failed + 1
      sort = nil
    end
    if sort then
      local s = seen[sort]
      if not s then
        s = { n = 0, files = {} }
        seen[sort] = s
        table.insert(order, sort)
      end
      local file = (sort == "read" or sort == "edit") and c.file or nil
      if not (file and s.files[file]) then
        s.n = s.n + 1
      end
      if file then
        s.files[file] = true
      end
    end
  end
  local parts = {}
  for _, sort in ipairs(order) do
    local said = SAID[sort]
    table.insert(parts, said[1] .. " " .. plural(seen[sort].n, said[2], said[3]))
  end
  if failed > 0 then
    table.insert(parts, ("%d failed"):format(failed))
  end
  return (table.concat(parts, ", "):gsub("^%l", string.upper))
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
  elseif name == "SendMessage" then
    return "sent"
  end
  local n = count_lines(content)
  if n > 1 then
    return plural(n, "line", "lines")
  end
  local first = content:match("[^\n]+")
  return first and short(first, 70) or "done"
end

return M
