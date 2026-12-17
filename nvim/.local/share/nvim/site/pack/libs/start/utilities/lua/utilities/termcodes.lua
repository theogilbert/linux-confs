local M = {}

-- Terminal escape sequences, as Lua patterns:
-- CSI (colours, cursor moves: ESC [ params intermediates final),
-- OSC (titles, hyperlinks: ESC ] ... ended by BEL or ESC \),
-- and the other two-byte ESC sequences.
local PATTERNS = {
    "\27%[[0-?]*[ -/]*[@-~]",
    "\27%][^\7\27]*\7",
    "\27%][^\7\27]*\27\\",
    "\27[@-Z\\-_]",
}

--- `line` without its escape sequences.
function M.strip_line(line)
    for _, pattern in ipairs(PATTERNS) do
        line = line:gsub(pattern, "")
    end
    return line
end

--- Remove the escape sequences from buffer `buf` (current by default).
--- Only the lines that hold one are rewritten.
function M.strip(buf)
    buf = buf or 0
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local count = 0
    for i, line in ipairs(lines) do
        if line:find("\27", 1, true) then
            local stripped = M.strip_line(line)
            if stripped ~= line then
                vim.api.nvim_buf_set_lines(buf, i - 1, i, true, { stripped })
                count = count + 1
            end
        end
    end
    vim.notify(count == 0 and "No terminal codes found"
        or ("Stripped terminal codes from %d line%s"):format(count, count == 1 and "" or "s"))
end

return M
