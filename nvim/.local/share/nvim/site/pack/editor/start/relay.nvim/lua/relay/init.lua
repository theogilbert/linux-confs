local config = require("relay.config")
local backend = require("relay.backend")
local context = require("relay.context")
local prompt = require("relay.prompt")

local M = {}

local notify = require("common.notify").new("relay")

-- Merged as every plugin here merges (`common.config`): tables key by
-- key, lists replaced whole -- a backend's `cmd` is the command, not
-- the first words of the default one -- and an unknown option said.
-- `backends` is the user's own map of names; the options whose default
-- is nil are listed so that setting one is not taken for a typo.
-- The backends named in `setup`, by name: what `:RelayBackend` offers.
local named = {}

function M.setup(opts)
  local old = vim.deepcopy(config.keys)
  opts = vim.tbl_extend("force", {}, opts or {})
  for name in pairs(type(opts.backends) == "table" and opts.backends or {}) do
    named[name] = true
  end
  -- Its old name, still taken.
  if opts.backend ~= nil then
    notify("`backend` is now `default_backend`", vim.log.levels.WARN)
    opts.default_backend, opts.backend = opts.backend, nil
  end
  require("common.config").merge(config, opts, {
    name = "relay",
    open = { "backends" },
    optional = { "terminal.format", "answer.size" },
  })
  -- A new default is the one that answers, whatever was switched to.
  if opts.default_backend ~= nil then
    backend.use(nil)
  end
  require("relay.keys").rebind(old)
end

-- `text` when given, else what the user types in a prompt of several
-- lines; nothing when they type nothing. `draft` (`{ label, after,
-- pane }`) is where a question goes in the answers buffer, for the
-- "answers" style or with `pane` set; without it that style asks
-- docked.
-- `config.prompt.paste` as the prompt takes it: a file only for an
-- agent that can read one.
local function paste_options()
  local p = config.prompt.paste
  if not p then
    return nil
  end
  local reads = require("relay.session").spec() ~= nil and #require("relay.session").tools() > 0
  return {
    lines = p.lines,
    bytes = p.bytes,
    file = reads and p.file or false,
    keep = p.keep,
    dir = vim.fn.stdpath("cache") .. "/relay/paste",
  }
end

