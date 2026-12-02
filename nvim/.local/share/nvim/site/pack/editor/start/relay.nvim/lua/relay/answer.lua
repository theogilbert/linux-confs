-- The answers to `:RelayAsk`, one markdown buffer for all of them,
-- newest at the bottom, so earlier ones stay to scroll back to.
local config = require("relay.config")
local notify = require("common.notify").new("relay")
local tools = require("relay.tools")
local usage = require("relay.usage")

local M = {}

local NAME = "relay://answers"
-- The fold level of each row, as `foldexpr` reads it: ">1" where a
-- fold starts (a tool's call, thinking's header), "1" in it. Kept with
-- the lines as they are written, rather than marked after, so the
-- levels are right when nvim works the folds out.
local levels = {}
-- At most this many lines of a tool's output are shown under it.
-- Each step of a plan, by its state: its box and colour.
local PLAN = {
  pending = { "☐", "RelayPlanPending" },
  in_progress = { "◐", "RelayPlanActive" },
  completed = { "☑", "RelayPlanDone" },
}

local OUTPUT = 20
local ns = vim.api.nvim_create_namespace("relay.answer")

-- A question is grey until its answer is in, then plain text: the way
-- Claude Code shows a prompt it has not got to yet. `default`, so a
-- colorscheme or the user can set their own.
-- The reference under it is italic, in the colour of a comment, and the
-- line that says what is being waited for is a comment.
local refs_ns = vim.api.nvim_create_namespace("relay.answer.refs")
-- The icon before a prompt (`answer.icons`), in its action's colour.
local icons_ns = vim.api.nvim_create_namespace("relay.answer.icons")
local ICON_GROUPS = { ask = "RelayIconAsk", edit = "RelayIconEdit" }

local hl = require("common.hl")
hl.define({
  RelayQuestionPending = { link = "Comment" },
  -- The question being typed: its own background, the text as typed.
  RelayDraft = { link = "CursorLine" },
  RelayDraftPrompt = { link = "Comment" },
  RelayDraftHint = { link = "Comment" },
  -- A prompt answered stands apart from the answers under it, and the
  -- icon before it says which action sent it.
  RelayQuestion = { link = "Title" },
  RelayIconAsk = { link = "DiagnosticInfo" },
  RelayIconEdit = { link = "DiagnosticWarn" },
  -- The line that says what is waited for, set apart from the grey
  -- of the prompt under it.
  RelayWaiting = { link = "DiagnosticInfo" },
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
  -- A conversation from before its `/clear`.
  RelayCleared = { link = "Comment" },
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
-- A comment's colour in italics, which a link cannot say: worked out
-- again for every colorscheme.
hl.watch("relay.reference", function()
  vim.api.nvim_set_hl(
    0,
    "RelayReference",
    { default = true, fg = hl.get("Comment", "fg"), italic = true }
  )
end)

-- Where each reference under a question points, by its mark's id.
local refs = {}
-- Each question's section, by the id of the mark over the question.
local quote_ns = vim.api.nvim_create_namespace("relay.answer.quotes")
local sections = {}
local reply, copy
-- The last section of a thread, for `:RelaySend` to add to.
local latest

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

-- `<C-]>` on a reference goes to the code it names; anywhere else it is
-- the tag jump it always was.
local function jump()
  local buf = vim.api.nvim_get_current_buf()
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  local ref
  for _, m in ipairs(vim.api.nvim_buf_get_extmarks(buf, refs_ns, { row, 0 }, { row, -1 }, {})) do
    ref = ref or refs[m[1]]
  end
  -- ...or a file a tool read, on that tool's line.
  if not ref then
    local found = vim.api.nvim_buf_get_extmarks(buf, quote_ns, { row, -1 }, { 0, 0 }, { limit = 1 })
    local section = found[1] and sections[found[1][1]]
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

local function buffer()
  local buf = vim.fn.bufnr(NAME)
  if buf ~= -1 and vim.api.nvim_buf_is_valid(buf) then
    return buf
  end
  buf = vim.api.nvim_create_buf(false, true)
  levels = {}
  vim.api.nvim_buf_set_name(buf, NAME)
  vim.bo[buf].bufhidden = "hide"
  vim.bo[buf].filetype = "markdown"
  vim.bo[buf].modifiable = false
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
      "stop the answer being written",
    },
    {
      config.keys.mode,
      function()
        require("relay").cycle_mode()
      end,
      "next mode for the conversation: read-only, ask, ...",
    },
    {
      config.keys.copy,
      function()
        copy()
      end,
      "copy the answer's markdown, as written",
    },
    { "<C-]>", jump, "on a path:line or a Read, go to the code" },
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
  -- The threads' agents go with the buffer, and so do the
  -- conversations kept for the next session -- but not when it is
  -- wiped by the editor leaving.
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    callback = function()
      require("relay.session").close_all()
      if vim.v.exiting == vim.NIL then
        require("relay.history").clear()
      end
    end,
  })
  -- The conversations of the last session, back as they were.
  for _, saved in ipairs(require("relay.history").restore()) do
    M.replay(saved.thread, saved.entries)
  end
  return buf
