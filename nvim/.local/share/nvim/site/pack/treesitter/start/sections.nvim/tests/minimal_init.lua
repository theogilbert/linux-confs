-- Test bootstrap, used for both the runner and the child processes plenary
-- spawns per spec file, so that neither loads the user's config.

-- No ShaDa: plenary runs every spec file in a nvim of its own, all at once,
-- and many of them writing the same ShaDa file together corrupt it.
vim.o.shadafile = "NONE"

-- This working tree first, ahead of any installed copy.
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.runtimepath:prepend(root)

-- plenary, from wherever it is installed as a start package.
local plenary = vim.fn.globpath(vim.o.packpath, "pack/*/start/plenary.nvim", false, true)[1]
if plenary then
    vim.opt.runtimepath:append(plenary)
    vim.cmd.runtime("plugin/plenary.vim")
end
