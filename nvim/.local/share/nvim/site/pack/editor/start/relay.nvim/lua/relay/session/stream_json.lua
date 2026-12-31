-- Claude Code kept running with `--input-format stream-json
-- --output-format stream-json`: a user message is one line of json on
-- stdin, and the reply comes back as events on stdout, one per line,
-- ending in a `result`. The process remembers the turns before.
local config = require("relay.config")

local M = {}

local Session = {}
Session.__index = Session

-- claude asking whether it may run a tool (`--permission-prompt-tool
-- stdio`): `relay.permission` decides, and the answer goes back as a
-- control response.
function Session:can_use_tool(id, r)
  local function reply(ok, arg)
    local input = arg or r.input
    local response = ok
        and { behavior = "allow", updatedInput = next(input or {}) and input or vim.empty_dict() }
      or { behavior = "deny", message = arg or "Refused." }
    self:write({
      type = "control_response",
      response = { subtype = "success", request_id = id, response = response },
    })
  end
  -- One of a subagent's (`agent_id`): in the background it asks for
  -- itself, its question there however the turn goes.
  local task = type(r.agent_id) == "string" and self.tasks[r.agent_id] or nil
  local turn = self.turn
  if task and (task.background or task.owner ~= turn) then
    turn = task.asks
  end
  if not turn then
    return reply(false, "No turn is running.")
  end
  local name = task and task.description
  -- A question for the user, as a form, rather than a tool to allow.
  if r.tool_name == "AskUserQuestion" then
    table.insert(
      turn.asking,
      require("relay.permission").question(
        { input = r.input, agent = "claude", task = name, turn = turn, session = self },
        reply
      )
    )
    return
  end
  local withdraw = require("relay.permission").decide({
    name = r.tool_name,
    input = r.input,
    description = r.description,
    agent = "claude",
    task = name,
    -- As it was when the call was made: of several made at once claude
    -- asks about one after the other, a mode switched in between.
    mode = self.called[r.tool_use_id or ""] or self.info.mode,
    edits = turn.edits,
    turn = turn,
    session = self,
  }, self.granted, reply)
  table.insert(turn.asking, withdraw)
end

-- Whether the user is asked about anything, by the turn running or a
-- subagent in the background.
function Session:waits_on_user()
  if self.turn and (self.turn.held or 0) > 0 then
    return true
  end
  for _, t in pairs(self.tasks) do
    if (t.asks.held or 0) > 0 then
      return true
    end
  end
  return false
end

--- How many tasks (subagents, commands) it runs in the background.
function Session:background()
  return self:alive() and #self.running or 0
end

-- A task over, as `info` (`{ status, report, tools, duration }`) says:
-- what it still asked is withdrawn, and the turn it was started in told.
function Session:task_over(id, info)
  local task = self.tasks[id]
  self.tasks[id] = nil
  for _, withdraw in ipairs(task.asks.asking) do
    withdraw()
  end
  if task.owner.on_task then
    task.owner.on_task(task.call, info)
  end
end

-- What claude says of its tasks: a subagent or a command started or
-- over, and those left running in the background.
function Session:task(ev)
  if ev.subtype == "background_tasks_changed" then
    self.running = {}
    for _, t in ipairs(type(ev.tasks) == "table" and ev.tasks or {}) do
      table.insert(self.running, t.task_id)
    end
    -- One started as the turn was being stopped.
    if self.turn and self.turn.cancelled then
      self:stop_tasks()
    end
    require("relay.session").changed()
  elseif ev.subtype == "task_started" and ev.task_id and type(ev.tool_use_id) == "string" then
    local owner = self.owners[ev.tool_use_id] or self.turn
    if not owner then
      return
    end
    self.owners[ev.tool_use_id] = owner
    self.tasks[ev.task_id] = {
      call = ev.tool_use_id,
      description = type(ev.description) == "string" and ev.description or nil,
      background = ev.is_backgrounded == true,
      -- Started by a subagent, which it reports to.
      nested = ev.owned_by_subagent == true or (tonumber(ev.spawn_depth) or 1) > 1,
      owner = owner,
      asks = {
        asking = {},
        edits = owner.edits,
        on_held = function(yes)
          if owner.on_held then
            owner.on_held(yes)
          end
        end,
      },
    }
  elseif ev.subtype == "task_notification" and self.tasks[ev.task_id] then
    local task = self.tasks[ev.task_id]
    if task.background and not task.nested then
      table.insert(self.finished, task.description)
    end
    local usage = type(ev.usage) == "table" and ev.usage or {}
    self:task_over(ev.task_id, {
      status = ev.status,
      report = ev.status == "completed" and type(ev.summary) == "string" and ev.summary or nil,
      tools = tonumber(usage.tool_uses),
      duration = tonumber(usage.duration_ms),
    })
  end
