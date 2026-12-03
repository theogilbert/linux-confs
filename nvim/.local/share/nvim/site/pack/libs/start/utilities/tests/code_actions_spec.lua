describe("code action formats", function()
    local code_actions = require("utilities.code_actions")
    local real = vim.lsp.get_client_by_id

    before_each(function()
        vim.lsp.get_client_by_id = function(id)
            return ({ [1] = { name = "ty" }, [2] = { name = "ruff" } })[id]
        end
    end)

    after_each(function()
        vim.lsp.get_client_by_id = real
    end)

    local function item(title, client_id, extra)
        return {
            action = vim.tbl_extend("force", { title = title }, extra or {}),
            ctx = { client_id = client_id or 1 },
        }
    end

    it("should colour the module and name of a ty import", function()
        assert.are.same({
            { "import ", "@keyword.import" },
            { "pkg.models", "@module" },
            { "." },
            { "Widget", "Identifier" },
        }, code_actions.format(item("import pkg.models.Widget")))
    end)

    it("should colour a ty import of a bare module as a module", function()
        assert.are.same({
            { "import ", "@keyword.import" },
            { "os", "@module" },
        }, code_actions.format(item("import os")))
    end)

    it("should dim a ty ignore action except for the rule", function()
        assert.are.same({
            { "Ignore ", "Comment" },
            { "'unresolved-reference'", "@string.special" },
            { " for this line", "Comment" },
        }, code_actions.format(item("Ignore 'unresolved-reference' for this line")))
    end)

    it("should leave unknown ty titles to the default format", function()
        assert.is_nil(code_actions.format(item("Add `@override`")))
    end)

    it("should leave other servers to the default format", function()
        assert.is_nil(code_actions.format(item("import os", 2)))
    end)

    it("should leave disabled actions to the default format", function()
        assert.is_nil(code_actions.format(item("import os", 1, { disabled = { reason = "no" } })))
    end)
end)
