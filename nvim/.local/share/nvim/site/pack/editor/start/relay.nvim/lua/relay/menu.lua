-- The menu of a prompt (slash commands, files): nvim-cmp's where it is
-- installed, with its look and its keys, else nvim's own. `items(line)`
-- gives what is in it for the cursor's line, as `complete()` takes it,
-- and the column it replaces from.
local M = {}

-- `items` by the buffer whose menu is cmp's.
local sources = {}

local function cmp()
  local ok, it = pcall(require, "cmp")
  return ok and type(it) == "table" and it.register_source and it or nil
end

function M.has_cmp()
  return cmp() ~= nil
end

-- The source cmp asks in a prompt, and only there.
local source = {}

function source.is_available()
  return sources[vim.api.nvim_get_current_buf()] ~= nil
end

function source.get_trigger_characters()
  return { "/" }
end

-- The last part of a path.
function source.get_keyword_pattern()
  return [==[[^/[:space:]"'`()\[\]{}<>,;=]*]==]
end

function source.complete(_, params, callback)
  local items = sources[params.context.bufnr]
  local found, from = {}, nil
  if items and vim.api.nvim_get_current_buf() == params.context.bufnr then
    found, from = items(vim.api.nvim_get_current_line())
  end
  from = from or 1
  local kinds = require("cmp").lsp.CompletionItemKind
  local line, out = params.context.cursor_line, {}
  for i, f in ipairs(found or {}) do
    local word, label = f.word or f, f.abbr or f.word or f
    -- From where cmp replaces: past the `/` of a command, or before.
    local put = from < params.offset and word:sub(params.offset - from + 1)
      or line:sub(params.offset, from - 1) .. word
    table.insert(out, {
      label = label,
      insertText = put,
      filterText = put,
      sortText = ("%05d"):format(i),
      kind = f.folder and kinds.Folder or f.folder == false and kinds.File or kinds.Function,
    })
  end
  callback({ items = out, isIncomplete = true })
end

--- Has cmp show the menu of the prompt `buf`; false where there is no
--- cmp, for the prompt to show it itself.
function M.attach(buf, items)
  local it = cmp()
  if not it then
    return false
  end
  if not M.registered then
    M.registered = true
    it.register_source("relay", source)
  end
  sources[buf] = items
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    callback = function()
      sources[buf] = nil
    end,
  })
  -- cmp sets up the current buffer.
  vim.api.nvim_buf_call(buf, function()
    it.setup.buffer({
      enabled = true,
      sources = { { name = "relay" } },
      completion = { autocomplete = { "TextChanged" } },
      -- In the order they come in.
      sorting = { comparators = { it.config.compare.sort_text } },
    })
  end)
  return true
end

local function by_cmp()
  return sources[vim.api.nvim_get_current_buf()] and cmp() or nil
end

--- Whether the menu is up in the current buffer.
function M.up()
  local it = by_cmp()
  return vim.fn.pumvisible() == 1 or it ~= nil and it.visible()
end

--- Its next item, or the one before with `back`.
function M.go(back)
  local it = by_cmp()
  if it and it.visible() then
    return back and it.select_prev_item() or it.select_next_item()
  end
  vim.api.nvim_feedkeys(vim.keycode(back and "<C-p>" or "<C-n>"), "n", false)
end

--- Brings it up with `found`, which replaces from `from`.
function M.show(from, found)
  local it = by_cmp()
  if it then
    return it.complete()
  end
  vim.fn.complete(from, found)
end

return M
