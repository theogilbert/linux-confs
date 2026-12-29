-- The agents listed in the answers pane, in place of the conversation it
-- shows: a line each, a spinner before one working. The one under the
-- cursor is the tab's conversation, so what is typed in the prompt over
-- the list goes to it, the list left as it is; `<CR>` shows it.
local config = require("relay.config")
local answer = require("relay.answer")

local M = {}

local NAME = "relay://agents"
local ns = vim.api.nvim_create_namespace("relay.agents")
-- How often it is drawn again while an agent works, for the spinner, and
-- while none does, for how long ago each answered.
local SPIN_MS, IDLE_MS = 100, 30000

require("common.hl").define({
  RelayAgentCurrent = { link = "Visual" },
  RelayAgentWorking = { link = "DiagnosticInfo" },
  RelayAgentWaiting = { link = "DiagnosticWarn" },
  RelayAgentAge = { link = "Comment" },
  -- Its first and last prompts, at the bottom of the pane.
  RelayAgentPrompt = { link = "RelayQuestion" },
  RelayAgentLabel = { link = "Comment" },
  RelayAgentRule = { link = "WinSeparator" },
})

local list_buf
-- The conversation on each row, as last drawn.
local rows = {}
local frame = 1
local timer = assert(vim.uv.new_timer())

vim.api.nvim_create_autocmd("TabEnter", {
  group = vim.api.nvim_create_augroup("relay.agents", { clear = true }),
  callback = function()
    M.refresh()
  end,
})

local function valid()
  return list_buf ~= nil and vim.api.nvim_buf_is_valid(list_buf)
end

-- The conversation under the cursor made its tab's.
local function select()
  local buf = rows[vim.api.nvim_win_get_cursor(0)[1]]
  if buf then
    answer.select(buf)
    M.refresh()
  end
end

