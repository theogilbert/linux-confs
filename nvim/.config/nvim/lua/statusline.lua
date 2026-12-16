-- mini.statusline sets up the vim status line
local H = {}

H.section_bytes_insight = function(args)
    return "Off. %o (0x%O) | C%b (0x%B)"
end

-- searchcount() runs on every redraw. Where it is slow (a rare match in a large
-- file), it is given up until the pattern changes.
local SEARCH_TIMEOUT_MS = 20
local slow_search = {} -- buffer -> pattern

H.section_searchcount = function()
    if vim.v.hlsearch == 0 then return '' end
    local buf = vim.api.nvim_get_current_buf()
    local pattern = vim.fn.getreg('/')
    if slow_search[buf] == pattern then return '' end

    local start = vim.uv.hrtime()
    local text = MiniStatusline.section_searchcount({
        trunc_width = 75,
        options = { recompute = true, timeout = SEARCH_TIMEOUT_MS },
    })
    if (vim.uv.hrtime() - start) / 1e6 >= SEARCH_TIMEOUT_MS then
        slow_search[buf] = pattern
        return ''
    end
    return text
end

H.generate_status_line = function()
    local mode, mode_hl = MiniStatusline.section_mode({ trunc_width = 120 })
    local git           = MiniStatusline.section_git({ trunc_width = 40 })
    local diff          = MiniStatusline.section_diff({ trunc_width = 75 })
    local diagnostics   = MiniStatusline.section_diagnostics({ trunc_width = 75 })
    local lsp           = MiniStatusline.section_lsp({ trunc_width = 75 })
    local filename      = MiniStatusline.section_filename({ trunc_width = 140 })
    local fileinfo      = MiniStatusline.section_fileinfo({ trunc_width = 120 })
    local bytesinfo     = H.section_bytes_insight({ trunc_width = 120 })
    local location      = MiniStatusline.section_location({ trunc_width = 75 })
    local search        = H.section_searchcount()

    return MiniStatusline.combine_groups({
        { hl = mode_hl,                  strings = { mode } },
        { hl = 'MiniStatuslineDevinfo',  strings = { git, diff, diagnostics, lsp } },
        '%<', -- Mark general truncate point
        { hl = 'MiniStatuslineFilename', strings = { filename } },
        '%=', -- End left alignment
        { hl = 'MiniStatuslineFileinfo', strings = { vim.g.bytes_info_statusline and bytesinfo or fileinfo} },
        { hl = mode_hl,                  strings = { search, location } },
    })
end

require("mini.statusline").setup({
    -- no icon plugin is installed: without this, it is looked up on every redraw
    use_icons = false,
    content = {
        active = H.generate_status_line
    }
})
