local M = {}

-- vim.uri_* are deprecated from nvim 0.13 on, for vim.uri, which 0.12 lacks.
local uri_util = vim.uri or { from_fname = vim.uri_from_fname, to_buf = vim.uri_to_bufnr }

local lsp_sort = require("utilities.lsp_sort")
lsp_sort.sort_workspace_symbols()
lsp_sort.deprioritize_test_references()

-- Diagnostics colour the line number instead of placing a sign, so they never
-- compete with gitsigns for the single-width sign column.
local severity = vim.diagnostic.severity
vim.diagnostic.config({
	virtual_text = false,
	underline = true,
	signs = {
		text = { [severity.ERROR] = "", [severity.WARN] = "", [severity.INFO] = "", [severity.HINT] = "" },
		numhl = {
			[severity.ERROR] = "DiagnosticSignError",
			[severity.WARN] = "DiagnosticSignWarn",
			[severity.INFO] = "DiagnosticSignInfo",
			[severity.HINT] = "DiagnosticSignHint",
		},
	},
})

local cursorHoverGroup = vim.api.nvim_create_augroup("CursorHover", {})
vim.api.nvim_create_autocmd({ "CursorHoldI" }, {
	pattern = { "*.py" },
	group = cursorHoverGroup,
	callback = function(ev)
            -- signature_help() errors when no attached client supports it (e.g. ty stopped)
            if #vim.lsp.get_clients({ bufnr = ev.buf, method = "textDocument/signatureHelp" }) == 0 then
                return
            end
            vim.lsp.buf.signature_help({focusable= false, anchor_bias= "above"})
	end,
})

-- Highlight traceback frames that belong to the project (under cwd, outside any
-- site-packages), plus the source line printed below each of them.
vim.api.nvim_set_hl(0, "TracebackUserFrame", { link = "DiffChange", default = true })
local traceback_ns = vim.api.nvim_create_namespace("traceback_user_frames")

local function highlight_user_frames(bufnr)
    local root = vim.fs.normalize(vim.fn.getcwd()) .. "/"
    local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
    for i, line in ipairs(lines) do
        local path = line:match('File "([^"]+)", line %d+')
        if path then
            path = vim.fs.normalize(vim.fn.fnamemodify(path, ":p"))
            if vim.startswith(path, root) and not path:find("/site%-packages/") then
                local last = i -- also cover the source line, if it follows
                if lines[i + 1] and not lines[i + 1]:match('File "') then
                    last = i + 1
                end
                for l = i, last do
                    vim.api.nvim_buf_set_extmark(bufnr, traceback_ns, l - 1, 0, { line_hl_group = "TracebackUserFrame" })
                end
            end
        end
    end
end

vim.keymap.set("n", "K", function()
    local buf = vim.api.nvim_get_current_buf()
    local cursor = vim.api.nvim_win_get_cursor(0)
    local lnum, col = cursor[1] - 1, cursor[2]
    -- Only diagnostics whose range covers the cursor position
    local diagnostics = vim.tbl_filter(function(d)
        local end_lnum, end_col = d.end_lnum or d.lnum, d.end_col or (d.col + 1)
        local after_start = lnum > d.lnum or (lnum == d.lnum and col >= d.col)
        local before_end = lnum < end_lnum or (lnum == end_lnum and col < end_col)
        return after_start and before_end
    end, vim.diagnostic.get(buf))

    if vim.tbl_isempty(diagnostics) then
        vim.lsp.buf.hover()
    else
        local contents = {}
        for _, diag in ipairs(diagnostics) do
            table.insert(contents, " " .. diag.message) -- warning icon (nerdfont required)
        end
        local float_buf = vim.lsp.util.open_floating_preview(contents, "markdown", { border = "rounded" })
        highlight_user_frames(float_buf)
    end
end, { silent = true })

