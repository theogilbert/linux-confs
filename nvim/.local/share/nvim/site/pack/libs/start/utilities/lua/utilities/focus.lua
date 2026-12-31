local M = {}

local ns = vim.api.nvim_create_namespace("utilities.focus")
local group = vim.api.nvim_create_augroup("utilities.focus", { clear = true })

vim.api.nvim_set_hl(0, "UtilFocusDimmed", { default = true, link = "NonText" })

---Treesitter node types that count as a scope to focus on.
M.scopes = {
    function_definition = true,  -- python, lua, c
    function_declaration = true, -- lua, javascript, typescript, go
    function_item = true,        -- rust
    function_expression = true,  -- javascript, typescript
    arrow_function = true,       -- javascript, typescript
    method_definition = true,    -- javascript, typescript
    method_declaration = true,   -- go, java
    func_literal = true,         -- go
}

---Node types wrapping a scope that should be focused along with it, such as
---the decorators of a python function.
M.wrappers = {
    decorated_definition = true,
}

local enabled = false

---Range shown last in each buffer, so that moving inside the same scope does
---not redraw the extmarks.
---@type table<integer, string>
local shown = {}

---The rows (0-based, end exclusive) of the innermost scope around a position,
---or nil when the position is outside any scope or the buffer has no parser.
---
---@param buf integer
---@param row integer 0-based
---@param col integer 0-based
---@return integer? start_row
---@return integer? end_row
function M.scope_range(buf, row, col)
    local parser = vim.treesitter.get_parser(buf, nil, { error = false })
    if not parser then
        return nil
    end
    -- `get_node` skips the injected languages, so leave them unparsed: in a
    -- long markdown buffer they are slow enough to freeze the cursor
    parser:parse()
    local node = vim.treesitter.get_node({ bufnr = buf, pos = { row, col } })
    while node and not M.scopes[node:type()] do
        node = node:parent()
    end
    if not node then
        return nil
    end
    local parent = node:parent()
    if parent and M.wrappers[parent:type()] then
        node = parent
    end
    local start_row, _, end_row, end_col = node:range()
    -- a node ending at column 0 stops before that line
    return start_row, end_col == 0 and end_row or end_row + 1
end

---@param buf integer
local function clear(buf)
    if vim.api.nvim_buf_is_valid(buf) then
        vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    end
    shown[buf] = nil
end

---@param buf integer
---@param from integer
---@param to integer
local function dim(buf, from, to)
    if from >= to then
        return
    end
    vim.api.nvim_buf_set_extmark(buf, ns, from, 0, {
        end_row = to,
        hl_group = "UtilFocusDimmed",
        hl_eol = true,
        priority = 10000,
    })
end

---Dim everything in the current buffer outside the scope under the cursor.
function M.update()
    local buf = vim.api.nvim_get_current_buf()
    -- a conversation with an agent has no function to focus on
    if vim.b[buf].relay_answers then
        return
    end
    local cursor = vim.api.nvim_win_get_cursor(0)
    local start_row, end_row = M.scope_range(buf, cursor[1] - 1, cursor[2])
    local key = start_row and (start_row .. ":" .. end_row) or "none"
    if shown[buf] == key then
        return
    end
    clear(buf)
    shown[buf] = key
    if start_row then
        dim(buf, 0, start_row)
        dim(buf, end_row, vim.api.nvim_buf_line_count(buf))
    end
end

-- Finding the scope parses the edited buffer: while typing, wait for a pause.
local TYPING_DELAY_MS = 100
local timer = assert(vim.uv.new_timer())

local function update_after_typing()
    timer:start(TYPING_DELAY_MS, 0, vim.schedule_wrap(function()
        if enabled then
            M.update()
        end
    end))
end

function M.is_enabled()
    return enabled
end

function M.enable()
    enabled = true
    vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "BufEnter", "TextChanged", "TextChangedI" }, {
        group = group,
        callback = function(ev)
            -- extmarks drift with edits, so redraw them even if the scope did not move
            if ev.event:find("^TextChanged") then
                shown[ev.buf] = nil
            end
            if ev.event:find("I$") then
                update_after_typing()
            else
                M.update()
            end
        end,
    })
    vim.api.nvim_create_autocmd("BufLeave", {
        group = group,
        callback = function(ev)
            clear(ev.buf)
        end,
    })
    M.update()
end

function M.disable()
    enabled = false
    vim.api.nvim_clear_autocmds({ group = group })
    for buf in pairs(shown) do
        clear(buf)
    end
end

---Toggle focus mode: while on, only the function under the cursor keeps its
---colours and the rest of the buffer is drawn with `UtilFocusDimmed`.
function M.toggle()
    if enabled then
        M.disable()
    else
        M.enable()
    end
end

return M
