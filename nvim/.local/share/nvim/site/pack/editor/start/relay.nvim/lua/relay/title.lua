-- A few words for each conversation, what `/resume` lists it by: asked
-- of the backend's CLI once its first question is answered, since
-- Claude Code titles only the sessions it runs itself, not those of
-- `claude -p`.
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

local ASK = "Write a title of 3 to 6 words for a conversation that starts with the message "
  .. "below. Reply with the title only: no quotes, no full stop.\n\nThe message:\n\n"

--- A reply as a title: its first line, without quotes or markdown
--- around it; nil for none.
function M.clean(text)
  local line = vim.trim(text):match("^[^\n]*") or ""
  line = line:gsub("^[\"'`*#%s]+", ""):gsub("[\"'`*%.%s]+$", "")
  return line ~= "" and vim.fn.strcharpart(line, 0, 80) or nil
end

--- Asks for a title for conversation `id` from its first `question`,
--- unless it has one or `answer.titles` is off. `cb(title)` once kept.
function M.ask(id, question, cb)
  if not config.answer.titles or not id or M.get(id) then
    return
  end
  require("relay.backend").run(ASK .. question:sub(1, 4000), function(err, text)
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
