-- [[ Basic Keymaps ]]
--  See `:help vim.keymap.set()`

-- Clear highlights on search when pressing <Esc> in normal mode
--  See `:help hlsearch`
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>")

vim.keymap.set("n", "<C-Up>",    "<Cmd>resize +1<CR>", { silent = true })
vim.keymap.set("n", "<C-Down>",  "<Cmd>resize -1<CR>", { silent = true })
vim.keymap.set("n", "<C-Left>",  "<Cmd>vertical resize -1<CR>", { silent = true })
vim.keymap.set("n", "<C-Right>", "<Cmd>vertical resize +1<CR>", { silent = true })

local tabs = require("utilities.tabs")
vim.keymap.set("n", "<C-w>Q", function()
	local count = #vim.tbl_filter(function(win)
		return vim.api.nvim_win_get_config(win).relative == ""
	end, vim.api.nvim_tabpage_list_wins(0))
	-- Skip the prompt when there is nothing to confirm or the close will fail anyway
	if count == 1 or vim.fn.tabpagenr("$") == 1 then
		tabs.close_current_tab()
		return
	end
	vim.ui.select({ "No", "Yes" }, { prompt = count .. " windows will be closed" }, function(choice)
		if choice == "Yes" then
			tabs.close_current_tab()
		end
	end)
end, { silent = true, desc = "Close tab" })
vim.keymap.set("n", "<C-w>U", tabs.reopen_closed_tab, { silent = true, desc = "Reopen last closed tab" })

vim.keymap.set("n", "<C-w>N", function()
	vim.cmd("tabnew")
	vim.ui.input({ prompt = "Tab name: " }, function(name)
		if name and name ~= "" then
			tabs.name_current_tab(name)
			vim.cmd("redrawtabline")
		end
	end)
end, { silent = true, desc = "Open a [N]ew, named tab" })

vim.keymap.set("n", "<leader>f", require("utilities.window_picker").pick, { desc = "[F]ocus window" })

-- If the number column is displayed, hide it and hide the sign column
-- Otherwise, display both.
local function toggleGutter()
	local isGutterDisplayed = vim.opt.number:get()

	vim.opt.number = not isGutterDisplayed
	vim.opt.signcolumn = isGutterDisplayed and "no" or "yes"
end
vim.keymap.set("n", "<Leader>On", toggleGutter, { desc = "Toggle [O]ption [N]umber" })

local function toggleMouse()
	local toggledSettings = vim.opt.mouse:get().a and "" or "a"
	vim.opt.mouse = toggledSettings
end
vim.keymap.set("n", "<Leader>Om", toggleMouse, { desc = "Toggle [O]ption [M]ouse" })

local ogSynMaxCol = vim.o.synmaxcol
local function toggleSynMaxCol()
    if vim.o.synmaxcol == ogSynMaxCol then
        vim.o.synmaxcol = 0
    else
        vim.o.synmaxcol = ogSynMaxCol
    end
end
vim.keymap.set("n", "<Leader>Os", toggleSynMaxCol, { desc = "Toggle [O]ption [S]yntax max col limit" })

local function toggleBytesInfo()
    -- See statusline.lua for more info
    vim.g.bytes_info_statusline = not vim.g.bytes_info_statusline
    vim.cmd("redrawstatus")
end
vim.keymap.set("n", "<Leader>Ob", toggleBytesInfo, { desc = "Toggle [O]ption [B]ytes info" })

local clipboard_utils = require("utilities.clipboard")
vim.keymap.set("n", "<Leader>Oc", clipboard_utils.rotate,
    { desc = "Toggle [O]ption [C]lipboard (osc52 -> tmux -> auto)" })
-- One-off yank to the physical machine's clipboard, whatever the backend.
vim.keymap.set("x", "<leader>y", clipboard_utils.osc52_yank, { desc = "[Y]ank over OSC 52" })
vim.keymap.set("n", "<leader>y", clipboard_utils.osc52_operator, { expr = true, desc = "[Y]ank over OSC 52" })
vim.keymap.set("n", "<leader>yy", function() return clipboard_utils.osc52_operator() .. "_" end,
    { expr = true, desc = "[Y]ank line over OSC 52" })

