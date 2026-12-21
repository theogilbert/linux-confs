-- [[ Basic Autocommands ]]
--  See `:help lua-guide-autocommands`

-- Highlight when yanking (copying) text
--  Try it with `yap` in normal mode
--  See `:help vim.hl.hl_op()`
-- vim.hl.on_yank() warns from 0.13 on, where vim.hl.hl_op() replaces it.
local hl_op = vim.hl.hl_op or vim.hl.on_yank
vim.api.nvim_create_autocmd("TextYankPost", {
	desc = "Highlight when yanking (copying) text",
	group = vim.api.nvim_create_augroup("highlight-yank", { clear = true }),
	callback = function()
		hl_op()
	end,
})



-- Flash and CurrentCursorLine are defined in highlights.lua.
--
-- A new window copies the window-local options of the one it is split
-- from, 'winhighlight' included: without the WinNew cleanup below, a
-- window opened during the flash (a plugin's side pane, never entered)
-- keeps the flash, and one opened from the current window keeps its
-- cursorline colour.
local FlashRule = "CursorLine:Flash"
local CurrentCLRule = "CursorLine:CurrentCursorLine"

local function set_winhl_rule(win, rule)
    if not vim.api.nvim_win_is_valid(win) then
        return
    end

    local prev = vim.wo[win].winhighlight

    if string.find(prev, rule, 1, true) then
        return  -- Rule already present
    end

    vim.wo[win].winhighlight = prev .. (prev ~= "" and "," or "") .. rule
end

local function clear_winhl_rule(win, rule)
    if not vim.api.nvim_win_is_valid(win) then
        return
    end

    local prev = vim.wo[win].winhighlight
    if not string.find(prev, rule, 1, true) then
        return
    end

    local kept = {}
    for part in string.gmatch(prev, "[^,]+") do
        if part ~= rule then
            table.insert(kept, part)
        end
    end
    vim.wo[win].winhighlight = table.concat(kept, ",")
end

-- A window just made starts with neither rule: WinNew runs with it as
-- the current window, before WinEnter adds them back if it is entered.
vim.api.nvim_create_autocmd("WinNew", {
    callback = function()
        local win = vim.api.nvim_get_current_win()
        clear_winhl_rule(win, FlashRule)
        clear_winhl_rule(win, CurrentCLRule)
    end,
})

vim.api.nvim_create_autocmd({"VimEnter", "WinEnter"}, {
    callback = function()
        local win = vim.api.nvim_get_current_win()

        set_winhl_rule(win, CurrentCLRule)
        set_winhl_rule(win, FlashRule)

        -- Remove flash rule after a short time, producing a flash effect
        vim.defer_fn(function() clear_winhl_rule(win, FlashRule) end, 200)
    end,
})

vim.api.nvim_create_autocmd("WinLeave", {
    callback = function()
        local win = vim.api.nvim_get_current_win()
        clear_winhl_rule(win, CurrentCLRule)
    end,
})

vim.api.nvim_create_autocmd("BufLeave", {
    callback = function()
        local win = vim.api.nvim_get_current_win()
        clear_winhl_rule(win, FlashRule)
    end,
})
