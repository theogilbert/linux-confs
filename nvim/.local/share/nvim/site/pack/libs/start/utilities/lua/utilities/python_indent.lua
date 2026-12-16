local M = {}

---Above this many lines, `=` formats with ruff. The indent script of nvim takes
---several milliseconds per line, so a minute for 10 000 lines.
M.max_lines = 200

---Re-indent lines the way `=` does, or format them with ruff when there are many
---and ruff is attached.
---
---@param first integer 1-based
---@param last integer 1-based, inclusive
function M.indent_range(first, last)
    local buf = vim.api.nvim_get_current_buf()
    local ruff = vim.lsp.get_clients({ bufnr = buf, name = "ruff" })[1]
    if last - first + 1 <= M.max_lines or not ruff then
        vim.cmd(("silent keepjumps normal! %dGV%dG="):format(first, last))
        return
    end
    local last_line = vim.api.nvim_buf_get_lines(buf, last - 1, last, false)[1]
    local params = vim.lsp.util.make_given_range_params(
        { first, 0 }, { last, math.max(#last_line - 1, 0) }, buf, ruff.offset_encoding)
    params.options = { tabSize = vim.fn.shiftwidth(), insertSpaces = vim.bo[buf].expandtab }
    local response, err = ruff:request_sync("textDocument/rangeFormatting", params, 10000, buf)
    if not response or response.err or not response.result then
        -- ruff answers nothing for code it cannot parse
        err = err or response and response.err and response.err.message or "syntax error?"
        vim.notify("ruff could not format: " .. err, vim.log.levels.WARN)
        return
    end
    vim.lsp.util.apply_text_edits(response.result, buf, ruff.offset_encoding)
end

---'operatorfunc' mapped to `=` in python buffers.
function M.equal_operator()
    M.indent_range(vim.fn.line("'["), vim.fn.line("']"))
end

return M
