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

-- Display: the codes hidden and the text drawn in the colours they ask
-- for, without changing the buffer. Only the lines on screen are parsed,
-- by a decoration provider, so the size of the file does not matter.

local ns = vim.api.nvim_create_namespace("utilities_termcodes")

-- Buffers shown with their codes rendered: buf -> { tick, states }, where
-- `states[row]` is the SGR state at the start of 0-based line `row`.
local displayed = {}

-- How far back a line's state is looked for before taking it as plain.
local LOOKBACK = 1000

-- The 16 basic colours: the sonokai palette where it is the colorscheme
-- (as fzf-lua's terminal is given in plugins.lua), xterm's otherwise.
local XTERM = {
    "#000000", "#cd0000", "#00cd00", "#cdcd00", "#0000ee", "#cd00cd", "#00cdcd", "#e5e5e5",
    "#7f7f7f", "#ff0000", "#00ff00", "#ffff00", "#5c5cff", "#ff00ff", "#00ffff", "#ffffff",
}
local function basic_palette()
    local ok, p = pcall(vim.fn["sonokai#get_palette"], vim.g.sonokai_style, vim.g.sonokai_colors_override)
    if not ok or type(p) ~= "table" then
        return XTERM
    end
    local colors = {}
    for i, name in ipairs({ "black", "red", "green", "yellow", "blue", "purple", "orange", "fg" }) do
        colors[i] = p[name][1]
        colors[i + 8] = p[name][1]
    end
    colors[9] = p.grey[1]
    return colors
end

-- Colour `n` of the 256-colour palette, as "#rrggbb".
local function color256(n)
    if n < 16 then
        return basic_palette()[n + 1]
    elseif n < 232 then
        n = n - 16
        local function level(v) return v == 0 and 0 or 55 + v * 40 end
        return ("#%02x%02x%02x"):format(level(math.floor(n / 36)), level(math.floor(n / 6) % 6), level(n % 6))
    end
    local v = 8 + (n - 232) * 10
    return ("#%02x%02x%02x"):format(v, v, v)
end

--- `state` after the SGR parameters `params` ("1;31", "38;5;208", "").
local function apply_sgr(state, params)
    local codes = {}
    for code in (params .. ";"):gmatch("([^;:]*)[;:]") do
        codes[#codes + 1] = tonumber(code) or 0
    end
    if #codes == 0 then
        codes = { 0 }
    end
    state = vim.deepcopy(state)
    local i = 1
    while i <= #codes do
        local c = codes[i]
        if c == 0 then
            state = {}
        elseif c == 1 then state.bold = true
        elseif c == 2 then state.dim = true
        elseif c == 3 then state.italic = true
        elseif c == 4 then state.underline = true
        elseif c == 7 then state.reverse = true
        elseif c == 9 then state.strikethrough = true
        elseif c == 22 then state.bold, state.dim = nil, nil
        elseif c == 23 then state.italic = nil
        elseif c == 24 then state.underline = nil
        elseif c == 27 then state.reverse = nil
        elseif c == 29 then state.strikethrough = nil
        elseif c >= 30 and c <= 37 then state.fg = basic_palette()[c - 29]
        elseif c >= 90 and c <= 97 then state.fg = basic_palette()[c - 81]
        elseif c >= 40 and c <= 47 then state.bg = basic_palette()[c - 39]
        elseif c >= 100 and c <= 107 then state.bg = basic_palette()[c - 91]
        elseif c == 39 then state.fg = nil
        elseif c == 49 then state.bg = nil
        elseif c == 38 or c == 48 then
            local key = c == 38 and "fg" or "bg"
            if codes[i + 1] == 5 and codes[i + 2] then
                state[key] = color256(codes[i + 2])
                i = i + 2
            elseif codes[i + 1] == 2 and codes[i + 4] then
                state[key] = ("#%02x%02x%02x"):format(codes[i + 2], codes[i + 3], codes[i + 4])
                i = i + 4
            end
        end
        i = i + 1
    end
    return state
end

-- Highlight groups made so far, by the state they draw.
local groups = {}

--- The highlight group drawing `state`; nil for the plain state.
local function group_of(state)
    if next(state) == nil then
        return nil
    end
    local key = vim.inspect(state, { newline = "", indent = "" })
    if not groups[key] then
        local name = "TermCodes" .. vim.tbl_count(groups)
        vim.api.nvim_set_hl(0, name, {
            fg = state.fg, bg = state.bg, bold = state.bold, italic = state.italic,
            underline = state.underline, reverse = state.reverse,
            strikethrough = state.strikethrough,
            -- No dim attribute: drawn as a comment's colour where no colour is given.
            link = (state.dim and not state.fg) and "Comment" or nil,
        })
        groups[key] = name
    end
    return groups[key]
end

--- Walk `line`, starting in `state`: `on_text(from, to, state)` for each
--- stretch of text, `on_code(from, to)` for each escape sequence (byte
--- offsets from 0, end excluded). Returns the state at its end.
local function walk(line, state, on_text, on_code)
    local text_start, pos = 1, 1
    while true do
        local s = line:find("\27", pos, true)
        if not s then
            if on_text and text_start <= #line then
                on_text(text_start - 1, #line, state)
            end
            return state
        end
        local to
        for _, pattern in ipairs(PATTERNS) do
            local a, b = line:find(pattern, s)
            if a == s then
                to = b
                break
            end
        end
        if not to then
            -- A lone ESC: left in the text.
            pos = s + 1
        else
            if on_text and text_start < s then
                on_text(text_start - 1, s - 1, state)
            end
            if on_code then
                on_code(s - 1, to)
            end
            local params = line:sub(s, to):match("^\27%[([%d;:]*)m$")
            if params then
                state = apply_sgr(state, params)
            end
            text_start, pos = to + 1, to + 1
        end
    end
end

--- The state at the start of line `row` of `buf`, from the cached states.
local function state_at(buf, row)
    local d = displayed[buf]
    local tick = vim.api.nvim_buf_get_changedtick(buf)
    if d.tick ~= tick then
        d.tick, d.states = tick, {}
    end
    if d.states[row] then
        return d.states[row]
    end
    local start = row
    while start > 0 and row - start < LOOKBACK and not d.states[start] do
        start = start - 1
    end
    local state = d.states[start] or {}
    if start < row then
        local lines = vim.api.nvim_buf_get_lines(buf, start, row, false)
        for i, line in ipairs(lines) do
            if line:find("\27", 1, true) then
                state = walk(line, state)
            end
            d.states[start + i] = state
        end
    end
    d.states[row] = state
    return state
end

local provider_set = false
local function set_provider()
    if provider_set then
        return
    end
    provider_set = true
    vim.api.nvim_set_decoration_provider(ns, {
        on_win = function(_, _, buf)
            return displayed[buf] ~= nil
        end,
        on_line = function(_, _, buf, row)
            local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
            local state = state_at(buf, row)
            if not line or (next(state) == nil and not line:find("\27", 1, true)) then
                return
            end
            walk(line, state, function(from, to, st)
                local group = group_of(st)
                if group then
                    vim.api.nvim_buf_set_extmark(buf, ns, row, from,
                        { end_col = to, hl_group = group, ephemeral = true })
                end
            end, function(from, to)
                vim.api.nvim_buf_set_extmark(buf, ns, row, from,
                    { end_col = to, conceal = "", ephemeral = true })
            end)
        end,
    })
end

--- The windows showing `buf` hide concealed text even on the cursor line,
--- or put back their own settings.
local function set_conceal(buf, on)
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
        if on then
            vim.w[win].termcodes_conceal = vim.w[win].termcodes_conceal
                or { vim.wo[win][0].conceallevel, vim.wo[win][0].concealcursor }
            vim.wo[win][0].conceallevel = 2
            vim.wo[win][0].concealcursor = "nc"
        elseif vim.w[win].termcodes_conceal then
            vim.wo[win][0].conceallevel, vim.wo[win][0].concealcursor = unpack(vim.w[win].termcodes_conceal)
            vim.w[win].termcodes_conceal = nil
        end
    end
end

local augroup = vim.api.nvim_create_augroup("utilities_termcodes", { clear = true })
vim.api.nvim_create_autocmd("BufWinEnter", {
    group = augroup,
    callback = function(args)
        if displayed[args.buf] then
            set_conceal(args.buf, true)
        end
    end,
})
vim.api.nvim_create_autocmd("ColorScheme", {
    group = augroup,
    -- The groups are cleared with the colorscheme: make them again.
    callback = function() groups = {} end,
})

--- Show buffer `buf` (current by default) with its terminal codes drawn
--- as colours, or back as text if it already is.
function M.toggle_display(buf)
    buf = (buf == nil or buf == 0) and vim.api.nvim_get_current_buf() or buf
    set_provider()
    if displayed[buf] then
        displayed[buf] = nil
        set_conceal(buf, false)
    else
        displayed[buf] = { tick = -1, states = {} }
        set_conceal(buf, true)
        vim.api.nvim_create_autocmd("BufWipeout", {
            group = augroup,
            buffer = buf,
            once = true,
            callback = function() displayed[buf] = nil end,
        })
    end
    vim.cmd("redraw!")
end

return M
