-- gitsigns watches the git directory once per buffer, and runs about four git
-- commands for each of them when it changes. With 40 buffers open, staging a file
-- in lazygit then froze nvim, and lazygit with it, for most of a second.
-- Refresh only the buffers shown in the current tab, the others once they are shown,
-- and none while in a floating terminal (lazygit): they are once it is left.

local watcher = require("gitsigns.watcher")
local watch_gitdir = watcher.watch_gitdir

local stale = {} -- buffer -> function refreshing it

local function in_floating_terminal()
    return vim.bo.buftype == "terminal" and vim.api.nvim_win_get_config(0).relative ~= ""
end

local function refresh_shown()
    if in_floating_terminal() then return end
    for buf, refresh in pairs(stale) do
        if vim.fn.bufwinid(buf) ~= -1 then
            stale[buf] = nil
            refresh()
        end
    end
end

watcher.watch_gitdir = function(bufnr, gitdir)
    local new_fs_event = vim.uv.new_fs_event
    local handle = assert(new_fs_event())
    vim.uv.new_fs_event = function()
        return {
            start = function(_, path, flags, on_change)
                local scheduled = false
                return handle:start(path, flags, function(err, filename, events)
                    if scheduled then return end
                    scheduled = true
                    vim.schedule(function()
                        scheduled = false
                        stale[bufnr] = function() on_change(err, filename, events) end
                        refresh_shown()
                    end)
                end)
            end,
        }
    end
    local ok, err = pcall(watch_gitdir, bufnr, gitdir)
    vim.uv.new_fs_event = new_fs_event
    assert(ok, err)
    return handle
end

local group = vim.api.nvim_create_augroup("gitsigns-visible", { clear = true })
vim.api.nvim_create_autocmd({ "BufWinEnter", "WinEnter", "TabEnter" }, { group = group, callback = refresh_shown })
vim.api.nvim_create_autocmd("BufWipeout", {
    group = group,
    callback = function(ev) stale[ev.buf] = nil end,
})
