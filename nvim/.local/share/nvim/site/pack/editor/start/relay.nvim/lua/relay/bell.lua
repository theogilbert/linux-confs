-- The terminal's bell, rung when an agent is done or waits on the user
-- while they look elsewhere: another window of the terminal or of
-- tmux (which flags the window `!` in its status line), or another tab
-- of nvim. Whether nvim has focus comes from `FocusLost` and
-- `FocusGained`, which tmux sends only with `focus-events on`.
local config = require("relay.config")

local M = {}

local focused = true
vim.api.nvim_create_autocmd({ "FocusLost", "FocusGained" }, {
  group = vim.api.nvim_create_augroup("relay.bell", { clear = true }),
  callback = function(ev)
    focused = ev.event == "FocusGained"
  end,
})

--- Writes `s` to the terminal nvim is drawn in, where there is one:
--- through the UI from 0.12, on nvim's stderr before.
function M.send(s)
  if #vim.api.nvim_list_uis() == 0 then
    return
  end
  if vim.api.nvim_ui_send then
    vim.api.nvim_ui_send(s)
  else
    pcall(vim.fn.chansend, vim.v.stderr, s)
  end
end

--- Rings for `event`: "done", an answer finished, unless nvim has focus
--- and the answers are shown in its tab; "held", asked whether a tool
--- may run, unless nvim has focus (the question comes up where the
--- user is); "elsewhere", a question waiting in another tab, always.
function M.ring(event)
  if not config.answer.bell then
    return
  end
  if event == "elsewhere" then
    return M.send("\a")
  end
  if focused and (event == "held" or require("relay.answer").shown_here()) then
    return
  end
  M.send("\a")
end

return M
