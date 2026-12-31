-- Whether an agent may run a tool, when it asks: claude over its
-- stdio permission prompt, an ACP agent with
-- `session/request_permission`. The conversation's mode says how; it
-- starts as `ask.permissions` and is switched with `:RelayMode`:
--
--   "read"         reads and searches (`ask.tools`); anything else
--                  asks whether to switch to "ask" (or, for claude,
--                  "acceptEdits" or "auto"), and is decided on as
--                  there if so, refused if not; claude's sandbox
--                  on auto-allow (`relay.sandbox`) runs its sandboxed
--                  commands without asking relay, here too
--   "ask"          reads and searches freely, the rest put to the
--                  user: an edit as a diff in the review tab, anything
--                  else in a question with deny, allow once and allow
--                  for the rest of the conversation
--   "acceptEdits"  claude's: edits made without asking, the rest asked;
--                  relay's own rather than claude's, so that an edit
--                  still comes here and unsaved changes are kept
--   "plan"         claude's: it looks around and proposes, changing
--                  nothing
--   "auto"         claude decides with its own auto mode; a call it
--                  asked about before the switch is given back for it
--                  to make again
--
-- In claude's modes what claude still asks about is put to the user as
-- in "ask"; an agent without them asks as "ask".
--
-- One question at a time: the next waits until the one open is
-- answered, and is decided on by the mode the conversation is in then.
local config = require("relay.config")

local M = {}

-- The tool kinds ACP names that change nothing.
local READ_ONLY = { read = true, search = true, think = true }

-- claude's tools that write a file, whose input says the change.
local EDITS = { Edit = true, MultiEdit = true, Write = true }

-- Each mode's name as the status line shows it.
local NAMES = {
  read = "read-only",
  ask = "ask",
  acceptEdits = "accept edits",
  plan = "plan",
  auto = "auto",
}

--- The mode a new conversation starts in: `ask.permissions`.
function M.mode()
  local m = config.ask.permissions
  return NAMES[m] and m or "read"
end

function M.name(mode)
  return NAMES[mode] or tostring(mode)
end

--- The modes a session of `kind` can be in, `{ id, name }`, in the order
--- `<S-Tab>` goes through them: claude's own as well for Claude Code.
function M.modes(kind)
  local ids = kind == "stream-json" and { "read", "ask", "acceptEdits", "plan", "auto" }
    or { "read", "ask" }
  return vim.tbl_map(function(id)
    return { id = id, name = NAMES[id] }
  end, ids)
end

-- A read or a search, while `ask.tools` allows them at all.
local function reads(req)
  local tools = require("relay.session").tools()
  if #tools == 0 then
    return false
  end
  return (req.kind and READ_ONLY[req.kind]) or vim.tbl_contains(tools, req.name)
end

-- The command `req` runs, claude's Bash or an ACP agent's (kind
-- "execute"); nil for any other tool.
local function command_of(req)
  local runs = req.name == "Bash" or req.kind == "execute"
  return runs and type(req.input.command) == "string" and req.input.command or nil
end

-- What "allow for this conversation" covers, and how the choice says
-- it: a command by its program (`npm`), any other tool by its name or
-- kind. A command that chains or nests others (`;`, `&&`, `|`, `$(`,
-- a redirection, a second line) only as itself: allowing its first
-- program would allow whatever comes after it.
local function grant(req)
  local command = command_of(req)
  if command then
    if command:find("[;&|`$<>\n]") then
      return "Bash= " .. vim.trim(command), "this command"
    end
    local program = command:match("^%s*(%S+)") or "?"
    return "Bash " .. program, program
  end
  local what = req.kind or req.name
  local server, tool = tostring(what):match("^mcp__(.-)__(.+)$")
  return "tool " .. what, server and (server .. " · " .. tool) or what
end

local function read_file(path)
  local f = io.open(path, "rb")
  if not f then
    return ""
  end
  local text = f:read("*a")
  f:close()
  return text
end

local function replace(text, old, new, all)
  if old == "" then
    return nil
  end
  local out, from, found = {}, 1, false
  while true do
    local a, b = text:find(old, from, true)
    if not a then
      break
    end
    found = true
    table.insert(out, text:sub(from, a - 1))
    table.insert(out, new)
    from = b + 1
    if not all then
      break
    end
  end
  if not found then
    return nil
  end
  table.insert(out, text:sub(from))
  return table.concat(out)
end

