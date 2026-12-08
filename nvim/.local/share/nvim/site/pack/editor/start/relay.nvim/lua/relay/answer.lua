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
-- lines as they are written, and the windows' folds made from it.
local levels = {}
-- Defined with the folds, called where a window is made before them.
local build_folds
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
local aside_ns = vim.api.nvim_create_namespace("relay.answer.aside")
local ICON_GROUPS = { ask = "RelayIconAsk", edit = "RelayIconEdit" }

local hl = require("common.hl")
hl.define({
  RelayQuestionPending = { link = "Comment" },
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
  -- A side question (`/btw`) and its answer, apart from the
  -- conversation.
  RelayAside = { link = "ColorColumn" },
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

-- A question whose answer was stopped, and what it said before: a
-- grey with some of the error's red in it, worked out from both.
hl.watch("relay.cancelled", function()
  vim.api.nvim_set_hl(0, "RelayCancelled", {
    default = true,
    fg = hl.mix(hl.get("Comment", "fg"), hl.get("DiagnosticError", "fg"), 0.45),
  })
end)

-- Where each reference under a question points, by its mark's id.
local refs = {}
-- Each question's section, by the id of the mark over the question.
local quote_ns = vim.api.nvim_create_namespace("relay.answer.quotes")
local sections = {}
local reply, copy, revert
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

-- Set while `M.reset` wipes the buffer, so the conversations on disk
-- stay.
local resetting = false

local function buffer()
  local buf = vim.fn.bufnr(NAME)
  if buf ~= -1 and vim.api.nvim_buf_is_valid(buf) then
    if vim.b[buf].relay_answers then
      return buf
    end
    -- One of its name not made here (a session restored, say): plain
    -- text anyone could type in, out of the way.
    pcall(vim.api.nvim_buf_delete, buf, { force = true })
  end
  buf = vim.api.nvim_create_buf(false, true)
  levels = {}
  vim.api.nvim_buf_set_name(buf, NAME)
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
      "copy the code block or command under the cursor, else the answer's nearest",
    },
    {
      "<C-]>",
      jump,
      "on a path:line or a Read, go to the code; on the files a turn changed, their diff",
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
  -- The threads' agents go with the buffer, and so do the
  -- conversations kept for the next session -- but not when it is
  -- wiped by the editor leaving, or by `M.reset`.
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    callback = function()
      require("relay.session").close_all()
      if vim.v.exiting == vim.NIL and not resetting then
        require("relay.history").clear()
      end
    end,
  })
  -- Its answers with tables drawn again to the pane's new width, once
  -- it has stopped changing: shown first, or resized.
  local width, settling
  vim.api.nvim_create_autocmd({ "WinResized", "VimResized", "BufWinEnter" }, {
    group = vim.api.nvim_create_augroup("relay.answer.resize", { clear = true }),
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
          for _, section in pairs(sections) do
            if section.buf == buf and section.redraw then
              section.redraw()
            end
          end
        end)
      )
    end,
  })
  -- The conversations of the last session, back as they were.
  for _, saved in ipairs(require("relay.history").restore()) do
    M.replay(saved.thread, saved.entries)
  end
  return buf
end

--- Shows `entries` (`{ question, answer, label, file, line, items,
--- error }`) as the sections of thread `th`, answered already: with
--- the tools called between the text where `items` has them, and as
--- stopped or failed where there is an `error`.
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
    -- A question's lines, and a list item's, wrapped under their text
    -- rather than under the `> ` or the bullet ('formatlistpat').
    breakindent = true,
    breakindentopt = "list:-1",
    statuscolumn = "",
    statusline = STATUS,
    winbar = vim.o.laststatus == 3 and STATUS or "",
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
  if split == "tab" then
    vim.cmd("tab split")
    win = vim.api.nvim_get_current_win()
    vim.api.nvim_win_set_buf(win, buf)
    wo.number, wo.relativenumber, wo.signcolumn, wo.foldcolumn = false, false, "no", "0"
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
  build_folds(win, 0, vim.api.nvim_buf_line_count(buf))
  if vim.b[buf].relay_at_end then
    vim.api.nvim_win_set_cursor(win, { vim.api.nvim_buf_line_count(buf), 0 })
  end
  return win
end

--- Shows the answers at the end of the thread that goes on with the
--- agent's conversation `id`, if one is in them (restored from the
--- last session too): true where there was one.
function M.reveal(id)
  local buf = buffer()
  local th = require("relay.history").find(id)
  if not th or not th.last then
    return false
  end
  local win = show(buf)
  pcall(vim.api.nvim_win_set_cursor, win, { th.last.tail() + 1, 0 })
  return true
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