-- Draws the list, its cursor in each tab on that tab's conversation.
-- Returns whether an agent works.
local function draw()
  local lines, marks, working = {}, {}, false
  rows = {}
  for i, c in ipairs(answer.conversations()) do
    local state = answer.state(c.buf)
    local mark
    if state == "working" then
      working = true
      mark = { answer.SPINNER[frame], "RelayAgentWorking" }
    elseif state == "waiting" then
      mark = { "!", "RelayAgentWaiting" }
    end
    local entries = c.thread and c.thread.entries or {}
    local last = entries[#entries]
    rows[i] = c.buf
    lines[i] = ("  %d %s"):format(i, (answer.name(c.buf):gsub("%s+", " ")))
    marks[i] = {
      mark = mark,
      ago = last and last.at and require("common.time").ago(last.at),
      tasks = c.thread and c.thread:tasks() or 0,
    }
  end
  if not vim.deep_equal(lines, vim.api.nvim_buf_get_lines(list_buf, 0, -1, false)) then
    vim.bo[list_buf].modifiable = true
    vim.api.nvim_buf_set_lines(list_buf, 0, -1, false, lines)
    vim.bo[list_buf].modifiable = false
  end
  -- With the current one's prompts at the bottom of the pane.
  answer.make_room(list_buf)
  vim.api.nvim_buf_clear_namespace(list_buf, ns, 0, -1)
  -- The current one: over its line rather than by 'cursorline', whose
  -- colour a config may change as windows are entered and left. This
  -- tab's, the only one in sight.
  local current = answer.selected(0)
  for i, buf in ipairs(rows) do
    if buf == current then
      vim.api.nvim_buf_set_extmark(list_buf, ns, i - 1, 0, { line_hl_group = "RelayAgentCurrent" })
    end
  end
  for i, m in ipairs(marks) do
    if m.mark then
      vim.api.nvim_buf_set_extmark(list_buf, ns, i - 1, 0, {
        virt_text = { m.mark },
        virt_text_pos = "overlay",
        hl_mode = "combine",
      })
    end
    -- What it left running in the background, for as long as it runs.
    if m.tasks > 0 then
      vim.api.nvim_buf_set_extmark(list_buf, ns, i - 1, 0, {
        virt_text = { { ("· %d in background"):format(m.tasks), "RelayAgentAge" } },
        virt_text_pos = "eol",
        hl_mode = "combine",
      })
    end
    if m.ago then
      vim.api.nvim_buf_set_extmark(list_buf, ns, i - 1, 0, {
        virt_text = { { " " .. m.ago .. " ", "RelayAgentAge" } },
        virt_text_pos = "right_align",
        hl_mode = "combine",
      })
    end
  end
  for _, win in ipairs(vim.fn.win_findbuf(list_buf)) do
    local shown = answer.selected(vim.api.nvim_win_get_tabpage(win))
    for i, buf in ipairs(rows) do
      if buf == shown and vim.api.nvim_win_get_cursor(win)[1] ~= i then
        vim.api.nvim_win_set_cursor(win, { i, 0 })
      end
    end
  end
  return working
end

--- Draws the list again where it is shown, and goes on while it is; gone
--- with the last conversation.
function M.refresh()
  timer:stop()
  if not valid() or #vim.fn.win_findbuf(list_buf) == 0 then
    return
  end
  if #answer.conversations() == 0 then
    return M.wipe()
  end
  local delay = draw() and SPIN_MS or IDLE_MS
  timer:start(
    delay,
    0,
    vim.schedule_wrap(function()
      frame = frame % #answer.SPINNER + 1
      M.refresh()
    end)
  )
end

--- Takes the list away, its windows closed.
function M.wipe()
  timer:stop()
  if valid() then
    vim.api.nvim_buf_delete(list_buf, { force = true })
  end
  list_buf = nil
end

local function make()
  local buf = vim.api.nvim_create_buf(false, true)
  list_buf = buf
  vim.api.nvim_buf_set_name(buf, NAME)
  vim.b[buf].relay_agents = true
  vim.bo[buf].bufhidden = "hide"
  vim.bo[buf].filetype = "relay-agents"
  vim.bo[buf].modifiable = false
  local function prompt()
    require("relay").prompt()
  end
  local keys = config.keys
  local bindings = {
    {
      "<CR>",
      function()
        select()
        answer.show(answer.selected(0))
      end,
      "show the agent's conversation",
    },
    { keys.list_conversations, M.toggle, "back to the conversation" },
    { keys.reply, prompt, "type a message to the agent" },
    { { "i", "a", "o", "I", "A", "O" }, prompt, "the same" },
    {
      keys.mode,
      function()
        require("relay").cycle_mode()
      end,
      "next mode for the agent: read-only, ask, ...",
    },
    {
      keys.new_conversation,
      function()
        require("relay").new()
      end,
      "new agent, apart from the others",
    },
    {
      keys.close,
      function()
        answer.close()
      end,
      "end the agent's conversation and forget it",
    },
    { keys.hide, answer.hide, "close the window, the conversations kept" },
  }
  require("common.help").bind(buf, bindings, { title = " relay agents ", prefix = "relay: " })
  vim.api.nvim_create_autocmd("CursorMoved", {
    buffer = buf,
    callback = function()
      select()
      answer.clear_of_draft(vim.api.nvim_get_current_win())
    end,
  })
end

--- Lists the agents in the pane, the cursor in it; where they are listed
--- already, back to the conversation of the one under the cursor.
function M.toggle()
  local here = answer.current()
  local pane = answer.pane(0)
  if pane ~= -1 and valid() and vim.api.nvim_win_get_buf(pane) == list_buf then
    return vim.api.nvim_set_current_win(answer.show(here))
  end
  if not valid() then
    make()
  end
  answer.select(here)
  local win = answer.put(list_buf)
  -- For the list alone: a conversation shown after has its own.
  vim.wo[win][0].cursorline = false
  vim.api.nvim_set_current_win(win)
  M.refresh()
end

return M
