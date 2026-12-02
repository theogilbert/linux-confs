-- One line asked for in a float, with the candidates in a menu that
-- comes up as it is typed -- or, with `multiline`, a few lines of prose.
--
-- Not `vim.ui.input`: that is a hook, and half of what replaces it draws
-- a pretty window and drops `completion` -- so a prompt that is nothing
-- but completion (a branch, a label, `HEAD~3`) would be a bare line for
-- exactly the input nobody types from memory. This is a one-line buffer
-- with the menu handed straight to the editor (`complete()`), and
-- everything else left to what typing in a buffer already does.
--
-- One prompt at a time: opening one dismisses the last. `M.win` and
-- `M.buf` are its window and buffer while it is up.

local pane = require("common.pane")
local hl = require("common.hl")
local bar = require("common.bar")

-- The docked prompt's colours: dim lines and hints around text in the
-- editor's own background, the way a terminal agent's input box looks.
hl.define({
  CommonPromptBorder = { link = "Comment" },
  CommonPromptHint = { link = "Comment" },
  CommonPromptMark = { link = "Comment" },
  CommonPromptPaste = { link = "Special" },
})

local M = {}

M.win = nil
M.buf = nil

-- What `completeopt` was before a prompt changed it globally (a Neovim
-- that cannot hold it per buffer), the way back to where the cursor
-- was, the answer's and the dismissal's callbacks, the menu, and
-- whether the cursor is away in a window opened over the prompt.
local held, back, answered, cancelled, menu = nil, nil, nil, nil, nil
local away = false
-- Whether the answer is every line of the buffer rather than the first.
local whole = false

local ns = vim.api.nvim_create_namespace("common_prompt")
local paste_ns = vim.api.nvim_create_namespace("common_prompt_paste")

-- What a pasted text collapses to (`opts.paste`): the prompt's options
-- for it, and what each placeholder in the box stands for.
local paste, pasted = nil, {}

--- Puts `completeopt` back, closes the window and hands the cursor back.
--- Safe twice: the second is the autocmd tidying after the key.
local function shut()
  -- Out of insert mode, unconditionally: `startinsert` is granted on the
  -- way back round the loop, so a prompt opened and answered in one
  -- tick is still about to be in insert mode out there.
  vim.cmd("stopinsert")
  if held ~= nil then
    vim.o.completeopt = held
    held = nil
  end
  local w, b = M.win, M.buf
  M.win, M.buf, menu = nil, nil, nil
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
end

--- Dismissed: nothing answered, `opts.on_cancel` called.
function M.cancel()
  answered = nil
  local undo = cancelled
  cancelled = nil
  shut()
  if undo then
    undo()
  end
end

--- Answered with what is on the line (every line, joined by newlines,
--- where it is `multiline`), trimmed, and what the box showed of it:
--- the same but for a paste's placeholders (`opts.paste`) -- after the window has
--- gone and on the next tick, since what a prompt is answered with is
--- often a window of its own, and one opened from inside a float that is
--- closing lands under it.
function M.accept()
  local text, shown = "", ""
  if M.buf and vim.api.nvim_buf_is_valid(M.buf) then
    local lines = vim.api.nvim_buf_get_lines(M.buf, 0, whole and -1 or 1, false)
    text = vim.trim(table.concat(lines, "\n"))
    shown = text
    -- Each placeholder still whole, as what it stands for.
    for _, p in ipairs(pasted) do
      local a, b = text:find(p.shown, 1, true)
      if a then
        text = text:sub(1, a - 1) .. p.text .. text:sub(b + 1)
      end
    end
  end
  pasted = {}
  local said = answered
  answered, cancelled = nil, nil
  shut()
  if said then
    vim.schedule(function()
      said(text, shown)
    end)
  end
end

