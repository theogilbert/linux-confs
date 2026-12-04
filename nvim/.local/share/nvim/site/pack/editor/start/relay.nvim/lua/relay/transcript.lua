-- Claude Code's own record of its conversations: one JSON-lines file
-- per session under `~/.claude/projects/<working directory>/`, the
-- directory named with every character but letters and digits made a
-- `-`. Read to list what can be resumed (`:RelayResume`) and to show
-- what was said in one, wherever it was started -- a terminal, an IDE,
-- relay.
local M = {}

local function root()
  local base = vim.env.CLAUDE_CONFIG_DIR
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

-- What a question relay sent was, out of the prompt around it.
local function question_of(text)
  -- The last `Question:` before the closing lines, and all of it: the
  -- code sent above it may hold a line of its own starting so, and a
  -- question may be several lines.
  local asked = text:match(".*\nQuestion: (.-)\n\n[^\n]*\n\nAnswer in markdown, briefly")
    or text:match("\nQuestion: ([^\n]+)")
  if asked then
    return asked
  end
  -- The note on a mode switched since the last message.
  text = text:gsub("^%(The user switched to [^\n]-%)\n\n", "")
  -- A chat's first message, between what relay says of the editor and
  -- of the agent's reach; then the code a question is about, or an
  -- edit's instructions, after it.
  local chat = "^The user is talking to you from their editor[^\n]*\n[^\n]*\n\n"
    .. "(.-)\n\n[^\n]*\n\nAnswer in markdown, briefly%.%s*$"
  return text:match(chat)
    or text:match("^(.-)\n\nThe question is about ")
    or text:match("^(Edit [^\n]+)\n\nMake the change with your edit tool")
    or text
end
M.question = question_of

local function decode(line)
  local ok, e = pcall(vim.json.decode, line, { luanil = { object = true, array = true } })
  return ok and type(e) == "table" and e or nil
end

--- The sessions of this project, latest first: `{ id, time, first }`,
--- `first` what was asked first.
function M.list()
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
      table.insert(out, {
        id = vim.fn.fnamemodify(file, ":t:r"),
        time = stat and stat.mtime.sec or 0,
        first = first,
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
