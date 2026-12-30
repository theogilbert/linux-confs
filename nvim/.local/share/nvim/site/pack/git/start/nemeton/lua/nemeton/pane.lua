-- The conversations of the file you are reading, in a pane beside it.
--
-- What expanding means. A comment drawn under the line it is about is
-- where it belongs and pushes the code apart to say so: four threads in
-- a file is four blocks between you and the next function, a paragraph
-- is wrapped to whatever the window happens to be, and there is nowhere
-- in it to put a cursor -- so nothing in it can be acted on. Here the
-- code keeps its shape, the prose gets a width of its own, and the
-- thread you are reading is a thread you can answer where you are
-- sitting.
--
-- One conversation at a time: the pane is where a thread is *read*, and
-- a window holding every thread in the file is a window you have to
-- navigate before you can read anything. `]r` and `[r` are the
-- navigation -- they are already the walk through what a review is owed
-- -- and they are the only thing that changes what is in here. The
-- gutter still says which lines carry a thread: the pane is the
-- reading, the markers are the map.
--
-- Not the cursor. Reading a comment and reading the code it is about
-- are the same activity: you go to the line it names, then to the
-- function that line calls, then back through three files -- and half
-- of that is standing on lines other people have commented on too. A
-- pane that answered the cursor would spend that walk showing
-- everything except the thing being read. So it holds still, and the
-- comment stays on the screen while the code under it moves.
--
-- One pane, not one per window. It is a place to read, like the
-- quickfix window, and a screen with a pane against every split is a
-- screen with no code left on it.

local config = require("nemeton.config")
local edit = require("nemeton.edit")
local follow = require("nemeton.follow")
local marks = require("nemeton.marks")
local session = require("nemeton.session")
local syntax = require("nemeton.syntax")
local threads = require("nemeton.threads")
local who = require("nemeton.who")

local M = {}

M.win = nil
M.buf = nil
-- The window the code is in: what the pane is drawn from, and where the
-- cursor goes back to when it closes.
M.source = nil

-- What the pane is showing: the buffer the conversation is in, and the
-- line of `by_file` it is indexed under -- or, for a conversation on
-- the merge request itself, `thread`, the id of it. Not the threads
-- themselves: a refresh replaces every table in the session, and the
-- pane has to come back drawing what the forge now says about the
-- same place.
M.at = nil

-- Pane row (1-based) -> the thread drawn there, and the note of it, for
-- the keys that act on what is under the cursor. A line of code can
-- carry two conversations; the pane shows a place, and both of them are
-- here.
local rows = {}
local said = {}

-- The place the pane last drew, as `place_of` names it, so that a redraw
-- can tell a new conversation from the same one drawn again.
local drawn_at = nil

local function place_of(at)
  if not at then
    return nil
  end
  return at.thread and ("thread:" .. tostring(at.thread))
    or ("%s:%s"):format(tostring(at.buf), tostring(at.line))
end

--- Open, and still the pane: a window that is showing something else
--- now -- a file opened in it -- is somebody's window and not this.
local function valid()
  return M.win
    and vim.api.nvim_win_is_valid(M.win)
    and M.buf
    and vim.api.nvim_buf_is_valid(M.buf)
    and vim.api.nvim_win_get_buf(M.win) == M.buf
end

function M.is_open()
  return valid() and true or false
end

--- Puts the pane away and the mode with it: the pane is what expanded
--- means while it is on, and a session that still said "expanded"
--- after it had gone would close nothing on the next `<leader>mx` and
--- open it on the one after.
local function fold()
  M.close()
  if session.current and session.current.mode == "expanded" then
    session.current.mode = "signs"
    session.redraw_all()
  end
end

--- Out of the pane, into the window the code is being read in.
---
--- What has to happen before anything is shown from in here: the pane
--- is not a window to put code in, and `goto_thread` puts the file in
--- the window it is called from whenever it is not already on the
--- screen. The pane stays open behind the jump, which is the whole
--- difference between this and the floats -- it is a split, and the
--- conversation you jumped from is worth keeping up while you read what
--- it pointed at.
local function to_source()
  if M.source and vim.api.nvim_win_is_valid(M.source) then
    vim.api.nvim_set_current_win(M.source)
  end
end