-- The agent's slash commands for `line` as typed so far, when it is
-- one being typed (`/` at its start), and the column they replace from.
local function command_items(line)
  local typed = line:match("^/(%S*)$")
  if not typed then
    return {}
  end
  local found = {}
  -- `/btw` is relay's own where the agent has none, `/resume`, `/new`,
  -- `/close`, `/fork` and `/rename` always, `/sandbox` for claude.
  local commands = vim.deepcopy(require("relay.session").commands())
  local owns = { "btw", "resume", "new", "close", "fork", "rename" }
  if require("relay.sandbox").supported() then
    table.insert(owns, "sandbox")
  end
  for _, own in ipairs(owns) do
    if not vim.tbl_contains(commands, own) then
      table.insert(commands, own)
    end
  end
  for _, c in ipairs(commands) do
    if c:sub(1, #typed) == typed then
      table.insert(found, "/" .. c)
    end
  end
  return found, 1
end

-- The menu of a prompt on `line`, the cursor's: the slash commands on
-- the first, and the files a path before the cursor may go on with.
local function menu_items(line)
  if vim.api.nvim_win_get_cursor(0)[1] == 1 then
    local found, from = command_items(line)
    if #found > 0 then
      return found, from
    end
  end
  return require("relay.paths").here(line)
end

-- Defined further down: the conversation going, and a message to it;
-- a one-shot edit asked for and reviewed.
local ongoing, post, propose

-- Relay's own slash commands, as its commands are, wherever typed:
-- `/resume [id]` (`:RelayResume`), `/new [message]` (`:RelayNew`) and
-- `/close` (`:RelayClose`), `/fork [message]` (`:RelayFork`), `/rename
-- [name]` (`:RelayRename`), `/sandbox [mode]` (`:RelaySandbox`), and
-- `/btw <question>`. What runs the one typed, or nil.
local function own_command(typed)
  local id = typed:match("^%s*/resume%s*(%S*)%s*$")
  if id then
    return function()
      M.resume(id)
    end
  end
  local first = typed:match("^%s*/new%s+(.-)%s*$") or typed:match("^%s*/new%s*$") and ""
  if first then
    return function()
      M.new(first)
    end
  end
  local said = typed:match("^%s*/fork%s+(.-)%s*$") or typed:match("^%s*/fork%s*$") and ""
  if said then
    return function()
      M.fork(said)
    end
  end
  local name = typed:match("^%s*/rename%s+(.-)%s*$") or typed:match("^%s*/rename%s*$") and ""
  if name then
    return function()
      require("relay.answer").rename(name)
    end
  end
  local sandbox = typed:match("^%s*/sandbox%s+(%S+)%s*$") or typed:match("^%s*/sandbox%s*$") and ""
  if sandbox then
    return function()
      require("relay.sandbox").pick(sandbox)
    end
  end
  -- An agent that lists `/btw` is sent it.
  local aside = typed:match("^%s*/btw%s+(.-)%s*$") or typed:match("^%s*/btw%s*$") and ""
  local th = aside and ongoing()
  if aside and not (th and th:lists("btw")) then
    return function()
      M.btw(aside)
    end
  end
  if typed:match("^%s*/close%s*$") then
    return function()
      require("relay.answer").close()
    end
  end
end

-- What was typed in the docked or float prompt when it was dismissed,
-- put back in the next one: `<Esc>` is pressed by reflex, and must not
-- lose an instruction. `:q` drops it.
local kept = nil

-- What the conversation shown in this tab is doing stopped, or what
-- `agent` (a session) is; whether there was anything.
local function stop(agent)
  local cancel = require("relay.session").cancel
  if agent then
    return cancel(agent)
  end
  local answer = require("relay.answer")
  local conv = answer.selected(0)
  local th = conv and answer.latest_thread()
  local stopped = backend.cancel(conv) > 0
  return th ~= nil and th.agent ~= nil and cancel(th.agent) or stopped
end

local function with_input(text, label, fn, draft)
  local given = fn
  -- `how.fork`: sent in fork mode, to a fork of the conversation shown,
  -- made first so that it is the one shown it goes on in; `how.new`, in
  -- new mode, to a new conversation, likewise.
  fn = function(typed, shown, how)
    local own = own_command(typed)
    if own then
      return own()
    end
    if how and how.fork then
      require("relay.answer").fork()
    elseif how and how.new then
      require("relay.answer").new()
    end
    -- `how.now` goes on: sent while it answers, not queued. Once the
    -- project is trusted, asked the first time in it.
    require("relay.trust").ensure(function()
      given(typed, shown, how and how.now and { now = true } or nil)
    end)
  end
  if text and text ~= "" then
    return fn(text)
  end
  -- `draft.pane`: typed in the answers whatever the style, as a chat is;
  -- and from the answers themselves, where a docked box would hide the
  -- end of them.
  local in_pane = vim.b.relay_answers == true or vim.b.relay_agents == true
  if draft and (config.prompt.style == "answers" or draft.pane or in_pane) then
    local origin = vim.api.nvim_get_current_win()
    return require("relay.answer").draft({
      -- The prompt stays up once sent: what is typed next goes on in
      -- the conversation the first message went to.
      again = function(typed, shown, how)
        if own_command(typed) or (how and (how.fork or how.new)) then
          return fn(typed, shown, how)
        end
        local th = ongoing()
        if th then
          return post(th, typed, shown, { origin = origin, now = how and how.now })
        end
        fn(typed, shown)
      end,
      -- The conversation's next mode, as `keys.mode` in the answers.
      cycle = function()
        M.cycle_mode()
      end,
      mode_key = config.keys.mode,
      fork_key = config.keys.fork,
      new_key = config.keys.new_mode,
      debug_key = config.keys.debug,
      -- What is typed sent while it answers, not queued.
      steer_key = config.keys.steer,
      busy = function()
        local th = ongoing()
        return th ~= nil and th:busy()
      end,
      -- `<C-c>`: an answer being written stopped, true if there was one.
      stop = function()
        return stop()
      end,
      -- `keys.steer` with nothing typed: what is queued, sent now.
      send_queued = function()
        M.send_queued()
      end,
      -- `<Up>`: the last message queued for the conversation, back.
      unqueue = function()
        local th = ongoing()
        return th and th:unqueue()
      end,
      label = draft.label,
      after = draft.after,
      origin = origin,
      submit = config.keys.submit,
      newline = config.keys.newline,
      normal = config.keys.normal,
      items = menu_items,
      paste = paste_options(),
    }, fn)
  end
  local ok, prompt_ui = pcall(require, "common.prompt")
  if not ok then
    return notify("needs common.nvim for its prompt", vim.log.levels.ERROR)
  end
  local origin = vim.api.nvim_get_current_win()
  -- "fork" or "new" while that mode is on.
  local mode = nil
  local dismissed = false
  local text_before = kept
  kept = nil
  local by_cmp = require("relay.menu").has_cmp()
  prompt_ui.open({
    title = label,
    text = text_before,
    multiline = true,
    -- `/` at the start offers the agent's slash commands, a path its
    -- files.
    items = not by_cmp and menu_items or nil,
    live = true,
    menu = false,
    -- Docked across the bottom of the code window, or a float.
    dock = config.prompt.style ~= "float" and origin or nil,
    submit = config.keys.submit,
    newline = config.keys.newline,
    normal = config.keys.normal,
    paste = paste_options(),
  }, function(typed, shown)
    if dismissed then
      kept = typed ~= "" and typed or nil
      return
    end
    if typed == "" then
      return
    end
    -- The prompt hands the cursor back before it answers; this is for
    -- a window that went away meanwhile being the one it went back to.
    if vim.api.nvim_win_is_valid(origin) then
      vim.api.nvim_set_current_win(origin)
    end
    -- What the prompt showed, a long paste collapsed, is what the
    -- answers show; what was typed is what is sent.
    fn(typed, shown ~= typed and shown or nil, mode and { [mode] = true } or nil)
  end)
  local buf = prompt_ui.buf
  if not buf then
    return
  end
  require("relay.image").bind(buf)
  if by_cmp then
    require("relay.menu").attach(buf, menu_items)
  end
  require("relay.paths").bind(buf)
  -- Dismissed, what was typed kept: answered as `dismissed`, so that a
  -- long paste comes back whole rather than as its placeholder.
  local function dismiss()
    dismissed = true
    prompt_ui.accept()
  end
  for _, lhs in ipairs({ "<Esc>", "<C-c>" }) do
    vim.keymap.set({ "i", "n" }, lhs, dismiss, { buffer = buf, nowait = true, silent = true })
  end
  vim.keymap.set("n", "q", dismiss, { buffer = buf, nowait = true, silent = true })
  -- Fork and new mode, as over the answers: shown at the right while
  -- one is on.
  local ns = vim.api.nvim_create_namespace("relay.prompt_mode")
  local function toggle(which)
    mode = mode ~= which and which or nil
    vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    if mode then
      vim.api.nvim_buf_set_extmark(buf, ns, 0, 0, {
        virt_text = { require("relay.answer").MODES[mode] },
        virt_text_pos = "right_align",
        right_gravity = false,
      })
    end
  end
  local fork_key = config.keys.fork
  if fork_key and fork_key ~= "" then
    vim.keymap.set({ "i", "n" }, fork_key, function()
      if mode ~= "fork" and not require("relay.answer").can_fork() then
        return notify("nothing to fork yet")
      end
      toggle("fork")
    end, { buffer = buf, nowait = true, silent = true, desc = "relay: fork mode" })
  end
  local new_key = config.keys.new_mode
  if new_key and new_key ~= "" then
    vim.keymap.set({ "i", "n" }, new_key, function()
      toggle("new")
    end, { buffer = buf, nowait = true, silent = true, desc = "relay: new mode" })
  end
  require("relay.keyhelp").bind(buf, false)
  local debug_key = config.keys.debug
  if debug_key and debug_key ~= "" then
    vim.keymap.set(
      { "i", "n" },
      debug_key,
      function()
        require("relay.debug").insert(buf)
      end,
      { buffer = buf, nowait = true, silent = true, desc = "relay: put in the debugger's frame" }
    )
  end
end

-- `text` as the next message of thread `th`, under its last answer:
-- `opts.label`/`file`/`line` a reference shown under it, `opts.attach`
-- what is sent along (`opts.about`: the code it is about, sent first), `opts.icon` put before it in the answers,
-- `opts.edits` for a turn `:RelayEdit` asked for, `opts.now` sent while
-- it answers rather than queued, `opts.comment` for one that answers no
-- question the agent waits on, `opts.tab` the tab it belongs to, when
-- sent from another, where the answers are not to be shown.
function post(th, text, shown, opts)
  local display = shown or text
  if opts.icon and opts.icon ~= "" then
    display = opts.icon .. " " .. display
  end
  local section = require("relay.answer").start(display, {
    pasted = shown and require("relay.answer").pastes_of(shown, text),
    label = opts.label,
    file = opts.file,
    line = opts.line,
    origin = opts.origin,
    waiting = opts.waiting or ("waiting for %s"):format(backend.label()),
    thread = th,
    after = opts.now and th:steer_after() or th.last,
    tab = opts.tab,
  })
  local ok, err = th:ask(text, section, opts.attach, display ~= text and display or nil, {
    about = opts.about,
    edits = opts.edits,
    now = opts.now,
    comment = opts.comment,
  })
  if not ok then
    section.fail(err)
  end
end

--- `text` to conversation `th`, as if typed in its prompt; `shown` is
--- what the answers show, where that is not all of it, and `opts` as
--- for `post`.
function M.say(th, text, shown, opts)
  post(th, text, shown, opts or {})
end

-- Calls `go` once thread `th` is settled: one from before nvim
-- restarted is resumed only when the user says so, picking it up
-- sending it to the agent again, which costs; otherwise `fresh` (`go`
-- without it) starts a new conversation. Nothing, when the question
-- is dismissed.
local function settle(th, go, fresh)
  if not (th and th.restored) then
    return go()
  end
  -- Asked as it was sent from the prompt, the user typing there: back
  -- to it once answered, as the question took the cursor; from over
  -- the list of agents, to the pane, as any message sent there.
  local typing = vim.fn.mode() == "i"
  local listed = require("relay.answer").listing()
  require("relay.permission").stop_typing()
  require("common.confirm").ask("Resume the last conversation?", function(choice)
    if choice == 2 then
      th.restored = nil
      go()
    elseif choice == 1 then
      -- A conversation of its own, shown in place of the restored one,
      -- which is kept to go back to.
      require("relay.answer").new();
      (fresh or go)()
    end
    if typing and listed and choice then
      vim.schedule(function()
        vim.cmd("stopinsert")
        local pane = require("relay.answer").pane()
        if pane ~= -1 then
          vim.api.nvim_set_current_win(pane)
        end
      end)
    elseif typing then
      vim.schedule(require("relay.answer").resume)
    end
  end, {
    title = " relay ",
    detail = {
      ("Resuming sends it to %s again, which may cost; a new one starts empty."):format(
        backend.current()
      ),
    },
    -- A sentence: wrapped rather than cut at the edge.
    wrap = true,
    choices = { "&New conversation", "&Resume" },
    guard = typing and require("relay.permission").GUARD or nil,
  })
end

-- Asks the next question of thread `th`, under its last answer, as
-- `post` does once it is typed; while it is still answering, queued.
local function follow_up(th, opts)
  opts = opts or {}
  with_input(nil, opts.title or "reply", function(text, shown, how)
    post(th, text, shown, vim.tbl_extend("force", opts, { now = how and how.now }))
  end, { after = th.last, label = opts.label })
end

-- The conversation the next ask or edit goes to: the latest one in
-- the answers, while there is one.
function ongoing()
  if not require("relay.session").spec() then
    return nil
  end
  local th = require("relay.answer").latest_thread()
  return th
end

-- What `context.gather` takes from lines `range` of `buf`, or its
-- line `cursor`, gathered from the file the buffer shows (a reader's,
-- a commit's copy's: `relay.source`), its lines and its name.
local function gather_shown(buf, range, cursor, near)
  local at = range and range[1] or cursor
  local to = range and range[2] or cursor
  local src = require("relay.source").at(buf, at, to)
  if not (src.buf and src.first) or (src.buf == buf and not src.rev and src.first == at) then
    return context.gather(buf, range, cursor, { near = near })
  end
  local here = require("relay.source").at(buf, cursor, cursor).first or src.first
  local ctx =
    context.gather(src.buf, range and { src.first, src.last } or nil, here, { near = near })
  ctx.path, ctx.rev = src.path, src.rev
  return ctx
end

-- Asked from a copy of a file at a commit: whether the change goes in
-- the working copy (HEAD) or into that commit, and then to the agent,
-- which makes it in the working copy; nothing without a session.
local function edit_at_commit(buf, src, first, last, instruction)
  if not require("relay.session").spec() then
    return notify(
      ("%s is the file at %s: editing it needs an agent with a session"):format(src.name, src.rev),
      vim.log.levels.WARN
    )
  end
  if not src.first then
    return notify("these rows are padding: the commit has no lines there", vim.log.levels.WARN)
  end
  local origin = vim.api.nvim_get_current_win()
  local where = src.first == src.last and src.first or (src.first .. "-" .. src.last)
  local label = ("%s:%s"):format(src.path, where)
  require("common.confirm").ask(
    ("%s is the file at %s, not the working copy. Edit HEAD, or amend %s?"):format(
      src.name,
      src.rev,
      src.rev
    ),
    function(choice)
      local how = ({ "head", "amend" })[choice or 0]
      if not how then
        return
      end
      with_input(instruction, "edit · " .. label, function(text, shown)
        local ctx = gather_shown(buf, { first, last }, nil, true)
        local th = ongoing() or require("relay.thread").new(nil)
        post(th, prompt.edit_at(ctx, text, src.name, how, th:known(ctx)), shown or text, {
          label = label,
          file = vim.api.nvim_buf_get_name(buf),
          line = first,
          origin = origin,
          icon = config.answer.icons.edit,
          edits = true,
        })
      end, { label = label, after = ongoing() and ongoing().last })
    end,
    { choices = { "Edit &HEAD", "&Amend " .. src.rev, "&Cancel" } }
  )
end

local edit_lines

-- Rewrites lines `first`-`last` of the current buffer as `instruction`
-- asks. With a backend that has a session, the agent makes the edit
-- in the conversation in the answers (the latest, else a new one) and
-- it is reviewed as any edit of its is; otherwise the reply is reviewed
-- in the diff tab.
function M.edit(first, last, instruction)
  local buf = vim.api.nvim_get_current_buf()
  -- The file the buffer shows: a reader's is edited as the file, a
  -- commit's copy asks how.
  local src = require("relay.source").at(buf, first, last)
  if src.rev then
    return edit_at_commit(buf, src, first, last, instruction)
  end
  if src.editable and src.buf and src.buf ~= buf and src.first then
    buf, first, last = src.buf, src.first, src.last
  end
  edit_lines(buf, first, last, instruction)
end

-- Lines `first`-`last` of file buffer `buf`, edited as `instruction`
-- says.
function edit_lines(buf, first, last, instruction)
  local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":.")
  local label = ("edit · %s:%s"):format(
    name ~= "" and name or "[No Name]",
    first == last and first or (first .. "-" .. last)
  )
  local threaded = require("relay.session").spec() ~= nil
  if threaded then
    if vim.api.nvim_buf_get_name(buf) == "" or vim.bo[buf].buftype ~= "" then
      return notify("this buffer has no file for the agent to edit", vim.log.levels.WARN)
    end
    local th = ongoing()
    if th and th.restored then
      return settle(th, function()
        edit_lines(buf, first, last, instruction)
      end)
    end
  end
  local origin = vim.api.nvim_get_current_win()
  with_input(
    instruction,
    label,
    function(text, shown)
      -- An agent reads the rest of the file itself where it needs to.
      local ctx = context.gather(buf, { first, last }, nil, { near = threaded })
      if threaded then
        -- The agent edits the file on disk: what is on screen has to be
        -- what it reads.
        if vim.bo[buf].modified then
          vim.api.nvim_buf_call(buf, function()
            vim.cmd("silent update")
          end)
        end
        local th = ongoing() or require("relay.thread").new(nil)
        return post(th, prompt.edit_request(ctx, text, th:known(ctx)), shown or text, {
          label = ("%s:%s"):format(ctx.path, first == last and first or (first .. "-" .. last)),
          file = vim.api.nvim_buf_get_name(buf),
          line = first,
          origin = origin,
          icon = config.answer.icons.edit,
          edits = true,
        })
      end
      propose(buf, ctx, label, text, {})
    end,
    threaded and { label = label:gsub("^edit · ", ""), after = ongoing() and ongoing().last }
      or nil
  )