-- A paste into the prompt, whole (`vim.paste` hands a long one over in
-- parts): in place where it is short, as a placeholder otherwise.
local streamed = nil
-- `lines` pasted over `range` (`{ row, col, end_row, end_col }`, 0-based,
-- end exclusive; the cursor, empty, for a paste not yet made): put
-- there as a placeholder where it is long. False where it is short and
-- left alone.
local function collapse(lines, range)
  lines = vim.deepcopy(lines)
  if #lines > 1 and lines[#lines] == "" then
    table.remove(lines)
  end
  local text = table.concat(lines, "\n")
  if #lines <= paste.lines and #text <= paste.bytes then
    return false
  end
  local n = #pasted + 1
  local shown, stands = ("[Pasted text #%d +%d lines]"):format(n, #lines), text
  if paste.file and #text > paste.file then
    vim.fn.mkdir(paste.dir, "p")
    local name = ("paste-%s-%d.txt"):format(os.date("%Y%m%d-%H%M%S"), n)
    local path = paste.dir .. "/" .. name
    if vim.fn.writefile(vim.split(text, "\n", { plain = true }), path) == 0 then
      shown = ("[Pasted into %s +%d lines]"):format(name, #lines)
      stands = ("[the pasted text, %d lines, is in the file %s]"):format(#lines, path)
    end
  end
  table.insert(pasted, { shown = shown, text = stands })
  local row, col, end_row, end_col = unpack(range)
  vim.api.nvim_buf_set_text(M.buf, row, col, end_row, end_col, { shown })
  vim.api.nvim_buf_set_extmark(M.buf, paste_ns, row, col, {
    end_col = col + #shown,
    hl_group = "CommonPromptPaste",
  })
  if M.win and vim.api.nvim_win_is_valid(M.win) then
    local insert = vim.api.nvim_get_mode().mode:find("^i") ~= nil
    vim.api.nvim_win_set_cursor(M.win, { row + 1, col + #shown - (insert and 0 or 1) })
  end
  return true
end

-- Where a paste not yet made goes: at the cursor, after it in normal
-- mode.
local function at_cursor()
  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  local line = vim.api.nvim_get_current_line()
  if not vim.api.nvim_get_mode().mode:find("^i") and line ~= "" then
    col = math.min(col + 1, #line)
  end
  return { row - 1, col, row - 1, col }
end

-- Any other way text comes in -- `p`, `"+p`, `<C-r>+`, `:put`, the
-- mouse, a terminal that pastes as typing -- seen in what it leaves:
-- the box against what it held after the last change, nvim saying so
-- only once the keys waiting are done, so what `<C-r>` types a key at a
-- time is one insertion. One that adds more than typing does is
-- collapsed.
local function watch(buf)
  local function text()
    return table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
  end
  local before = text()
  -- Byte offset `i` of `s` (0-based) as a 0-based row and column.
  local function pos(s, i)
    local row, last = 0, 0
    for nl in s:sub(1, i):gmatch("()\n") do
      row, last = row + 1, nl
    end
    return row, i - last
  end
  vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "TextChangedP" }, {
    buffer = buf,
    callback = function()
      if not paste or M.buf ~= buf then
        return
      end
      local now = text()
      local was = before
      before = now
      if #now <= #was then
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
      if #lines <= paste.lines and #added <= paste.bytes then
        return
      end
      local row, col = pos(now, from)
      local end_row, end_col = pos(now, to)
      if collapse(lines, { row, col, end_row, end_col }) then
        before = text()
      end
    end,
  })
end

-- Paste files older than `paste.keep` days, gone.
local function tidy()
  if not paste.keep or not vim.uv.fs_stat(paste.dir) then
    return
  end
  local before = os.time() - paste.keep * 86400
  for _, name in ipairs(vim.fn.readdir(paste.dir) or {}) do
    local path = paste.dir .. "/" .. name
    local stat = name:match("^paste%-.*%.txt$") and vim.uv.fs_stat(path)
    if stat and stat.mtime.sec < before then
      os.remove(path)
    end
  end
end

local plain_paste = vim.paste
vim.paste = function(lines, phase)
  if not (paste and M.buf and vim.api.nvim_get_current_buf() == M.buf) then
    return plain_paste(lines, phase)
  end
  -- A long paste comes in parts split anywhere, mid-line too: joined
  -- as they were.
  if phase == 1 or phase == 2 then
    streamed = (streamed or "") .. table.concat(lines, "\n")
    return true
  end
  local all = lines
  if phase == 3 then
    all = vim.split((streamed or "") .. table.concat(lines, "\n"), "\n", { plain = true })
  end
  streamed = nil
  if collapse(all, at_cursor()) then
    return true
  end
  return plain_paste(all, -1)
end

--- Puts the menu up again, for candidates that changed since it opened
--- -- a list that has just arrived. Not while something in it is
--- chosen: a list replaced under the cursor moves what was under it.
function M.refresh()
  if menu then
    menu(true)
  end
end

--- Runs `fn`, which opens a window over the prompt (a help float),
--- without the cursor going to it counting as the prompt left. That
--- window must hand the cursor back when it closes.
function M.over(fn)
  away = true
  fn()
end

-- How many of each kind `rank` shows before anything is typed, and how
-- many at most.
local PER_KIND, LIMIT = 15, 300

-- What sends a multi-line prompt and what breaks its line, unless the
-- caller says otherwise: `<CR>` sends, as everywhere else, and
-- `<C-j>` stands in for `<S-CR>` in a terminal that cannot tell the two
-- from `<CR>`.
local SUBMIT, NEWLINE = { "<CR>" }, { "<S-CR>", "<C-j>" }
-- How tall a multi-line prompt grows before it scrolls.
local HEIGHT = 10

--- `key` as a list of the keys it names: a string, a list, or
--- `false`/`""` for none.
local function keys_of(key, default)
  if key == nil then
    key = default
  end
  if type(key) == "string" then
    key = { key }
  end
  return vim.tbl_filter(function(k)
    return type(k) == "string" and k ~= ""
  end, key or {})
end

local function item_of(item)
  if type(item) == "string" then
    return { word = item }
  end
  return { word = item.word, menu = item.menu, kind = item.kind, abbr = item.abbr }
end

--- `items` for what has been typed, best first: the ones it starts,
--- then the ones that contain it (the half of `feature/the-thing`
--- anyone remembers is after the slash), then the ones whose `menu`
--- does (a commit is found by its subject). With nothing typed, a slice
--- of each `kind`, so three hundred branches do not hide nine tags.
function M.rank(items, base)
  local out = {}
  if base == "" then
    local seen = {}
    for _, item in ipairs(items) do
      local kind = item.kind or ""
      seen[kind] = (seen[kind] or 0) + 1
      if seen[kind] <= PER_KIND then
        table.insert(out, item)
      end
    end
    return vim.list_slice(out, 1, math.min(#out, LIMIT))
  end
  local lead, rest, said = {}, {}, {}
  local needle = base:lower()
  for _, item in ipairs(items) do
    local at = item.word:lower():find(needle, 1, true)
    if at == 1 then
      table.insert(lead, item)
    elseif at then
      table.insert(rest, item)
    elseif item.menu and item.menu:lower():find(needle, 1, true) then
      table.insert(said, item)
    end
  end
  vim.list_extend(lead, rest)
  vim.list_extend(lead, said)
  return vim.list_slice(lead, 1, math.min(#lead, LIMIT))
end

--- The completion engines that watch every buffer told `buf` is not
--- theirs, each in its own spelling: one attached over the menu maps
--- `<CR>` and `<Tab>` over the prompt's. `buf` must be the current
--- buffer, which is the one nvim-cmp configures.
function M.quiet_engines(buf)
  vim.b[buf].completion = false
  vim.b[buf].minicompletion_disable = true
  local cmp = package.loaded["cmp"]
  if cmp and cmp.setup and cmp.setup.buffer then
    pcall(cmp.setup.buffer, { enabled = false })
  end
end

--- Asks for one line; `cb(text)` with the answer, trimmed. Not called
--- where it is dismissed, which is not the same as answered with
--- nothing: `opts.on_cancel` is.
---
--- `opts.title`     -- the window's title, and the whole question
--- `opts.text`      -- what is on the line to start with
--- `opts.items`     -- the menu: a list (strings, or `{ word, menu,
---                     kind, abbr }`) ranked by `M.rank` against the
---                     whole line, or `f(line)` -> items and the column
---                     they replace from (1 if not given)
--- `opts.live`      -- the menu asked for again on every key, up or not,
---                     for `f(line)` items that filter themselves
--- `opts.menu`      -- false for no menu until something is typed
--- `opts.omnifunc`  -- set on the buffer, for `<C-x><C-o>`
--- `opts.on_change` -- `f(line)` on every change
--- `opts.paint`     -- `f(line)` -> `{ { from, to, group } }`, byte
---                     columns from 0: the line coloured as it is typed
--- `opts.on_cancel` -- `f()` where it is dismissed
--- `opts.keys`      -- `{ { lhs, fn } }` in normal mode
--- `opts.normal`    -- an insert-mode key that leaves insert mode
---                     without leaving the prompt
--- `opts.at`        -- `{ row, col, width }` on the editor; centred a
---                     third of the way down otherwise
--- `opts.multiline` -- several lines, wrapped, the window growing with
---                     them up to `opts.height` (10); answered with all
---                     of them joined by newlines
--- `opts.submit`    -- the insert-mode key, or list, that answers
---                     (`<CR>`); `<CR>` in normal mode always does
--- `opts.newline`   -- with `multiline`, the insert-mode key, or list,
---                     that breaks the line (`<S-CR>`, `<C-j>`); a key
---                     in both answers
--- `opts.paste`     -- with `multiline`, a long paste shown collapsed:
---                     `{ lines = 5, bytes = 800 }` past which it is
---                     `[Pasted text #1 +42 lines]`, the text itself in
---                     the answer; `file = 20000` bytes past which it is
---                     written to a file in `dir` instead,
---                     `[Pasted into paste-1.txt +900 lines]`, and the
---                     answer says where (`false` for never), and
---                     deleted `keep = 7` days later (false: kept).
---                     Any paste: the terminal's (over ssh too), `p`,
---                     `<C-r>`, the mouse. true for all of these as
---                     they are.
--- `opts.dock`      -- true (the current window) or a window: drawn
---                     across the bottom of it, ruled above and below,
---                     `>` before the text and the keys dimmed under
---                     it, growing upwards -- a terminal agent's input
---                     box rather than a float
--- `opts.winhighlight`, `opts.filetype`
function M.open(opts, cb)
  M.cancel()
  opts = opts or {}
  answered = cb
  cancelled = opts.on_cancel
  whole = opts.multiline or false
  pasted = {}
  paste = nil
  if whole and opts.paste then
    paste = vim.tbl_extend("force", {
      lines = 5,
      bytes = 800,
      file = 20000,
      keep = 7,
      dir = vim.fn.stdpath("cache") .. "/common/paste",
    }, type(opts.paste) == "table" and opts.paste or {})
    if paste.file then
      pcall(tidy)
    end
  end
  local submit = keys_of(opts.submit, SUBMIT)
  local newline = whole and keys_of(opts.newline, NEWLINE) or {}
  back = pane.came_from()

  local buf = vim.api.nvim_create_buf(false, true)
  M.buf = buf
  vim.bo[buf].bufhidden = "wipe"
  if opts.filetype then
    vim.bo[buf].filetype = opts.filetype
  end
  if opts.text and opts.text ~= "" then
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { opts.text })
  end
  if paste then
    watch(buf)
  end

  local dock = opts.dock == true and vim.api.nvim_get_current_win() or opts.dock
  if dock and not vim.api.nvim_win_is_valid(dock) then
    dock = nil
  end
  local title = (" %s "):format(opts.title or "")
  local width = math.max(vim.fn.strdisplaywidth(title) + 2, whole and 72 or 34)
  width = math.min(width, math.max(vim.o.columns - 4, 10))
  local at = opts.at or {}
  width = at.width or width
  local config = {
    relative = "editor",
    width = width,
    height = 1,
    row = at.row or math.max(math.floor(vim.o.lines / 3), 1),
    col = at.col or math.max(math.floor((vim.o.columns - width) / 2), 0),
    style = "minimal",
    border = "rounded",
    title = title,
    title_pos = "center",
  }
  local function docked(height)
    local tall = vim.api.nvim_win_get_height(dock)
    return {
      relative = "win",
      win = dock,
      width = vim.api.nvim_win_get_width(dock),
      height = height,
      row = math.max(tall - height - 2, 0),
      col = 0,
    }
  end
  if dock then
    config = vim.tbl_extend("force", docked(1), {
      style = "minimal",
      border = { "", "─", "", "", "", "─", "", "" },
      title = opts.title and { { " " .. opts.title .. " ", "CommonPromptHint" } } or nil,
      title_pos = "left",
    })
    local hints = {}
    if newline[1] then
      table.insert(hints, bar.pretty(newline[1]) .. " new line")
    end
    if submit[1] then
      table.insert(hints, bar.pretty(submit[1]) .. (whole and " send" or " answer"))
    end
    table.insert(hints, "esc cancel")
    config.footer = { { " " .. table.concat(hints, " · ") .. " ", "CommonPromptHint" } }
    config.footer_pos = "right"
  end
  -- The keys say themselves: which of `<CR>` and `<S-CR>` sends is not
  -- something anyone can guess in a box that takes several lines.
  if whole and submit[1] and not dock then
    local hint = newline[1] and ("%s new line · "):format(newline[1]) or ""
    config.footer = (" %s%s send "):format(hint, submit[1])
    config.footer_pos = "right"
  end
  M.win = vim.api.nvim_open_win(buf, true, config)
  vim.wo[M.win].wrap = whole
  if dock then
    vim.wo[M.win].winhighlight = "NormalFloat:Normal,FloatBorder:CommonPromptBorder"
    -- `>` in a sign column: on the first line only, and the lines under
    -- it, wrapped or not, start where the text does.
    vim.wo[M.win].signcolumn = "yes:1"
    vim.api.nvim_buf_set_extmark(buf, ns, 0, 0, {
      sign_text = ">",
      sign_hl_group = "CommonPromptMark",
      right_gravity = false,
    })
  end
  if whole then
    vim.wo[M.win].linebreak = true
    -- As tall as the text, wrapped lines counted, up to the height --
    -- docked, growing upwards from the bottom of its window.
    local room = dock and vim.api.nvim_win_get_height(dock) - 2 or vim.o.lines - config.row - 3
    local most = math.max(math.min(opts.height or HEIGHT, room), 1)
    local function fit()
      local win = M.win
      if not win or not vim.api.nvim_win_is_valid(win) then
        return
      end
      local text = vim.api.nvim_win_text_height(win, {}).all
      local tall = math.max(math.min(text, most), 1)
      if dock and vim.api.nvim_win_is_valid(dock) then
        vim.api.nvim_win_set_config(win, docked(tall))
      else
        vim.api.nvim_win_set_height(win, tall)
      end
      -- Grown to hold it all: from the top, not still scrolled the way
      -- a shorter window had to be to keep the cursor in view.
      if text <= most then
        vim.api.nvim_win_call(win, function()
          vim.fn.winrestview({ topline = 1 })
        end)
      end
    end
    fit()
    vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "TextChangedP" }, {
      buffer = buf,
      callback = fit,
    })
  end
  if opts.winhighlight then
    vim.wo[M.win].winhighlight = opts.winhighlight
  end

  local items = opts.items
  if type(items) == "table" then
    local list = vim.tbl_map(item_of, items)
    items = function(line)
      return M.rank(list, line), 1
    end
  end

  if opts.omnifunc then
    vim.bo[buf].omnifunc = opts.omnifunc
  end
  if items then
    M.quiet_engines(buf)
  end
  if opts.omnifunc or items then
    -- Per buffer where the editor can hold it there, globally (and put
    -- back) where it cannot. `noselect`: what is typed stays typed until
    -- a key says otherwise.
    local wanted = "menu,menuone,noselect"
    if not pcall(function()
      vim.bo[buf].completeopt = wanted
    end) then
      held = vim.o.completeopt
      vim.o.completeopt = wanted
    end
  end

  if items then
    -- `complete()`, not `<C-x><C-o>` fed: a key in the typeahead is read
    -- whenever the editor gets to it, perhaps after this window has gone.
    menu = function(again)
      if not M.win or vim.api.nvim_get_current_win() ~= M.win or not vim.fn.mode():find("i") then
        return
      end
      if vim.fn.pumvisible() == 1 then
        local chosen = (vim.fn.complete_info({ "selected" }) or {}).selected or -1
        if not again or chosen >= 0 then
          return
        end
      end
      local found, col = items(vim.api.nvim_get_current_line())
      found = found or {}
      -- Empty where it is live puts the last menu away: a menu of what
      -- no longer matches lies.
      if #found > 0 or (opts.live and vim.fn.pumvisible() == 1) then
        pcall(vim.fn.complete, col or 1, found)
      end
    end
    vim.api.nvim_create_autocmd(
      opts.live and { "TextChangedI", "TextChangedP" } or "TextChangedI",
      {
        buffer = buf,
        callback = function()
          if menu then
            menu(opts.live or false)
          end
        end,
      }
    )
    -- The whole list before a key is pressed: the answer to "like
    -- what?". On `InsertEnter`, since `complete()` is refused outside
    -- insert mode and `startinsert` is only granted later.
    if opts.menu ~= false then
      vim.api.nvim_create_autocmd("InsertEnter", {
        buffer = buf,
        once = true,
        callback = function()
          vim.schedule(function()
            if menu then
              menu(false)
            end
          end)
        end,
      })
    end
    vim.keymap.set("i", "<Tab>", function()
      if vim.fn.pumvisible() == 1 then
        return "<C-n>"
      end
      vim.schedule(M.refresh)
      return ""
    end, { buffer = buf, expr = true, nowait = true, silent = true })
    vim.keymap.set("i", "<S-Tab>", function()
      return vim.fn.pumvisible() == 1 and "<C-p>" or ""
    end, { buffer = buf, expr = true, nowait = true, silent = true })
  end

  if opts.paint then
    local function paint()
      if not vim.api.nvim_buf_is_valid(buf) then
        return
      end
      local line = vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] or ""
      vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
      for _, span in ipairs(opts.paint(line) or {}) do
        pcall(vim.api.nvim_buf_set_extmark, buf, ns, 0, span[1], {
          end_col = math.min(span[2], #line),
          hl_group = span[3],
        })
      end
    end
    paint()
    vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "TextChangedP" }, {
      buffer = buf,
      callback = paint,
    })
  end

  if opts.on_change then
    vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
      buffer = buf,
      callback = function()
        opts.on_change(vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] or "")
      end,
    })
  end

  local function map(modes, lhs, fn)
    vim.keymap.set(modes, lhs, fn, { buffer = buf, nowait = true, silent = true })
  end
  -- The line as it stands: a word chosen in the menu is on it already.
  -- Newline keys first, so a key named in both answers.
  for _, key in ipairs(newline) do
    if key ~= "<CR>" then
      vim.keymap.set("i", key, "<CR>", { buffer = buf, nowait = true, silent = true })
    end
  end
  map("n", "<CR>", M.accept)
  for _, key in ipairs(submit) do
    map("i", key, M.accept)
  end
  if opts.normal and opts.normal ~= "" then
    map("i", opts.normal, function()
      vim.cmd("stopinsert")
    end)
  end
  for _, b in ipairs(opts.keys or {}) do
    if b[1] and b[1] ~= "" then
      map("n", b[1], b[2])
    end
  end
  -- `<Esc>` is the prompt's, menu up or not: taking the menu down first
  -- is a key that seems to do nothing, the menu coming back on the text
  -- `<C-e>` puts back.
  map({ "i", "n" }, "<Esc>", M.cancel)
  map({ "i", "n" }, "<C-c>", M.cancel)
  map("n", "q", M.cancel)

  -- Left is dismissed -- unless for a window opened over it on purpose
  -- (`M.over`), which hands the cursor back.
  away = false
  vim.api.nvim_create_autocmd({ "BufLeave", "WinLeave" }, {
    buffer = buf,
    callback = function()
      if away then
        return
      end
      vim.schedule(function()
        if M.buf == buf then
          M.cancel()
        end
      end)
      return true
    end,
  })
  vim.api.nvim_create_autocmd("WinEnter", {
    buffer = buf,
    callback = function()
      away = false
    end,
  })

  vim.cmd(opts.text and opts.text ~= "" and "startinsert!" or "startinsert")
  return M.win, buf
end

return M