--- Where the pane opens.
---
--- `expand_anchor` decides which window it is a split *of*. "window"
--- splits the one the code is in, so the pane arrives beside it and the
--- rest of the screen keeps the layout the reviewer built; "editor"
--- puts it against the edge of the whole editor, full height down the
--- right or full width along the bottom, which is where a reader of one
--- file at a time wants it and where the quickfix window already is.
--- "auto" is the first beside a file of the review and the second
--- anywhere else: a pane split off a file it says nothing about would
--- sit wedged in the middle of somebody's layout, beside the wrong
--- thing.
--- Never more than half the screen, whatever it is set to: sixty
--- columns is a comfortable width for prose and most of an eighty
--- column terminal, and a pane that leaves nineteen columns of code is
--- a pane opened once.
local function placement(source)
  local c = config.comments
  local edge = c.expand_anchor
  if edge == "auto" then
    edge = session.in_review(vim.api.nvim_win_get_buf(source)) and "window" or "editor"
  end
  edge = edge == "editor" and "editor" or "window"
  if c.expand == "right" then
    return { side = "right", size = c.pane_width or 60, edge = edge }
  end
  return { side = "below", size = c.pane_height or 15, edge = edge }
end

--- Where each thread's line has got to since the markers were drawn.
---
--- A review is a session in which you change the file you are reading,
--- and the gutter marker moves with the edit while the index still
--- keys on the line the thread was written against. What a suggestion
--- would replace is read at the line the marker is on now, because
--- that is the code the comment is now about.
local function moved(bufnr)
  return marks.rows(bufnr)
end

--- The thread the pane's cursor is in. A conversation is several lines
--- tall and the cursor lands anywhere in it, so the search walks
--- upwards -- the thread you are inside is the last one that started
--- above you.
local function thread_at()
  if not valid() then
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
--- what is under it. Nil on the blank between two threads and on the
--- code a thread was written against, where the thread is all there is
--- to go on.
local function note_at()
  if not valid() then
    return nil
  end
  return said[vim.api.nvim_win_get_cursor(M.win)[1]]
end

--- The line of `by_file` a row of `bufnr` carries a thread for, by
--- asking the extmarks rather than the index -- so an edit that moved
--- the marker moves the answer with it.
local function line_at(bufnr, row)
  local known = marks.line_of_mark[bufnr] or {}
  for _, mark in
    ipairs(vim.api.nvim_buf_get_extmarks(bufnr, marks.ns, { row - 1, 0 }, { row - 1, -1 }, {}))
  do
    if known[mark[1]] then
      return known[mark[1]]
    end
  end
  return nil
end

local function visible(list)
  return vim.tbl_filter(function(t)
    return config.comments.show_resolved or not t.resolved
  end, list or {})
end

--- ...and the same question asked of the whole of a conversation
--- rather than of the line it hangs from.
---
--- A comment written over a selection is about several lines and
--- anchored to the last of them, which is the only one carrying a
--- marker. Standing three lines up you are plainly inside that
--- conversation -- it is the one shaded under the cursor -- and a key
--- that says "this one" should mean it.
---
--- The anchor first, since a line carrying a marker is not ambiguous.
--- Then the nearest anchor at or below the cursor, because two
--- selections can overlap and the one whose last line is closest is
--- the one the cursor is most plainly inside.
local function covers(bufnr, row)
  local here = line_at(bufnr, row)
  if here then
    return here
  end
  local by_line = session.by_line(bufnr)
  if not by_line then
    return nil
  end
  local where = moved(bufnr)
  local best, at = nil, nil
  for line, list in pairs(by_line) do
    local span = 0
    for _, t in ipairs(visible(list)) do
      span = math.max(span, threads.span(t))
    end
    local anchor = where[line] or line
    if span > 0 and row >= anchor - span and row <= anchor then
      if not best or anchor < best then
        best, at = anchor, line
      end
    end
  end
  return at
end

--- A winbar out of `pieces` -- `{ text, highlight }`, in order --
--- with `%` in anything written by a person escaped, since a path can
--- carry one and a winbar reads it as a field.
local function bar(pieces)
  local out = {}
  for _, piece in ipairs(pieces) do
    if piece[1] ~= "" then
      table.insert(out, ("%%#%s#%s%%*"):format(piece[2], require("common.bar").escape(piece[1])))
    end
  end
  return table.concat(out)
end

local function measure(pieces)
  local w = 0
  for _, piece in ipairs(pieces) do
    w = w + vim.fn.strdisplaywidth(piece[1])
  end
  return w
end

