-- One of a short list, in a float under a line to filter it by.
--
-- What `vim.ui.select` is asked for, most of the time: a driver, a
-- scope, a branch, one of the threads on a line. `common.pick` is for
-- the long lists that want fzf; this is the small window that suits
-- three rows as well as forty.
--
-- One buffer, one line: what is typed. The rows are drawn under it as
-- virtual lines, so nothing a key does can edit them. In normal mode
-- `j`/`k` move, a digit answers its row and `/` or `i` goes to the
-- filter; in insert mode what is typed filters, `<C-n>`/`<C-p>` move
-- and `<Esc>` comes back out with the filter kept. A long list opens
-- typing, since it is found by name rather than by eye. `<M-r>` makes
-- the line one Vim regex rather than words, and back.
--
-- One menu at a time: opening one dismisses the last. `M.win` and
-- `M.buf` are its window and buffer while it is up.

local hl = require("common.hl")
local pane = require("common.pane")
local prompt = require("common.prompt")
local text = require("common.text")

local M = {}

M.win = nil
M.buf = nil

hl.define({
  CommonMenuText = { link = "NormalFloat" },
  CommonMenuNumber = { link = "Comment" },
  CommonMenuSelected = { link = "PmenuSel" },
  CommonMenuMatch = { link = "Special" },
  CommonMenuPrompt = { link = "Special" },
  CommonMenuHint = { link = "Comment" },
})

local ns = vim.api.nvim_create_namespace("common_menu")

-- Rows shown at most before the list scrolls; above how many items it
-- opens typing; the narrowest and widest it is.
local TALLEST, TYPING_ABOVE, NARROWEST, WIDEST = 12, 10, 24, 80

-- The menu up: its items and how each is drawn, which of them match the
-- filter, the selection (an index into those) and the first row shown.
local state = nil

--- `drawn` as segments `{ { text, group } }`, from a string or segments.
local function segments_of(drawn)
  if type(drawn) == "string" then
    return { { drawn } }
  end
  return drawn
end