-- Diagnostic keymaps
--

local fzflua = require("fzf-lua")
local search_utils = require("utilities.search")

vim.keymap.set("n", "<leader>svh", fzflua.helptags, { desc = "[S]earch [V]im [H]elp" })
vim.keymap.set("n", "<leader>svk", fzflua.keymaps, { desc = "[S]earch [V]im [K]eymaps" })

vim.keymap.set("n", "<leader>sW", fzflua.grep_cWORD, { desc = "[S]earch current [W]ord" })
vim.keymap.set("n", "<leader>sg", search_utils.grep, { desc = "[S]earch by [G]rep" })
vim.keymap.set("v", "<leader>sg", fzflua.grep_visual, { desc = "[S]earch by [G]rep" })
vim.keymap.set(
    "n", "<leader>st",
    function() search_utils.grep({ filetype = true }) end,
    { desc = "[S]earch by grep, focused on a single file[t]ype" }
)
vim.keymap.set(
    "n", "<leader>sa",
    function() search_utils.grep({ resume = true }) end,
    { desc = "[S]earch [a]gain (previous pattern)" }
)
vim.keymap.set("n", "<leader>sr", fzflua.oldfiles, { desc = '[S]earch Recent Files ("." for repeat)' })
vim.keymap.set("n", "<leader>sb", fzflua.buffers, { desc = "[S]earch [B]uffers" })
-- One row per tab, by name; a digit jumps to its tab (common.menu).
vim.keymap.set("n", "<leader><Tab>", function()
    local nrs = {}
    for i = 1, vim.fn.tabpagenr("$") do
        nrs[i] = i
    end
    require("common.menu").open(nrs, {
        title = "Tabs",
        format = tabs.name,
        default = vim.fn.tabpagenr(),
        typing = false,
    }, function(nr)
        if nr then vim.cmd("tabnext " .. nr) end
    end)
end, { desc = "Jump to tab" })

-- Results arrive with tests last (utilities.lsp_sort); --tiebreak=index keeps
-- them last on tied scores once a query is typed.
local keep_order = { fzf_opts = { ["--tiebreak"] = "index" } }
vim.keymap.set("n", "<leader>slr", function() fzflua.lsp_references(keep_order) end, { desc = "[S]earch [L]SP [R]eferences" })
vim.keymap.set("n", "<leader>sli", function() fzflua.lsp_incoming_calls(keep_order) end, { desc = "[S]earch [L]SP [I]ncoming calls" })


local lsp_settings = require("lsps")

vim.keymap.set("n", "<leader>q", lsp_settings.run_code_actions, { desc = "Run code actions" })

vim.keymap.set("n", "<leader>sfd", fzflua.lsp_document_diagnostics, { desc = "[S]earch [F]ile [D]iagnostics" })
vim.keymap.set("n", "<leader>sfs", fzflua.lsp_document_symbols, { desc = "[S]earch [F]ile [S]ymbols" })
vim.keymap.set("n", "<leader>sfg", fzflua.grep_curbuf, { desc = "[S]earch [F]ile - [G]rep" })

vim.keymap.set("n", "<leader>swd", fzflua.lsp_workspace_diagnostics, { desc = "[S]earch [W]orkspace [D]iagnostics" })
vim.keymap.set("n", "<leader>sws", fzflua.lsp_live_workspace_symbols, { desc = "[S]earch [W]orkspace [S]ymbols" })
vim.keymap.set("n", "<leader>k", function()
    fzflua.lsp_live_workspace_symbols({regex_filter = function(item, ctx)
        local supported_kinds = {'Class', 'Interface', 'Enum', 'Function', 'Constant', 'Method'}
        return vim.tbl_contains(supported_kinds, item.kind)
    end})
end, { desc = "Search workspace classes, functions, constants" })
local function files_deprioritize_tests(opts)
    opts = opts or {}
    -- Pipe fd through awk to output non-test files first, test files last.
    -- Combined with --tiebreak=index, fzf prefers non-test files on tied scores.
    -- When "test" is in the query, test files naturally score higher and rise to the top.
    opts.cmd = "fd --color=never --type f --type l --exclude .git --exclude .jj --hidden"
        .. [[ | awk '/(^|\/)tests?\// {t[++n]=$0; next} {print} END {for(i=1;i<=n;i++) print t[i]}']]
    opts.fzf_opts = vim.tbl_extend("force", opts.fzf_opts or {}, { ["--tiebreak"] = "index" })
    return fzflua.files(opts)
