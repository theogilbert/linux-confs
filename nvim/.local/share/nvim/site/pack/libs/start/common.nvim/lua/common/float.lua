-- A float in the middle of the editor: a list, a form, a page read on
-- its own rather than beside the code.
--
-- Centred with its border counted, and never larger than the editor --
-- a window sized for its content on a wide screen is opened again on a
-- laptop.

local M = {}

--- Opens `buf` in a float centred over the editor and returns the window.
---
--- `opts.width`, `opts.height` -- the inside, without the border;
---                    trimmed to what the editor has room for
--- `opts.title`    -- the border's title, centred
--- `opts.enter`    -- take the cursor into it (true by default)
--- `opts.border`   -- "rounded" by default
--- `opts.zindex`
--- `opts.wo`       -- window options to set on it
function M.open(buf, opts)
  opts = opts or {}
  local width = math.max(1, math.min(opts.width or 80, vim.o.columns - 2))
  local height = math.max(1, math.min(opts.height or 20, vim.o.lines - vim.o.cmdheight - 3))
  local config = {
    relative = "editor",
    width = width,
    height = height,
    row = math.max(0, math.floor((vim.o.lines - height - 2) / 2)),
    col = math.max(0, math.floor((vim.o.columns - width - 2) / 2)),
    style = "minimal",
    border = opts.border or "rounded",
    zindex = opts.zindex,
  }
  if opts.title then
    config.title, config.title_pos = opts.title, "center"
  end
  local win = vim.api.nvim_open_win(buf, opts.enter ~= false, config)
  for name, value in pairs(opts.wo or {}) do
    vim.api.nvim_set_option_value(name, value, { scope = "local", win = win })
  end
  return win
end

return M