-- `old` with the unified diff `patch` applied (a git diff, as copilot
-- proposes an edit), or nil where it does not apply.
local function patched(old, patch)
  local a = vim.split(old, "\n", { plain = true })
  local trailing = a[#a] == ""
  if trailing then
    table.remove(a)
  end
  local out, at, any = {}, 1, false
  local lines = vim.split(patch, "\n", { plain = true })
  local i = 1
  while i <= #lines do
    local from = lines[i]:match("^@@ %-(%d+)")
    if from then
      any = true
      from = tonumber(from)
      from = from == 0 and 1 or from
      while at < from do
        if a[at] == nil then
          return nil
        end
        table.insert(out, a[at])
        at = at + 1
      end
      i = i + 1
      while i <= #lines and not lines[i]:match("^@@") and not lines[i]:match("^diff ") do
        local l = lines[i]
        local sign, text = l:sub(1, 1), l:sub(2)
        if sign == " " or (l == "" and i < #lines) then
          -- copilot counts the end of the last line as an empty line
          -- of its own: past the end, nothing to keep.
          if a[at] == nil and text == "" then
            at = at + 1
          elseif a[at] ~= text then
            return nil
          else
            table.insert(out, text)
            at = at + 1
          end
        elseif sign == "-" then
          if a[at] ~= text then
            return nil
          end
          at = at + 1
        elseif sign == "+" then
          table.insert(out, text)
        end
        i = i + 1
      end
    else
      i = i + 1
    end
  end
  if not any then
    return nil
  end
  while at <= #a do
    table.insert(out, a[at])
    at = at + 1
  end
  local text = table.concat(out, "\n")
  return (trailing or old == "") and text .. "\n" or text
end

-- `{ path, old, new }`: the file before and after the edit asked for;
-- nil when it is not an edit, or one that cannot be worked out (an
-- `old_string` that is not in the file: the tool fails on its own).
local function change(req)
  if req.diff and type(req.diff.path) == "string" then
    local old = req.diff.old
    if type(old) ~= "string" then
      old = read_file(req.diff.path)
    end
    return { path = req.diff.path, old = old, new = req.diff.new or "" }
  end
  local input = req.input
  -- copilot's: the file and a git diff of the change.
  if type(input.fileName) == "string" and type(input.diff) == "string" then
    local old = read_file(input.fileName)
    local new = patched(old, input.diff)
    return new and { path = input.fileName, old = old, new = new } or nil
  end
  if not EDITS[req.name] or type(input.file_path) ~= "string" then
    return nil
  end
  local old = read_file(input.file_path)
  local new = old
  if req.name == "Write" then
    new = tostring(input.content or "")
  else
    local edits = req.name == "MultiEdit" and input.edits or { input }
    for _, e in ipairs(type(edits) == "table" and edits or {}) do
      new = new
        and replace(new, tostring(e.old_string or ""), tostring(e.new_string or ""), e.replace_all)
    end
  end
  return new and { path = input.file_path, old = old, new = new } or nil
end

local function lines_of(text)
  local lines = vim.split(text, "\n", { plain = true })
  if lines[#lines] == "" then
    table.remove(lines)
  end
  return lines
end

-- The input to allow claude's edit with: as asked, or, touched up in
-- the review, the file as the user left it, as the same tool says it.
local function updated(req, c, lines)
  local text = table.concat(lines, "\n") .. ((c.new:sub(-1) == "\n" or c.new == "") and "\n" or "")
  if text == c.new then
    return nil
  end
  local path = req.input.file_path
  if req.name == "Write" or c.old == "" then
    return text, { file_path = path, content = text }
  end
  local whole = { old_string = c.old, new_string = text }
  if req.name == "MultiEdit" then
    return text, { file_path = path, edits = { whole } }
  end
  return text, { file_path = path, old_string = c.old, new_string = text, replace_all = false }
end

local queue, current = {}, nil
-- Those put to the user and gone out of sight, by item: a form whose
-- conversation is no longer the one shown, still to answer once it is
-- back, the others asked meanwhile.
local parked = {}

-- Whether `item` comes after one parked of the same conversation.
local function behind(item)
  for p in pairs(parked) do
    if p.session == item.session then
      return true
    end
  end
  return false
end

-- Whether `item` is asked here: its conversation's tab is this one, or
-- gone, or not known; or its answers, which say it waits, are shown
-- here too.
local function here(item)
  local tab = vim.api.nvim_get_current_tabpage()
  if not item.tab or not vim.api.nvim_tabpage_is_valid(item.tab) or item.tab == tab then
    return true
  end
  local th = item.session and require("relay.history").holding(item.session)
  for _, win in ipairs(th and th.answers and vim.fn.win_findbuf(th.answers) or {}) do
    if vim.api.nvim_win_get_tabpage(win) == tab then
      return true
    end
  end
  return false
end

-- The tabs marked with the questions waiting in them, the bell rung
-- for each newly put off.
local function mark()
  local counts = {}
  -- Those of the tab the question up came from come after it there
  -- (an edit reviewed in a tab of its own).
  local busy = current and current.tab
  for _, item in ipairs(queue) do
    if not here(item) and item.tab ~= busy then
      counts[item.tab] = (counts[item.tab] or 0) + 1
      if not item.rung then
        item.rung = true
        require("relay.bell").ring("elsewhere")
      end
    end
  end
  require("relay.tabline").set(counts)
end

-- Whether the user is typing, in insert mode or on the command line: a
-- question waits until they stop, rather than take the cursor from
-- under their keys. After `<C-o>` too, insert mode coming back.
local function typing()
  local mode = vim.fn.mode(1)
  return mode:find("^[iRc]") ~= nil or mode:find("^ni") ~= nil
end

-- Whether a question put up now would be missed, or answered with a key
-- meant for something else: while typing, after an operator (`d`), under
-- a message waiting for a key, in the command-line window, which lets no
-- other be opened, over a question of something else's, which it
-- would dismiss, or in a floating terminal: a picker (fzf-lua's, as
-- `/sandbox` puts up) drawn over the question, whose `<CR>` would answer
-- it unseen.
local function occupied()
  local win = require("common.confirm").win
  return typing()
    or (vim.fn.mode():find("^t") ~= nil and vim.api.nvim_win_get_config(0).relative ~= "")
    or vim.fn.mode(1):find("^no") ~= nil
    or vim.fn.mode():find("^r") ~= nil
    or vim.fn.getcmdwintype() ~= ""
    or (win ~= nil and vim.api.nvim_win_is_valid(win))
end

-- How often a question held back looks whether it can be asked, in
-- milliseconds.
local POLL = 50

-- How long since the user's last key before a question is put up, in
-- milliseconds: keys meant for the code do not answer it.
M.QUIET = 600

-- When the user last pressed a key, watched from the first conversation
-- on: a question that comes up while they are idle is asked at once.
-- Only their keys: a `:normal` (the answers scrolled as they stream)
-- comes here too, with nothing typed.
local pressed = vim.uv.now()
vim.on_key(function(_, typed)
  if typed ~= "" then
    pressed = vim.uv.now()
  end
end, vim.api.nvim_create_namespace("relay.permission.quiet"))

-- `go()`, on a later tick, once no key has been pressed for `M.QUIET`.
local quiet = false
local function after_quiet(go)
  if quiet then
    return
  end
  quiet = true
  local function look()
    local left = pressed + M.QUIET - vim.uv.now()
    if left > 0 then
      return vim.defer_fn(look, left)
    end
    quiet = false
    go()
  end
  vim.schedule(look)
end

-- A function saying for how many milliseconds nothing has been typed:
-- no key, nor a paste, which is none but changes the buffer. Counted
-- from now. `stop()` ends the watch.
local function watch_typing()
  local ns = vim.api.nvim_create_namespace("relay.permission.typing")
  local since, seen = vim.uv.now(), nil
  vim.on_key(function(_, typed)
    if typed ~= "" then
      since = vim.uv.now()
    end
  end, ns)
  return function()
    local buf = vim.api.nvim_get_current_buf()
    local now = buf .. ":" .. vim.api.nvim_buf_get_changedtick(buf)
    if now ~= seen then
      seen, since = now, vim.uv.now()
    end
    return vim.uv.now() - since
  end, function()
    vim.on_key(nil, ns)
  end
end

-- The next question asked, the first of those that belong in this tab:
-- one from a conversation in another waits for the user to go there,
-- and any waits while the user types or is otherwise `occupied`, until
-- they stop, then for a pause in their keys. Left in insert mode with
-- nothing typed for `ask.typing_idle`, they are taken out of it.
local deferred = false
local function advance()
  -- Held while the user typed, who has gone to another tab since: back
  -- to wait for its own, and for a pause again there.
  if current and not current.started and not here(current) then
    current.quiet = nil
    table.insert(queue, 1, current)
    current = nil
  end
  if current and current.started and current.away and current.away() then
    parked[current] = true
    current = nil
  end
  if not current then
    for item in pairs(parked) do
      if not item.away() then
        parked[item] = nil
        current = item
        break
      end
    end
  end
  if not current then
    for i, item in ipairs(queue) do
      if here(item) and not behind(item) then
        current = table.remove(queue, i)
        break
      end
    end
  end
  mark()
  if current and not current.started then
    if occupied() then
      current.quiet = nil
      if not deferred then
        deferred = true
        -- Said where the answers, which say it too, are not in sight:
        -- a message, not taking the cursor.
        if typing() and not require("relay.answer").shown_here() then
          require("common.notify")
            .new("relay")
            .info(("%s waits for you: asked once you stop typing"):format(current.agent or "the agent"))
        end
        -- Looked at until they stop, not told by an event: `<C-c>` fires
        -- no InsertLeave, and a `:normal` run in another window while
        -- the user types (the answers scrolled as they stream) leaves
        -- nvim thinking insert mode was left already, so no ModeChanged
        -- either.
        local timer = assert(vim.uv.new_timer())
        local idle, stop = watch_typing()
        timer:start(
          POLL,
          POLL,
          vim.schedule_wrap(function()
            if timer:is_closing() then
              return
            end
            local limit = config.ask.typing_idle
            local still = limit and idle() >= limit
            if occupied() then
              if still and current and not current.started and here(current) then
                M.stop_typing()
              end
              return
            end
            timer:close()
            stop()
            deferred = false
            -- That was the pause in their keys.
            if still and current then
              current.quiet = true
            end
            advance()
          end)
        )
      end
      return
    end
    if not current.quiet then
      local item = current
      return after_quiet(function()
        item.quiet = true
        advance()
      end)
    end
    local item = current
    item.started = true
    -- One that cannot be put up is refused: left as the current one, it
    -- would keep every other from being asked.
    local ok, err = pcall(item.run)
    if not ok then
      require("common.notify").new("relay").error("could not ask: " .. tostring(err))
      item.withdraw("The editor could not ask the user about this.")
    end
  end
end

--- Whether a question waits for the user to stop typing.
function M.deferred()
  return deferred and current ~= nil and not current.started
end

-- The tab of one that waits gone to, or closed from another, or its
-- answers shown in this one, or those of a form closed.
vim.api.nvim_create_autocmd({ "TabEnter", "TabClosed", "BufWinEnter", "WinClosed" }, {
  group = vim.api.nvim_create_augroup("relay.permission", { clear = true }),
  callback = function(args)
    if args.event == "TabEnter" or #queue > 0 then
      vim.schedule(advance)
    end
  end,
})

-- Who asks for `req`: the agent, or the subagent of its that does, by
-- what it was started for.
local function who(req)
  local agent = req.agent or "the agent"
  if not req.task then
    return agent
  end
  local task = vim.trim((req.task:gsub("%s+", " ")))
  if vim.fn.strchars(task) > 40 then
    task = vim.fn.strcharpart(task, 0, 39) .. "…"
  end
  return ("%s's subagent (%s)"):format(agent, task)
end

-- The tab of the conversation `req` comes from: where its last
-- question was asked.
local function tab_of(req)
  local th = req.session and require("relay.history").holding(req.session)
  return th and th.last and th.last.tab or nil
end

local function done(item)
  parked[item] = nil
  if current == item then
    current = nil
    -- The key that answered it is no reason to hold the next one.
    if item.started then
      pressed = vim.uv.now() - M.QUIET
    end
  end
  vim.schedule(advance)
end

-- Refused by the user: typing in the prompt over the answers next, to
-- say what to do instead -- where they are shown, unless `asked`.
local function said_no(asked)
  vim.schedule(function()
    require("relay").after_refusal(asked)
  end)
end

-- How long a question ignores its keys once it is up, in
-- milliseconds, and the pause in them that ends that
-- (`common.confirm.guard`): a key pressed just as it came up, or typed
-- on after, is not its answer. A
-- tool's question and an edit's review have it always, those asked as
-- the user sends a message (`relay.settle`) when they were typing.
M.GUARD = 500

-- Out of insert mode, for a question or a review about to take the
-- cursor: it is answered with keys, not typed in.
function M.stop_typing()
  if vim.fn.mode():find("^[iR]") then
    vim.cmd("stopinsert")
  end
end

-- Loads `buf`, past the swap file another nvim left for it (one that
-- crashed): `bufload` fails on it, with no SwapExists to say otherwise.
-- The user is told, for what they may have to recover.
local function load(buf)
  if vim.api.nvim_buf_is_loaded(buf) then
    return
  end
  local was = vim.o.shortmess
  vim.opt.shortmess:append("A")
  local ok, err = pcall(vim.fn.bufload, buf)
  vim.o.shortmess = was
  if not ok then
    error(err, 0)
  end
  -- Its own is then the next name free, `.swo`.
  local swap = vim.fn.swapname(buf)
  if swap ~= "" and not swap:find("%.swp$") then
    local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":t")
    require("common.notify").new("relay").warn(name .. " has another swap file: see :recover")
  end
end

-- The next mode of the conversation `req` comes from, as `<S-Tab>` in
-- the answers: its id.
local function cycle(req)
  local th = req.session and require("relay.history").holding(req.session)
  return require("relay").cycle_mode(th)
end

-- The mode of the conversation `req` comes from, as the status line
-- names it.
local function mode_name(req)
  local th = req.session and require("relay.history").holding(req.session)
  local info = th and th:info() or req.session and req.session.info or {}
  local name = M.name(info.mode or req.mode or M.mode())
  if info.agent_mode then
    name = name .. " (" .. info.agent_mode .. ")"
  end
  return name
end

-- `keys.mode` in `buf`, a question up: the conversation's mode switched
-- while it is asked, the question left as it is. `shown(name)` with the
-- mode it is in, now and after each switch.
local function mode_key(buf, req, shown)
  local key = config.keys.mode
  if buf and key and key ~= "" and vim.api.nvim_buf_is_valid(buf) then
    vim.keymap.set("n", key, function()
      cycle(req)
      shown(mode_name(req))
    end, { buffer = buf, nowait = true, silent = true, desc = "relay: switch the mode" })
  end
  shown(mode_name(req))
end

-- The mode in the footer of the question in `win`, with the key that
-- switches it.
local function mode_footer(win)
  return function(name)
    if not (win and vim.api.nvim_win_is_valid(win)) then
      return
    end
    local key = config.keys.mode
    local text = key and key ~= "" and (" mode: %s · %s to switch "):format(name, key)
      or (" mode: %s "):format(name)
    pcall(vim.api.nvim_win_set_config, win, { footer = text, footer_pos = "right" })
  end
end

-- An edit, in the diff review.
local function review(req, c, item, answer)
  -- A buffer made for a file that is not there yet goes once it is
  -- answered: nvim would ask about the file, found written behind it.
  local ours = vim.fn.bufexists(c.path) == 0 and not vim.uv.fs_stat(c.path)
  local buf = vim.fn.bufadd(c.path)
  load(buf)
  -- As it is on disk, which the edit is made on: read again during the
  -- review, it would pass for changed by the user.
  require("relay.thread").refresh()
  local function tidy()
    if ours and vim.api.nvim_buf_is_valid(buf) and #vim.fn.win_findbuf(buf) == 0 then
      pcall(vim.api.nvim_buf_delete, buf, {})
    end
  end
  if vim.bo[buf].modified then
    require("common.notify")
      .new("relay")
      .warn(("%s has unsaved changes; edit refused"):format(c.path))
    return answer(false, "The user has unsaved changes in this file. Ask them to save it first.")
  end
  local new = lines_of(c.new)
  local diff = vim.text and vim.text.diff or vim.diff
  local hunks = diff(c.old, c.new, { result_type = "indices" })
  local first = hunks[1] and math.max(1, hunks[1][3]) or 1
  local th = req.session and require("relay.history").holding(req.session)
  -- What the user says of the edit while they review it: to claude at
  -- once, which reads it as soon as the edit is accepted or not; to an
  -- agent that would have to be stopped for it, once it is done.
  local function comment(text, sent)
    local name = vim.fn.fnamemodify(c.path, ":.")
    require("relay").say(th, require("relay.prompt").comment(sent, name), text, {
      now = req.session.steer ~= nil,
      edits = req.edits,
      comment = true,
      tab = item.tab,
    })
  end
  local state = require("relay.review").open(buf, new, first, {
    guard = M.GUARD,
    -- Switched with the review left up, still to accept or not: the
    -- mode only goes for what comes next.
    mode = mode_name(req),
    on_mode = function()
      cycle(req)
      return mode_name(req)
    end,
    on_comment = th and th:busy() and comment or nil,
    title = ("relay: %s wants to edit this file"):format(who(req)),
    on_accept = function(lines)
      tidy()
      local text, input = updated(req, c, lines)
      -- An ACP agent is allowed or not, its edit not rewritten.
      if req.diff then
        if text then
          require("common.notify")
            .new("relay")
            .warn("the agent writes its own version: your changes to the proposal are not kept")
        end
        return answer(true)
      end
      answer(true, input)
    end,
    -- `q` refuses it; `R` refuses it, saying what to change instead.
    on_reject = function()
      tidy()
      answer(false, "The user refused this edit.")
    end,
    -- What to change, as a message typed while the agent waits: the
    -- refusal, and its other questions', with it as why.
    on_reply = function(text, sent)
      tidy()
      if th and th.held and th:busy() then
        return require("relay").say(th, sent, text)
      end
      answer(false, "The user refused this edit, and says: " .. sent)
    end,
  })
  item.dismiss = function()
    require("relay.review").dismiss(state)
  end
end

-- The buffer of `path`, through a link or not, where it has changes not
-- yet saved.
local function unsaved(path)
  local function real(name)
    name = vim.fs.normalize(vim.fn.fnamemodify(name, ":p"))
    return vim.uv.fs_realpath(name) or name
  end
  local want = real(path)
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(b) and vim.bo[b].modified then
      local name = vim.api.nvim_buf_get_name(b)
      if name ~= "" and real(name) == want then
        return b
      end
    end
  end
end

-- An edit of a file with unsaved changes: refused; those changes
-- saved and the edit refused so that the agent makes it again on them;
-- or those changes dropped and `go()` on with it, as the user says.
local function overwrite(req, c, buf, item, answer, go)
  local name = vim.fn.fnamemodify(c.path, ":.")
  vim.ui.select({
    "Refuse the edit",
    "Save my changes, and have it redo the edit on them",
    "Discard my changes and go on",
  }, {
    prompt = ("%s wants to edit %s, which has unsaved changes"):format(who(req), name),
  }, function(_, choice)
    -- The turn stopped meanwhile: nothing to make way for.
    if item.withdrawn then
      return
    end
    if choice == 2 then
      local ok, err = pcall(vim.api.nvim_buf_call, buf, function()
        vim.cmd("silent write")
      end)
      if not ok then
        require("common.notify").new("relay").warn("could not save " .. name .. ": " .. err)
        return answer(false, "The user has unsaved changes in this file and refused the edit.")
      end
      return answer(
        false,
        ("The user had changes of their own in %s and has saved them, so the file is not "):format(
          name
        )
          .. "what you read: read it again, then make your edit on it as it is now."
      )
    end
    if choice ~= 3 then
      return answer(false, "The user has unsaved changes in this file and refused the edit.")
    end
    if vim.api.nvim_buf_is_valid(buf) then
      vim.api.nvim_buf_call(buf, function()
        vim.cmd("silent! edit!")
      end)
    end
    go()
  end)
end

-- Asks `question` as `common.confirm` does, for `item`: dismissed by
-- another question taking its place, not by the user, it is asked
-- again after that one.
local function ask(item, question, cb, opts)
  local c = require("common.confirm")
  local win, buf
  win, buf = c.ask(question, function(choice)
    if choice == nil and c.win and c.win ~= win and not item.withdrawn then
      item.started, item.quiet, item.dismiss = nil, nil, nil
      return advance()
    end
    cb(choice)
  end, opts)
  item.dismiss = function()
    if c.win and c.win == win then
      c.cancel()
    end
  end
  -- Not only this refused: all the agent that asks is doing stopped,
  -- whichever conversation is shown.
  if buf and vim.api.nvim_buf_is_valid(buf) then
    vim.keymap.set("n", "<C-c>", function()
      require("relay").cancel(item.session)
    end, { buffer = buf, nowait = true, silent = true, desc = "relay: stop the agent" })
  end
  return win, buf
end

-- The call asked about, as long as it is, as the lines of a question
-- that wraps them rather than cut them; a command in its colours, each
-- one it chains on a line of its own, under what it may do.
local function detail(req)
  local t = require("relay.tools").describe(req, { whole = true })
  if not t.code then
    return { { { t.call, "RelayToolCall" } } }
  end
  local risk = require("relay.risk")
  local command = t.call:sub(t.code.from + 1)
  local segs = require("relay.shell").painted(command, t.code.lang)
  local call = { t.call:sub(1, t.code.from), "RelayToolCall" }
  return { { risk.verdict(risk.commands(command)) }, "", vim.list_extend({ call }, segs) }
end

-- The question in `win` as a still window of its own, without the row of
-- answers, to have in sight while something is typed under it: it
-- closes as soon as the cursor leaves it. Taken now; the function shows
-- it, and returns its window and where a prompt under it goes.
local function still(win, buf)
  local at = vim.api.nvim_win_get_config(win)
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -3, false)
  local marks = vim.api.nvim_buf_get_extmarks(buf, -1, 0, { #lines - 1, -1 }, { details = true })
  return function()
    local copy = vim.api.nvim_create_buf(false, true)
    vim.bo[copy].bufhidden = "wipe"
    vim.api.nvim_buf_set_lines(copy, 0, -1, false, lines)
    local ns = vim.api.nvim_create_namespace("relay.permission.still")
    for _, m in ipairs(marks) do
      vim.api.nvim_buf_set_extmark(copy, ns, m[2], m[3], {
        end_row = m[4].end_row,
        end_col = m[4].end_col,
        hl_group = m[4].hl_group,
      })
    end
    -- Cut where it would leave the prompt no room to grow.
    local height = math.max(math.min(#lines, vim.o.lines - at.row - 12), 1)
    local shown = vim.api.nvim_open_win(copy, false, {
      relative = "editor",
      width = at.width,
      height = height,
      row = at.row,
      col = at.col,
      style = "minimal",
      border = "rounded",
      title = at.title,
      title_pos = at.title and "center" or nil,
      focusable = false,
    })
    vim.wo[shown].wrap = false
    return shown, { row = at.row + height + 2, col = at.col, width = at.width }
  end
end

-- `choices` (`{ long, short }` each) as `common.confirm` takes them: by
-- their long names where those fit in one row, as it draws them.
local function labels(choices)
  local function named(n)
    return vim.tbl_map(function(c)
      return c[n]
    end, choices)
  end
  -- A space either side of each and three between, in the window's
  -- border and margin; the `&`s are not shown.
  local row = table.concat(named(1), (" "):rep(5)):gsub("&", "")
  return named(vim.fn.strdisplaywidth(row) + 6 <= vim.o.columns and 1 or 2)
end

-- Anything but an edit, in a question.
local function confirm(req, granted, item, answer)
  local question = req.description and req.description ~= "" and req.description
    or "May it run this?"
  local key, what = grant(req)
  local show
  -- Why not, typed under the question, which is asked again where that
  -- is dismissed. Told to the agent as a message typed over the answers
  -- while it waits would be (`M.refuse`).
  local function reply()
    local shown, at = show()
    local prompt = require("common.prompt")
    local function close()
      pcall(vim.api.nvim_win_close, shown, true)
    end
    local function again()
      close()
      if not item.withdrawn then
        item.started, item.dismiss, item.quiet = nil, nil, true
        vim.schedule(advance)
      end
    end
    local _, buf = prompt.open({
      title = ("deny · tell %s why"):format(who(req)),
      multiline = true,
      at = at,
      submit = config.keys.submit,
      newline = config.keys.newline,
      normal = config.keys.normal,
      on_cancel = again,
    }, function(text)
      if text == "" then
        return again()
      end
      close()
      local th = req.session and require("relay.history").holding(req.session)
      -- A slash would make it a command, sent once the turn is over.
      if th and th.held and th:busy() and text:sub(1, 1) ~= "/" then
        require("relay").say(th, text)
      end
      answer(false, "The user refused this, and says: " .. text)
    end)
    item.dismiss = function()
      close()
      if prompt.buf == buf then
        prompt.cancel()
      end
    end
  end
  -- Each answer, what it is called where there is little room, and what
  -- it does.
  local choices = {
    {
      "&Deny",
      "&Deny",
      function()
        answer(false, "The user refused this.")
        said_no()
      end,
    },
    { "Deny with &reply", "&Reply", reply },
    {
      "Allow &once",
      "&Once",
      function()
        answer(true)
      end,
    },
    {
      -- What is allowed is for the conversation, not the subagent alone.
      (req.task and "&Always allow %s, for all agents here" or "&Always allow %s here"):format(
        what
      ),
      ("&Always %s"):format(what),
      function()
        granted[key] = true
        answer(true)
      end,
    },
  }
  local command = command_of(req)
  if req.turn and command and require("relay.risk").reads(command) then
    table.insert(choices, 4, {
      "Allow reads this &turn",
      "Reads this &turn",
      function()
        req.turn.reads = true
        answer(true)
      end,
    })
  end
  local win, buf = ask(item, question, function(choice)
    if choice then
      return choices[choice][3]()
    end
    answer(false, "The user refused this.")
  end, {
    title = (" %s wants to run "):format(who(req)),
    detail = detail(req),
    wrap = true,
    choices = labels(choices),
    guard = M.GUARD,
  })
  mode_key(buf, req, mode_footer(win))
  show = still(win, buf)
end

local REFUSED_READ_ONLY =
  "The user's editor is in read-only mode: only reading and searching are allowed."

-- The conversation `req` comes from put in mode `id`: its thread, so
-- the status line, the agent and the next agent agree; the agent alone
-- where no thread holds it.
local function to_mode(req, id)
  local th = req.session and require("relay.history").holding(req.session)
  if th then
    th:set_mode(id)
  elseif req.session then
    req.session:set_mode(id)
    require("relay.session").changed()
  end
end

-- The modes a read-only conversation may be switched to for a call it
-- refuses, as `labels` takes them with the mode last: ask, and where
-- the agent has them accept edits and auto.
local function ways_out(req)
  local has = {}
  local modes = req.session and req.session.modes and req.session:modes()
    or require("relay.session").modes()
  for _, m in ipairs(modes) do
    has[m.id] = true
  end
  local out = { { "&Ask mode", "&Ask", "ask" } }
  if has.acceptEdits then
    table.insert(out, { "Accept &edits", "&Edits", "acceptEdits" })
  end
  if has.auto then
    table.insert(out, { "A&uto mode", "A&uto", "auto" })
  end
  return out
end

-- A call read-only mode refuses: whether to switch to another mode for
-- it, `yes(id)` if so, refused if not.
local function offer_modes(req, item, answer, yes)
  local choices = { { "&Keep read-only", "&Keep read-only" } }
  vim.list_extend(choices, ways_out(req))
  ask(item, "The conversation is read-only. Switch modes to let it run this?", function(choice)
    local id = choice and choices[choice][3]
    if id then
      to_mode(req, id)
      return yes(id)
    end
    answer(false, REFUSED_READ_ONLY)
  end, {
    title = (" %s wants to run "):format(who(req)),
    detail = detail(req),
    wrap = true,
    choices = labels(choices),
    guard = M.GUARD,
  })
end

-- Told to claude of a call it asked about before the switch to auto.
local ASK_AGAIN = "Not refused: the user has just switched the conversation to auto mode, which "
  .. "decides on tool calls itself and was not on yet when this one was made. "
  .. "Make the same call again."

--- Decides on `req` -- `{ name, kind, title, input, description, diff,
--- agent, mode, edits, turn, session }`, mode the conversation's when
--- the call was made (`session.info.mode` the one it is in now),
--- `edits` set in a turn `:RelayEdit` asked for, `turn` the one running,
--- held (`relay.session`'s `hold`) only where the user is asked,
--- `session` the agent asking -- and calls `reply(true,
--- input)` (input nil for as asked)
--- or `reply(false, why)`, once. `granted` is the conversation's own
--- table of what the user allowed for the rest of it. Returns a
--- function that withdraws the question, refusing.
function M.decide(req, granted, reply)
  req.input = type(req.input) == "table" and req.input or {}
  if reads(req) then
    reply(true)
    return function() end
  end
  local c = change(req)
  -- A turn `:RelayEdit` asked for is not read-only: the edit reviewed,
  -- anything else asked.
  local asked_in = req.mode or M.mode()
  local mode = asked_in
  -- The conversation's mode now: it may be switched while the call
  -- waits behind other questions.
  local function refresh()
    mode = req.session and req.session.info and req.session.info.mode or mode
    if mode == "read" and req.edits then
      mode = "ask"
    end
  end
  refresh()
  -- Switched to auto since: claude's auto mode decides on a call as it
  -- is made, so this one goes back to be made again. Not the plan put
  -- to the user, which has no place out of plan mode.
  local function outdated()
    return mode == "auto" and asked_in ~= "auto" and req.name ~= "ExitPlanMode"
  end
  if outdated() then
    reply(false, ASK_AGAIN)
    return function() end
  end
  local key = grant(req)
  -- Allowed before by the user: for the conversation, or with all that
  -- only reads for the turn.
  local function allowed()
    if mode == "read" or c then
      return false
    end
    local command = req.turn and req.turn.reads and command_of(req)
    return granted[key] or command and require("relay.risk").reads(command)
  end
  if allowed() then
    reply(true)
    return function() end
  end
  -- Nothing to ask: not held for the user to stop typing, or come to
  -- its tab.
  if c and mode == "acceptEdits" and not unsaved(c.path) then
    require("relay.lsp").wrote(c.path)
    reply(true)
    return function() end
  end

  local item = { tab = tab_of(req), session = req.session, agent = req.agent }
  local release = req.turn and require("relay.session").hold(req.turn)
  local answered = false
  local function answer(ok, arg)
    if answered then
      return
    end
    answered = true
    if release then
      release()
    end
    if ok and c then
      require("relay.lsp").wrote(c.path)
    end
    reply(ok, arg)
    done(item)
  end
  local function go()
    if c and mode == "acceptEdits" then
      answer(true)
    elseif c then
      review(req, c, item, answer)
    else
      confirm(req, granted, item, answer)
    end
  end
  item.run = function()
    if answered then
      return done(item)
    end
    refresh()
    if outdated() then
      return answer(false, ASK_AGAIN)
    end
    -- By the answer to one asked before it, perhaps.
    if allowed() then
      return answer(true)
    end
    if mode == "read" then
      return offer_modes(req, item, answer, function(id)
        mode = id
        item.run()
      end)
    end
    local buf = c and unsaved(c.path)
    if buf then
      return overwrite(req, c, buf, item, answer, go)
    end
    go()
  end
  -- Taken back, refused for `why`: answered first, so that what the
  -- dismissed question says as it closes is not taken for the answer.
  item.withdraw = function(why)
    if answered then
      return
    end
    for i, q in ipairs(queue) do
      if q == item then
        table.remove(queue, i)
      end
    end
    item.withdrawn = true
    answer(false, why)
    mark()
    if item.dismiss then
      item.dismiss()
    end
  end
  table.insert(queue, item)
  advance()
  return function()
    item.withdraw("The turn was stopped.")
  end
end

--- Puts the agent's questions to the user (claude's AskUserQuestion,
--- `req.input` its input) as a form (`relay.question`) docked in the
--- answers, in turn with the other questions, the turn held meanwhile so that nothing queued
--- is sent before it is answered. `reply(true, input)` with the input
--- and the answers, `reply(false, why)` where the form is dismissed;
--- whatever the mode, a question being no tool that changes anything.
--- Returns a function that withdraws it.
function M.question(req, reply)
  req.input = type(req.input) == "table" and req.input or {}
  local item = { tab = tab_of(req), session = req.session, agent = req.agent }
  local release = req.turn and require("relay.session").hold(req.turn)
  local answered = false
  local function answer(ok, arg)
    if answered then
      return
    end
    answered = true
    if release then
      release()
    end
    reply(ok, arg)
    done(item)
  end
  item.run = function()
    if answered then
      return done(item)
    end
    M.stop_typing()
    local question = require("relay.question")
    local th = req.session and require("relay.history").holding(req.session)
    local conv = th and th.answers or require("relay.answer").current()
    item.away = function()
      return question.away(conv)
    end
    item.dismiss = question.open(req.input, who(req), function(answers)
      if not answers then
        return answer(false, "The user dismissed the question without answering.")
      end
      answer(true, { questions = req.input.questions, answers = answers })
    end, conv)
  end
  item.withdraw = function(why)
    if answered then
      return
    end
    for i, q in ipairs(queue) do
      if q == item then
        table.remove(queue, i)
      end
    end
    item.withdrawn = true
    answer(false, why)
    mark()
    if item.dismiss then
      item.dismiss()
    end
  end
  table.insert(queue, item)
  advance()
  return function()
    item.withdraw("The turn was stopped.")
  end
end

-- What the user is asked, or is to be: put to them or not yet.
local function asked()
  local items = vim.list_extend(vim.tbl_keys(parked), { current })
  return vim.list_extend(items, queue)
end

--- Withdraws all that `session`, stopped, asks of the user.
function M.stop(session)
  for _, item in ipairs(asked()) do
    if item.session == session then
      item.withdraw("The turn was stopped.")
    end
  end
end

--- Refuses what `session` is waiting on the user for, telling it
--- `message` the user typed meanwhile as why: the agent reads it in
--- the turn, as Claude Code's "tell it what to do instead". Only once
--- a question of it has been put to the user: one held while they
--- typed was never seen, and the message is not its answer. Whether
--- anything was refused.
function M.refuse(session, message)
  local items, seen = {}, false
  for _, item in ipairs(asked()) do
    if item.session == session then
      table.insert(items, item)
      seen = seen or item.started == true
    end
  end
  if not seen then
    return false
  end
  for _, item in ipairs(items) do
    item.withdraw("The user refused this, and says: " .. message)
  end
  return #items > 0
end

return M