end

--- Shows `entries` (`{ question, answer, label, file, line }`) as the
--- sections of thread `th`, answered already.
function M.replay(th, entries)
  for _, e in ipairs(entries) do
    local section = M.start(e.question, {
      label = e.label,
      file = e.file,
      line = e.line,
      thread = th,
      after = th.last,
      restored = true,
    })
    section.done(e.answer ~= "" and e.answer or "…")
    table.insert(th.sections, section)
    th.last = section
  end
end

-- The pane's status line, in place of the buffer's name: who answers
-- and in what mode, then what the conversation has used and what the
-- account has left. A window bar instead where the status line is
-- global (`laststatus=3`).
local STATUS = "%{%v:lua.require'relay.answer'.statusline()%}"
local function redraw()
  vim.schedule(function()
    pcall(vim.cmd.redrawstatus, { bang = true })
  end)
end
usage.on_change(redraw)
require("relay.session").on_change(redraw)

local function show(buf)
  local win = vim.fn.bufwinid(buf)
  if win ~= -1 then
    return win
  end
  local split = config.answer.split
  -- Prose, not code: wrapped, no gutter beside it.
  -- Each tool call and thinking folded to its first line, drawn as it
  -- is (`foldtext` empty), until opened.
  local wo = {
    wrap = true,
    linebreak = true,
    statuscolumn = "",
    statusline = STATUS,
    winbar = vim.o.laststatus == 3 and STATUS or "",
    foldmethod = "expr",
    foldexpr = "v:lua.require'relay.answer'.foldexpr()",
    foldtext = "",
    foldlevel = 0,
    foldenable = true,
    fillchars = "fold: ,eob: ",
    -- Not the code window's, which a split copies: a highlight set on
    -- it for a moment (a flash on entering) would stay on the pane.
    winhighlight = "",
  }
  if split == "tab" then
    vim.cmd("tab split")
    win = vim.api.nvim_get_current_win()
    vim.api.nvim_win_set_buf(win, buf)
    wo.number, wo.relativenumber, wo.signcolumn, wo.foldcolumn = false, false, "no", "0"
    for name, value in pairs(wo) do
      vim.wo[win][name] = value
    end
    return win
  end
  -- A side pane against the editor's edge (`common.pane`), the cursor
  -- left in the code: an answer is read while the code stays in front.
  local vertical = split ~= "horizontal"
  return require("common.pane").open({
    buf = buf,
    side = vertical and "right" or "below",
    edge = "editor",
    size = config.answer.size or (vertical and 80 or 15),
    wo = wo,
  })
end

--- Closes the answers' window in this tab, the buffer kept.
function M.hide()
  local buf = vim.fn.bufnr(NAME)
  local win = buf ~= -1 and vim.fn.bufwinid(buf) or -1
  if win == -1 then
    return
  end
  -- The last window of the editor: nothing to go back to.
  if #vim.api.nvim_tabpage_list_wins(0) == 1 and #vim.api.nvim_list_tabpages() == 1 then
    return vim.cmd("enew")
  end
  vim.api.nvim_win_close(win, false)
end