-- Hover floats render markdown with conceal.  The bundled markdown_inline query
-- hides the brackets of reference links, but without a link definition (never
-- in a hover) `[x]` is literal text: Python lists, `[section]`, `x[0][1]`...
-- Rebuild the query (bundled one + after/queries extensions) without them.
do
    local kept, stripped = {}, 0
    for _, file in ipairs(vim.treesitter.query.get_files("markdown_inline", "highlights")) do
        -- Blocks are separated by blank lines
        for _, block in ipairs(vim.split(table.concat(vim.fn.readfile(file), "\n"), "\n\n", { plain = true })) do
            local is_ref_conceal = block:find("conceal", 1, true) and (
                block:find("\n(full_reference_link\n", 1, true)
                or block:find("\n(collapsed_reference_link\n", 1, true)
                or block:find("\n(shortcut_link\n", 1, true))
            if is_ref_conceal then
                stripped = stripped + 1
            else
                table.insert(kept, block)
            end
        end
    end
    if stripped == 3 then
        vim.treesitter.query.set("markdown_inline", "highlights", table.concat(kept, "\n\n"))
    else
        vim.notify("lsps.lua: bundled markdown_inline query changed, reference links stay concealed",
            vim.log.levels.WARN)
    end
end

vim.lsp.config("*", { capabilities = require("cmp_nvim_lsp").default_capabilities() })

vim.lsp.config("ty", {
    -- ty returns no attribute completions when the cursor is inside an identifier
    on_attach = require("utilities.lsp_completion").complete_inside_identifiers,
    settings = {
        ty = {
            completions = {
                completeFunctionParentheses = true,
            },
        }
    },
})

vim.lsp.enable("ty")

local augroup = vim.api.nvim_create_augroup("LspFormatting", {})

vim.lsp.config("ruff", {
        init_options = {
            settings = {
                codeAction = { disableRuleComment = { enable = false}},
                lint = {
                    unfixable = { "F841", "F842" },
                },
            }
        },
})
vim.lsp.enable("ruff")

local ruff_watcher_enabled = false

local function ruff_format_on_save(args)
    local buf = args.buf
    local clients = vim.lsp.get_clients({ bufnr = buf, name = "ruff" })
    if #clients == 0 then return end
    local client = clients[1]
    local encoding = client.offset_encoding or "utf-16"
    local timeout = 1000

    -- 1. Apply Ruff's "fix all" code action synchronously, equivalent to
    --    `ruff check --fix-only` but applied as LSP text edits so extmarks
    --    (including DAP breakpoint signs) on untouched lines survive.
    local params = vim.lsp.util.make_range_params(0, encoding)
    params.context = { only = { "source.fixAll.ruff" }, diagnostics = {} }
    local results = vim.lsp.buf_request_sync(buf, "textDocument/codeAction", params, timeout)
    for _, res in pairs(results or {}) do
        for _, action in pairs(res.result or {}) do
            -- Ruff may return the edit inline, or as an unresolved action
            -- that requires a follow-up codeAction/resolve request.
            if not action.edit and action.data then
                local resolved = vim.lsp.buf_request_sync(buf, "codeAction/resolve", action, timeout)
                for _, r in pairs(resolved or {}) do
                    if r.result then action = r.result end
                end
            end
            if action.edit then
                vim.lsp.util.apply_workspace_edit(action.edit, encoding)
            end
            if action.command then
                client:exec_cmd(action.command, { bufnr = buf })
            end
        end
    end

    -- 2. Format synchronously.
    vim.lsp.buf.format({ async = false, bufnr = buf, name = "ruff" })
end

---@param quiet boolean|nil Do not notify (used when enabling at startup)
local function toggle_ruff_watcher(quiet)
    ruff_watcher_enabled = not ruff_watcher_enabled
    local msg
    if ruff_watcher_enabled then
        vim.api.nvim_create_autocmd("BufWritePre", {
            group = augroup,
            pattern = "*.py",
            callback = ruff_format_on_save,
        })
        msg = "Ruff file watcher enabled for Python files"
    else
        vim.api.nvim_clear_autocmds({ group = augroup, pattern = "*.py" })
        msg = "Ruff file watcher disabled"
    end
    if not quiet then
        vim.notify(msg)
    end
end

if vim.fn.executable("ruff") == 1 then
    toggle_ruff_watcher(true)
    vim.keymap.set("n", "<leader>lw", toggle_ruff_watcher, { desc = "Toggle ruff file[w]atcher" })
