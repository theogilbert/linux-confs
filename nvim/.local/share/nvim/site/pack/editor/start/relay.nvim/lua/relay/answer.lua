-- The answers to `:RelayAsk`, one markdown buffer for all of them,
-- newest at the bottom, so earlier ones stay to scroll back to.
local config = require("relay.config")
local notify = require("common.notify").new("relay")
local tools = require("relay.tools")
local usage = require("relay.usage")

local M = {}

local NAME = "relay://answers"
-- The fold level of each row, in 'foldexpr' terms: ">1" where a fold
-- starts (a tool's call, thinking's header, the line over a run of
-- tools), "1" in it; ">2" and "2" for a tool's in a run. Kept with the
-- lines as they are written, and the windows' folds made from it; by
-- buffer, a conversation each.
local levels_of = {}
local function levels_in(buf)
  levels_of[buf] = levels_of[buf] or {}
  return levels_of[buf]
end
-- Defined with the folds, called where a window is made before them.
local build_folds
-- The cursor in the answers kept above the question being typed over
-- them (`M.draft`), defined with it.
local clear_of_draft, at_end_of, pin_end, resized, make_room, note_scroll
-- At most this many lines of a tool's output are shown under it.
-- Each step of a plan, by its state: its box and colour.
local PLAN = {
  pending = { "☐", "RelayPlanPending" },
  in_progress = { "◐", "RelayPlanActive" },
  completed = { "☑", "RelayPlanDone" },
}

local OUTPUT = 20
-- And the characters of each of those lines.
local OUTPUT_COLUMNS = 500
local ns = vim.api.nvim_create_namespace("relay.answer")
-- The spinner before the waiting line: drawn, not text, so turning it
-- touches no line and the line reads the same in the buffer.
local SPINNER = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
M.SPINNER = SPINNER
-- How often it turns, in milliseconds.
local SPIN_MS = 100
-- What streams is drawn at most this often, in milliseconds: nvim parses
-- the pane again after each draw, which costs more than the draw. A turn
-- slow to draw is drawn less often, never later than `LATEST_MS`.
local DRAW_MS, LATEST_MS = 100, 250

-- A question stands out more until its answer is in: in bold, then
-- plain. `default`, so a colorscheme or the user can set their own.
-- The reference under it is italic, in the colour of a comment, and the
-- line that says what is being waited for is a comment.
local refs_ns = vim.api.nvim_create_namespace("relay.answer.refs")
-- The icon before a prompt (`answer.icons`), in its action's colour.
local icons_ns = vim.api.nvim_create_namespace("relay.answer.icons")
local ICON_GROUPS = { ask = "RelayIconAsk", edit = "RelayIconEdit" }

local hl = require("common.hl")
hl.define({
  -- The header over the pane: the conversations, the one shown first
  -- among equals, and one working or waiting on the user marked.
  RelayHeader = { link = "TabLineFill" },
  RelayHeaderCurrent = { link = "TabLineSel" },
  RelayHeaderOther = { link = "TabLine" },
  RelayHeaderWorking = { link = "DiagnosticInfo" },
  RelayHeaderWaiting = { link = "DiagnosticWarn" },
  -- The prompt in fork mode: what it sends goes to a fork; in new
  -- mode, to a new conversation.
  RelayForkMode = { link = "DiagnosticWarn" },
  RelayNewMode = { link = "DiagnosticInfo" },
  -- The question being typed: its own background, the text as typed.
  RelayDraft = { link = "CursorLine" },
  RelayDraftPrompt = { link = "Comment" },
  RelayDraftHint = { link = "Comment" },
  -- A prompt answered stands apart from the answers under it, in a
  -- colour that is not an error's nor bold; the icon before it says
  -- which action sent it.
  RelayQuestion = { link = "Special" },
  RelayIconAsk = { link = "DiagnosticInfo" },
  RelayIconEdit = { link = "DiagnosticWarn" },
  -- The line that says what is waited for, set apart from the prompt
  -- above it.
  RelayWaiting = { link = "DiagnosticInfo" },
  -- The same line while it waits on the user, asked whether a tool may
  -- run: a bright orange, bold, so it is not missed.
  RelayWaitingUser = { fg = "#ff8700", ctermfg = 208, bold = true },
  -- The same under a message queued, which waits for its turn.
  RelayQueued = { link = "DiagnosticWarn" },
  RelayError = { link = "DiagnosticError" },
  -- What the agent warned of, on its own line above the answer.
  RelayWarning = { link = "DiagnosticWarn" },
  -- A tool it called: an empty circle while it runs, green once it
  -- succeeded, red where it failed; the call and what it gave dim, so
  -- the answer is what stands out, but a command in its colours.
  RelayToolRunning = { link = "Comment" },
  RelayToolDone = { link = "DiagnosticOk" },
  RelayToolFailed = { link = "DiagnosticError" },
  RelayToolCall = { link = "Comment" },
  RelayToolResult = { link = "Comment" },
  RelayCommand = { link = "Special" },
  -- The key that copies a code block, at the end of its opening fence.
  RelayCopyHint = { link = "DiagnosticVirtualTextHint" },
  -- An edit's change, unfolded: the lines it took out and put in.
  RelayDiffAdd = { link = "DiffAdd" },
  RelayDiffDelete = { link = "DiffDelete" },
  -- What it thought before answering, folded under its header.
  RelayThinking = { link = "Comment" },
  -- The agent's plan: its title, and each step by its state.
  RelayPlan = { link = "Title" },
  RelayPlanPending = { link = "Normal" },
  RelayPlanActive = { link = "DiagnosticInfo" },
  RelayPlanDone = { link = "Comment" },
  -- The files a turn changed: its title, each file's status and the
  -- lines it added and removed; a file put back, dim.
  RelayChanges = { link = "Title" },
  RelayChangeAdded = { link = "Added" },
  RelayChangeModified = { link = "Changed" },
  RelayChangeDeleted = { link = "Removed" },
  RelayChangeReverted = { link = "Comment" },
  -- How long an answer took, under it; what the account has left, in
  -- the winbar.
  RelayFooter = { link = "Comment" },
  RelayUsage = { link = "Comment" },
  RelayUsageWarn = { link = "DiagnosticWarn" },
  RelayUsageError = { link = "DiagnosticError" },
  -- How much of the context the conversation fills: yellow past 70%,
  -- red past 90%.
  RelayContext = { link = "RelayUsage" },
  RelayContextWarn = { link = "DiagnosticWarn" },
  RelayContextError = { link = "DiagnosticError" },
  RelayStatus = { link = "StatusLine" },
  RelayStatusAgent = { link = "StatusLine" },
  RelayStatusMode = { link = "StatusLine" },
  -- Each mode in the colour Claude Code shows it in: accept edits
  -- purple, plan teal, auto yellow; read-only dim, ask plain.
  RelayStatusModeRead = { link = "Comment" },
  RelayStatusModeAsk = { link = "RelayStatusMode" },
  RelayStatusModeAcceptEdits = { fg = "#af87ff", ctermfg = 141 },
  RelayStatusModePlan = { fg = "#48968c", ctermfg = 30 },
  RelayStatusModeAuto = { link = "DiagnosticWarn" },
  -- Claude's sandbox for its commands, where it is on.
  RelayStatusSandbox = { link = "RelayStatusMode" },
})
-- The group a mode is drawn in, by its id; another agent's own modes
-- in `RelayStatusMode`.
local MODE_GROUPS = {
  read = "RelayStatusModeRead",
  ask = "RelayStatusModeAsk",
  acceptEdits = "RelayStatusModeAcceptEdits",
  plan = "RelayStatusModePlan",
  auto = "RelayStatusModeAuto",
}
-- A question not answered yet: an answered one's colour in bold, which
-- a link cannot say, so that the one being answered is the one seen.
hl.watch("relay.question_pending", function()
  vim.api.nvim_set_hl(0, "RelayQuestionPending", {
    default = true,
    fg = hl.get("RelayQuestion", "fg"),
    ctermfg = hl.get("RelayQuestion", "ctermfg"),
    bold = true,
  })
end)

-- A question queued behind the answer being written: dim and in
-- italics, not to be taken for the one being answered.
hl.watch("relay.question_queued", function()
  vim.api.nvim_set_hl(0, "RelayQuestionQueued", {
    default = true,
    fg = hl.get("Comment", "fg"),
    ctermfg = hl.get("Comment", "ctermfg"),
    italic = true,
  })
end)

-- A comment's colour in italics, which a link cannot say: worked out
-- again for every colorscheme.
hl.watch("relay.reference", function()
  vim.api.nvim_set_hl(
    0,
    "RelayReference",
    { default = true, fg = hl.get("Comment", "fg"), italic = true }
  )
end)

-- A question whose answer was stopped, and what it said before: a
-- grey with some of the error's red in it, worked out from both.
hl.watch("relay.cancelled", function()
  vim.api.nvim_set_hl(0, "RelayCancelled", {
    default = true,
    fg = hl.mix(hl.get("Comment", "fg"), hl.get("DiagnosticError", "fg"), 0.45),
  })
end)

-- A code block, its fences with it: a ground a little off the
-- background, so the code stands apart from the prose round it.
-- `ColorColumn` where there is no background to work from.
hl.watch("relay.code", function()
  local bg, fg = hl.get("Normal", "bg"), hl.get("Normal", "fg")
  if bg and fg then
    vim.api.nvim_set_hl(0, "RelayCodeBlock", { default = true, bg = hl.mix(bg, fg, 0.07) })
  else
    vim.api.nvim_set_hl(0, "RelayCodeBlock", { default = true, link = "ColorColumn" })
  end
end)

-- Where each reference under a question points, by its mark's id.
local refs = {}
-- Each question's section, by the id of the mark over the question.
local quote_ns = vim.api.nvim_create_namespace("relay.answer.quotes")
local sections = {}
-- The key of mark `id` in `buf` in those: a mark's id is its buffer's.
local function mark_key(buf, id)
  return buf .. ":" .. id
end
local reply, copy, revert

-- A window for the code a reference points at: the one the question
-- was asked from while it is there, else any other in the tab, else a
-- new split.
local function code_window(answers, origin)
  if
    origin
    and vim.api.nvim_win_is_valid(origin)
    and vim.api.nvim_win_get_buf(origin) ~= answers
  then
    return origin
  end
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_get_buf(w) ~= answers and vim.api.nvim_win_get_config(w).relative == "" then
      return w
    end
  end
  vim.cmd("leftabove vsplit")
  return vim.api.nvim_get_current_win()
end

-- A collapsed paste as a message shows it, `[Pasted text #1 +42
-- lines]` (`common.paste`).
local PASTED = "%[Pasted [^%]]-%]"

--- The pastes collapsed in `shown` (as the answers show a message),
--- what each stands for in `sent` (as it was sent, expanded):
--- `{ { shown, text } }`, in order; nil where it has none or they do
--- not line up.
function M.pastes_of(shown, sent)
  local pattern, names, at = "^", {}, 1
  for a, name, b in shown:gmatch("()(" .. PASTED .. ")()") do
    pattern = pattern .. vim.pesc(shown:sub(at, a - 1)) .. "(.-)"
    table.insert(names, name)
    at = b
  end
  if #names == 0 then
    return nil
  end
  local texts = { sent:match(pattern .. vim.pesc(shown:sub(at)) .. "$") }
  if #texts ~= #names then
    return nil
  end
  local out = {}
  for i, name in ipairs(names) do
    table.insert(out, { shown = name, text = texts[i] })
  end
  return out
end

-- Defined with the line breaking further down.
local unquoted

-- The pasted text a collapsed paste at the cursor stands for, in a
-- hover; pressed again, into it. False where there is none. `start`
-- is the row the section's question starts on: a placeholder wider
-- than the pane is broken over two rows of it, found in the question
-- the rows were broken from.
local function show_paste(buf, row, section, start)
  local pasted = section and section.pasted
  if not pasted then
    return false
  end
  local col = vim.api.nvim_win_get_cursor(0)[2] + 1
  local line = start and section.question and unquoted(section.question, buf, row - start, col)
  if line then
    line, col = line.text, line.col
  else
    line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ""
  end
  for a, name, b in line:gmatch("()(" .. PASTED .. ")()") do
    if col >= a and col < b then
      for _, p in ipairs(pasted) do
        if p.shown == name then
          -- As the prompt shows one: what is in the file, for one put
          -- into a file.
          require("common.paste").show(p)
          return true
        end
      end
    end
  end
  return false
end

-- The command a tool ran, under the cursor, in a hover: coloured and
-- broken where it chains another, as the question whether it may run
-- shows it, rather than cut to the line. Pressed again, into it.
local command_hover = nil
local function show_command(buf, row, section)
  local command, tool
  if section and section.command_at then
    command, tool = section.command_at(row)
  end
  if not command then
    return false
  end
  command_hover = command_hover or require("common.hover").new()
  local key = buf .. ":" .. row .. ":" .. command
  if command_hover:enter(key) then
    return true
  end
  local shell = require("relay.shell")
  local lines, marks = shell.lines(shell.painted(command, "bash"))
  command_hover:open(
    lines,
    { key = key, title = tool ~= "" and " " .. tool .. " " or nil, marks = marks }
  )
  return true
end

-- What a turn changed, from its summary, in a hover: the diff of the
-- file under the cursor, or of every file from the line over them --
-- to read it where it is rather than in a tab of its own. Pressed
-- again, into it.
local change_hover = nil
local function show_change(buf, row, section)
  local at = section and section.change_at and section.change_at(row)
  if not at then
    return false
  end
  change_hover = change_hover or require("common.hover").new()
  local key = buf .. ":" .. row .. ":" .. at.change.after .. ":" .. (at.path or "")
  if change_hover:enter(key) then
    return true
  end
  local lines = require("relay.changes").patch(at.change, at.path)
  if #lines == 0 then
    notify.warn("no difference left to show")
    return true
  end
  local n = #at.change.files
  local title = at.path or ("%d file%s changed"):format(n, n == 1 and "" or "s")
  change_hover:open(lines, { key = key, title = " " .. title .. " ", filetype = "diff" })
  return true
end

-- `<C-]>` on a reference goes to the code it names, on a collapsed
-- paste shows what was pasted; anywhere else it is the tag jump it
-- always was.
local function jump()
  local buf = vim.api.nvim_get_current_buf()
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  do
    local found = vim.api.nvim_buf_get_extmarks(buf, quote_ns, { row, -1 }, { 0, 0 }, { limit = 1 })
    local section = found[1] and sections[mark_key(buf, found[1][1])]
    if show_paste(buf, row, section, found[1] and found[1][2]) then
      return
    end
  end
  local ref
  for _, m in ipairs(vim.api.nvim_buf_get_extmarks(buf, refs_ns, { row, 0 }, { row, -1 }, {})) do
    ref = ref or refs[mark_key(buf, m[1])]
  end
  -- ...or a file a tool read, on that tool's line.
  if not ref then
    local found = vim.api.nvim_buf_get_extmarks(buf, quote_ns, { row, -1 }, { 0, 0 }, { limit = 1 })
    local section = found[1] and sections[mark_key(buf, found[1][1])]
    -- ...or the files a turn changed: one compared with how it was
    -- before, or the whole of them as a diff.
    local at = section and section.change_at and section.change_at(row)
    if at then
      local changes = require("relay.changes")
      if at.path then
        changes.open(at.change, at.path)
      else
        changes.show(at.change)
      end
      return
    end
    ref = section and section.ref_at and section.ref_at(row)
  end
  if not ref then
    local ok, err = pcall(vim.cmd, "normal! \29")
    if not ok then
      vim.notify((err:gsub("^Vim[^:]*:", "")), vim.log.levels.ERROR)
    end
    return
  end
  local win = code_window(buf, ref.origin)
  vim.api.nvim_set_current_win(win)
  local target = vim.fn.bufnr(ref.file)
  if target ~= -1 and vim.api.nvim_buf_is_valid(target) then
    vim.api.nvim_win_set_buf(win, target)
  else
    vim.cmd.edit(vim.fn.fnameescape(ref.file))
  end
  local count = vim.api.nvim_buf_line_count(0)
  vim.api.nvim_win_set_cursor(win, { math.min(ref.line, count), 0 })
  vim.cmd("normal! zz")
end

-- Set while `M.reset` wipes the buffers, so the conversations on disk
-- stay.
local resetting = false

-- The conversations, a buffer each, in the order they began, and by
-- buffer `{ thread }`, the thread that goes on in it once there is one.
local order, convs = {}, {}
-- The conversation shown last, for a tab that has shown none.
local last_used

local function is_answers(buf)
  return buf ~= nil and vim.api.nvim_buf_is_valid(buf) and vim.b[buf].relay_answers == true
end

-- The list of agents (`relay.agents`), shown in the pane in place of a
-- conversation.
local function is_list(buf)
  return vim.b[buf].relay_agents == true
end

--- The window showing a conversation in tab `tab` (this one by
--- default), or the list of them; -1 where there is none.
function M.pane(tab)
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(tab or 0)) do
    local buf = vim.api.nvim_win_get_buf(w)
    if vim.api.nvim_win_get_config(w).relative == "" and (is_answers(buf) or is_list(buf)) then
      return w
    end
  end
  return -1
end

-- The name of a new conversation's buffer: `relay://answers` for the
-- first, `relay://answers/2` and on for the others. One of that name
-- not made here (a session restored, say), plain text anyone could
-- type in, is put out of the way.
local function free_name()
  local n = 1
  while true do
    local name = n == 1 and NAME or (NAME .. "/" .. n)
    local buf = vim.fn.bufnr(name)
    if buf ~= -1 and vim.api.nvim_buf_get_name(buf) ~= name then
      buf = -1
    end
    if buf == -1 or not vim.api.nvim_buf_is_valid(buf) then
      return name
    end
    if not vim.b[buf].relay_answers then
      pcall(vim.api.nvim_buf_delete, buf, { force = true })
      return name
    end
    n = n + 1
  end
end