--- Ends every conversation without asking, what is on disk kept: the
--- agents stopped and the buffer wiped. Returns whether it was shown
--- in this tab.
function M.reset()
  local buf = vim.fn.bufnr(NAME)
  if buf == -1 then
    return false
  end
  local shown = vim.fn.bufwinid(buf) ~= -1
  resetting = true
  pcall(vim.api.nvim_buf_delete, buf, { force = true })
  resetting = false
  return shown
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

--- The columns an answer is drawn in: the pane's, where it is shown,
--- else about what a split of the editor would be.
function M.pane_width()
  local pane = vim.fn.bufwinid(NAME)
  if pane == -1 then
    return math.floor(vim.o.columns / 2)
  end
  local info = vim.fn.getwininfo(pane)[1]
  return vim.api.nvim_win_get_width(pane) - (info and info.textoff or 0)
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
  local winid = vim.g.statusline_winid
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

--- Whether the answers are shown in this tab.
function M.shown_here()
  local buf = vim.fn.bufnr(NAME)
  if buf == -1 then
    return false
  end
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_get_buf(win) == buf then
      return true
    end
  end
  return false
end

-- The thread a selection goes to with `:RelaySend`: the latest one in
-- the answers buffer, while that is shown in this tab; nil otherwise.
function M.thread_in_tab()
  if not latest or not latest.thread or not vim.api.nvim_buf_is_valid(latest.buf) then
    return nil
  end
  return M.shown_here() and latest.thread or nil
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
local stopped_ns = vim.api.nvim_create_namespace("relay.answer.stopped")

-- The rows render.nvim drew, each run of them under one mark that keeps
-- to them as the buffer changes around it. Drawn, an answer is no
-- longer markdown, and the buffer's own markdown highlighting must keep
-- off it: a ruled table is a paragraph to the parser, which pairs the
-- `~` of `~8,500` with the one of `~6,300` rows below and strikes
-- through everything between, concealing the tildes too.
local rendered_ns = vim.api.nvim_create_namespace("relay.answer.rendered")

-- The markdown parser of `buf` told to read every row but the drawn
-- ones. Nothing where the buffer has no parser.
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
  local info = win ~= -1 and vim.fn.getwininfo(win)[1] or nil
  local width = win ~= -1 and vim.api.nvim_win_get_width(win) - (info and info.textoff or 0) - 1
    or 80
  local ok2, lines, hls = pcall(function()
    -- Prose to a width that reads; a table to the pane's, its cells
    -- wrapped rather than the pane wrapping its rows. An agent's line
    -- breaks meant, not an editor's wrapping: kept.
    local chunks = md.render(
      vim.split(text, "\n", { plain = true }),
      { width = math.min(width, 100), tables = width, join = false }
    )
    return require("render.draw").flatten(chunks, 0)
  end)
  if not ok2 or type(lines) ~= "table" then
    return nil
  end
  return lines, hls
end

-- The fenced blocks in `lines`, an answer's: `{ from, to, text }`,
-- `from` and `to` the rows of the fences from 0 (`to` the last line
-- where it is not closed yet), `text` what is between them with the
-- fence's indent taken off.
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
    return { from = b.from, to = b.to, text = table.concat(b.body, "\n") }
  end, out)
end

-- `gy` on an answer: the code block under the cursor, else the last
-- one above it in the answer, else the first under it; on a tool's
-- line, the command it ran. Where `p` and the system's paste find it.
function copy()
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  local found = vim.api.nvim_buf_get_extmarks(0, quote_ns, { row, -1 }, { 0, 0 }, { limit = 1 })
  local section = found[1] and sections[found[1][1]]
  local text, what = nil, nil
  if section and section.code_at then
    text, what = section.code_at(row)
  end
  if not text then
    return notify.warn("no code block or command here to copy")
  end
  require("common.yank").copy(text, { notify = what })
end

-- The question being typed, while there is one (`M.draft`).
local drafting
-- The room left under the answers for it, so it covers none of them.
local room_ns = vim.api.nvim_create_namespace("relay.answer.room")

local function level_of(row)
  local l = levels[row]
  return l and tonumber(l:match("%d+")) or 0
end

