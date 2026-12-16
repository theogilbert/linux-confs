-- Defaults, overlaid by `require("lebor").setup(opts)`.
local M = {
  -- Where the built doc sets are: `<dist>/<slug>/<version>/index.json`.
  -- nil is the plugin's own `dist/`.
  dist = nil,
  -- The Python version when the project says none: "3.13". nil is the
  -- newest one built.
  python = nil,
  -- Pages read in render.nvim's reader where it is installed.
  reader = true,
  -- Receives every link `gL` (or a followed URL) copies. nil puts it in
  -- the unnamed register.
  clipboard = nil,
  keys = {
    -- Python buffers: the docs of the symbol under the cursor.
    symbol = "gK",
    -- Everywhere: the search picker, a key per doc set.
    search = { python = "<leader>sdp", pandas = "<leader>sda" },
    -- Doc pages: copy the upstream link of the section under the cursor.
    link = "gL",
    -- Doc pages: follow the link under the cursor.
    follow = { "<C-]>", "<CR>" },
    -- Doc pages: close the page, and the doc tab with it.
    close = { "q", "<Esc>" },
  },
}

return M