--- The pane's own header: what is being read, and what can be done to
--- it.
---
--- The one line of this window that does not scroll, so it carries what
--- stays true while the conversation is read: the state, in the glyph
--- the gutter marks that line with and in the same colour; where it
--- sits; and how much of it there is -- how many answers, and whether
--- the line carries a second argument as well. The block below says all
--- of that too, a note at a time and a screen at a time; the head says
--- it at a glance and goes on saying it four screens down.
---
--- Fitted here rather than left to the winbar's own truncation, which
--- happens at `%<` and takes everything after it. What is dropped is
--- dropped in order: the help first -- a pane thirty columns wide is
--- one where the file name is worth more than a reminder that `g?`
--- exists -- then how much of it there is, and last the head of the
--- path, which goes as `…app.lua:3`, because the end of a path is the
--- half that says which file it is.
---
--- `place` is where it sits, as words: the file and line for a thread
--- on code, and what it is on instead for one that is on none.
--- Which way the walk goes, as a piece of a winbar.
local function walking()
  local key = config.keys.session.next or "walk"
  local stops = ("%s %s"):format(key, session.walks_resolved() and "all" or "open")
  if session.walks_started() then
    stops = stops .. " · mine"
  end
  if not session.walks_overall() then
    stops = stops .. " · code"
  end
  if session.walk_order() == "file" then
    stops = stops .. " · by file"
  end
  return { stops .. " ", "NemetonHint" }
end

--- What the walk stops at, ticked in a float: the conversations on the
--- merge request as a whole, and the settled ones. One float rather
--- than a key each, since each is one more key to learn for a choice
--- made once a pass.
local function choose_walk()
  require("nemeton.checklist").open({
    title = (config.keys.session.next or "the walk") .. " stops at",
    items = {
      { key = "overall", label = "conversations on the merge request" },
      { key = "resolved", label = "resolved conversations" },
      { key = "mine", label = "mine, resolved by someone else" },
      { key = "started", label = "only the ones I started" },
      { key = "owed", label = "what is waiting on me first" },
    },
    on = {
      overall = session.walks_overall() or nil,
      resolved = session.walks_resolved() or nil,
      mine = session.walks_mine_resolved() or nil,
      started = session.walks_started() or nil,
      owed = session.walk_order() == "owed" or nil,
    },
    on_change = function(on)
      session.set_walk({
        overall = on.overall,
        resolved = on.resolved,
        mine = on.mine or false,
        started = on.started or false,
        order = on.owed and "owed" or "file",
      })
    end,
  })
end

