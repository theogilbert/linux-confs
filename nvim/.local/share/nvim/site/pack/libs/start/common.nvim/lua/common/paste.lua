-- A long paste shown collapsed where it is typed, `[Pasted text #1 +42
-- lines]`, the text itself kept for the answer: the prompt's (`prompt`
-- with `opts.paste`), and any buffer a plugin types prose into, over
-- the rows it is typed in.
--
-- Any paste counts: the terminal's (over ssh too, where it arrives as
-- `vim.paste`), `p`, `"+p`, `<C-r>+`, `:put`, the mouse, a terminal
-- that pastes as typing. Those that are not `vim.paste` are seen in
-- what they leave: the rows against what they held after the last
-- change.

local hl = require("common.hl")

hl.define({
  CommonPromptPaste = { link = "Special" },
})

local M = {}

local ns = vim.api.nvim_create_namespace("common_prompt_paste")

-- The buffers watched, by number: what `vim.paste` checks first.
local attached = {}

-- Paste files older than `keep` days, gone.
local function tidy(o)
  if not o.keep or not vim.uv.fs_stat(o.dir) then
    return
  end
  local before = os.time() - o.keep * 86400
  for _, name in ipairs(vim.fn.readdir(o.dir) or {}) do
    local path = o.dir .. "/" .. name
    local stat = name:match("^paste%-.*%.txt$") and vim.uv.fs_stat(path)
    if stat and stat.mtime.sec < before then
      os.remove(path)
    end
  end
end