-- A new conversation's buffer, empty.
local function make()
  local name = free_name()
  local buf = vim.api.nvim_create_buf(false, true)
  levels_of[buf] = {}
  vim.api.nvim_buf_set_name(buf, name)
  table.insert(order, buf)
  convs[buf] = {}
  vim.b[buf].relay_answers = true
  vim.bo[buf].bufhidden = "hide"
  vim.bo[buf].filetype = "markdown"
  vim.bo[buf].modifiable = false
  -- What a wrapped line hangs under: a question's `> ` (and its icon),
  -- a bullet or a number, a step of a plan, a tool's call.
  vim.bo[buf].formatlistpat = [[^\s*\(> \(\S \)\=\|[-*+•☐☑◐●○]\s\+\|\d\+[.)]\s\+\)]]
  -- Bound with `common.help`, so `g?` lists them as they are. Typing
  -- in it answers back: every key that would start insert mode starts
  -- a reply instead, listed on the reply key's line.
  local help = require("common.help")
  local INSERT = { "i", "a", "o", "I", "A", "O" }
  local REPLY = "reply to the answer under the cursor, in its thread"
  local bindings = help.bind(buf, {
    {
      config.keys.reply,
      function()
        reply()
      end,
      REPLY,
    },
    {
      INSERT,
      function()
        reply()
      end,
      "the same: typing here answers back",
    },
    {
      "<C-c>",
      function()
        require("relay").cancel()
      end,
      "stop all the agent is doing",
    },
    {
      config.keys.mode,
      function()
        require("relay").cycle_mode()
      end,
      "next mode for the conversation: read-only, ask, ...",
    },
    {
      config.keys.steer,
      function()
        require("relay").send_queued()
      end,
      "send the messages queued now, while it answers",
    },
    {
      config.keys.copy,
      function()
        copy()
      end,
      "copy the code block or command under the cursor, else the answer's nearest",
    },
    {
      config.keys.copy_line,
      function()
        copy(true)
      end,
      "copy the line of code or command under the cursor",
    },
    {
      "K",
      function()
        local row = vim.api.nvim_win_get_cursor(0)[1] - 1
        local found = vim.api.nvim_buf_get_extmarks(
          buf,
          quote_ns,
          { row, -1 },
          { 0, 0 },
          { limit = 1 }
        )
        local section = found[1] and sections[mark_key(buf, found[1][1])]
        if
          not show_paste(buf, row, section, found[1] and found[1][2])
          and not show_command(buf, row, section)
          and not show_change(buf, row, section)
        then
          vim.cmd("normal! K")
        end
      end,
      "on a [Pasted text], what was pasted; on a tool, its command; on a change, its diff",
    },
    {
      "<C-]>",
      jump,
      "on a path:line or a Read, go to the code; on the files a turn changed, their diff;"
        .. " on a [Pasted text], what was pasted",
    },
    {
      config.keys.revert,
      function()
        revert()
      end,
      "on the files a turn changed, put them (or the one) back as they were",
    },
    {
      config.keys.approvals,
      function()
        require("relay.approvals").show()
      end,
      "what copilot runs here without asking: its own saved approvals",
    },
    {
      config.keys.hide,
      function()
        M.hide()
      end,
      "close the window, the conversations kept",
    },
    {
      config.keys.close,
      function()
        M.close()
      end,
      "end the conversations and forget them",
    },
    {
      config.keys.next_conversation,
      function()
        M.step(vim.v.count1)
      end,
      "next conversation",
    },
    {
      config.keys.prev_conversation,
      function()
        M.step(-vim.v.count1)
      end,
      "previous conversation",
    },
    {
      config.keys.list_conversations,
      function()
        require("relay.agents").toggle()
      end,
      "list the agents in the pane, to go over them or show one",
    },
    {
      config.keys.fork_conversation,
      function()
        require("relay").fork()
      end,
      "fork the conversation, to go on apart from it",
    },
    {
      config.keys.new_conversation,
      function()
        require("relay").new()
      end,
      "new conversation, apart from the others",
    },
    {
      "]p",
      function()
        M.step_prompt(1)
      end,
      "next prompt",
    },
    {
      "[p",
      function()
        M.step_prompt(-1)
      end,
      "previous prompt",
    },
  }, { help = false, prefix = "relay: " })
  local opts = {
    title = " relay answers ",
    extra = {
      { key = "zo zc za", desc = "open, close, toggle the tool call or thinking under the cursor" },
      { key = "zR zM", desc = "open, close them all" },
      { key = "<Esc>", desc = "close the answer to a /btw" },
    },
  }
  -- The reply key and the insert keys on one line: `r or i a o I A O`.
  local rows = {}
  for _, b in ipairs(bindings) do
    if b[1] == INSERT then
      local keys = table.concat(INSERT, " ")
      local key = config.keys.reply
      table.insert(rows, { key and key ~= "" and (key .. " or " .. keys) or keys, nil, REPLY })
    elseif b[3] ~= REPLY then
      table.insert(rows, b)
    end
  end
  help.bind(buf, {
    {
      "g?",
      function()
        help.show(rows, opts)
      end,
      "these keys",
    },
  }, { help = false, prefix = "relay: " })
  -- Never typed in: insert mode got into some other way than its keys
  -- (a plugin, a mode kept from a window closed) left at once, for
  -- the prompt.
  vim.api.nvim_create_autocmd("InsertEnter", {
    buffer = buf,
    callback = function()
      vim.schedule(function()
        if vim.api.nvim_get_current_buf() == buf then
          vim.cmd("stopinsert")
          reply()
        end
      end)
    end,
  })
  -- Never scrolled past its end, whatever scrolled it (a fold opened
  -- near the end, `zt`): the window filled down to the last line and
  -- the room under it, the cursor where it was.
  local function fill()
    local pinned = false
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
      note_scroll(win)
      vim.api.nvim_win_call(win, function()
        local top = vim.fn.line("w0")
        if top == 1 then
          return
        end
        local used = vim.api.nvim_win_text_height(win, { start_row = top - 1 }).all
        -- The text's rows, the header's not counted.
        if used >= vim.fn.winheight(win) then
          return
        end
        pin_end(win)
        pinned = true
      end)
    end
    return pinned
  end
  vim.api.nvim_create_autocmd("WinScrolled", {
    group = vim.api.nvim_create_augroup("relay.answer.fill." .. buf, { clear = true }),
    callback = function()
      if not vim.api.nvim_buf_is_valid(buf) then
        return true
      end
      -- nvim takes the window to be where it was before this put it
      -- back, and has no event for a scroll to there again: looked at
      -- once more, which has it see where the window is too.
      if fill() then
        vim.schedule(function()
          if vim.api.nvim_buf_is_valid(buf) then
            fill()
          end
        end)
      end
      -- Nor its cursor left under the prompt by a scroll that did not
      -- move it (`<C-y>`, `zb`), or by the pane resized.
      local pane = M.pane(0)
      if pane ~= -1 and vim.api.nvim_win_get_buf(pane) == buf then
        if resized(pane) then
          make_room(buf)
        else
          clear_of_draft(pane)
        end
      end
    end,
  })
  -- Its cursor never under the question being typed over it.
  vim.api.nvim_create_autocmd("CursorMoved", {
    buffer = buf,
    callback = function()
      clear_of_draft(vim.api.nvim_get_current_win())
    end,
  })
  -- Whether it was left at its end, closed: shown again, it is there
  -- still, whatever was written meanwhile.
  vim.api.nvim_create_autocmd("BufWinLeave", {
    buffer = buf,
    callback = function()
      local win = vim.fn.bufwinid(buf)
      if win ~= -1 then
        local row = vim.api.nvim_win_get_cursor(win)[1]
        vim.b[buf].relay_at_end = row == vim.api.nvim_buf_line_count(buf)
      end
    end,
  })
  -- Its thread's agent goes with the buffer, and so does the
  -- conversation kept for the next session -- but not when it is wiped
  -- by the editor leaving, or by `M.reset`.
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    callback = function()
      local th = convs[buf] and convs[buf].thread
      convs[buf], levels_of[buf] = nil, nil
      for i, b in ipairs(order) do
        if b == buf then
          table.remove(order, i)
          break
        end
      end
      M.refresh_list()
      if th and th.agent then
        pcall(th.agent.close, th.agent)
      end
      if th and vim.v.exiting == vim.NIL and not resetting then
        require("relay.history").forget(th)
      end
    end,
  })
  -- Its answers drawn again to the pane's new width, once it has
  -- stopped changing: shown first, or resized.
  local width, settling
  vim.api.nvim_create_autocmd({ "WinResized", "VimResized", "BufWinEnter" }, {
    group = vim.api.nvim_create_augroup("relay.answer.resize." .. buf, { clear = true }),
    callback = function()
      settling = settling or vim.uv.new_timer()
      settling:stop()
      settling:start(
        100,
        0,
        vim.schedule_wrap(function()
          local pane = vim.fn.bufwinid(buf)
          if pane == -1 or vim.api.nvim_win_get_width(pane) == width then
            return
          end
          local first = width == nil
          width = vim.api.nvim_win_get_width(pane)
          -- Drawn at this width already, the first time it is shown.
          if first and vim.api.nvim_buf_line_count(buf) <= 1 then
            return
          end
          local ended = at_end_of(pane)
          for _, section in pairs(sections) do
            if section.buf == buf and section.redraw then
              section.redraw()
            end
          end
          if ended and not at_end_of(pane) then
            pin_end(pane)
          end
          clear_of_draft(pane)
        end)
      )
    end,
  })
  return buf
end

-- Thread `th` as the one conversation `buf` goes on with.
local function bind(buf, th)
  convs[buf].thread = th
  th.answers = buf
end

--- The conversation of tab `tab`: the one its pane shows, else the one
--- it showed last (or gone to in the list of agents), else the one
--- shown last anywhere; nil where there is none.
function M.selected(tab)
  local pane = M.pane(tab)
  local shown = pane ~= -1 and vim.api.nvim_win_get_buf(pane) or nil
  for _, buf in ipairs({ shown or false, vim.t[tab].relay_conv or false, last_used or false }) do
    if buf and is_answers(buf) then
      return buf
    end
  end
  for i = #order, 1, -1 do
    if is_answers(order[i]) then
      return order[i]
    end
  end
end

-- Whether this tab's pane shows the list of agents.
local function listing()
  local pane = M.pane(0)
  return pane ~= -1 and is_list(vim.api.nvim_win_get_buf(pane))
end

M.listing = listing

-- The list of agents drawn again, where it is shown.
function M.refresh_list()
  vim.schedule(function()
    require("relay.agents").refresh()
  end)
end

-- The conversation of this tab (`M.selected`). With `create`, the
-- conversations of the last session put back the first time, each in
-- a buffer of its own, and an empty one made where there are none.
local function current(create)
  local buf = M.selected(0)
  if buf or not create then
    return buf
  end
  for _, saved in ipairs(require("relay.history").restore()) do
    buf = make()
    bind(buf, saved.thread)
    M.replay(saved.thread, saved.entries, { quiet = true })
  end
  return buf or make()
end

-- The conversation thread `th` goes on in: its own, else this tab's,
-- unless that one goes on with another thread, when a new one is made.
local function conversation_of(th)
  if th and is_answers(th.answers) then
    return th.answers
  end
  local buf = current(true)
  if th then
    if convs[buf].thread and convs[buf].thread ~= th then
      buf = make()
    end
    bind(buf, th)
  end
  return buf
end

--- The conversations, in the order they began: `{ buf, thread }` each.
function M.conversations()
  local out = {}
  for _, buf in ipairs(order) do
    if is_answers(buf) then
      table.insert(out, { buf = buf, thread = convs[buf].thread })
    end
  end
  return out
end

--- Shows `entries` (`{ question, answer, label, file, line, items,
--- error }`) as the sections of thread `th`, answered already: with
--- the tools called between the text where `items` has them, and as
--- stopped or failed where there is an `error`. Its conversation is
--- shown after, unless `opts.quiet`.
function M.replay(th, entries, opts)
  for _, e in ipairs(entries) do
    local section = M.start(e.question, {
      pasted = e.pasted,
      label = e.label,
      file = e.file,
      line = e.line,
      thread = th,
      after = th.last,
      restored = true,
      own = e.own,
    })
    if type(e.items) == "table" then
      section.restore(e.items)
    end
    if e.error then
      section.fail(e.error)
    else
      section.done(e.answer ~= "" and e.answer or "…")
    end
    table.insert(th.sections, section)
    th.last = section
  end
  if not (opts and opts.quiet) and is_answers(th.answers) then
    M.show(th.answers)
  end
end

-- The pane's status line, in place of the buffer's name: who answers
-- and in what mode, then what the conversation has used and what the
-- account has left. In the header too where the status line is global
-- (`laststatus=3`).
local STATUS = "%{%v:lua.require'relay.answer'.statusline()%}"
-- Its header (the window bar): the conversations by name.
local HEADER = "%{%v:lua.require'relay.answer'.header()%}"
local function redraw()
  vim.schedule(function()
    pcall(vim.cmd.redrawstatus, { bang = true })
  end)
end
usage.on_change(redraw)
require("relay.session").on_change(redraw)
require("relay.session").on_change(M.refresh_list)

-- The pane's window options. Not wrapped: what is written in it is
-- broken to its width but for code, which scrolls sideways. No gutter
-- beside it. Each tool call and thinking folded to its first line,
-- drawn as it is (`foldtext` empty), until opened.
local function pane_options()
  return {
    wrap = false,
    linebreak = true,
    -- Were it wrapped: a question's lines, and a list item's, under
    -- their text rather than under the `> ` or the bullet.
    breakindent = true,
    breakindentopt = "list:-1",
    -- Set again on each conversation shown in the pane: a buffer new
    -- to a window takes the global values, line numbers and all.
    number = false,
    relativenumber = false,
    signcolumn = "no",
    foldcolumn = "0",
    statuscolumn = "",
    statusline = STATUS,
    winbar = HEADER,
    -- Made by hand from `levels` (`build_folds`): an 'foldexpr' is not
    -- worked out again in insert mode, which the prompt over the
    -- answers mostly is, and the answers came unfolded.
    foldmethod = "manual",
    foldtext = "",
    foldlevel = 0,
    foldenable = true,
    fillchars = "fold: ,eob: ",
    -- Not the code window's, which a split copies: a highlight set on
    -- it for a moment (a flash on entering) would stay on the pane.
    winhighlight = "",
  }
end

-- `buf` the conversation this tab goes on with, and the one shown last.
local function remember(buf)
  vim.t.relay_conv = buf
  last_used = buf
end

-- The cursor on the last line of `buf` in `win`, scrolled so that what
-- is drawn under it (the last answer's footer) is seen too.
local function to_end(win, buf)
  vim.api.nvim_win_set_cursor(win, { vim.api.nvim_buf_line_count(buf), 0 })
  vim.api.nvim_win_call(win, function()
    vim.cmd("normal! zb")
  end)
end

-- A new pane in this tab, showing `buf`.
local function open_pane(buf)
  local split = config.answer.split
  local win
  local wo = pane_options()
  if split == "tab" then
    vim.cmd("tab split")
    win = vim.api.nvim_get_current_win()
    vim.api.nvim_win_set_buf(win, buf)
    for name, value in pairs(wo) do
      vim.wo[win][name] = value
    end
  else
    -- A side pane against the editor's edge (`common.pane`), the cursor
    -- left in the code: an answer is read while the code stays in front.
    local vertical = split ~= "horizontal"
    win = require("common.pane").open({
      buf = buf,
      side = vertical and "right" or "below",
      edge = "editor",
      size = config.answer.size or (vertical and 80 or 15),
      wo = wo,
    })
  end
  return win
end

-- Shows conversation `buf` in this tab's pane, in place of the one it
-- shows, or in a new pane: at its end where it was left there.
local function show(buf)
  local win = M.pane(0)
  if win ~= -1 then
    if vim.api.nvim_win_get_buf(win) ~= buf then
      vim.api.nvim_win_set_buf(win, buf)
      for name, value in pairs(pane_options()) do
        vim.wo[win][name] = value
      end
      vim.api.nvim_win_call(win, function()
        vim.cmd("silent! normal! zE")
      end)
      build_folds(win, 0, vim.api.nvim_buf_line_count(buf))
      if vim.b[buf].relay_at_end ~= false then
        to_end(win, buf)
      end
      redraw()
    end
    remember(buf)
    return win
  end
  remember(buf)
  win = open_pane(buf)
  build_folds(win, 0, vim.api.nvim_buf_line_count(buf))
  if vim.b[buf].relay_at_end then
    to_end(win, buf)
  end
  return win
end

--- Shows the answers at the end of the thread that goes on with the
--- agent's conversation `id`, if one is in them (restored from the
--- last session too): true where there was one.
function M.reveal(id)
  current(true)
  local th = require("relay.history").find(id)
  if not th or not th.last or not is_answers(th.answers) then
    return false
  end
  local win = show(th.answers)
  pcall(vim.api.nvim_win_set_cursor, win, { th.last.tail() + 1, 0 })
  return true
end

--- Closes the answers' window in this tab, the buffer kept.
function M.hide()
  local win = M.pane(0)
  if win == -1 then
    return
  end
  -- The last window of the editor: nothing to go back to.
  if #vim.api.nvim_tabpage_list_wins(0) == 1 and #vim.api.nvim_list_tabpages() == 1 then
    return vim.cmd("enew")
  end
  vim.api.nvim_win_close(win, false)
end

--- Ends every conversation without asking, what is on disk kept: the
--- agents stopped and the buffers wiped. Returns whether one was shown
--- in this tab.
function M.reset()
  local shown = M.pane(0) ~= -1
  resetting = true
  for _, c in ipairs(M.conversations()) do
    pcall(vim.api.nvim_buf_delete, c.buf, { force = true })
  end
  resetting = false
  require("relay.agents").wipe()
  last_used = nil
  return shown
end

--- Ends the conversation of this tab, or `opts.buf`, after asking
--- yes or no through `common.confirm` (not with `opts.ask = false`):
--- its agent stopped, its buffer wiped and nothing of it kept for the
--- next session. The windows that showed it show the one before it, or the
--- one after, where there is another; the pane is closed where there
--- is none. `opts.after()` once answered, closed or not.
function M.close(opts)
  opts = opts or {}
  local buf = opts.buf or current(false)
  if not buf then
    return
  end
  local function finish()
    if not vim.api.nvim_buf_is_valid(buf) then
      return
    end
    local list = M.conversations()
    local other
    for i, c in ipairs(list) do
      if c.buf == buf then
        other = (list[i - 1] or list[i + 1] or {}).buf
      end
    end
    if other then
      for _, win in ipairs(vim.fn.win_findbuf(buf)) do
        vim.api.nvim_win_set_buf(win, other)
      end
      if last_used == buf then
        last_used = other
      end
    end
    vim.api.nvim_buf_delete(buf, { force = true })
  end
  if opts.ask == false then
    finish()
    return opts.after and opts.after()
  end
  -- A question, answered with `y` or `n`: "No" first, the one `<CR>`
  -- gives.
  require("common.confirm").ask("End this conversation and forget it?", function(choice)
    if choice == 2 then
      finish()
    end
    if opts.after then
      opts.after()
    end
  end)
end

--- The columns an answer is drawn in: the pane's, where it is shown,
--- else about what a split of the editor would be.
function M.pane_width()
  local pane = M.pane(0)
  if pane == -1 then
    return math.floor(vim.o.columns / 2)
  end
  local info = vim.fn.getwininfo(pane)[1]
  return vim.api.nvim_win_get_width(pane) - (info and info.textoff or 0)
end

--- Shows this tab's conversation in a split, or closes the one in this
--- tab: the conversations of the last session are put back the first
--- time.
function M.toggle()
  local pane = M.pane(0)
  if pane ~= -1 then
    return vim.api.nvim_win_close(pane, false)
  end
  show(current(true))
end

M.show = show

--- Shows `buf`, the list of agents, in this tab's pane in place of the
--- conversation, or in a new pane. Its window.
function M.put(buf)
  local win = M.pane(0)
  if win == -1 then
    return open_pane(buf)
  end
  vim.api.nvim_win_set_buf(win, buf)
  for name, value in pairs(pane_options()) do
    vim.wo[win][name] = value
  end
  return win
end

--- The conversation of this tab, those of the last session put back the
--- first time and an empty one made where there is none.
function M.current()
  return current(true)
end