end

-- Schemas come from a local mirror, for offline use: see schemas/yaml/update.py.
local yaml_schemas_dir = vim.fn.stdpath("data") .. "/schemas/yaml"

---@param url string A schema URL, as listed in schemas.json
---@return string # URI of its mirrored copy, keeping any `#fragment`
local function yaml_mirror_uri(url)
    local location, fragment = url:match("^https?://([^#]*)(.*)$")
    return uri_util.from_fname(yaml_schemas_dir .. "/mirror/" .. location) .. fragment
end

-- yamlls only enables its Kubernetes mode for its own built-in schema URL:
-- without it, Kubernetes files get no completion at all.  Hence a URL here,
-- served from the mirror by yaml_schema_content().
local KUBERNETES_SCHEMA_URL =
"https://raw.githubusercontent.com/yannh/kubernetes-json-schema/master/v1.32.1-standalone-strict/all.json"
-- In Kubernetes mode, yamlls looks custom resources up in this catalog, as
-- <url>/<group>/<kind>_<version>.json.  Also served from the mirror.
local CRD_CATALOG_URL = "https://raw.githubusercontent.com/datreeio/CRDs-catalog/main"

local function yaml_schemas()
    local schemas = {}
    local by_url = vim.json.decode(table.concat(vim.fn.readfile(yaml_schemas_dir .. "/schemas.json"), "\n"))
    for url, globs in pairs(by_url) do
        schemas[yaml_mirror_uri(url)] = globs
    end

    local kubernetes = {}
    for _, dir in ipairs({ "k8s", "kubernetes", "k8s_template" }) do
        for _, ext in ipairs({ "yaml", "yml" }) do
            vim.list_extend(kubernetes, {
                -- Picks the schema: a real glob, where `*` stops at `/`
                dir .. "/**/*." .. ext,
                -- Enables the Kubernetes mode: there, `*` is `.*`
                dir .. "/*." .. ext,
            })
        end
    end
    schemas[KUBERNETES_SCHEMA_URL] = kubernetes

    return schemas
end

-- Answers the server's requests for http(s) schemas from the mirror.  Only
-- the Kubernetes and CRD ones go through here: every other schema is a local path.
---@param params string[] The schema's URL, wrapped in an array by vscode-jsonrpc
local function yaml_schema_content(_, params)
    local location = params[1]:match("^https?://([^#]*)")
    local file = location and io.open(yaml_schemas_dir .. "/mirror/" .. location, "rb")
    if not file then
        return nil, vim.lsp.rpc_response_error(vim.lsp.protocol.ErrorCodes.InvalidRequest,
            "Schema not mirrored offline: " .. params[1])
    end
    local content = file:read("*a")
    file:close()
    return content
end

-- yamlls and ts_ls: nvim-lspconfig prefers <root>/node_modules/.bin/<server>
-- when it exists, so merely opening a file of a cloned repo would run a
-- binary that repo ships. Always use the globally installed server.
vim.lsp.config("yamlls", {
    cmd = { "yaml-language-server", "--stdio" },
    filetypes = { "yaml", "yml" },
    flags = { debounce_text_changes = 150 },
    settings = {
        yaml = {
            format = {
                enable = true,
                singleQuote = true,
                printWidth = 120,
            },
            hover = true,
            completion = true,
            validate = true,
            schemaStore = { enable = false },
            schemas = yaml_schemas(),
            kubernetesCRDStore = { enable = true, url = CRD_CATALOG_URL },
        },
    },
    on_init = function(client)
        -- Kept from nvim-lspconfig's on_init, which this one replaces
        client.server_capabilities.documentFormattingProvider = true
        -- Route the server's http(s) schema requests to yaml_schema_content()
        client:notify("yaml/registerContentRequest")
    end,
    handlers = { ["vscode/content"] = yaml_schema_content },
})
vim.lsp.enable("yamlls")

