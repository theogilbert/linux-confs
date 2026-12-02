-- `vim.ui.select` as common.menu: numbered rows under a line that
-- filters them.

local menu = require("common.menu")
local util = require("ambactos.util")

local M = {}

--- Code actions with the language server each comes from, dimmed after
--- the title: two servers attached offer the same fix twice.
local function codeaction(format)
  return function(item)
    local drawn = { { format(item) } }
    local id = type(item) == "table" and item.ctx and item.ctx.client_id
    local client = id and vim.lsp.get_client_by_id(id)
    if client then
      table.insert(drawn, { "  " .. client.name, "AmbactosHint" })
    end
    return drawn
  end
end

--- `vim.ui.select(items, opts, on_choice)`.
---
--- `opts.prompt`      -- the title
--- `opts.format_item` -- `f(item)` -> string (`tostring` unless given)
--- `opts.kind`        -- "codeaction" adds the server's name
---
--- `on_choice(item, index)`, or `on_choice(nil, nil)` where dismissed or
--- there is nothing to choose from.
function M.select(items, opts, on_choice)
  opts = opts or {}
  local title = util.title(opts.prompt, "Select")
  if not items or #items == 0 then
    vim.notify(title .. ": nothing to choose from", vim.log.levels.INFO)
    on_choice(nil, nil)
    return
  end
  local format = opts.format_item or tostring
  local wrapped = function(item)
    return tostring(format(item))
  end
  menu.open(items, {
    title = title,
    format = opts.kind == "codeaction" and codeaction(wrapped) or wrapped,
  }, on_choice)
end

return M
