-- A conversation with an agent that stays running between turns, so a
-- reply to an answer goes to the process that gave it.
--
-- A backend says how with its `session` entry, `{ kind, cmd }`; `kind`
-- names the module under `relay.session` that speaks to it. Each one
-- returns an object with the same methods:
--
--   send(text, { on_text, on_thinking, on_tool, on_tool_done, on_held, on_phase, on_done })
--     one turn: where it has got to (`on_phase(name)`: "starting",
--     "opening" for an ACP agent, "sent", "replying"), the reply as it
--     arrives (`on_text(chunk)`), what it
--     thinks meanwhile where it says (`on_thinking(chunk)`), each tool
--     it calls (`on_tool({ id, name, input })`) and what that gave back
--     (`on_tool_done(id, { error, content, meta })`), whether it waits
--     on the user (`on_held(waiting)`), then once, on the
--     main loop, `on_done(err, text, { duration, tokens })`; false
--     (having called none) when a turn is already running. What the
--     account has left goes to `relay.usage` as it is reported.
--   cancel()   stops the turn running and what was left running in
--              the background, keeping the conversation
--   close()    ends the process
--   alive()    whether it is still running
--   busy()     whether a turn is running
--   modes()    the modes it can be put in, `{ id, name }`
--   set_mode(id)
--   can_clear  whether `/clear`, sent as typed, clears it
--   clear(cb)  where it has one: a new conversation on the same
--              agent, in place of `/clear`
--   info       `{ agent, model, mode, agent_mode, context = { used,
--              size }, cost, commands, session_id }` as the agent
--              reports them,
--              `M.changed()` called whenever they change
--
-- `stream-json` is Claude Code's; `acp` the Agent Client Protocol's
-- (copilot, gemini).
local config = require("relay.config")

local M = {}

local kinds = {
  ["stream-json"] = "relay.session.stream_json",
  acp = "relay.session.acp",
}

-- Every session still open, so leaving the editor can reach them.
local open = {}

-- The backend's session spec, or nil when it has none.
function M.spec(name)
  local backend = config.backends[name or require("relay.backend").current()]
  local spec = backend and backend.session
  if not spec or not kinds[spec.kind] then
    return nil
  end
  return spec, backend
end

-- The tools a question may use: `ask.tools`, none when false.
function M.tools()
  local tools = config.ask.tools
  return type(tools) == "table" and tools or {}
end

-- The same, as the prompt names them to the agent: an ACP agent has
-- tools of its own, which relay limits to reads and searches.
function M.tools_named()
  local tools = M.tools()
  local spec = M.spec()
  if #tools > 0 and spec and spec.kind == "acp" then
    return { "your read and search tools" }
  end
  return tools
end

-- The modes the configured backend's sessions can be put in.
function M.modes()
  local spec = M.spec()
  return require("relay.permission").modes(spec and spec.kind)
end

-- The slash commands the last agent to say listed, for the prompt to
-- complete before a conversation has an agent of its own.
local commands = {}

function M.saw_commands(list)
  if type(list) == "table" and #list > 0 then
    commands = list
  end
end

function M.commands()
  return commands
end

local listeners = {}

--- `fn()` whenever what a session reports changes: its model, mode,
--- context.
function M.on_change(fn)
  table.insert(listeners, fn)
end

function M.changed()
  for _, fn in ipairs(listeners) do
    pcall(fn)
  end
end

--- The configured backend's conversations in this directory, latest
--- first, `{ id, time, first }` each, to `cb(err, list)`: claude's from
--- its files, an ACP agent's by asking one started for it.
function M.list(cb)
  local spec = M.spec()
  if not spec then
    return cb(("%s has no session"):format(require("relay.backend").current()))
  end
  if spec.kind ~= "acp" then
    return cb(nil, require("relay.transcript").list())
  end
  local s, err = M.open(nil, { listing = true })
  if not s then
    return cb(err)
  end
  s:on_ready(function(err2)
    if err2 then
      s:close()
      return cb(err2)
    end
    s:list(function(err3, list)
      s:close()
      cb(err3, list)
    end)
  end)
end

-- Whether a session of the configured backend can pick up conversation
-- `id`: claude's when it has it on disk, an ACP agent's by asking it.
function M.can_resume(id)
  local spec = M.spec()
  if not spec or not id then
    return false
  end
  if spec.kind == "acp" then
    return true
  end
  return spec.resume ~= nil and require("relay.transcript").find(id) ~= nil
end