end
vim.keymap.set("n", "<leader>swf", files_deprioritize_tests, { desc = "[S]earch [W]orkspace [F]iles" })
vim.keymap.set("n", "<leader>o", files_deprioritize_tests, { desc = "Search Workspace Files" })

vim.keymap.set("n", "<leader>sGc", fzflua.git_bcommits, { desc = "[S]earch [G]it buffer [C]ommits" })
vim.keymap.set("n", "<leader>sGb", fzflua.git_blame, { desc = "[S]earch [G]it buffer [B]lame" })

vim.keymap.set("n", "<leader>sDb", fzflua.dap_breakpoints, { desc = "[S]earch [D]AP [b]reakpoints" })

local session = require("session")
vim.keymap.set("n", "<leader>vsl", session.try_load_session, { desc = "[v]im [s]ession - [l]oad" })
vim.keymap.set("n", "<leader>vsc", session.reset_session, { desc = "[v]im [s]ession - [c]lear session" })
vim.keymap.set("n", "<leader>vsd", session.drop_background_buffers, { desc = "[v]im [s]ession - [d]rop background buffers" })

vim.keymap.set("v", "<leader>vS", function()
  -- Substitute selected text in the whole buffer
  vim.cmd('normal! "vy')
  local escaped = vim.fn.escape(vim.fn.getreg("v"), [[\/]])
  vim.api.nvim_feedkeys(":%s/" .. escaped .. "/", "t", false)
end, { desc = "[v]im [s]ubstitute selection" })

-- Tests (neotest) only where an adapter runs them: python files, and
-- neotest's own summary and output windows.
local neotest = require("neotest")
vim.api.nvim_create_autocmd("FileType", {
	pattern = { "python", "neotest-summary", "neotest-output-panel" },
	callback = function(args)
		local buf = args.buf
		local function map(lhs, rhs, opts)
			vim.keymap.set("n", lhs, rhs, vim.tbl_extend("force", opts, { buffer = buf }))
		end
		require("which-key").add({ { "<leader>t", group = "[T]ests", buffer = buf } })

		map("<leader>tr", function()
			neotest.run.run({ extra_args = { "-vv" } })
		end, { desc = "[T]ests - [R]un Nearest" })
		map("<leader>tl", function()
			neotest.run.run_last()
		end, { desc = "[T]ests - Run [L]ast" })
		map("<leader>ta", function()
			neotest.run.run(vim.fn.expand("%"))
		end, { desc = "[t]ests - run [a]ll in file" })
		map("<leader>tw", function()
			neotest.run.run({ suite = true })
			neotest.summary.open()
		end, { desc = "[t]ests - run all in [w]orkspace" })
		map("<leader>td", function()
			neotest.run.run({ strategy = "dap" })
		end, { desc = "[T]ests - [D]ebug Nearest" })
		map("<leader>to", function()
			neotest.output_panel.toggle()
		end, { desc = "[T]ests - Toggle [O]utput" })
		map("<leader>ts", function()
			neotest.summary.toggle()
		end, { desc = "[T]ests - Toggle [S]ummary" })
		map("<leader>tp", function()
			neotest.jump.prev({ status = "failed" })
		end, { desc = "[T]ests - [P]revious failed test" })
		map("<leader>tn", function()
			neotest.jump.next({ status = "failed" })
		end, { desc = "[T]ests - [N]ext failed test" })
		map("<leader>tT", function()
			neotest.run.stop()
		end, { desc = "[T]ests - [T]erminate test session" })
	end,
})

