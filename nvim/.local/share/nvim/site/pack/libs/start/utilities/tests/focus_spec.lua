describe("focus", function()
    local focus = require("utilities.focus")
    local ns = vim.api.nvim_create_namespace("utilities.focus")

    local lines = {
        "local x = 1",                 -- 1
        "",                            -- 2
        "local function outer()",      -- 3
        "    local y = 2",             -- 4
        "    local inner = function()", -- 5
        "        return y",            -- 6
        "    end",                     -- 7
        "    return inner",            -- 8
        "end",                         -- 9
        "",                            -- 10
        "return x",                    -- 11
    }

    local buf

    before_each(function()
        buf = vim.api.nvim_create_buf(true, true)
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
        vim.bo[buf].filetype = "lua"
        vim.api.nvim_set_current_buf(buf)
    end)

    after_each(function()
        focus.disable()
        vim.api.nvim_buf_delete(buf, { force = true })
    end)

    ---The dimmed ranges of the buffer as { start_row, end_row } pairs, 0-based.
    local function dimmed()
        local ranges = {}
        for _, mark in ipairs(vim.api.nvim_buf_get_extmarks(buf, ns, 0, -1, { details = true })) do
            table.insert(ranges, { mark[2], mark[4].end_row })
        end
        return ranges
    end

    it("returns the rows of the function around the cursor", function()
        assert.are.same({ 2, 9 }, { focus.scope_range(buf, 3, 4) })
    end)

    it("returns the innermost function when functions are nested", function()
        assert.are.same({ 4, 7 }, { focus.scope_range(buf, 5, 8) })
    end)

    it("returns nothing outside any function", function()
        assert.is_nil(focus.scope_range(buf, 0, 0))
    end)

    it("dims the lines above and below the function under the cursor", function()
        vim.api.nvim_win_set_cursor(0, { 4, 4 })

        focus.enable()

        assert.are.same({ { 0, 2 }, { 9, 11 } }, dimmed())
    end)

    it("dims nothing when the cursor is outside any function", function()
        vim.api.nvim_win_set_cursor(0, { 1, 0 })

        focus.enable()

        assert.are.same({}, dimmed())
    end)

    it("follows the cursor into another function", function()
        vim.api.nvim_win_set_cursor(0, { 4, 4 })
        focus.enable()

        vim.api.nvim_win_set_cursor(0, { 6, 8 })
        vim.api.nvim_exec_autocmds("CursorMoved", { buffer = buf })

        assert.are.same({ { 0, 4 }, { 7, 11 } }, dimmed())
    end)

    it("dims nothing in the relay answers pane", function()
        vim.b[buf].relay_answers = true
        vim.api.nvim_win_set_cursor(0, { 4, 4 })

        focus.enable()

        assert.are.same({}, dimmed())
    end)

    it("does not parse injected languages", function()
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "# Title", "", "Some `code` here." })
        vim.bo[buf].filetype = "markdown"
        vim.treesitter.stop(buf)
        local parser = assert(vim.treesitter.get_parser(buf, "markdown"))
        parser:invalidate(true)

        focus.scope_range(buf, 2, 0)

        assert.are.same({}, parser:children())
    end)

    it("toggling twice removes the dimming", function()
        vim.api.nvim_win_set_cursor(0, { 4, 4 })

        focus.toggle()
        assert.is_true(focus.is_enabled())
        focus.toggle()

        assert.is_false(focus.is_enabled())
        assert.are.same({}, dimmed())
    end)
end)
