local runner = require("utilities.runner")
vim.keymap.set("n", "<leader>R", runner.run_python_file, { buf = 0, desc = "[R]un python file" })
vim.keymap.set("v", "<leader>R", runner.send_selection_to_repl, { buf = 0, desc = "[R]un selection in REPL" })

-- `=` on a large range (e.g. gg=G) formats with ruff: indenting it takes minutes.
vim.keymap.set({ "n", "x" }, "=", function()
    vim.o.operatorfunc = "v:lua.require'utilities.python_indent'.equal_operator"
    return "g@"
end, { buf = 0, expr = true, desc = "Indent, or format with ruff when large" })
vim.keymap.set("n", "==", "==", { buf = 0, desc = "Indent the line" })
