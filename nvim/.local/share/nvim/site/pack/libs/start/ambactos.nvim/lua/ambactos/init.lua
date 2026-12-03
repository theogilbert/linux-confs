-- `vim.ui.input` and `vim.ui.select` replaced with common.nvim's prompt
-- and menu, so the questions every plugin asks look like the rest of
-- the editor.
--
-- Nothing happens until `setup()`: replacing a function of `vim.ui` is
-- the one thing here that reaches past this plugin, so it is asked for.

local hl = require("common.hl")

local M = {}

hl.define({
  AmbactosSecret = { link = "Comment" },
  AmbactosHint = { link = "Comment" },
})

-- What `vim.ui` held before `setup()`, for `restore()`.
local original = nil

--- Replaces `vim.ui.input` and `vim.ui.select`.
---
--- `opts.input`  -- false to leave `vim.ui.input` as it is
--- `opts.select` -- false to leave `vim.ui.select` as it is
--- `opts.format` -- `{ [kind] = f(item) }`: how `vim.ui.select` draws
---                  the items of that `kind`, a string or segments
---                  `{ { text, group } }`, or nil for `format_item`
function M.setup(opts)
  opts = opts or {}
  require("ambactos.select").formats = opts.format or {}
  if not original then
    original = { input = vim.ui.input, select = vim.ui.select }
  end
  vim.ui.input = opts.input ~= false and require("ambactos.input").input or original.input
  vim.ui.select = opts.select ~= false and require("ambactos.select").select or original.select
end

--- Puts back what `vim.ui` held before `setup()`.
function M.restore()
  if original then
    vim.ui.input, vim.ui.select = original.input, original.select
    original = nil
    require("ambactos.select").formats = {}
  end
end

return M