--- Ends every conversation, after asking through `vim.ui.select`:
--- the agents stopped, the buffer wiped and nothing kept for the next
--- session.
function M.close()
  local buf = vim.fn.bufnr(NAME)
  if buf == -1 then
    return
  end
  -- Through `vim.ui.select`, so it is asked as the user's other
  -- choices are.
  vim.ui.select({ "No", "Yes" }, {
    prompt = "End the conversations and forget them?",
  }, function(choice)
    if choice == "Yes" and vim.api.nvim_buf_is_valid(buf) then
      vim.api.nvim_buf_delete(buf, { force = true })
    end
  end)
end

--- Shows the answers in a split, or closes the one in this tab: the
--- conversations of the last session are in it the first time.
function M.toggle()
  local existing = vim.fn.bufnr(NAME)
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if existing ~= -1 and vim.api.nvim_win_get_buf(win) == existing then
      return vim.api.nvim_win_close(win, false)
    end
  end
  -- Made now, the restored conversations open it themselves.
  show(buffer())
end

-- The section that starts at or above `row`, by its question's mark.
local function section_at(buf, row)
  local found = vim.api.nvim_buf_get_extmarks(buf, quote_ns, { row, -1 }, { 0, 0 }, { limit = 1 })
  return found[1] and sections[found[1][1]]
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

-- The thread `:RelayMode` and the status line are about: the one under
-- the cursor in the answers, the latest otherwise; nil before any.
-- The latest thread, while its answers are still there.
local function latest_thread()
  if latest and latest.thread and vim.api.nvim_buf_is_valid(latest.buf) then
    return latest.thread
  end
  return nil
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
      if sections[m[1]] then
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

function M.current_thread()
  local buf = vim.api.nvim_get_current_buf()
  if vim.api.nvim_buf_get_name(buf) == NAME then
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

--- `claude · sonnet-5-5 · ask   ctx 12% │ 5h 42% · 7d 13%`.
function M.statusline()
  local th = latest_thread()
  local info
  if th then
    info = th:info()
  else
    local backend = config.backends[config.backend] or {}
    local threaded = require("relay.session").spec() ~= nil
    info = {
      agent = config.backend,
      model = backend.model,
      mode = threaded and require("relay.permission").mode() or nil,
    }
  end
  local left = { "%#RelayStatusAgent# " .. escape(info.agent or "relay") }
  if info.model then
    table.insert(left, "%#RelayStatus#" .. escape(tostring(info.model):gsub("^claude%-", "")))
  end
  if info.mode then
    local mode = require("relay.permission").name(info.mode)
    if info.agent_mode then
      mode = mode .. " (" .. info.agent_mode .. ")"
    end
    local group = MODE_GROUPS[info.mode] or "RelayStatusMode"
    table.insert(left, "%#" .. group .. "#" .. escape(mode))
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
  local tail = session_part
  if account ~= "" then
    tail = tail ~= "" and (tail .. "%#RelayUsage#  │  " .. account) or account
  end
  return table.concat(left, "%#RelayStatus# · ") .. "%#RelayStatus#%=" .. tail .. " %*"
end

-- The thread a selection goes to with `:RelaySend`: the latest one in
-- the answers buffer, while that is shown in this tab; nil otherwise.
function M.thread_in_tab()
  if not latest or not latest.thread or not vim.api.nvim_buf_is_valid(latest.buf) then
    return nil
  end
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_get_buf(win) == latest.buf then
      return latest.thread
    end
  end
  return nil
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
-- highlights, or nil to keep the markdown as it was written.
local drawn_ns = vim.api.nvim_create_namespace("relay.answer.drawn")
local fade_ns = vim.api.nvim_create_namespace("relay.answer.faded")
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
  local win = vim.fn.bufwinid(buf)
  local width = win ~= -1 and vim.api.nvim_win_get_width(win) - 1 or 80
  local ok2, lines, hls = pcall(function()
    local chunks =
      md.render(vim.split(text, "\n", { plain = true }), { width = math.min(width, 100) })
    return require("render.draw").flatten(chunks, 0)
  end)
  if not ok2 or type(lines) ~= "table" then
    return nil
  end
  return lines, hls
end

-- `gy` on an answer: its markdown, as it was written, where `p` and the
-- system's paste find it -- what is on the screen is the drawing of it.
function copy()
  local buf = vim.api.nvim_get_current_buf()
  local section
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  local found = vim.api.nvim_buf_get_extmarks(buf, quote_ns, { row, -1 }, { 0, 0 }, { limit = 1 })
  section = found[1] and sections[found[1][1]]
  if not section or not section.raw then
    return notify.warn("no answer here to copy")
  end
  require("common.yank").copy(section.raw, { notify = "the answer's markdown" })