-- Whether a session of the configured backend can pick up conversation
-- `id` as a fork of it: claude's with its `fork` flags, an ACP agent's
-- by asking it (`session/fork`).
function M.can_fork(id)
  local spec = M.spec()
  if not spec or not id then
    return false
  end
  if spec.kind == "acp" then
    return true
  end
  return spec.fork ~= nil and require("relay.transcript").find(id) ~= nil
end

-- A new session for the configured backend, in `mode`
-- (`ask.permissions` by default), or nil and why. `opts.resume` is the
-- id of a conversation to pick up rather than start one, as a fork of
-- it with `opts.fork`; an ACP agent
-- keeps what it replays of it in `history` with `opts.history`, and
-- with `opts.listing` opens no conversation, there to `list` them.
function M.open(mode, opts)
  opts = opts or {}
  mode = mode or require("relay.permission").mode()
  local spec, backend = M.spec()
  if not spec then
    return nil, ("%s has no session"):format(require("relay.backend").current())
  end
  local cmd = vim.list_extend({}, spec.cmd)
  -- The tools it may use and what it must ask about, as this backend
  -- spells them (`spec.tools`).
  if spec.tools then
    vim.list_extend(cmd, spec.tools(M.tools(), mode, spec.builtin))
  end
  -- The session's own `model_flag` where it has one: false for an
  -- agent whose model is not picked on its command line.
  local model_flag = backend.model_flag
  if spec.model_flag ~= nil then
    model_flag = spec.model_flag
  end
  if backend.model and model_flag then
    vim.list_extend(cmd, { model_flag, backend.model })
  end
  if opts.resume and opts.fork and spec.fork then
    vim.list_extend(cmd, spec.fork(opts.resume))
  elseif opts.resume and spec.resume then
    vim.list_extend(cmd, spec.resume(opts.resume))
  end
  if vim.fn.executable(cmd[1]) == 0 then
    return nil, cmd[1] .. " is not on $PATH"
  end
  local untrusted = require("relay.trust").refusal()
  if untrusted then
    return nil, untrusted
  end
  local env, err = require("relay.backend").env()
  if err then
    return nil, err
  end
  local ok, s = pcall(require(kinds[spec.kind]).start, cmd, {
    mode = mode,
    agent = require("relay.backend").current(),
    model = backend.model,
    resume = opts.resume,
    fork = opts.fork,
    history = opts.history,
    listing = opts.listing,
    env = env,
  })
  if not ok then
    return nil, tostring(s)
  end
  open[s] = true
  local close = s.close
  s.close = function(self)
    open[self] = nil
    close(self)
  end
  return s
end

-- The clock of `turn` (`turn.timer`, `turn.expire`) stopped while the
-- user is asked whether a tool may run: the time it takes them is not
-- the agent's. The returned function starts it again, for the whole
-- `timeout`, once nothing more is waiting on them. `turn.on_held` is
-- told when it starts waiting on the user, and when it stops.
function M.hold(turn)
  turn.held = (turn.held or 0) + 1
  if turn.held == 1 and turn.on_held then
    turn.on_held(true)
  end
  if turn.timer and not turn.timer:is_closing() then
    turn.timer:stop()
  end
  local released = false
  return function()
    if released then
      return
    end
    released = true
    turn.held = turn.held - 1
    if turn.held == 0 and turn.on_held then
      turn.on_held(false)
    end
    if turn.held == 0 and turn.timer and not turn.timer:is_closing() and turn.expire then
      turn.timer:start(config.timeout, 0, turn.expire)
    end
  end
end

-- The clock of `turn` started again, for the whole `timeout`, on word
-- from the agent: a turn is given up on once it has gone quiet that
-- long, not once it has run that long. Not while the user is asked.
function M.heard(turn)
  if
    turn
    and (turn.held or 0) == 0
    and turn.timer
    and not turn.timer:is_closing()
    and turn.expire
  then
    turn.timer:start(config.timeout, 0, turn.expire)
  end
end

-- Stops all that session `s` is doing: its turn, its subagents and what
-- runs in the background, what it asks of the user withdrawn. Whether
-- it was doing something.
function M.cancel(s)
  if not s:busy() and not (s.background and s:background() > 0) then
    return false
  end
  s:cancel()
  require("relay.permission").stop(s)
  return true
end

--- The sessions open.
function M.all()
  return vim.tbl_keys(open)
end

function M.close_all()
  for s in pairs(open) do
    s:close()
  end
end

vim.api.nvim_create_autocmd("VimLeavePre", {
  group = vim.api.nvim_create_augroup("relay.session", {}),
  callback = M.close_all,
})

return M
