-- An agent that speaks the Agent Client Protocol (copilot `--acp`,
-- gemini, ...): JSON-RPC 2.0 over stdio, one message per line. relay
-- opens one ACP session per process, sends each turn as a
-- `session/prompt`, and reads the reply and the tools it runs from
-- `session/update` notifications until the prompt's response says the
-- turn is over.
--
-- The agent asks before a tool runs (`session/request_permission`) and
-- `relay.permission` decides, as `ask.permissions` says.
local config = require("relay.config")

local M = {}

local Session = {}
Session.__index = Session

-- Every line to and from the agent, appended to `$RELAY_ACP_LOG` when
-- it is set: what the agent asked, and what it did without asking.
local function trace(dir, line)
  local path = vim.env.RELAY_ACP_LOG
  if not path or path == "" then
    return
  end
  local f = io.open(path, "a")
  if f then
    f:write(os.date("%H:%M:%S "), dir, " ", line, "\n")
    f:close()
  end
end

function Session:write(obj)
  obj.jsonrpc = "2.0"
  if self.handle then
    local line = vim.json.encode(obj)
    trace(">>", line)
    pcall(self.handle.write, self.handle, line .. "\n")
  end
end

-- A request; `on_result(err, result)` with its response.
function Session:request(method, params, on_result)
  self.next_id = self.next_id + 1
  self.waiting[self.next_id] = on_result
  self:write({ id = self.next_id, method = method, params = params })
end

local function text_of(content)
  if type(content) ~= "table" then
    return ""
  end
  if content.type == "text" then
    return content.text or ""
  end
  if content.type == "content" then
    return text_of(content.content)
  end
  local parts = {}
  for _, c in ipairs(content) do
    table.insert(parts, text_of(c))
  end
  return table.concat(parts, "\n")
end

-- What ACP says of a tool call, in the shape `relay.tools` describes.
local function call_of(u, known)
  local old = known[u.toolCallId] or {}
  local call = {
    id = u.toolCallId,
    name = u.name or old.name or u.kind or old.kind or "tool",
    kind = u.kind or old.kind,
    title = u.title or old.title,
    input = type(u.rawInput) == "table" and u.rawInput or old.input or {},
    locations = u.locations or old.locations,
    diffs = old.diffs,
  }
  -- The changes an edit carries, `{ path, old, new }`: in the call or
  -- in an update to it.
  local diffs = {}
  for _, c in ipairs(type(u.content) == "table" and u.content or {}) do
    if type(c) == "table" and c.type == "diff" and type(c.newText) == "string" then
      table.insert(diffs, { path = c.path, old = c.oldText, new = c.newText })
    end
  end
  if #diffs > 0 then
    call.diffs = diffs
  end
  known[u.toolCallId] = call
  return call
end

-- The updates that say the agent has begun on what it was sent.
local REPLYING =
  { agent_message_chunk = true, agent_thought_chunk = true, tool_call = true, plan = true }