-- Transformations in text files: text, logs, and files with no filetype
-- (often redirected command output). Tests take `<leader>t` in code files.
local function transformation_keymaps(buf)
	local wk = require("which-key")
	wk.add({
		{ "<leader>t", group = "[T]ransformations", buffer = buf },
		{ "<leader>tt", group = "[T]ransformations - [T]erminal codes", buffer = buf },
	})
	vim.keymap.set("n", "<leader>tts", function() require("utilities.termcodes").strip(buf) end,
		{ buffer = buf, desc = "[T]ransformations - [T]erminal codes - [S]trip" })
	vim.keymap.set("n", "<leader>ttd", function() require("utilities.termcodes").toggle_display(buf) end,
		{ buffer = buf, desc = "[T]ransformations - [T]erminal codes - Toggle [D]isplay as colours" })
end
vim.api.nvim_create_autocmd("FileType", {
	pattern = { "text", "log" },
	callback = function(args) transformation_keymaps(args.buf) end,
})
-- No FileType event fires for a file with no filetype: check once it is
-- read, on the next tick, after filetype detection has had its turn.
vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
	callback = function(args)
		vim.schedule(function()
			local bo = vim.api.nvim_buf_is_valid(args.buf) and vim.bo[args.buf]
			if bo and bo.filetype == "" and bo.buftype == "" then
				transformation_keymaps(args.buf)
			end
		end)
	end,
})

vim.keymap.set("n", "<leader>Of", require("utilities.focus").toggle, { desc = "Toggle focus mode (dim outside current function)" })
vim.keymap.set("n", "<leader>Op", require("profiler").toggle, { desc = "Toggle [p]rofiling (report in ~/nvim-profile-*.txt)" })

local api = require("nvim-tree.api")

local function focus_current_file()
	api.tree.open({ find_file = true })
end

vim.keymap.set("n", "<leader>et", function()
    api.tree.toggle({ find_file = true })
end, { desc = "File [E]xplorer - [T]oggle" })
vim.keymap.set("n", "<leader>ef", api.tree.open, { desc = "File [E]xplorer - [F]ocus" })
vim.keymap.set("n", "<leader>er", api.tree.reload, { desc = "File [E]xplorer - [R]eload" })
vim.keymap.set("n", "<leader>ec", focus_current_file, { desc = "File [E]xplorer - Focus [C]urrent file" })

vim.keymap.set("n", "<leader>p", lsp_settings.peek_definition, { desc = "LSP - [P]eek definition" })

vim.keymap.set("n", "<C-k>", require("class-peek").peek, { desc = "LSP - [P]eek class structure" })
vim.keymap.set("n", "<leader>lR", function()
	vim.cmd("lsp restart")
end, { desc = "[L]SP - [R]estart" })
vim.keymap.set("n", "<leader>lr", vim.lsp.buf.rename, { desc = "[L]SP - [R]ename symbol under cursor" })
vim.keymap.set("n", "<leader>ls", require("salmon").trace, { desc = "[L]SP - Trace [S]ymbol origin (salmon)" })

