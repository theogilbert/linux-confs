-- Every thread on the merge request, read as conversation.
--
-- The quickfix list answers "where do I have to go". This and the
-- comments window answer "what was actually said": every note of every
-- thread, in order -- here by file, with no keys for starting a new
-- one -- so a reviewer coming back to a merge request
-- can read the argument without their file windows being taken away
-- and replaced one jump at a time.
--
-- So: one window, every thread in it, threads on lines headed by the
-- line they are on, threads on the merge request headed as such -- and
-- the keys to answer any of them from where you are sitting. <CR> is
-- the way *into* the code, for the one thread that turns out to need
-- it.

local config = require("nemeton.config")
local edit = require("nemeton.edit")
local follow = require("nemeton.follow")
local marks = require("nemeton.marks")
local session = require("nemeton.session")
local syntax = require("nemeton.syntax")
local threads = require("nemeton.threads")
local win = require("nemeton.win")
local who = require("nemeton.who")

local M = {}

M.win = nil
M.buf = nil
-- Line number (1-based) -> the thread drawn on it, and the note of it,
-- for the keys that act on what is under the cursor.
local rows = {}
local said = {}

function M.close()
  if M.win and vim.api.nvim_win_is_valid(M.win) then
    vim.api.nvim_win_close(M.win, true)
  end
  M.win, M.buf, rows, said = nil, nil, {}, {}
end

--- Everything there is to read, in reading order: the threads on the
--- code by file and line, then the ones on the merge request as a
--- whole. Unsent comments of your own sit among them, where they will
--- be once they are sent.
local function everything(mr)
  local inline = vim.list_extend(vim.list_slice(mr.inline or {}), mr.drafts or {})
  table.sort(inline, function(a, b)
    if a.path ~= b.path then
      return (a.path or "") < (b.path or "")
    end
    return (a.line or 0) < (b.line or 0)
  end)
  return inline, vim.list_extend(vim.list_slice(mr.overview or {}), mr.draft_overview or {})
end

--- The drawing of one thread, as the every-thread window draws it:
--- every note in it, and the code it is about quoted above the first.
--- `width` is the window's own. What it reads of the files is read
--- once per file however many threads are drawn with it, so one of
--- these is made per redraw rather than per thread.
---
--- Shared with the comments window, which reads the same threads in
--- another order and with other keys, and would otherwise be a second
--- copy of how a thread read with no file open finds its code.
function M.reader(root, width)
  -- What a suggestion would replace, read out of the file it is about.
  --
  -- Out of the buffer where the file is open -- that is what is on the
  -- screen, and what the same thread expanded under the code shows --
  -- and off the disk otherwise, because this window is read with no
  -- file windows open at all, which is half of why it exists. Without
  -- it a suggestion here is the green half of a diff: what the code
  -- would become, and no sign of what it is now.
  local read = {}
  local function file_lines(path)
    -- Once per file, however many threads are on it, and `false` for a
    -- file that is not there to read -- a thread on something the
    -- branch has since deleted. One table per file, which is also what
    -- `session.quoted` and `syntax` know it by.
    if read[path] ~= nil then
      return read[path] or nil
    end
    local full = root .. "/" .. path
    for _, b in ipairs(vim.api.nvim_list_bufs()) do
      if vim.api.nvim_buf_is_loaded(b) and vim.api.nvim_buf_get_name(b) == full then
        read[path] = vim.api.nvim_buf_get_lines(b, 0, -1, false)
        return read[path]
      end
    end
    local ok, lines = pcall(vim.fn.readfile, full)
    read[path] = (ok and lines) or false
    return read[path] or nil
  end

  local function replaced_in(t)
    if not (t.path and t.line) then
      return nil
    end
    return function(above, below)
      local all = file_lines(t.path)
      if not all then
        return {}
      end
      return vim.list_slice(all, math.max(t.line - above, 1), t.line + below)
    end
  end

  --- The painter for a thread's suggestion, or nil where the code it is
  --- about is not code: a suggestion inside a docstring or a comment
  --- replaces prose, and prose cut out and parsed on its own comes back
  --- as a keyword here and a function call there.
  local function code_in(t)
    local lang = syntax.of_path(t.path)
    local paint = syntax.painter(lang)
    if not (paint and t.line) then
      return paint
    end
    local all = file_lines(t.path)
    if all and syntax.prose(all, t.line - 1, lang) then
      return nil
    end
    return paint
  end

  --- The painter for the code a thread is about, out of the file's
  --- own lines rather than out of the quotation alone -- a docstring
  --- quoted on its own parses as anything but one.
  local function quote_in(t)
    local all = t.path and file_lines(t.path)
    return all and syntax.painter_of(all, syntax.of_path(t.path)) or nil
  end

  local context = config.comments.context or 0

  return function(t, more)
    local replaced = replaced_in(t)
    return threads.render(
      t,
      vim.tbl_extend("force", {
        replaced = replaced,
        original = function(above, below)
          return session.original(t, above, below)
        end,
        width = width,
        edge = true,
        -- By the name of the file the thread is on, which in here is all
        -- there is to go on: this window is read with no file windows
        -- open, and a buffer whose filetype could be asked for may not
        -- exist. Nor is there one to ask whether the line is inside a
        -- docstring, so the file's own lines answer that -- the ones
        -- `replaced` is reading anyway.
        paint = code_in(t),
        paint_was = quote_in(t),
        -- Read out of the buffer where the file is open and off the disk
        -- where it is not, which is what `replaced` reads too: this
        -- window is read with no file windows open at all, and "the code
        -- has gone since" is exactly the thing you cannot see for
        -- yourself from in here.
        was = replaced and session.quoted(t, file_lines(t.path), context, t.line) or nil,
      }, more or {})
    )
  end
