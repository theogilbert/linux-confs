-- A question and the replies to it, asked of one agent kept running
-- (`relay.session`) so each reply goes where the answer came from. An
-- agent left idle for `answer.idle` is closed; a reply after that
-- starts a new one and resends the thread to it.
local config = require("relay.config")
local prompt = require("relay.prompt")
local session = require("relay.session")

local M = {}

local Thread = {}
Thread.__index = Thread

-- `ctx` is the code a question is about, nil for a chat; `opts.chat`
-- keeps the agent running however long it is left idle.
function M.new(ctx, opts)
  local th = setmetatable({
    ctx = ctx,
    turns = {},
    -- What was asked and answered, as the answers show it, for
    -- `relay.history`: `{ question, answer, label, file, line, command }`.
    entries = {},
    -- Its sections in the answers, for `/clear` to grey.
    sections = {},
    chat = (opts or {}).chat,
    mode = require("relay.permission").mode(),
  }, Thread)
  require("relay.history").add(th)
  return th
end

-- Whether nvim still holds `b` for a file that is not there, though it
-- is by now (opened to write a new file, or to review one): nvim asks
-- about that one whatever `autoread` and FileChangedShell say. Only
-- `:file` tells.
local function created(b)
  local ok, said = pcall(vim.api.nvim_buf_call, b, function()
    return vim.api.nvim_exec2("file", { output = true }).output
  end)
  return ok and (said:match('.*"(.*)$') or ""):find(vim.fn.gettext("[New]"), 1, true) ~= nil
end

-- Whether the file `name` holds what `b` does, saved or not.
local function same_text(b, name)
  local ok, lines = pcall(vim.fn.readfile, name)
  return ok
    and vim.deep_equal(
      vim.tbl_map(function(l)
        return (l:gsub("\r$", ""))
      end, lines),
      vim.api.nvim_buf_get_lines(b, 0, -1, false)
    )
end

--- Reads again, without asking, each buffer whose file an agent may
--- have changed: those with no changes of their own, or whose changes
--- are what the file now says (the rest are asked about before an
--- edit, `relay.permission`).
function M.refresh()
  -- Rather than `autoread`, which a buffer can have its own value of.
  local reload = vim.api.nvim_create_autocmd("FileChangedShell", {
    nested = true,
    callback = function()
      vim.v.fcs_choice = vim.v.fcs_reason ~= "deleted" and "reload" or ""
    end,
  })
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    local name = vim.api.nvim_buf_is_loaded(b)
        and vim.bo[b].buftype == ""
        and vim.api.nvim_buf_get_name(b)
      or ""
    local st = name ~= "" and vim.uv.fs_stat(name)
    if st and st.type == "file" and (not vim.bo[b].modified or same_text(b, name)) then
      if created(b) then
        pcall(vim.api.nvim_buf_call, b, function()
          vim.cmd("silent! edit!")
        end)
      else
        pcall(vim.cmd, "silent! checktime " .. b)
      end
    end
  end
  vim.api.nvim_del_autocmd(reload)
end

-- What a new agent is told of an exchange, when the thread is resent
-- to one: nothing of a slash command, or of a message that failed;
-- an answer the user stopped, as far as it went.
-- What a queued message's section waits with: for a plain one, the
-- key that sends it now (`Thread:send_now`).
local function queued_line(plain)
  local key = config.keys.steer
  if plain and key and key ~= "" then
    return ("queued, sent once the answer is done · %s sends it now"):format(
      require("common.bar").pretty(key)
    )
  end
  return "queued, sent once the answer is done"
end

local function turn_of(e, question)
  if e.command or (e.error and e.error ~= "cancelled") then
    return nil
  end
  local answer = e.answer or ""
  if e.error then
    answer = vim.trim(answer .. "\n\n(The user stopped this answer here.)")
  end
  return { question = question, answer = answer }
end

