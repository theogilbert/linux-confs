-- Claude Code's own record of its conversations: one JSON-lines file
-- per session under `~/.claude/projects/<working directory>/`, the
-- directory named with every character but letters and digits made a
-- `-`, under `CLAUDE_CONFIG_DIR` where the backend's env sets it (a
-- backend of its own keeps its conversations apart). Read to list what can be resumed (`:RelayResume`) and to show
-- what was said in one, wherever it was started -- a terminal, an IDE,
-- relay.
local M = {}

local function root()
  local env = require("relay.backend").env() or {}
  local base = env.CLAUDE_CONFIG_DIR or vim.env.CLAUDE_CONFIG_DIR
  if not base or base == "" then
    base = vim.fn.expand("~/.claude")
  end
  return base .. "/projects"
end

--- This project's directory of sessions.
function M.dir(cwd)
  return root() .. "/" .. (cwd or vim.fn.getcwd()):gsub("[^%w]", "-")
end

--- The file of session `id`, in any project; nil where there is none.
function M.find(id)
  if type(id) ~= "string" or not id:match("^[%w%-]+$") then
    return nil
  end
  local here = M.dir() .. "/" .. id .. ".jsonl"
  if vim.uv.fs_stat(here) then
    return here
  end
  local found = vim.fn.glob(root() .. "/*/" .. id .. ".jsonl", false, true)
  return found[1]
end

-- What the user typed in an event, or nil for one that is not that: a
-- tool's result, a command's output, a reminder the CLI added.
local function typed(e)
  if e.type ~= "user" or e.isMeta or e.isSidechain or e.isCompactSummary then
    return nil
  end
  local content = (e.message or {}).content
  local text
  if type(content) == "string" then
    text = content
  elseif type(content) == "table" then
    local parts = {}
    for _, b in ipairs(content) do
      if type(b) == "table" and b.type == "text" and b.text then
        table.insert(parts, b.text)
      end
    end
    text = #parts > 0 and table.concat(parts, "\n") or nil
  end
  if not text or vim.trim(text) == "" or vim.trim(text):sub(1, 1) == "<" then
    return nil
  end
  return text
end

local function said(e)
  if e.type ~= "assistant" or e.isSidechain then
    return nil
  end
  local parts = {}
  for _, b in ipairs(type((e.message or {}).content) == "table" and e.message.content or {}) do
    if type(b) == "table" and b.type == "text" and b.text then
      table.insert(parts, b.text)
    end
  end
  return #parts > 0 and table.concat(parts, "\n\n") or nil
end

-- Where the last plain `needle` starts before `limit`, or nil.
local function last_before(text, needle, limit)
  local at, from = nil, 1
  while true do
    local s = text:find(needle, from, true)
    if not s or s >= limit then
      return at
    end
    at, from = s, s + 1
  end
end

-- A message as the user typed it, out of what relay sends with it: an
-- edit's instructions, or the code a question is about.
local function bare(text)
  local edit = text:match("^(Edit [^\n]+)\n\nMake the change with your edit tool")
  if edit then
    return edit
  end
  local about = text:find("\n\nThe question is about ", 1, true)
  return about and text:sub(1, about - 1) or text
end

-- What a question relay sent was, out of the prompt around it. Plain
-- searches only: a pattern that backtracks over the code sent along
-- takes seconds on a prompt holding a whole file.
local function question_of(text)
  -- The note on a mode switched since the last message.
  text = text:gsub("^%(The user switched to [^\n]-%)\n\n", "")
  -- A first message ends on the agent's reach, a paragraph of its own
  -- before "Answer in markdown", and whatever follows that (the width
  -- of the pane).
  local tail = text:find("\n\nAnswer in markdown, briefly", 1, true)
  local reach = tail and last_before(text, "\n\n", tail)
  if reach then
    -- A chat's: after what relay says of the editor.
    if text:find("^The user is talking to you from their editor") then
      local start = text:find("\n\n", 1, true)
      if start and start < reach then
        return bare(text:sub(start + 2, reach - 1))
      end
    end
    -- A question's: the last `Question:`, and all of it, since the code
    -- above may hold a line starting so and a question may be several
    -- lines.
    local asked = last_before(text, "\nQuestion: ", reach)
    if asked then
      return text:sub(asked + #"\nQuestion: ", reach - 1)
    end
  end
  return bare(text)
end
M.question = question_of

local function decode(line)
  local ok, e = pcall(vim.json.decode, line, { luanil = { object = true, array = true } })
  return ok and type(e) == "table" and e or nil
end

-- The titles Claude Code gave session `file`, the one the user gave
-- (`/rename`) and its own: rewritten as the session goes on, so the
-- last of each, which the end of the file has.
local function titles(file)
  local f = io.open(file, "r")
  if not f then
    return nil, nil
  end
  local size = f:seek("end")
  f:seek("set", math.max(0, size - 65536))
  local tail = f:read("*a") or ""
  f:close()
  local custom, ai
  for line in tail:gmatch("[^\n]+") do
    if line:find('"type":"custom-title"', 1, true) then
      custom = (decode(line) or {}).customTitle or custom
    elseif line:find('"type":"ai-title"', 1, true) then
      ai = (decode(line) or {}).aiTitle or ai
    end
  end
  return custom, ai
end

--- The sessions of this project, latest first: `{ id, time, first,
--- title }`, `first` what was asked first, `title` the few words naming
--- it where there are some: the user's, relay's, Claude Code's.
function M.list()
  local named, told = require("relay.title").all(), require("relay.title").named()
  local out = {}
  for _, file in ipairs(vim.fn.glob(M.dir() .. "/*.jsonl", false, true)) do
    local stat = vim.uv.fs_stat(file)
    local first
    -- Closed by hand: left at the first question, the file of an
    -- `io.lines` loop stays open until it is collected.
    local f = io.open(file, "r")
    for line in f and f:lines() or function() end do
      local e = decode(line)
      local text = e and typed(e)
      if text then
        first = question_of(text)
        break
      end
    end
    if f then
      f:close()
    end
    if first then
      local id = vim.fn.fnamemodify(file, ":t:r")
      local custom, ai = titles(file)
      table.insert(out, {
        id = id,
        time = stat and stat.mtime.sec or 0,
        first = first,
        -- One relay gave it is not the user's.
        title = custom ~= told[id] and custom or named[id] or ai,
      })
    end
  end
  table.sort(out, function(a, b)
    return a.time > b.time
  end)
  return out
end

--- What was asked and answered in session `id`, `{ question, answer }`
--- each, in order; empty where there is no such session.
function M.read(id)
  local file = M.find(id)
  if not file then
    return {}
  end
  local entries = {}
  for line in io.lines(file) do
    local e = decode(line)
    if e then
      local text = typed(e)
      if text then
        table.insert(entries, { question = question_of(text), answer = "" })
      else
        local answer = said(e)
        local last = entries[#entries]
        if answer and last then
          last.answer = last.answer == "" and answer or (last.answer .. "\n\n" .. answer)
        end
      end
    end
  end
  return entries
end

return M
