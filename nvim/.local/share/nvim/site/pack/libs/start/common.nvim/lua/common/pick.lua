-- One of a list, chosen: fzf-lua where it is installed, since a long
-- list wants filtering as you type and colour tells rows apart;
-- `vim.ui.select` otherwise, as plain text, whatever it is replaced with.
--
-- An item is drawn as segments, `{ { text, hl } }`, or a string. The
-- choice comes back as the item itself -- found by its index, which
-- fzf is handed hidden in front of each row, so two rows drawn alike
-- (or cut short alike) still name one each.

local M = {}

-- The fzf-lua float besides its entries: borders, prompt and separator
-- lines; borders, gutter and scrollbar columns.
local CHROME_LINES, CHROME_COLUMNS = 4, 6

local function segments_of(drawn)
  if type(drawn) == "string" then
    return { { drawn } }
  end
  return drawn
end

--- A row's text, without its colours.
function M.plain(drawn)
  return table.concat(vim.tbl_map(function(s)
    return s[1] or s.text or ""
  end, segments_of(drawn)))
end

local function fzf_select(fzf, items, rows, opts, cb)
  local prompt = opts.prompt or "pick"
  -- Segments as text fzf colours, `--ansi`.
  local function ansi(segs)
    return table.concat(vim.tbl_map(function(s)
      local t, group = s[1] or s.text or "", s[2] or s.hl
      return (group and t ~= "") and fzf.utils.ansi_from_hl(group, t) or t
    end, segments_of(segs)))
  end
  local entries, widest = {}, 0
  for i, segs in ipairs(rows) do
    entries[i] = i .. "\t" .. ansi(segs)
    widest = math.max(widest, vim.fn.strdisplaywidth(M.plain(segs)))
  end
  local function chosen(selected)
    local idx = selected and selected[1] and tonumber(selected[1]:match("^%d+"))
    return idx and items[idx], idx
  end
  local actions = {
    ["enter"] = function(selected)
      local item, idx = chosen(selected)
      if item then
        cb(item, idx)
      end
    end,
  }
  for key, fn in pairs(opts.actions or {}) do
    actions[key] = function(selected)
      local item, idx = chosen(selected)
      if item then
        fn(item, idx)
      end
    end
  end
  local fzf_opts = { ["--ansi"] = true, ["--delimiter"] = "\t", ["--with-nth"] = "2.." }
  -- Near the top, and only as large as the entries need; with a
  -- preview, larger, the preview under the entries.
  local winopts = {
    height = math.min(#entries + CHROME_LINES, math.floor(vim.o.lines * 0.4)),
    width = math.min(
      math.max(widest, #prompt + 20) + CHROME_COLUMNS,
      math.floor(vim.o.columns * 0.9)
    ),
    row = 0.1,
  }
  local preview
  if opts.preview then
    preview = function(selected)
      local item, idx = chosen(selected)
      local text = item and opts.preview(item, idx) or ""
      if type(text) ~= "table" then
        return text
      end
      return table.concat(vim.tbl_map(ansi, text), "\n")
    end
    fzf_opts["--preview-window"] = "down,60%,wrap"
    winopts.height = math.floor(vim.o.lines * 0.8)
    winopts.width = math.floor(vim.o.columns * 0.8)
  end
  fzf.fzf_exec(entries, {
    prompt = prompt .. "> ",
    previewer = false,
    preview = preview,
    winopts = vim.tbl_extend("force", winopts, opts.winopts or {}),
    fzf_opts = fzf_opts,
    actions = actions,
  })
end

--- Asks for one of `items`; `cb(item, index)` with the choice, nothing
--- where none was made.
---
--- `opts.prompt`  -- what is being chosen
--- `opts.format`  -- `f(item)` -> segments `{ { text, hl } }` or a
---                   string; `tostring` by default
--- `opts.kind`    -- for `vim.ui.select`
--- `opts.fzf`     -- false to go to `vim.ui.select` even with fzf-lua
--- `opts.actions` -- `{ ["ctrl-x"] = f(item, index) }`, more fzf keys
--- `opts.preview` -- `f(item, index)` -> text or lines, shown under the
---                   rows for the one under the cursor; fzf-lua only.
---                   A line may be segments, as `format` gives them
--- `opts.winopts` -- over the fzf window's own
function M.select(items, opts, cb)
  opts = opts or {}
  local format = opts.format or tostring
  local rows = {}
  for i, item in ipairs(items) do
    rows[i] = segments_of(format(item))
  end
  local ok, fzf = false, nil
  if opts.fzf ~= false then
    ok, fzf = pcall(require, "fzf-lua")
  end
  if ok and fzf and fzf.fzf_exec then
    return fzf_select(fzf, items, rows, opts, cb)
  end
  -- The items themselves, so a replacement of `vim.ui.select` that looks
  -- at them sees what was asked about; their rows found by position.
  local index = {}
  for i, item in ipairs(items) do
    if index[item] == nil then
      index[item] = i
    end
  end
  vim.ui.select(items, {
    prompt = opts.prompt,
    kind = opts.kind,
    format_item = function(item)
      return M.plain(rows[index[item]])
    end,
  }, function(item, i)
    if item ~= nil then
      cb(item, i or index[item])
    end
  end)
end

--- Asks a yes-or-no `question` (`common.confirm`); `cb()` on yes only.
--- The no comes first, so a reflexive `<CR>` does nothing.
---
--- `opts.yes`, `opts.no` -- what the two answers say ("Yes", "No"),
---                          the key marked with `&` or the first letter
--- `opts.on_no`          -- `f()` on no or on nothing chosen
--- `opts.title`          -- whose question it is
function M.confirm(question, cb, opts)
  opts = opts or {}
  local yes, no = opts.yes or "&Yes", opts.no or "&No"
  require("common.confirm").ask(question, function(index)
    if index == 2 then
      cb()
    elseif opts.on_no then
      opts.on_no()
    end
  end, { choices = { no, yes }, title = opts.title })
end

return M
