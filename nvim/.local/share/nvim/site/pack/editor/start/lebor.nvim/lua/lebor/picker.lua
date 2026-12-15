-- The search picker over a doc set's symbols and sections: fzf-lua
-- where it is installed (with a preview of the page at the entry, drawn
-- by render.nvim where the reader is used), else vim.ui.select.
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

-- How much of a page the preview draws, from the entry on: all of a
-- big page takes a third of a second, too long to wait on every move
-- in the list.
M.PREVIEW_LINES = 200

-- Drawn previews, kept while the picker is moved up and down the list.
-- Bounded: an editor stays up for days.
local previews, previews_n = {}, 0

--- The page at entry `s`, drawn by render.nvim for a window `width`
--- columns wide: its lines and `{ row, col, end_col, hl }` highlights.
function M.preview(slug, version, s, width)
  local rconfig = require("render.config")
  width = rconfig.width and math.min(width, rconfig.width) or width
  local key = table.concat({ slug, version, s[3], s[4], width }, "\0")
  if previews[key] then
    return previews[key][1], previews[key][2]
  end
  local lines = store.read_page(slug, version, s[3]) or {}
  local first = require("lebor.page").anchor_line(slug, version, s[3], s[4]) or 1
  local slice = vim.list_slice(lines, first, first + M.PREVIEW_LINES - 1)
  local rendered = require("render.filetypes.markdown").render(slice, { width = width })
  local out, hls = require("render.draw").flatten(rendered)
  if previews_n >= 64 then
    previews, previews_n = {}, 0
  end
  previews[key], previews_n = { out, hls }, previews_n + 1
  return out, hls
end

local ns = vim.api.nvim_create_namespace("lebor_preview")

--- The page drawn as in the reader, where render.nvim is there to draw
--- it.
local function rendered_previewer(slug, version, symbols)
  local builtin = require("fzf-lua.previewer.builtin")
  local Previewer = builtin.base:extend()

  function Previewer:new(o, opts)
    Previewer.super.new(self, o, opts)
    setmetatable(self, Previewer)
    return self
  end

  function Previewer:gen_winopts()
    return vim.tbl_extend("keep", {
      wrap = false,
      number = false,
      cursorline = false,
      list = false,
      conceallevel = 0,
    }, self.winopts)
  end

  function Previewer:populate_preview_buf(entry)
    local s = symbols[tonumber(entry:match("^(%d+)")) or 0]
    if not s then
      return
    end
    local width = vim.api.nvim_win_get_width(self.win.preview_winid)
    local lines, hls = M.preview(slug, version, s, width)
    local buf = self:get_tmp_buffer()
    vim.bo[buf].modeline = false
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, #lines > 0 and lines or { "" })
    for _, h in ipairs(hls) do
      vim.api.nvim_buf_set_extmark(buf, ns, h.row, h.col, { end_col = h.end_col, hl_group = h.hl })
    end
    vim.bo[buf].modifiable = false
    self:set_preview_buf(buf)
    self.win:update_preview_title(" " .. s[1] .. " ")
    self.win:update_preview_scrollbar()
  end

  return Previewer
end

local function fzf_previewer(slug, version, symbols)
  if require("lebor.page").reader() then
    return rendered_previewer(slug, version, symbols)
  end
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

--- The doc set after `slug`, in name order and round again; nil where
--- `slug` is the only one built.
function M.next_docset(slug)
  local slugs = vim.tbl_keys(store.docsets())
  table.sort(slugs)
  for i, s in ipairs(slugs) do
    if s == slug then
      local after = slugs[i % #slugs + 1]
      return after ~= slug and after or nil
    end
  end
  return slugs[1] ~= slug and slugs[1] or nil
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
    local actions = {
      ["default"] = function(selected)
        local i = selected and selected[1] and tonumber(selected[1]:match("^(%d+)"))
        choose(i and symbols[i])
      end,
    }
    -- The whole doc set, not a shortlist: the key that searches the
    -- next one instead, what was typed kept.
    local key = require("lebor.config").keys.switch
    local after = not opts.symbols and key and key ~= "" and M.next_docset(slug)
    if after then
      local next_index = store.index(after, store.latest(after))
      actions[key] = {
        fn = function(_, o)
          require("lebor").search(o and o.last_query or nil, after)
        end,
        -- fzf-lua's header: "<ctrl-t> to search pandas".
        header = "search " .. (next_index and next_index.name or after),
      }
    end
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
      actions = actions,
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
