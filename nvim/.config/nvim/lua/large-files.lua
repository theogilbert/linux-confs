-- Folds and treesitter-context both parse the whole file, again after each
-- edit: past a certain size, that freezes the editor.

local MAX_LINES = 30000
local MAX_BYTES = 1024 * 1024

local function is_large(buf)
    local lines = vim.api.nvim_buf_line_count(buf)
    return lines > MAX_LINES or vim.api.nvim_buf_get_offset(buf, lines) > MAX_BYTES
end

-- A few very long lines, such as minified JSON.
local function has_long_lines(buf)
    local lines = vim.api.nvim_buf_line_count(buf)
    local bytes = vim.api.nvim_buf_get_offset(buf, lines)
    return bytes > 200 * 1024 and bytes / lines > 1000
end

-- FileType runs after the ftplugins, some of which set 'foldmethod'.
-- BufWinEnter covers a buffer that is later shown in another window.
vim.api.nvim_create_autocmd({ "FileType", "BufWinEnter" }, {
    group = vim.api.nvim_create_augroup("large-files", {}),
    callback = function(args)
        local win = vim.api.nvim_get_current_win()
        if vim.bo[args.buf].buftype ~= "" or vim.api.nvim_win_get_buf(win) ~= args.buf then
            return
        end
        local method = vim.wo[win].foldmethod
        if (method == "expr" or method == "syntax") and is_large(args.buf) then
            vim.wo[win][0].foldmethod = "manual"
        end
        if has_long_lines(args.buf) then
            -- Keeping lines visible around the cursor measures the long one at
            -- each key, even when typing on another line.
            vim.wo[win][0].scrolloff = 0
            vim.wo[win][0].wrap = false
        end
    end,
})

-- The plugin file of treesitter-context calls setup() again without options,
-- which keeps these.
require("treesitter-context").setup({
    on_attach = function(buf) return not is_large(buf) end,
})
