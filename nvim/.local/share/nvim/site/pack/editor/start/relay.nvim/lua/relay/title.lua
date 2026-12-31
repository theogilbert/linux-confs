-- A few words for each conversation, what `/resume` lists it by: asked
-- of the backend's CLI once its first question is answered, a summary
-- of the question, the code sent with it and the answer, since Claude
-- Code titles only the sessions it runs itself, not those of `claude
-- -p`, and an ACP agent's are its first message.
local config = require("relay.config")

local M = {}

local function path()
  local name = vim.fn.sha256(vim.fn.getcwd()):sub(1, 16) .. "-titles.json"
  return require("common.store").path("relay", name, "state")
end

--- Every title of this project, by conversation id.
function M.all()
  return require("common.store").read(path())
end

function M.get(id)
  return id and M.all()[id] or nil
end

function M.set(id, title)
  local all = M.all()
  all[id] = title
  require("common.store").write(path(), all)
end

--- The names agents were given (`Thread:rename`), by conversation id:
--- claude keeps its own as one the user gave it.
function M.named()
  return M.all().told or {}
end

function M.told(id, name)
  local all = M.all()
  all.told = all.told or {}
  if all.told[id] ~= name then
    all.told[id] = name
    require("common.store").write(path(), all)
  end
end

local ASK = "Sum up in a title of 4 to 8 words what the conversation below is about, for "
  .. "a list of conversations to pick from: name its subject (the file, function, feature or "
  .. "error), not the kind of question asked. Reply with the title only: no quotes, no full "
  .. "stop."

--- A reply as a title: its last line, without quotes or markdown
--- around it; nil for none. The last, as what a wrapper round the CLI
--- prints comes before the reply ("Proxy activated!").
function M.clean(text)
  local line = vim.trim(text):match("([^\n]*)$") or ""
  line = line:gsub("^[\"'`*#%s]+", ""):gsub("[\"'`*%.%s]+$", "")
  return line ~= "" and vim.fn.strcharpart(line, 0, 80) or nil
end

--- What the backend is asked for a title: the first message as it was
--- sent, with the code that went along, and the start of the answer.
function M.request(question, answer)
  local out = ASK .. "\n\nThe first message:\n\n" .. question:sub(1, 4000)
  if answer and vim.trim(answer) ~= "" then
    out = out .. "\n\nThe start of the answer:\n\n" .. answer:sub(1, 1500)
  end
  return out
end

--- Asks for a title for conversation `id` from its first `question`
--- and its `answer`, unless it has one or `answer.titles` is off.
--- `cb(title)` once kept.
function M.ask(id, question, answer, cb)
  if not config.answer.titles or not id or M.get(id) then
    return
  end
  require("relay.backend").run(M.request(question, answer), function(err, text)
    local title = not err and M.clean(text or "") or nil
    if title then
      M.set(id, title)
    end
    if cb then
      cb(title)
    end
  end, { quiet = true })
end

--- The title of conversation `old` kept for `new`, the same
--- conversation resent to a new session.
function M.carry(old, new)
  local title = old and new and old ~= new and M.get(old)
  if title and not M.get(new) then
    M.set(new, title)
  end
end

return M