-- A thread saved by `relay.history`, with no agent: the next message
-- resends it to a new one.
function M.load(t)
  local th = setmetatable({
    ctx = t.ctx,
    turns = {},
    entries = t.entries,
    sections = {},
    session_id = t.session_id,
    fork_of = t.fork_of,
    forked = t.forked,
    from = t.from,
    chat = t.chat,
    mode = t.mode or require("relay.permission").mode(),
    -- From before nvim restarted: picked up only when the user says so.
    restored = true,
  }, Thread)
  for _, e in ipairs(t.entries) do
    local turn = turn_of(e, e.sent or e.question)
    if turn then
      table.insert(th.turns, turn)
    end
  end
  return th
end

-- A copy of `th` to go on with apart from it: what was said in it, no
-- agent. Its first message picks the agent's conversation up as a fork
-- of it (`fork_of`) where the agent can, and resends it otherwise.
function M.fork(th)
  local copy = setmetatable({
    ctx = th.ctx,
    turns = vim.deepcopy(th.turns),
    entries = vim.deepcopy(th.entries),
    sections = {},
    fork_of = th.session_id,
    forked = true,
    -- The name of the one it was, until its agent is told.
    from = th:name(),
    chat = th.chat,
    mode = th.mode,
  }, Thread)
  require("relay.history").add(copy)
  require("relay.history").save()
  return copy
end

-- What it is called: its title, or else what was asked first; `⑂`
-- before a fork's. Nil with nothing said in it.
function Thread:name()
  local id = self.session_id or self.fork_of
  local name = self.title or id and require("relay.title").get(id)
  if not name then
    local first = self.sections[1]
    local asked = first and first.question or self.entries[1] and self.entries[1].question
    name = asked and vim.trim((asked:gsub("%s+", " "))) or ""
  end
  return name ~= "" and (self.forked and "⑂ " or "") .. name or nil
end

-- Has its agent go by the conversation's name, where it can: the one
-- other agents see it by, and send it messages by.
function Thread:rename()
  local agent, name = self.agent, self:name()
  if not (name and self:alive() and agent.rename) then
    return
  end
  name = vim.fn.strcharpart(name, 0, 80)
  local id = agent.info.session_id
  if agent.named ~= name then
    agent.named = name
    agent:rename(name)
  end
  if id then
    require("relay.title").told(id, name)
  end
end

function Thread:alive()
  return self.agent ~= nil and self.agent:alive()
end

-- The modes it can be put in: its agent's, or what one would have.
function Thread:modes()
  return self:alive() and self.agent:modes() or session.modes()
end

-- Puts the thread in mode `id`: its agent now if it has one running,
-- the next one otherwise; the agent is told with the next message.
function Thread:set_mode(id)
  if self:alive() then
    self.agent:set_mode(id)
  end
  if not id:find("^agent:") then
    self.mode = id
    self.switched = #self.turns > 0 and id or nil
  end
  session.changed()
end

-- What the status line says of it: its agent's account, or what it
-- will be.
function Thread:info()
  if self:alive() then
    return self.agent.info
  end
  local backend = config.backends[require("relay.backend").current()] or {}
  return { agent = require("relay.backend").current(), model = backend.model, mode = self.mode }
end

function Thread:busy()
  return self.agent ~= nil and self.agent:busy()
end

-- How many subagents and commands its agent runs in the background.
function Thread:tasks()
  local agent = self.agent
  return agent and agent.background and agent:background() or 0
end

-- Whether it runs any.
function Thread:background()
  return self:tasks() > 0
end

-- Whether the next message goes to a new agent with the thread resent.
function Thread:resuming()
  return #self.turns > 0 and not (self.agent and self.agent:alive())
end

-- Whether its conversation can be picked up by its id: not one the
-- agent has already failed to pick up.
function Thread:resumable()
  local id = self.session_id or self.fork_of
  if id == nil or id == self.unresumable then
    return false
  end
  if self.session_id then
    return session.can_resume(id)
  end
  return session.can_fork(id)
end

-- The id the next agent picks the conversation up by, and whether as a
-- fork of it; nil where it is resent instead or has an agent.
function Thread:pickup()
  if self:alive() or not self:resumable() then
    return nil
  end
  return self.session_id or self.fork_of, self.session_id == nil
