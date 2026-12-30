-- The answer to a side question (`/btw`), in a window docked over the
-- bottom of the answers pane, above the bar and the prompt, as Claude
-- Code shows one: it is no part of the conversation, which goes on
-- meanwhile, and nothing of it is written in the answers. One for each
-- conversation, there until closed or another is asked.
local M = {}

local ns = vim.api.nvim_create_namespace("relay.btw")

require("common.hl").define({
  RelayAside = { link = "Normal" },
  RelayAsideBorder = { link = "WinSeparator" },
  RelayAsideTitle = { link = "Title" },
  RelayAsideQuestion = { link = "RelayQuestion" },
  RelayAsideWaiting = { link = "Comment" },
  RelayAsideError = { link = "DiagnosticError" },
})

-- Fewer rows than this over the prompt, and it is not shown: its
-- border, a line of it and some of the answers.
local LEAST = 5
-- The question is shown up to this many characters.
local QUESTION = 200

-- By conversation (its buffer): `{ buf, question, history, stop }`,
-- `history` the side questions answered in it before, sent along with
-- the next, and `stop` what gives up the one being answered.
local asides = {}
-- By tab: `{ win, pane, mapped }`, the window, the pane it is over and
-- the buffer `<Esc>` closes it from.
local shown = {}

-- The window of tab `tab` taken away, the answer kept.
local function hide(tab)
  local s = shown[tab]
  if not s then
    return
  end
  shown[tab] = nil
  if vim.api.nvim_buf_is_valid(s.mapped) then
    pcall(vim.keymap.del, "n", "<Esc>", { buffer = s.mapped })
  end
  if vim.api.nvim_win_is_valid(s.win) then
    if vim.api.nvim_get_current_win() == s.win and vim.api.nvim_win_is_valid(s.pane) then
      vim.api.nvim_set_current_win(s.pane)
    end
    vim.api.nvim_win_close(s.win, true)
  end
end

--- Closes the side answer of conversation `conv`, given up where it is
--- still coming, and forgets what was asked aside in it.
function M.close(conv)
  local a = asides[conv]
  if not a then
    return
  end
  asides[conv] = nil
  if a.stop then
    a.stop()
  end
  for tab, s in pairs(shown) do
    if s.conv == conv then
      hide(tab)
    end
  end
  if vim.api.nvim_buf_is_valid(a.buf) then
    vim.api.nvim_buf_delete(a.buf, { force = true })
  end
  require("relay.answer").dock()
end

