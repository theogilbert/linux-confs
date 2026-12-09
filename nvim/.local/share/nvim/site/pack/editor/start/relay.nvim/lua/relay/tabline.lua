-- The tabs with a question from relay waiting in them (a tool to allow,
-- an edit to review), marked as tmux marks a window that rang: `!` in
-- the tab's label. With nvim's own tab line, relay draws one like it
-- while a mark is up; a tab line of the user's reads `t:relay_pending`
-- (the number waiting) or calls `M.mark(tab)`.
local config = require("relay.config")

local M = {}

require("common.hl").define({
  RelayTabPending = { link = "DiagnosticWarn" },
})

-- Whether relay's tab line is the one set, and so taken away again.
local ours = false
local LINE = "%!v:lua.require'relay.tabline'.render()"

--- What marks `tab` (a tabpage handle): "!" where a question waits in
--- it, "" otherwise.
function M.mark(tab)
  local ok, n = pcall(vim.api.nvim_tabpage_get_var, tab, "relay_pending")
  return ok and n and n > 0 and "!" or ""
end

--- nvim's own tab line, the mark after a tab's name.
function M.render()
  local out = {}
  local current = vim.api.nvim_get_current_tabpage()
  for i, tab in ipairs(vim.api.nvim_list_tabpages()) do
    local sel = tab == current
    table.insert(out, sel and "%#TabLineSel#" or "%#TabLine#")
    table.insert(out, ("%%%dT "):format(i))
    local wins = vim.tbl_filter(function(w)
      return vim.api.nvim_win_get_config(w).relative == ""
    end, vim.api.nvim_tabpage_list_wins(tab))
    local modified = false
    for _, w in ipairs(wins) do
      modified = modified or vim.bo[vim.api.nvim_win_get_buf(w)].modified
    end
    local flags = (#wins > 1 and tostring(#wins) or "") .. (modified and "+" or "")
    if flags ~= "" then
      table.insert(out, flags .. " ")
    end
    local name =
      vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(vim.api.nvim_tabpage_get_win(tab)))
    name = name ~= "" and vim.fn.pathshorten(vim.fn.fnamemodify(name, ":~:.")) or "[No Name]"
    table.insert(out, (name:gsub("%%", "%%%%")))
    local mark = M.mark(tab)
    if mark ~= "" then
      table.insert(out, " %#RelayTabPending#" .. mark .. (sel and "%#TabLineSel#" or "%#TabLine#"))
    end
    table.insert(out, " ")
  end
  table.insert(out, "%#TabLineFill#%T")
  if #vim.api.nvim_list_tabpages() > 1 then
    table.insert(out, "%=%#TabLine#%999XX")
  end
  return table.concat(out)
end

--- Marks each tab with how many questions wait in it (`counts`, by
--- tabpage handle): relay's tab line up while one is marked, where the
--- user has none of theirs.
function M.set(counts)
  local any = false
  for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
    local n = counts[tab]
    if n and n > 0 then
      any = true
      vim.t[tab].relay_pending = n
    elseif vim.t[tab].relay_pending then
      vim.t[tab].relay_pending = nil
    end
  end
  if any and config.answer.tabline and not ours and vim.o.tabline == "" then
    ours = true
    vim.o.tabline = LINE
  elseif not any and ours then
    ours = false
    if vim.o.tabline == LINE then
      vim.o.tabline = ""
    end
  end
  pcall(vim.cmd.redrawtabline)
end

return M