end

-- Whether the next message picks the conversation up by its id.
function Thread:resumes()
  return self:pickup() ~= nil
end

function Thread:idle()
  if self.chat then
    return
  end
  if self.timer then
    self.timer:stop()
  else
    self.timer = vim.uv.new_timer()
  end
  self.timer:start(
    config.answer.idle,
    0,
    vim.schedule_wrap(function()
      if self:background() then
        return self:idle()
      end
      if self.agent and not self.agent:busy() then
        self.agent:close()
      end
    end)
  )
end

-- Its next agent started, as `session.open` does with `opts`: what it
-- goes on with by itself is shown in the conversation too.
function Thread:open(opts)
  local agent, err = session.open(self.mode, opts)
  if agent then
    agent.on_wake = function(finished, early, told)
      return self:wake(finished, early, told)
    end
  end
  return agent, err
end

-- Asks `question` (the first, or a reply) and streams the answer into
-- `section`, with `attach` (code sent along) after it in what the agent
-- reads. Returns false and why when it cannot.
-- `/clear`: sent to the agent where it clears on it (claude runs its
-- hooks and starts a new conversation), the agent closed otherwise.
-- Either way relay forgets what was said, so nothing of it is resent
-- to a next agent or kept for the next session; what the answers show
-- of it is greyed.
function Thread:clear(section)
  if self:busy() then
    return false, "still answering the last message"
  end
  table.insert(self.sections, section)
  -- An agent that opens a new conversation itself (ACP).
  if self:alive() and self.agent.clear then
    self.agent:clear(function(err)
      if err then
        section.fail(err)
      else
        self:forget(section)
      end
      self:idle()
    end)
    self.last = section
    return true
  end
  if self:alive() and self.agent.can_clear and self.agent:can_clear() then
    self.agent:send("/clear", {
      on_done = function(err)
        if err then
          section.fail(err)
        else
          self:forget(section)
        end
        self:idle()
      end,
    })
    self.last = section
    return true
  end
  if self.agent then
    self.agent:close()
    self.agent = nil
  end
  self:forget(section)
  return true
end

-- What a `/clear` leaves: nothing said, not even the code the first
-- question was about, a new conversation's id, and in the answers only
-- the `/clear` itself.
function Thread:forget(section)
  self.turns, self.entries, self.switched, self.seen = {}, {}, nil, nil
  self.ctx = nil
  self.session_id = self:alive() and self.agent.info.session_id or nil
  self.fork_of = nil
  self.from = nil
  require("relay.history").save()
  for _, s in ipairs(self.sections) do
    if s ~= section and s.remove then
      s.remove()
    end
  end
  section.done("conversation cleared", { quiet = true })
  self.sections = { section }
  self.last = section
  return true
end

-- Whether `/model` is relay's to answer: an agent that cannot run its
-- own picker without a terminal (an ACP agent's), but lists its models.
function Thread:can_pick_model()
  if self:alive() then
    return self.agent.set_model ~= nil
  end
  local spec = session.spec()
  return spec ~= nil and spec.kind == "acp"
end

-- `/model`: the agent's models in `vim.ui.select`, or `name` (an id or
-- a name) switched to straight away.
-- Whether its agent, running, lists slash command `name`.
function Thread:lists(name)
  return self:alive() and vim.tbl_contains(self.agent.info.commands or {}, name)
end

--- A side question (`/btw`), answered from the conversation so far and
--- kept out of it: never sent again, nor saved. By the agent, where it
--- is running and can (claude), else by a one-off request without tools
--- (`relay.backend`). Asked while an answer is still coming, too.
--- `before` is `{ question, answer }` for each asked aside before.
--- `on_done(err, text)` once, unless stopped with the function returned.
function Thread:aside(question, before, on_done)
  local stop
  local function one_off()
    local turns = vim.list_extend(vim.list_extend({}, self.turns), before)
    stop =
      require("relay.backend").run(prompt.btw(self.ctx, turns, question), on_done, { quiet = true })
  end
  local agent = self.agent
  if self:alive() and agent.side then
    stop = agent:side(question, before, function(err, text)
      -- A claude too old for it, or that cannot now.
      if err and agent:alive() then
        return one_off()
      end
      on_done(err, text)
    end)
  else
    one_off()
  end
  return function()
    if stop then
      stop()
    end
  end