local ts_root_dir = vim.lsp.config.ts_ls.root_dir
vim.lsp.config("ts_ls", {
    cmd = { "typescript-language-server", "--stdio" },
    -- It runs the typescript of the project, and fails with an error to dismiss
    -- in one that has none installed: do not start it there.
    root_dir = function(bufnr, on_dir)
        ts_root_dir(bufnr, function(root)
            local from = root or vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr))
            for _, path in ipairs({ "node_modules/typescript", ".yarn/sdks/typescript" }) do
                if #vim.fs.find(path, { path = from, upward = true }) > 0 then
                    return on_dir(root)
                end
            end
        end)
    end,
})
vim.lsp.enable("ts_ls")

M.sort_imports = function()
    vim.lsp.buf.code_action({
        apply = true,
        filter = function(action)
            return action.kind == "source.organizeImports.ruff"
        end,
    })
end

M.peek_definition = function()
    local bufnr = vim.api.nvim_get_current_buf()
    local clients = vim.lsp.get_clients({ bufnr = bufnr })
    local encoding = clients[1] and clients[1].offset_encoding or "utf-16"
    local params = vim.lsp.util.make_position_params(0, encoding)
    local max_lines = 80
    vim.lsp.buf_request(bufnr, "textDocument/definition", params, function(_, result)
        if not result or (vim.islist(result) and #result == 0) then
            vim.notify("No definition found", vim.log.levels.INFO)
            return
        end
        local location = vim.islist(result) and result[1] or result
        local uri = location.targetUri or location.uri
        local range = location.targetRange or location.range

        local def_bufnr = uri_util.to_buf(uri)
        vim.fn.bufload(def_bufnr)

        local start_line = range.start.line
        local end_line = range["end"].line
        -- Cap to avoid huge floats for very long functions
        local cap = math.min(end_line, start_line + max_lines)
        local lines = vim.api.nvim_buf_get_lines(
            def_bufnr,
            math.max(0, start_line - 1),
            cap + 2,
            false
        )
        local ft = vim.bo[def_bufnr].filetype
        vim.lsp.util.open_floating_preview(lines, ft, {
            border = "rounded",
            focusable = true,
            max_height = 40,
            max_width = 120,
        })
    end)
end

M.run_code_actions = function()
    vim.lsp.buf.code_action({filter = function(x)
        -- List form: no shell, so a crafted file name cannot inject commands
        if x.kind == "source.organizeImports.ruff" then
            local filepath = vim.fn.expand('%:p')
            return vim.system({ "ruff", "check", "--select", "I00", "--", filepath }):wait().code ~= 0
        elseif x.kind == "source.fixAll.ruff" then
            local filepath = vim.fn.expand('%:p')
            local res = vim.system({ "ruff", "check", "--diff", "--", filepath }, { text = true }):wait()
            local ruff_diff = (res.stdout or "") .. (res.stderr or "")
            return ruff_diff:match("^No errors would be fixed") == nil and ruff_diff ~= ""
        elseif x.kind == "quickfix" and x.title:match("Ignore .+ for this line") ~= nil then
            return false
        end
        return true
    end})
    if vim.bo.filetype == "python" then
        local group = vim.api.nvim_create_augroup("RuffSortImportsAfterAction", { clear = true })
        vim.api.nvim_create_autocmd("TextChanged", {
            group = group,
            buf = 0,
            once = true,
            callback = function()
                vim.defer_fn(M.sort_imports, 100)
            end,
        })
    end
end

vim.lsp.config("lua_ls", {
  on_init = function(client)
    if client.workspace_folders then
      local path = client.workspace_folders[1].name
      if
        path ~= vim.fn.stdpath('config')
        and (vim.uv.fs_stat(path .. '/.luarc.json') or vim.uv.fs_stat(path .. '/.luarc.jsonc'))
      then
        return
      end
    end

    client.config.settings.Lua = vim.tbl_deep_extend('force', client.config.settings.Lua, {
      runtime = {
        version = 'LuaJIT',
        path = { 'lua/?.lua', 'lua/?/init.lua' },
      },
      workspace = {
        checkThirdParty = false,
        library = {
          vim.env.VIMRUNTIME
        }
      }
    })
  end,
  settings = {
    Lua = {}
  }
})

if vim.fn.executable("lua-language-server") == 1 then
    vim.lsp.enable("lua_ls")
end


return M
