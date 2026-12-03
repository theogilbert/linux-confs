-- How the code action menu draws actions, server by server: ambactos's
-- `format.codeaction`. A server with no formatter here, or a title one
-- does not recognise, is drawn as Neovim's `format_item` draws it.

local M = {}

local formatters = {}

--- ty's titles:
---   "import pkg.models.Widget"            -> module and name coloured
---   "Ignore 'unresolved-reference' ..."   -> dimmed, the rule coloured
---@param title string
---@return table|nil segments
function formatters.ty(title)
  local path = title:match("^import ([%w_%.]+)$")
  if path then
    local module, name = path:match("^(.+)%.([%w_]+)$")
    local drawn = { { "import ", "@keyword.import" } }
    if module then
      vim.list_extend(drawn, { { module, "@module" }, { "." }, { name, "Identifier" } })
    else
      table.insert(drawn, { path, "@module" })
    end
    return drawn
  end
  local before, rule, after = title:match("^(Ignore )('[^']+')(.*)$")
  if rule then
    return { { before, "Comment" }, { rule, "@string.special" }, { after, "Comment" } }
  end
end

--- `item` as segments `{ { text, group } }` where its server has a
--- formatter that knows its title, else nil.
---@param item { action: lsp.CodeAction|lsp.Command, ctx: lsp.HandlerContext }
---@return table|nil
function M.format(item)
  local action = item.action
  if not action or action.disabled or not item.ctx then
    return nil
  end
  local client = vim.lsp.get_client_by_id(item.ctx.client_id)
  local formatter = client and formatters[client.name]
  return formatter and formatter(action.title)
end

return M