end

function Thread:model(name, section)
  if self:busy() then
    return false, "still answering the last message"
  end
  table.insert(self.sections, section)
  self.last = section
  local function finish(err, said)
    if err then
      section.fail(err)
    else
      section.done(said, { quiet = true })
    end
    self:idle()
  end
  local function pick()
    local models = self.agent:models()
    if #models == 0 then
      return finish(self.agent.info.agent .. " lists no models")
    end
    local function set(m)
      self.agent:set_model(m.id, function(err)
        finish(err, "model: " .. m.name)
      end)
    end
    if name ~= "" then
      for _, m in ipairs(models) do
        if m.id == name or m.name:lower() == name:lower() then
          return set(m)
        end
      end
      return finish("no model " .. name)
    end
    vim.ui.select(models, {
      prompt = "model",
      format_item = function(m)
        return m.usage and ("%s (%s)"):format(m.name, m.usage) or m.name
      end,
    }, function(m)
      if m then
        set(m)
      else
        finish(nil, "model unchanged")
      end
    end)
  end
  if self:alive() then
    pick()
    return true
  end
  local resume, fork = self:pickup()
  local agent, err = self:open({ resume = resume, fork = fork })
  if not agent then
    return false, err
  end
  self.agent = agent
  agent:on_ready(function(err2)
    if err2 then
      return finish(err2)
    end
    pick()
  end)
  return true
end

-- What it has been sent of each file (`relay.known`), forgotten where
-- the agent may have lost it: compacted, cleared, a message that
-- failed and is not resent to a next agent.
function Thread:knows()
  local agent = self.agent
  local n = agent and agent.info.compacted or 0
  if agent ~= self.known_agent then
    self.known_agent, self.known_compacted = agent, n
  elseif n ~= self.known_compacted then
    self.known_compacted, self.seen = n, nil
  end
  self.seen = self.seen or {}
  return self.seen
end

--- What goes along with a question about `ctx`: its code, or where the
--- conversation has it already, a reference to it and what changed.
function Thread:about(ctx)
  local known = self:known(ctx)
  if not known then
    return prompt.about_later(ctx)
  end
  if known.full then
    return prompt.about_again(ctx, known.diff)
  end
  return prompt.about_known(ctx, known)
end

--- What it has of the code of `ctx` (`relay.known.next`), recorded as
--- sent; nil where it is not kept (`context.once` off).
function Thread:known(ctx)
  if config.context.once then
    return require("relay.known").next(self:knows(), ctx)
  end
end

--- Records that the code of `ctx` was sent as it is.
function Thread:saw(ctx)
  if config.context.once and ctx.buf and vim.api.nvim_buf_is_valid(ctx.buf) then
    require("relay.known").saw(self:knows(), ctx)
  end
end

-- A message another conversation sent, `{ from, text }`, as the answers
-- show it: how long it is by its first line, the only one in sight
-- until it is unfolded.
local function incoming(m)
  local first, rest = m.text:match("^([^\n]*)\n(.*)$")
  if not first then
    return ("✉ %s: %s"):format(m.from, m.text)
  end
  local n = select(2, rest:gsub("\n", "")) + 2
  return ("✉ %s: %s · %d lines\n%s"):format(m.from, first, n, rest)
end

