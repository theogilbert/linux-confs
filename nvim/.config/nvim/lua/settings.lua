-- disable netrw before any plugin loads (required by nvim-tree)
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- Disable Python provider for rplugins:
-- I do not use Python rplugins, and the provider takes a long time to load.
vim.g.loaded_python3_provider = 0

-- One ShaDa file per working directory, so concurrent instances in different
-- projects do not write (and corrupt) the same file.
-- Must be set before ShaDa is read, which happens after init.lua is sourced.
local shada_dir = vim.fn.stdpath('state') .. '/shada/'
vim.o.shadafile = shada_dir .. vim.fn.sha256(vim.fn.getcwd()) .. '.shada'

-- Remove stale temp files left by failed ShaDa writes: once .tmp.a to .tmp.z
-- all exist, nvim can no longer write the ShaDa file (E138).
for _, tmp in ipairs(vim.fn.glob(shada_dir .. '*.shada.tmp.*', true, true)) do
    local stat = vim.uv.fs_stat(tmp)
    if stat and os.time() - stat.mtime.sec > 24 * 3600 then
        os.remove(tmp)
    end
end
vim.g.bytes_info_statusline = false

-- Must be set before the colorscheme loads: sonokai picks its palette from it,
-- and nvim only auto-detects truecolor support after init.lua has run.
vim.opt.termguicolors = true

vim.g.markdown_fenced_languages = {'bash=sh', 'javascript', 'js=javascript', 'json=javascript', 'typescript', 'ts=typescript', 'html', 'css', 'rust', 'python', 'ini=cfg', 'cfg', 'diff', 'xml', 'yaml', 'yml=yaml'}

-- xml/html also fold by syntax: see after/ftplugin/
vim.g.xml_syntax_folding = 1


vim.opt.fillchars:append({ diff = ' ' })

vim.opt.shiftwidth = 4
vim.opt.expandtab = true

vim.opt.completeopt = 'menuone,noinsert,preview'

-- When opening a new window with vsplit, open the new window on the right
vim.opt.splitright = true

vim.opt.foldmethod = "expr"
vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.opt.foldlevelstart = 99

vim.opt.wildmode = "list:longest"

-- take time to minimize diff in diffmode. Other algorithims are 'patience' and 'histogram'
vim.opt.diffopt = "internal,filler,closeoff,algorithm:minimal"

-- Set <space> as the leader key
--  NOTE: Must happen before plugins are loaded (otherwise wrong leader will be used)
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Set to true if you have a Nerd Font installed and selected in the terminal
vim.g.have_nerd_font = true

-- [[ Setting options ]]
-- See `:help vim.opt`
-- NOTE: You can change these options as you wish!
--  For more options, you can see `:help option-list`

-- Make line numbers default
vim.opt.number = true
-- You can also add relative line numbers, to help with jumping.
--  Experiment for yourself to see if you like it!
-- vim.opt.relativenumber = true

-- Enable mouse mode, can be useful for resizing splits for example!
vim.opt.mouse = ""

-- Don't show the mode, since it's already in the status line
vim.opt.showmode = false

-- Enable break indent
vim.opt.breakindent = true

-- Save undo history
vim.opt.undofile = true

-- Case-insensitive searching UNLESS \C or one or more capital letters in the search term
vim.opt.ignorecase = true
vim.opt.smartcase = true

-- Keep signcolumn on by default
vim.opt.signcolumn = "yes"

-- Decrease update time
vim.opt.updatetime = 400

-- Decrease mapped sequence wait time
-- Displays which-key popup sooner
-- vim.opt.timeoutlen = 300

vim.opt.clipboard = "unnamedplus"
-- Clipboard backend, toggled at runtime with <Leader>Oc (see keymaps.lua):
--   "osc52" : yanks are pushed to the terminal emulator, i.e. to the clipboard
--             of the machine physically in front of me.
--   "tmux"  : yanks stay on this machine, in the tmux buffer shared by every
--             nvim of the tmux server (wl-copy / xsel when outside of tmux).
--   "auto"  : no g:clipboard at all, whatever nvim autodetects on its own.
-- Overridden by $NVIM_CLIPBOARD, and by whatever <Leader>Oc last remembered
-- for this machine.
require("utilities.clipboard").setup({ default = "osc52" })

-- Configure how new splits should be opened
vim.opt.splitbelow = true

-- Sets how neovim will display certain whitespace characters in the editor.
--  See `:help 'list'`
--  and `:help 'listchars'`
-- vim.opt.list = true
-- vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

-- Preview substitutions live, as you type!
vim.opt.inccommand = "split"

-- The preview runs the substitution over its whole range and lists every
-- matching line, which makes typing `:%s/...` crawl in a large buffer. There,
-- go without it: 'incsearch' still highlights the matches in view.
local inccommand_max_lines = 10000
vim.api.nvim_create_autocmd("CmdlineEnter", {
	group = vim.api.nvim_create_augroup("large-buffer-inccommand", { clear = true }),
	pattern = ":",
	callback = function()
		vim.o.inccommand = vim.api.nvim_buf_line_count(0) > inccommand_max_lines and "" or "split"
	end,
})

-- Clear the search highlight left behind once a substitution is executed
local substitute_cmds = { substitute = true, ["&"] = true, ["&&"] = true, ["~"] = true, smagic = true, snomagic = true, global = true, vglobal = true }
vim.api.nvim_create_autocmd("CmdlineLeave", {
	group = vim.api.nvim_create_augroup("substitute-nohlsearch", { clear = true }),
	pattern = ":",
	callback = function()
		if vim.v.event.abort then
			return
		end
		local ok, parsed = pcall(vim.api.nvim_parse_cmd, vim.fn.getcmdline(), {})
		if ok and substitute_cmds[parsed.cmd] then
			-- :nohlsearch has no effect from within an autocommand, so defer it
			vim.schedule(function() vim.cmd.nohlsearch() end)
		end
	end,
})

-- Show which line your cursor is on
vim.opt.cursorline = true
-- vim.opt.cursorcolumn = true

-- Minimal number of screen lines to keep above and below the cursor.
vim.opt.scrolloff = 2

vim.g.scroll_setting = 8
vim.opt.scroll = vim.g.scroll_setting

vim.filetype.add({
    extension = {
        cypher = 'cypher',
        promql = 'promql',
    },
    pattern = {
        ['.*Jenkinsfile.*'] = 'groovy'
    }
})

vim.opt.sessionoptions = {
    "curdir", "globals", "help", "tabpages", "winsize", "terminal"
}

vim.o.switchbuf = 'useopen,uselast'

vim.treesitter.language.register('typescript', 'typescriptreact')
vim.treesitter.language.register('bash', { 'sh', 'shell' })