-- The folds of rows `from` to `stop` (from 0, `stop` excluded) in
-- `win`, made from `levels`: each from its `>n` row to the last row
-- after it at level n or deeper. Closed, as made: those in others
-- first, a range on a closed fold reaching over the whole of it.
function build_folds(win, from, stop)
  local made = {}
  for row = from, stop - 1 do
    local l = levels[row]
    local n = l and tonumber(l:match("^>(%d+)"))
    if n then
      local last = row
      while last + 1 < stop do
        local next = levels[last + 1]
        local deeper = level_of(last + 1) > n or (level_of(last + 1) == n and next:sub(1, 1) ~= ">")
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
  local wins = vim.tbl_filter(function(w)
    return vim.w[w].relay_folds == true
  end, vim.fn.win_findbuf(buf))
  for _, w in ipairs(wins) do
    drop_folds(w, from, stop)
  end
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
  for _, w in ipairs(wins) do
    build_folds(w, from, from + #lines)
  end
  if drafting then
    make_room(buf)
  end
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
-- another window; `<C-c>` or `:q` drops it, back to `opts.origin`.
--
-- `opts` is `{ label, origin, submit, newline, normal, hide, close,
-- items, paste, again, unqueue, cycle, mode_key }`: `normal` the
-- insert-mode key out of typing, there `hide` and `close` the answers'
-- own; `items(line)` the menu for the first
-- line as typed (the agent's slash commands), and the column it
-- replaces from; `paste` as `common.paste` takes it, a long paste
-- collapsed; `unqueue()` the last message queued, taken back, or nil;
-- `cycle()` on `mode_key`, the conversation's next mode.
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
    -- Scrolled while it was a row short (a new line typed): back to its
    -- top once it all fits.
    if vim.api.nvim_win_text_height(win, {}).all <= rows then
      vim.api.nvim_win_call(win, function()
        vim.fn.winrestview({ topline = 1, topfill = 0 })
      end)
    end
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
    local back = vim.fn.bufwinid(answers)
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

  -- Sent, and emptied for the next message, still typed in as a
  -- terminal agent's prompt is; that one goes on in the conversation
  -- (`opts.again`). The handler runs from the window the prompt was
  -- opened from, as it was asked there.
  local handler = on_text
  -- Where `<Up>` has got to in what was sent, and what was being typed
  -- before it; nil while typing.
  local recalled
  local function send()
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
      fn(text, shown ~= text and shown or nil)
      -- Back in it, unless what was sent opened something to answer
      -- (a list to pick from, a question), which is not typed in.
      local here = vim.api.nvim_get_current_win()
      if here == back or here == win or here == vim.fn.bufwinid(answers) then
        enter()
      else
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
    if vim.fn.pumvisible() == 1 or row > 1 then
      return pass("<Up>")
    end
    local queued = opts.unqueue and opts.unqueue()
    if queued then
      local now = typed()
      recalled = nil
      return set_text(vim.trim(now) ~= "" and (queued .. "\n" .. now) or queued)
    end
    local list = sent_list()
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
    if vim.fn.pumvisible() == 1 or row < vim.api.nvim_buf_line_count(buf) or not recalled then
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
  for _, mode in ipairs({ "i", "n" }) do
    map(mode, "<Esc>", leave)
    -- An answer being written stopped first, what is typed kept: the
    -- answer says `<C-c>` stops it, and this is where the cursor is.
    map(mode, "<C-c>", function()
      if not (opts.stop and opts.stop()) then
        drop()
      end
    end)
    map(mode, "<Up>", up)
    map(mode, "<Down>", down)
  end
  -- Back to the answers, as `<Esc>`, what was typed kept. In normal
  -- mode in it, the answers' own keys: the pane closed, what was typed
  -- kept, or every conversation ended.
  map("i", opts.normal, leave)
  map("n", opts.hide, function()
    leave()
    M.hide()
  end)
  map("n", opts.close, function()
    leave()
    M.close()
  end)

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
  -- The conversation's next mode, as in the answers; with the menu up,
  -- its previous item.
  if opts.cycle then
    for _, mode in ipairs({ "i", "n" }) do
      map(mode, opts.mode_key, function()
        if mode == "i" and vim.fn.pumvisible() == 1 then
          return pass("<C-p>")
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
  -- Its window closed with `:q` drops it; the pane closed hides it,
  -- back when the answers are.
  vim.api.nvim_create_autocmd("WinClosed", {
    group = group,
    callback = function(args)
      local closed = tonumber(args.match)
      if closed == win and not me.hiding then
        win = nil
        vim.schedule(drop)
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
  if drafting and drafting.alive() then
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
-- `about` is `{ label, file, line, origin, waiting, thread, after,
-- aside }`:
-- the reference shown under the question (none for a reply), the file
-- and line `<C-]>` on it goes to, the window it was asked from, what
-- the request is, the thread it belongs to, the section it follows
-- (the end of the buffer otherwise), and whether it is a side question
-- (`/btw`), set apart by its background.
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
  local planned = about.waiting
  -- Whether it waits on the user, asked whether a tool may run.
  local held = false
  local function waiting()
    if held then
      return "waiting for you · <C-c> to stop"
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
  -- The code blocks and commands to copy, `{ from, to, text, what }`
  -- by rows from the region's top, in order.
  local row_code = {}
  -- The files a turn changed, by row offset: `{ change, path }`, the
  -- path nil on the line over them.
  local row_changes = {}

  -- A tool call as its lines and their highlights, rows from 0: the
  -- call, what it gave, an edit's change and the first lines of its
  -- output.
  local function tool_block(item)
    local lines, hls = {}, {}
    local function mark(row, from, to, group, priority)
      table.insert(hls, { row = row, col = from, end_col = to, hl = group, priority = priority })
    end
    local dot = item.summary and "●" or "○"
    local line = dot .. " " .. item.call
    -- Failed or refused: said on the call's own line, in sight while
    -- it is folded.
    local failed = item.summary and item.error
    -- Its first line whole, wrapped rather than cut.
    local reason = failed
      and (vim.trim(item.output or ""):match("[^\n]+") or item.summary:gsub("^error:%s*", ""))
    if failed then
      line = line .. "  ✗ " .. reason
    end
    table.insert(lines, line)
    local status = not item.summary and "RelayToolRunning"
      or item.error and "RelayToolFailed"
      or "RelayToolDone"
    local call_end = #dot + 1 + #item.call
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
    if item.summary and not failed then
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
        local l = "    " .. output[i]:gsub("\t", "  ")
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
    local last
    -- The tools after the first of a run, drawn with it.
    local skip = 0
    for n, item in ipairs(items) do
      if n <= skip then -- luacheck: ignore 542
        -- Drawn with the first of its run.
      elseif item.kind == "text" then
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
          if drawn then
            table.insert(hls, { row = base, rendered = #drawn })
          end
          for _, h in ipairs(drawn_hls or {}) do
            mark(base + h.row, h.col, h.end_col, h.hl)
          end
          for _, b in ipairs(fenced(vim.list_slice(lines, base + 1))) do
            b.from, b.to, b.what = base + b.from, base + b.to, "the code block"
            table.insert(row_code, b)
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
        -- refused stands apart, in sight.
        local function refused(t)
          return t.summary ~= nil and t.error
        end
        local run = { item }
        local j = n + 1
        while items[j] and not refused(item) do
          local next_item = items[j]
          if next_item.kind == "tool" and refused(next_item) then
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
          local block, block_hls = tool_block(t)
          local top = #lines
          for _, l in ipairs(block) do
            table.insert(lines, indent .. l)
          end
          for _, h in ipairs(block_hls) do
            if h.line then
              table.insert(hls, { row = top + h.row, line = h.line })
            else
              mark(top + h.row, h.col + #indent, h.end_col + #indent, h.hl, h.priority)
            end
          end
          if t.ref then
            row_refs[top] = t.ref
          end
          if t.command then
            table.insert(row_code, { from = top, to = top, text = t.command, what = "the command" })
          end
          if #lines - 1 > top then
            table.insert(folds, {
              from = top,
              to = #lines - 1,
              level = group and 2 or 1,
              state = t,
              parent = group,
            })
          end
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

  -- A side question's background, from the question to the end of
  -- its answer as it stands.
  local shaded
  local function shade()
    local at = about.aside and vim.api.nvim_buf_get_extmark_by_id(buf, quote_ns, quote, {})[1]
    local row = region()
    if not at or not row then
      return
    end
    shaded = vim.api.nvim_buf_set_extmark(buf, aside_ns, at, 0, {
      id = shaded,
      end_row = math.min(row + count, vim.api.nvim_buf_line_count(buf)),
      hl_group = "RelayAside",
      hl_eol = true,
      priority = 50,
    })
  end

  -- The items in place of the answer so far, the waiting line under
  -- them while it is still waited on.
  -- What is drawn under a finished answer (`done`), and whether it was
  -- stopped (`fail`): put back each time it is drawn.
  local foot, stopped
  -- `keep`: the cursor left where it is, drawn again rather than
  -- coming in (the pane resized).
  local function render(still, keep)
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
      lv[f.from] = ">" .. f.level
      for r = f.from + 1, f.to do
        lv[r] = tostring(f.level)
      end
    end
    write(buf, row, row + count, lines, lv)
    count = #lines
    folds = new_folds
    if win ~= -1 then
      vim.api.nvim_win_call(win, function()
        -- The outer before those in them, which open only where it is.
        for _, f in ipairs(folds) do
          if f.state.open and (not f.parent or f.parent.open) then
            vim.cmd(("silent! %dfoldopen"):format(row + f.from + 1))
          end
        end
      end)
    end
    vim.api.nvim_buf_clear_namespace(buf, drawn_ns, row, row + count)
    vim.api.nvim_buf_clear_namespace(buf, rendered_ns, row, row + count)
    for _, h in ipairs(hls) do
      if h.rendered then
        pcall(vim.api.nvim_buf_set_extmark, buf, rendered_ns, row + h.row, 0, {
          end_row = row + h.row + h.rendered,
        })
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
        hl_group = "RelayWaiting",
        hl_eol = true,
        priority = 200,
      })
    elseif wait_mark then
      vim.api.nvim_buf_del_extmark(buf, ns, wait_mark)
      wait_mark = nil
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
    if follow and not keep and win ~= -1 then
      placed = row + count
      vim.api.nvim_win_set_cursor(win, { placed, 0 })
      -- Scrolled to the end, not only kept in view: a fold closed under
      -- the window's top (thinking done, a tool's output) would leave
      -- the end near the top and the pane under it empty.
      vim.api.nvim_win_call(win, function()
        vim.cmd("normal! zb")
      end)
    end
    shade()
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
  shade()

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

  -- What the line under it says it waits for (`nil`: what it was
  -- started with), counted from now.
  function section.wait(text)
    about.waiting = text or planned
    began = vim.uv.now()
    if timer and vim.api.nvim_buf_is_valid(buf) then
      render(true)
    end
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
  -- text, so the history does not keep it.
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
      command = t.code and type(call.input) == "table" and call.input.command or nil,
      name = call.name,
      sort = call.kind,
      -- A search, whatever kind the agent gives it (copilot's grep is
      -- "other", its glob "read").
      pattern = type(call.input) == "table" and call.input.pattern ~= nil or nil,
      change = tools.change(call),
    })
    activity = t.doing
    render(true)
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
    render(true)
  end

  function section.tool_done(id, result)
    if not live() then
      return
    end
    for _, item in ipairs(items) do
      if item.kind == "tool" and item.id == id then
        -- Paths in it as the calls show them, from the project.
        if type(result.content) == "string" then
          local here = vim.pesc(vim.fn.getcwd() .. "/")
          result = vim.tbl_extend("force", result, { content = result.content:gsub(here, "") })
        end
        item.summary = tools.summary(item.name, result)
        item.error = result.error
        -- An error's too: its summary is its first line, cut.
        item.output = result.content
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
      local pane = vim.fn.bufwinid(buf)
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

  -- Drawn again at the pane's width, once it is answered: what is
  -- drawn to it is a table.
  function section.redraw()
    if
      live()
      or not section.raw
      or not section.raw:find("\n%s*|") and not section.raw:find("^%s*|")
    then
      return
    end
    render(false, true)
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
        local output = vim.split(vim.trim(item.output or ""), "\n", { plain = true })
        local more = math.max(0, #output - OUTPUT) + (item.more or 0)
        table.insert(out, {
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
        })
      elseif item.kind == "thinking" and vim.trim(item.text) ~= "" then
        table.insert(out, { kind = "thinking", text = item.text })
      elseif item.kind == "plan" or item.kind == "changes" then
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
    sections[quote] = nil
    if not vim.api.nvim_buf_is_valid(buf) then
      return
    end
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

  -- What `gy` copies at `row` and what to call it: the block or command
  -- there, else the last above it in the answer, else the first under.
  function section.code_at(row)
    local top = region()
    if not top or #row_code == 0 then
      return nil
    end
    local at = row - top
    local above, below
    for _, b in ipairs(row_code) do
      if at >= b.from and at <= b.to then
        return b.text, b.what
      elseif b.to < at then
        above = b
      elseif not below then
        below = b
      end
    end
    local b = above or below
    return b.text, b.what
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
