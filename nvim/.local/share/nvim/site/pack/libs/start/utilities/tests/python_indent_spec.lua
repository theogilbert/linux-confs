describe("python-indent", function()
    local python_indent = require("utilities.python_indent")
    local get_clients = vim.lsp.get_clients
    local buf, requests, result

    before_each(function()
        requests, result = {}, {}
        buf = vim.api.nvim_create_buf(true, true)
        vim.api.nvim_set_current_buf(buf)
        vim.bo[buf].shiftwidth = 4
        vim.bo[buf].expandtab = true
        vim.lsp.get_clients = function()
            return { {
                offset_encoding = "utf-16",
                request_sync = function(_, _, params)
                    table.insert(requests, params.range)
                    return { result = result }
                end,
            } }
        end
    end)

    after_each(function()
        vim.lsp.get_clients = get_clients
        vim.api.nvim_buf_delete(buf, { force = true })
    end)

    local function fill(count)
        local lines = {}
        for i = 1, count do
            lines[i] = "x = " .. i
        end
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    end

    it("should not ask ruff for a short range", function()
        fill(10)
        python_indent.indent_range(1, 10)
        assert.are.same({}, requests)
    end)

    it("should apply the edits of ruff to a long range", function()
        fill(300)
        result = { {
            range = { start = { line = 0, character = 0 }, ["end"] = { line = 0, character = 1 } },
            newText = "y",
        } }
        python_indent.indent_range(1, 300)
        assert.are.equal(1, #requests)
        assert.are.equal("y = 1", vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1])
    end)

    it("should warn when ruff cannot format", function()
        fill(300)
        local notify, message = vim.notify, nil
        vim.notify = function(text) message = text end
        python_indent.indent_range(1, 300)
        assert.is_nil(message)
        result = nil
        python_indent.indent_range(1, 300)
        vim.notify = notify
        assert.is_truthy(message:find("could not format"))
    end)
end)
