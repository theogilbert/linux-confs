-- Minimal init.lua for testing

-- No ShaDa: plenary runs every spec file in a nvim of its own, all at once,
-- and many of them writing the user's main.shada together corrupt it.
vim.o.shadafile = "NONE"
vim.opt.runtimepath:append(".")
vim.opt.runtimepath:append("../plenary.nvim")

-- Set up the plugin path
vim.opt.packpath:append(".")

-- Load the plugin
require("nvim-dap-df-pane")