local function header(list, place, width)
  local first = list[1]
  local unsent = threads.unsent(first)
  local glyph, hl = config.comments.sign_open, "NemetonSignOpen"
  if unsent then
    glyph, hl = config.comments.sign_draft, "NemetonDraft"
  elseif first.resolved then
    glyph, hl = config.comments.sign_resolved, "NemetonResolved"
  end

  local notes = 0
  for _, t in ipairs(list) do
    notes = notes + #t.notes
  end
  local much = {}
  if #list > 1 then
    table.insert(much, ("%d threads"):format(#list))
  end
  if notes > #list then
    table.insert(much, ("+%d"):format(notes - #list))
  end

  local left = { { " " .. glyph .. " ", hl }, { place, "NemetonPath" } }
  if #much > 0 then
    table.insert(left, { "  " .. table.concat(much, " · "), "NemetonMeta" })
  end
  -- One key on the right, and it is the one that names the rest.
  --
  -- This used to be four of them -- `]m next · r reply · <CR> code · q
  -- close` -- said in full and then, for a pane too narrow, as the
  -- letters alone. Both were a reminder for the first afternoon and a
  -- column of the file name's room for ever after, and neither had room
  -- for the four keys that have since been added. `g?` is what vim
  -- already asks this with, and it costs seven columns.
  --
  -- ...and before it, which way the walk goes: whether `]r` stops at a
  -- settled conversation too. Said here because it is a mode, and a
  -- mode nothing on the screen admits to is a key that skips threads
  -- for no reason anybody can see. Kept longer than the help.
  local right = { walking() }
  local help = config.keys.pane.help
  if help and help ~= "" then
    vim.list_extend(right, { { help, "NemetonKey" }, { " help ", "NemetonHint" } })
  end
  while #right > 0 do
    if measure(left) + measure(right) + 2 <= width then
      return bar(left) .. "%=" .. bar(right)
    end
    right = #right > 1 and { right[1] } or {}
  end
  if #much > 0 and measure(left) > width then
    table.remove(left)
  end
  local over = measure(left) - width
  if over > 0 then
    -- The end of the path, with an ellipsis where the rest of it was.
    -- `…src/app.lua:3` cut at the front still names a file; cut at the
    -- back it names a directory.
    local room = vim.fn.strdisplaywidth(place) - over - 1
    local keep = place
    while room > 0 and vim.fn.strdisplaywidth(keep) > room do
      keep = vim.fn.strcharpart(keep, 1)
    end
    left[2][1] = room > 0 and ("…" .. keep) or ""
  end
  return bar(left)
end

--- Draws the conversation the pane is on, and marks in the gutter of
--- the code the lines it was written against.
function M.render()
  if not (valid() and M.buf and vim.api.nvim_buf_is_valid(M.buf) and session.current) then
    return
  end
  local at = M.at
  local bufnr = at and at.buf and vim.api.nvim_buf_is_valid(at.buf) and at.buf or nil
  local path = bufnr and session.relpath(bufnr) or nil
  local by_line = path and session.current.by_file[path] or nil
  local shown = visible(by_line and by_line[at.line])
  local overall = at and at.thread and session.overall(at.thread) or nil

  local chunks, map, notes, ground = {}, {}, {}, {}
  local head = bar({ { " nothing being read ", "NemetonMeta" } }) .. "%=" .. bar({ walking() })
  if overall then
    -- A conversation on the merge request as a whole: no line to quote
    -- and no gutter to mark, but the same window to read and answer it
    -- in -- which is the point. The comments window lists these, one
    -- line each, and closes to let the composer in; a reply written to
    -- a thread you cannot see is a reply to what you remember of it.
    marks.clear_current()
    head = header({ overall }, "on the merge request", vim.api.nvim_win_get_width(M.win))
    local drawn = threads.render(overall, {
      width = vim.api.nvim_win_get_width(M.win),
      wrap_code = config.comments.pane_wrap and true or false,
    })
    for _, line in ipairs(drawn) do
      table.insert(chunks, line)
      map[#chunks] = overall
      notes[#chunks] = line.note
      ground[#chunks] = overall.resolved and "settled" or "open"
    end
  elseif #shown > 0 then
    -- Where the line has got to since the markers were drawn, which is
    -- what the comment is now about.
    local row = moved(bufnr)[at.line] or math.min(at.line, vim.api.nvim_buf_line_count(bufnr))
    head = header(shown, ("%s:%d"):format(path, row), vim.api.nvim_win_get_width(M.win))
    local function replaced(above, below)
      return vim.api.nvim_buf_get_lines(bufnr, math.max(row - 1 - above, 0), row + below, false)
    end
    -- The colours of the language the file is in, for the code inside a
    -- suggestion. The buffer's own filetype rather than the thread's
    -- path: it is the same file, and the editor has already made up its
    -- mind about it -- modeline and all.
    --
    -- ...unless the line the thread sits on is inside a docstring or a
    -- comment, where what a suggestion replaces is prose. Cut out and
    -- parsed on its own it would come back as a keyword here and a
    -- function call there, which is a worse answer than leaving it the
    -- colour of the half of the diff it is.
    local lang = syntax.of_buf(bufnr)
    local paint = syntax.painter(lang)
    if paint and syntax.prose(bufnr, row - 1, lang) then
      paint = nil
    end
    -- The quotation is not cut out of anything: it is the file, and
    -- the file's own tree colours it -- inside a docstring as well,
    -- which is where the painter above has to give up.
    local paint_was = syntax.painter_of(bufnr, lang)
    -- Wrapped to the pane rather than to the window the code is in.
    -- Prose always: a sentence that runs off the right-hand edge of a
    -- sixty-column pane is a sentence read by scrolling, and nobody
    -- scrolls sideways to read English. `comments.pane_wrap` is the
    -- other half -- the fences, the ruled tables and the two halves of
    -- a suggestion, whose meaning is in their columns. Off, they come
    -- back as they were written and what runs past the edge is
    -- scrolled to.
    local width = vim.api.nvim_win_get_width(M.win)

    -- The code the comments are about, above the first word anybody
    -- said, whether or not it has moved since. Always drawn here,
    -- unlike in the floats: the pane is read beside the file rather
    -- than under the line, and the line is the one thing a reader in
    -- this window cannot see without looking away from it.
    --
    -- Once for the place rather than once per thread. Two
    -- conversations on one line are two conversations about one piece
    -- of code, and the second copy of it between them was the same
    -- lines read twice to find out they were the same. The widest of
    -- them says how far up it reaches -- the lines it is anchored to
    -- and the couple above them, which is what makes a quotation of
    -- one line a sentence rather than a fragment; `session.quoted`
    -- says which of them the file still has.
    local span, widest = 0, shown[1]
    for _, t in ipairs(shown) do
      if threads.span(t) > span then
        span, widest = threads.span(t), t
      end
    end
    local context = config.comments.context or 0
    local was =
      session.quoted(widest, vim.api.nvim_buf_get_lines(bufnr, 0, -1, false), context, row)
    for i, t in ipairs(shown) do
      -- A blank line between two conversations on one line of code, and
      -- nothing but a blank line: it is the one place the rail stops
      -- and the one place the ground does, which is what makes "a new
      -- argument" look different from "an answer to the one above".
      if i > 1 then
        table.insert(chunks, {})
      end
      local drawn = threads.render(t, {
        replaced = replaced,
        original = function(above, below)
          return session.original(t, above, below)
        end,
        width = width,
        edge = true,
        wrap_code = config.comments.pane_wrap and true or false,
        was = i == 1 and was or nil,
        paint = paint,
        paint_was = paint_was,
      })
      for _, line in ipairs(drawn) do
        table.insert(chunks, line)
        map[#chunks] = t
        notes[#chunks] = line.note
        ground[#chunks] = t.resolved and "settled" or "open"
      end
    end
    -- The lines this conversation was written against, in the gutter of
    -- the code. Reading a comment in a window beside the file is the
    -- one way of reading one where nothing on the code says which lines
    -- it is about -- the bubble marks the line it is anchored to, and a
    -- comment written over a selection is about the lines above that
    -- too.
    local first = shown[1]
    marks.current(
      bufnr,
      row - span,
      row,
      first.draft and "NemetonDraft" or (first.resolved and "NemetonResolved" or "NemetonSignOpen")
    )
  else
    marks.clear_current()
    local walk = config.keys.session.next
    chunks = {
      {
        {
          session.current.by_file
              and next(session.current.by_file)
              and (walk and ("no thread here — %s for the next one."):format(walk) or "no thread here.")
            or "nothing has been said on this merge request yet.",
          "NemetonMeta",
        },
      },
    }
  end

  -- The window never wraps: `threads.render` has already broken every
  -- line that should be broken, and a second opinion from the window
  -- would fold exactly the code `pane_wrap` off asked to keep whole --
  -- back at column zero, outside the rail.
  vim.wo[M.win].wrap = false

  local text, hls, refs = marks.shade_lines(chunks, 0, ground)
  local view = vim.api.nvim_win_call(M.win, vim.fn.winsaveview)
  rows, said = map, notes
  vim.bo[M.buf].modifiable = true
  vim.api.nvim_buf_set_lines(M.buf, 0, -1, false, text)
  vim.bo[M.buf].modifiable = false
  marks.paint(M.buf, hls)
  follow.set(M.buf, refs, to_source)
  -- Back to the top: this is one conversation, read from the first
  -- thing anybody said, and a pane still scrolled to where the last one
  -- ended is a pane that opens in the middle of a sentence. Not when it
  -- is the same conversation drawn again, though -- a reaction, a reply
  -- or a refresh redraws the place the reader is already reading, and
  -- throwing them back to its first line loses their place in it.
  local key = place_of(at)
  if key ~= nil and key == drawn_at then
    view.lnum = math.min(view.lnum, #text)
    view.topline = math.min(view.topline, #text)
    vim.api.nvim_win_call(M.win, function()
      vim.fn.winrestview(view)
    end)
  else
    vim.api.nvim_win_set_cursor(M.win, { 1, 0 })
  end
  drawn_at = key

  vim.wo[M.win].winbar = head
end

--- Puts the pane's cursor on the first line of `thread`, where the pane
--- is drawing it.
function M.focus(thread)
  if not valid() then
    return
  end
  for i = 1, vim.api.nvim_buf_line_count(M.buf) do
    if rows[i] == thread then
      vim.api.nvim_win_set_cursor(M.win, { i, 0 })
      return
    end
  end
end

--- Shows whatever the cursor in `win` is standing on, and says whether
--- that was a thread. It is not one most of the time -- a review is
--- read and answered from the code -- and then the pane is left showing
--- what it was showing.
---
--- `line` names the place outright rather than asking the cursor: two
--- markers pinned to one row -- threads past the end of a file that
--- has since got shorter -- are two stops of the walk on one row, and
--- the cursor alone can only ever name the first of them.
function M.show(win, line)
  if not (valid() and vim.api.nvim_win_is_valid(win)) then
    return false
  end
  local bufnr = vim.api.nvim_win_get_buf(win)
  line = line or covers(bufnr, vim.api.nvim_win_get_cursor(win)[1])
  if not line then
    return false
  end
  M.at = { buf = bufnr, line = line }
  M.render()
  return true
end

--- Switches the pane to the conversation the cursor is standing in,
--- and says whether it did.
---
--- False where there is nothing to switch to: the pane is shut, the
--- cursor is in the pane rather than in the code, the line it is on is
--- inside no conversation, or the conversation it is inside is the one
--- already being read. The key that opens the pane reads that last
--- answer as "you meant close it", which is what it used to mean
--- always -- and closing the pane to go and open it again on the
--- comment you were already standing on is two keypresses for
--- something you asked for once.
function M.switch()
  if not valid() then
    return false
  end
  local win = vim.api.nvim_get_current_win()
  if win == M.win then
    return false
  end
  local bufnr = vim.api.nvim_win_get_buf(win)
  if not session.relpath(bufnr) then
    return false
  end
  local line = covers(bufnr, vim.api.nvim_win_get_cursor(win)[1])
  if not line or (M.at and M.at.buf == bufnr and M.at.line == line) then
    return false
  end
  M.source = win
  M.at = { buf = bufnr, line = line }
  M.render()
  return true
end

--- Which window the code is being read in, which is the window the
--- walk is made in and the one the cursor goes back to. Followed; what
--- is *shown* is not.
---
--- The cursor moving changes nothing in here. Reading a comment and
--- reading the code it is about are the same activity: you go to the
--- line, then to the function it calls, then back -- and half of that
--- is standing on lines other people have also commented on. A pane
--- that answered the cursor would spend that walk showing everything
--- except the thing being read.
---
--- So the conversation changes when you say so, and `]r` and `[r` are
--- how you say so.
---
--- Nor the file changing, on its own. A jump to a definition in the
--- next file over and `<C-o>` back is the same walk one step longer,
--- and a pane that closed on it would close on half of what reading a
--- comment is.
function M.follow()
  if not valid() then
    return
  end
  local win = vim.api.nvim_get_current_win()
  if win == M.win then
    return
  end
  -- A window that is not a file of this merge request -- the quickfix
  -- list, a terminal, the composer -- is not where the walk happens
  -- either.
  if not session.relpath(vim.api.nvim_win_get_buf(win)) then
    return
  end
  M.source = win
end

--- What does close it is the *review* moving on to another file, and
--- that is not a thing this plugin can see: `]f` to the next changed
--- file and `]c` off the last hunk of this one belong to whatever is
--- showing the diff, and from in here they look exactly like the jump
--- to a definition above. So the plugin that walks the files says so
--- -- a `User` autocommand, named in `comments.file_walk` -- and this
--- listens. Neither has to know the other is installed: one fires an
--- event with no idea who is listening, and the other is handed a name.
---
--- Folded only when the file beside the pane really is another one: a
--- walk that lands on the file already being read has moved nothing.
--- A thread on the merge request itself is about no file and stays.
local function moved_on()
  if not (valid() and M.at and M.at.buf) then
    return
  end
  local win = M.source and vim.api.nvim_win_is_valid(M.source) and M.source
    or vim.api.nvim_get_current_win()
  local showing = vim.api.nvim_win_get_buf(win)
  if showing ~= M.at.buf and session.relpath(showing) then
    fold()
  end
end

function M.close()
  local win, buf, source = M.win, M.buf, M.source
  M.win, M.buf, M.source, M.at = nil, nil, nil, nil
  rows = {}
  marks.clear_current()
  pcall(vim.api.nvim_clear_autocmds, { group = "NemetonPane" })
  if win and vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) == buf then
    -- Back where the key was pressed. `nvim_win_close` hands the cursor
    -- to the first window of the layout, which on a split screen is not
    -- the one the pane was opened from.
    local here = vim.api.nvim_get_current_win() == win
    vim.api.nvim_win_close(win, true)
    if here and source and vim.api.nvim_win_is_valid(source) then
      pcall(vim.api.nvim_set_current_win, source)
    end
  end
end

--- The first conversation in `win`'s file at or after its cursor, and
--- the first in the file when the cursor is past the last of them.
local function next_in_file(win)
  local bufnr = vim.api.nvim_win_get_buf(win)
  local path = session.relpath(bufnr)
  local by_line = path and session.current and session.current.by_file[path]
  if not by_line then
    return nil
  end
  local lines = {}
  for line, list in pairs(by_line) do
    if #visible(list) > 0 then
      table.insert(lines, line)
    end
  end
  if #lines == 0 then
    return nil
  end
  table.sort(lines)
  local row = vim.api.nvim_win_get_cursor(win)[1]
  for _, line in ipairs(lines) do
    if line >= row then
      return { buf = bufnr, line = line }
    end
  end
  return { buf = bufnr, line = lines[1] }
end

--- Opens the pane, on `at` where one is given -- see `M.at` for the
--- shape -- and otherwise on whatever the cursor is standing in.
function M.open(at)
  if not session.current then
    return nil
  end
  M.close()

  -- The window the pane is a split of has to be one that can be split:
  -- the key is bound everywhere, and "everywhere" includes this
  -- plugin's own floats. Any ordinary window of this tab will do --
  -- what the pane shows is decided by the cursor, not by the split.
  local pane = require("common.pane")
  local source = pane.splittable(vim.api.nvim_get_current_win())
  drawn_at = nil
  M.buf = vim.api.nvim_create_buf(false, true)
  vim.bo[M.buf].bufhidden = "wipe"
  who.attach(M.buf)

  -- Split from the window the code is in, and the cursor left there:
  -- the pane is opened to be read beside the file, not to be typed in,
  -- and a key that takes the cursor out of the code is a key pressed
  -- once. Its size is fixed while the rest of the screen is split and
  -- closed around it: it is sized for prose, and prose resized by
  -- whatever happened to the window next door is prose at the wrong
  -- width. `wrap` is the render's, off every time -- the lines arrive
  -- already broken where they should break.
  M.win = pane.open(vim.tbl_extend("force", placement(source), {
    buf = M.buf,
    from = source,
    wo = { linebreak = true, cursorline = true },
  }))
  M.source = source

  local k = config.keys.pane
  local function on_thread(fn)
    return function()
      local thread = thread_at()
      if thread then
        fn(thread)
      end
    end
  end
  -- In the order they are worth reading, because this list is also the
  -- help: `g?` prints it.
  local bindings = {
    {
      k.code,
      function()
        session.goto_thread(thread_at(), to_source)
      end,
      "go to the code of this thread",
    },
    { k.reply, on_thread(edit.reply), "reply to the thread under the cursor" },
    -- The one verb here that is about the thread rather than about a
    -- comment in it: an argument is settled as a whole.
    { k.resolve, on_thread(edit.resolve), "resolve or reopen the thread" },
    -- ...or hand it on: the forge's "create issue to resolve thread".
    { k.issue, on_thread(edit.issue), "create a follow-up issue and resolve the thread" },
    -- The comment under the cursor, not one picked out of a list: this
    -- window draws the whole conversation, so the reader is already
    -- pointing at the one they mean, and a picker offered to somebody
    -- pointing at the answer is a question with the answer in it. The
    -- list is still there for the lines that belong to no note in
    -- particular -- the blank between two threads, the code one was
    -- written against.
    {
      k.edit,
      on_thread(function(thread)
        edit.thread(thread, nil, note_at())
      end),
      "edit the comment under the cursor",
    },
    {
      k.delete,
      on_thread(function(thread)
        edit.delete(thread, nil, note_at())
      end),
      "delete the comment under the cursor",
    },
    { k.follow, follow.here, "follow the link or reference under the cursor" },
    { k.who, who.show, "show details: reactions, exact time, commit or link target" },
    -- On the comment under the cursor, like the two above it: the
    -- whole conversation is drawn here, so the reader is already
    -- pointing at the one they mean.
    {
      k.react,
      on_thread(function(thread)
        edit.react(thread, nil, note_at())
      end),
      "react to the comment under the cursor",
    },
    -- ...and a link to it, where the forge's own "copy link" is three
    -- clicks into a page that is not being read. Buffer-local over the
    -- global key of the same name, which in here would look for a line
    -- of a file and find a pane.
    {
      k.link,
      on_thread(function(thread)
        follow.copy_note(thread, note_at())
      end),
      "copy a link to the comment under the cursor",
    },
  }
  -- The walk, from inside the pane. `]r` and `[r` are bound everywhere
  -- while a review is on, and out in the code they move the cursor,
  -- which is what brings the next conversation in here. In here there
  -- is no cursor to move: the jump is made in the window the pane was
  -- opened from -- which shows it, on the way -- and the reading stays
  -- where the reader is.
  for _, walk in ipairs({
    { config.keys.session.next, 1, "go to the next thread" },
    { config.keys.session.prev, -1, "go to the previous thread" },
  }) do
    table.insert(bindings, {
      walk[1],
      function()
        local from = M.source
        if not (from and vim.api.nvim_win_is_valid(from)) then
          return
        end
        vim.api.nvim_win_call(from, function()
          session.jump(walk[2])
        end)
      end,
      walk[3],
    })
  end
  vim.list_extend(bindings, {
    {
      k.filter,
      choose_walk,
      "choose which threads next and previous stop at",
    },
    {
      k.refresh,
      function()
        session.refresh()
      end,
      "refresh from GitLab",
    },
    -- Not `M.close`: the pane is what "expanded" means while it is on,
    -- so the key that puts it away is the key that folds the
    -- conversations back into the gutter.
    { k.quit, session.toggle_expanded, "close the thread pane" },
  })
  require("nemeton.detail").bind(M.buf, bindings, k.help, " the conversation ")

  local group = vim.api.nvim_create_augroup("NemetonPane", { clear = true })
  vim.api.nvim_create_autocmd({ "BufEnter", "WinEnter" }, {
    group = group,
    callback = M.follow,
  })
  local walk = config.comments.file_walk
  if walk and walk ~= "" then
    vim.api.nvim_create_autocmd("User", {
      group = group,
      pattern = walk,
      callback = moved_on,
    })
  end
  -- A file opened in it -- `<C-o>` back through the jumps, `gf` on a
  -- path in a comment, `:e` -- is a file somebody wants to read, and
  -- the pane is the one window that is not for that. It goes where the
  -- code is read, and the pane comes back on what it was showing: left
  -- where it landed, the window is the pane to everything in here and
  -- a file to whoever is looking at it, and the next <leader>mx draws
  -- into a buffer that went with the pane's.
  vim.api.nvim_create_autocmd("BufWinEnter", {
    group = group,
    callback = function(ev)
      local pane_win, showing = M.win, M.at
      if ev.buf == M.buf or vim.api.nvim_get_current_win() ~= pane_win then
        return
      end
      vim.schedule(function()
        if not (vim.api.nvim_win_is_valid(pane_win) and session.current) then
          return
        end
        local buf = vim.api.nvim_win_get_buf(pane_win)
        local cursor = vim.api.nvim_win_get_cursor(pane_win)
        local target = M.source
        if target and vim.api.nvim_win_is_valid(target) and target ~= pane_win then
          vim.api.nvim_win_set_buf(target, buf)
          pcall(vim.api.nvim_win_set_cursor, target, cursor)
          M.close()
          vim.api.nvim_win_close(pane_win, true)
        else
          -- Nowhere else to put it: the window is the file's now, and
          -- the pane is split off it afresh.
          M.win = nil
          M.close()
          target = pane_win
        end
        vim.api.nvim_set_current_win(target)
        M.open(showing)
      end)
    end,
  })
  -- Closed by hand -- `:q` in it. The mode follows the window: the
  -- conversations are not expanded any more, whatever the session last
  -- recorded.
  vim.api.nvim_create_autocmd("WinClosed", {
    group = group,
    pattern = tostring(M.win),
    callback = function()
      M.win = nil
      fold()
    end,
  })
  -- ...and the window the code is read in closing takes the pane with
  -- it: the pane is read beside the code, and left on its own it is a
  -- conversation about a file nobody has open. Whichever window that is
  -- *now* -- `follow` moves it -- so not a pattern fixed at the open,
  -- and only while it still holds a file of the merge request: `:new`
  -- enters its window on the file it was split from before it swaps
  -- in the empty one, and `follow` cannot tell that from a split of
  -- the code.
  -- After the close rather than in it, because a window closed from
  -- inside `WinClosed` aborts the command that closed the first one;
  -- and where the pane is then the only window left, `:q` was leaving
  -- the editor, and the pane is no reason to stay.
  vim.api.nvim_create_autocmd("WinClosed", {
    group = group,
    callback = function(ev)
      local closing = tonumber(ev.match)
      if closing ~= M.source or not session.relpath(vim.api.nvim_win_get_buf(closing)) then
        return
      end
      local pane_win = M.win
      vim.schedule(function()
        if not (valid() and M.win == pane_win) then
          return
        end
        local others = vim.tbl_filter(function(w)
          return w ~= pane_win and vim.api.nvim_win_get_config(w).relative == ""
        end, vim.api.nvim_list_wins())
        if #others == 0 then
          local quit, err = pcall(vim.cmd.quit)
          if not quit then
            vim.notify(tostring(err), vim.log.levels.ERROR)
          end
          return
        end
        fold()
      end)
    end,
  })

  -- What it opens on: what it was asked for, else the thread under the
  -- cursor, and otherwise the next one in this file. A pane that opens
  -- empty because the cursor happened to be on line 1 is a pane whose
  -- first keypress is `]r`, and that is a keypress the plugin can make
  -- for itself.
  if at then
    M.at = at
    M.render()
  elseif not M.show(source) then
    M.at = next_in_file(source)
    M.render()
  end
  return M.win
end

--- Reads `thread` in the pane, and puts the cursor there.
---
--- For a conversation that is on no line, which is the one kind the
--- code never shows: the comments window lists it, and this is what
--- its enter key does with one. The walk reaches it too, but leaves
--- the cursor in the code -- see `session.jump`. The pane
--- is opened if it is not, and the mode goes with it -- it is the same
--- pane, and the key that folds the conversations away folds this one
--- too.
---
--- Into the pane rather than back to the code, unlike everything else
--- that shows something in here: there is no code to go back to, and
--- the keys that answer the thread are on the pane.
function M.read(thread)
  local mr = session.current
  if not (mr and thread) then
    return
  end
  if thread.path and thread.line then
    session.goto_thread(thread)
    return
  end
  local at = { thread = thread.id }
  if valid() then
    M.at = at
    M.render()
  else
    mr.mode = "expanded"
    M.open(at)
    session.redraw_all()
  end
  if valid() then
    vim.api.nvim_set_current_win(M.win)
  end
end

--- Redraws it if it is open, and does nothing if it is not: this is
--- what a session refresh, a resize and a toggle all call.
function M.redraw()
  if valid() then
    M.render()
  end
end

return M
