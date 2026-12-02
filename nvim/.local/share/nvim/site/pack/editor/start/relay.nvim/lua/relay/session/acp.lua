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

function Session:write(obj)
  obj.jsonrpc = "2.0"
  if self.handle then
    pcall(self.handle.write, self.handle, vim.json.encode(obj) .. "\n")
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
  }
  known[u.toolCallId] = call
  return call
end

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
    self.info.agent_mode = self:mode_name(u.currentModeId)
    require("relay.session").changed()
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
  if not turn then
    return
  end
  if u.sessionUpdate == "agent_message_chunk" then
    local text = text_of(u.content)
    if text ~= "" then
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
    if u.status == "completed" or u.status == "failed" then
      self:tool_done(u)
    end
  elseif u.sessionUpdate == "tool_call_update" then
    call_of(u, self.calls)
    if u.status == "completed" or u.status == "failed" then
      self:tool_done(u)
    end
  end
end

function Session:tool_done(u)
  local turn = self.turn
  if not turn or not turn.on_tool_done or turn.reported[u.toolCallId] then
    return
  end
  turn.reported[u.toolCallId] = true
  local content = text_of(u.content)
  if content == "" and type(u.rawOutput) == "string" then
    content = u.rawOutput
  end
  turn.on_tool_done(u.toolCallId, {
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
  local diff
  for _, c in ipairs(type(tool.content) == "table" and tool.content or {}) do
    if type(c) == "table" and c.type == "diff" then
      diff = { path = c.path, old = c.oldText, new = c.newText }
    end
  end
  local function reply(allowed)
    local want = allowed and { allow_once = true, allow_always = true }
      or { reject_once = true, reject_always = true }
    for _, option in ipairs(params.options or {}) do
      if want[option.kind] then
        return self:write({
          id = id,
          result = { outcome = { outcome = "selected", optionId = option.optionId } },
        })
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
    },
    self.granted,
    function(ok)
      release()
      reply(ok)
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

function Session:prompt(text)
  local turn = self.turn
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
    on_plan = cbs.on_plan,
    on_done = cbs.on_done,
    edits = cbs.edits,
  }
  local turn = self.turn
  local timer = vim.uv.new_timer()
  turn.timer = timer
  turn.expire = vim.schedule_wrap(function()
    if self.turn == turn then
      self:cancel()
      self:finish("timed out after " .. config.timeout .. "ms")
    end
  end)
  timer:start(config.timeout, 0, turn.expire)
  if self.id then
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

function Session:mode_name(id)
  for _, m in ipairs(self.agent_modes or {}) do
    if m.id == id then
      return m.name or id
    end
  end
  return id
end

-- relay's read-only and ask, then the agent's own modes where it has
-- any, as `agent:<id>`.
-- An ACP agent clears where it listed a `clear` command.
function Session:can_clear()
  return vim.tbl_contains(self.info.commands or {}, "clear")
end

function Session:modes()
  local list = require("relay.permission").modes("acp")
  for _, m in ipairs(self.agent_modes or {}) do
    table.insert(list, { id = "agent:" .. m.id, name = m.name or m.id })
  end
  return list
end

function Session:set_mode(id)
  local agent = id:match("^agent:(.+)$")
  if not agent then
    self.info.mode = id
    require("relay.session").changed()
    return true
  end
  if not self.id then
    return false
  end
  self:request("session/set_mode", { sessionId = self.id, modeId = agent }, function(err)
    if not err then
      self.info.agent_mode = self:mode_name(agent)
      require("relay.session").changed()
    end
  end)
  return true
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
function M.start(cmd, opts)
  opts = opts or {}
  local self = setmetatable({
    info = { agent = opts.agent, model = opts.model, mode = opts.mode or "read" },
    next_id = 0,
    waiting = {},
    calls = {},
    queued = {},
    granted = {},
    stderr = {},
    opening = true,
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
      local ok, msg = pcall(vim.json.decode, line, { luanil = { object = true, array = true } })
      if ok and type(msg) == "table" then
        self:message(msg)
      end
    end
  end
  self.handle = vim.system(cmd, {
    env = opts.env,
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
    -- A conversation picked up by its id: by `session/resume` where the
    -- agent has it and what was said is not wanted, by `session/load`
    -- otherwise, what it replays kept in `history` -- `{ question,
    -- answer }` each -- for `opts.history`, dropped if not.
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

-- What `session/new` or `session/load` said of the agent: its own
-- modes and models, where it has them.
function Session:opened(result)
  local modes = type(result.modes) == "table" and result.modes or {}
  self.agent_modes = type(modes.availableModes) == "table" and modes.availableModes or nil
  if modes.currentModeId then
    self.info.agent_mode = self:mode_name(modes.currentModeId)
  end
  local models = type(result.models) == "table" and result.models or {}
  for _, m in ipairs(type(models.availableModels) == "table" and models.availableModels or {}) do
    if m.modelId == models.currentModelId then
      self.info.model = m.name or m.modelId
    end
  end
  require("relay.session").changed()
  self:ready(nil)
end

return M
