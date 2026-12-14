-- The search picker over a doc set's symbols and sections: fzf-lua
-- where it is installed (with a preview of the page at the entry), else
-- vim.ui.select.
local store = require("lebor.store")

local M = {}

local function title(index, page)
  local p = index.pages[page]
  return p and p.title or page
end

--- One line per entry, `i\tname\trole\tpage title`: fzf shows all but
--- the number, which leads back to the entry.
function M.lines(index, symbols)
  local out = {}
  for i, s in ipairs(symbols) do
    out[i] = ("%d\t%s\t%s\t%s"):format(i, s[1], s[2], title(index, s[3]))
  end
  return out
end

local function target(slug, version, s)
  return { slug = slug, version = version, page = s[3], anchor = s[4] ~= "" and s[4] or nil }
end

local function fzf_previewer(slug, version, symbols)
  local builtin = require("fzf-lua.previewer.builtin")
  local Previewer = builtin.buffer_or_file:extend()

  function Previewer:new(o, opts)
    Previewer.super.new(self, o, opts)
    setmetatable(self, Previewer)
    return self
  end

  function Previewer:parse_entry(entry)
    local s = symbols[tonumber(entry:match("^(%d+)")) or 0]
    if not s then
      return {}
    end
    local line = require("lebor.page").anchor_line(slug, version, s[3], s[4]) or 1
    return { path = store.path(slug, version, s[3], ".md"), line = line, col = 1 }
  end

  return Previewer
end

--- Opens the picker on a doc set version. `opts.query` fills the
--- prompt; `opts.symbols` replaces the whole list (a shortlist).
function M.open(slug, version, opts)
  opts = opts or {}
  local index = store.index(slug, version)
  if not index then
    vim.notify(("lebor: no %s %s docs built"):format(slug, version), vim.log.levels.WARN)
    return
  end
  local symbols = opts.symbols or index.symbols
  local function choose(s)
    if s then
      require("lebor.page").open(target(slug, version, s))
    end
  end

  local ok, fzf = pcall(require, "fzf-lua")
  if ok then
    fzf.fzf_exec(M.lines(index, symbols), {
      prompt = ("%s %s> "):format(index.name, index.release),
      query = opts.query,
      previewer = fzf_previewer(slug, version, symbols),
      fzf_opts = {
        ["--delimiter"] = "\t",
        ["--with-nth"] = "2..",
        ["--nth"] = "1,2",
        ["--tiebreak"] = "length,begin",
      },
      actions = {
        ["default"] = function(selected)
          local i = selected and selected[1] and tonumber(selected[1]:match("^(%d+)"))
          choose(i and symbols[i])
        end,
      },
    })
    return
  end

  vim.ui.select(symbols, {
    prompt = ("%s %s"):format(index.name, index.release),
    format_item = function(s)
      return ("%s  [%s]  %s"):format(s[1], s[2], title(index, s[3]))
    end,
  }, choose)
end

return M
