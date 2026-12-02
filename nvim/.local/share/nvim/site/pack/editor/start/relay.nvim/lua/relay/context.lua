-- What a request knows about the editor: the file, the selection, the
-- code around it and the diagnostics on it.
local config = require("relay.config")

local M = {}

local severity = { "error", "warning", "info", "hint" }

-- Node types that are a unit of code someone asks about, in any of the
-- grammars: a function, a method, a class and its kin.
local SCOPES = { "function", "method", "class", "struct", "impl", "interface", "trait", "enum" }

local function is_scope(kind)
  for _, word in ipairs(SCOPES) do
    if kind:find(word, 1, true) and not kind:find("call", 1, true) then
      return true
    end
  end
  return false
end

-- The smallest function, method or class around lines `first`-`last`
-- (1-based), as `{ first, last, kind }`; nil without a parser, outside
-- any, or where it is longer than `most` lines -- a class of a thousand
-- lines is not "the code around it".
local function scope_of(buf, first, last, most)
  local ok, parser = pcall(vim.treesitter.get_parser, buf)
  if not ok or not parser then
    return nil
  end
  local tree = parser:parse()[1]
  if not tree then
    return nil
  end
  local line = vim.api.nvim_buf_get_lines(buf, first - 1, first, false)[1] or ""
  local tail = vim.api.nvim_buf_get_lines(buf, last - 1, last, false)[1] or ""
  local col = #(line:match("^%s*") or "")
  local node = tree:root():named_descendant_for_range(first - 1, col, last - 1, #tail)
  while node do
    local s, _, e = node:range()
    if is_scope(node:type()) and s <= first - 1 and e >= last - 1 then
      if e - s + 1 > most then
        return nil
      end
      return { s + 1, e + 1, node:type() }
    end
    node = node:parent()
  end
end

-- `range` is `{ first, last }` (1-based, inclusive) or nil for none;
-- `cursor` is the line to centre on when there is no range.
function M.gather(buf, range, cursor)
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local name = vim.api.nvim_buf_get_name(buf)
  local ctx = {
    buf = buf,
    path = name ~= "" and vim.fn.fnamemodify(name, ":.") or "[No Name]",
    filetype = vim.bo[buf].filetype,
    total = #lines,
    range = range,
    cursor = cursor,
  }

  local focus = range or { cursor or 1, cursor or 1 }
  local first, last = 1, #lines
  local kind
  if #lines > config.context.max_file_lines then
    local scope = config.context.scope
      and scope_of(buf, focus[1], focus[2], config.context.max_file_lines)
    if scope then
      first, last, kind = scope[1], scope[2], scope[3]
    else
      first = math.max(1, focus[1] - config.context.around)
      last = math.min(#lines, focus[2] + config.context.around)
    end
  end
  ctx.window =
    { first = first, last = last, lines = vim.list_slice(lines, first, last), scope = kind }
  if range then
    ctx.selection = vim.list_slice(lines, range[1], range[2])
  end

  -- On the selection when there is one, else on what is sent.
  local lo, hi = first, last
  if range then
    lo, hi = range[1], range[2]
  end
  ctx.diagnostics = {}
  for _, d in ipairs(vim.diagnostic.get(buf)) do
    local line = d.lnum + 1
    if line >= lo and line <= hi then
      table.insert(ctx.diagnostics, {
        line = line,
        severity = severity[d.severity] or "info",
        message = d.message,
        source = d.source,
      })
    end
  end
  table.sort(ctx.diagnostics, function(a, b)
    return a.line < b.line
  end)
  return ctx
end

return M
