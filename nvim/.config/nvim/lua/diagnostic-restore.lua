-- nvim puts back the diagnostic extmarks an edit has removed by reading all of
-- them again after each changed range. An undo of a wide `:%s` changes
-- thousands of ranges, which takes seconds in a file with many diagnostics
-- (restore_extmarks in vim/diagnostic.lua).
-- Past a few ranges in one command, skip it: at worst some underlines are off
-- until the language server publishes again.

local MAX_RESTORES = 5

local restores = {} -- per buffer, since the main loop last ran

local function limited(on_lines)
    return function(event, buf, ...)
        local count = (restores[buf] or 0) + 1
        restores[buf] = count
        if count == 1 then
            vim.schedule(function() restores[buf] = nil end)
        end
        if count <= MAX_RESTORES then
            return on_lines(event, buf, ...)
        end
    end
end

-- The handlers attach to the buffer the first time they show something in it.
for _, name in ipairs({ "underline", "virtual_text", "virtual_lines" }) do
    local handler = vim.diagnostic.handlers[name]
    local show = handler.show
    handler.show = function(...)
        local attach = vim.api.nvim_buf_attach
        vim.api.nvim_buf_attach = function(buf, send_buffer, opts)
            if opts.on_lines then
                opts.on_lines = limited(opts.on_lines)
            end
            return attach(buf, send_buffer, opts)
        end
        local ok, err = pcall(show, ...)
        vim.api.nvim_buf_attach = attach
        if not ok then
            error(err, 0)
        end
    end
end