end

-- The model's reply begun in the main conversation. Claude goes on by
-- itself when a task in the background is over: a message of the
-- user's is echoed before its reply, so a reply to none is a turn of
-- claude's own, which `on_wake(finished, early, told)` gives callbacks for,
-- `finished` what the tasks over since were for. `early`: a message was
-- sent as it began, whose turn waits for this one.
-- So it does when another conversation has sent it a message, `told`
-- (`{ from, text }` each, see `Session:event`).
function Session:reply_begun()
  local turn = self.turn
  local moved = self.tasked or #self.told > 0
  if turn and (turn.own or turn.taken or turn.cancelled or not moved) then
    self.finished = {}
    return
  end
  if not self.on_wake or self.dropped then
    return
  end
  local finished = self.finished
  self.finished = {}
  local told = self.told
  self.told = {}
  self.waiting, self.turn = turn, nil
  self:begin(self.on_wake(finished, turn ~= nil, told)).own = true
end

-- The message another claude session sent (its `SendMessage`) where `ev`
-- is one taken in, `{ from, text }`: `from` the name of that session.
local function from_peer(ev)
  if ev.type ~= "user" or type(ev.origin) ~= "table" or ev.origin.kind ~= "peer" then
    return nil
  end
  local said = require("relay.image").text_of((ev.message or {}).content) or ""
  local function plain(s)
    return (s:gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&quot;", '"'):gsub("&amp;", "&"))
  end
  local tag, text = said:match("<cross%-session%-message([^>]*)>(.-)</cross%-session%-message>")
  local name = tag and tag:match('from%-name="([^"]*)"')
  return {
    from = name and name ~= "" and plain(name) or "another session",
    text = vim.trim(plain(text or said)),
  }
end

-- How much of the model's context the conversation fills, from a
-- turn's `result`: the last request's tokens over the window.
function Session:context(ev)
  local usage = type(ev.usage) == "table" and ev.usage or {}
  local iterations = type(usage.iterations) == "table" and usage.iterations or {}
  local last = iterations[#iterations] or usage
  local used = 0
  for _, k in ipairs({
    "input_tokens",
    "cache_read_input_tokens",
    "cache_creation_input_tokens",
    "output_tokens",
  }) do
    used = used + (tonumber(last[k]) or 0)
  end
  local size
  for name, m in pairs(type(ev.modelUsage) == "table" and ev.modelUsage or {}) do
    if type(m) == "table" and tonumber(m.contextWindow) then
      if not size or name == self.info.model then
        size = tonumber(m.contextWindow)
      end
    end
  end
  if size and used > 0 then
    self.info.context = { used = used, size = size }
  end
end

--- `question` answered aside (claude's own `/btw`): from the
--- conversation as it stands, a turn running or not, and with no part
--- in either. `history` is `{ question, answer }` for each asked aside
--- before. `on_done(err, text)` once, unless stopped with the function
--- returned.
function Session:side(question, history, on_done)
  self.requests = self.requests + 1
  local id = "relay-" .. self.requests
  self.sides[id] = on_done
  self:write({
    type = "control_request",
    request_id = id,
    request = {
      subtype = "side_question",
      question = question,
      history = #history > 0 and vim.tbl_map(function(h)
        return { question = h.question, response = h.answer }
      end, history) or nil,
    },
  })
  return function()
    if self.sides[id] then
      self.sides[id] = nil
      self:write({ type = "control_cancel_request", request_id = id })
    end
  end
end

-- What claude answers a control request of relay's with: only a side
-- question's is waited for.
function Session:responded(r)
  local on_done = self.sides[r.request_id]
  if not on_done then
    return
  end
  self.sides[r.request_id] = nil
  local said = type(r.response) == "table" and r.response.response
  if r.subtype == "success" and type(said) == "string" then
    on_done(nil, said)
  else
    on_done(type(r.error) == "string" and r.error or "no answer")
  end
end

-- One event off stdout, while a turn is running.
function Session:event(ev)
  if ev.type == "control_response" then
    return self:responded(type(ev.response) == "table" and ev.response or {})
  end
  -- A message sent mid-turn that the turn ended without: claude answers
  -- it as a turn of its own, whose events wait for relay to give it
  -- one (`send` with `written`).
  if not self.turn and self.carry then
    table.insert(self.carry, ev)
    return
  end
  -- Taken into the turn running, or what claude goes on by itself with.
  local peer = from_peer(ev)
  if peer then
    local running = self.turn
    if not (running and (running.own or running.taken)) then
      table.insert(self.told, peer)
    elseif running.on_told then
      running.on_told(peer)
    end
    return
  end
  -- The call of the subagent it comes from; nil for claude itself.
  local parent = type(ev.parent_tool_use_id) == "string" and ev.parent_tool_use_id or nil
  if ev.type == "stream_event" and not parent and (ev.event or {}).type == "message_start" then
    self:reply_begun()
  end
  if ev.type == "control_request" and type(ev.request) == "table" then
    if ev.request.subtype == "can_use_tool" then
      self:can_use_tool(ev.request_id, ev.request)
    end
    return
  end
  -- What it is, again with every turn: its model and its commands, and
  -- the MCP servers it is configured with -- one that did not connect
  -- said once.
  if ev.type == "system" and ev.subtype == "init" then
    -- Up, its MCP servers connected: what it was sent is with the
    -- model now.
    self.inited = true
    self:phase("sent")
    self.info.model = ev.model or self.info.model
    self.info.session_id = ev.session_id or self.info.session_id
    -- Whether its commands are sandboxed (`relay.sandbox`), as claude
    -- has it: on in the settings, it may not be able to.
    if type(ev.sandbox_enabled) == "boolean" then
      self.info.sandbox = ev.sandbox_enabled
    end
    self.warned = self.warned or {}
    for _, server in ipairs(type(ev.mcp_servers) == "table" and ev.mcp_servers or {}) do
      if
        type(server) == "table"
        and server.status
        and server.status ~= "connected"
        and server.status ~= "pending"
        and not self.warned[server.name]
      then
        self.warned[server.name] = true
        require("common.notify")
          .new("relay")
          .warn(("MCP server %s: %s"):format(tostring(server.name), server.status))
      end
    end
    if type(ev.slash_commands) == "table" then
      -- Not claude's own internals (`__remote-workflow`), which it
      -- lists with the rest.
      local commands = vim.tbl_filter(function(name)
        return type(name) == "string" and not name:find("^__")
      end, ev.slash_commands)
      self.info.commands = commands
      require("relay.session").saw_commands(commands)
    end
    require("relay.session").changed()
  end
  -- Its context summarised (`/compact`, or on its own when full): what
  -- it was sent is no longer all there, which `relay.thread` reads.
  if ev.type == "system" and ev.subtype == "compact_boundary" then
    self.info.compacted = (self.info.compacted or 0) + 1
  end
  if ev.type == "system" then
    self:task(ev)
  end
  local blocks = type(ev.message) == "table" and ev.message.content
  for _, c in ipairs(type(blocks) == "table" and blocks or {}) do
    if type(c) == "table" and c.type == "tool_use" and c.id then
      -- Those of one message are all decided on by the mode it was
      -- begun in, the ones written after a switch too.
      local id, by = ev.message.id, parent or ""
      local begun = self.messages[by]
      if not (begun and id and begun.id == id) then
        begun = { id = id, mode = self.info.mode }
        self.messages[by] = begun
      end
      self.called[c.id] = begun.mode
    elseif type(c) == "table" and c.type == "tool_result" and c.tool_use_id then
      self.called[c.tool_use_id] = nil
    end
  end
  -- A subagent's calls are told to the turn that started it, over or
  -- not.
  local turn = parent and self.owners[parent] or self.turn
  if not turn then
    if ev.type == "result" then
      self.dropped = nil
    end
    return
  end
  if ev.type == "stream_event" then
    if parent then
      return
    end
    local e = ev.event or {}
    local delta = e.delta or {}
    -- The model's reply begun: no longer waiting on the request.
    if e.type == "message_start" then
      self:phase("replying")
    end
    if e.type == "content_block_delta" and delta.type == "text_delta" and delta.text then
      table.insert(turn.chunks, delta.text)
      if turn.on_text then
        turn.on_text(delta.text)
      end
    elseif
      e.type == "content_block_delta"
      and delta.type == "thinking_delta"
      and delta.thinking
    then
      if turn.on_thinking then
        turn.on_thinking(delta.thinking)
      end
    end
  elseif ev.type == "assistant" then
    -- A tool it calls, whole: the partial events carry no input yet.
    for _, c in ipairs((ev.message or {}).content or {}) do
      if type(c) == "table" and c.type == "tool_use" then
        local call = { id = c.id, name = c.name, input = c.input or {}, parent = parent }
        if c.name == "Agent" or c.name == "Task" then
          self.owners[c.id] = turn
          self.tasked = true
        elseif type(c.input) == "table" and c.input.run_in_background then
          self.tasked = true
        end
        -- Its plan, as a checklist rather than tool calls; a
        -- subagent's own is not it.
        if not parent and self.plan:tool(call) then
          if turn.on_plan then
            turn.on_plan(self.plan:entries())
          end
        elseif turn.on_tool then
          turn.on_tool(call)
        end
      end
    end
  elseif ev.type == "user" then
    local said = type((ev.message or {}).content) == "string" and ev.message.content
    -- A message claude has taken in (`--replay-user-messages`): one
    -- sent mid-turn, taken into this turn, at its next step.
    if ev.isReplay then
      local steer = self.steers[1]
      local replayed = require("relay.image").text_of((ev.message or {}).content)
      if replayed and steer and steer.text == replayed then
        table.remove(self.steers, 1)
        steer.on_taken()
      elseif self.waiting then
        -- The message sent as claude went on by itself, taken in: what
        -- comes now is the answer to it.
        self:finish(nil, table.concat(turn.chunks))
        self.turn.taken = true
      else
        turn.taken = true
      end
      return
    end
    -- What a slash command said (`/compact`, `/model`), as the answer.
    if said then
      local out = said:match("<local%-command%-stdout>(.-)</local%-command%-stdout>")
      if out and vim.trim(out) ~= "" then
        table.insert(turn.chunks, vim.trim(out))
        if turn.on_text then
          turn.on_text(vim.trim(out))
        end
      end
      return
    end
    -- What the tool gave back, as text, with claude's own account of it
    -- (`tool_use_result`: lines read, files matched) when there is one.
    for _, c in ipairs((ev.message or {}).content or {}) do
      if type(c) == "table" and c.type == "tool_result" then
        local content = c.content
        if type(content) == "table" then
          local parts = {}
          for _, part in ipairs(content) do
            if type(part) == "table" and part.text then
              table.insert(parts, part.text)
            end
          end
          content = table.concat(parts, "\n")
        end
        content = type(content) == "string" and content or ""
        local meta = type(ev.tool_use_result) == "table" and ev.tool_use_result or {}
        -- A subagent that goes on in the background: what its call
        -- gives back only says so.
        for _, task in pairs(self.tasks) do
          if task.call == c.tool_use_id and self.owners[task.call] and not c.is_error then
            task.background = true
            if turn.on_task then
              turn.on_task(task.call, { status = "background" })
            end
          end
        end
        if not self.plan:tool_done(c.tool_use_id, content) and turn.on_tool_done then
          turn.on_tool_done(
            c.tool_use_id,
            { error = c.is_error == true, content = content, meta = meta }
          )
        end
      end
    end
  elseif ev.type == "rate_limit_event" then
    -- The account's quota, which comes with every turn.
    require("relay.usage").claude(ev.rate_limit_info)
  elseif ev.type == "result" then
    self.dropped = nil
    self:context(ev)
    require("relay.session").changed()
    if turn.cancelled then
      return self:finish("cancelled")
    end
    if ev.is_error then
      return self:finish(tostring(ev.result or ev.subtype or "error"))
    end
    -- What streamed, every message of it: with tools there is text
    -- before a call as well as after, and `result` is only the last.
    local streamed = table.concat(turn.chunks)
    local usage = type(ev.usage) == "table" and ev.usage or {}
    self:finish(nil, streamed ~= "" and streamed or (ev.result or ""), {
      duration = tonumber(ev.duration_ms),
      tokens = tonumber(usage.output_tokens),
    })
  end
end

function Session:finish(err, text, meta)
  local turn = self.turn
  if not turn then
    return
  end
  -- One that waited for this one, a turn of claude's own, is next.
  self.turn, self.waiting = self.waiting, nil
  if self.turn then
    require("relay.session").heard(self.turn)
  end
  if turn.timer then
    turn.timer:stop()
    turn.timer:close()
  end
  -- A question still open about a turn that is over is withdrawn.
  for _, withdraw in ipairs(turn.asking) do
    withdraw()
  end
  if #self.steers > 0 then
    self.carry = self.carry or {}
  end
  turn.on_done(err, text, meta)
end

function Session:write(obj)
  if self.handle then
    pcall(self.handle.write, self.handle, vim.json.encode(obj) .. "\n")
  end
end

-- Tells the turn running where it has got to: "starting" (the process
-- not up yet), "sent", "replying". Each once in a row.
function Session:phase(name)
  local turn = self.turn
  if turn and turn.on_phase and turn.phase ~= name then
    turn.phase = name
    turn.on_phase(name)
  end
end

--- `text` sent while a turn runs, for claude to take in at its next
--- step (after a tool) -- `on_taken()` then, its reply going on in
--- this turn -- or to answer once this turn is over, as the next one,
--- which relay then gives a turn with `send(text, { written = true })`.
--- False when no turn is running.
function Session:steer(text, on_taken)
  if not self.turn or not self:alive() then
    return false
  end
  table.insert(self.steers, { text = text, on_taken = on_taken })
  self:write({
    type = "user",
    message = { role = "user", content = require("relay.image").claude_content(text) },
  })
  return true
end

-- `cbs.written`: the message is one `steer` sent, which claude answers
-- now; the events it has already given for it are gone through.
function Session:send(text, cbs)
  if self.turn or not self:alive() then
    return false
  end
  local carry
  if cbs.written then
    table.remove(self.steers, 1)
    carry, self.carry = self.carry or {}, nil
  end
  self:begin(cbs)
  if not carry then
    self:write({
      type = "user",
      message = { role = "user", content = require("relay.image").claude_content(text) },
    })
    return true
  end
  -- Ended with what was carried, another message sent mid-turn after
  -- it: the rest is carried for that one.
  while #carry > 0 do
    self:event(table.remove(carry, 1))
    if not self.turn and self.carry then
      vim.list_extend(self.carry, carry)
      break
    end
  end
  return true
end

-- A turn begun, the one running now, told of to `cbs`.
function Session:begin(cbs)
  self.turn = {
    chunks = {},
    asking = {},
    on_text = cbs.on_text,
    on_thinking = cbs.on_thinking,
    on_told = cbs.on_told,
    on_tool = cbs.on_tool,
    on_tool_done = cbs.on_tool_done,
    on_held = cbs.on_held and function(yes)
      cbs.on_held(yes or self:waits_on_user())
    end,
    on_task = cbs.on_task,
    on_plan = cbs.on_plan,
    on_phase = cbs.on_phase,
    on_done = cbs.on_done,
    edits = cbs.edits,
  }
  self:phase(self.inited and "sent" or "starting")
  -- A turn the agent goes quiet in for `timeout` is stopped like a
  -- cancelled one, and says why.
  local timer = vim.uv.new_timer()
  self.turn.timer = timer
  local turn = self.turn
  turn.expire = vim.schedule_wrap(function()
    if self.turn == turn then
      self:interrupt()
      turn.cancelled = false
      -- What is still to come of it is no turn of claude's own.
      self.dropped = true
      self:finish(("nothing from the agent for %ds: stopped"):format(config.timeout / 1000))
    end
  end)
  timer:start(config.timeout, 0, turn.expire)
  return turn
end

-- A request of relay's to claude, whose answer is not waited for.
function Session:request(request)
  self.requests = self.requests + 1
  self:write({
    type = "control_request",
    request_id = "relay-" .. self.requests,
    request = request,
  })
end

-- Claude's interrupt: the turn ends in an error result and the process
-- stays, with what was said so far. Its subagents are stopped with it,
-- a command left in the background is not.
function Session:interrupt()
  if self.turn then
    self.turn.cancelled = true
  end
  self:request({ subtype = "interrupt" })
end

-- Stops each task in the background, a subagent's own too.
function Session:stop_tasks()
  for _, id in ipairs(self.running) do
    self:request({ subtype = "stop_task", task_id = id })
  end
end

-- All it is doing stopped: the turn, the subagents and what they or
-- claude left running in the background.
function Session:cancel()
  if not self.turn and self:background() == 0 then
    return
  end
  self:interrupt()
  self:stop_tasks()
end

function Session:alive()
  return self.handle ~= nil
end

-- claude's name for each of relay's modes: accepting edits is relay's,
-- claude asking about each so unsaved changes are not written over.
local CLAUDE_MODES =
  { read = "default", ask = "default", acceptEdits = "default", plan = "plan", auto = "auto" }

-- Claude Code clears a conversation on `/clear`, under a new id.
function Session:can_clear()
  return true
end

function Session:modes()
  return require("relay.permission").modes("stream-json")
end

function Session:set_mode(id)
  if not CLAUDE_MODES[id] then
    return false
  end
  self.info.mode = id
  self:request({ subtype = "set_permission_mode", mode = CLAUDE_MODES[id] })
  require("relay.session").changed()
  return true
end

-- The name it goes by among the sessions running, which another one
-- sends it a message by.
function Session:rename(name)
  self:request({ subtype = "rename_session", title = name })
end

function Session:busy()
  return self.turn ~= nil
end

-- The process gone, for `why`: with it the turn, the one waiting for it
-- and the tasks.
function Session:gone(why)
  self.running = {}
  while self.turn do
    self:finish(why)
  end
  for _, id in ipairs(vim.tbl_keys(self.tasks)) do
    self:task_over(id, { status = "stopped" })
  end
  local sides = self.sides
  self.sides = {}
  for _, on_done in pairs(sides) do
    on_done(why)
  end
end

function Session:close()
  local handle = self.handle
  self.handle = nil
  if handle then
    pcall(handle.write, handle, nil)
    pcall(handle.kill, handle, 15)
  end
  self:gone("closed")
end

-- Runs `cmd`, which must speak stream-json both ways; `opts` is
-- `{ mode, agent, model }`, what it starts as.
function M.start(cmd, opts)
  opts = opts or {}
  -- Each message echoed as claude takes it in: how a message sent
  -- mid-turn is known to be in this turn or the next.
  if not vim.tbl_contains(cmd, "--replay-user-messages") then
    cmd = vim.list_extend(vim.list_extend({}, cmd), { "--replay-user-messages" })
  end
  local self = setmetatable({
    plan = require("relay.plan").new(),
    requests = 0,
    -- The messages sent mid-turn (`steer`) not yet taken in, in order.
    steers = {},
    stderr = {},
    granted = {},
    -- The side questions not answered yet, by their request's id.
    sides = {},
    -- The tasks running, by their id, the ids of those in the
    -- background, and what those over since the last turn were for.
    tasks = {},
    running = {},
    finished = {},
    -- What other sessions have sent it since the last turn.
    told = {},
    -- The turn each subagent was started in, by its call's id.
    owners = {},
    -- The mode each call not over yet was made in, by its id, and the
    -- last message with calls in it, `{ id, mode }`, by the subagent's
    -- call it is of ("" for claude's own).
    called = {},
    messages = {},
    info = { agent = opts.agent or "claude", model = opts.model, mode = opts.mode or "read" },
  }, Session)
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
      local ok, ev = pcall(vim.json.decode, line)
      if ok and type(ev) == "table" then
        require("relay.session").heard(self.turn)
        self:event(ev)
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
        self:gone(
          ("%s exited %d%s"):format(cmd[1], res.code, why ~= "" and ": " .. why:sub(1, 300) or "")
        )
      end
    end)
  end)
  return self
end

return M
