-- A question answered with one key, in a float.
--
-- Not `vim.ui.select`: a confirmation is a question, not a list. Behind
-- the hook it is two rows to move between and a key to accept, in
-- whatever picker the user has -- fzf for "Delete the query?" -- where
-- `y` or `n` would do. And not `vim.fn.confirm`, which asks on the
-- command line, the one place none of these plugins draw anything.
--
-- Each answer has a key, marked as `vim.fn.confirm` marks it ("&Yes");
-- the first answer is the one `<CR>` gives unless said otherwise, so
-- the harmless answer goes first. `<Esc>`, `<C-c>`, `q` and the cursor
-- leaving dismiss it, which is answered with nil.
--
-- One question at a time: asking one dismisses the last. `M.win` and
-- `M.buf` are its window and buffer while it is up.

local hl = require("common.hl")
local pane = require("common.pane")
local text = require("common.text")

local M = {}

M.win = nil
M.buf = nil

hl.define({
  CommonConfirmText = { link = "NormalFloat" },
  CommonConfirmKey = { link = "Special" },
  CommonConfirmChoice = { link = "Comment" },
  CommonConfirmSelected = { link = "PmenuSel" },
})

-- The question's colour, set once, and the answers', set again on
-- every move.
local ns = vim.api.nvim_create_namespace("common_confirm")
local ns_row = vim.api.nvim_create_namespace("common_confirm_row")

-- The callback while a question is up, and the way back to where the
-- cursor was.
local answered, back = nil, nil

-- Columns between two answers, and the widest the question is let be
-- before it wraps.
local GAP, WIDEST = 3, 60

--- `{ label, key, at }` out of "&Yes": the label without its marker,
--- the key lower-cased, and the byte the key is at in the label. With
--- no marker, the first letter not taken by an earlier answer.
local function parse(choices)
  local out, taken = {}, {}
  for _, choice in ipairs(choices) do
    local amp = choice:find("&", 1, true)
    local label, at = choice, nil
    if amp and amp < #choice then
      label = choice:sub(1, amp - 1) .. choice:sub(amp + 1)
      at = amp
    else
      for i = 1, #label do
        local c = label:sub(i, i):lower()
        if c:match("%w") and not taken[c] then
          at = i
          break
        end
      end
    end
    local key = at and label:sub(at, at):lower() or nil
    if key and taken[key] then
      key, at = nil, nil
    end
    if key then
      taken[key] = true
    end
    table.insert(out, { label = label, key = key, at = at })
  end
  return out
end

--- Closes the window and hands the cursor back; then `cb(index)` on the
--- next tick, since what a question is answered with is often a window
--- of its own, and one opened from a float that is closing lands under
--- it.
local function finish(index)
  local said = answered
  answered = nil
  local w, b = M.win, M.buf
  M.win, M.buf = nil, nil
  if w and vim.api.nvim_win_is_valid(w) then
    pcall(vim.api.nvim_win_close, w, true)
  end
  if b and vim.api.nvim_buf_is_valid(b) then
    pcall(vim.api.nvim_buf_delete, b, { force = true })
  end
  if back then
    back()
    back = nil
  end
  if said then
    vim.schedule(function()
      said(index)
    end)
  end
end

--- Dismissed: answered with nil.
function M.cancel()
  finish(nil)
end