end

-- One-shot: asks the backend to rewrite `ctx.range` of `buf` as `text`
-- says and reviews its reply. `rounds` are its earlier replies, each
-- with what the user said to change (`relay.prompt.edit`); the
-- review's `keys.redo` adds one and asks again.
function propose(buf, ctx, label, text, rounds)
  local first, last = ctx.range[1], ctx.range[2]
  local before = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local tick = vim.api.nvim_buf_get_changedtick(buf)
  notify("asking " .. backend.current() .. "...")
  backend.run(prompt.edit(ctx, text, rounds), function(err, reply)
    -- The message said while waiting goes with the wait.
    vim.api.nvim_echo({}, false, {})
    if err then
      return notify(err, vim.log.levels.ERROR)
    end
    local lines = prompt.lines(reply)
    if not vim.api.nvim_buf_is_valid(buf) then
      return
    end
    -- The reply was written for the file as it was; the lines it
    -- replaces may have moved since. Shown in a scratch buffer, so it
    -- is not lost, and no register the user holds is overwritten.
    if vim.api.nvim_buf_get_changedtick(buf) ~= tick then
      local scratch = vim.api.nvim_create_buf(false, true)
      vim.api.nvim_buf_set_lines(scratch, 0, -1, false, lines)
      vim.bo[scratch].filetype = vim.bo[buf].filetype
      vim.bo[scratch].bufhidden = "wipe"
      vim.cmd("belowright split")
      vim.api.nvim_win_set_buf(0, scratch)
      return notify(
        "the file changed while waiting; the reply is in a scratch buffer",
        vim.log.levels.WARN
      )
    end
    local proposal = vim.list_slice(before, 1, first - 1)
    vim.list_extend(proposal, lines)
    vim.list_extend(proposal, before, last + 1, #before)
    require("relay.review").open(buf, proposal, first, {
      on_reply = function(_, feedback)
        if not vim.api.nvim_buf_is_valid(buf) then
          return
        end
        local more = vim.list_extend({}, rounds)
        table.insert(more, { lines = lines, feedback = feedback })
        -- Gathered again: the file may have changed while typing.
        local again = context.gather(buf, ctx.range, nil, { near = false })
        propose(buf, again, label, text, more)
      end,
    })
  end)
end

-- Answers `question` about lines `first`-`last`, or about the file
-- around the cursor when there is no range, in the answers buffer. With
-- a backend that has a session, in a thread that can be replied to.
function M.ask(first, last, question)
  local buf = vim.api.nvim_get_current_buf()
  local range = first and { first, last } or nil
  local cursor = vim.api.nvim_win_get_cursor(0)[1]
  local origin = vim.api.nvim_get_current_win()
  local shown_at = require("relay.source").at(buf, first or cursor, last or cursor)
  local name = shown_at.path
  local label = range
      and ("ask · %s:%d-%d"):format(name, shown_at.first or first, shown_at.last or last)
    or ("ask · %s:%d"):format(name, shown_at.first or cursor)
  local going = ongoing()
  if going and going.restored then
    return settle(going, function()
      M.ask(first, last, question)
    end)
  end
  with_input(question, label, function(text, shown)
    local ctx = gather_shown(buf, range, cursor, require("relay.session").spec() ~= nil)
    local ref = ctx.range and ("%s:%d-%d"):format(ctx.path, ctx.range[1], ctx.range[2])
      or ("%s:%d"):format(ctx.path, ctx.cursor)
    local icon = config.answer.icons.ask
    -- In the conversation already going, the code it is about sent
    -- along with the question.
    local th = ongoing()
    if th then
      return post(th, text, shown, {
        label = ref,
        file = vim.api.nvim_buf_get_name(buf),
        line = first or cursor,
        origin = origin,
        attach = th:about(ctx),
        about = true,
        icon = icon,
      })
    end
    local threaded = require("relay.session").spec() ~= nil
    th = threaded and require("relay.thread").new(ctx) or nil
    local display = shown or text
    if icon and icon ~= "" then
      display = icon .. " " .. display
    end
    local pasted = shown and require("relay.answer").pastes_of(shown, text)
    shown = display ~= text and display or nil
    local section = require("relay.answer").start(display, {
      pasted = pasted,
      label = ref,
      file = vim.api.nvim_buf_get_name(buf),
      line = first or cursor,
      origin = origin,
      waiting = ("waiting for %s"):format(backend.label()),
      thread = th,
    })
    if th then
      local ok, err = th:ask(text, section, nil, shown)
      if not ok then
        section.fail(err)
      end
      return
    end
    backend.run(prompt.ask(ctx, text), function(err, reply)
      if err then
        section.fail(err)
      else
        section.done(reply)
      end
    end, { conv = section.buf })
  end, { label = label:gsub("^ask · ", ""), after = going and going.last })
end

-- Replies to the answer in `section`, in its thread: the next question
-- goes to the agent that answered, under the thread's last answer.
function M.reply(section)
  local th = section.thread
  if not th then
    return notify(
      "this answer came from a backend without a session; it cannot be replied to",
      vim.log.levels.WARN
    )
  end
  settle(th, function()
    follow_up(th)
  end, function()
    M.chat()
  end)
end

-- Lines `first`-`last` of the current buffer as a reference and the
-- code to send along, or nil without a range.
local function selection(first, last)
  if not first then
    return nil
  end
  local buf = vim.api.nvim_get_current_buf()
  local name = vim.api.nvim_buf_get_name(buf)
  -- The file the buffer shows, a reader's or a commit's copy's.
  local src = require("relay.source").at(buf, first, last)
  local from, a, b = buf, first, last
  if src.buf and src.first then
    from, a, b = src.buf, src.first, src.last
  end
  local path = src.file and src.path or "[No Name]"
  local lines = vim.api.nvim_buf_get_lines(from, a - 1, b, false)
  return {
    label = a == b and ("%s:%d"):format(path, a) or ("%s:%d-%d"):format(path, a, b),
    file = name,
    line = first,
    origin = vim.api.nvim_get_current_win(),
    attach = prompt.attachment(path, a, b, lines, vim.bo[from].filetype),
  }
end

-- A conversation with the agent that is not about one selection: it
-- stays open (no idle timeout) until the answers buffer is wiped, and
-- `:RelaySend` adds code to it. With a range, the lines go along with
-- the first message.
function M.chat(first, last, message)
  if not require("relay.session").spec() then
    return notify(
      ("%s has no session; a chat needs one (claude or copilot)"):format(backend.current()),
      vim.log.levels.WARN
    )
  end
  local sel = selection(first, last)
  local project = vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
  local function go(text, shown, how)
    -- The conversation shown goes on, whatever began it, one from
    -- before a restart once the user says so.
    local going = ongoing()
    -- `/clear` does not pick the conversation up.
    local idle = vim.trim(text) == "/clear"
    if going and going.restored and not idle then
      return settle(going, function()
        go(text, shown)
      end)
    end
    if going then
      return post(going, text, shown, {
        now = how and how.now,
        origin = sel and sel.origin or vim.api.nvim_get_current_win(),
        attach = sel and sel.attach,
        label = sel and sel.label,
        file = sel and sel.file,
        line = sel and sel.line,
      })
    end
    local th = require("relay.thread").new(nil, { chat = true })
    local section = require("relay.answer").start(shown or text, {
      pasted = shown and require("relay.answer").pastes_of(shown, text),
      label = sel and sel.label or ("chat · " .. project),
      file = sel and sel.file,
      line = sel and sel.line,
      origin = sel and sel.origin or vim.api.nvim_get_current_win(),
      waiting = ("waiting for %s"):format(backend.label()),
      thread = th,
    })
    local ok, err = th:ask(text, section, sel and sel.attach, shown)
    if not ok then
      section.fail(err)
    end
  end
  with_input(
    message,
    sel and ("chat · " .. sel.label) or ("chat · " .. project),
    go,
    -- A chat lives in the pane: it opens there, and is typed there.
    { label = sel and sel.label or ("chat · " .. project), pane = true }
  )
end

-- After the user refused a tool: typing in the prompt over the answers,
-- to tell the agent what to do instead -- the prompt left open, else a
-- reply to the latest conversation. Only where the answers are shown in
-- this tab, unless `asked` (the user said they would say what to do):
-- a refusal from another tab does not open them there.
function M.after_refusal(asked)
  local answer = require("relay.answer")
  if not asked and not answer.shown_here() then
    return
  end
  if answer.resume() then
    return
  end
  local th = ongoing()
  if th then
    with_input(nil, "reply", function(text, shown, how)
      post(th, text, shown, { now = how and how.now })
    end, { after = th.last, pane = true })
  end
end

-- A new conversation, apart from the others, shown in the pane in
-- place of the one it showed: `message` its first, else typed there.
function M.new(message)
  local answer = require("relay.answer")
  answer.new()
  if not require("relay.session").spec() then
    return
  end
  -- The prompt open over the pane goes over the new one.
  if (not message or message == "") and answer.resume() then
    return
  end
  M.chat(nil, nil, message)
end

-- `question` answered aside from the conversation shown, in a window
-- docked above the prompt (`relay.btw`); without one, into that window.
function M.btw(question)
  local answer = require("relay.answer")
  if question == "" then
    local win = require("relay.btw").win()
    if win then
      -- After the prompt it was typed in has been left.
      return vim.schedule(function()
        if vim.api.nvim_win_is_valid(win) then
          vim.api.nvim_set_current_win(win)
        end
      end)
    end
    return notify("/btw <question>: asked aside from the conversation")
  end
  require("relay.trust").ensure(function()
    local conv = answer.current()
    if answer.pane(0) == -1 then
      answer.show(conv)
    end
    require("relay.btw").ask(conv, answer.latest_thread(), question)
  end)
end

-- A fork of the conversation shown, to go on with apart from it, shown
-- in its place: `message` its next, else typed there.
function M.fork(message)
  local answer = require("relay.answer")
  if not answer.fork() then
    return
  end
  if (not message or message == "") and answer.resume() then
    return
  end
  M.chat(nil, nil, message)
end

-- Back into the prompt over the answers, typing, what was typed kept;
-- where none is open, a new one as `:RelayChat` opens.
function M.prompt()
  if not require("relay.answer").resume() then
    M.chat()
  end
end

-- Lines `first`-`last` (or the file, without a range) to an agent: to
-- the conversation in the answers split when one is shown in this tab,
-- as a message with the code attached; else typed as a reference into
-- the prompt of an agent running in a terminal.
function M.send(first, last)
  local name = vim.api.nvim_buf_get_name(0)
  if name == "" then
    return notify("this buffer has no file to refer to", vim.log.levels.WARN)
  end
  local th = require("relay.answer").thread_in_tab()
  if th then
    local sel = selection(first, last)
    if not sel then
      local path = vim.fn.fnamemodify(name, ":.")
      sel = {
        label = path,
        file = name,
        line = 1,
        origin = vim.api.nvim_get_current_win(),
        attach = ("The file %s (read it if you need to)."):format(path),
      }
    end
    sel.title = "send · " .. sel.label
    return settle(th, function()
      follow_up(th, sel)
    end, function()
      M.chat(first, last)
    end)
  end
  local terminal = require("relay.terminal")
  local src = require("relay.source").at(0, first or 1, last or first or 1)
  terminal.send(terminal.reference({
    path = src.name,
    first = first and src.first,
    last = first and src.last,
    rev = src.rev,
  }))
end

-- What the account has left, as one line for a statusline: "claude ·
-- 3h 42% · 7d 13%"; "" until an agent has said.
function M.usage()
  return require("relay.usage").line()
end

-- Shows conversation `id`, `entries` what was said in it, as a chat in
-- the answers that a reply goes on with; `agent` its session where one
-- is open on it already.
local function resumed(id, entries, agent)
  local th = require("relay.thread").new(nil, { chat = true })
  th.session_id = id
  th.agent = agent
  local answer = require("relay.answer")
  answer.replay(th, entries)
  if #entries == 0 then
    local section = answer.start("/resume " .. id, { thread = th, after = th.last })
    section.done(("%s conversation %s: reply to go on with it"):format(backend.current(), id), {
      quiet = true,
    })
    table.insert(th.sections, section)
    th.last = section
  end
  for _, e in ipairs(entries) do
    table.insert(th.turns, { question = e.question, answer = e.answer })
    table.insert(th.entries, { question = e.question, answer = e.answer })
  end
  require("relay.history").save()
end

--- What `/resume` shows of claude conversation `s` (`{ id, title,
--- first }`, as `relay.transcript.list` has it): its title, what was
--- asked first and last, and the last answer, as lines of segments
--- (`common.pick`) in the answers' colours: the title a title, the
--- headings dim, the messages as questions are.
function M.preview(s)
  local entries = require("relay.transcript").read(s.id)
  return require("relay.answer").preview(s.title, entries, s.first)
end

--- Picks up conversation `id` -- claude's, from its files, or an ACP
--- agent's that it can load -- as a chat in the answers, with what was
--- said in it. Without an id, a list of this project's conversations
--- to choose from.
local function resume(id)
  local session = require("relay.session")
  local spec = session.spec()
  if not spec then
    return notify(backend.current() .. " has no session to resume", vim.log.levels.WARN)
  end
  if not id or id == "" then
    -- An ACP agent is started to be asked, which takes a moment.
    if spec.kind == "acp" then
      vim.api.nvim_echo(
        { { ("relay: asking %s for its conversations…"):format(backend.current()) } },
        false,
        {}
      )
    end
    return session.list(function(err, list)
      if spec.kind == "acp" then
        vim.api.nvim_echo({ { "" } }, false, {})
      end
      if err then
        return notify(err, vim.log.levels.WARN)
      end
      if #list == 0 then
        return notify(("no %s conversation to resume in this project"):format(backend.current()))
      end
      require("common.pick").select(list, {
        prompt = "relay: resume",
        format = function(s)
          local name = vim.trim(((s.title or s.first):gsub("%s+", " ")))
          return {
            { ("%-4s "):format(require("common.time").ago(s.time)), "Comment" },
            { vim.fn.strcharpart(name, 0, 100) },
          }
        end,
        -- What was asked first and last, and the last answer: claude's
        -- from its files; an ACP agent tells only the title.
        preview = spec.kind ~= "acp" and function(s)
          return M.preview(s)
        end or nil,
      }, function(s)
        M.resume(s.id)
      end)
    end)
  end
  -- Already in the answers: gone to rather than shown twice.
  if require("relay.answer").reveal(id) then
    return
  end
  if spec.kind ~= "acp" then
    local transcript = require("relay.transcript")
    if not transcript.find(id) then
      return notify("no claude conversation " .. id, vim.log.levels.WARN)
    end
    return resumed(id, transcript.read(id))
  end
  -- An ACP agent replays the conversation as it loads it.
  local agent, err = session.open(nil, { resume = id, history = true })
  if not agent then
    return notify(err, vim.log.levels.WARN)
  end
  agent:on_ready(function(err2)
    if err2 then
      agent:close()
      return notify(err2, vim.log.levels.WARN)
    end
    local question = require("relay.transcript").question
    resumed(
      id,
      vim.tbl_map(function(e)
        return { question = question(e.question), answer = e.answer }
      end, agent.history or {}),
      agent
    )
  end)
end

function M.resume(id)
  require("relay.trust").ensure(function()
    resume(id)
  end)
end

-- The conversation a mode is set for (`answer.current_thread`), and
-- the modes it can be in; with none yet, the mode new ones start in.
-- The conversation whose mode is switched, `th` or the one shown, and
-- its modes.
local function moded(th)
  th = th or require("relay.answer").current_thread()
  return th, th and th:modes() or require("relay.session").modes()
end

local function set_mode(th, mode)
  if th then
    th:set_mode(mode.id)
  else
    config.ask.permissions = mode.id
    require("relay.session").changed()
  end
  notify("mode: " .. mode.name)
end

--- Puts the conversation in mode `name` (an id or a name as the status
--- line shows it), or asks which.
function M.mode(name)
  if not require("relay.session").spec() then
    return notify(backend.current() .. " has no session, and so no modes", vim.log.levels.WARN)
  end
  local th, modes = moded()
  if not name or name == "" then
    return require("common.pick").select(modes, {
      prompt = "relay: mode",
      format = function(m)
        return m.name
      end,
    }, function(m)
      set_mode(th, m)
    end)
  end
  for _, m in ipairs(modes) do
    if m.id == name or m.name == name then
      return set_mode(th, m)
    end
  end
  notify("no mode " .. name, vim.log.levels.WARN)
end

--- The next of the conversation's modes, as `<S-Tab>` goes round them:
--- `th`'s, or the one shown's. The mode it is now in, its id.
function M.cycle_mode(th)
  if not require("relay.session").spec() then
    return notify(backend.current() .. " has no session, and so no modes", vim.log.levels.WARN)
  end
  local modes
  th, modes = moded(th)
  local current = th and th.mode or require("relay.permission").mode()
  if th and th:alive() then
    -- Where the cycle last stopped: an agent's own mode leaves relay's
    -- where it was, so that alone would go back to the same next one.
    current = th:info().picked or th:info().mode
  end
  local at = 0
  for i, m in ipairs(modes) do
    if m.id == current then
      at = i
    end
  end
  local next = modes[at % #modes + 1]
  set_mode(th, next)
  return next.id
end

--- Mode ids for `:RelayMode`'s completion.
function M.mode_names()
  local _, modes = moded()
  return vim.tbl_map(function(m)
    return m.id
  end, modes)
end

-- Makes `name` the backend that answers: what was being asked of the
-- last one is stopped and its conversations saved, to come back when
-- it is switched to again; the answers start over with the new one's.
local function switch(name)
  if name == backend.current() then
    return notify("already asking " .. name)
  end
  backend.cancel()
  local history = require("relay.history")
  history.save()
  local answer = require("relay.answer")
  local shown = answer.reset()
  require("relay.session").close_all()
  history.reset()
  backend.use(name)
  if shown then
    answer.toggle()
  end
  notify("now asking " .. name)
end

--- The backends configured, by name: those named under `backends` in
--- `setup`, and the default and current ones; with none named, every
--- backend that can run as it is (a preset that needs a `url` cannot).
function M.backend_names()
  local wanted = vim.deepcopy(named)
  if next(wanted) == nil then
    for name in pairs(config.backends) do
      local _, err = backend.env(name)
      wanted[name] = not err
    end
  end
  wanted[config.default_backend] = true
  wanted[backend.current()] = true
  local names = {}
  for name, on in pairs(wanted) do
    local spec = config.backends[name]
    if on and type(spec) == "table" and spec.cmd then
      table.insert(names, name)
    end
  end
  table.sort(names)
  return names
end

--- Switches to backend `name`, or to one picked from the configured.
function M.backend(name)
  if not name or name == "" then
    return require("common.pick").select(M.backend_names(), {
      prompt = "relay: backend",
      format = function(n)
        return n == backend.current() and (n .. " (current)") or n
      end,
    }, function(n)
      switch(n)
    end)
  end
  if not vim.tbl_contains(M.backend_names(), name) then
    return notify(name .. " is not one of the configured backends", vim.log.levels.WARN)
  end
  switch(name)
end

--- The messages queued for the conversation shown while it answers,
--- sent now, as `keys.steer` sends what is typed.
function M.send_queued()
  local th = require("relay.answer").current_thread() or ongoing()
  if not (th and th:busy()) then
    return notify("nothing is answering")
  end
  if th:send_now() == 0 then
    notify("nothing queued to send now")
  end
end

-- Stops all the agent of this tab's conversation is doing, or that of
-- `agent` (a session) where given; the other conversations go on.
function M.cancel(agent)
  if not stop(agent) then
    notify("nothing to cancel")
  end
end

return M
