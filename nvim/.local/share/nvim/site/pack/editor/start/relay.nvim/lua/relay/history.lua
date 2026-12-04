-- The conversations of a project, kept between sessions: each thread's
-- questions and answers, the code it was asked about and its mode, in
-- a file under `stdpath("state")/relay` named for the working
-- directory. Put back in the answers buffer the first time it is
-- opened, where a reply to one resends it to a new agent as any idle
-- thread is. `answer.persist = false` keeps nothing.
local config = require("relay.config")

local M = {}

-- At most this many conversations are kept, the latest.
local KEEP = 20

-- Every thread of this session, in the order they began, the restored
-- first.
local threads = {}
local restored = false

local function path()
  local name = vim.fn.sha256(vim.fn.getcwd()):sub(1, 16) .. ".json"
  return require("common.store").path("relay", name, "state")
end

function M.add(th)
  table.insert(threads, th)
end

--- The thread of this session, restored ones included, that goes on
--- with the agent's conversation `id`; nil where there is none.
function M.find(id)
  for i = #threads, 1, -1 do
    if threads[i].session_id == id then
      return threads[i]
    end
  end
end

--- The thread of this session whose agent is `agent`; nil where none
--- is.
function M.holding(agent)
  for i = #threads, 1, -1 do
    if threads[i].agent == agent then
      return threads[i]
    end
  end
end

--- What the saved conversations asked, oldest first, the icon an ask
--- or an edit is shown with taken off: what `<Up>` in the prompt
--- brings back first.
function M.asked()
  local icons = {}
  for _, icon in pairs(config.answer.icons or {}) do
    if icon ~= "" then
      table.insert(icons, icon .. " ")
    end
  end
  local out = {}
  local data = config.answer.persist and require("common.store").read(path(), { luanil = true })
    or {}
  for _, t in ipairs(type(data.threads) == "table" and data.threads or {}) do
    for _, e in ipairs(type(t.entries) == "table" and t.entries or {}) do
      local q = type(e.question) == "string" and e.question or ""
      for _, icon in ipairs(icons) do
        if q:sub(1, #icon) == icon then
          q = q:sub(#icon + 1)
        end
      end
      if vim.trim(q) ~= "" and out[#out] ~= q then
        table.insert(out, q)
      end
    end
  end
  return out
end

--- Writes every thread with something said in it.
function M.save()
  if not config.answer.persist then
    return
  end
  local out = {}
  for _, th in ipairs(threads) do
    if #th.entries > 0 then
      table.insert(out, {
        ctx = th.ctx,
        chat = th.chat,
        mode = th.mode,
        session_id = th.session_id,
        entries = th.entries,
      })
    end
  end
  while #out > KEEP do
    table.remove(out, 1)
  end
  require("common.store").write(path(), { version = 1, cwd = vim.fn.getcwd(), threads = out })
end

--- The saved conversations as threads, once a session (later calls
--- give none): `{ thread, entries }` each, oldest first.
function M.restore()
  if restored or not config.answer.persist then
    return {}
  end
  restored = true
  local data = require("common.store").read(path(), { luanil = true })
  local out, back = {}, {}
  for _, t in ipairs(type(data.threads) == "table" and data.threads or {}) do
    if type(t.entries) == "table" and #t.entries > 0 then
      local th = require("relay.thread").load(t)
      table.insert(back, th)
      table.insert(out, { thread = th, entries = t.entries })
    end
  end
  -- Before the threads begun since: they came first.
  for i = #back, 1, -1 do
    table.insert(threads, 1, back[i])
  end
  return out
end

--- Forgets every conversation, here and on disk.
function M.clear()
  threads = {}
  restored = true
  os.remove(path())
end

return M