-- Where a paste not yet made goes: at the cursor, after it in normal
-- mode.
local function at_cursor()
  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  local line = vim.api.nvim_get_current_line()
  if not vim.api.nvim_get_mode().mode:find("^i") and line ~= "" then
    -- After the whole character, which may be several bytes.
    local char = vim.fn.strcharpart(line:sub(col + 1), 0, 1)
    col = math.min(col + math.max(#char, 1), #line)
  end
  return { row - 1, col, row - 1, col }
end

--- Watches `buf` for long pastes, and collapses each into a
--- placeholder. Returns a handle: `expand(text)` is `text` with each
--- placeholder still in it as what it stands for, `under_cursor()` the
--- paste whose placeholder the cursor is on (for `show`), `detach()`
--- stops.
---
--- `opts.lines`, `opts.bytes` -- past either, a paste is collapsed (5,
---                              800)
--- `opts.file`  -- bytes past which it is written to a file in
---                 `opts.dir` instead, `[Pasted into paste-1.txt +900
---                 lines]`, and the answer says where (20000; false for
---                 never)
--- `opts.keep`  -- days such a file is kept (7; false for always)
--- `opts.dir`   -- where (stdpath("cache")/common/paste)
--- `opts.rows`  -- `f()` -> first, last: the 0-based rows typed in,
---                 nil where there are none any more; the whole buffer
---                 if not given
function M.attach(buf, opts)
  local o = vim.tbl_extend("force", {
    lines = 5,
    bytes = 800,
    file = 20000,
    keep = 7,
    dir = vim.fn.stdpath("cache") .. "/common/paste",
  }, opts or {})
  if o.file then
    pcall(tidy, o)
  end
  local function rows()
    if o.rows then
      return o.rows()
    end
    return 0, vim.api.nvim_buf_line_count(buf) - 1
  end

  local handle = { pasted = {} }
  local group = vim.api.nvim_create_augroup("common_paste_" .. buf, { clear = true })

  -- The rows' text, and the first of them.
  local function text()
    local a, b = rows()
    if not a then
      return nil, nil
    end
    return table.concat(vim.api.nvim_buf_get_lines(buf, a, b + 1, false), "\n"), a
  end
  local before = text()
  local put

  -- `lines` pasted over `range` (`{ row, col, end_row, end_col }`,
  -- 0-based, end exclusive; the cursor, empty, for a paste not yet
  -- made): put there as a placeholder where it is long. False where it
  -- is short and left alone.
  function handle.collapse(lines, range)
    lines = vim.deepcopy(lines)
    if #lines > 1 and lines[#lines] == "" then
      table.remove(lines)
    end
    local all = table.concat(lines, "\n")
    if #lines <= o.lines and #all <= o.bytes then
      return false
    end
    local n = #handle.pasted + 1
    local shown, stands = ("[Pasted text #%d +%d lines]"):format(n, #lines), all
    local file
    if o.file and #all > o.file then
      vim.fn.mkdir(o.dir, "p")
      local name = ("paste-%s-%d.txt"):format(os.date("%Y%m%d-%H%M%S"), n)
      local path = o.dir .. "/" .. name
      if vim.fn.writefile(vim.split(all, "\n", { plain = true }), path) == 0 then
        shown, file = ("[Pasted into %s +%d lines]"):format(name, #lines), path
        stands = ("[the pasted text, %d lines, is in the file %s]"):format(#lines, path)
      end
    end
    put({ shown = shown, text = stands, file = file }, range)
    return true
  end

  -- `p`, a paste as `pasted` keeps it, put over `range` as its
  -- placeholder.
  function put(p, range)
    table.insert(handle.pasted, p)
    local shown = p.shown
    local row, col, end_row, end_col = unpack(range)
    vim.api.nvim_buf_set_text(buf, row, col, end_row, end_col, { shown })
    vim.api.nvim_buf_set_extmark(buf, ns, row, col, {
      end_col = col + #shown,
      hl_group = "CommonPromptPaste",
    })
    local win = vim.fn.bufwinid(buf)
    if win ~= -1 and vim.api.nvim_get_current_buf() == buf then
      local insert = vim.api.nvim_get_mode().mode:find("^i") ~= nil
      vim.api.nvim_win_set_cursor(0, { row + 1, col + #shown - (insert and 0 or 1) })
    end
    before = text()
  end

  --- Something pasted that is not text -- an image, say -- put at the
  --- cursor as placeholder `shown`, which stands for `stands` in what
  --- `expand` gives; `extra` is kept with it (`file`, and anything the
  --- caller wants back from `pasted`).
  function handle.place(shown, stands, extra)
    local p = vim.tbl_extend("force", extra or {}, { shown = shown, text = stands })
    put(p, at_cursor())
    return p
  end

  -- Whether the cursor is in the rows typed in, for `vim.paste`.
  function handle.here()
    local a, b = rows()
    local row = vim.api.nvim_win_get_cursor(0)[1] - 1
    return a ~= nil and row >= a and row <= b
  end

  -- Byte offset `i` of `s` (0-based) as a 0-based row and column.
  local function pos(s, i)
    local row, last = 0, 0
    for nl in s:sub(1, i):gmatch("()\n") do
      row, last = row + 1, nl
    end
    return row, i - last
  end
  -- Any other way text comes in, seen once the keys waiting are done,
  -- so what `<C-r>` types a key at a time is one insertion. One that
  -- adds more than typing does is collapsed.
  vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "TextChangedP" }, {
    group = group,
    buffer = buf,
    callback = function()
      local now, first = text()
      local was = before
      before = now
      if not now or not was or #now <= #was then
        return
      end
      local from = 0
      local most = math.min(#was, #now)
      while from < most and was:byte(from + 1) == now:byte(from + 1) do
        from = from + 1
      end
      local tail = 0
      while tail < most - from and was:byte(#was - tail) == now:byte(#now - tail) do
        tail = tail + 1
      end
      local to = #now - tail
      -- Whole lines put come with a line break before or after them:
      -- left out, so the placeholder is a line of its own.
      if now:sub(to, to) == "\n" and to - from > 1 then
        to = to - 1
      end
      if now:sub(from + 1, from + 1) == "\n" and to - from > 1 then
        from = from + 1
      end
      local added = now:sub(from + 1, to)
      local lines = vim.split(added, "\n", { plain = true })
      if #lines <= o.lines and #added <= o.bytes then
        return
      end
      local row, col = pos(now, from)
      local end_row, end_col = pos(now, to)
      handle.collapse(lines, { first + row, col, first + end_row, end_col })
    end,
  })

  -- The placeholder `typed` ends with, where it is one.
  local function ending(typed)
    for _, p in ipairs(handle.pasted) do
      if typed:sub(-#p.shown) == p.shown then
        return p
      end
    end
  end

  -- `<BS>` just after a placeholder takes it out whole, as it went in;
  -- anywhere else it deletes a character as ever. As keys, so it is
  -- undone as typing is.
  vim.keymap.set("i", "<BS>", function()
    local col = vim.api.nvim_win_get_cursor(0)[2]
    local p = handle.here() and ending(vim.api.nvim_get_current_line():sub(1, col))
    return p and ("<BS>"):rep(vim.fn.strchars(p.shown)) or "<BS>"
  end, { buffer = buf, expr = true, nowait = true, desc = "delete, a pasted text whole" })

  -- `<C-w>` likewise, as the word before the cursor it is: with the
  -- blanks after it, as `<C-w>` takes them.
  vim.keymap.set("i", "<C-w>", function()
    local col = vim.api.nvim_win_get_cursor(0)[2]
    local typed = vim.api.nvim_get_current_line():sub(1, col)
    local blanks = typed:match("%s*$")
    local p = handle.here() and ending(typed:sub(1, #typed - #blanks))
    return p and ("<BS>"):rep(vim.fn.strchars(p.shown) + #blanks) or "<C-w>"
  end, { buffer = buf, expr = true, nowait = true, desc = "delete a word, a pasted text whole" })

  -- Each placeholder on the cursor's line: 0-based start, end
  -- exclusive, and its paste.
  local function spans(line)
    local out = {}
    for _, p in ipairs(handle.pasted) do
      local from = 1
      while true do
        local a, b = line:find(p.shown, from, true)
        if not a then
          break
        end
        table.insert(out, { a - 1, b, p })
        from = b + 1
      end
    end
    return out
  end

  -- Typing goes before or after a placeholder, never into it, which
  -- would leave it text like any other: in insert mode the cursor is
  -- never inside one. Moved to the end it is nearer, coming back to
  -- insert mode (from `<C-o>K`, say); past it, moving across one.
  local last = nil
  vim.api.nvim_create_autocmd({ "CursorMovedI", "ModeChanged" }, {
    group = group,
    callback = function(ev)
      if
        vim.api.nvim_get_current_buf() ~= buf
        or not vim.api.nvim_get_mode().mode:find("^i")
        or (ev.event == "CursorMovedI" and ev.buf ~= buf)
        or not handle.here()
      then
        return
      end
      local row, col = unpack(vim.api.nvim_win_get_cursor(0))
      for _, s in ipairs(spans(vim.api.nvim_get_current_line())) do
        if col > s[1] and col < s[2] then
          local moving = ev.event == "CursorMovedI" and last and last[1] == row
          if moving then
            col = last[2] >= s[2] and s[1] or s[2]
          else
            col = col - s[1] < s[2] - col and s[1] or s[2]
          end
          vim.api.nvim_win_set_cursor(0, { row, col })
          break
        end
      end
      last = { row, col }
    end,
  })

  -- The paste whose placeholder the cursor is on, or just after: where
  -- `<C-o>` leaves it from the end of one, in the rows typed in; nil
  -- where there is none.
  function handle.under_cursor()
    if vim.api.nvim_get_current_buf() ~= buf or not handle.here() then
      return nil
    end
    local col = vim.api.nvim_win_get_cursor(0)[2]
    local after = nil
    for _, s in ipairs(spans(vim.api.nvim_get_current_line())) do
      if col >= s[1] and col < s[2] then
        return s[3]
      end
      if col == s[2] then
        after = s[3]
      end
    end
    return after
  end

  function handle.expand(s)
    for _, p in ipairs(handle.pasted) do
      local a, b = s:find(p.shown, 1, true)
      if a then
        s = s:sub(1, a - 1) .. p.text .. s:sub(b + 1)
      end
    end
    return s
  end

  function handle.detach()
    if attached[buf] == handle then
      attached[buf] = nil
    end
    pcall(vim.api.nvim_del_augroup_by_id, group)
    if vim.api.nvim_buf_is_valid(buf) then
      pcall(vim.keymap.del, "i", "<BS>", { buffer = buf })
      pcall(vim.keymap.del, "i", "<C-w>", { buffer = buf })
      vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    end
  end

  attached[buf] = handle
  return handle
end

-- What `show` puts up: one at a time, whichever buffer it is for.
local hover = nil

--- Shows `p`, a paste as a handle keeps it (`{ shown, text, file }`),
--- in a hover under the cursor, on its placeholder: what was pasted,
--- or what is in the file it went to. Pressed again, goes into it.
--- True when it goes into it, which leaves the window.
---
--- Up while the cursor is on the placeholder or just after it, rather
--- than until it moves at all: `<C-o>` from insert mode moves it there
--- and back, leaving insert mode and coming back into it, around each
--- press. From there too it is put up once insert mode is back.
function M.show(p)
  hover = hover or require("common.hover").new()
  local going = hover:is_open()
    and hover.key == p.shown
    and vim.api.nvim_get_current_win() ~= hover.win
  local buf = vim.api.nvim_get_current_buf()
  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  local line = vim.api.nvim_get_current_line()
  local first, last = 0, #line
  local from = 1
  while true do
    local a, b = line:find(p.shown, from, true)
    if not a then
      break
    end
    if col + 1 >= a and col + 1 <= b + 1 then
      first, last = a - 1, b
      break
    end
    from = b + 1
  end
  local function put()
    if going then
      -- Typing in a float that cannot be typed in is no use.
      if hover:enter(p.shown) then
        vim.cmd("stopinsert")
      end
      return
    end
    -- A placed paste that is no text (an image) shows what it stands
    -- for, not its file read as lines.
    local file = not p.binary and (p.file or p.text:match("is in the file (.-)%]$"))
    local lines = file and vim.fn.filereadable(file) == 1 and vim.fn.readfile(file)
      or vim.split(p.text, "\n", { plain = true })
    local win = hover:open(lines, {
      key = p.shown,
      title = " " .. p.shown:sub(2, -2) .. " ",
      events = { "InsertCharPre", "BufLeave", "WinScrolled" },
    })
    vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
      buffer = buf,
      callback = function()
        if hover.win ~= win then
          return true
        end
        local r, c = unpack(vim.api.nvim_win_get_cursor(0))
        if r ~= row or c < first or c > last then
          hover:close()
          return true
        end
      end,
    })
  end
  if vim.api.nvim_get_mode().mode:find("^ni") then
    vim.schedule(put)
  else
    put()
  end
  return going
end

--- The handle `attach` gave for `buf`, while it is watched; nil
--- otherwise.
function M.handle(buf)
  return attached[(buf == nil or buf == 0) and vim.api.nvim_get_current_buf() or buf]
end

-- A paste into a buffer watched, whole: `vim.paste` hands a long one
-- over in parts, split anywhere, mid-line too, joined as they were.
local streamed = nil
local plain_paste = vim.paste
vim.paste = function(lines, phase)
  local handle = attached[vim.api.nvim_get_current_buf()]
  if not (handle and handle.here()) then
    return plain_paste(lines, phase)
  end
  if phase == 1 or phase == 2 then
    streamed = (streamed or "") .. table.concat(lines, "\n")
    return true
  end
  local all = lines
  if phase == 3 then
    all = vim.split((streamed or "") .. table.concat(lines, "\n"), "\n", { plain = true })
  end
  streamed = nil
  if handle.collapse(all, at_cursor()) then
    return true
  end
  return plain_paste(all, -1)
end

return M