end

-- The question being typed, while there is one (`M.draft`).
local drafting
-- The room left under the answers for it, so it covers none of them.
local room_ns = vim.api.nvim_create_namespace("relay.answer.room")

function M.foldexpr()
  return levels[vim.v.lnum - 1] or "0"
end

-- Empty lines under the last answer, as many as the question being
-- typed takes, scrolled into view where the pane is at its end.
local function make_room(buf)
  if not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  vim.api.nvim_buf_clear_namespace(buf, room_ns, 0, -1)
  local rows = drafting and drafting.height and drafting.height() or 0
  if rows == 0 then
    return
  end
  local blank = {}
  for i = 1, rows do
    blank[i] = { { " ", "Normal" } }
  end
  local last = vim.api.nvim_buf_line_count(buf) - 1
  vim.api.nvim_buf_set_extmark(buf, room_ns, last, 0, { virt_lines = blank })
end

-- The pane at its end, with the cursor on the last line: that line
-- kept above the question being typed rather than under it.
local function keep_end(buf)
  local win = vim.fn.bufwinid(buf)
  if not drafting or win == -1 then
    return
  end
  if vim.api.nvim_win_get_cursor(win)[1] == vim.api.nvim_buf_line_count(buf) then
    vim.api.nvim_win_call(win, function()
      vim.cmd("normal! zb")
    end)
  end
end

-- The buffer is read-only but to relay: what is in it is answers. `lv`
-- is the levels of the new lines, by offset from `from`.
local function write(buf, from, to, lines, lv)
  local stop = to < 0 and vim.api.nvim_buf_line_count(buf) + to + 1 or to
  local delta = #lines - (stop - from)
  local moved = {}
  for row, level in pairs(levels) do
    if row < from then
      moved[row] = level
    elseif row >= stop then
      moved[row + delta] = level
    end
  end
  for offset, level in pairs(lv or {}) do
    moved[from + offset] = level
  end
  levels = moved
  -- A line is one line, whatever an agent or a tool put in it: a
  -- newline left in one is a space, its columns kept.
  for i, l in ipairs(lines) do
    if l:find("[\r\n]") then
      lines[i] = l:gsub("[\r\n]", " ")
    end
  end
  vim.bo[buf].modifiable = true
  local ok, err = pcall(vim.api.nvim_buf_set_lines, buf, from, to, false, lines)
  vim.bo[buf].modifiable = false
  if not ok then
    error(err)
  end
  if drafting then
    make_room(buf)
  end
end