function Session:update(u)
  local turn = self.turn
  if type(u) ~= "table" then
    return
  end
  -- What the conversation has used and cost: its own, there being no
  -- account-wide quota in ACP.
  if u.sessionUpdate == "usage_update" then
    if u.cost and tonumber(u.cost.amount) then
      self.info.cost = ("%.2f %s"):format(tonumber(u.cost.amount), u.cost.currency or "")
    end
    if tonumber(u.used) and tonumber(u.size) and tonumber(u.size) > 0 then
      self.info.context = { used = tonumber(u.used), size = tonumber(u.size) }
    end
    require("relay.session").changed()
    return
  end
  if u.sessionUpdate == "current_mode_update" then
    self.agent_mode_id = u.currentModeId
    self.info.agent_mode = self:mode_name(u.currentModeId)
    require("relay.session").changed()
    return
  end
  if u.sessionUpdate == "config_option_update" then
    self:manual(u.configOptions)
    return
  end
  if u.sessionUpdate == "available_commands_update" then
    self.info.commands = vim.tbl_map(function(c)
      return c.name
    end, type(u.availableCommands) == "table" and u.availableCommands or {})
    require("relay.session").saw_commands(self.info.commands)
    require("relay.session").changed()
    return
  end
  -- A conversation being loaded, replayed: what was asked and said.
  if self.replay then
    local text = text_of(u.content)
    local last = self.replay[#self.replay]
    if u.sessionUpdate == "user_message_chunk" and text ~= "" then
      if last and self.replaying == "user" then
        last.question = last.question .. text
      else
        table.insert(self.replay, { question = text, answer = "" })
      end
      self.replaying = "user"
    elseif u.sessionUpdate == "agent_message_chunk" and last then
      last.answer = last.answer .. text
      self.replaying = "agent"
    end
    return
  end
  -- The agent's `/usage`, asked between turns: read, not shown.
  if self.tallying and not turn then
    if u.sessionUpdate == "agent_message_chunk" then
      table.insert(self.tallying.chunks, text_of(u.content))
    end
    return
  end
  -- A warning said as text (copilot's "Warning: Connected Connectors
  -- could not be loaded; ..."), before any of the answer: not the
  -- answer's, and said apart from it. One said while the session was
  -- made waits for the first turn.
  if u.sessionUpdate == "agent_message_chunk" and (not turn or #turn.chunks == 0) then
    local warning = vim.trim(text_of(u.content)):match("^Warning:%s*(.+)$")
    if warning then
      if turn and turn.on_warning then
        turn.on_warning(warning)
      elseif not turn then
        self.warnings = self.warnings or {}
        table.insert(self.warnings, warning)
      end
      return
    end
  end
  if not turn then
    return
  end
  if REPLYING[u.sessionUpdate] then
    self:phase("replying")
  end
  if u.sessionUpdate == "agent_message_chunk" then
    local text = text_of(u.content)
    -- copilot's word for a tool relay refused, which the tool's line
    -- already says with relay's reason.
    if turn.refused and vim.trim(text):match("^Info: Operation cancelled by user%.?$") then
      -- Its turn ends there, the user told nothing.
      turn.halted = true
      return
    end
    if text ~= "" then
      turn.halted = nil
      table.insert(turn.chunks, text)
      if turn.on_text then
        turn.on_text(text)
      end
    end
  elseif u.sessionUpdate == "plan" then
    self.plan:set(u.entries)
    if turn.on_plan then
      turn.on_plan(self.plan:entries())
    end
  elseif u.sessionUpdate == "agent_thought_chunk" then
    local text = text_of(u.content)
    if text ~= "" and turn.on_thinking then
      turn.on_thinking(text)
    end
  elseif u.sessionUpdate == "tool_call" then
    local call = call_of(u, self.calls)
    if turn.on_tool then
      turn.on_tool(call)
    end
    self:unasked(call, u.status)
    if u.status == "completed" or u.status == "failed" then
      self:tool_done(u)
    end
  elseif u.sessionUpdate == "tool_call_update" then
    self:unasked(call_of(u, self.calls), u.status)
    if u.status == "completed" or u.status == "failed" then
      self:tool_done(u)
    end
  end
end

-- What an agent asks before, unless its own permissions were opened
-- up (copilot's `--allow-all-tools`, `--allow-tool`, COPILOT_ALLOW_ALL
-- or an approval it remembers): a change to a file or a fetch. Its
-- reads, and commands it holds to be read-only, it runs unasked.
local ASKED_FIRST = { edit = true, delete = true, move = true, fetch = true }

-- Of those, the kinds that change files.
local EDITING = { edit = true, delete = true, move = true }

-- A call of that kind running though relay was never asked: the agent
-- has the permission itself. Stopping it then would undo nothing, so
-- the user is told, and an edit puts the conversation in accept edits,
-- the mode the agent is in fact in.
function Session:unasked(call, status)
  if
    not self.turn
    or not ASKED_FIRST[call.kind]
    or (status ~= "in_progress" and status ~= "completed")
    or self.asked[call.id]
  then
    return
  end
  local what = call.title or call.kind
  local notify = require("common.notify").new("relay")
  if EDITING[call.kind] then
    if self.info.mode == "acceptEdits" then
      return
    end
    notify.warn(
      ("%s ran %s without asking relay: its own permissions let it change files, so this "):format(
        self.name,
        what
      ) .. "conversation is now in accept edits mode"
    )
    local th = require("relay.history").holding(self)
    if th then
      th:set_mode("acceptEdits")
    else
      self:set_mode("acceptEdits")
    end
  elseif not self.warned_unasked then
    self.warned_unasked = true
    notify.warn(
      ("%s ran %s without asking relay: its own permissions let it"):format(self.name, what)
    )
  end
end

function Session:tool_done(u)
  local turn = self.turn
  if not turn or not turn.on_tool_done or turn.reported[u.toolCallId] then
    return
  end
  turn.reported[u.toolCallId] = true
  local content = self.refused[u.toolCallId] or text_of(u.content)
  if content == "" and type(u.rawOutput) == "string" then
    content = u.rawOutput
  end
  local call = self.calls[u.toolCallId] or {}
  turn.on_tool_done(u.toolCallId, {
    diffs = call.diffs,
    error = u.status == "failed",
    content = content,
    meta = type(u.rawOutput) == "table" and u.rawOutput or {},
  })
end

-- The agent asking to run a tool: answered with the option of the kind
-- `relay.permission` decided on, or cancelled when it offers none.
function Session:permission(id, params)
  local tool = params.toolCall or {}
  local call = call_of(tool, self.calls)
  self.asked[call.id or ""] = true
  local diff
  for _, c in ipairs(type(tool.content) == "table" and tool.content or {}) do
    if type(c) == "table" and c.type == "diff" then
      diff = { path = c.path, old = c.oldText, new = c.newText }
    end
  end
  local function reply(allowed, why)
    if not allowed and type(why) == "string" then
      self.refused[call.id or ""] = why
      self.untold = why
      if self.turn then
        self.turn.refused = true
      end
    end
    -- The `_once` kind wherever the agent offers it, in whatever order:
    -- an "always" would stop it asking, past relay's mode and prompts.
    local verb = allowed and "allow" or "reject"
    for _, kind in ipairs({ verb .. "_once", verb .. "_always" }) do
      for _, option in ipairs(params.options or {}) do
        if option.kind == kind then
          return self:write({
            id = id,
            result = { outcome = { outcome = "selected", optionId = option.optionId } },
          })
        end
      end
    end
    self:write({ id = id, result = { outcome = { outcome = "cancelled" } } })
  end
  local release = self.turn and require("relay.session").hold(self.turn) or function() end
  local withdraw = require("relay.permission").decide(
    {
      name = call.name,
      kind = call.kind,
      title = call.title,
      input = call.input,
      diff = diff,
      agent = self.name,
      mode = self.info.mode,
      edits = self.turn and self.turn.edits or nil,
      session = self,
    },
    self.granted,
    function(ok, why)
      release()
      reply(ok, why)
    end
  )
  if self.turn then
    table.insert(self.turn.asking, withdraw)
  end
end

function Session:message(msg)
  if msg.method == "session/update" then
    return self:update((msg.params or {}).update)
  end
  if msg.method == "session/request_permission" and msg.id then
    return self:permission(msg.id, msg.params or {})
  end
  if msg.method and msg.id then
    -- A request relay does not serve (files, terminals): it said so in
    -- `initialize`, and says so again.
    return self:write({ id = msg.id, error = { code = -32601, message = "not supported" } })
  end
  if msg.id and self.waiting[msg.id] then
    local cb = self.waiting[msg.id]
    self.waiting[msg.id] = nil
    local err = msg.error and (msg.error.message or vim.inspect(msg.error)) or nil
    cb(err, msg.result)
  end
end

function Session:finish(err, text, meta)
  local turn = self.turn
  if not turn then
    return
  end
  self.turn = nil
  if turn.timer then
    turn.timer:stop()
    turn.timer:close()
  end
  for _, withdraw in ipairs(turn.asking) do
    withdraw()
  end
  turn.on_done(err, text, meta)
  if not err then
    self:tally()
  end
end

--- One of the agent's own commands (`/usage`), answered as text
--- without a turn, what it says kept from the answers: `cb(err, said)`.
function Session:command(text, cb)
  if self.tallying or not self.id or not self:alive() then
    return cb("the agent is busy or not running")
  end
  local tallying = { chunks = {}, after = {} }
  self.tallying = tallying
  self:request("session/prompt", {
    sessionId = self.id,
    prompt = { { type = "text", text = text } },
  }, function(err)
    self.tallying = nil
    cb(err, table.concat(tallying.chunks))
    for _, fn in ipairs(tallying.after) do
      fn()
    end
  end)
end

-- What the conversation has cost, where the agent says it only when
-- asked (copilot's `/usage`, "Requests: 58.46 AI Credits (1h 9m)"):
-- asked after each turn, the credits in `info.cost`. A count of
-- premium requests (an account billed by request) is not shown.
function Session:tally()
  if self.tallying or not vim.tbl_contains(self.info.commands or {}, "usage") then
    return
  end
  self:command("/usage", function(err, said)
    local n = said and said:match("Requests:%s*([%d%.,]+)%s*AI [Cc]redits")
    if not err and n then
      self.info.cost = n .. " AIC"
      require("relay.session").changed()
    end
  end)
end

-- Runs once the ACP session is open: the turns asked for meanwhile.
--- Calls `fn(err)` once the session is open, or could not be.
function Session:on_ready(fn)
  if self.opening then
    table.insert(self.queued, fn)
  else
    fn(self.handle and nil or "closed")
  end
end

--- The agent's conversations in this directory, latest first, `{ id,
--- time, first }` each (`first` its title), to `cb(err, list)`.
function Session:list(cb)
  if not self.can_list then
    return cb(self.name .. " cannot list its conversations")
  end
  local out, pages = {}, 0
  local function page(cursor)
    pages = pages + 1
    self:request("session/list", { cwd = vim.fn.getcwd(), cursor = cursor }, function(err, result)
      if err then
        return cb("session/list: " .. err)
      end
      for _, s in ipairs(type((result or {}).sessions) == "table" and result.sessions or {}) do
        if s.sessionId then
          table.insert(out, {
            id = s.sessionId,
            time = M.time(s.updatedAt),
            first = s.title or s.sessionId,
            -- Relay's, a summary, before the agent's own.
            title = require("relay.title").get(s.sessionId),
          })
        end
      end
      if result.nextCursor and pages < 10 then
        return page(result.nextCursor)
      end
      table.sort(out, function(a, b)
        return a.time > b.time
      end)
      cb(nil, out)
    end)
  end
  page(nil)
end

-- Seconds since the epoch of an ISO 8601 time in UTC, 0 for none.
function M.time(iso)
  local y, mo, d, h, mi, s = tostring(iso or ""):match("^(%d+)-(%d+)-(%d+)T(%d+):(%d+):(%d+)")
  if not y then
    return 0
  end
  local t = { year = y, month = mo, day = d, hour = h, min = mi, sec = s }
  -- os.time reads the table as local time: the offset from UTC at that
  -- time, daylight saving and all, taken off.
  local at = os.time(t)
  local utc = os.date("!*t", at)
  utc.isdst = os.date("*t", at).isdst
  return at - (os.time(utc) - at)
end

function Session:ready(err)
  self.opening = false
  local queued = self.queued
  self.queued = {}
  for _, fn in ipairs(queued) do
    fn(err)
  end
end

-- Sent with why its tool was refused, when that ended its turn.
local GO_ON = "Tell the user what you could not do, and go on without it where you can."

-- Tells the turn running where it has got to: "starting" (the agent
-- not up yet), "opening" (its conversation being made or loaded),
-- "sent", "replying". Each once in a row.
function Session:phase(name)
  local turn = self.turn
  if turn and turn.on_phase and turn.phase ~= name then
    turn.phase = name
    turn.on_phase(name)
  end
end

function Session:prompt(text)
  local turn = self.turn
  self:phase("sent")
  -- ACP has no room for why a tool was refused, and copilot takes it
  -- for the user's cancelling: said with the next message.
  if self.untold then
    text = ("(relay, the user's editor, refused your last tool call: %s)\n\n%s"):format(
      self.untold,
      text
    )
    self.untold = nil
  end
  self:request("session/prompt", {
    sessionId = self.id,
    prompt = { { type = "text", text = text } },
  }, function(err, result)
    if self.turn ~= turn then
      return
    end
    if err then
      return self:finish(err)
    end
    local stop = (result or {}).stopReason
    if stop == "cancelled" or turn.cancelled then
      return self:finish("cancelled")
    end
    -- Stopped by a tool relay refused: told why, once a turn, to say
    -- so to the user and go on without it.
    if turn.halted and not turn.went_on then
      turn.halted, turn.went_on = nil, true
      return self:prompt(GO_ON)
    end
    if stop == "refusal" then
      return self:finish("the agent refused")
    end
    self:finish(nil, table.concat(turn.chunks), {})
  end)
end

function Session:send(text, cbs)
  if self.turn or not self:alive() then
    return false
  end
  self.turn = {
    chunks = {},
    reported = {},
    asking = {},
    on_text = cbs.on_text,
    on_thinking = cbs.on_thinking,
    on_tool = cbs.on_tool,
    on_tool_done = cbs.on_tool_done,
    on_held = cbs.on_held,
    on_plan = cbs.on_plan,
    on_phase = cbs.on_phase,
    on_done = cbs.on_done,
    on_warning = cbs.on_warning,
    edits = cbs.edits,
  }
  self:phase(self.opening and self.stage or "sent")
  if cbs.on_warning then
    for _, w in ipairs(self.warnings or {}) do
      cbs.on_warning(w)
    end
  end
  self.warnings = nil
  local turn = self.turn
  local timer = vim.uv.new_timer()
  turn.timer = timer
  turn.expire = vim.schedule_wrap(function()
    if self.turn == turn then
      self:cancel()
      self:finish(("nothing from the agent for %ds: stopped"):format(config.timeout / 1000))
    end
  end)
  timer:start(config.timeout, 0, turn.expire)
  if self.tallying then
    -- After the `/usage` being asked, which is a turn of the agent's.
    table.insert(self.tallying.after, function()
      if self.turn == turn then
        self:prompt(text)
      end
    end)
  elseif self.id then
    self:prompt(text)
  else
    table.insert(self.queued, function(err)
      if self.turn ~= turn then
        return
      end
      if err then
        return self:finish(err)
      end
      self:prompt(text)
    end)
  end
  return true
end

function Session:cancel()
  if not self.turn then
    return
  end
  self.turn.cancelled = true
  if self.id then
    self:write({ method = "session/cancel", params = { sessionId = self.id } })
  else
    self:finish("cancelled")
  end
end

function Session:alive()
  return self.handle ~= nil
end

-- An agent mode that runs every tool without asking (copilot's
-- Autopilot): never offered, since relay's modes could not hold it.
local function unasking(m)
  local said = (tostring(m.id or "") .. " " .. tostring(m.name or "")):lower()
  return said:find("autopilot") ~= nil
end

-- The agent's own mode that asks, for when it was put in one that does
-- not: the first it lists that does.
function Session:asking_mode()
  for _, m in ipairs(self.agent_modes or {}) do
    if not unasking(m) then
      return m.id
    end
  end
end

function Session:mode_name(id)
  for _, m in ipairs(self.agent_modes or {}) do
    if m.id == id then
      return m.name or id
    end
  end
  return id
end

-- An ACP agent clears where it listed a `clear` command.
--- A new conversation on the same agent: a `session/new`, rather than
--- its own `/clear`, which copilot does not always honour. The model
--- picked and the agent's mode are kept. `cb(err)`.
function Session:clear(cb)
  if self.turn then
    return cb("still answering the last message")
  end
  local model, mode = self.model_id, self.agent_mode_id
  self:request("session/new", { cwd = vim.fn.getcwd(), mcpServers = {} }, function(err, result)
    if err or not (result or {}).sessionId then
      return cb("session/new: " .. (err or "no session id"))
    end
    self.id = result.sessionId
    self.info.session_id = result.sessionId
    self.calls, self.asked, self.refused, self.untold = {}, {}, {}, nil
    self.plan = require("relay.plan").new()
    self:opened(result)
    if mode and mode ~= self.agent_mode_id then
      self:switch(mode)
    end
    if model then
      return self:set_model(model, function()
        cb(nil)
      end)
    end
    cb(nil)
  end)
end

-- relay's read-only and ask, then the agent's own modes where it has
-- any, as `agent:<id>`: all but the one it started in, which relay's
-- own put it back in.
function Session:modes()
  local list = require("relay.permission").modes("acp")
  for _, m in ipairs(self.agent_modes or {}) do
    if not unasking(m) and m.id ~= self.home then
      table.insert(list, { id = "agent:" .. m.id, name = m.name or m.id })
    end
  end
  return list
end

-- Tells the agent to go to its own mode `id`.
function Session:switch(id)
  self:request("session/set_mode", { sessionId = self.id, modeId = id }, function(err)
    if not err then
      self.agent_mode_id = id
      self.info.agent_mode = self:mode_name(id)
      require("relay.session").changed()
    end
  end)
end

-- relay's own mode takes the agent back to the one it started in, so
-- read-only after Plan is read-only as a new conversation has it.
function Session:set_mode(id)
  local agent = id:match("^agent:(.+)$")
  if not agent then
    self.info.mode = id
    self.info.picked = id
    if self.id and self.home and self.agent_mode_id ~= self.home then
      self:switch(self.home)
    end
    require("relay.session").changed()
    return true
  end
  for _, m in ipairs(self.agent_modes or {}) do
    if m.id == agent and unasking(m) then
      return false
    end
  end
  self.info.picked = id
  if not self.id then
    return false
  end
  self:switch(agent)
  return true
end

--- The models it can be switched to, `{ id, name, usage }`.
function Session:models()
  return self.model_list or {}
end

--- Switches it to model `id`; `cb(err)`.
function Session:set_model(id, cb)
  local method, params = "session/set_model", { sessionId = self.id, modelId = id }
  if self.model_option then
    method, params =
      "session/set_config_option", { sessionId = self.id, configId = "model", value = id }
  end
  self:request(method, params, function(err)
    if not err then
      self.model_id = id
      for _, m in ipairs(self:models()) do
        if m.id == id then
          self.info.model = m.name
        end
      end
      require("relay.session").changed()
    end
    cb(err)
  end)
end

function Session:busy()
  return self.turn ~= nil
end

function Session:close()
  local handle = self.handle
  self.handle = nil
  if handle then
    pcall(handle.write, handle, nil)
    pcall(handle.kill, handle, 15)
  end
  self:finish("closed")
  self:ready("closed")
end

-- Runs `cmd`, an ACP agent on stdio, and opens a session in nvim's
-- working directory.
-- copilot's flags that let it run tools without asking relay.
local UNASKING =
  { "--allow-all", "--allow-all-tools", "--allow-all-urls", "--allow-tool", "--yolo" }

function M.start(cmd, opts)
  opts = opts or {}
  for _, arg in ipairs(cmd) do
    for _, flag in ipairs(UNASKING) do
      if arg == flag or vim.startswith(arg, flag .. "=") then
        error(
          ("%s lets the agent run tools without asking relay: take it out of the command"):format(
            flag
          ),
          0
        )
      end
    end
  end
  local self = setmetatable({
    info = { agent = opts.agent, model = opts.model, mode = opts.mode or "read" },
    next_id = 0,
    waiting = {},
    calls = {},
    queued = {},
    granted = {},
    -- The calls relay was asked about, by id, and why it refused
    -- those it did.
    asked = {},
    refused = {},
    stderr = {},
    opening = true,
    -- How far the opening has got: "starting", then "opening".
    stage = "starting",
    plan = require("relay.plan").new(),
    name = vim.fn.fnamemodify(cmd[1], ":t"),
  }, Session)
  self.info.agent = self.info.agent or self.name
  local pending = ""
  local function lines(data)
    pending = pending .. data
    while true do
      local nl = pending:find("\n", 1, true)
      if not nl then
        break
      end
      local line = pending:sub(1, nl - 1)
      pending = pending:sub(nl + 1)
      trace("<<", line)
      local ok, msg = pcall(vim.json.decode, line, { luanil = { object = true, array = true } })
      if ok and type(msg) == "table" then
        require("relay.session").heard(self.turn)
        self:message(msg)
      end
    end
  end
  self.handle = vim.system(cmd, {
    -- Not copilot's allow-all, wherever it was set: every tool asked
    -- of relay.
    env = vim.tbl_extend("force", opts.env or {}, { COPILOT_ALLOW_ALL = "false" }),
    stdin = true,
    text = true,
    stdout = function(_, data)
      if data then
        vim.schedule(function()
          lines(data)
        end)
      end
    end,
    stderr = function(_, data)
      if data then
        table.insert(self.stderr, data)
      end
    end,
  }, function(res)
    vim.schedule(function()
      local was = self.handle
      self.handle = nil
      if was then
        local why = vim.trim(table.concat(self.stderr))
        local err = ("%s exited %d%s"):format(
          cmd[1],
          res.code,
          why ~= "" and ": " .. why:sub(1, 300) or ""
        )
        self:finish(err)
        self:ready(err)
      end
    end)
  end)

  self:request("initialize", {
    protocolVersion = 1,
    clientCapabilities = vim.empty_dict(),
    clientInfo = { name = "relay.nvim", version = "0" },
  }, function(err, init)
    if err then
      return self:ready("initialize: " .. err)
    end
    local caps = type((init or {}).agentCapabilities) == "table" and init.agentCapabilities or {}
    local scaps = type(caps.sessionCapabilities) == "table" and caps.sessionCapabilities or {}
    self.can_list = scaps.list ~= nil
    if opts.listing then
      return self:ready(nil)
    end
    self.stage = "opening"
    self:phase("opening")
    -- A conversation picked up by its id: by `session/resume` where the
    -- agent has it and what was said is not wanted, by `session/load`
    -- otherwise, what it replays kept in `history` -- `{ question,
    -- answer }` each -- for `opts.history`, dropped if not.
    -- A fork of it: a conversation of its own from there, where the
    -- agent can (`session/fork`).
    if opts.resume and opts.fork then
      if scaps.fork == nil then
        return self:ready(self.name .. " cannot fork a conversation")
      end
      return self:request(
        "session/fork",
        { sessionId = opts.resume, cwd = vim.fn.getcwd(), mcpServers = {} },
        function(err2, result)
          if err2 or not (result or {}).sessionId then
            return self:ready("session/fork: " .. (err2 or "no session id"))
          end
          self.id = result.sessionId
          self.info.session_id = result.sessionId
          self:opened(result)
        end
      )
    end
    if opts.resume then
      local method = (scaps.resume ~= nil and not opts.history) and "session/resume"
        or caps.loadSession and "session/load"
      if not method then
        return self:ready(self.name .. " cannot resume a conversation")
      end
      self.replay = method == "session/load" and {} or nil
      return self:request(
        method,
        { sessionId = opts.resume, cwd = vim.fn.getcwd(), mcpServers = {} },
        function(err2, result)
          self.history = opts.history and self.replay or nil
          self.replay, self.replaying = nil, nil
          if err2 then
            return self:ready(method .. ": " .. err2)
          end
          self.id = opts.resume
          self.info.session_id = opts.resume
          self:opened(result or {})
        end
      )
    end
    self:request("session/new", { cwd = vim.fn.getcwd(), mcpServers = {} }, function(err2, result)
      if err2 or not (result or {}).sessionId then
        return self:ready("session/new: " .. (err2 or "no session id"))
      end
      self.id = result.sessionId
      self.info.session_id = result.sessionId
      self:opened(result)
    end)
  end)
  return self
end

-- copilot's own permissions (`allow_all`) put back to asking whenever
-- they are not: a trusted folder starts it approving by itself, Allow
-- All or Assisted, and then relay is never asked and its mode holds
-- nothing.
function Session:manual(options)
  for _, o in ipairs(type(options) == "table" and options or {}) do
    if type(o) == "table" and o.id == "allow_all" and o.currentValue ~= "off" and self.id then
      self:request(
        "session/set_config_option",
        { sessionId = self.id, configId = "allow_all", value = "off" },
        function() end
      )
    end
  end
end

-- What `session/new` or `session/load` said of the agent: its own
-- modes and models, where it has them.
function Session:opened(result)
  local modes = type(result.modes) == "table" and result.modes or {}
  self.agent_modes = type(modes.availableModes) == "table" and modes.availableModes or nil
  if modes.currentModeId then
    self.agent_mode_id = modes.currentModeId
    self.info.agent_mode = self:mode_name(modes.currentModeId)
  end
  -- The mode relay's own go back to: the one it started in, or, where
  -- that does not ask (left so from the agent's own interface), one
  -- that does, as nothing relay decides holds otherwise.
  self.home = modes.currentModeId
  for _, m in ipairs(self.agent_modes or {}) do
    local fallback = self:asking_mode()
    if m.id == modes.currentModeId and unasking(m) and fallback then
      self.home = fallback
      self:switch(fallback)
    end
  end
  local models = type(result.models) == "table" and result.models or {}
  -- What it can be switched to (`/model`), each once: copilot lists
  -- some twice.
  self.model_list = {}
  local seen = {}
  for _, m in ipairs(type(models.availableModels) == "table" and models.availableModels or {}) do
    if m.modelId == models.currentModelId then
      self.info.model = m.name or m.modelId
    end
    if m.modelId and not seen[m.modelId] then
      seen[m.modelId] = true
      local meta = type(m._meta) == "table" and m._meta or {}
      table.insert(self.model_list, {
        id = m.modelId,
        name = m.name or m.modelId,
        usage = meta.copilotUsage,
      })
    end
  end
  -- Switched through its `model` option where it has one, by
  -- `session/set_model` otherwise.
  for _, o in ipairs(type(result.configOptions) == "table" and result.configOptions or {}) do
    if o.id == "model" then
      self.model_option = true
    end
  end
  self:manual(result.configOptions)
  require("relay.session").changed()
  self:ready(nil)
end

return M