local function plain(segments)
  local out = {}
  for _, s in ipairs(segments) do
    out[#out + 1] = s[1] or ""
  end
  return table.concat(out)
end

--- `segments` cut to `w` cells, the one that crosses the edge ending in
--- `…`.
local function fit(segments, w)
  local out, used = {}, 0
  for _, s in ipairs(segments) do
    local t = s[1] or ""
    local cw = vim.fn.strdisplaywidth(t)
    if used + cw > w then
      out[#out + 1] = { text.fit(t, w - used), s[2] }
      return out
    end
    out[#out + 1] = { t, s[2] }
    used = used + cw
  end
  return out
end

--- The byte spans `{ from, to }` (from 0, end excluded) of each word of
--- `query` in `s`, the first of each, ignoring case; nil where a word
--- is not there at all.
local function matches(s, query)
  local spans, lower = {}, s:lower()
  for word in query:lower():gmatch("%S+") do
    local at = lower:find(word, 1, true)
    if not at then
      return nil
    end
    spans[#spans + 1] = { at - 1, at - 1 + #word }
  end
  return spans
end

--- What finds `query` in a row: `f(s)` -> its spans or nil. As words
--- by `matches`; or with `regex`, as one Vim pattern, ignoring case,
--- its first match the span. Nil where the pattern does not compile --
--- half typed, most of the time.
local function matcher(query, regex)
  if not regex then
    return function(s)
      return matches(s, query)
    end
  end
  local ok, re = pcall(vim.regex, "\\c" .. query)
  if not ok then
    return nil
  end
  return function(s)
    local from, to = re:match_str(s)
    return from and { { from, to } } or nil
  end
end

--- `segments` split where `spans` begin and end, the parts inside them
--- given `group` on top of their own.
local function mark(segments, spans, group)
  if #spans == 0 then
    return segments
  end
  local out, pos = {}, 0
  for _, s in ipairs(segments) do
    local t, own = s[1] or "", s[2]
    local cuts = { 0, #t }
    for _, span in ipairs(spans) do
      for _, edge in ipairs(span) do
        if edge > pos and edge < pos + #t then
          cuts[#cuts + 1] = edge - pos
        end
      end
    end
    table.sort(cuts)
    for i = 1, #cuts - 1 do
      local a, b = cuts[i], cuts[i + 1]
      if b > a then
        local inside = false
        for _, span in ipairs(spans) do
          if pos + a >= span[1] and pos + b <= span[2] then
            inside = true
          end
        end
        local groups = own
        if inside then
          groups = own and { own, group } or group
        end
        out[#out + 1] = { t:sub(a + 1, b), groups }
      end
    end
    pos = pos + #t
  end
  return out
end

--- Every chunk given `group` on top of its own: the selected row.
local function over(segments, group)
  return vim.tbl_map(function(s)
    local own = s[2]
    if type(own) == "table" then
      own = vim.list_extend(vim.deepcopy(own), { group })
    elseif own then
      own = { own, group }
    else
      own = group
    end
    return { s[1], own }
  end, segments)
end

--- Closes the window and hands the cursor back; then `cb(item, index)`
--- on the next tick, for the reason `common.prompt` gives.
local function finish(index)
  local s = state
  state = nil
  if not s then
    return
  end
  vim.cmd("stopinsert")
  local w, b = M.win, M.buf
  M.win, M.buf = nil, nil
  if w and vim.api.nvim_win_is_valid(w) then
    pcall(vim.api.nvim_win_close, w, true)
  end
  if b and vim.api.nvim_buf_is_valid(b) then
    pcall(vim.api.nvim_buf_delete, b, { force = true })
  end
  s.back()
  vim.schedule(function()
    if index then
      s.cb(s.items[index], index)
    else
      s.cb(nil, nil)
    end
  end)
end

--- Dismissed: `cb(nil, nil)`.
function M.cancel()
  finish(nil)
end

--- The filter brought up to what is on the line. `TextChangedI` waits
--- for the typeahead to empty, so keys typed fast -- or a macro --
--- arrive at `<CR>` with the rows still filtered by an older line.
local function sync()
  local s = state
  if not s or not vim.api.nvim_buf_is_valid(M.buf) then
    return
  end
  local line = vim.api.nvim_buf_get_lines(M.buf, 0, 1, false)[1] or ""
  if line ~= s.query then
    s.query = line
    s.refilter()
  end
end

--- Answered with the selected row, if any matches.
function M.accept()
  sync()
  if state and state.shown[state.sel] then
    finish(state.shown[state.sel])
  end
end

local function draw()
  local s = state
  if not s or not vim.api.nvim_buf_is_valid(M.buf) then
    return
  end
  local g = s.groups
  local width, gutter = s.width, s.gutter
  local typing = vim.fn.mode():find("i") ~= nil

  -- Keep the selection on screen, scrolling by as little as it takes.
  if s.sel < s.top then
    s.top = s.sel
  elseif s.sel >= s.top + s.height then
    s.top = s.sel - s.height + 1
  end
  s.top = math.max(1, math.min(s.top, math.max(1, #s.shown - s.height + 1)))

  local rows = {}
  for r = 1, s.height do
    local at = s.top + r - 1
    local index = s.shown[at]
    local row
    if index then
      local label = (not typing and r <= 9) and (" %d "):format(r) or "   "
      local body = fit(s.drawn[index], width - gutter - 1)
      local spans = s.query ~= "" and s.find and s.find(plain(body)) or {}
      body = mark(body, spans or {}, g.match)
      row = { { label, g.number } }
      vim.list_extend(row, body)
      local used = vim.fn.strdisplaywidth(label .. plain(body))
      row[#row + 1] = { (" "):rep(math.max(width - used, 0)) }
      if at == s.sel then
        row = over(row, g.selected)
      end
      for _, chunk in ipairs(row) do
        chunk[2] = chunk[2] or g.text
      end
    elseif r == 1 then
      row = { { (" "):rep(gutter) .. (s.find and "no match" or "bad pattern"), g.hint } }
    else
      row = { { "" } }
    end
    rows[#rows + 1] = row
  end

  vim.api.nvim_buf_clear_namespace(M.buf, ns, 0, -1)
  vim.api.nvim_buf_set_extmark(M.buf, ns, 0, 0, {
    virt_text = { { s.regex and " / " or " › ", g.prompt } },
    virt_text_pos = "inline",
    right_gravity = false,
  })
  if s.query == "" then
    vim.api.nvim_buf_set_extmark(M.buf, ns, 0, 0, {
      virt_text = {
        { (s.regex and "regex " or "") .. (typing and "filter" or "/ to filter"), g.hint },
      },
      virt_text_win_col = 3,
    })
  end
  vim.api.nvim_buf_set_extmark(M.buf, ns, 0, 0, { virt_lines = rows })

  if M.win and vim.api.nvim_win_is_valid(M.win) then
    local footer = #s.shown < #s.items and (" %d/%d "):format(#s.shown, #s.items) or ""
    vim.api.nvim_win_set_config(M.win, { footer = footer, footer_pos = "right" })
  end
end

--- The rows matching `state.query`, in the order given: a list is in an
--- order for a reason, and a filter narrows it rather than reranks it.
local function refilter()
  local s = state
  local shown = {}
  s.find = s.query == "" and function()
    return {}
  end or matcher(s.query, s.regex)
  for i, p in ipairs(s.plain) do
    if s.find and s.find(p) then
      shown[#shown + 1] = i
    end
  end
  s.shown = shown
  s.sel, s.top = 1, 1
end

local function move(by)
  return function()
    sync()
    local s = state
    if s and #s.shown > 0 then
      s.sel = (s.sel - 1 + by) % #s.shown + 1
      draw()
    end
  end
end

--- Asks for one of `items`; `cb(item, index)` with the one chosen, or
--- `cb(nil, nil)` where it is dismissed: `q` or `<Esc>` out of the
--- filter, `<C-c>`, or the cursor leaving.
---
--- `opts.title`   -- the window's title: the question
--- `opts.format`  -- `f(item)` -> a string or segments `{ { text, group } }`
---                   (`tostring` unless given)
--- `opts.default` -- the index selected to start with (1)
--- `opts.typing`  -- open in the filter rather than on the rows: true
---                   for a list of more than ten unless given
--- `opts.hl`      -- `{ text, number, selected, match, prompt, hint }`
---                   over the `CommonMenu*` groups
function M.open(items, opts, cb)
  if state then
    M.cancel()
  end
  opts = opts or {}
  local format = opts.format or tostring
  local drawn, plains = {}, {}
  for i, item in ipairs(items) do
    drawn[i] = segments_of(format(item))
    plains[i] = plain(drawn[i])
  end

  local gutter = 3
  local title = opts.title and (" %s "):format(opts.title) or nil
  local width = NARROWEST
  for _, p in ipairs(plains) do
    width = math.max(width, gutter + vim.fn.strdisplaywidth(p) + 1)
  end
  if title then
    width = math.max(width, vim.fn.strdisplaywidth(title) + 2)
  end
  width = math.min(width, WIDEST, math.max(vim.o.columns - 4, NARROWEST))
  local height = math.max(1, math.min(#items, TALLEST, vim.o.lines - 6))

  state = {
    items = items,
    drawn = drawn,
    plain = plains,
    query = "",
    regex = false,
    width = width,
    gutter = gutter,
    height = height,
    cb = cb,
    back = pane.came_from(),
    groups = vim.tbl_extend("force", {
      text = "CommonMenuText",
      number = "CommonMenuNumber",
      selected = "CommonMenuSelected",
      match = "CommonMenuMatch",
      prompt = "CommonMenuPrompt",
      hint = "CommonMenuHint",
    }, opts.hl or {}),
  }
  state.refilter = refilter
  refilter()
  state.sel = math.max(1, math.min(opts.default or 1, math.max(#items, 1)))

  local buf = vim.api.nvim_create_buf(false, true)
  M.buf = buf
  vim.bo[buf].bufhidden = "wipe"
  M.win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height + 1,
    row = math.max(math.floor((vim.o.lines - height - 1) / 3), 1),
    col = math.max(math.floor((vim.o.columns - width) / 2), 0),
    style = "minimal",
    border = "rounded",
    title = title,
    title_pos = title and "center" or nil,
  })
  vim.wo[M.win].wrap = false
  vim.wo[M.win].winhighlight = "Normal:" .. state.groups.text
  prompt.quiet_engines(buf)

  local function map(modes, lhs, fn)
    vim.keymap.set(modes, lhs, fn, { buffer = buf, nowait = true, silent = true })
  end
  map({ "n", "i" }, "<CR>", M.accept)
  map({ "n", "i" }, "<C-c>", M.cancel)
  map("n", "<Esc>", M.cancel)
  map("n", "q", M.cancel)
  map("i", "<Esc>", function()
    vim.cmd("stopinsert")
  end)
  for _, lhs in ipairs({ "<C-n>", "<Down>", "<Tab>", "<C-j>" }) do
    map({ "n", "i" }, lhs, move(1))
  end
  for _, lhs in ipairs({ "<C-p>", "<Up>", "<S-Tab>", "<C-k>" }) do
    map({ "n", "i" }, lhs, move(-1))
  end
  map("n", "j", move(1))
  map("n", "k", move(-1))
  map("n", "gg", function()
    state.sel = 1
    draw()
  end)
  map("n", "G", function()
    state.sel = math.max(#state.shown, 1)
    draw()
  end)
  map({ "n", "i" }, "<M-r>", function()
    sync()
    state.regex = not state.regex
    refilter()
    draw()
  end)
  for _, lhs in ipairs({ "/", "i", "a" }) do
    map("n", lhs, function()
      vim.cmd("startinsert!")
    end)
  end
  for n = 1, 9 do
    map("n", tostring(n), function()
      -- Only a row on screen, where the digit is drawn beside it.
      local index = n <= state.height and state.shown[state.top + n - 1]
      if index then
        finish(index)
      end
    end)
  end

  vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
    buffer = buf,
    callback = function()
      if not state then
        return
      end
      sync()
      draw()
    end,
  })
  -- The digits are shown only where they answer: on the rows.
  vim.api.nvim_create_autocmd({ "InsertEnter", "InsertLeave" }, {
    buffer = buf,
    callback = function()
      vim.schedule(draw)
    end,
  })
  vim.api.nvim_create_autocmd({ "BufLeave", "WinLeave" }, {
    buffer = buf,
    once = true,
    callback = function()
      vim.schedule(function()
        if M.buf == buf then
          M.cancel()
        end
      end)
    end,
  })

  draw()
  local typing = opts.typing
  if typing == nil then
    typing = #items > TYPING_ABOVE
  end
  if typing then
    vim.cmd("startinsert")
  end
  return M.win, buf
end

return M