-- Asks for a question in a window of its own across the bottom of the
-- answers pane, no border, the answers scrolled up so it covers none
-- of them. What it is about and the keys are dimmed under it.
-- `on_text(text, shown)` once sent -- `shown` what it showed, where a
-- long paste was collapsed, else nil -- nothing where it is dropped
-- with `<Esc>` or `:q`. The cursor goes back to `opts.origin` either
-- way. Left for another window, it stays open, what was typed kept, to
-- go back to with any key that starts typing in the answers
-- (`M.resume`).
--
-- `opts` is `{ label, origin, submit, newline, items, paste, refuse }`:
-- `items(line)` the menu for the first line as typed (the agent's
-- slash commands), and the column it replaces from; `paste` as
-- `common.paste` takes it, a long paste collapsed; `refuse(text)` why
-- what was typed cannot be sent yet, nil when it can.
function M.draft(opts, on_text)
  -- What a question left unsent held, carried into this one rather
  -- than lost.
  local carried
  if drafting and drafting.take then
    carried = drafting.take()
  end
  local answers = buffer()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "hide"
  vim.b[buf].relay_draft = true
  if carried then
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, carried.lines)
  end
  local me = { buf = buf }
  drafting = me
  local win
  local done = false
  local group = vim.api.nvim_create_augroup("relay.answer.draft", { clear = true })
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
    table.insert(keys, "esc cancel")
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
    if opts.label then
      table.insert(under, { opts.label, "RelayReference" })
      table.insert(under, { "   ", "RelayDraftHint" })
    end
    table.insert(under, { hint(), "RelayDraftHint" })
    vim.api.nvim_buf_set_extmark(buf, deco, count - 1, 0, { virt_lines = { under } })
  end

  -- The rows it takes: its lines as wrapped and the one under them, up
  -- to half the pane.
  me.height = function()
    if not (win and vim.api.nvim_win_is_valid(win)) then
      return 0
    end
    return vim.api.nvim_win_get_height(win)
  end
  local function wanted(pane)
    local rows = vim.api.nvim_win_text_height(win, {}).all
    return math.max(2, math.min(rows, math.floor(vim.api.nvim_win_get_height(pane) / 2)))
  end

  -- Across the bottom of the answers pane, where it is shown; hidden
  -- (what was typed kept) where it is not.
  local function place()
    if done then
      return
    end
    local pane = vim.fn.bufwinid(answers)
    if pane == -1 then
      if win and vim.api.nvim_win_is_valid(win) then
        me.hiding = true
        vim.api.nvim_win_close(win, true)
        me.hiding = false
      end
      win = nil
      return make_room(answers)
    end
    local width = vim.api.nvim_win_get_width(pane)
    local tall = vim.api.nvim_win_get_height(pane)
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
        vim.tbl_extend("force", cfg, { style = "minimal", border = "none", zindex = 40 })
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
    make_room(answers)
    keep_end(answers)
  end

  -- A long paste collapsed, as in the docked prompt.
  local pasting
  if opts.paste then
    pasting = require("common.paste").attach(buf, opts.paste)
    if carried then
      pasting.pasted = carried.pasted
    end
  end
  decorate()

  -- `completeopt` as the menu wants it while it is typed, put back
  -- after: on the buffer where nvim holds it there, globally (0.10)
  -- otherwise.
  local held
  local function menu_options(on)
    if not opts.items then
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
    if drafting == me then
      drafting = nil
    end
    vim.api.nvim_clear_autocmds({ group = group })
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
    return lines, pasted
  end

  local function finish(send)
    if done then
      return
    end
    -- Not to be sent yet (`opts.refuse` says why): kept, typed on.
    if send and opts.refuse and vim.api.nvim_buf_is_valid(buf) then
      local typed = vim.trim(table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n"))
      local why = opts.refuse(pasting and pasting.expand(typed) or typed)
      if why then
        return notify.warn(why)
      end
    end
    vim.cmd("stopinsert")
    local lines = close()
    local shown = vim.trim(table.concat(lines, "\n"))
    local text = pasting and pasting.expand(shown) or shown
    if opts.origin and vim.api.nvim_win_is_valid(opts.origin) then
      vim.api.nvim_set_current_win(opts.origin)
    end
    if send and text ~= "" then
      vim.schedule(function()
        on_text(text, shown ~= text and shown or nil)
      end)
    end
  end

  -- Into it at its end, typing.
  local quieted = false
  local function enter()
    if done then
      return
    end
    show(answers)
    place()
    if not win then
      return
    end
    vim.api.nvim_set_current_win(win)
    menu_options(true)
    -- Completion engines kept out of it: told about the buffer that is
    -- current, which it now is.
    if opts.items and not quieted then
      quieted = true
      require("common.prompt").quiet_engines(buf)
    end
    local count = vim.api.nvim_buf_line_count(buf)
    local last = vim.api.nvim_buf_get_lines(buf, count - 1, count, false)[1] or ""
    vim.api.nvim_win_set_cursor(win, { count, #last })
    vim.cmd(last ~= "" and "startinsert!" or "startinsert")
  end

  me.resume = enter
  -- Its lines and pastes, for a question that takes its place; nil
  -- where nothing was typed.
  me.take = function()
    local lines, pasted = close()
    if vim.trim(table.concat(lines, "\n")) == "" then
      return nil
    end
    return { lines = lines, pasted = pasted }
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
  map("i", opts.submit or "<CR>", function()
    finish(true)
  end)
  map("n", "<CR>", function()
    finish(true)
  end)
  for _, mode in ipairs({ "i", "n" }) do
    map(mode, "<Esc>", function()
      finish(false)
    end)
    map(mode, "<C-c>", function()
      finish(false)
    end)
  end

  -- The menu for the first line, as the docked prompt has it: the
  -- agent's slash commands under `/`.
  if opts.items then
    vim.api.nvim_create_autocmd({ "TextChangedI", "TextChangedP" }, {
      group = group,
      buffer = buf,
      callback = function()
        if vim.api.nvim_win_get_cursor(0)[1] ~= 1 then
          return
        end
        local found, col = opts.items(vim.api.nvim_get_current_line())
        found = found or {}
        if #found > 0 or vim.fn.pumvisible() == 1 then
          pcall(vim.fn.complete, col or 1, found)
        end
      end,
    })
    map("i", "<Tab>", function()
      return vim.fn.pumvisible() == 1 and "<C-n>" or "<Tab>"
    end, { expr = true })
    map("i", "<S-Tab>", function()
      return vim.fn.pumvisible() == 1 and "<C-p>" or "<S-Tab>"
    end, { expr = true })
  end

  vim.api.nvim_create_autocmd({ "TextChangedI", "TextChanged" }, {
    group = group,
    buffer = buf,
    callback = function()
      decorate()
      place()
    end,
  })
  -- Left, it stays as it is, the menu's options put back.
  vim.api.nvim_create_autocmd("WinLeave", {
    group = group,
    buffer = buf,
    callback = function()
      menu_options(false)
      vim.cmd("stopinsert")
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
        vim.schedule(function()
          finish(false)
        end)
      elseif closed == vim.fn.bufwinid(answers) then
        vim.schedule(place)
      end
    end,
  })
  vim.api.nvim_create_autocmd("BufWinEnter", {
    group = group,
    buffer = answers,
    callback = function()
      vim.schedule(place)
    end,
  })
  vim.api.nvim_create_autocmd({ "WinResized", "VimResized" }, {
    group = group,
    callback = function()
      place()
    end,
  })

  -- The pane at its end, the question under the last answer.
  local pane = show(answers)
  vim.api.nvim_win_set_cursor(pane, { vim.api.nvim_buf_line_count(answers), 0 })
  enter()
  return win
end

-- Back into the question left unsent, if there is one: true where
-- there was.
function M.resume()
  if drafting and drafting.resume then
    drafting.resume()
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
-- the request is, the thread it belongs to, and the section it follows
-- (the end of the buffer otherwise).
function M.start(question, about)
  local buf = buffer()
  local start = insertion(buf, about.after)
  local head = vim.tbl_map(function(line)
    return "> " .. line
  end, vim.split(question, "\n", { plain = true }))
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
  local began = vim.uv.now()
  -- What it is doing right now, while a tool runs: "reading x.py".
  local activity
  local function waiting()
    local secs = math.floor((vim.uv.now() - began) / 1000)
    return ("%s · %ds · <C-c> to stop"):format(activity or about.waiting or "waiting", secs)
  end
  -- Replace the buffer's lone empty line rather than add under it.
  local stop_at = vim.api.nvim_buf_line_count(buf) == 1
      and vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] == ""
      and start == 0
      and -1
    or start
  write(buf, start, stop_at, vim.list_extend(head, { waiting() }))

  -- Over the question's lines, above the markdown highlighting.
  local function paint(group, row, id)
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
      refs[ref] = { file = about.file, line = about.line or 1, origin = about.origin }
    end
  end

  -- The answer is the lines after the blank one that ends the head,
  -- found by a mark on that blank line: lines added above move it, and
  -- the answer being rewritten under it does not.
  local anchor = vim.api.nvim_buf_set_extmark(buf, ns, first + #head - lead - 2, 0, {})
  local count = 1
  local wait_mark
  local function region()
    local row = vim.api.nvim_buf_get_extmark_by_id(buf, ns, anchor, {})[1]
    return row and row + 1
  end

  -- The answer as it comes: text, and the tools called between, in the
  -- order they came. `{ kind = "text", text }`, `{ kind = "tool", id,
  -- call, summary, error, ref }` or `{ kind = "error", text }`.
  local items = {}
  -- Where each tool line that points at code ended up, by row offset.
  local row_refs = {}

  -- The items as lines and the highlights over them, rows from 0: the
  -- text as written while it streams, drawn once it is `final`.
  -- `folds` is `{ from, to, item }` rows of each fold.
  local function compose(final)
    local lines, hls, folds = {}, {}, {}
    row_refs = {}
    local function mark(row, from, to, group, priority)
      table.insert(hls, { row = row, col = from, end_col = to, hl = group, priority = priority })
    end
    local last
    for _, item in ipairs(items) do
      if item.kind == "text" then
        local text = vim.trim(item.text)
        if text ~= "" then
          if #lines > 0 then
            table.insert(lines, "")
          end
          local base = #lines
          local drawn, drawn_hls
          if final then
            drawn, drawn_hls = draw(text, buf)
          end
          vim.list_extend(lines, drawn or vim.split(text, "\n", { plain = true }))
          for _, h in ipairs(drawn_hls or {}) do
            mark(base + h.row, h.col, h.end_col, h.hl)
          end
          last = "text"
        end
      elseif item.kind == "tool" then
        if last == "text" then
          table.insert(lines, "")
        end
        local dot = item.summary and "●" or "○"
        local line = dot .. " " .. item.call
        table.insert(lines, line)
        local status = not item.summary and "RelayToolRunning"
          or item.error and "RelayToolFailed"
          or "RelayToolDone"
        mark(#lines - 1, 0, #dot, status)
        mark(#lines - 1, #dot, #line, "RelayToolCall")
        if item.code then
          local at = #dot + 1 + item.code.from
          local command = line:sub(at + 1)
          for _, s in
            ipairs(require("relay.highlight").spans(command, item.code.lang, "RelayCommand"))
          do
            mark(#lines - 1, at + s[1], at + s[2], s[3], 201)
          end
        end
        if item.ref then
          row_refs[#lines - 1] = item.ref
        end
        local top = #lines - 1
        if item.summary then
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
        if #output == 1 and output[1] == item.summary then
          output = { "" }
        end
        if output[1] ~= "" then
          for i = 1, math.min(#output, OUTPUT) do
            local l = "    " .. output[i]:gsub("\t", "  ")
            table.insert(lines, l)
            mark(#lines - 1, 0, #l, "RelayToolResult")
          end
          if #output > OUTPUT then
            local more = ("    … %d more lines"):format(#output - OUTPUT)
            table.insert(lines, more)
            mark(#lines - 1, 0, #more, "RelayToolResult")
          end
        end
        if #lines - 1 > top then
          table.insert(folds, { from = top, to = #lines - 1, item = item })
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
          table.insert(folds, { from = top, to = #lines - 1, item = item })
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
    end
    return lines, hls, folds
  end

  -- While it streams, the window follows the end of it -- until the
  -- cursor is moved in it, which says it is being read.
  local follow, placed = true, nil
  local folds = {}

  -- The items in place of the answer so far, the waiting line under
  -- them while it is still waited on.
  local function render(still)
    local row = region()
    if not row then
      return
    end
    local lines, hls, new_folds = compose(not still)
    if still then
      table.insert(lines, waiting())
    end
    local win = vim.fn.bufwinid(buf)
    if follow and placed and win ~= -1 and vim.api.nvim_win_get_cursor(win)[1] ~= placed then
      follow = false
    end
    -- Which folds are open, to open them again once rewritten.
    if win ~= -1 then
      vim.api.nvim_win_call(win, function()
        for _, f in ipairs(folds) do
          f.item.open = vim.fn.foldclosed(row + f.from + 1) == -1
        end
      end)
    end
    local lv = {}
    for _, f in ipairs(new_folds) do
      lv[f.from] = ">1"
      for r = f.from + 1, f.to do
        lv[r] = "1"
      end
    end
    write(buf, row, row + count, lines, lv)
    count = #lines
    folds = new_folds
    if win ~= -1 then
      vim.api.nvim_win_call(win, function()
        for _, f in ipairs(folds) do
          if f.item.open then
            vim.cmd(("silent! %dfoldopen"):format(row + f.from + 1))
          end
        end
      end)
    end
    vim.api.nvim_buf_clear_namespace(buf, drawn_ns, row, row + count)
    for _, h in ipairs(hls) do
      if h.line then
        pcall(vim.api.nvim_buf_set_extmark, buf, drawn_ns, row + h.row, 0, {
          line_hl_group = h.line,
          priority = 150,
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
        hl_group = "RelayWaiting",
        hl_eol = true,
        priority = 200,
      })
    elseif wait_mark then
      vim.api.nvim_buf_del_extmark(buf, ns, wait_mark)
      wait_mark = nil
    end
    if follow and win ~= -1 then
      placed = row + count
      vim.api.nvim_win_set_cursor(win, { placed, 0 })
      keep_end(buf)
    end
  end
  render(true)

  local win = show(buf)
  vim.api.nvim_win_set_cursor(win, { first + 1, 0 })
  placed = first + 1

  -- The seconds count up, so a slow reply is seen to be waited on.
  local timer = vim.uv.new_timer()
  local function stop()
    if timer then
      timer:stop()
      timer:close()
      timer = nil
    end
  end
  timer:start(
    1000,
    1000,
    vim.schedule_wrap(function()
      if not timer then
        return
      end
      if not vim.api.nvim_buf_is_valid(buf) then
        return stop()
      end
      render(true)
    end)
  )
  if about.restored then
    stop()
  end

  local section = {
    buf = buf,
    thread = about.thread,
    label = about.label,
    file = about.file,
    line = about.line,
  }
  sections[quote] = section
  if about.thread then
    latest = section
  end

  local function live()
    return timer ~= nil and vim.api.nvim_buf_is_valid(buf)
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
    render(true)
  end

  -- A warning from the agent: a line of its own, not in the answer's
  -- text, so neither `gy` nor the history keeps it.
  function section.warn(text)
    if not live() then
      return
    end
    table.insert(items, { kind = "warning", text = text })
    render(true)
  end

  function section.tool(call)
    if not live() then
      return
    end
    local t = tools.describe(call)
    table.insert(items, {
      kind = "tool",
      id = call.id,
      call = t.call,
      ref = t.ref,
      code = t.code,
      name = call.name,
      change = tools.change(call),
    })
    activity = t.doing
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
    render(true)
  end

  function section.tool_done(id, result)
    if not live() then
      return
    end
    for _, item in ipairs(items) do
      if item.kind == "tool" and item.id == id then
        item.summary = tools.summary(item.name, result)
        item.error = result.error
        item.output = not result.error and result.content or nil
        if result.diffs then
          item.change = tools.change({ name = item.name, diffs = result.diffs }) or item.change
        end
      end
    end
    activity = nil
    render(true)
  end

  local function settle()
    stop()
    activity = nil
    -- A tool still running when the turn ends was cut short.
    for _, item in ipairs(items) do
      if item.kind == "tool" and not item.summary then
        item.summary, item.error = "stopped", true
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
    if meta and meta.tokens then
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
    render(false)
    -- Under the answer rather than in it: it is not the answer's text,
    -- and `gy` or a yank should not pick it up.
    local row = region()
    if row and not about.restored and not (meta and meta.quiet) then
      vim.api.nvim_buf_set_extmark(buf, drawn_ns, row + count - 1, 0, {
        virt_lines = { { { "" } }, { { footer(meta), "RelayFooter" } } },
      })
    end
    local at = vim.api.nvim_buf_get_extmark_by_id(buf, quote_ns, quote, {})[1]
    if at then
      paint("RelayQuestion", at, quote)
    end
  end

  -- An error in place of the answer, under any tools that ran: plain,
  -- in the error colour, and nothing for `gy` to copy.
  function section.fail(err)
    if not settle() then
      return
    end
    table.insert(items, { kind = "error", text = err })
    render(false)
    local at = vim.api.nvim_buf_get_extmark_by_id(buf, quote_ns, quote, {})[1]
    if at then
      paint("RelayQuestion", at, quote)
    end
  end

  -- Greyed, question and answer, over their own colours: what was said
  -- before a `/clear`.
  function section.fade()
    local at = vim.api.nvim_buf_get_extmark_by_id(buf, quote_ns, quote, {})[1]
    local row = region()
    if not at or not row then
      return
    end
    vim.api.nvim_buf_set_extmark(buf, fade_ns, at, 0, {
      end_row = row + count,
      hl_group = "RelayCleared",
      hl_eol = true,
      priority = 300,
    })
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