local dap = require("dap")
local dapui = require("dapui")
local dap_settings = require("dap-plugins")
vim.keymap.set("n", "<leader>db", dap.toggle_breakpoint, { desc = "Toggle [B]reakpoint" })
vim.keymap.set("n", "<leader>dC", require("utilities.dap").prompt_condition, { desc = "Set [C]onditional breakpoint" })
vim.keymap.set("n", "<leader>dr", dap.continue, { desc = "[R]un / continue" })
vim.keymap.set("n", "<leader>dR", dap.restart, { desc = "[R]estart" })
vim.keymap.set("n", "<leader>dl", dap.run_last, { desc = "[R]un last" })
vim.keymap.set("n", "<leader>dT", dap.terminate, { desc = "[T]erminate" })
vim.keymap.set("n", "<leader>dB", dap.clear_breakpoints, { desc = "Erase [B]reakpoints" })
vim.keymap.set("n", "<leader>dn", dap.step_over, { desc = "[N]ext line (step over)" })
vim.keymap.set("n", "<leader>di", dap.step_into, { desc = "[S]tep [i]nto" })
vim.keymap.set("n", "<leader>do", dap.step_out, { desc = "[S]tep [o]ut" })
vim.keymap.set("n", "<leader>dt", dap.run_to_cursor, { desc = "Run [t]o cursor" })
vim.keymap.set("n", "<leader>du", dap.up, { desc = "Move [U]p the stack" })
vim.keymap.set("n", "<leader>dd", dap.down, { desc = "Move [D]own the stack" })
vim.keymap.set({"n", "v"}, "<leader>de", function()
    -- Elsewhere, e.g. in dap-ui panes, the word under the cursor is no python
    -- expression (an expand icon errors with "invalid non-printable character").
    if vim.bo.filetype == "python" then
        dapui.eval()
    end
end, { desc = "[E]valuate expression" })
vim.keymap.set({"n", "v"}, "<leader>dE", require("utilities.dap").peek_string_value, { desc = "[E]valuate expression (multiline string)" })
vim.keymap.set("n", "<leader>dc", dap.focus_frame, { desc = "Focus [c]urrent frame" })

for key, pane in pairs({ v = "scopes", w = "watches", s = "stacks", r = "repl", b = "breakpoints", c = "console" }) do
    vim.keymap.set("n", "<leader>dp" .. key, function() dap_settings.set_bottom_pane(pane) end,
        { desc = "Show [D]AP [p]ane - " .. pane })
end
vim.keymap.set("n", "<leader>dpd", dap_settings.show_dataframe_pane, { desc = "Toggle [D]AP [p]ane - [d]ataframe" })

-- The visual selection in visual mode, otherwise the word under the cursor.
local function selection_or_cword()
    if vim.fn.mode():match("^[vV\22]") then
        vim.cmd('noautocmd normal! "vy')
        return vim.trim(vim.fn.getreg("v"))
    end
    return vim.fn.expand("<cword>")
end

vim.keymap.set({ "n", "v" }, "<leader>dw", function()
    dapui.elements.watches.add(selection_or_cword())
    dap_settings.set_bottom_pane("watches")
end, { desc = "Add selection or symbol to [w]atches" })

local dap_df = require("nvim-dap-df-pane")
vim.keymap.set({ "n", "v" }, "<leader>dI", function()
    local expr = selection_or_cword()
    dapui.close()
    dap_df.inspect(expr)
end, { desc = "[I]nspect dataframe" })

local gitsigns = require('gitsigns')
vim.keymap.set({ "n", "v" }, "<leader>gd", gitsigns.preview_hunk_inline, { desc = "[G]it - View chunk [d]ifference" })
vim.keymap.set({ "n", "v" }, "<leader>gs", gitsigns.stage_hunk, { desc = "[G]it - [s]tage chunk" })
vim.keymap.set({ "n", "v" }, "<leader>gr", gitsigns.reset_hunk, { desc = "[G]it - [r]eset chunk" })
vim.keymap.set({ "n", "v" }, "<leader>gb", function()
    gitsigns.blame_line({ full  = true })
end, { desc = "[G]it - View line [b]lame" })
local quick_term = require("utilities.quick_term")
vim.keymap.set("n", "<leader>gl", quick_term.runner({ cmd = "lazygit" }), { desc = "[G]it - Open [l]azygit" })
vim.keymap.set("n", "<leader>cp", function()
    -- The python on PATH, i.e. that of the environment nvim runs in.
    local python = vim.fn.exepath("python")
    quick_term.run({ cmd = { python }, position = "bottom", focus = true })
end, { desc = "[C]onsole - Open [p]ython prompt" })