-- What a turn's agent reports, written into `section`. `state` is the
-- turn's: `tooled` once a tool ran, `entry` what the history keeps of it
-- once it is over, which a subagent of its may still add to.
function Thread:writes(section, state)
  return {
    on_text = section.stream,
    on_thinking = section.think,
    on_plan = section.plan,
    on_warning = section.warn,
    on_told = function(message)
      section.steered(incoming(message), true)
    end,
    on_tool = function(call)
      state.tooled = true
      section.tool(call)
    end,
    on_held = function(yes)
      self.held = yes
      section.held(yes)
      session.changed()
      if yes then
        require("relay.bell").ring("held")
      end
    end,
    on_tool_done = function(id, result)
      section.tool_done(id, result)
      -- A file it may have written is read again where it is open:
      -- in read-only mode too, an agent having ways round it.
      M.refresh()
    end,
    on_task = function(id, info)
      section.task(id, info)
      if state.entry and info.status ~= "background" then
        state.entry.items = section.kept()
        require("relay.history").save()
      end
    end,
  }
end

-- A turn over: what it waited on the user for is, but for what a
-- subagent in the background still asks.
function Thread:over(state)
  self.held = self.agent ~= nil and self.agent.waits_on_user ~= nil and self.agent:waits_on_user()
    or nil
  -- Stopped in the middle of a tool, or by one left running: what it
  -- wrote is read too.
  if state.tooled then
    M.refresh()
  end
  -- No longer working, in the answers' header.
  session.changed()
end

-- The end of a turn shown in its section, with the files changed since
-- `snap` where a tool ran.
function Thread:show(section, state, snap, err, text, meta)
  if err then
    section.fail(err)
  else
    section.done(text, meta)
  end
  if err ~= "cancelled" then
    require("relay.bell").ring("done")
  end
  local changes = require("relay.changes")
  local changed = snap and state.tooled and changes.finish(snap)
  if changed then
    section.changes(changed)
  end
  -- What is left in the background goes on writing: told of by the turn
  -- the agent reports it in.
  self.left = self:background() and config.answer.changes and changes.start() or nil
end

-- Kept of a turn that is over, for the history and to resend: `entry`
-- (`{ question, sent, command, own }`) with what `section` shows added,
-- `question` what the agent was sent. Returns it.
function Thread:keep(section, err, text, question, entry)
  entry = vim.tbl_extend("force", entry, {
    -- The pastes collapsed in `question`, to show again.
    pasted = section.pasted,
    answer = section.raw or (not err and text) or "",
    items = section.kept(),
    error = err,
    label = section.label,
    file = section.file,
    line = section.line,
    -- When it was answered: how long ago the conversation was
    -- last used, in the list of them.
    at = os.time(),
  })
  -- What was said while it answered, in the turn as resent.
  local resent = question
  for _, item in ipairs(entry.items) do
    if item.kind == "steer" then
      resent = resent .. "\n\n(Said while you were answering:) " .. item.text
    end
  end
  local turn = turn_of(entry, resent)
  if turn then
    table.insert(self.turns, turn)
  end
  table.insert(self.entries, entry)
  require("relay.history").save()
  return entry
end