-- `text` under the question in the window of `a`, all of it in `group`
-- where given, else as markdown.
local function write(a, text, group)
  if not vim.api.nvim_buf_is_valid(a.buf) then
    return
  end
  local question = vim.trim((a.question:gsub("%s+", " ")))
  if vim.fn.strchars(question) > QUESTION then
    question = vim.fn.strcharpart(question, 0, QUESTION) .. "…"
  end
  local lines = { "> " .. question, "" }
  vim.list_extend(lines, vim.split(vim.trim(text), "\n", { plain = true }))
  vim.bo[a.buf].modifiable = true
  vim.api.nvim_buf_set_lines(a.buf, 0, -1, false, lines)
  vim.bo[a.buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(a.buf, ns, 0, -1)
  local function colour(row, hl)
    vim.api.nvim_buf_set_extmark(a.buf, ns, row, 0, { end_col = #lines[row + 1], hl_group = hl })
  end
  colour(0, "RelayAsideQuestion")
  for row = 2, group and #lines - 1 or 1 do
    colour(row, group)
  end
end

local function make(conv)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "hide"
  vim.bo[buf].modifiable = false
  vim.b[buf].relay_btw = true
  pcall(vim.treesitter.start, buf, "markdown")
  local function map(key, fn, desc)
    vim.keymap.set(
      "n",
      key,
      fn,
      { buffer = buf, nowait = true, silent = true, desc = "relay: " .. desc }
    )
  end
  for _, key in ipairs({ "q", "<Esc>" }) do
    map(key, function()
      M.close(conv)
    end, "close the side answer")
  end
  for _, key in ipairs({ "i", "a", "o", "I", "A", "O" }) do
    map(key, function()
      require("relay").prompt()
    end, "type a message to the agent")
  end
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = conv,
    once = true,
    callback = function()
      vim.schedule(function()
        M.close(conv)
      end)
      -- At once: its agent goes with the conversation.
      if asides[conv] and asides[conv].stop then
        asides[conv].stop()
        asides[conv].stop = nil
      end
    end,
  })
  return buf
end

--- Asks `question` aside from conversation `conv`, whose thread is `th`
--- (nil before it has one), in place of the one asked there before.
function M.ask(conv, th, question)
  local a = asides[conv]
  if not a then
    a = { buf = make(conv), history = {} }
    asides[conv] = a
  elseif a.stop then
    a.stop()
  end
  a.question = question
  write(a, "answering…", "RelayAsideWaiting")
  -- Told apart from one asked since, or closed: that one's is dropped.
  local asked = {}
  a.asked = asked
  local function done(err, text)
    if asides[conv] ~= a or a.asked ~= asked then
      return
    end
    a.stop = nil
    if err then
      write(a, err, "RelayAsideError")
    else
      table.insert(a.history, { question = question, answer = text })
      write(a, text)
    end
    require("relay.answer").dock()
  end
  local stop
  if th then
    stop = th:aside(question, a.history, done)
  else
    stop = require("relay.backend").run(
      require("relay.prompt").btw(nil, a.history, question),
      done,
      { quiet = true }
    )
  end
  -- Failed already where it could not start.
  if a.asked == asked and stop then
    a.stop = stop
  end
  for _, s in pairs(shown) do
    if s.conv == conv and vim.api.nvim_win_is_valid(s.win) then
      vim.api.nvim_win_set_cursor(s.win, { 1, 0 })
    end
  end
  require("relay.answer").dock()
end

--- The window of the side answer in this tab, or nil.
function M.win()
  local s = shown[vim.api.nvim_get_current_tabpage()]
  return s and vim.api.nvim_win_is_valid(s.win) and s.win or nil
end

--- The rows it covers in tab `tab`, its border one of them.
function M.rows(tab)
  local s = shown[tab]
  return s and vim.api.nvim_win_is_valid(s.win) and vim.api.nvim_win_get_height(s.win) + 1 or 0
end

--- Shows the side answer of conversation `conv`, if it has one, over
--- `pane` in tab `tab`, its last row the one before `top`; hidden where
--- there is none or no room. As tall as it is, up to half of what is
--- left of the pane. The rows it covers.
function M.place(tab, pane, conv, top)
  local a = conv and asides[conv]
  if not a or top < LEAST or not vim.api.nvim_buf_is_valid(a.buf) then
    hide(tab)
    return 0
  end
  local s = shown[tab]
  local under = vim.api.nvim_win_get_buf(pane)
  if s and (s.pane ~= pane or s.conv ~= conv or s.mapped ~= under) then
    hide(tab)
    s = nil
  end
  if s and not vim.api.nvim_win_is_valid(s.win) then
    hide(tab)
    s = nil
  end
  local cfg = {
    relative = "win",
    win = pane,
    row = top - 2,
    col = 0,
    width = vim.api.nvim_win_get_width(pane),
    height = 1,
  }
  if not s then
    local win = vim.api.nvim_open_win(
      a.buf,
      false,
      vim.tbl_extend("force", cfg, {
        style = "minimal",
        border = { "─", "─", "─", "", "", "", "", "" },
        title = { { " btw ", "RelayAsideTitle" }, { "· esc close ", "RelayAsideWaiting" } },
        zindex = 39,
      })
    )
    local wo = vim.wo[win]
    wo.wrap, wo.linebreak, wo.breakindent = true, true, true
    wo.conceallevel = 2
    wo.winhighlight = "Normal:RelayAside,NormalFloat:RelayAside,EndOfBuffer:RelayAside,"
      .. "FloatBorder:RelayAsideBorder"
    s = { win = win, pane = pane, conv = conv, mapped = under }
    shown[tab] = s
    -- From the pane too, where the cursor is once a prompt is sent.
    vim.keymap.set("n", "<Esc>", function()
      M.close(conv)
    end, { buffer = under, nowait = true, silent = true, desc = "relay: close the side answer" })
    -- Closed with `:q`, as with `q`; gone with its pane, it is kept.
    vim.api.nvim_create_autocmd("WinClosed", {
      pattern = tostring(win),
      once = true,
      callback = function()
        vim.schedule(function()
          if shown[tab] == s and vim.api.nvim_win_is_valid(pane) then
            M.close(conv)
          end
        end)
      end,
    })
  end
  local tall = vim.api.nvim_win_text_height(s.win, {}).all
  cfg.height = math.max(1, math.min(tall, math.floor(top / 2) - 1))
  cfg.row = top - cfg.height - 1
  vim.api.nvim_win_set_config(s.win, cfg)
  return cfg.height + 1
end

return M