end

local function render()
  if not (M.buf and vim.api.nvim_buf_is_valid(M.buf) and session.current) then
    return
  end
  local inline, overall = everything(session.current)
  -- `ground` is which lines are a conversation and which are this
  -- window's own furniture -- a file name, a line number, the blank
  -- between two threads. The furniture stays on the window's
  -- background, so that what is on a ground is what somebody said.
  local chunks, map, notes, ground = {}, {}, {}, {}

  local function heading(text)
    if #chunks > 0 then
      table.insert(chunks, {})
    end
    table.insert(chunks, { { text, "NemetonAuthor" } })
  end

  -- This window is a real buffer with `wrap` on, so nothing here is
  -- lost at the right-hand edge -- but a wrapped line comes back at
  -- column zero, outside the rail, and a rail that only reaches half of
  -- its own thread has stopped being an edge. Wrapping it here keeps
  -- every line inside it.
  local width = vim.api.nvim_win_is_valid(M.win or -1) and vim.api.nvim_win_get_width(M.win)
    or math.min(math.floor(vim.o.columns * 0.7), 100)

  local draw = M.reader(session.current.root, width)
  local function thread(t)
    for _, line in ipairs(draw(t)) do
      table.insert(chunks, line)
      map[#chunks] = t
      notes[#chunks] = line.note
      ground[#chunks] = t.resolved and "settled" or "open"
    end
  end

  local seen = nil
  for _, t in ipairs(inline) do
    if t.path ~= seen then
      heading(t.path or "?")
      seen = t.path
    end
    table.insert(chunks, { { ("  line %d"):format(t.line or 0), "NemetonMeta" } })
    map[#chunks] = t
    thread(t)
  end
  if #overall > 0 then
    heading("on the merge request")
    for _, t in ipairs(overall) do
      thread(t)
      table.insert(chunks, {})
    end
  end
  if #chunks == 0 then
    chunks = { { { "nothing has been said on this merge request yet.", "NemetonMeta" } } }
  end

  local lines, hls, refs = marks.shade_lines(chunks, 0, ground)
  rows, said = map, notes
  vim.bo[M.buf].modifiable = true
  vim.api.nvim_buf_set_lines(M.buf, 0, -1, false, lines)
  require("nemeton.win").wrap(M.buf)
  vim.bo[M.buf].modifiable = false
  marks.paint(M.buf, hls)
  follow.set(M.buf, refs, M.close)
end

--- The thread the cursor is in. A conversation is several lines tall
--- and the cursor lands anywhere in it, so the search walks upwards --
--- the thread you are inside is the last one that started above you.
local function thread_at()
  if not (M.win and vim.api.nvim_win_is_valid(M.win)) then
    return nil
  end
  for i = vim.api.nvim_win_get_cursor(M.win)[1], 1, -1 do
    if rows[i] then
      return rows[i]
    end
  end
  return nil
end

--- ...and which note of it the cursor is standing on, where it is
--- standing on one. The head of a note counts as part of it: it is the
--- line a reader is most likely to be on when they decide to rewrite
--- what is under it.
local function note_at()
  if not (M.win and vim.api.nvim_win_is_valid(M.win)) then
    return nil
  end
  return said[vim.api.nvim_win_get_cursor(M.win)[1]]
end

--- Closes the window and does `fn`, which is how every key that opens
--- something else behaves: this is a float over the middle of the
--- editor and it is in the way of whatever comes next.
---
--- `fn` is handed the thread and the note the cursor was on, in that
--- order -- both read before the window goes, since afterwards there is
--- no cursor to read them from.
local function instead(fn)
  return function()
    local thread, note = thread_at(), note_at()
    if not thread then
      return
    end
    M.close()
    fn(thread, note)
  end
end

function M.open()
  if not session.current then
    session.notify("no merge request open — :Nemeton to pick one", vim.log.levels.WARN)
    return
  end
  M.close()

  local width = math.min(math.floor(vim.o.columns * 0.7), 100)
  local height = math.max(4, math.floor(vim.o.lines * 0.6))
  M.buf = vim.api.nvim_create_buf(false, true)
  vim.bo[M.buf].bufhidden = "wipe"
  who.attach(M.buf)
  local back = win.came_from()
  M.win = require("common.float").open(M.buf, {
    width = width,
    height = height,
    title = (" !%d · every thread "):format(session.current.iid),
  })
  -- The ground a conversation is drawn on is mixed out of `Normal`, and
  -- so is every band inside it -- the head of a note, the code it was
  -- written against, the two halves of a suggestion. Drawn on
  -- `NormalFloat` instead, all five are lifted off a background that is
  -- not the one they were measured against, and how far the box stands
  -- off the page becomes whatever the colourscheme happened to make the
  -- difference between the two. So these windows are the editor's own
  -- background, and `comments.ground` means what it says in here.
  vim.wo[M.win].winhighlight = "NormalFloat:Normal"
  require("nemeton.win").wrap(M.buf)
  vim.wo[M.win].linebreak = true
  vim.wo[M.win].cursorline = true

  local k = config.keys.conversation
  vim.wo[M.win].winbar = require("nemeton.detail").hint({
    { k.code, "code" },
    { k.reply, "reply" },
  }, k.help)

  local bindings = {
    -- What the word under the cursor points at -- a link, a commit, the
    -- person a comment is calling on. See `comments.follow`.
    { k.follow, follow.here, "follow the link or reference under the cursor" },
    { k.who, who.show, "show details: reactions, exact time, commit or link target" },
    -- `q` puts the cursor back where it was; the keys below that
    -- close this window are on their way somewhere and must not.
    {
      k.quit,
      function()
        M.close()
        back()
      end,
      "close the window",
    },
    -- Not `instead`: the window closes only once the thread turns out
    -- to have somewhere to go, and a thread on the merge request
    -- itself does not.
    {
      k.code,
      function()
        session.goto_thread(thread_at(), M.close)
      end,
      "go to the code of this thread",
    },
    { k.reply, instead(edit.reply), "reply to the thread under the cursor" },
    -- The comment under the cursor, not one picked out of a list: this
    -- window draws the whole conversation, so the reader is already
    -- pointing at the one they mean.
    {
      k.edit,
      instead(function(thread, note)
        edit.thread(thread, nil, note)
      end),
      "edit the comment under the cursor",
    },
    {
      k.delete,
      instead(function(thread, note)
        edit.delete(thread, nil, note)
      end),
      "delete the comment under the cursor",
    },
    { k.issue, instead(edit.issue), "create a follow-up issue and resolve the thread" },
    -- Not `instead`: nothing is opened, and the window stays up to
    -- copy the next one from.
    {
      k.link,
      function()
        follow.copy_note(thread_at(), note_at())
      end,
      "copy a link to the comment under the cursor",
    },
    {
      k.refresh,
      function()
        local done = require("nemeton.spin").busy(M.buf)
        session.refresh(function()
          done()
          render()
        end)
      end,
      "refresh from GitLab",
    },
  }
  require("nemeton.detail").bind(M.buf, bindings, k.help, " every thread ")

  render()
  return M.win
end

return M