-- A turn the agent begins by itself, what it left running in the
-- background being over: a section of its own, under what `finished`
-- was for, and not brought into sight. Or another conversation having
-- sent it messages, `told`, which are what it is under then. `early`: before the answer to
-- the last message, sent as it began. Returns its callbacks.
function Thread:wake(finished, early, told)
  local n = #self.sections - (early and 1 or 0)
  local before = self.sections[n]
  local what = #finished > 0 and table.concat(finished, ", ") or "background work"
  local question = "⚙ " .. what:gsub("%s+", " ")
  local sent = ("(Your background work is over: %s)"):format(what)
  if told and #told > 0 then
    local shown, resent = {}, {}
    for _, m in ipairs(told) do
      table.insert(shown, incoming(m))
      table.insert(
        resent,
        ("(A message from another conversation, %s:)\n%s"):format(m.from, m.text)
      )
    end
    if #finished > 0 then
      table.insert(shown, 1, question)
      table.insert(resent, 1, sent)
    end
    question, sent = table.concat(shown, "\n"), table.concat(resent, "\n\n")
  end
  local section = require("relay.answer").start(question, {
    thread = self,
    after = before,
    own = true,
    tab = before and before.tab or vim.api.nvim_get_current_tabpage(),
    waiting = ("%s is replying"):format(require("relay.backend").label()),
  })
  table.insert(self.sections, n + 1, section)
  if self.last == before then
    self.last = section
  end
  if self.timer then
    self.timer:stop()
  end
  -- Since the turn that left it running: a subagent's edits, made
  -- between the two, are this one's to tell.
  local snap = self.left or config.answer.changes and require("relay.changes").start() or nil
  local state = { tooled = self.left ~= nil }
  session.changed()
  local cbs = self:writes(section, state)
  cbs.on_done = function(err, text, meta)
    self:over(state)
    -- Nothing said before the message sent meanwhile was taken in.
    if not err and vim.trim(text or "") == "" and #section.kept() == 0 then
      section.remove()
      self.sections = vim.tbl_filter(function(s)
        return s ~= section
      end, self.sections)
      if self.last == section then
        self.last = self.sections[#self.sections]
      end
    else
      self:show(section, state, snap, err, text, meta)
      state.entry = self:keep(section, err, text, sent, {
        question = question,
        sent = sent,
        own = true,
      })
    end
    self:idle()
    vim.schedule(function()
      self:send_queued()
    end)
  end
  return cbs
end

-- `display` is the question as the answers show it, where that is not
-- what is sent (a long paste collapsed). `opts.edits`: a turn
-- `:RelayEdit` asked for, its edits reviewed whatever the mode.
function Thread:ask(question, section, attach, display, opts)
  -- Spoken to again: the conversation going, whatever it was.
  self.restored = nil
  if vim.trim(question) == "/clear" then
    return self:clear(section)
  end
  local model = question:match("^%s*/model%s*(.-)%s*$")
  if model and self:can_pick_model() then
    return self:model(model, section)
  end
  -- Typed while the agent waits on the user to allow a tool or an
  -- edit: the answer to it, a refusal with the message as why, which
  -- the agent reads in the turn and goes on from (an ACP agent told
  -- with the prompt that follows the refusal).
  local plain = not question:match("^/%S")
    and not (attach and attach ~= "")
    and not (opts and opts.edits and not opts.now)
  if
    plain
    and not (opts and opts.comment)
    and self.held
    and self:busy()
    and require("relay.permission").refuse(self.agent, question)
  then
    -- Quoted in the answer going on, where the agent takes it in, as a
    -- message sent now is: under it, the answer it goes on with rather
    -- than a section left at the end, above which that answer goes on.
    local running = self.sections[#self.sections]
    if running and running.steered and running.live and running.live() then
      section.remove()
      running.steered(display or question)
      return true
    end
    table.insert(self.sections, section)
    section.done("sent to the agent with the refusal", { quiet = true })
    self.last = section
    return true
  end
  -- Sent now while it is still answering (`opts.now`): taken in by
  -- the turn running, where the agent can.
  if self:busy() and opts and opts.now then
    return self:steer(question, section, attach, display, opts, plain)
  end
  -- Typed while it is still answering: sent once the answer is done.
  if self:busy() then
    self.queued = self.queued or {}
    table.insert(self.queued, { question, section, attach, display, opts })
    section.wait(queued_line(plain))
    self.last = section
    return true
  end
  table.insert(self.sections, section)
  local asked = question
  -- A slash command goes to the agent as it was typed.
  local command = question:match("^/%S") ~= nil
  local shown = display or question
  -- What a question is about goes first (`opts.about`), anything else
  -- sent along after the message.
  if attach and attach ~= "" and not command then
    question = opts and opts.about and prompt.asked_about(question, attach)
      or question .. "\n\n" .. attach
  end
  -- Picked up by its id where the agent can, rather than resent: the
  -- agent has what was said, tools and all.
  local resume, fork = self:pickup()
  local message
  local tools = session.tools_named()
  if command then
    message = question
  elseif resume or self:alive() then
    message = self.switched and (prompt.switched(self.mode, tools) .. "\n\n" .. question)
      or question
  elseif #self.turns == 0 then
    message = self.ctx and prompt.ask(self.ctx, question, tools, self.mode)
      or prompt.chat(question, tools, self.mode)
    if self.ctx then
      self:saw(self.ctx)
    end
  else
    message = prompt.resume(self.ctx, self.turns, question, tools, self.mode)
  end
  self.switched = nil
  -- A fork has all that was said as its own: which of the two it is, it
  -- can only be told.
  local from = not command and self.from or nil
  if from then
    message = prompt.forked(from, self:name()) .. "\n\n" .. message
  end
  -- How wide the answers are read: with the first message, and again
  -- once the pane has been resized.
  if not command then
    local width = require("relay.answer").pane_width()
    if not (resume or self:alive()) then
      message = message .. "\n\n" .. prompt.width(width)
    elseif width ~= self.width then
      message = prompt.width(width, self.width ~= nil) .. "\n\n" .. message
    end
    self.width = width
  end
  -- Whether the agent failed to pick the conversation up: an ACP one
  -- is only asked once started.
  local unresumed
  if not self:alive() then
    local agent, err = self:open({ resume = resume, fork = fork })
    if not agent then
      self.seen = nil
      return false, err
    end
    self.agent = agent
    self:rename()
    if resume and agent.on_ready then
      agent:on_ready(function(err2)
        unresumed = err2 ~= nil
      end)
    end
  end
  if from then
    self.from = nil
  end
  -- The project as it was before the turn, to show what it changed
  -- once it is done; looked at again only where a tool ran.
  local snap = not command and config.answer.changes and require("relay.changes").start() or nil
  local state = {}
  -- What the waiting line says at each step the agent reports.
  local who = require("relay.backend").label()
  local phases = {
    starting = (resume or fork) and ("starting %s to resume the conversation"):format(who)
      or #self.turns > 0 and ("starting %s, the thread resent to it"):format(who)
      or ("starting %s"):format(who),
    opening = (resume or fork) and ("%s is loading the conversation"):format(who)
      or ("%s is opening a conversation"):format(who),
    sent = ("waiting for %s"):format(who),
    replying = ("%s is replying"):format(who),
  }
  local cbs = self:writes(section, state)
  cbs = vim.tbl_extend("force", cbs, {
    edits = (opts or {}).edits,
    written = (opts or {}).written,
    on_phase = function(phase)
      if phases[phase] then
        section.phase(phases[phase])
      end
    end,
    on_done = function(err, text, meta)
      self:over(state)
      if err and err ~= "cancelled" then
        self.from = from
      end
      -- Not picked up: asked again, the conversation resent instead.
      if err and unresumed then
        self.unresumable = resume
        self.agent:close()
        self.agent = nil
        table.remove(self.sections)
        local ok, err2 = self:ask(asked, section, attach, display, opts)
        if not ok then
          section.fail(err2)
        end
        return
      end
      local before = self.session_id or self.fork_of
      self.session_id = self.agent and self.agent.info.session_id or self.session_id
      -- Named once: from the first question and its answer, or as it
      -- was before the conversation was resent to a new session.
      local title = require("relay.title")
      -- A name given before there was a session to keep it by.
      if self.title and self.session_id then
        title.set(self.session_id, self.title)
        self.title = nil
      end
      title.carry(before, self.session_id)
      self:rename()
      if not err and not command and #self.entries == 0 then
        local about = section.label and section.label ~= "" and section.label
        title.ask(
          self.session_id,
          (about and ("About " .. about .. ":\n\n") or "") .. question,
          text,
          function()
            self:rename()
            session.changed()
          end
        )
      end
      self:show(section, state, snap, err, text, meta)
      -- What it was sent may be gone: not resent to a next agent when
      -- the message failed, summarised when it was compacted.
      if (err and err ~= "cancelled") or (command and vim.trim(question) == "/compact") then
        self.seen = nil
      end
      state.entry = self:keep(section, err, text, question, {
        question = shown,
        -- What was sent, where the answers show it otherwise: another
        -- text, or code sent along.
        sent = question ~= shown and question or nil,
        command = command or nil,
      })
      self:idle()
      vim.schedule(function()
        self:send_queued()
      end)
    end,
  })
  self.agent:send(message, cbs)
  -- Working, in the answers' header.
  session.changed()
  self.last = section
  return true
end

-- The messages queued, sent now as `keys.steer` sends what is typed:
-- the plain ones, in order, the rest left for the answer's end. How
-- many went.
function Thread:send_now()
  if not self:busy() then
    return 0
  end
  local waiting = {}
  for i = #(self.queued or {}), self:steering() + 1, -1 do
    local q = self.queued[i]
    local o = q[5]
    if not q[1]:match("^/%S") and not (q[3] and q[3] ~= "") and not (o and o.edits) then
      table.insert(waiting, 1, table.remove(self.queued, i))
    end
  end
  for _, q in ipairs(waiting) do
    q[5] = vim.tbl_extend("force", q[5] or {}, { now = true })
    self:steer(q[1], q[2], q[3], q[4], q[5], true)
  end
  return #waiting
end

-- The messages sent now, ahead in the queue of those that wait for
-- the answer: how many there are.
function Thread:steering()
  local n = 0
  for _, q in ipairs(self.queued or {}) do
    if not (q[5] and q[5].now) then
      break
    end
    n = n + 1
  end
  return n
end

--- The section a message sent now (`opts.now`) goes under while it is
--- answering: the answer, or the last message sent now; ahead of those
--- queued.
function Thread:steer_after()
  if not self:busy() then
    return self.last
  end
  local n = self:steering()
  return n > 0 and self.queued[n][2] or self.sections[#self.sections]
end

-- `question` sent while it is answering, not queued for the answer's
-- end. To an agent that can take it in mid-turn (claude), written now:
-- once taken in, shown in the answer and its own section dropped; if
-- the turn ends first, the agent answers it next, in that section. To
-- one that cannot, the answer is stopped and it is sent then. A
-- message that is not plain (a slash command, code sent along) is
-- queued as ever.
function Thread:steer(question, section, attach, display, opts, plain)
  self.queued = self.queued or {}
  local entry = { question, section, attach, display, opts }
  local n = self:steering()
  table.insert(self.queued, n + 1, entry)
  if #self.queued == n + 1 then
    self.last = section
  end
  local running = self.sections[#self.sections]
  local function taken()
    for i, q in ipairs(self.queued or {}) do
      if q == entry then
        table.remove(self.queued, i)
        break
      end
    end
    section.remove()
    if self.last == section then
      local before = self.queued[#self.queued]
      self.last = before and before[2] or running
    end
    running.steered(display or question)
  end
  if not plain then
    opts.now = nil
    table.remove(self.queued, n + 1)
    table.insert(self.queued, entry)
    self.last = section
    section.wait(queued_line(false))
    return true
  end
  local message = question
  if self.switched then
    message = prompt.switched(self.mode, session.tools_named()) .. "\n\n" .. question
    self.switched = nil
  end
  if self.agent.steer and self.agent:steer(message, taken) then
    opts.written = true
    section.wait("sent, taken in at the agent's next step", true)
    return true
  end
  section.wait("sent once the answer stops", true)
  self.agent:cancel()
  return true
end

-- The last message queued, taken back to be typed again: out of the
-- queue and the answers. Its text, or nil where there is none, or it
-- is not a message as typed (an edit, code sent along) and stays.
function Thread:unqueue()
  local q = self.queued and self.queued[#self.queued]
  if not q or (q[3] and q[3] ~= "") or (q[5] and (q[5].edits or q[5].now)) then
    return nil
  end
  table.remove(self.queued)
  q[2].remove()
  local before = self.queued[#self.queued]
  self.last = before and before[2] or self.sections[#self.sections]
  return q[1]
end

-- The next message typed while it was answering, now sent.
function Thread:send_queued()
  -- One sent as the agent went on by itself is still to be answered.
  if self:busy() then
    return
  end
  local q = table.remove(self.queued or {}, 1)
  if not q then
    return
  end
  q[2].wait(nil)
  local ok, err = self:ask(q[1], q[2], q[3], q[4], q[5])
  if not ok then
    q[2].fail(err)
  end
end

return M