vim.keymap.set("n", "]c", function()
    if vim.wo.diff then
        vim.cmd.normal({']c', bang = true})
    else
        gitsigns.nav_hunk('next')
    end
end, { desc = "Go to next [c]hunk" })
vim.keymap.set("n", "[c", function()
    if vim.wo.diff then
        vim.cmd.normal({'[c', bang = true})
    else
        gitsigns.nav_hunk('prev')
    end
end, { desc = "Go to previous [c]hunk" })

local terminal_utils = require("utilities.terminal")
vim.keymap.set({ "v" }, "<leader>p", terminal_utils.send_sel_to_terminals, { desc = "[P]ush selection to terminal" })

local scratch_utils = require("utilities.scratch")
vim.keymap.set({ "n" }, "<leader>Sn", scratch_utils.prompt_new_file, { desc = "Open [p]rompt to create a new scratch file" })
vim.keymap.set({ "n" }, "<leader>So", scratch_utils.search_scratches, { desc = "[O]pen a scratch file..." })
vim.keymap.set({ "n" }, "<leader>sS", scratch_utils.grep_scratches, { desc = "[S]earch in [S]cratch files" })

local sections = require("sections")
vim.keymap.set({ "n" }, "<leader>n", sections.toggle, { desc = "Toggle file sections pane" })
vim.keymap.set({ "n" }, "<leader>N", sections.focus, { desc = "Focus sections pane" })
vim.keymap.set({ "n" }, "gs", sections.jump, { desc = "[G]o to [s]ection..." })

vim.keymap.set({ "n", "x", "o" }, "s", function() require("flash").jump() end, { desc = "Flash" })
vim.keymap.set({ "n", "x", "o" }, "S", function() require("flash").treesitter() end, { desc = "Flash Treesitter" })
vim.keymap.set({ "o" }, "r", function() require("flash").remote() end, { desc = "Remote Flash" })
vim.keymap.set({ "o", "x" }, "R", function() require("flash").treesitter_search() end, { desc = "Treesitter Search" })
vim.keymap.set("c", "<c-s>", function() require("flash").toggle() end, { desc = "Toggle Flash Search" })

local grannos = require("grannos")
vim.keymap.set("n", "<leader>bC", grannos.open_connections, { desc = "Data[b]ase - [c]onnections" })
vim.keymap.set("n", "<leader>ba", grannos.attach, { desc = "Data[b]ase - [a]ttach" })
vim.keymap.set("n", "<leader>bd", grannos.disconnect, { desc = "Data[b]ase - [d]isconnect" })
vim.keymap.set("n", "<leader>bh", function() grannos.open_current_driver_help({ position = "bottom" }) end, { desc = "Data[b]ase [h]elp" })
vim.keymap.set("n", "<leader>bx", grannos.open_explorer, { desc = "Data[b]ase - open e[x]plorer" })
vim.keymap.set({"n", "v"}, "<leader>be", grannos.execute,        { desc = "Data[b]ase - [e]xecute" })
vim.keymap.set("n", "<leader>bA", grannos.cancel_query, { desc = "Data[b]ase - [a]bort current query" })
vim.keymap.set("n", "<leader>bL", grannos.query_log, { desc = "Data[b]ase - view query [L]ogs" })
vim.keymap.set({"n", "v"}, "<leader>bs", grannos.save_query, { desc = "Data[b]ase - [s]ave query" })
vim.keymap.set({"n", "v"}, "<leader>bl", grannos.load_query, { desc = "Data[b]ase - [l]oad query" })
vim.keymap.set("n", "<leader>bp", grannos.open_session_settings, { desc = "Data[b]ase - session [p]arameters" })


vim.keymap.set("n", "<leader>Fe", "<Plug>(fastapi-explorer)", { desc = "FastAPI explorer" })
vim.keymap.set("n", "<leader>Fs", "<Plug>(fastapi-search)", { desc = "FastAPI search" })
vim.keymap.set("n", "<leader>Fr", "<Plug>(fastapi-refresh)", { desc = "FastAPI refresh" })
vim.keymap.set("n", "<leader>Fj", "<Plug>(fastapi-jump)", { desc = "FastAPI jump" })