--- Asks `question`; `cb(index)` with the answer's index in
--- `opts.choices`, or nil where it is dismissed.
---
--- `opts.choices` -- the answers, the key marked with `&`
---                   ({ "&No", "&Yes" } unless given)
--- `opts.default` -- the index `<CR>` answers to start with (1)
--- `opts.title`   -- the window's title: whose question it is
--- `opts.detail`  -- lines under the question, each a string or
---                   segments `{ { text, hl } }`: what it is about (a
---                   command, a path), coloured as it is elsewhere and
---                   cut at the edge rather than wrapped
--- `opts.hl`      -- `{ text, key, choice, selected }` over the
---                   `CommonConfirm*` groups
---
--- `h`/`l`, `<Tab>`/`<S-Tab>` and the arrows move which answer `<CR>`
--- gives.
function M.ask(question, cb, opts)
  if M.win then
    M.cancel()
  end
  opts = opts or {}
  local groups = vim.tbl_extend("force", {
    text = "CommonConfirmText",
    key = "CommonConfirmKey",
    choice = "CommonConfirmChoice",
    selected = "CommonConfirmSelected",
  }, opts.hl or {})
  local choices = parse(opts.choices or { "&No", "&Yes" })
  local selected = math.max(1, math.min(opts.default or 1, #choices))

  -- The answers in one row, each with a space either side so the
  -- selected one reads as a button: the byte span of each, for the
  -- colours and the cursor.
  local row, spans = "", {}
  for i, c in ipairs(choices) do
    if i > 1 then
      row = row .. (" "):rep(GAP)
    end
    local from = #row
    row = row .. " " .. c.label .. " "
    spans[i] = { from, #row }
  end

  local limit = math.min(WIDEST, math.max(vim.o.columns - 6, 10))
  local lines = text.wrap(question, math.max(limit, vim.fn.strdisplaywidth(row)))
  local width = vim.fn.strdisplaywidth(row)
  for _, l in ipairs(lines) do
    width = math.max(width, vim.fn.strdisplaywidth(l))
  end
  -- Each detail line as its segments, cut to fit.
  local details = {}
  for _, d in ipairs(opts.detail or {}) do
    local segs = type(d) == "table" and d or { { tostring(d) } }
    local plain = ""
    for _, s in ipairs(segs) do
      plain = plain .. s[1]
    end
    local shown = text.fit(plain, limit)
    width = math.max(width, vim.fn.strdisplaywidth(shown))
    table.insert(details, { text = shown, segs = segs })
  end
  local title = opts.title and (" %s "):format(opts.title) or nil
  if title then
    width = math.max(width, vim.fn.strdisplaywidth(title) + 2)
  end
  -- One cell of margin either side, so nothing is against the border,
  -- and the answers centred under the question.
  local pad = 1 + math.floor((width - vim.fn.strdisplaywidth(row)) / 2)
  local body = vim.tbl_map(function(l)
    return " " .. l
  end, lines)
  if #details > 0 then
    table.insert(body, "")
    for _, d in ipairs(details) do
      table.insert(body, " " .. d.text)
    end
  end
  vim.list_extend(body, { "", (" "):rep(pad) .. row })
  local last = #body - 1

  answered = cb
  back = pane.came_from()
  local buf = vim.api.nvim_create_buf(false, true)
  M.buf = buf
  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, body)
  vim.bo[buf].modifiable = false

  for l = 0, #lines - 1 do
    vim.api.nvim_buf_set_extmark(buf, ns, l, 0, {
      end_col = #body[l + 1],
      hl_group = groups.text,
    })
  end
  for i, d in ipairs(details) do
    local l, col = #lines + i, 1
    for _, s in ipairs(d.segs) do
      local to = math.min(col + #s[1], #body[l + 1])
      if s[2] and to > col then
        vim.api.nvim_buf_set_extmark(buf, ns, l, col, { end_col = to, hl_group = s[2] })
      end
      col = col + #s[1]
    end
  end

  local function paint()
    vim.api.nvim_buf_clear_namespace(buf, ns_row, 0, -1)
    for i, c in ipairs(choices) do
      local from, to = spans[i][1] + pad, spans[i][2] + pad
      vim.api.nvim_buf_set_extmark(buf, ns_row, last, from, {
        end_col = to,
        hl_group = i == selected and groups.selected or groups.choice,
      })
      if c.key then
        -- Over the answer's colour, and bold where it is selected: the
        -- key is what to press, so it is the one thing that stands out.
        local at = from + c.at
        vim.api.nvim_buf_set_extmark(buf, ns_row, last, at, {
          end_col = at + 1,
          hl_group = groups.key,
          priority = 4200,
        })
      end
    end
    if M.win and vim.api.nvim_win_is_valid(M.win) then
      vim.api.nvim_win_set_cursor(M.win, { last + 1, spans[selected][1] + pad + 1 })
    end
  end

  M.win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width + 2,
    height = #body,
    row = math.max(math.floor((vim.o.lines - #body) / 3), 1),
    col = math.max(math.floor((vim.o.columns - width - 2) / 2), 0),
    style = "minimal",
    border = "rounded",
    title = title,
    title_pos = title and "center" or nil,
  })
  vim.wo[M.win].wrap = false
  paint()

  local function map(lhs, fn)
    vim.keymap.set("n", lhs, fn, { buffer = buf, nowait = true, silent = true })
  end
  local function move(by)
    return function()
      selected = (selected - 1 + by) % #choices + 1
      paint()
    end
  end
  for _, lhs in ipairs({ "l", "<Right>", "<Tab>" }) do
    map(lhs, move(1))
  end
  for _, lhs in ipairs({ "h", "<Left>", "<S-Tab>" }) do
    map(lhs, move(-1))
  end
  map("<CR>", function()
    finish(selected)
  end)
  map("<Esc>", M.cancel)
  map("<C-c>", M.cancel)
  local own = {}
  for i, c in ipairs(choices) do
    if c.key then
      own[c.key] = true
      local answer = function()
        finish(i)
      end
      map(c.key, answer)
      if c.key:upper() ~= c.key then
        map(c.key:upper(), answer)
      end
    end
  end
  if not own.q then
    map("q", M.cancel)
  end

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
  return M.win, buf
end

return M