--- The conversation `by` places after this tab's (before it where
--- negative), round the list, shown in its pane.
function M.step(by)
  local list = M.conversations()
  local buf = current(false)
  if #list == 0 or not buf then
    return
  end
  for i, c in ipairs(list) do
    if c.buf == buf then
      return show(list[(i - 1 + by) % #list + 1].buf)
    end
  end
end

--- What conversation `buf` is called: its title (`relay.title`), else
--- what was asked first in it, else "new conversation"; `⑂ ` before
--- one forked from another.
function M.name(buf)
  local th = convs[buf] and convs[buf].thread
  return th and th:name() or (th and th.forked and "⑂ " or "") .. "new conversation"
end

--- Names the conversation of this tab `name`, in place of the title
--- relay asked for (asked for, without one). One with no session yet
--- keeps it until it has one, so that a fork does not rename the
--- conversation it came from.
function M.rename(name)
  local buf = current(false)
  local th = buf and convs[buf].thread
  if not th then
    return notify.info("no conversation to rename")
  end
  local function set(given)
    given = given and vim.trim((given:gsub("%s+", " "))) or ""
    if given == "" then
      return
    end
    if th.session_id then
      require("relay.title").set(th.session_id, given)
    else
      th.title = given
    end
    th:rename()
    require("relay.session").changed()
  end
  if name and vim.trim(name) ~= "" then
    return set(name)
  end
  vim.ui.input({ prompt = "Rename conversation: ", default = M.name(buf):gsub("^⑂ ", "") }, set)
end

--- Whether the conversation of this tab has anything said in it to
--- fork.
function M.can_fork()
  local here = current(false)
  local th = here and convs[here].thread
  return th ~= nil and #th.entries > 0
end

--- Forks the conversation of this tab: a copy of it to go on with
--- apart from it (`relay.thread.fork`), what was said in it shown in a
--- buffer of its own, shown in its place. Its buffer, or nil where
--- there is nothing to fork.
function M.fork()
  local here = current(false)
  local th = here and convs[here].thread
  if not th or #th.entries == 0 then
    notify.info("nothing to fork yet")
    return nil
  end
  local forked = require("relay.thread").fork(th)
  local buf = make()
  bind(buf, forked)
  M.replay(forked, forked.entries, { quiet = true })
  show(buf)
  return buf
end

--- What conversation `buf` is doing: "waiting" on the user (a tool to
--- allow, an edit to review), "working", or nil, idle.
function M.state(buf)
  local th = convs[buf] and convs[buf].thread
  if not th then
    return nil
  end
  if th.held then
    return "waiting"
  end
  return (th:busy() or th:background()) and "working" or nil
end

--- A conversation as a list of conversations previews it (`common.pick`
--- lines of segments): `title`, what was asked first and last, and the
--- last answer, of `entries` (`{ question, answer }`), `first` what was
--- asked where there are none.
function M.preview(title, entries, first_asked)
  local out = {}
  local function part(heading, text, group)
    if #out > 0 then
      table.insert(out, { { "" } })
    end
    table.insert(out, { { heading, "Comment" } })
    for _, l in ipairs(vim.split(vim.trim(text or ""), "\n", { plain = true })) do
      table.insert(out, { { l, group } })
    end
  end
  if title then
    table.insert(out, { { title, "Title" } })
  end
  local first, last = entries[1], entries[#entries]
  part("── first message", first and first.question or first_asked, "RelayQuestion")
  if last and last ~= first then
    part("── last message", last.question, "RelayQuestion")
  end
  if last and last.answer and last.answer ~= "" then
    part("── last answer", last.answer)
  end
  return out
end

--- The conversations in a list (`common.pick`), to show one, as
--- `/resume` lists the agent's: each by how long ago it was last
--- answered and its name, what it is doing and the one this tab shows
--- marked, and under them a preview of the one under the cursor.
--- `keys.close_listed` ends the one under the cursor, as `M.close`
--- does, and lists them again.
function M.pick()
  local list = M.conversations()
  if #list == 0 then
    return notify.info("no conversation yet")
  end
  local here = current(false)
  local STATES = { waiting = { "! ", "DiagnosticWarn" }, working = { "… ", "DiagnosticInfo" } }
  local function entries(c)
    return c.thread and c.thread.entries or {}
  end
  local actions = {}
  local close_key = config.keys.close_listed
  if close_key and close_key ~= "" then
    actions[close_key] = function(c)
      M.close({
        buf = c.buf,
        after = function()
          if #M.conversations() > 0 then
            M.pick()
          end
        end,
      })
    end
  end
  require("common.pick").select(list, {
    prompt = "relay: conversations",
    actions = actions,
    format = function(c)
      local last = entries(c)[#entries(c)]
      local ago = last and last.at and require("common.time").ago(last.at) or ""
      local state = STATES[M.state(c.buf)] or { "  ", "Comment" }
      return {
        { ("%-4s "):format(ago), "Comment" },
        { c.buf == here and "> " or "  ", "Special" },
        state,
        { vim.fn.strcharpart(M.name(c.buf), 0, 100) },
      }
    end,
    preview = function(c)
      local said = entries(c)
      if #said == 0 then
        return { { { "nothing said yet", "Comment" } } }
      end
      return M.preview(M.name(c.buf), said)
    end,
  }, function(c)
    if is_answers(c.buf) then
      show(c.buf)
    end
  end)
end

-- What the prompt shows while in each mode, and its highlight.
M.MODES = {
  fork = { "⑂ fork", "RelayForkMode" },
  new = { "+ new", "RelayNewMode" },
}

--- Starts a new conversation, empty, shown in this tab's pane in place
--- of the one it showed: what is asked next goes to it. Its buffer.
function M.new()
  -- The last session's put back first, so they come before it.
  current(true)
  local buf = make()
  show(buf)
  return buf
end

-- The section that starts at or above `row`, by its question's mark.
local function section_at(buf, row)
  local found = vim.api.nvim_buf_get_extmarks(buf, quote_ns, { row, -1 }, { 0, 0 }, { limit = 1 })
  return found[1] and sections[mark_key(buf, found[1][1])]
end

-- On the files a turn changed: puts them back as they were before
-- it, or the one under the cursor, after asking.
function revert()
  local buf = vim.api.nvim_get_current_buf()
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  local section = section_at(buf, row)
  local at = section and section.change_at and section.change_at(row)
  if not at then
    return notify.warn("no changed files here to revert")
  end
  require("relay.changes").revert(at.change, at.path and { at.path }, function(paths)
    section.reverted(at.change, paths)
  end)
end

-- `r` on an answer replies to it, in the same thread.
function reply()
  -- A draft left unsent is gone back to, rather than a new one started.
  if M.resume() then
    return
  end
  local buf = vim.api.nvim_get_current_buf()
  local section = section_at(buf, vim.api.nvim_win_get_cursor(0)[1] - 1)
  if not section then
    return notify.warn("no question here to reply to")
  end
  require("relay").reply(section)
end

-- The thread of this tab's conversation, nil before it has one.
local function latest_thread()
  local buf = current(false)
  return buf and convs[buf] and convs[buf].thread or nil
end
M.latest_thread = latest_thread

--- `]p` and `[p`: the cursor to the start of the next (`dir` 1) or
--- previous (-1) prompt, `v:count1` of them away.
function M.step_prompt(dir)
  local buf = vim.api.nvim_get_current_buf()
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  local target
  for _ = 1, vim.v.count1 do
    local from = dir > 0 and { row + 1, 0 } or { row - 1, -1 }
    if from[1] < 0 then
      break
    end
    local found = vim.api.nvim_buf_get_extmarks(buf, quote_ns, from, dir > 0 and -1 or 0, {})
    local next_row
    for _, m in ipairs(found) do
      if sections[mark_key(buf, m[1])] then
        next_row = m[2]
        break
      end
    end
    if not next_row then
      break
    end
    row, target = next_row, next_row
  end
  if target then
    vim.cmd("normal! m'")
    vim.api.nvim_win_set_cursor(0, { target + 1, 0 })
  end
end

-- The thread `:RelayMode` and the status line are about: the one under
-- the cursor in the answers, this tab's conversation's otherwise; nil
-- before any.
function M.current_thread()
  local buf = vim.api.nvim_get_current_buf()
  if is_answers(buf) then
    local section = section_at(buf, vim.api.nvim_win_get_cursor(0)[1] - 1)
    if section and section.thread then
      return section.thread
    end
  end
  return latest_thread()
end

local function escape(s)
  return (tostring(s):gsub("%%", "%%%%"))
end

-- The share of the context used: yellow past 70%, red past 90%.
local function context_share(used, size)
  local pct = math.floor(used / size * 100 + 0.5)
  local group = pct > 90 and "RelayContextError"
    or pct > 70 and "RelayContextWarn"
    or "RelayContext"
  return ("%%#%s#ctx %d%%%%"):format(group, pct)
end

--- `claude · sonnet-5-5 · ask   ctx 12% │ 3h 42% · 7d 13%`.
function M.statusline()
  local winid = vim.g.statusline_winid
  local in_win = winid and vim.api.nvim_win_is_valid(winid) and vim.api.nvim_win_get_buf(winid)
  local th = in_win and convs[in_win] and convs[in_win].thread or latest_thread()
  local info
  if th then
    info = th:info()
  else
    local backend = config.backends[require("relay.backend").current()] or {}
    local threaded = require("relay.session").spec() ~= nil
    info = {
      agent = require("relay.backend").current(),
      model = backend.model,
      mode = threaded and require("relay.permission").mode() or nil,
    }
  end
  local left = { "%#RelayStatusAgent# " .. escape(info.agent or "relay") }
  local model
  if info.model then
    model = "%#RelayStatus#" .. escape(tostring(info.model):gsub("^claude%-", ""))
    table.insert(left, model)
  end
  if info.mode then
    local mode = require("relay.permission").name(info.mode)
    if info.agent_mode then
      mode = mode .. " (" .. info.agent_mode .. ")"
    end
    local group = MODE_GROUPS[info.mode] or "RelayStatusMode"
    table.insert(left, "%#" .. group .. "#" .. escape(mode))
    local sandbox = require("relay.sandbox").label(info.sandbox)
    if sandbox then
      table.insert(left, "%#RelayStatusSandbox#" .. escape(sandbox))
    end
  end
  local right = {}
  if info.context then
    table.insert(right, context_share(info.context.used, info.context.size))
  end
  if info.cost then
    table.insert(right, "%#RelayUsage#" .. escape(info.cost))
  end
  local session_part = table.concat(right, "%#RelayUsage# · ")
  local account = usage.colored(info.agent == "claude" and "claude" or info.agent)
  local function line(with_session, with_account, with_model)
    local tail = with_session and session_part or ""
    if with_account and account ~= "" then
      tail = tail ~= "" and (tail .. "%#RelayUsage#  │  " .. account) or account
    end
    local shown = vim.tbl_filter(function(part)
      return with_model or part ~= model
    end, left)
    return table.concat(shown, "%#RelayStatus# · ") .. "%#RelayStatus#%=" .. tail .. " %*"
  end
  -- What fits the pane: the account's usage left out first where it
  -- is narrow, then the conversation's, then the model.
  local width = winid and vim.api.nvim_win_is_valid(winid) and vim.api.nvim_win_get_width(winid)
  for _, parts in ipairs({ { true, true, true }, { true, false, true }, { false, false, true } }) do
    local out = line(unpack(parts))
    -- Measured without the `%=` between, which fills whatever room
    -- it is given.
    local need = vim.api.nvim_eval_statusline(out:gsub("%%=", " "), { maxwidth = 1000 }).width
    if not width or need <= width then
      return out
    end
  end
  return line(false, false, false)
end

local STATE_MARKS = {
  working = { "…", "RelayHeaderWorking" },
  waiting = { "!", "RelayHeaderWaiting" },
}

-- The characters of a conversation's name in the header: the one
-- shown, and the others.
local TAB_HERE, TAB_OTHER = 24, 12

--- The pane's header: each conversation by its number and name, the
--- one shown highlighted, `…` after one working and `!` after one
--- waiting on the user. Where they do not all fit, the others by
--- their numbers alone, then the one shown alone with how many more.
--- With a global status line, the pane's status at its right.
function M.header()
  local winid = vim.g.statusline_winid
  if not (winid and vim.api.nvim_win_is_valid(winid)) then
    winid = M.pane(0)
  end
  if winid == -1 then
    return ""
  end
  local here = M.selected(vim.api.nvim_win_get_tabpage(winid))
  local width = vim.api.nvim_win_get_width(winid)
  local status = ""
  if vim.o.laststatus == 3 then
    status = M.statusline()
    local flat = status:gsub("%%=", " ")
    width = width - vim.api.nvim_eval_statusline(flat, { maxwidth = 1000 }).width
  end
  local list = M.conversations()
  local function part(i, c, named)
    local most = c.buf == here and TAB_HERE or TAB_OTHER
    local name = named and " " .. vim.trim(vim.fn.strcharpart(M.name(c.buf), 0, most)) or ""
    local mark = STATE_MARKS[M.state(c.buf)]
    local group = c.buf == here and "RelayHeaderCurrent" or "RelayHeaderOther"
    local out = {
      { " " .. i .. name .. (mark and " " or " "), group },
    }
    if mark then
      table.insert(out, { mark[1] .. " ", mark[2] })
    end
    return out
  end
  local function measure(parts)
    local n = 0
    for _, seg in ipairs(parts) do
      n = n + vim.fn.strdisplaywidth(seg[1])
    end
    return n
  end
  local layouts = {
    function(i, c)
      return part(i, c, true)
    end,
    function(i, c)
      return part(i, c, c.buf == here)
    end,
  }
  local chosen
  for _, layout in ipairs(layouts) do
    local parts = {}
    for i, c in ipairs(list) do
      vim.list_extend(parts, layout(i, c))
    end
    if measure(parts) <= width then
      chosen = parts
      break
    end
  end
  -- Then the one shown alone, with how many more; then where it is
  -- of how many, the status (with a global status line) before any
  -- name.
  if not chosen then
    local mine, at = {}, 1
    for i, c in ipairs(list) do
      if c.buf == here then
        mine, at = part(i, c, true), i
      end
    end
    if #list > 1 then
      table.insert(mine, { ("+%d "):format(#list - 1), "RelayHeaderOther" })
    end
    chosen = measure(mine) <= width and mine
      or #list > 1 and { { (" %d/%d "):format(at, #list), "RelayHeaderCurrent" } }
      or {}
  end
  -- Cut where the names start, should they still not fit: the status
  -- is kept whole.
  local out = { "%<" }
  for _, seg in ipairs(chosen) do
    table.insert(out, "%#" .. seg[2] .. "#" .. seg[1]:gsub("%%", "%%%%"))
  end
  table.insert(out, "%#RelayHeader#")
  if status ~= "" then
    table.insert(out, "%=" .. status)
  end
  return table.concat(out)
end

--- Whether the answers are shown in this tab.
function M.shown_here()
  return M.pane(0) ~= -1
end

-- The thread a selection goes to with `:RelaySend`: that of the
-- conversation shown in this tab; nil where none is.
function M.thread_in_tab()
  local buf = M.shown_here() and current(false)
  return buf and convs[buf] and convs[buf].thread or nil
end

-- The row a new section starts on: under `after` (a section of this
-- buffer), else at the end -- 0 where the buffer is still empty.
local function insertion(buf, after)
  if after and after.buf == buf then
    return after.tail() + 1
  end
  local last = vim.api.nvim_buf_line_count(buf)
  local empty = last == 1 and vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] == ""
  return empty and 0 or last
end

-- An answer drawn as it reads, by render.nvim when it is installed:
-- headings without hashes, code in its colours, tables ruled. Lines and
-- highlights, and the lines as render.nvim gave them (see `boxed`), or
-- nil to keep the markdown as it was written.
local drawn_ns = vim.api.nvim_create_namespace("relay.answer.drawn")
local stopped_ns = vim.api.nvim_create_namespace("relay.answer.stopped")

-- The rows render.nvim drew, and the questions, each run of them under
-- one mark that keeps to them as the buffer changes around it. Drawn,
-- an answer is no longer markdown, and the buffer's own markdown
-- highlighting must keep off it: a ruled table is a paragraph to the
-- parser, which pairs the `~` of `~8,500` with the one of `~6,300` rows
-- below and strikes through everything between, concealing the tildes
-- too.
local rendered_ns = vim.api.nvim_create_namespace("relay.answer.rendered")

-- The markdown parser of `buf` told to read every row but the drawn
-- ones and those that are not markdown (questions, tool calls).
-- Nothing where the buffer has no parser.
local function unparsed(buf)
  local ok, parser = pcall(vim.treesitter.get_parser, buf, "markdown", { error = false })
  if not ok or not parser then
    return
  end
  local regions, from = {}, 0
  local marks = vim.api.nvim_buf_get_extmarks(buf, rendered_ns, 0, -1, { details = true })
  for _, m in ipairs(marks) do
    local top, bottom = m[2], m[4].end_row or m[2]
    if top > from then
      table.insert(regions, { { from, 0, top, 0 } })
    end
    from = math.max(from, bottom)
  end
  local last = vim.api.nvim_buf_line_count(buf)
  if from < last or #regions == 0 then
    table.insert(regions, { { from, 0, last, 0 } })
  end
  pcall(parser.set_included_regions, parser, regions)
end
-- The columns the pane shows text in, where `buf` is shown, else
-- about what a split of the editor would be: what answers are broken
-- to.
local function text_width(buf)
  local win = vim.fn.bufwinid(buf)
  if win == -1 then
    win = vim.fn.win_findbuf(buf)[1] or -1
  end
  -- Not shown: this tab's pane, where it will be.
  if win == -1 then
    win = M.pane(0)
  end
  if win == -1 then
    return math.floor(vim.o.columns / 2) - 1
  end
  local info = vim.fn.getwininfo(win)[1]
  return vim.api.nvim_win_get_width(win) - (info and info.textoff or 0) - 1
end

-- The rows that are code, by the line highlight over them: never broken.
local CODE_ROWS = { RelayCodeBlock = true, RelayDiffAdd = true, RelayDiffDelete = true }

-- Where a broken line goes on under: past its indent, and a quote's,
-- a list's or a tool's marker.
local HANG = [[^\s*\(> \|[-*+•☐☑◐●○∴⚠⎿✎≡]\s\+\|\d\+[.)]\s\+\)\=]]

-- `line` broken to `width` columns, at spaces where it can be: nil where
-- it fits, else its pieces as `{ from, to, hang }`, the bytes of `line`
-- each holds (from 0, `to` past the end) and the spaces put before it.
-- The spaces a line is broken at go. In one pass over the line: one
-- an agent or a tool sent of megabytes is broken as fast as it is read.
local function pieces(line, width)
  if width < 8 or #line <= width or vim.api.nvim_strwidth(line) <= width then
    return nil
  end
  local lead = math.max(vim.fn.matchend(line, HANG), 0)
  local hang = vim.api.nvim_strwidth(line:sub(1, lead))
  hang = hang <= width / 2 and (" "):rep(hang) or ""
  -- Not inside a collapsed paste's placeholder, found by its text.
  local whole = {}
  for a, b in line:gmatch("()" .. PASTED .. "()") do
    table.insert(whole, { a, b })
  end
  local function inside(i)
    for _, w in ipairs(whole) do
      if i > w[1] and i < w[2] then
        return true
      end
    end
  end
  local out, n = {}, #line
  -- The piece from `start` (bytes from 1), `used` columns of it up to
  -- `i`, and the last space in it it can be broken at.
  local start, room, used, space = 1, width, 0, nil
  local i = 1
  while i <= n do
    local byte = line:byte(i)
    local len = byte < 0x80 and 1
      or byte >= 0xF0 and 4
      or byte >= 0xE0 and 3
      or byte >= 0xC0 and 2
      or 1
    local w = byte < 0x80 and 1 or vim.api.nvim_strwidth(line:sub(i, i + len - 1))
    if used + w > room and used > 0 then
      local stop, after = i - 1, i
      if space then
        -- Before all the spaces there, after them for the next piece.
        stop = space - 1
        while stop > start and line:byte(stop) == 32 do
          stop = stop - 1
        end
        after = space + 1
        while line:byte(after) == 32 do
          after = after + 1
        end
      end
      table.insert(out, { from = start - 1, to = stop, hang = #out > 0 and hang or "" })
      start, room, space = after, width - #hang, nil
      if after > i then
        i, used = after, 0
      else
        used = after < i and vim.api.nvim_strwidth(line:sub(after, i - 1)) or 0
      end
    else
      local floor = start == 1 and lead or 0
      if byte == 32 and i >= start + floor + 1 and not inside(i) then
        space = i
      end
      used, i = used + w, i + len
    end
  end
  table.insert(out, { from = start - 1, to = n, hang = #out > 0 and hang or "" })
  return out
end

-- A question as the answers quote it, `> ` before each of its lines,
-- broken to `width` under the text: the pane does not wrap.
local function quoted(question, width)
  local out = {}
  for _, line in ipairs(vim.split(question, "\n", { plain = true })) do
    line = "> " .. line
    local cut = pieces(line, width)
    if cut then
      for _, p in ipairs(cut) do
        table.insert(out, p.hang .. line:sub(p.from + 1, p.to))
      end
    else
      table.insert(out, line)
    end
  end
  return out
end

-- Row `r` of a question quoted (`quoted`) as the answers in `buf` show
-- it, counted from its first, at byte `col` (from 1): the question's
-- line it is part of, `> ` before it, and the byte of that line there,
-- as `{ text, col }`; nil past the question.
function unquoted(question, buf, r, col)
  if r < 0 then
    return nil
  end
  local width = text_width(buf)
  for _, line in ipairs(vim.split(question, "\n", { plain = true })) do
    line = "> " .. line
    local cut = pieces(line, width) or { { from = 0, to = #line, hang = "" } }
    if r < #cut then
      local p = cut[r + 1]
      return { text = line, col = p.from + math.max(col - #p.hang, 1) }
    end
    r = r - #cut
  end
end

--- `lines` broken to `width`, but for the rows in `keep` (by row from
--- 0), with `hls`, `folds` and the rows keyed in `rows` (tables of
--- `row -> x` and lists of `{ from, to }`) moved to the rows they are
--- on now. Returns the lines, the highlights and a function giving the
--- first and last new row of an old one.
local function fit(lines, hls, width, keep)
  local out, at = {}, {}
  for r, line in ipairs(lines) do
    local cut = not keep[r - 1] and pieces(line, width) or nil
    at[r - 1] = { first = #out, cut = cut }
    if cut then
      for _, p in ipairs(cut) do
        table.insert(out, p.hang .. line:sub(p.from + 1, p.to))
      end
    else
      table.insert(out, line)
    end
    at[r - 1].last = #out - 1
  end
  local moved = {}
  for _, h in ipairs(hls) do
    local a = at[h.row]
    if not a then -- luacheck: ignore 542
      -- Past the lines: dropped.
    elseif h.rendered then
      local b = at[h.row + h.rendered - 1] or a
      table.insert(
        moved,
        vim.tbl_extend("force", h, { row = a.first, rendered = b.last - a.first + 1 })
      )
    elseif h.line then
      for row = a.first, a.last do
        table.insert(moved, vim.tbl_extend("force", h, { row = row }))
      end
    elseif not a.cut or not h.col then
      table.insert(moved, vim.tbl_extend("force", h, { row = a.first }))
    else
      for k, p in ipairs(a.cut) do
        local from, to = math.max(h.col, p.from), math.min(h.end_col or h.col, p.to)
        if from < to then
          table.insert(
            moved,
            vim.tbl_extend("force", h, {
              row = a.first + k - 1,
              col = from - p.from + #p.hang,
              end_col = to - p.from + #p.hang,
            })
          )
        end
      end
    end
  end
  return out,
    moved,
    function(row)
      local a = at[row]
      if not a then
        return row, row
      end
      return a.first, a.last
    end
end

local wired = false
local function draw(text, buf)
  if not config.answer.render then
    return nil
  end
  local ok, md = pcall(require, "render.filetypes.markdown")
  if not ok then
    return nil
  end
  if not wired then
    wired = true
    hl.watch("relay.render", function()
      pcall(function()
        require("render.highlights").setup()
      end)
    end)
  end
  local width = text_width(buf)
  local chunks
  local ok2, lines, hls = pcall(function()
    -- Prose to a width that reads; a table to the pane's, its cells
    -- wrapped rather than the pane wrapping its rows. An agent's line
    -- breaks meant, not an editor's wrapping: kept.
    chunks = md.render(
      vim.split(text, "\n", { plain = true }),
      { width = math.min(width, 100), tables = width, join = false }
    )
    return require("render.draw").flatten(chunks, 0)
  end)
  if not ok2 or type(lines) ~= "table" then
    return nil
  end
  return lines, hls, chunks
end

-- The fenced blocks in `lines`, an answer's: `{ from, to, text }`,
-- `from` and `to` the rows of the fences from 0 (`to` the last line
-- where it is not closed yet), `text` what is between them with the
-- fence's indent taken off, and `code` its lines by their row.
local function fenced(lines)
  local out, open = {}, nil
  for i, l in ipairs(lines) do
    local indent, fence = l:match("^(%s*)([`~][`~][`~]+)")
    if open then
      if fence and fence:sub(1, 1) == open.char and #fence >= open.len and vim.trim(l) == fence then
        open.to = i - 1
        table.insert(out, open)
        open = nil
      else
        table.insert(open.body, (l:gsub("^" .. (" "):rep(open.indent), "")))
      end
    elseif fence and not fence:find(fence:sub(1, 1) == "`" and "~" or "`", 1, true) then
      open = { from = i - 1, char = fence:sub(1, 1), len = #fence, indent = #indent, body = {} }
    end
  end
  if open then
    open.to = #lines - 1
    table.insert(out, open)
  end
  return vim.tbl_map(function(b)
    local code = {}
    for k, l in ipairs(b.body) do
      code[b.from + k] = l
    end
    return { from = b.from, to = b.to, text = table.concat(b.body, "\n"), code = code }
  end, out)
end

-- The fenced blocks as `fenced` gives them, out of `chunks`, the lines
-- render.nvim drew: boxes, with no fence left to find them by. Each
-- line of a box carries `fence`, whose `lines` are the block's code as
-- written, one table for the whole box, and `at` which of them it is
-- (nil on a border). nil where no line has one: no
-- block, or a render.nvim from before the boxes, which kept the fences.
local function boxed(chunks)
  local out, code = {}, nil
  for i, line in ipairs(chunks) do
    local lines = line.fence and line.fence.lines
    if lines and lines ~= code then
      table.insert(out, { from = i - 1, text = table.concat(lines, "\n"), code = {} })
    end
    if lines then
      out[#out].to = i - 1
      out[#out].code[i - 1] = lines[line.fence.at]
    end
    code = lines
  end
  return #out > 0 and out or nil
end

-- `gY` on an answer: the code block under the cursor, else the last
-- one above it in the answer, else the first under it; on a tool's
-- line, the command it ran. `gy`, with `line`: the line of code under
-- the cursor, or that command, and nothing further off. Where `p` and
-- the system's paste find it.
function copy(line)
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  local found = vim.api.nvim_buf_get_extmarks(0, quote_ns, { row, -1 }, { 0, 0 }, { limit = 1 })
  local section = found[1] and sections[mark_key(vim.api.nvim_get_current_buf(), found[1][1])]
  local text, what = nil, nil
  if section and section.code_at then
    text, what = section.code_at(row, line)
  end
  if not text then
    return notify.warn(
      ("no %s or command here to copy"):format(line and "line of code" or "code block")
    )
  end
  require("common.yank").copy(text, { notify = what })
end

-- The question being typed in each tab, while there is one
-- (`M.draft`): a tab's stays in it, whatever is asked in another.
local drafts = {}
local function drafting()
  return drafts[vim.api.nvim_get_current_tabpage()]
end
-- What was typed for each conversation (by its buffer) and left
-- unsent when the pane went to another: the prompt follows the pane,
-- but each conversation has its own text in it.
local typed_for = {}
-- The room left under the answers for it, so it covers none of them.
local room_ns = vim.api.nvim_create_namespace("relay.answer.room")

local function level_of(levels, row)
  local l = levels[row]
  return l and tonumber(l:match("%d+")) or 0
end

-- The folds of rows `from` to `stop` (from 0, `stop` excluded) in
-- `win`, made from `levels`: each from its `>n` row to the last row
-- after it at level n or deeper. Closed, as made: those in others
-- first, a range on a closed fold reaching over the whole of it.
function build_folds(win, from, stop)
  local levels = levels_in(vim.api.nvim_win_get_buf(win))
  local made = {}
  for row = from, stop - 1 do
    local l = levels[row]
    local n = l and tonumber(l:match("^>(%d+)"))
    if n then
      local last = row
      while last + 1 < stop do
        local next = levels[last + 1]
        local below = level_of(levels, last + 1)
        local deeper = below > n or (below == n and next:sub(1, 1) ~= ">")
        if not deeper then
          break
        end
        last = last + 1
      end
      table.insert(made, { row, last, n })
    end
  end
  table.sort(made, function(a, b)
    return a[3] > b[3] or (a[3] == b[3] and a[1] < b[1])
  end)
  vim.w[win].relay_folds = true
  vim.api.nvim_win_call(win, function()
    for _, f in ipairs(made) do
      vim.cmd(("silent! %d,%dfold"):format(f[1] + 1, f[2] + 1))
    end
  end)
end

-- Every fold in rows `from` to `stop` of `win` taken away.
local function drop_folds(win, from, stop)
  vim.api.nvim_win_call(win, function()
    local view = vim.fn.winsaveview()
    for row = from + 1, stop do
      local depth = vim.fn.foldlevel(row)
      while depth > 0 do
        vim.api.nvim_win_set_cursor(win, { row, 0 })
        vim.cmd("silent! normal! zD")
        local now = vim.fn.foldlevel(row)
        if now >= depth then
          break
        end
        depth = now
      end
    end
    vim.fn.winrestview(view)
  end)
end

-- What the answer being written in each conversation is doing, by
-- buffer: `{ line, by }`, the line as segments and the section it is
-- of. Said in the bar at the bottom of the pane (`place_bar`).
local statuses = {}

-- The bar at the bottom of each tab's pane, by tab: `{ buf, win }`.
local bars = {}
local bar_ns = vim.api.nvim_create_namespace("relay.answer.bar")

-- The rows of text of `pane`: its header not among them, as it is not
-- in what a float over it is placed from.
local function text_rows(pane)
  return vim.fn.getwininfo(pane)[1].height
end

-- The rows the question typed in `tab` covers at the bottom of `pane`,
-- or the agent's own (`relay.question`), which is in its place.
local function draft_rows(tab, pane)
  local form = require("relay.question").rows(pane)
  if form > 0 then
    return form
  end
  local draft = drafts[tab]
  return draft and draft.over and draft.over(pane) or 0
end

-- At most this many lines of a prompt are shown under the list of
-- agents.
local PROMPT_LINES = 3

-- The first prompt of conversation `buf` and its last, where there is
-- more than one, as rows of the bar `width` columns wide, under a rule:
-- coloured as in the answers, the icon in its action's colour and one
-- not answered yet in bold, or dim while it is queued.
local function prompts(buf, width)
  local th = buf and convs[buf].thread
  if not th then
    return {}
  end
  local first = th.sections[1] or th.entries[1]
  local last = th.last or th.entries[#th.entries]
  -- Not a turn the agent began by itself: nobody typed its heading.
  if last and last.own then
    for _, said in ipairs(#th.sections > 0 and th.sections or th.entries) do
      last = not said.own and said or last
    end
  end
  local out = {}
  local function add(label, said)
    local text = vim.trim((said.question:gsub("%s+", " ")))
    local broken = pieces(text, width - 8) or { { from = 0, to = #text } }
    local group = said.live and said.live() and (said.group or "RelayQuestionPending")
      or "RelayAgentPrompt"
    local icon, icon_group = "", nil
    for action, i in pairs(config.answer.icons or {}) do
      if i ~= "" and ICON_GROUPS[action] and vim.startswith(text, i .. " ") then
        icon, icon_group = i, ICON_GROUPS[action]
      end
    end
    for i = 1, math.min(#broken, PROMPT_LINES) do
      local more = i == PROMPT_LINES and #broken > i and "…" or ""
      local line = text:sub(broken[i].from + 1, broken[i].to)
      local lead = i == 1 and icon or ""
      table.insert(out, {
        { ("%-7s"):format(i == 1 and label or ""), "RelayAgentLabel" },
        { lead, icon_group },
        { line:sub(#lead + 1), group },
        { more, "RelayAgentLabel" },
      })
    end
  end
  if first then
    add("first", first)
  end
  if last and last ~= first then
    add("last", last)
  end
  if #out > 0 then
    table.insert(out, 1, { { ("─"):rep(width), "RelayAgentRule" } })
  end
  return out
end

-- The bar across the bottom of the pane in `tab`, above the question
-- typed there: an empty line, then what the answer being written in
-- the conversation shown is doing with an empty line under it where
-- the question is. Only the empty line with no answer being written,
-- and none at all with no question either. Under the list of agents,
-- the prompts of the current one instead. Its height.
local function place_bar(tab)
  local bar = bars[tab] or {}
  bars[tab] = bar
  local pane = vim.api.nvim_tabpage_is_valid(tab) and M.pane(tab) or -1
  local status = pane ~= -1 and statuses[vim.api.nvim_win_get_buf(pane)]
  local under = pane ~= -1 and draft_rows(tab, pane) or 0
  local rows = status and { { { "" } }, status.line } or {}
  if pane ~= -1 and is_list(vim.api.nvim_win_get_buf(pane)) then
    rows = prompts(M.selected(tab), vim.api.nvim_win_get_width(pane))
  end
  if under > 0 then
    table.insert(rows, { { "" } })
  end
  local top = pane ~= -1 and text_rows(pane) - under - #rows or -1
  if #rows == 0 or top < 0 then
    if bar.win and vim.api.nvim_win_is_valid(bar.win) then
      vim.api.nvim_win_close(bar.win, true)
    end
    bar.win = nil
    return 0
  end
  if not (bar.buf and vim.api.nvim_buf_is_valid(bar.buf)) then
    bar.buf = vim.api.nvim_create_buf(false, true)
    vim.bo[bar.buf].bufhidden = "hide"
  end
  -- A newline in what it says (a tool's title) as a space: the
  -- segments are measured as one line, and drawn as one.
  for _, segs in ipairs(rows) do
    for _, seg in ipairs(segs) do
      seg[1] = seg[1]:gsub("[\r\n]", " ")
    end
  end
  local text = vim.tbl_map(function(segs)
    return table.concat(vim.tbl_map(function(seg)
      return seg[1]
    end, segs))
  end, rows)
  vim.api.nvim_buf_set_lines(bar.buf, 0, -1, false, text)
  vim.api.nvim_buf_clear_namespace(bar.buf, bar_ns, 0, -1)
  for r, segs in ipairs(rows) do
    local col = 0
    for _, seg in ipairs(segs) do
      if seg[2] and #seg[1] > 0 then
        vim.api.nvim_buf_set_extmark(bar.buf, bar_ns, r - 1, col, {
          end_col = col + #seg[1],
          hl_group = seg[2],
        })
      end
      col = col + #seg[1]
    end
  end
  local cfg = {
    relative = "win",
    win = pane,
    row = top,
    col = 0,
    width = vim.api.nvim_win_get_width(pane),
    height = #rows,
  }
  if bar.win and vim.api.nvim_win_is_valid(bar.win) then
    vim.api.nvim_win_set_config(bar.win, cfg)
  else
    bar.win = vim.api.nvim_open_win(
      bar.buf,
      false,
      vim.tbl_extend(
        "force",
        cfg,
        { style = "minimal", border = "none", zindex = 40, focusable = false }
      )
    )
    -- The pane's own background: of it, not over it. One row a line,
    -- cut where the pane is narrow.
    vim.wo[bar.win].winhighlight = "NormalFloat:Normal,EndOfBuffer:Normal"
    vim.wo[bar.win].wrap = false
  end
  return #rows
end

--- The text of the bar at the bottom of this tab's pane, line by line,
--- and its buffer; empty where there is none.
function M.bar()
  local bar = bars[vim.api.nvim_get_current_tabpage()]
  if not (bar and bar.win and vim.api.nvim_win_is_valid(bar.win)) then
    return {}
  end
  return vim.api.nvim_buf_get_lines(bar.buf, 0, -1, false), bar.buf
end

-- The agent's questions, where it has some, in place of the prompt;
-- the bar, and over it the answer to a side question (`relay.btw`). The
-- rows of these two.
local function place_docked(tab)
  local pane = M.pane(tab)
  local conv = pane ~= -1 and M.selected(tab) or nil
  require("relay.question").place(tab, pane, conv, pane ~= -1 and text_rows(pane) or 0)
  local rows = place_bar(tab)
  local top = pane ~= -1 and text_rows(pane) - draft_rows(tab, pane) - rows or 0
  return rows, require("relay.btw").place(tab, pane, conv, top)
end

-- The rows at the bottom of `pane` that the bar, a side answer and the
-- question typed cover.
local function covered(pane)
  local tab = vim.api.nvim_win_get_tabpage(pane)
  local bar = bars[tab]
  local rows = bar
      and bar.win
      and vim.api.nvim_win_is_valid(bar.win)
      and vim.api.nvim_win_get_height(bar.win)
    or 0
  return rows + require("relay.btw").rows(tab) + draft_rows(tab, pane)
end

-- How each pane was last left: `{ width, height, top, row, ended }`, its
-- first line, its cursor's and whether its end was in view.
local views = {}

-- Where each pane was last scrolled to: `{ buf, top, row, ended }`
-- (`note_scroll`).
local scrolls = {}

-- Whether the end of what `win` shows is in view, with the room under it.
function at_end_of(win)
  local top = vim.fn.getwininfo(win)[1].topline
  return vim.api.nvim_win_text_height(win, { start_row = top - 1 }).all <= text_rows(win)
end

-- `win` scrolled to its end, the room under it in view, the cursor on
-- the line it was on.
function pin_end(win)
  vim.api.nvim_win_call(win, function()
    local cursor = vim.api.nvim_win_get_cursor(win)
    vim.api.nvim_win_set_cursor(win, { vim.fn.line("$"), 0 })
    vim.cmd("normal! zb")
    vim.api.nvim_win_set_cursor(win, cursor)
  end)
  -- Not scrolled there by the user.
  if scrolls[win] then
    scrolls[win].top = vim.fn.getwininfo(win)[1].topline
  end
end

-- Notes where `win` has been scrolled to: `ended` where it was down to
-- its end, by the wheel or `<C-e>`, which leave the cursor behind.
function note_scroll(win)
  local buf = vim.api.nvim_win_get_buf(win)
  local was = scrolls[win]
  local top = vim.fn.getwininfo(win)[1].topline
  local row = vim.api.nvim_win_get_cursor(win)[1]
  local same = was ~= nil and was.buf == buf
  local ended = false
  if same and top >= was.top and at_end_of(win) then
    ended = top > was.top or was.ended and row == was.row
  end
  scrolls[win] = { buf = buf, top = top, row = row, ended = ended }
end

-- Whether `win` was scrolled to its end and the cursor not moved since.
local function scrolled_to_end(win)
  local was = scrolls[win]
  return was ~= nil
    and was.ended
    and was.buf == vim.api.nvim_win_get_buf(win)
    and was.row == vim.api.nvim_win_get_cursor(win)[1]
    and at_end_of(win)
end

-- Whether `win` has another size than it was last left with.
function resized(win)
  local was = views[win]
  return was ~= nil
    and (was.width ~= vim.api.nvim_win_get_width(win) or was.height ~= text_rows(win))
end

-- Empty lines under the last answer, as many as the bar and the
-- question being typed cover, scrolled into view where the pane is at
-- its end, so that they hide none of it. A last line that is empty is
-- left clear of the bar too: the cursor may be on it. `writing`: the
-- lines are being written, and the view is left to who writes them.
function make_room(buf, writing)
  if not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  local tab = vim.api.nvim_get_current_tabpage()
  local pane = M.pane(tab)
  if pane == -1 or vim.api.nvim_win_get_buf(pane) ~= buf then
    vim.api.nvim_buf_clear_namespace(buf, room_ns, 0, -1)
    return
  end
  -- Asked with the room as it was; resized, nvim has scrolled it
  -- already, and it is where it was before that counts.
  local ended
  if not writing then
    if resized(pane) then
      ended = views[pane].ended
    else
      ended = at_end_of(pane)
    end
  end
  vim.api.nvim_buf_clear_namespace(buf, room_ns, 0, -1)
  local rows, aside = place_docked(tab)
  local last = vim.api.nvim_buf_line_count(buf) - 1
  local text = vim.api.nvim_buf_get_lines(buf, last, last + 1, false)[1]
  rows = rows + aside + draft_rows(tab, pane)
  local under = {}
  for _ = 1, rows do
    table.insert(under, { { " ", "Normal" } })
  end
  -- Under the footer on the same row, whose mark is at its start: the
  -- lines of the marks on one row come in the order of their columns.
  if #under > 0 then
    vim.api.nvim_buf_set_extmark(buf, room_ns, last, #text, { virt_lines = under })
  end
  if writing then
    return
  end
  if ended and not is_list(buf) and not at_end_of(pane) then
    pin_end(pane)
  end
  clear_of_draft(pane)
end

M.make_room = make_room

-- The room and the bar for the conversation the pane shows: in the tab
-- gone to, one shown in the pane, and the pane resized.
local function room_here()
  local pane = M.pane(0)
  if pane ~= -1 then
    make_room(vim.api.nvim_win_get_buf(pane))
  else
    place_docked(vim.api.nvim_get_current_tabpage())
  end
end
local room_group = vim.api.nvim_create_augroup("relay.answer.room", { clear = true })
vim.api.nvim_create_autocmd("TabEnter", {
  group = room_group,
  callback = function()
    for _, c in ipairs(M.conversations()) do
      vim.api.nvim_buf_clear_namespace(c.buf, room_ns, 0, -1)
    end
    room_here()
  end,
})
vim.api.nvim_create_autocmd({ "BufWinEnter", "WinResized", "VimResized", "WinClosed" }, {
  group = room_group,
  callback = function(args)
    if args.event == "WinClosed" then
      views[tonumber(args.match)] = nil
      scrolls[tonumber(args.match)] = nil
    end
    vim.schedule(room_here)
  end,
})

-- The cursor in `win` kept above what covers its bottom, which would
-- hide its line: scrolled as far as that takes (`G` puts the last line
-- at the window's bottom, under the prompt), or, where it is the view
-- that went up over it (`<C-y>`, `zb`), the cursor moved up with it, as
-- nvim does at a window's own bottom.
function clear_of_draft(win)
  local above = text_rows(win) - covered(win)
  local was = views[win]
  vim.api.nvim_win_call(win, function()
    local top, row = vim.fn.line("w0"), vim.fn.line(".")
    if above < text_rows(win) and above > 0 and vim.fn.winline() > above then
      if was and not resized(win) and top < was.top and row <= was.row then
        while vim.fn.winline() > above and vim.fn.line(".") > top do
          vim.cmd("normal! k")
        end
      elseif row == vim.fn.line("$") then
        -- The last line with the room under it, which `<C-e>` does not
        -- scroll to.
        vim.cmd("normal! zb")
      else
        vim.cmd(("normal! %d\5"):format(vim.fn.winline() - above))
      end
    end
    views[win] = {
      width = vim.api.nvim_win_get_width(win),
      height = text_rows(win),
      top = vim.fn.line("w0"),
      row = vim.fn.line("."),
      ended = at_end_of(win),
    }
  end)
end

M.clear_of_draft = clear_of_draft

--- What is docked in this tab's pane placed again, a side answer or
--- the agent's questions come or gone: the end, or the line the cursor
--- is on, kept above it.
function M.dock()
  local draft = drafting()
  if draft and draft.place then
    draft.place()
  end
  room_here()
end

--- Conversation `buf` made this tab's, as the list of agents goes over
--- them: the prompt over the list is for it.
function M.select(buf)
  if vim.t.relay_conv == buf and last_used == buf then
    return
  end
  remember(buf)
  local draft = drafting()
  if draft and draft.place then
    draft.place()
  end
  room_here()
  redraw()
end

-- A line is one line, whatever an agent or a tool put in it: a
-- newline left in one is a space, its columns kept.
local function one_line(lines)
  for i, l in ipairs(lines) do
    if l:find("[\r\n]") then
      lines[i] = l:gsub("[\r\n]", " ")
    end
  end
end

-- The buffer is read-only but to relay: what is in it is answers. `lv`
-- is the levels of the new lines, by offset from `from`.
local function write(buf, from, to, lines, lv)
  local stop = to < 0 and vim.api.nvim_buf_line_count(buf) + to + 1 or to
  local delta = #lines - (stop - from)
  local moved = {}
  for row, level in pairs(levels_in(buf)) do
    if row < from then
      moved[row] = level
    elseif row >= stop then
      moved[row + delta] = level
    end
  end
  for offset, level in pairs(lv or {}) do
    moved[from + offset] = level
  end
  levels_of[buf] = moved
  local wins = vim.tbl_filter(function(w)
    return vim.w[w].relay_folds == true
  end, vim.fn.win_findbuf(buf))
  for _, w in ipairs(wins) do
    drop_folds(w, from, stop)
  end
  one_line(lines)
  vim.bo[buf].modifiable = true
  local ok, err = pcall(vim.api.nvim_buf_set_lines, buf, from, to, false, lines)
  vim.bo[buf].modifiable = false
  if not ok then
    error(err)
  end
  for _, w in ipairs(wins) do
    build_folds(w, from, from + #lines)
  end
  make_room(buf, true)
end

-- What was sent from the prompt this session, the latest last; seeded
-- with what the saved conversations asked, for `<Up>` to bring back.
local sent_before

local function sent_list()
  if not sent_before then
    sent_before = require("relay.history").asked()
  end
  return sent_before
end

-- Asks for a question in a window of its own across the bottom of the
-- answers pane, no border, the answers scrolled up so it covers none
-- of them. What it is about and the keys are dimmed under it.
-- `on_text(text, shown)` once sent -- `shown` what it showed, where a
-- long paste was collapsed, else nil -- and the prompt is emptied and
-- typed in again, `opts.again` taking the messages after. `<Esc>`
-- leaves it for the answers, open, what was typed kept, to go back to
-- with any key that starts typing there (`M.resume`), as does going to
-- another window; `<C-c>` stops the answer being written, else leaves
-- as `<Esc>` does; `:q` drops it, back to `opts.origin`.
--
-- `opts` is `{ label, origin, submit, newline, normal, items, paste,
-- again, unqueue, cycle, mode_key, fork_key, new_key, debug_key,
-- steer_key, busy }`:
-- `steer_key` sends what is typed now, while the conversation is
-- answering (`on_text(text, shown, { now = true })`), `busy()` whether
-- it is; `normal` the insert-mode key
-- back to the answers; `items(line)` the menu for the cursor's line as
-- typed (the agent's slash commands, files), and the column it
-- replaces from; `paste` as `common.paste` takes it, a long paste
-- collapsed; `unqueue()` the last message queued, taken back, or nil;
-- `send_queued()` on `steer_key` with nothing typed, those queued sent
-- now;
-- `cycle()` on `mode_key`, the conversation's next mode; `fork_key`
-- turns fork mode on and off, in which what is sent goes to a fork of
-- the conversation (`on_text(text, shown, { fork = true })`);
-- `new_key` new mode, in which it goes to a new conversation
-- (`{ new = true }`). One mode at a time. `debug_key` puts in what the
-- debugger is paused at (`relay.debug`).
function M.draft(opts, on_text)
  -- What a question left unsent held, carried into this one rather
  -- than lost.
  local carried
  local tab = vim.api.nvim_get_current_tabpage()
  if drafts[tab] and drafts[tab].take then
    carried = drafts[tab].take()
  end
  local answers = current(true)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "hide"
  vim.b[buf].relay_draft = true
  if carried then
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, carried.lines)
  end
  local me = { buf = buf }
  drafts[tab] = me
  local win
  local done = false
  -- Defined further down: long pastes collapsed, where `<Up>` has got
  -- to.
  local pasting, recalled
  -- Its own: another tab's prompt is still told of its pane closing.
  local group = vim.api.nvim_create_augroup("relay.answer.draft." .. buf, { clear = true })
  local deco = vim.api.nvim_create_namespace("relay.answer.draft.deco")

  -- The keys as the docked prompt shows them: `<S-CR>` as `⇧⏎`.
  local pretty = require("common.bar").pretty
  local function hint()
    local keys = {}
    local nl = opts.newline
    nl = type(nl) == "table" and nl[1] or nl
    if nl and nl ~= "" then
      table.insert(keys, pretty(nl) .. " new line")
    end
    local sub = type(opts.submit) == "table" and opts.submit[1] or opts.submit
    table.insert(keys, pretty(sub or "<CR>") .. " send")
    if opts.steer_key and opts.steer_key ~= "" and opts.busy and opts.busy() then
      table.insert(keys, pretty(opts.steer_key) .. " send now")
    end
    table.insert(keys, "esc leave")
    if opts.cycle and opts.mode_key and opts.mode_key ~= "" then
      table.insert(keys, pretty(opts.mode_key) .. " mode")
    end
    return table.concat(keys, " · ")
  end

  -- `> ` before the first line and room for it before the others, and
  -- what it is about and the keys under the last.
  local function decorate()
    if not vim.api.nvim_buf_is_valid(buf) then
      return
    end
    vim.api.nvim_buf_clear_namespace(buf, deco, 0, -1)
    local count = vim.api.nvim_buf_line_count(buf)
    for row = 0, count - 1 do
      vim.api.nvim_buf_set_extmark(buf, deco, row, 0, {
        virt_text = { { row == 0 and "> " or "  ", "RelayDraftPrompt" } },
        virt_text_pos = "inline",
        right_gravity = false,
      })
    end
    local under = {}
    if me.mode then
      table.insert(under, M.MODES[me.mode])
      table.insert(under, { "   ", "RelayDraftHint" })
    end
    if opts.label then
      table.insert(under, { opts.label, "RelayReference" })
      table.insert(under, { "   ", "RelayDraftHint" })
    end
    table.insert(under, { hint(), "RelayDraftHint" })
    vim.api.nvim_buf_set_extmark(buf, deco, count - 1, 0, { virt_lines = { under } })
  end

  -- The rows it takes: its lines as wrapped and the one under them, up
  -- to half the pane.
  -- The rows it covers of `pane`, 0 where it is not over it.
  me.over = function(pane)
    if not (win and vim.api.nvim_win_is_valid(win)) then
      return 0
    end
    return vim.api.nvim_win_get_config(win).win == pane and vim.api.nvim_win_get_height(win) or 0
  end
  me.height = function()
    if not (win and vim.api.nvim_win_is_valid(win)) then
      return 0
    end
    return vim.api.nvim_win_get_height(win)
  end
  local function wanted(pane)
    local rows = vim.api.nvim_win_text_height(win, {}).all
    return math.max(2, math.min(rows, math.floor(text_rows(pane) / 2)))
  end

  -- What was typed kept for conversation `from`, and what was kept for
  -- `to` put in its place: a fork or a new one starts with nothing.
  -- The mode, fork or new, was for `from`, and goes off.
  local function swap(from, to)
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    typed_for[from] = vim.trim(table.concat(lines, "\n")) ~= ""
        and { lines = lines, pasted = pasting and pasting.pasted or {} }
      or nil
    local kept = typed_for[to]
    typed_for[to] = nil
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, kept and kept.lines or { "" })
    if pasting then
      pasting.pasted = kept and kept.pasted or {}
    end
    recalled = nil
    me.mode = nil
    decorate()
    if win and vim.api.nvim_win_is_valid(win) then
      local count = vim.api.nvim_buf_line_count(buf)
      local last = vim.api.nvim_buf_get_lines(buf, count - 1, count, false)[1]
      vim.api.nvim_win_set_cursor(win, { count, #last })
    end
  end

  -- The answers' window in its tab, or -1: the conversation it shows
  -- the one it is over, the room under the last one's taken away.
  local function own_pane()
    if not vim.api.nvim_tabpage_is_valid(tab) then
      return -1
    end
    local pane = M.pane(tab)
    local shown = pane ~= -1 and M.selected(tab)
    if shown and shown ~= answers then
      if vim.api.nvim_buf_is_valid(answers) then
        vim.api.nvim_buf_clear_namespace(answers, room_ns, 0, -1)
      end
      swap(answers, shown)
      answers = shown
    end
    return pane
  end

  -- Across the bottom of the answers pane in its tab, where it is
  -- shown; hidden (what was typed kept) where it is not, or where the
  -- agent's questions are in its place.
  local function place()
    if done then
      return
    end
    local pane = own_pane()
    if pane == -1 or require("relay.question").up(answers) then
      if win and vim.api.nvim_win_is_valid(win) then
        me.hiding = true
        vim.api.nvim_win_close(win, true)
        me.hiding = false
      end
      win = nil
      return make_room(answers)
    end
    local width = vim.api.nvim_win_get_width(pane)
    local tall = text_rows(pane)
    local cfg = {
      relative = "win",
      win = pane,
      row = tall - 1,
      col = 0,
      width = width,
      height = 1,
    }
    if not (win and vim.api.nvim_win_is_valid(win)) then
      win = vim.api.nvim_open_win(
        buf,
        false,
        -- Out of reach of the window commands and the mouse: it is
        -- typed in, gone into with the keys that start typing.
        vim.tbl_extend(
          "force",
          cfg,
          { style = "minimal", border = "none", zindex = 40, focusable = false }
        )
      )
      local wo = vim.wo[win]
      wo.wrap, wo.linebreak = true, true
      -- Wrapped under the text, not the `> ` before it.
      wo.breakindent, wo.breakindentopt = true, "shift:2"
      wo.winhighlight = "Normal:RelayDraft,NormalFloat:RelayDraft,EndOfBuffer:RelayDraft"
    else
      vim.api.nvim_win_set_config(win, cfg)
    end
    local rows = wanted(pane)
    cfg.height, cfg.row = rows, tall - rows
    vim.api.nvim_win_set_config(win, cfg)
    -- Scrolled while it was a row short (a new line typed): back to its
    -- top once it all fits.
    if vim.api.nvim_win_text_height(win, {}).all <= rows then
      vim.api.nvim_win_call(win, function()
        vim.fn.winrestview({ topline = 1, topfill = 0 })
      end)
    end
    make_room(answers)
    if listing() then
      room_here()
    end
  end
  me.place = place

  -- A long paste collapsed, as in the docked prompt.
  if opts.paste then
    pasting = require("common.paste").attach(buf, opts.paste)
    if carried then
      pasting.pasted = carried.pasted
    end
    require("relay.image").bind(buf)
  end
  decorate()

  -- `completeopt` as the menu wants it while it is typed, put back
  -- after: on the buffer where nvim holds it there, globally (0.10)
  -- otherwise.
  local held
  local by_cmp = opts.items ~= nil and require("relay.menu").attach(buf, opts.items)
  local function menu_options(on)
    if not opts.items or by_cmp then
      return
    end
    if on then
      local want = "menu,menuone,noselect"
      if not pcall(function()
        vim.bo[buf].completeopt = want
      end) and held == nil then
        held = vim.o.completeopt
        vim.o.completeopt = want
      end
    elseif held ~= nil then
      vim.o.completeopt = held
      held = nil
    end
  end

  -- Ends it: its window and room gone. Returns the lines typed and the
  -- long pastes in them.
  local function close()
    if done then
      return {}, {}
    end
    done = true
    if drafts[tab] == me then
      drafts[tab] = nil
    end
    vim.api.nvim_del_augroup_by_id(group)
    local lines = vim.api.nvim_buf_is_valid(buf) and vim.api.nvim_buf_get_lines(buf, 0, -1, false)
      or {}
    local pasted = pasting and pasting.pasted or {}
    menu_options(false)
    if pasting then
      pasting.detach()
    end
    if win and vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
    if vim.api.nvim_buf_is_valid(buf) then
      vim.api.nvim_buf_delete(buf, { force = true })
    end
    make_room(answers)
    if listing() then
      room_here()
    end
    return lines, pasted
  end

  -- Dropped, what was typed with it, the cursor back where it was.
  local function drop()
    if done then
      return
    end
    vim.cmd("stopinsert")
    close()
    if opts.origin and vim.api.nvim_win_is_valid(opts.origin) then
      vim.api.nvim_set_current_win(opts.origin)
    end
  end

  -- Left for the window it was opened from, what was typed kept.
  local function leave()
    vim.cmd("stopinsert")
    local back = own_pane()
    if back == -1 and opts.origin and vim.api.nvim_win_is_valid(opts.origin) then
      back = opts.origin
    end
    if back ~= -1 and back ~= win then
      vim.api.nvim_set_current_win(back)
    end
  end

  -- Into it at its end, typing.
  local quieted = false
  local function enter()
    if done or not vim.api.nvim_buf_is_valid(buf) then
      return
    end
    if vim.api.nvim_get_current_tabpage() ~= tab then
      return
    end
    if not vim.api.nvim_buf_is_valid(answers) then
      answers = current(true)
    end
    -- Over the conversation the pane shows, which may be another than
    -- it was over, a fork made since: that one's text in it.
    if own_pane() == -1 then
      show(answers)
    end
    place()
    if not win then
      require("relay.question").focus(answers)
      return
    end
    vim.api.nvim_set_current_win(win)
    menu_options(true)
    -- Completion engines kept out of it: told about the buffer that is
    -- current, which it now is.
    -- But for cmp, whose menu it has.
    if opts.items and not quieted then
      quieted = true
      if not by_cmp then
        require("common.prompt").quiet_engines(buf)
      end
    end
    local count = vim.api.nvim_buf_line_count(buf)
    local last = vim.api.nvim_buf_get_lines(buf, count - 1, count, false)[1] or ""
    vim.api.nvim_win_set_cursor(win, { count, #last })
    vim.cmd(last ~= "" and "startinsert!" or "startinsert")
  end

  -- Sent, and emptied for the next message, left for the answers;
  -- the next one goes on in the conversation
  -- (`opts.again`). The handler runs from the window the prompt was
  -- opened from, as it was asked there.
  local handler = on_text
  -- `recalled`: where `<Up>` has got to in what was sent, and what was
  -- being typed before it; nil while typing.
  -- `now`: sent while it answers, not queued (`opts.steer_key`).
  local function send(now)
    if done then
      return
    end
    local shown = vim.trim(table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n"))
    if shown == "" then
      return
    end
    local text = pasting and pasting.expand(shown) or shown
    if pasting then
      pasting.pasted = {}
    end
    local list = sent_list()
    if list[#list] ~= text then
      table.insert(list, text)
    end
    recalled = nil
    local how = me.mode and { [me.mode] = true } or nil
    me.mode = nil
    if now == true then
      how = vim.tbl_extend("force", how or {}, { now = true })
    end
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "" })
    decorate()
    place()
    local fn = handler
    handler = opts.again or handler
    vim.schedule(function()
      -- Over there only while it runs: still typing, so not left as
      -- `WinLeave` leaves it.
      local back = opts.origin and vim.api.nvim_win_is_valid(opts.origin) and opts.origin
      if back and vim.api.nvim_get_current_win() == win then
        me.sending = true
        vim.api.nvim_set_current_win(back)
        me.sending = false
      end
      fn(text, shown ~= text and shown or nil, how)
      -- Out of insert mode, back in the answers as `<Esc>` leaves it,
      -- unless what was sent opened something to answer: a question,
      -- out of insert mode too, or a terminal (fzf's list to pick
      -- from), left typed in.
      local here = vim.api.nvim_get_current_win()
      if here == back or here == win or here == own_pane() then
        leave()
      elseif vim.bo[vim.api.nvim_win_get_buf(here)].buftype ~= "terminal" then
        vim.cmd("stopinsert")
      end
    end)
  end

  me.resume = enter
  -- Still there to go back to: not dropped, its buffer not wiped.
  me.alive = function()
    return not done and vim.api.nvim_buf_is_valid(buf)
  end
  -- Its lines and pastes, for a question that takes its place; nil
  -- where nothing was typed.
  me.take = function()
    local lines, pasted = close()
    if vim.trim(table.concat(lines, "\n")) == "" then
      return nil
    end
    return { lines = lines, pasted = pasted }
  end

  -- `<Up>` on the first line: the conversation's last queued message
  -- back in the prompt, out of the queue, to change or drop; with none,
  -- the messages sent before, the latest first. `<Down>` on the last
  -- line goes back towards what was being typed. Elsewhere, and with
  -- the menu up, they move as ever.
  local function set_text(text)
    local lines = vim.split(text, "\n", { plain = true })
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    decorate()
    place()
    if win and vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_set_cursor(win, { #lines, #lines[#lines] })
    end
  end
  local function typed()
    return table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
  end
  local function pass(key)
    vim.api.nvim_feedkeys(vim.keycode(key), "n", false)
  end
  local function up()
    local row = vim.api.nvim_win_get_cursor(0)[1]
    if require("relay.menu").up() or row > 1 then
      return pass("<Up>")
    end
    -- Something typed, or a message brought back and changed: kept,
    -- not replaced by one from before.
    local list = sent_list()
    local now = typed()
    if vim.trim(now) ~= "" and not (recalled and list[recalled.at] == now) then
      return pass("<Up>")
    end
    local queued = opts.unqueue and opts.unqueue()
    if queued then
      recalled = nil
      return set_text(queued)
    end
    local at = recalled and recalled.at or #list + 1
    if at <= 1 then
      return
    end
    recalled = recalled or { typing = typed() }
    recalled.at = at - 1
    set_text(list[recalled.at])
  end
  local function down()
    local row = vim.api.nvim_win_get_cursor(0)[1]
    if require("relay.menu").up() or row < vim.api.nvim_buf_line_count(buf) or not recalled then
      return pass("<Down>")
    end
    local list = sent_list()
    recalled.at = recalled.at + 1
    if recalled.at > #list then
      local typing = recalled.typing
      recalled = nil
      return set_text(typing)
    end
    set_text(list[recalled.at])
  end

  local function map(mode, key, rhs, o)
    if type(key) == "table" then
      for _, k in ipairs(key) do
        map(mode, k, rhs, o)
      end
      return
    end
    if not key or key == "" then
      return
    end
    local options = vim.tbl_extend("force", { buffer = buf, nowait = true, silent = true }, o or {})
    vim.keymap.set(mode, key, rhs, options)
  end
  -- A shell's editing keys, as the docked prompt has them; first, so
  -- a submit or newline key named the same wins.
  require("common.prompt").readline(buf)
  -- Newline keys first, so a key named in both sends.
  local newline = opts.newline
  if type(newline) ~= "table" then
    newline = { newline }
  end
  for _, key in ipairs(newline) do
    if key and key ~= "" and key ~= "<CR>" then
      map("i", key, "<CR>")
    end
  end
  map("i", opts.submit or "<CR>", send)
  map("n", "<CR>", send)
  -- On a collapsed paste, what was pasted, as in the answers; `<C-o>`
  -- first from insert mode. Anywhere else the key as ever.
  for _, key in ipairs({ "K", "<C-]>" }) do
    map("n", key, function()
      local p = pasting and pasting.under_cursor()
      if p then
        return require("common.paste").show(p)
      end
      local ok, err = pcall(vim.cmd.normal, { vim.keycode(key), bang = true })
      if not ok then
        vim.notify((err:gsub("^Vim[^:]*:", "")), vim.log.levels.ERROR)
      end
    end)
  end
  -- With nothing typed, what was queued sent now instead.
  map({ "i", "n" }, opts.steer_key, function()
    if vim.trim(typed()) == "" and opts.send_queued then
      return opts.send_queued()
    end
    send(true)
  end)
  for _, mode in ipairs({ "i", "n" }) do
    map(mode, "<Esc>", leave)
    -- An answer being written stopped, what is typed kept: the answer
    -- says `<C-c>` stops it, and this is where the cursor is. With none,
    -- left as `<Esc>` leaves it: a `<C-c>` pressed just after the answer
    -- ended must not lose what was typed.
    map(mode, "<C-c>", function()
      if not (opts.stop and opts.stop()) then
        leave()
      end
    end)
    map(mode, "<Up>", up)
    map(mode, "<Down>", down)
  end
  -- Back to the answers, as `<Esc>`, what was typed kept.
  map("i", opts.normal, leave)

  -- The menu, as the docked prompt has it: the agent's slash commands
  -- under `/`, the files a path may go on with.
  if opts.items and not by_cmp then
    vim.api.nvim_create_autocmd({ "TextChangedI", "TextChangedP" }, {
      group = group,
      buffer = buf,
      callback = function()
        -- Going through it: the item put in is not something typed.
        if vim.fn.pumvisible() == 1 and vim.fn.complete_info({ "selected" }).selected >= 0 then
          return
        end
        local found, col = opts.items(vim.api.nvim_get_current_line())
        found = found or {}
        if #found > 0 or vim.fn.pumvisible() == 1 then
          pcall(vim.fn.complete, col or 1, found)
        end
      end,
    })
  end
  if opts.items then
    require("relay.paths").bind(buf)
  end
  -- Fork mode, on and off: what is sent goes to a fork of the
  -- conversation shown, which has to have something said in it.
  if opts.fork_key and opts.fork_key ~= "" then
    map({ "i", "n" }, opts.fork_key, function()
      if me.mode ~= "fork" and not M.can_fork() then
        return notify.info("nothing to fork yet")
      end
      me.mode = me.mode ~= "fork" and "fork" or nil
      decorate()
      place()
    end)
  end
  require("relay.keyhelp").bind(buf, true)
  if opts.debug_key and opts.debug_key ~= "" then
    map({ "i", "n" }, opts.debug_key, function()
      require("relay.debug").insert(buf)
    end)
  end
  -- New mode, on and off: what is sent starts a new conversation.
  if opts.new_key and opts.new_key ~= "" then
    map({ "i", "n" }, opts.new_key, function()
      me.mode = me.mode ~= "new" and "new" or nil
      decorate()
      place()
    end)
  end
  -- The conversation's next mode, as in the answers; with the menu up,
  -- its previous item.
  if opts.cycle then
    for _, mode in ipairs({ "i", "n" }) do
      map(mode, opts.mode_key, function()
        if mode == "i" and require("relay.menu").up() then
          return require("relay.menu").go(true)
        end
        opts.cycle()
      end)
    end
  end

  vim.api.nvim_create_autocmd({ "TextChangedI", "TextChanged" }, {
    group = group,
    buffer = buf,
    callback = function()
      decorate()
      place()
    end,
  })
  -- Its buffer wiped (`:bwipeout`, a session's cleanup): gone with it.
  vim.api.nvim_create_autocmd("BufWipeout", {
    group = group,
    buffer = buf,
    callback = function()
      win = nil
      vim.schedule(drop)
    end,
  })
  -- Left, it stays as it is, the menu's options put back.
  vim.api.nvim_create_autocmd("WinLeave", {
    group = group,
    buffer = buf,
    callback = function()
      if me.sending then
        return
      end
      menu_options(false)
      vim.cmd("stopinsert")
    end,
  })
  -- Never in it out of typing: insert mode left however it was (a
  -- key of the user's, `<C-\><C-n>`), back to the answers.
  vim.api.nvim_create_autocmd("ModeChanged", {
    group = group,
    pattern = "*:n",
    callback = function()
      if not me.sending and win and vim.api.nvim_get_current_win() == win then
        leave()
      end
    end,
  })
  -- Its window closed with `:q` drops it; the pane closed hides it,
  -- back when the answers are.
  vim.api.nvim_create_autocmd("WinClosed", {
    group = group,
    callback = function(args)
      local closed = tonumber(args.match)
      if closed == win and not me.hiding then
        win = nil
        vim.schedule(drop)
      elseif closed == own_pane() then
        vim.schedule(place)
      end
    end,
  })
  -- The answers shown, made again too where they were wiped and
  -- started over (a new conversation, another backend).
  vim.api.nvim_create_autocmd("BufWinEnter", {
    group = group,
    callback = function(args)
      if is_answers(args.buf) and vim.api.nvim_get_current_tabpage() == tab then
        if args.buf ~= answers and vim.api.nvim_buf_is_valid(answers) then
          vim.api.nvim_buf_clear_namespace(answers, room_ns, 0, -1)
          swap(answers, args.buf)
        end
        answers = args.buf
        vim.schedule(place)
      end
    end,
  })
  -- In its tab only, and once back there for what changed meanwhile.
  vim.api.nvim_create_autocmd({ "WinResized", "VimResized", "TabEnter" }, {
    group = group,
    callback = function()
      if vim.api.nvim_get_current_tabpage() == tab then
        place()
      end
    end,
  })
  vim.api.nvim_create_autocmd("TabClosed", {
    group = group,
    callback = function()
      if not vim.api.nvim_tabpage_is_valid(tab) then
        vim.schedule(close)
      end
    end,
  })

  -- The pane at its end, the question under the last answer; the list
  -- of agents left as it is, the question for the one gone to in it.
  if not listing() then
    local pane = show(answers)
    vim.api.nvim_win_set_cursor(pane, { vim.api.nvim_buf_line_count(answers), 0 })
  end
  enter()
  return win
end

-- Back into the question left unsent, if there is one, or the agent's
-- own in its place: true where there was.
function M.resume()
  if require("relay.question").focus(M.selected(0)) then
    return true
  end
  local draft = drafting()
  if draft and draft.alive() then
    draft.resume()
    return true
  end
  return false
end

-- Adds a section for `question` and returns its handle:
--
--   stream(chunk)  adds to the answer as it arrives
--   done(text)     the answer, whole, in place of what streamed
--   tail()         the row of its last line
--
-- `about` is `{ label, file, line, origin, waiting, thread, after }`:
-- the reference shown under the question (none for a reply), the file
-- and line `<C-]>` on it goes to, the window it was asked from, what
-- the request is, the thread it belongs to, the section it follows
-- (the end of the buffer otherwise), and whether it is a turn the
-- agent began by itself (`own`), which moves no cursor but one already
-- at the end.
function M.start(question, about)
  local buf = conversation_of(about.thread)
  local start = insertion(buf, about.after)
  local head = quoted(question, text_width(buf))
  local asked = #head
  if about.label then
    table.insert(head, about.label)
  end
  table.insert(head, "")
  local lead = start > 0 and 1 or 0
  if lead == 1 then
    table.insert(head, 1, "")
  end
  local first = start + lead
  -- What another conversation sent, of several lines, is folded to its
  -- first: the levels of the question's rows, `from` rows in.
  local function quote_levels(from)
    if not (about.own and question:find("\n", 1, true)) then
      return nil
    end
    local lv = { [from] = ">1" }
    for r = from + 1, from + asked - 1 do
      lv[r] = "1"
    end
    return lv
  end
  local at_end = true
  if about.own then
    local w = vim.fn.win_findbuf(buf)[1]
    at_end = not w or vim.api.nvim_win_get_cursor(w)[1] >= start
  end
  local began = vim.uv.now()
  -- What it is doing right now, while a tool runs: "reading x.py".
  local activity
  local planned = about.waiting
  -- Whether it waits on the user, asked whether a tool may run.
  local held = false
  -- Whether it is a message waiting for the answer above to be done.
  local queued = false
  -- What the line under the question that says what it waits for is
  -- drawn in.
  local wait_group = "RelayWaiting"
  local function waiting()
    if queued then
      return about.waiting
    end
    if held then
      -- Put off while the user types (`relay.permission`): asked once
      -- they leave insert mode or the command line.
      local later = require("relay.permission").deferred() and " · asked once you stop typing"
        or ""
      return "waiting for you" .. later .. " · <C-c> to stop"
    end
    local secs = math.floor((vim.uv.now() - began) / 1000)
    return ("%s · %ds · <C-c> to stop"):format(activity or about.waiting or "waiting", secs)
  end
  -- Replace the buffer's lone empty line rather than add under it.
  local stop_at = vim.api.nvim_buf_line_count(buf) == 1
      and vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] == ""
      and start == 0
      and -1
    or start
  -- The waiting line empty: what it is doing is said in the bar.
  write(buf, start, stop_at, vim.list_extend(head, { "" }), quote_levels(lead))

  -- Over the question's lines, above the markdown highlighting -- and
  -- the question kept out of that highlighting, as a drawn answer is:
  -- it is what was typed, not markdown, and the parser pairs the `~` of
  -- a `cd ~/x` with the next one it finds and strikes out everything
  -- between them, the tildes concealed.
  local plain
  local function paint(group, row, id)
    plain = vim.api.nvim_buf_set_extmark(buf, rendered_ns, row, 0, {
      id = plain,
      end_row = row + asked,
    })
    unparsed(buf)
    return vim.api.nvim_buf_set_extmark(buf, quote_ns, row, 0, {
      id = id,
      end_row = row + asked,
      hl_group = group,
      hl_eol = true,
      priority = 200,
    })
  end
  local quote = paint("RelayQuestionPending", first)
  -- Over the quote's colour, whichever it is: answered or not.
  for action, icon in pairs(config.answer.icons or {}) do
    if icon ~= "" and question:sub(1, #icon + 1) == icon .. " " and ICON_GROUPS[action] then
      vim.api.nvim_buf_set_extmark(buf, icons_ns, first, 2, {
        end_col = 2 + #icon,
        hl_group = ICON_GROUPS[action],
        priority = 250,
      })
      break
    end
  end
  if about.label then
    local ref = vim.api.nvim_buf_set_extmark(buf, refs_ns, first + asked, 0, {
      end_col = #about.label,
      hl_group = "RelayReference",
      priority = 200,
    })
    if about.file and about.file ~= "" then
      refs[mark_key(buf, ref)] =
        { file = about.file, line = about.line or 1, origin = about.origin }
    end
  end

  -- The answer is the lines after the blank one that ends the head,
  -- found by a mark on that blank line: lines added above move it, and
  -- the answer being rewritten under it does not.
  local anchor = vim.api.nvim_buf_set_extmark(buf, ns, first + #head - lead - 2, 0, {})
  local count = 1
  local wait_mark
  local frame = 1
  local function region()
    local row = vim.api.nvim_buf_get_extmark_by_id(buf, ns, anchor, {})[1]
    return row and row + 1
  end

  -- The last row of the messages queued right under it, or nil where
  -- there are none: what it waits for is then said under them, at the
  -- end of the pane, and the pane is kept at that end.
  local function queued_under()
    local at = vim.api.nvim_buf_get_extmark_by_id(buf, quote_ns, quote, {})[1]
    if not at or queued then
      return nil
    end
    local last
    for _, m in ipairs(vim.api.nvim_buf_get_extmarks(buf, quote_ns, { at + 1, 0 }, -1, {})) do
      local s = sections[mark_key(buf, m[1])]
      if not (s and s.queued) then
        break
      end
      last = s.tail()
    end
    return last
  end
  -- What it is doing, said in the bar at the bottom of the pane while
  -- `on`, its turn come; the bar left to another's otherwise.
  local own_status
  local function put_status(on)
    if not on then
      if own_status and statuses[buf] == own_status then
        statuses[buf] = nil
        make_room(buf)
      end
      own_status = nil
      return
    end
    local line = held and { { waiting(), "RelayWaitingUser" } }
      or { { SPINNER[frame] .. " " .. waiting(), "RelayWaiting" } }
    own_status = { line = line }
    statuses[buf] = own_status
    make_room(buf)
  end

  -- The answer as it comes: text, and the tools called between, in the
  -- order they came. `{ kind = "text", text }`, `{ kind = "tool", id,
  -- call, summary, error, ref }` or `{ kind = "error", text }`.
  local items = {}
  -- Where each tool line that points at code ended up, by row offset.
  local row_refs = {}
  -- The code blocks and commands to copy, `{ from, to, text, what }`
  -- by rows from the region's top, in order.
  local row_code = {}
  -- The files a turn changed, by row offset: `{ change, path }`, the
  -- path nil on the line over them.
  local row_changes = {}

  -- A tool call as its lines and their highlights, rows from 0: the
  -- call, what it gave, an edit's change and the first lines of its
  -- output.
  -- A line of what a tool gave back, at most `OUTPUT_COLUMNS`
  -- characters: a tool's megabyte of JSON on one line is no use to read
  -- broken into thousands of rows.
  local function cut_line(text)
    if #text <= OUTPUT_COLUMNS then
      return text
    end
    local kept = vim.fn.strcharpart(text, 0, OUTPUT_COLUMNS)
    return kept == text and text or kept .. "…"
  end
  local function tool_block(item)
    local lines, hls = {}, {}
    local function mark(row, from, to, group, priority)
      table.insert(hls, { row = row, col = from, end_col = to, hl = group, priority = priority })
    end
    local dot = item.summary and "●" or "○"
    -- A subagent: how much it did, on the call's own line.
    local call = item.call
    if item.agent then
      local n = math.max(#(item.subs or {}), item.uses or 0)
      if n > 0 then
        call = ("%s · %d tool%s"):format(call, n, n == 1 and "" or "s")
      end
      if item.took then
        call = call .. " · " .. require("common.time").duration(item.took)
      end
      if item.background and not item.summary then
        call = call .. " · in the background"
      end
    end
    local line = dot .. " " .. call
    -- Failed or refused: said on the call's own line, in sight while
    -- it is folded.
    local failed = item.summary and item.error
    -- Its first line whole, wrapped rather than cut.
    local reason = failed
      and cut_line(
        vim.trim(item.output or ""):match("[^\n]+") or item.summary:gsub("^error:%s*", "")
      )
    if failed then
      line = line .. "  ✗ " .. reason
    end
    table.insert(lines, line)
    local status = not item.summary and "RelayToolRunning"
      or item.error and "RelayToolFailed"
      or "RelayToolDone"
    local call_end = #dot + 1 + #call
    mark(#lines - 1, 0, #dot, status)
    mark(#lines - 1, #dot, call_end, "RelayToolCall")
    if failed then
      mark(#lines - 1, call_end, #line, "RelayError")
    end
    if item.code then
      local at = #dot + 1 + item.code.from
      local command = item.call:sub(item.code.from + 1)
      for _, s in ipairs(require("relay.highlight").spans(command, item.code.lang, "RelayCommand")) do
        mark(#lines - 1, at + s[1], at + s[2], s[3], 201)
      end
    end
    if item.summary and not failed and not item.agent then
      local under = "  ⎿ " .. item.summary
      table.insert(lines, under)
      mark(#lines - 1, 0, #under, item.error and "RelayError" or "RelayToolResult")
    end
    -- An edit: what it changed, coloured as a diff and as its code,
    -- rather than what the tool said back.
    if item.change and not item.error then
      for _, l in ipairs(item.change.lines) do
        local sign, code = l[1], l[2]:gsub("\t", "  ")
        local text = "    " .. sign .. " " .. code
        table.insert(lines, text)
        local row = #lines - 1
        if sign == "…" then
          mark(row, 0, #text, "RelayToolResult")
        else
          local group = sign == "+" and "RelayDiffAdd" or "RelayDiffDelete"
          table.insert(hls, { row = row, line = group })
          mark(row, 4, 5, group)
          if item.change.lang and code ~= "" then
            for _, s in ipairs(require("relay.highlight").spans(code, item.change.lang, group)) do
              mark(row, 6 + s[1], 6 + s[2], s[3], 201)
            end
          end
        end
      end
      if item.change.more > 0 then
        local more = ("    … %d more lines"):format(item.change.more)
        table.insert(lines, more)
        mark(#lines - 1, 0, #more, "RelayToolResult")
      end
    end
    -- What it gave back, under the summary: the first lines of it.
    local output = vim.split(vim.trim(item.output or ""), "\n", { plain = true })
    if item.change and not item.error then
      output = { "" }
    end
    -- Not again where the summary is the whole of it.
    if #output == 1 and (output[1] == item.summary or "error: " .. output[1] == item.summary) then
      output = { "" }
    end
    if failed and output[1] == reason then
      table.remove(output, 1)
      output = #output > 0 and output or { "" }
    end
    if output[1] ~= "" then
      for i = 1, math.min(#output, OUTPUT) do
        -- A subagent's report told from the output of its last call.
        local before = item.agent and i == 1 and "  ⎿ " or "    "
        local l = before .. cut_line(output[i]:gsub("\t", "  "))
        table.insert(lines, l)
        mark(#lines - 1, 0, #l, "RelayToolResult")
      end
      local beyond = #output - OUTPUT + (item.more or 0)
      if beyond > 0 then
        local more = ("    … %d more lines"):format(beyond)
        table.insert(lines, more)
        mark(#lines - 1, 0, #more, "RelayToolResult")
      end
    end
    return lines, hls
  end

  -- The items as lines and the highlights over them, rows from 0: the
  -- text as written while it streams, drawn once it is `final`.
  -- `folds` is `{ from, to, level, state, parent }` for each fold: its
  -- rows and level, the table that keeps whether it was open, and the
  -- state of the fold it is in, if any.
  -- The width the answer was last broken to.
  local drawn_width
  local function compose(final)
    local lines, hls, folds = {}, {}, {}
    row_refs = {}
    row_code = {}
    row_changes = {}
    local hint = config.keys.copy
    hint = hint and hint ~= "" and (" " .. require("common.bar").pretty(hint) .. " copy ") or nil
    local function mark(row, from, to, group, priority)
      table.insert(hls, { row = row, col = from, end_col = to, hl = group, priority = priority })
    end
    -- Rows `from` to `to` of a tool's block, under what is there.
    local function put_rows(block, block_hls, from, to, indent)
      local top = #lines - from
      for r = from, to do
        table.insert(lines, indent .. block[r + 1])
      end
      for _, h in ipairs(block_hls) do
        if h.row < from or h.row > to then -- luacheck: ignore 542
          -- Another part of it.
        elseif h.line then
          table.insert(hls, { row = top + h.row, line = h.line })
        else
          mark(top + h.row, h.col + #indent, h.end_col + #indent, h.hl, h.priority)
        end
      end
    end
    -- A tool call and what it gave, a fold of `level` in the one of
    -- `parent`; a subagent's own calls between the two, folds in it.
    local function put_tool(t, indent, level, parent)
      local block, block_hls = tool_block(t)
      local top = #lines
      put_rows(block, block_hls, 0, 0, indent)
      if t.ref then
        row_refs[top] = t.ref
      end
      if t.command then
        table.insert(
          row_code,
          { from = top, to = top, text = t.command, what = "the command", tool = t.name or "" }
        )
      end
      local fold = { from = top, level = level, state = t, parent = parent }
      table.insert(folds, fold)
      for _, sub in ipairs(t.subs or {}) do
        put_tool(sub, indent .. "  ", level + 1, t)
      end
      put_rows(block, block_hls, 1, #block - 1, indent)
      fold.to = #lines - 1
      if fold.to == top then
        for i, f in ipairs(folds) do
          if f == fold then
            table.remove(folds, i)
          end
        end
      end
    end
    local last
    -- The tools after the first of a run, drawn with it.
    local skip = 0
    for n, item in ipairs(items) do
      local above = #lines
      if n <= skip then -- luacheck: ignore 542
        -- Drawn with the first of its run.
      elseif item.kind == "text" then
        local text = vim.trim(item.text)
        if text ~= "" then
          if #lines > 0 then
            table.insert(lines, "")
          end
          local base = #lines
          local source = vim.split(text, "\n", { plain = true })
          local drawn, drawn_hls, chunks
          if final then
            drawn, drawn_hls, chunks = draw(text, buf)
          end
          vim.list_extend(lines, drawn or source)
          if drawn then
            table.insert(hls, { row = base, rendered = #drawn })
          end
          for _, h in ipairs(drawn_hls or {}) do
            mark(base + h.row, h.col, h.end_col, h.hl)
          end
          for _, b in ipairs(chunks and boxed(chunks) or fenced(drawn or source)) do
            b.base = base
            b.from, b.to, b.what = base + b.from, base + b.to, "the code block"
            table.insert(row_code, b)
            for r = b.from, b.to do
              table.insert(hls, { row = r, line = "RelayCodeBlock" })
            end
            if hint then
              table.insert(hls, { row = b.from, virt = { { hint, "RelayCopyHint" } } })
            end
          end
          last = "text"
        end
      elseif item.kind == "tool" then
        -- A run of calls with nothing said between: under a line that
        -- says what they did where there are several, a fold holding a
        -- fold for each.
        -- Text of nothing but blanks, which an agent may send between
        -- two calls, does not end the run. One that failed or was
        -- refused stands apart, in sight, as a subagent does.
        local function apart(t)
          return t.agent or t.summary ~= nil and t.error
        end
        local run = { item }
        local j = n + 1
        while items[j] and not apart(item) do
          local next_item = items[j]
          if next_item.kind == "tool" and apart(next_item) then
            break
          elseif next_item.kind == "tool" then
            table.insert(run, next_item)
          elseif next_item.kind ~= "text" or vim.trim(next_item.text) ~= "" then
            break
          end
          j = j + 1
        end
        skip = j - 1
        if last == "text" then
          table.insert(lines, "")
        end
        local group, outer, indent = nil, nil, ""
        if #run > 1 then
          run[1].group = run[1].group or { open = run[1].open }
          group = run[1].group
          local running, failed = false, false
          local calls = {}
          for _, t in ipairs(run) do
            running = running or not t.summary
            failed = failed or t.error
            table.insert(calls, {
              name = t.name,
              kind = t.sort,
              pattern = t.pattern,
              file = t.ref and t.ref.file,
              error = t.error,
            })
          end
          local dot = running and "○" or "●"
          local line = dot .. " " .. tools.group(calls)
          table.insert(lines, line)
          mark(
            #lines - 1,
            0,
            #dot,
            running and "RelayToolRunning" or failed and "RelayToolFailed" or "RelayToolDone"
          )
          mark(#lines - 1, #dot, #line, "RelayToolCall")
          outer = { from = #lines - 1, level = 1, state = group }
          table.insert(folds, outer)
          indent = "  "
        end
        for _, t in ipairs(run) do
          put_tool(t, indent, group and 2 or 1, group)
        end
        if outer then
          outer.to = #lines - 1
        end
        last = "tool"
      elseif item.kind == "thinking" then
        local text = vim.trim(item.text)
        if text ~= "" then
          if #lines > 0 then
            table.insert(lines, "")
          end
          local top = #lines
          table.insert(lines, "∴ Thinking")
          mark(top, 0, #lines[#lines], "RelayThinking")
          for _, l in ipairs(vim.split(text, "\n", { plain = true })) do
            table.insert(lines, "  " .. l)
            mark(#lines - 1, 0, #lines[#lines], "RelayThinking")
          end
          table.insert(folds, { from = top, to = #lines - 1, level = 1, state = item })
          last = "thinking"
        end
      elseif item.kind == "plan" then
        if #lines > 0 then
          table.insert(lines, "")
        end
        local done = #vim.tbl_filter(function(s)
          return s.status == "completed"
        end, item.steps)
        local title = ("≡ Plan · %d/%d done"):format(done, #item.steps)
        table.insert(lines, title)
        mark(#lines - 1, 0, #title, "RelayPlan")
        for _, s in ipairs(item.steps) do
          local box = PLAN[s.status]
          local l = ("  %s %s"):format(box[1], (s.text:gsub("\n", " ")))
          table.insert(lines, l)
          mark(#lines - 1, 0, #l, box[2])
        end
        last = "plan"
      elseif item.kind == "changes" then
        if #lines > 0 then
          table.insert(lines, "")
        end
        local top = #lines
        -- `+3 -1` after a line, each count in its colour.
        local function counts(line, f_added, f_removed)
          local parts = {}
          if f_added and f_added > 0 then
            table.insert(parts, { "+" .. f_added, "RelayChangeAdded" })
          end
          if f_removed and f_removed > 0 then
            table.insert(parts, { "-" .. f_removed, "RelayChangeDeleted" })
          end
          for _, p in ipairs(parts) do
            local from = #line + 1
            line = line .. " " .. p[1]
            table.insert(hls, { row = #lines, col = from, end_col = #line, hl = p[2] })
          end
          return line
        end
        local added, removed = 0, 0
        for _, f in ipairs(item.files) do
          added, removed = added + (f.added or 0), removed + (f.removed or 0)
        end
        local nfiles = #item.files
        local title = ("✎ %d file%s changed"):format(nfiles, nfiles == 1 and "" or "s")
        mark(#lines, 0, #title, "RelayChanges")
        table.insert(lines, counts(title, added, removed))
        row_changes[top] = { change = item }
        local by_status = { A = "RelayChangeAdded", D = "RelayChangeDeleted" }
        for _, f in ipairs(item.files) do
          local line = "  " .. f.status .. " " .. f.path
          if item.reverted and item.reverted[f.path] then
            line = line .. "  reverted"
            mark(#lines, 0, #line, "RelayChangeReverted")
          else
            mark(#lines, 2, 3, by_status[f.status] or "RelayChangeModified")
            line = counts(line, f.added, f.removed)
          end
          table.insert(lines, line)
          row_changes[#lines - 1] = { change = item, path = f.path }
        end
        table.insert(folds, { from = top, to = #lines - 1, level = 1, state = item })
        last = "changes"
      elseif item.kind == "steer" then
        -- A message sent while it answered, where the agent took it in.
        if #lines > 0 then
          table.insert(lines, "")
        end
        local top = #lines
        for _, l in ipairs(vim.split(vim.trim(item.text), "\n", { plain = true })) do
          table.insert(lines, "> " .. l)
          mark(#lines - 1, 0, #lines[#lines], "RelayQuestion")
        end
        if item.fold and #lines - 1 > top then
          table.insert(folds, { from = top, to = #lines - 1, level = 1, state = item })
        end
        last = "steer"
      elseif item.kind == "warning" then
        if #lines > 0 then
          table.insert(lines, "")
        end
        for i, l in ipairs(vim.split(vim.trim(item.text), "\n", { plain = true })) do
          table.insert(lines, (i == 1 and "⚠ " or "  ") .. l)
          mark(#lines - 1, 0, #lines[#lines], "RelayWarning")
        end
        last = "warning"
      elseif item.kind == "error" then
        if #lines > 0 then
          table.insert(lines, "")
        end
        for i, l in ipairs(vim.split(vim.trim(item.text), "\n", { plain = true })) do
          table.insert(lines, (i == 1 and "relay: " or "  ") .. l)
          mark(#lines - 1, 0, #lines[#lines], "RelayError")
        end
        last = "error"
      end
      -- Only what the agent says is markdown: the parser would pair the
      -- `~` of a `~/x` in a file written with one rows below, and strike
      -- through everything between them. Still broken to the pane.
      if item.kind ~= "text" and item.kind ~= "thinking" and #lines > above then
        table.insert(hls, { row = above, rendered = #lines - above, wraps = true })
      end
    end
    -- Broken to the pane, which does not wrap: but for code, which
    -- means what it means by its columns and scrolls sideways, and what
    -- render.nvim drew, to the pane already.
    local keep = {}
    for _, h in ipairs(hls) do
      if h.rendered and not h.wraps then
        for r = h.row, h.row + h.rendered - 1 do
          keep[r] = true
        end
      elseif h.line and CODE_ROWS[h.line] then
        keep[h.row] = true
      end
    end
    drawn_width = text_width(buf)
    local fitted, moved, rows = fit(lines, hls, drawn_width, keep)
    for _, f in ipairs(folds) do
      f.from = rows(f.from)
      f.to = select(2, rows(f.to))
    end
    local function rekey(t)
      local out = {}
      for row, v in pairs(t) do
        out[(rows(row))] = v
      end
      return out
    end
    row_refs, row_changes = rekey(row_refs), rekey(row_changes)
    for _, b in ipairs(row_code) do
      b.from = rows(b.from)
      b.to = select(2, rows(b.to))
    end
    return fitted, moved, folds
  end

  -- While it streams, the window follows the end of it -- unless the
  -- cursor is moved off it, which says it is being read, and again
  -- once the cursor is back on its last line (`G`) or the window
  -- scrolled back down to its end.
  local follow, placed = at_end, not at_end and -1 or nil
  local folds = {}
  -- The window it is shown in: this tab's pane, else one in another
  -- tab, followed there too, so that it is at its end when the user
  -- goes back. -1 where it is not shown.
  local function window()
    local w = vim.fn.bufwinid(buf)
    return w ~= -1 and w or (vim.fn.win_findbuf(buf)[1] or -1)
  end

  -- What `render` last put in the region, `{ lines, hls, folds }`.
  local drawn
  -- How many of `lines` are as they stand in the buffer already, with
  -- the same highlights and folds over them: the turn so far, under
  -- which the new token or tool comes. Never all of them, and never
  -- part of a fold or of what was drawn from markdown, which are made
  -- whole.
  local function standing(lines, hls, new_folds)
    if not drawn or #drawn.lines ~= count then
      return 0
    end
    local same = 0
    local most = math.min(#lines, #drawn.lines) - 1
    while same < most and lines[same + 1] == drawn.lines[same + 1] do
      same = same + 1
    end
    local function alike(a, b)
      return a ~= nil
        and b ~= nil
        and a.row == b.row
        and a.col == b.col
        and a.end_col == b.end_col
        and a.hl == b.hl
        and a.line == b.line
        and a.priority == b.priority
        and a.rendered == b.rendered
        and (a.virt and a.virt[1][1]) == (b.virt and b.virt[1][1])
    end
    local differ = false
    for i = 1, math.max(#hls, #drawn.hls) do
      local a, b = hls[i], drawn.hls[i]
      differ = differ or not alike(a, b)
      for _, h in pairs({ a, b }) do
        if differ or h.rendered and h.row + h.rendered > same then
          same = math.min(same, h.row)
        end
      end
    end
    differ = false
    for i = 1, math.max(#new_folds, #drawn.folds) do
      local a, b = new_folds[i], drawn.folds[i]
      differ = differ or not (a and b and a.from == b.from and a.to == b.to and a.level == b.level)
      for _, f in pairs({ a, b }) do
        if differ or f.to >= same then
          same = math.min(same, f.from)
        end
      end
    end
    return same
  end

  -- The items in place of the answer so far, the waiting line under
  -- them while it is still waited on.
  -- What is drawn under a finished answer (`done`), and whether it was
  -- stopped (`fail`): put back each time it is drawn.
  local foot, stopped
  -- Whether the window is still at the end of it, asked before what is
  -- in it changes.
  local function still_followed(win, row)
    if placed and win ~= -1 then
      local cursor = vim.api.nvim_win_get_cursor(win)[1]
      local last = queued_under()
      follow = cursor == placed
        or cursor >= (last and last + 1 or row + count)
        or scrolled_to_end(win)
    end
  end
  local function keep_at_end(win, row)
    if not follow or win == -1 then
      return
    end
    local last = queued_under()
    placed = last and last + 1 or row + count
    vim.api.nvim_win_set_cursor(win, { placed, 0 })
    -- Scrolled to the end, not only kept in view: a fold closed under
    -- the window's top (thinking done, a tool's output) would leave
    -- the end near the top and the pane under it empty.
    vim.api.nvim_win_call(win, function()
      vim.cmd("normal! zb")
    end)
  end
  -- What the last draw took, in milliseconds, and whether one is due
  -- (`render_soon`).
  local cost, late = 0, false
  -- When `render_soon` last drew, in milliseconds.
  local soon_at = -math.huge
  -- Turns the spinner for as long as it is waited on.
  local timer
  -- `keep`: the cursor left where it is, drawn again rather than
  -- coming in (the pane resized).
  local function render(still, keep)
    late = false
    local row = region()
    if not row then
      return
    end
    local started = vim.uv.hrtime()
    local lines, hls, new_folds = compose(not still)
    if still then
      if queued then
        -- Set apart from what came above it by an empty line.
        if lines[#lines] ~= "" then
          table.insert(lines, "")
        end
        table.insert(lines, waiting())
      else
        -- Empty: what it is doing is said in the bar, whose empty line
        -- goes over this one at the pane's end.
        table.insert(lines, "")
      end
    end
    one_line(lines)
    local same = standing(lines, hls, new_folds)
    local win = window()
    still_followed(win, row)
    local ended = keep and win ~= -1 and at_end_of(win)
    -- Which folds are open, to open them again once rewritten.
    if win ~= -1 then
      vim.api.nvim_win_call(win, function()
        -- One in a closed fold keeps what it was: it cannot be seen.
        for _, f in ipairs(folds) do
          if not f.parent or f.parent.open then
            f.state.open = vim.fn.foldclosed(row + f.from + 1) == -1
          end
        end
      end)
    end
    local lv = {}
    for _, f in ipairs(new_folds) do
      if f.from >= same then
        lv[f.from - same] = ">" .. f.level
        for r = f.from + 1, f.to do
          lv[r - same] = tostring(f.level)
        end
      end
    end
    -- Before the lines they are on go, which would leave them on the one
    -- under the answer.
    vim.api.nvim_buf_clear_namespace(buf, drawn_ns, row + same, row + count)
    vim.api.nvim_buf_clear_namespace(buf, rendered_ns, row + same, row + count)
    write(buf, row + same, row + count, vim.list_slice(lines, same + 1), lv)
    count = #lines
    folds = new_folds
    drawn = { lines = lines, hls = hls, folds = new_folds }
    if win ~= -1 then
      vim.api.nvim_win_call(win, function()
        -- The outer before those in them, which open only where it is.
        for _, f in ipairs(folds) do
          if f.from >= same and f.state.open and (not f.parent or f.parent.open) then
            vim.cmd(("silent! %dfoldopen"):format(row + f.from + 1))
          end
        end
      end)
    end
    for _, h in ipairs(hls) do
      if h.rendered then
        -- One that ends where the change starts went with what was
        -- cleared from there.
        if h.row + h.rendered >= same then
          local at = { row + h.row, 0 }
          local kept = vim.api.nvim_buf_get_extmarks(buf, rendered_ns, at, at, {})[1]
          pcall(vim.api.nvim_buf_set_extmark, buf, rendered_ns, row + h.row, 0, {
            id = kept and kept[1],
            end_row = row + h.row + h.rendered,
          })
        end
      elseif h.row < same then -- luacheck: ignore 542
        -- As it was.
      elseif h.line then
        pcall(vim.api.nvim_buf_set_extmark, buf, drawn_ns, row + h.row, 0, {
          line_hl_group = h.line,
          priority = 150,
        })
      elseif h.virt then
        pcall(vim.api.nvim_buf_set_extmark, buf, drawn_ns, row + h.row, 0, {
          virt_text = h.virt,
          virt_text_pos = "eol",
        })
      else
        pcall(vim.api.nvim_buf_set_extmark, buf, drawn_ns, row + h.row, h.col, {
          end_col = h.end_col,
          hl_group = h.hl,
          priority = h.priority or 200,
        })
      end
    end
    if still then
      local w = row + count - 1
      wait_mark = vim.api.nvim_buf_set_extmark(buf, ns, w, 0, {
        id = wait_mark,
        end_row = w + 1,
        hl_group = held and "RelayWaitingUser" or wait_group,
        hl_eol = true,
        priority = 200,
      })
      put_status(not queued)
    else
      if wait_mark then
        vim.api.nvim_buf_del_extmark(buf, ns, wait_mark)
        wait_mark = nil
      end
      put_status(nil)
    end
    if foot then
      vim.api.nvim_buf_set_extmark(buf, drawn_ns, row + count - 1, 0, {
        virt_lines = { { { "" } }, { { foot, "RelayFooter" } } },
      })
      -- The room for the prompt under it, not above: lines on one row
      -- come in the order they were made.
      make_room(buf)
    end
    if stopped then
      local at = vim.api.nvim_buf_get_extmark_by_id(buf, quote_ns, quote, {})[1]
      if at then
        vim.api.nvim_buf_clear_namespace(buf, stopped_ns, at, row + count)
        vim.api.nvim_buf_set_extmark(buf, stopped_ns, at, 0, {
          end_row = row + count,
          hl_group = "RelayCancelled",
          hl_eol = true,
          priority = 300,
        })
      end
    end
    unparsed(buf)
    if not keep then
      keep_at_end(win, row)
    elseif ended and not at_end_of(win) then
      pin_end(win)
    end
    cost = (vim.uv.hrtime() - started) / 1e6
  end
  render(true)

  -- `render(true)` for what comes many times a second: at once after a
  -- pause, else with what else comes until the next draw is due, so that
  -- drawing takes a fifth of the time at most.
  local function render_soon()
    if late then
      return
    end
    local every = math.max(DRAW_MS, math.min(math.floor(cost * 4), LATEST_MS))
    local left = math.ceil(soon_at + every - vim.uv.now())
    if left <= 0 then
      soon_at = vim.uv.now()
      return render(true)
    end
    late = true
    vim.defer_fn(function()
      if late and timer and vim.api.nvim_buf_is_valid(buf) then
        soon_at = vim.uv.now()
        render(true)
      end
    end, left)
  end

  -- The waiting line alone, its seconds counted up where it has some.
  local function render_wait()
    local row = region()
    if not row or not drawn or not wait_mark or #drawn.lines ~= count then
      return render(true)
    end
    put_status(not queued)
    local text = { queued and waiting() or "" }
    one_line(text)
    -- The same (empty, what it is doing said in the bar): written
    -- again, nvim would parse the pane again for nothing. The end of
    -- the answer being written kept in view all the same, where it is
    -- followed; a message queued leaves the pane to it.
    if text[1] == drawn.lines[count] then
      if not queued then
        local win = window()
        still_followed(win, row)
        keep_at_end(win, row)
      end
      return
    end
    local win = window()
    still_followed(win, row)
    local w = row + count - 1
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, w, w + 1, false, text)
    vim.bo[buf].modifiable = false
    -- The room under it went with the line it was on, the last: put
    -- back before scrolling to the end, or the prompt covers the end.
    if drafting() then
      make_room(buf)
    end
    drawn.lines[count] = text[1]
    wait_mark = vim.api.nvim_buf_set_extmark(buf, ns, w, 0, {
      id = wait_mark,
      end_row = w + 1,
      hl_group = held and "RelayWaitingUser" or wait_group,
      hl_eol = true,
      priority = 200,
    })
    keep_at_end(win, row)
  end

  -- Shown, unless put back from before (`M.replay` shows it once).
  -- The list of agents stays up, on this one.
  if not about.restored and not about.tab and listing() then
    M.select(buf)
    M.refresh_list()
  elseif not about.restored and not about.tab then
    local win = show(buf)
    vim.api.nvim_win_set_cursor(win, { first + 1, 0 })
    placed = first + 1
  end

  -- The spinner turns, so the wait is seen to be going on, and the
  -- seconds count up, so a slow one is seen to be slow: the line drawn
  -- again only when the second changes, the spinner alone otherwise.
  timer = vim.uv.new_timer()
  local shown_secs = 0
  local function stop()
    if timer then
      timer:stop()
      timer:close()
      timer = nil
    end
  end
  timer:start(
    SPIN_MS,
    SPIN_MS,
    vim.schedule_wrap(function()
      if not timer then
        return
      end
      if not vim.api.nvim_buf_is_valid(buf) then
        return stop()
      end
      frame = frame % #SPINNER + 1
      local secs = math.floor((vim.uv.now() - began) / 1000)
      if secs ~= shown_secs or not wait_mark then
        shown_secs = secs
        render_wait()
      else
        put_status(not queued)
      end
    end)
  )
  if about.restored then
    stop()
  else
    put_status(true)
  end

  local section = {
    buf = buf,
    question = question,
    -- The pastes collapsed in it and what they stand for
    -- (`M.pastes_of`), shown on `<C-]>`.
    pasted = about.pasted,
    thread = about.thread,
    own = about.own,
    label = about.label,
    file = about.file,
    line = about.line,
    -- The tab it was asked in, where its questions about tools come
    -- up (`relay.permission`).
    tab = about.tab
      or about.origin and vim.api.nvim_win_is_valid(about.origin) and vim.api.nvim_win_get_tabpage(
        about.origin
      )
      or vim.api.nvim_get_current_tabpage(),
  }
  sections[mark_key(buf, quote)] = section

  local function live()
    return timer ~= nil and vim.api.nvim_buf_is_valid(buf)
  end
  -- Still being written: what is said of it can go in it.
  section.live = live

  -- What the line under it says it waits for, a message queued
  -- (`nil`: what it was started with, its turn come), counted from
  -- now. `sent`: not queued but on its way already, and drawn as one
  -- being answered.
  function section.wait(text, sent)
    about.waiting = text or planned
    queued = text ~= nil
    section.queued = queued
    local behind = queued and not sent
    wait_group = behind and "RelayQueued" or "RelayWaiting"
    section.group = behind and "RelayQuestionQueued" or "RelayQuestionPending"
    began = vim.uv.now()
    shown_secs = 0
    if timer and vim.api.nvim_buf_is_valid(buf) then
      local at = vim.api.nvim_buf_get_extmark_by_id(buf, quote_ns, quote, {})[1]
      if at then
        paint(section.group, at, quote)
      end
      render(true)
    end
  end

  -- Where the agent has got to ("starting claude", "claude is
  -- replying"): what the line says it waits for, the clock kept going.
  function section.phase(text)
    if not live() then
      return
    end
    about.waiting = text
    render(true)
  end

  function section.stream(chunk)
    if not live() then
      return
    end
    local tail = items[#items]
    if not tail or tail.kind ~= "text" then
      tail = { kind = "text", text = "" }
      table.insert(items, tail)
    end
    tail.text = tail.text .. chunk
    if activity == "thinking" then
      activity = nil
    end
    render_soon()
  end

  -- A message sent while it answers, taken in by the agent: quoted in
  -- the answer where it was, the reply going on under it.
  -- `fold`: folded to its first line, where it has several.
  function section.steered(text, fold)
    if not live() then
      return
    end
    table.insert(items, { kind = "steer", text = text, fold = fold })
    render(true)
  end

  -- A warning from the agent: a line of its own, not in the answer's
  -- text, so the history does not keep it.
  function section.warn(text)
    if not live() then
      return
    end
    table.insert(items, { kind = "warning", text = text })
    render(true)
  end

  -- The call `id`, and the subagent whose it is, if any.
  local function called(id)
    for _, item in ipairs(items) do
      if item.kind == "tool" and item.id == id then
        return item
      end
      for _, sub in ipairs(item.subs or {}) do
        if sub.id == id then
          return sub, item
        end
      end
    end
  end

  -- Drawn again for a tool: with what else comes meanwhile, where the
  -- answer is over and a subagent of its goes on in the background.
  local again = false
  local function render_tool()
    if live() then
      return render_soon()
    end
    if again then
      return
    end
    again = true
    vim.defer_fn(function()
      again = false
      if vim.api.nvim_buf_is_valid(buf) then
        render(false, true)
      end
    end, LATEST_MS)
  end

  -- A tool called: by the agent, or by its subagent `call.parent`, which
  -- may go on once the answer is over; one of a subagent's own is put
  -- with it, under the agent's.
  function section.tool(call)
    local by, over
    if call.parent then
      by, over = called(call.parent)
      by = over or by
    end
    if not live() and not by or not vim.api.nvim_buf_is_valid(buf) then
      return
    end
    local t = tools.describe(call)
    local item = {
      kind = "tool",
      id = call.id,
      call = t.call,
      ref = t.ref,
      code = t.code,
      agent = t.agent,
      command = t.code and type(call.input) == "table" and call.input.command or nil,
      name = call.name,
      sort = call.kind,
      -- A search, whatever kind the agent gives it (copilot's grep is
      -- "other", its glob "read").
      pattern = type(call.input) == "table" and call.input.pattern ~= nil or nil,
      change = tools.change(call),
      -- What it tells another conversation, whole in its fold.
      told = t.told,
    }
    if by then
      by.subs = by.subs or {}
      table.insert(by.subs, item)
      activity = ("%s: %s"):format(by.agent or "agent", t.doing)
    else
      table.insert(items, item)
      activity = t.doing
    end
    render_tool()
  end

  -- What the task the call `id` started came to: `info.status`
  -- "background" as it is left running there, else how it ended, with
  -- its report and what it took.
  function section.task(id, info)
    local item = called(id)
    if not item or not item.agent then
      return
    end
    if info.status == "background" then
      item.background = true
    else
      item.uses, item.took = info.tools, info.duration
      item.error = info.status ~= "completed"
      item.summary = item.error and (info.status or "stopped") or "done"
      item.output = info.report
      item.reported = true
      for _, sub in ipairs(item.subs or {}) do
        if not sub.summary then
          sub.summary, sub.error = "stopped", true
        end
      end
    end
    render_tool()
  end

  -- Asked whether a tool may run (`yes`), or answered.
  function section.held(yes)
    if not live() then
      return
    end
    held = yes
    render(true)
  end

  -- The agent's plan, whole each time: one checklist in the answer,
  -- where it first came, kept current.
  function section.plan(steps)
    if not live() then
      return
    end
    local item
    for _, it in ipairs(items) do
      if it.kind == "plan" then
        item = it
      end
    end
    if not item then
      item = { kind = "plan" }
      table.insert(items, item)
    end
    item.steps = steps
    render(true)
  end

  -- What it thought, as it comes; folded under "∴ Thinking".
  function section.think(chunk)
    if not live() then
      return
    end
    local tail = items[#items]
    if not tail or tail.kind ~= "thinking" then
      tail = { kind = "thinking", text = "" }
      table.insert(items, tail)
    end
    tail.text = tail.text .. chunk
    activity = "thinking"
    render_soon()
  end

  function section.tool_done(id, result)
    local item, by = called(id)
    if not live() and not by or not vim.api.nvim_buf_is_valid(buf) then
      return
    end
    -- A subagent's report came before, without what claude tells itself
    -- of it (`section.task`), or is still to come.
    if item and not (item.agent and (item.reported or item.background)) then
      -- Paths in it as the calls show them, from the project.
      if type(result.content) == "string" then
        local here = vim.pesc(vim.fn.getcwd() .. "/")
        result = vim.tbl_extend("force", result, { content = result.content:gsub(here, "") })
      end
      item.summary = tools.summary(item.name, result)
      item.error = result.error
      -- An error's too: its summary is its first line, cut.
      item.output = not result.error and item.told or result.content
      if result.diffs then
        item.change = tools.change({ name = item.name, diffs = result.diffs }) or item.change
      end
    end
    activity = nil
    render_tool()
  end

  local function settle()
    stop()
    activity = nil
    -- A tool still running when the turn ends was cut short, but for a
    -- subagent in the background, until the agent is gone.
    for _, item in ipairs(items) do
      if item.kind == "tool" and not (item.background and not about.restored) then
        for _, t in ipairs(vim.list_extend({ item }, item.subs or {})) do
          if not t.summary then
            t.summary, t.error = "stopped", true
          end
        end
      end
    end
    if not vim.api.nvim_buf_is_valid(buf) then
      return false
    end
    return true
  end

  -- `✻ 12s · 2 tools · 340 tokens`, as Claude Code says what a turn
  -- took: the time is relay's own, from asking to the end, so a
  -- one-shot answer has one too.
  local function footer(meta)
    local parts = { "✻ " .. require("common.time").duration(vim.uv.now() - began) }
    local n = 0
    for _, item in ipairs(items) do
      if item.kind == "tool" then
        n = n + 1
      end
    end
    if n > 0 then
      table.insert(parts, ("%d tool%s"):format(n, n == 1 and "" or "s"))
    end
    -- None at all is a slash command's, which no model answered.
    if meta and meta.tokens and meta.tokens > 0 then
      table.insert(parts, ("%d tokens"):format(meta.tokens))
    end
    return table.concat(parts, " · ")
  end

  -- The answer, whole. What streamed is kept when there was any -- it
  -- has the text from before the tools as well as after -- and `text`
  -- stands for it otherwise (a one-shot answer streams nothing).
  -- `meta` is what the agent said of the turn (`{ tokens }`).
  function section.done(text, meta)
    if not settle() then
      return
    end
    local said = {}
    for _, item in ipairs(items) do
      if item.kind == "text" and vim.trim(item.text) ~= "" then
        table.insert(said, vim.trim(item.text))
      end
    end
    if #said == 0 then
      table.insert(items, { kind = "text", text = text })
      said = { text }
    end
    section.raw = table.concat(said, "\n\n")
    -- Under the answer rather than in it: it is not the answer's text,
    -- and a yank should not pick it up.
    if not about.restored and not (meta and meta.quiet) then
      foot = footer(meta)
    end
    render(false)
    local row = region()
    if row and foot then
      -- Followed to its end: scrolled so the footer under the last line
      -- is seen too, which keeping the cursor's line in view does not.
      local pane = window()
      if
        follow
        and pane ~= -1
        and placed == row + count
        and placed == vim.api.nvim_buf_line_count(buf)
        and vim.api.nvim_win_get_cursor(pane)[1] == placed
      then
        vim.api.nvim_win_call(pane, function()
          vim.cmd("normal! zb")
        end)
      end
    end
    local at = vim.api.nvim_buf_get_extmark_by_id(buf, quote_ns, quote, {})[1]
    if at then
      paint("RelayQuestion", at, quote)
    end
  end

  -- An error in place of the answer, under any tools that ran: plain,
  -- in the error colour; the history keeps what was said before it. One
  -- stopped by the user (`cancelled`) is, question and all, in
  -- `RelayCancelled`.
  function section.fail(err)
    if not settle() then
      return
    end
    local said = {}
    for _, item in ipairs(items) do
      if item.kind == "text" and vim.trim(item.text) ~= "" then
        table.insert(said, vim.trim(item.text))
      end
    end
    section.raw = #said > 0 and table.concat(said, "\n\n") or nil
    table.insert(items, { kind = "error", text = err })
    stopped = err == "cancelled"
    render(false)
    local at = vim.api.nvim_buf_get_extmark_by_id(buf, quote_ns, quote, {})[1]
    if at then
      paint("RelayQuestion", at, quote)
    end
  end

  -- Drawn again at the pane's width: all but its code is broken to it.
  function section.redraw()
    local width = text_width(buf)
    if not region() or width == drawn_width then
      return
    end
    -- The question broken again too, its colour kept.
    local at = vim.api.nvim_buf_get_extmark_by_id(buf, quote_ns, quote, { details = true })
    if at[1] then
      local lines = quoted(question, width)
      if
        #lines ~= asked
        or not vim.deep_equal(lines, vim.api.nvim_buf_get_lines(buf, at[1], at[1] + asked, false))
      then
        local win = vim.fn.bufwinid(buf)
        local function closed()
          return vim.fn.foldclosed(at[1] + 1) ~= -1
        end
        local open = win ~= -1 and not vim.api.nvim_win_call(win, closed)
        local was = asked
        asked = #lines
        write(buf, at[1], at[1] + was, lines, quote_levels(0))
        if open then
          vim.api.nvim_win_call(win, function()
            vim.cmd(("silent! %dfoldopen"):format(at[1] + 1))
          end)
        end
        paint(at[3].hl_group, at[1], quote)
      end
    end
    render(live(), true)
  end

  local function kept_tool(item)
    local output = vim.split(vim.trim(item.output or ""), "\n", { plain = true })
    local more = math.max(0, #output - OUTPUT) + (item.more or 0)
    return {
      kind = "tool",
      name = item.name,
      sort = item.sort,
      pattern = item.pattern,
      call = item.call,
      code = item.code,
      command = item.command,
      ref = item.ref,
      summary = item.summary,
      error = item.error,
      change = item.change,
      output = item.output and table.concat(vim.list_slice(output, 1, OUTPUT), "\n") or nil,
      more = more > 0 and more or nil,
      agent = item.agent,
      background = item.background,
      uses = item.uses,
      took = item.took,
      subs = item.subs and vim.tbl_map(kept_tool, item.subs) or nil,
    }
  end

  -- What the history keeps of the answer: its text, what the agent
  -- thought and its tool calls, in order, each tool's output cut to
  -- the lines it shows.
  function section.kept()
    local out = {}
    for _, item in ipairs(items) do
      if item.kind == "text" and vim.trim(item.text) ~= "" then
        table.insert(out, { kind = "text", text = item.text })
      elseif item.kind == "tool" then
        table.insert(out, kept_tool(item))
      elseif item.kind == "thinking" and vim.trim(item.text) ~= "" then
        table.insert(out, { kind = "thinking", text = item.text })
      elseif item.kind == "plan" or item.kind == "changes" or item.kind == "steer" then
        table.insert(out, vim.deepcopy(item))
      end
    end
    return out
  end

  -- The answer as the history kept it (`kept`), before `done` or
  -- `fail` draws it.
  function section.restore(saved)
    items = vim.deepcopy(saved)
  end

  -- Out of the buffer, question and answer and the blank line before
  -- them (after them, for the first): what was said before a `/clear`.
  function section.remove()
    stop()
    sections[mark_key(buf, quote)] = nil
    if not vim.api.nvim_buf_is_valid(buf) then
      return
    end
    put_status(nil)
    local at = vim.api.nvim_buf_get_extmark_by_id(buf, quote_ns, quote, {})[1]
    if not at then
      return
    end
    local from, to = at, section.tail() + 1
    if from > 0 then
      from = from - 1
    elseif to < vim.api.nvim_buf_line_count(buf) then
      to = to + 1
    end
    vim.api.nvim_buf_clear_namespace(buf, -1, from, to)
    write(buf, from, to, {})
  end

  -- What `gY` copies at `row` and what to call it: the block or command
  -- there, else the last above it in the answer, else the first under.
  -- With `line`, what `gy` does: the line of code or command there, or
  -- nil.
  function section.code_at(row, line)
    local top = region()
    if not top or #row_code == 0 then
      return nil
    end
    local at = row - top
    local above, below
    for _, b in ipairs(row_code) do
      if at >= b.from and at <= b.to then
        if line and b.code then
          return b.code[at - b.base], "the line of code"
        end
        return b.text, b.what
      elseif b.to < at then
        above = b
      elseif not below then
        below = b
      end
    end
    if line then
      return nil
    end
    local b = above or below
    return b.text, b.what
  end

  -- The command of the tool on `row`, run or asked to be, and the tool's
  -- name; nil off one.
  function section.command_at(row)
    local top = region()
    if not top then
      return nil
    end
    for _, b in ipairs(row_code) do
      if b.tool and row - top == b.from then
        return b.text, b.tool
      end
    end
  end

  -- The files `change` (`relay.changes.finish`) a finished turn
  -- changed, under its answer: a fold, open, of a line for each.
  function section.changes(change)
    table.insert(items, vim.tbl_extend("force", change, { kind = "changes", open = true }))
    render(false)
  end

  -- Files `paths` of `change` put back as they were, shown as such,
  -- and kept as such in the history.
  function section.reverted(change, paths)
    local function mark_in(c)
      c.reverted = c.reverted or {}
      for _, p in ipairs(paths) do
        c.reverted[p] = true
      end
    end
    mark_in(change)
    render(false, true)
    local th = section.thread
    if th then
      for _, e in ipairs(th.entries or {}) do
        for _, it in ipairs(type(e.items) == "table" and e.items or {}) do
          if it.kind == "changes" and it.after == change.after and it.before == change.before then
            mark_in(it)
          end
        end
      end
      require("relay.history").save()
    end
  end

  -- The changed files at `row`, for `<C-]>` and reverting:
  -- `{ change, path }`, the path nil on the line over them.
  function section.change_at(row)
    local top = region()
    return top and row_changes[row - top]
  end

  -- Where the tool line at `row` points, for `<C-]>`.
  function section.ref_at(row)
    local top = region()
    return top and row_refs[row - top]
  end

  function section.tail()
    local row = region()
    return row and (row + count - 1) or (vim.api.nvim_buf_line_count(buf) - 1)
  end

  return section
end

return M
