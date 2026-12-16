-- Pure formatting. Builds the side pane's contents and the winbars above
-- the two halves of the diff; owns no windows and no buffers.
--
-- What is being compared lives in the pane rather than in a winbar
-- because a winbar is a statusline expression and is therefore exactly
-- one line, with nowhere for anything that does not fit to go. In the
-- pane it is real buffer text and wraps to the width it has.

local read = require("uatis.read")

local M = {}

--- Escapes text destined for a statusline/winbar expression. A bare `%`
--- in a commit subject or a filename is an item specifier there and will
--- corrupt everything after it (common.bar).
M.escape = require("common.bar").escape

M.wrap = require("common.text").wrap

--- The path a row is DRAWN under, which is not always the path it has.
---
--- A review scoped to a subtree draws every path relative to it: the
--- prefix is the same on every row and saying it once, in the header, is
--- what leaves the pane's width for the part that differs. The row keeps
--- its real repo-relative `path` for opening the file and matching a
--- buffer against it -- those are questions about the repository, and
--- the repository has not been scoped.
function M.shown(f)
  return f.shown or f.path
end

--- Truncates a path from the left, which keeps the basename -- the part
--- that identifies the file -- when a narrow pane cannot show all of it.
--- With no room at all, still `…`: a directory left off says so.
function M.truncate_path(path, width)
  return require("common.text").fit(path, math.max(width, 1), { keep = "end" })
end

--- The line that NAMES a commit -- sha, when, who -- joined with `·`
--- and fitted to `width` by dropping fields off the end rather than by
--- wrapping or truncating.
---
--- Wrapping it puts half an author's name on a row of its own, and in
--- the walk it can put half a SHA there, which is not a sha anyone can
--- read. Truncating it leaves `Fixture Auth…`, a name mangled rather
--- than a field missing. Dropped, the reader loses the least useful
--- field whole and everything still on the row still means what it
--- says -- and the fields are already in order of how much they
--- identify the commit.
local function names(parts, width)
  local kept = {}
  for _, part in ipairs(parts) do
    if part ~= nil and part ~= "" then
      table.insert(kept, part)
    end
  end
  while #kept > 1 and vim.fn.strdisplaywidth(table.concat(kept, " · ")) > width do
    table.remove(kept)
  end
  return table.concat(kept, " · ")
end

--- The commit a file is shown at, as rows of `{ text, hl }` chunks:
--- `datetime · subject`, then the body, `max` rows in all. No sha: the
--- winbar right above it already names the commit.
---
--- The blank row git puts between subject and body is dropped -- it
--- would spend one of so few rows saying nothing. Cut short, the last row
--- is `...`, so a message that goes on is never read as one that ended
--- mid-thought.
function M.commit_card(date, message, max)
  local text = vim.split(message or "", "\n", { plain = true })
  local rows = { {
    { (date ~= "" and date) and (date .. " · ") or "", "UatisMeta" },
    { text[1] or "", "UatisCardText" },
  } }
  local body = 2
  while text[body] and vim.trim(text[body]) == "" do
    body = body + 1
  end
  for i = body, #text do
    if #rows == max then
      rows[max] = { { "...", "UatisMeta" } }
      break
    end
    table.insert(rows, { { text[i], "UatisMeta" } })
  end
  return rows
end

--- A byte count as a person reads one.
---
--- Powers of two, and one decimal past the first unit: the question a
--- size answers here is "did this get bigger, and by roughly how much",
--- and `1.2 KB -> 1.5 KB` answers it where `1231 -> 1504` makes the
--- reader do the arithmetic.
function M.size(bytes)
  if bytes == nil then
    return "nothing"
  end
  local units = { "B", "KB", "MB", "GB" }
  local n, at = bytes, 1
  while n >= 1024 and at < #units do
    n, at = n / 1024, at + 1
  end
  if at == 1 then
    return string.format("%d B", bytes)
  end
  return string.format("%.1f %s", n, units[at])
end

local function stat_text(added, removed)
  return string.format("+%d -%d", added or 0, removed or 0)
end

--- The churn count as a winbar item: green for what came, red for what
--- went, in one item so nothing separates the two halves.
local function stat_item(added, removed)
  return {
    text = stat_text(added, removed),
    hl = "UatisMeta",
    raw = string.format("%%#UatisPlus#+%d%%*%%#UatisMeta# %%*%%#UatisMinus#-%d%%*",
      added or 0, removed or 0),
  }
end

--- Colours the two halves of a `+N -M` written at `col`. Offsets are
--- computed from the numbers rather than searched for, so a path that
--- happens to contain a `+` cannot pull the highlight onto itself.
local function stat_hl(b, line, col, added, removed)
  local plus = "+" .. tostring(added or 0)
  b:hl(line, col, col + #plus, "UatisStatAdd")
  b:hl(line, col + #plus + 1, col + #stat_text(added, removed), "UatisStatDel")
end

-- ------------------------------------------------------------------
-- Left pane
-- ------------------------------------------------------------------

-- A small builder so header and file rows can be appended with their
-- highlights without every call site tracking line numbers by hand.
local Buf = {}
Buf.__index = Buf

local function new_buf()
  return setmetatable({ lines = {}, hls = {} }, Buf)
end

function Buf:add(text, hl)
  table.insert(self.lines, text)
  if hl then
    table.insert(self.hls, { line = #self.lines - 1, col_start = 0, col_end = -1, hl = hl })
  end
  return #self.lines
end

function Buf:hl(line, col_start, col_end, hl)
  table.insert(self.hls, { line = line - 1, col_start = col_start, col_end = col_end, hl = hl })
end

--- Where on `line` the date `date` of commit `sha` was drawn, for the
--- list's hover to say the time to the second (`pane.peek_date`). Found
--- in the text rather than counted, since `names` drops fields off a
--- narrow row and the date may not be there at all.
function Buf:date(line, date, sha)
  local text = self.lines[line]
  if not (text and date and date ~= "" and sha) then
    return
  end
  local s = text:find(date, 1, true)
  if s then
    self.dates = self.dates or {}
    self.dates[line] = { col_start = s - 1, col_end = s - 1 + #date, sha = sha }
  end
end

--- Builds the entire left pane: the review header for the current mode,
--- then one row per changed file.
---
--- Returns { lines, hls, rows }, where `rows[buffer_line] = file_index`.
--- The caller maps cursor position to file through `rows` rather than
--- assuming a fixed header height, since the header's height depends on
--- how much of the commit subject fits.
--- The count on a conflicted file's row: how many blocks are left in
--- it, or `done` -- what the reader is here to bring to zero, in the
--- place a review's row keeps the churn.
local function left_text(left)
  return left > 0 and string.format("%d left", left) or "done"
end

--- Whether a row is finished with, which is what draws it receded: a
--- file every chunk of which is read, or -- in a conflict review -- one
--- with no block left in it.
local function finished(pane, f)
  if pane.conflicts then
    return (f.conflicts or 0) == 0
  end
  return read.is_read(pane, f)
end

--- The files as a tree, one row each, under whatever `b` holds already
--- and `lead` further in: rows[line] = file index, dirs[line] = path.
local function draw_tree(b, pane, inner, lead)
  local fold = require("uatis.config").list.fold
  -- What each directory is worth, summed over everything beneath it --
  -- drawn only where the directory is shut. Open, every one of those
  -- files is on screen carrying its own count one row below, and the
  -- total restates them; shut, it is the whole of what the row has to
  -- say and the reason you would open it again. Counted over every
  -- prefix rather than rolled up from the children, since a file
  -- already knows all of its own ancestors.
  local dir_stat = {}
  for _, f in ipairs(pane.files) do
    local done = finished(pane, f)
    for _, d in ipairs(M.dirs_of(M.shown(f))) do
      local t = dir_stat[d] or { added = 0, removed = 0, files = 0, read = 0, left = 0 }
      t.added = t.added + (f.added or 0)
      t.removed = t.removed + (f.removed or 0)
      t.left = t.left + (f.conflicts or 0)
      t.files = t.files + 1
      t.read = t.read + (done and 1 or 0)
      dir_stat[d] = t
    end
  end

  local rows, dirs = {}, {}

  -- Drawn from the fold exactly as the reader left it. Keeping the
  -- current file's directories open is `pane.reveal`'s job and is done
  -- on ARRIVAL: doing it again here, every render, quietly overrode the
  -- reader instead of backing them up -- folding the directory you are
  -- standing in did nothing at all, which in a repo whose files all live
  -- under one top-level directory is every fold that matters.
  for _, entry in ipairs(M.tree_rows(pane.files, pane.collapsed)) do
    local indent = string.rep("  ", entry.depth)
    if entry.kind == "dir" then
      -- A shut directory takes the shape of a file row -- marker, name,
      -- churn against the right edge -- because it is standing in for
      -- the rows underneath it and has to be read the same way they
      -- would be. An open one is just the name: its files are right
      -- there, each with its own count.
      local twisty = entry.collapsed and fold.closed or fold.open
      local head_prefix = " " .. lead .. indent .. twisty .. " "
      -- A directory whose every file is read is itself read. Shut, that
      -- is the whole of what the row has to say -- and it is what makes
      -- folding a finished directory away worth doing.
      local t_all = dir_stat[entry.path]
      local dir_read = t_all ~= nil and t_all.files > 0 and t_all.read == t_all.files
      local line
      if entry.collapsed then
        local t = dir_stat[entry.path] or { added = 0, removed = 0, left = 0 }
        local stat = pane.conflicts and left_text(t.left) or stat_text(t.added, t.removed)
        -- Measured in display cells: the twisty is multi-byte, and
        -- padding a row out by byte count leaves its churn column short.
        local avail = math.max(inner - vim.fn.strdisplaywidth(head_prefix) - #stat, 6)
        local shown = M.truncate_path(entry.name .. "/", avail)
        local head = head_prefix .. shown
          .. string.rep(" ", math.max(avail - vim.fn.strdisplaywidth(shown), 0)) .. " "
        line = b:add(head .. stat)
        b:hl(line, 0, #head, dir_read and "UatisRead" or "UatisDir")
        if pane.conflicts then
          b:hl(line, #head, -1, t.left > 0 and "UatisStatDel" or "UatisRead")
        else
          stat_hl(b, line, #head, t.added, t.removed)
        end
      else
        line = b:add(head_prefix .. entry.name .. "/", dir_read and "UatisRead" or "UatisDir")
      end
      dirs[line] = entry.path
    else
      local f = pane.files[entry.index]
      local stat = pane.conflicts and left_text(f.conflicts or 0)
        or (f.binary and "bin" or stat_text(f.added, f.removed))
      local head_prefix = " " .. lead .. indent .. f.status .. " "
      local avail = math.max(inner - #head_prefix - #stat, 6)
      local shown = M.truncate_path(entry.name, avail)
      local head = head_prefix .. shown .. string.rep(" ", math.max(avail - #shown, 0)) .. " "
      local line = b:add(head .. stat)
      rows[line] = entry.index
      if finished(pane, f) then
        -- Read: status letter and name in one colour. The letter is how
        -- a reader decides what to open next, and on a file they have
        -- read there is nothing left to decide.
        b:hl(line, 0, #head, "UatisRead")
      else
        b:hl(line, #lead + #indent + 1, #lead + #indent + 2,
          "UatisStatus" .. (f.status:match("^[AMDRU]") and f.status or "M"))
      end
      -- Per-file churn, coloured the same way as everywhere else, read
      -- or not: how much a file grew or shrank is a fact about the
      -- file, and a column of counts that went green whenever a row did
      -- would be a column the eye could no longer read down.
      if pane.conflicts then
        b:hl(line, #head, -1, (f.conflicts or 0) > 0 and "UatisStatDel" or "UatisRead")
      elseif not f.binary then
        stat_hl(b, line, #head, f.added, f.removed)
      end
      -- Last, so it wins the span it covers: where you are standing is
      -- not something a colour for what you have done may take away.
      if entry.index == pane.file_idx then
        b:hl(line, #head_prefix, #head_prefix + #shown, "UatisFileCur")
      end
    end
  end

  return rows, dirs
end

-- `text` cut to `width` display cells from the end, with `…` where it
-- was cut: a subject keeps its first words, which say what it did.
local clip = require("common.text").fit

--- The list of a history: what it is the history of, then one row per
--- commit, newest at the top -- the order every log is read in, and the
--- one that puts what happened here last where the eye lands first.
---
--- The commit on show opens under its own row: when and who, on one
--- greyed row as everywhere else, and for a directory the files it
--- touched in there, drawn as the list draws any files. A file's history
--- has one file to show and the window beside the list is showing it.
---
--- A row is sha and subject and nothing else. The date is the first
--- thing a narrow pane would have to drop, and it is one row away.
local function history_list(pane, width)
  local b = new_buf()
  local inner = math.max(width - 2, 10)
  local h = pane.history
  local fold = require("uatis.config").list.fold
  local function pad(text)
    return " " .. text
  end

  local what = h.path ~= "" and (h.path .. (h.dir and "/" or "")) or "the whole repository"
  for _, l in ipairs(M.wrap("history of " .. what, inner)) do
    b:add(pad(l), "UatisHeader")
  end
  if h.from then
    b:add(pad(h.from == h.to and ("line " .. h.from)
      or string.format("lines %d-%d", h.from, h.to)), "UatisHeader")
  end
  local n = #(pane.commits or {})
  local oldest = (pane.commits or {})[1]
  local since = b:add(pad(names({
    string.format("%d commit%s", n, n == 1 and "" or "s"),
    oldest and oldest.date and ("since " .. oldest.date) or nil,
  }, inner)), "UatisMeta")
  b:date(since, oldest and oldest.date, oldest and oldest.sha)
  for _, l in ipairs(M.wrap(pane.hint or "", inner)) do
    b:add(pad(l), "UatisHint")
  end
  b:add(string.rep("─", width), "UatisHint")

  local rows, dirs, commits = {}, {}, {}
  for i = n, 1, -1 do
    local c = pane.commits[i]
    local here = i == pane.commit_idx
    -- The date on the row, the sha under it once expanded: a history is
    -- read by WHEN, and a sha tells the reader nothing until they need
    -- to name the commit somewhere else.
    local head = " " .. (here and fold.open or fold.closed) .. " " .. (c.date or c.short) .. " "
    local subject = clip(c.subject or "", math.max(inner - vim.fn.strdisplaywidth(head), 4))
    local line = b:add(head .. subject)
    commits[line] = i
    b:date(line, c.date, c.sha)
    b:hl(line, 0, #head, "UatisMeta")
    if here then
      b:hl(line, #head, -1, "UatisFileCur")
      b:add(pad("    " .. names({ c.short, c.author }, inner - 4)), "UatisMeta")
      if h.dir then
        if #pane.files == 0 then
          b:add(pad("    (nothing here)"), "UatisMeta")
        end
        local r, d = draw_tree(b, pane, inner, "    ")
        rows, dirs = r, d
      end
    end
  end
  return { lines = b.lines, hls = b.hls, rows = rows, dirs = dirs, commits = commits,
    dates = b.dates or {} }
end

function M.build_list(pane, width)
  if pane.history then
    return history_list(pane, width)
  end
  local b = new_buf()
  local inner = math.max(width - 2, 10)

  local function pad(text)
    return " " .. text
  end

  -- Identity. Always first, always present: losing track of what is being
  -- compared is the failure this header exists to prevent.
  --
  -- A review that IS one commit says the sha and stops. `<sha>^ ←
  -- <sha>` is the same sha twice with a caret on one of them, and what
  -- the caret adds -- "against its parent" -- is the only thing
  -- `:UatisShow` ever means. The two-sided form earns its keep where
  -- there are two sides to lose track of: the working tree against a
  -- branch, or one commit of a walk against the one before it.
  --
  -- On a standalone commit it carries the date and the author with it.
  -- Sha, when, who -- that is one fact about a commit, and splitting it
  -- over three rows makes the reader assemble it. The message goes
  -- below, on its own, which is the thing they are actually here to
  -- read.
  --
  -- A conflict review has no two sides to name -- the sides are in the
  -- files -- so it says what it is and which branch is taking the merge.
  if pane.standalone and pane.commit then
    local line = b:add(pad(names({ pane.src, pane.commit.date, pane.commit.author }, inner)),
      "UatisMeta")
    b:date(line, pane.commit.date, pane.commit.sha)
  elseif pane.conflicts then
    for _, l in ipairs(M.wrap("conflicts on " .. pane.src, inner)) do
      b:add(pad(l), "UatisHeader")
    end
  else
    for _, l in ipairs(M.wrap(pane.target .. " ← " .. pane.src, inner)) do
      b:add(pad(l), "UatisHeader")
    end
  end

  -- ...and how much of the tree, where that is not all of it. Directly
  -- under the identity because it is part of it: every count below is
  -- counted over this and every path below is drawn relative to it, so a
  -- list that did not say so would be a list quietly describing a
  -- smaller branch than the one being reviewed.
  if pane.scope and pane.scope ~= "" then
    for _, l in ipairs(M.wrap(pane.scope .. "/", inner)) do
      b:add(pad(l), "UatisHeader")
    end
  end

  -- The commit on show, when the review is being read one at a time.
  -- Everything a reader needs to know where they are: which commit,
  -- whose, when, what it was for, and how far through the branch --
  -- `12/17` counting from the oldest, because that is the order the
  -- work happened in. The subject wraps; the line above it does not,
  -- since a sha broken across two rows is not a sha anyone can read.
  if pane.commit then
    local c = pane.commit
    -- `12/17` counts a commit against the walk it is one of, and a
    -- review that IS one commit has no walk to be counted against --
    -- nor any need to name the sha again, since the line above it is
    -- `<sha>^ ← <sha>` and says which commit this is twice already.
    if not pane.standalone then
      local line = b:add(pad(names({
        ("%d/%d"):format(pane.commit_idx, #pane.commits), c.short, c.date, c.author,
      }, inner)), "UatisMeta")
      b:date(line, c.date, c.sha)
    end
    -- The message, in the buffer's own colour and nothing else's.
    -- Everything above it -- sha, count, date, author -- is how you
    -- FIND a commit, and greying it is what leaves the message as the
    -- one thing on the header that reads as text. It goes last of the
    -- three, under what names it, because that is the order the reader
    -- arrives at it in.
    for _, l in ipairs(M.wrap(c.subject or "", inner)) do
      b:add(pad(l))
    end
  end

  local added, removed = pane.stat_added, pane.stat_removed
  local head = pad(string.format("%d file%s · ", #pane.files,
    #pane.files == 1 and "" or "s"))
  if pane.conflicts then
    local line = b:add(head .. string.format("%d left · %d resolved",
      pane.stat_conflicts or 0, pane.stat_resolved or 0))
    b:hl(line, 0, -1, "UatisMeta")
  else
    local line = b:add(head .. stat_text(added, removed))
    b:hl(line, 0, -1, "UatisMeta")
    stat_hl(b, line, #head, added, removed)
  end
  for _, l in ipairs(M.wrap(pane.hint or "", inner)) do
    b:add(pad(l), "UatisHint")
  end

  b:add(string.rep("─", width), "UatisHint")

  if #pane.files == 0 then
    b:add(pad(pane.conflicts and "(no conflicts)" or "(no changes)"), "UatisMeta")
  end
  local rows, dirs = draw_tree(b, pane, inner, "")
  return { lines = b.lines, hls = b.hls, rows = rows, dirs = dirs, dates = b.dates or {} }
end

--- How much of the review the reader has marked read, as a status line
--- for the window under the list.
---
--- Measured in delta LOC -- lines added AND lines removed, since a line
--- taken out is as much to read as one put in -- rather than in files: a
--- branch of twenty files whose third is a nine-hundred-line generated
--- blob is one where `3/20` says nothing true about how much is left.
--- The file count goes beside it anyway, because the list is a list OF
--- files and the two answer different questions.
---
--- What fills it is the marks and not the cursor. Where the reader
--- happens to be standing is already on the screen twice -- the row is
--- drawn as current and the cursor is on it -- and it is not progress:
--- arriving at the last file of a branch is not having read the branch,
--- and a bar that said so would be full before any of it was done. The
--- file count beside it is files read ENTIRELY, which is what the rows
--- draw green; the bar can be well along with that still at zero, and
--- that is a true thing to say about a review of large files.
---
--- A review with no delta at all -- a rename, a mode change, a binary --
--- has nothing to measure but its files, so it is measured on those.
function M.progress(pane, width)
  local n = #pane.files
  -- A history is not read through to an end: the commits are the past,
  -- visited in whatever order the question takes the reader.
  if n == 0 or pane.history then
    return ""
  end
  -- A conflict review is measured in blocks: what is settled over
  -- what there was, and files with nothing left in them.
  if pane.conflicts then
    local left, total, files = 0, 0, 0
    for _, f in ipairs(pane.files) do
      left = left + (f.conflicts or 0)
      total = total + math.max(f.total or 0, f.conflicts or 0)
      if (f.conflicts or 0) == 0 then
        files = files + 1
      end
    end
    return M.bar(width, total > 0 and (total - left) / total or files / n,
      ("%d/%d · %d%%"):format(files, n,
        math.floor((total > 0 and (total - left) / total or files / n) * 100 + 0.5)))
  end
  -- Counted chunk by chunk, since that is what a mark is on: a file of
  -- three chunks with two of them read is two-thirds of its delta
  -- behind the reader, whatever the row beside it says.
  -- A chunk set aside -- one the backend drawing the file reported
  -- nothing for -- is out of the total as well as out of the done:
  -- counted as read it would move the bar on the file being OPENED,
  -- and counted as unread it would hold the bar short of a review
  -- whose every row is green.
  local total, done, files = 0, 0, 0
  for _, f in ipairs(pane.files) do
    local all = true
    for _, c in ipairs(f.chunks or read.chunks(f)) do
      if not read.is_hidden(pane, f, c) then
        total = total + c.added + c.removed
        if read.chunk_read(pane, f, c) then
          done = done + c.added + c.removed
        else
          all = false
        end
      end
    end
    if all then
      files = files + 1
    end
  end
  local frac = total > 0 and done / total or files / n
  local text = ("%d/%d · %d%%"):format(files, n, math.floor(frac * 100 + 0.5))
  return M.bar(width, frac, text)
end

--- The bar itself, `frac` full, with `text` beside it.
function M.bar(width, frac, text)
  -- The bar takes what the numbers leave, and goes entirely rather than
  -- shrinking to a handful of cells: four blocks and three dots is not a
  -- proportion anyone can read off, and the numbers beside it are
  -- already saying the same thing exactly.
  local cells = width - vim.fn.strdisplaywidth(text) - 2
  if cells < 8 then
    return " %#UatisMeta#" .. M.escape(text)
  end
  local filled = math.floor(frac * cells + 0.5)
  -- Never quite empty and never quite full while there is review on
  -- either side of the mark. A bar that reads as done with a file still
  -- unread is the one thing it must not say -- and the rounding says it
  -- for any last file under half a cell of the total.
  if frac > 0 then
    filled = math.max(filled, 1)
  end
  if frac < 1 then
    filled = math.min(filled, cells - 1)
  end
  return table.concat({
    " %#UatisProgress#", string.rep("█", filled),
    "%#UatisHint#", string.rep("░", cells - filled),
    " %#UatisMeta#", M.escape(text),
  })
end

--- Flattens a changed-file list into directory and file rows.
---
--- A merge request's paths share most of their prefixes, so printing each
--- one in full spends the pane's width restating `lua/uatis/` on every
--- line and leaves nothing for the part that differs. Emitting each
--- directory once and indenting under it puts the width where the
--- information is.
---
--- Relies on the list already being in path order, which is how git
--- reports a diff -- so a directory's files are always contiguous and a
--- component only has to be compared against the previous row's.
---
--- `collapsed` is a set of directory paths, full and slash-separated,
--- whose contents are left out: the directory row itself is still
--- emitted -- a fold you cannot see is a file list that silently lost
--- rows -- and everything under it, nested directories included, is
--- skipped. Directory rows carry their `path` so the caller can name
--- them back, and whether they are shut.
function M.tree_rows(files, collapsed)
  collapsed = collapsed or {}
  local rows, prev = {}, {}
  -- The shut directory we are currently inside, if any. A path is under
  -- it while it still starts with it, which is a cheaper question than
  -- rebuilding the prefix set for every file.
  local hidden = nil
  for i, f in ipairs(files) do
    local path = M.shown(f)
    if hidden and path:sub(1, #hidden + 1) ~= hidden .. "/" then
      hidden = nil
    end
    if not hidden then
      local parts = vim.split(path, "/", { plain = true })
      local name = table.remove(parts)
      for d = 1, #parts do
        if prev[d] ~= parts[d] then
          local path = table.concat(parts, "/", 1, d)
          table.insert(rows, {
            kind = "dir", name = parts[d], depth = d - 1,
            path = path, collapsed = collapsed[path] or false,
          })
          for k = d, #prev do
            prev[k] = nil
          end
          prev[d] = parts[d]
          if collapsed[path] then
            hidden = path
            break
          end
        end
      end
      if not hidden then
        for k = #parts + 1, #prev do
          prev[k] = nil
        end
        table.insert(rows, { kind = "file", index = i, name = name, depth = #parts })
      end
    end
  end
  return rows
end

--- Every directory prefix of `path`, outermost first: `lua/uatis/x.lua`
--- gives `lua` and `lua/uatis`.
function M.dirs_of(path)
  local parts = vim.split(path, "/", { plain = true })
  table.remove(parts)
  local out = {}
  for d = 1, #parts do
    table.insert(out, table.concat(parts, "/", 1, d))
  end
  return out
end

-- ------------------------------------------------------------------
-- The diff view's winbar
-- ------------------------------------------------------------------

--- Renders the two halves into a winbar expression at a measured width.
---
--- `left` is a list of { text, hl } -- where you are. `hints` is a list of
--- strings -- what you can press, ordered least to most droppable.
---
--- Built to a measured width rather than left to `%<`, which truncates
--- mid-item and leaves stumps like `</[c chunk`. Hints are dropped whole,
--- lowest value first, so whatever is left is always readable; the
--- identity half is never dropped, because not knowing what you are
--- looking at is the failure this header exists to prevent.
local function compose(left, hints, width)
  local left_text = ""
  for i, item in ipairs(left) do
    left_text = left_text .. (i > 1 and " · " or "") .. item.text
  end

  local sep = " │ "
  while #hints > 0 do
    local candidate = table.concat(hints, "  ")
    if vim.fn.strdisplaywidth(" " .. left_text .. sep .. candidate) <= width then
      break
    end
    table.remove(hints)
  end

  local out = " "
  for i, item in ipairs(left) do
    if i > 1 then
      out = out .. "%#UatisHint# · %*"
    end
    -- `raw` is markup the caller built itself -- a churn count is two
    -- colours in one item, and splitting it in two would put a separator
    -- through the middle of `+12 -3`. `text` is still what it measures.
    out = out .. (item.raw or ("%#" .. item.hl .. "#" .. M.escape(item.text) .. "%*"))
  end
  if #hints > 0 then
    out = out .. "%#UatisHint#" .. sep .. M.escape(table.concat(hints, "  ")) .. "%*"
  end
  -- Last-resort guard: the identity half alone can still overflow a very
  -- narrow window, and a winbar that wraps would push the code down.
  return out .. "%<"
end


--- One line, two halves: where you are, and what you can press.
---
--- Built to a measured width rather than left to `%<`, which truncates
--- mid-item and leaves stumps like `</[c chunk`. Hints are dropped whole,
--- lowest value first, so whatever is left is always readable; the
--- identity half is never dropped, because not knowing what you are
--- looking at is the failure this header exists to prevent.
---
--- The identity half says which ref the buffer is being measured against
--- and whether what you are looking at is the file on disk or your
--- unsaved edits, because in this view -- unlike a review, where every
--- buffer is a fixed revision -- the new side moves under you as you type
--- and "am I seeing my own change?" is the first question you ask.
local function view_winbar_text(view, width)
  local left = {}
  local function add(text, hl)
    table.insert(left, { text = text, hl = hl })
  end

  add(view.relpath, "UatisHeader")
  if view.old_path and view.old_path ~= view.relpath then
    -- Coloured, not greyed with the counts and dates: the name the file
    -- had is a change the commit made, and the only one where a rename
    -- left the content alone -- greyed, a pure rename read as nothing.
    add("← " .. view.old_path, "UatisRenamed")
  end
  -- Which revision THIS window is showing, when there is another window
  -- showing a different one. In place there is only one window and the
  -- comparison is the thing worth naming; side by side, each window is a
  -- revision and has to say which, or the reader is left working it out
  -- from which half moved.
  if view.layout == "side" then
    add(view.at_commit and ("at " .. view.at_commit) or "working tree", "UatisMeta")
    if view.head then
      add(view.head, "UatisMeta")
    end
  else
    add("vs " .. view.ref, "UatisMeta")
  end
  -- Not your file: a copy of it as it was at a commit, which is what a
  -- review being read one commit at a time shows for every file the
  -- later commits have touched since. Said plainly, because everything
  -- else about this window looks exactly like the one you can type in.
  if view.at_commit and view.layout ~= "side" then
    add("at " .. view.at_commit, "UatisMeta")
  end
  -- A file of bytes says what it weighs, and nothing else.
  --
  -- Every other slot on this bar describes a comparison of TEXT: how
  -- many lines came and went, which backend read them, whether the
  -- parser managed. None of that is a fact about a PNG, and a diff of
  -- its bytes is marks drawn over noise -- true of the bytes, and not
  -- a thing any reader can act on. What they want to know is whether
  -- it got bigger.
  if view.binary then
    add("binary", "UatisMeta")
    add(M.size(view.binary.old) .. " → " .. M.size(view.binary.new), "UatisMeta")
    if vim.bo[view.bufnr].modified then
      add("modified", "UatisMeta")
    end
    return compose(left, {}, width)
  end
  table.insert(left, stat_item(view.added, view.removed))
  if vim.bo[view.bufnr].modified then
    add("modified", "UatisMeta")
  end
  if view.pending then
    -- Still running. A structural diff is a subprocess, and while it is
    -- out this window looks exactly like a file with nothing in it: no
    -- marks, no counts, a header naming a backend that has not answered
    -- yet. The one place the difference can be stated is the slot that
    -- otherwise says which backend drew what you are reading, so it
    -- says so here -- in the same words as the question the reader is
    -- asking, which is whether anything is coming.
    add("comparing…", "UatisMeta")
  elseif view.unavailable then
    -- The backend says `struct` and the answer came from `vim.diff`,
    -- which is worth a word: the reader asked for one thing and is
    -- looking at another.
    add("line · no difftastic", "UatisMeta")
  elseif view.backend ~= "line" and view.prose then
    -- difftastic answered, but with no tree: a file it has no parser for,
    -- or one that would not parse just now -- which is most files halfway
    -- through an edit. It compared words instead, so the marks are
    -- word-precise and nothing more. Worth saying, because the answer
    -- looks like a line diff and the reader would otherwise be left
    -- wondering what happened to the structural one.
    --
    -- And WHY, where it had a parser and put it down: `no parser` on a
    -- `.py` file reads as "difftastic cannot do Python", when the file
    -- was too changed for its graph limit, or would not parse just now
    -- -- each of which the reader can do something about.
    if view.fallback then
      add("structural · text fallback (" .. view.fallback .. ")", "UatisMeta")
    else
      add("structural · no parser", "UatisMeta")
    end
  elseif view.pieces then
    -- difftastic would not take the file whole and was asked about it
    -- in pieces (`regions.lua`). Said, since a function moved between
    -- two pieces reads as removed and added, which the whole would not
    -- have said.
    add(("structural · in %d pieces"):format(view.pieces), "UatisMeta")
  else
    add(view.backend == "line" and "line" or "structural", "UatisMeta")
  end
  if view.dropped and view.dropped > 0 then
    add(string.format("%d cosmetic hidden", view.dropped), "UatisMeta")
  end
  -- How much of this file is behind the reader, in the unit a mark is
  -- on: chunks, `read/all`. The list's own status line says it for the
  -- branch; this is the same question asked of the file under the
  -- cursor, which is the one the reader is deciding whether they are
  -- done with. Counted from the list, since the list is where the marks
  -- live -- and only from a list measuring the same thing as this
  -- window, or the chunks counted are not the chunks drawn.
  local chunks = M.read_chunks(view)
  if chunks then
    add(("%d/%d read"):format(chunks.done, chunks.total), "UatisMeta")
  end

  -- No key hints. They were here -- `]c/[c chunk  ]f/[f file  ...` --
  -- and were the wrong half of the bar: the identity is read on every
  -- glance, the keys once, and a row of them spent most of the width
  -- teaching what `g?` in the list already teaches on demand.
  return compose(left, {}, width)
end

--- The stops `]c` makes in `view`'s file that are behind the reader,
--- and how many there are: `{ done, total }`, or nil where no list
--- measures this file against this revision, or there is nothing to
--- step.
---
--- Counted in the view's hunks and not in git's chunks, though the
--- marks are on the chunks. The two are not the same unit: a lone
--- unchanged row between two changes is one node to difftastic and two
--- chunks to git, so a file with one stop in it read `0/2`, and one
--- press took it to `2/2`. The reader steps stops, so the count is of
--- stops -- see `read.stops_read` for what makes one read.
function M.read_chunks(view)
  local pane = require("uatis.pane")
  local read = require("uatis.read")
  local patch = require("uatis.patch")
  local tab = view.win and vim.api.nvim_win_is_valid(view.win)
    and vim.api.nvim_win_get_tabpage(view.win) or nil
  local p = pane.get(tab)
  if not p or p.root ~= view.root or p.rev ~= view.rev then
    return nil
  end
  local f = patch.find(p.files, view.relpath)
  if not f then
    return nil
  end
  -- The winbar is drawn at every key. Which stops there are and what
  -- each stands on is worked out again only for another render or a
  -- re-read list; the marks are looked up every time.
  local at = view.counted
  if not at or at.renders ~= view.renders or at.f ~= f or at.chunks ~= f.chunks
    or at.hunks ~= view.hunks or at.moves ~= view.moves then
    local stops = require("uatis.view").stops(view)
    at = { renders = view.renders, f = f, chunks = f.chunks, hunks = view.hunks,
      moves = view.moves, stops = stops, stands = read.stands(f, stops) }
    view.counted = at
  end
  return read.stops_read(p, f, at.stops, at.stands)
end

M.view_winbar_text = view_winbar_text

function M.view_winbar_expr()
  local win = tonumber(vim.g.statusline_winid)
  local buf = win and vim.api.nvim_win_is_valid(win)
    and vim.api.nvim_win_get_buf(win) or nil
  local view = buf and require("uatis.view").get(buf) or nil
  if not view then
    return ""
  end
  local width = (win and vim.api.nvim_win_is_valid(win))
    and vim.api.nvim_win_get_width(win) or vim.o.columns
  return view_winbar_text(view, width)
end

M.VIEW_WINBAR = "%!v:lua.require'uatis.ui'.view_winbar_expr()"

-- ------------------------------------------------------------------
-- A conflicted file
-- ------------------------------------------------------------------

--- Where the reader is in the file's conflicts, and how much of the
--- merge is left beyond it. Nothing about a comparison: there is none.
local function conflict_winbar_text(c, width)
  local left = {}
  local function add(text, hl)
    table.insert(left, { text = text, hl = hl })
  end
  local st = require("uatis.conflict").state(c)
  add(c.relpath, "UatisHeader")
  if st.conflicts == 0 then
    add("no conflicts left", "UatisMeta")
  else
    add(string.format("conflict %s/%d", st.conflict and tostring(st.conflict) or "–", st.conflicts),
      "UatisMeta")
  end
  local rest = require("uatis.pane").conflicts_left(c)
  if rest then
    add((rest:gsub("^, ", "")), "UatisMeta")
  end
  if vim.bo[c.bufnr].modified then
    add("modified", "UatisMeta")
  end
  return compose(left, {}, width)
end

M.conflict_winbar_text = conflict_winbar_text

function M.conflict_winbar_expr()
  local win = tonumber(vim.g.statusline_winid)
  local buf = win and vim.api.nvim_win_is_valid(win)
    and vim.api.nvim_win_get_buf(win) or nil
  local c = buf and require("uatis.conflict").get(buf) or nil
  if not c then
    return ""
  end
  local width = (win and vim.api.nvim_win_is_valid(win))
    and vim.api.nvim_win_get_width(win) or vim.o.columns
  return conflict_winbar_text(c, width)
end

M.CONFLICT_WINBAR = "%!v:lua.require'uatis.ui'.conflict_winbar_expr()"

-- ------------------------------------------------------------------
-- Two selections compared
-- ------------------------------------------------------------------

--- Which two regions, and the counts. No revision: none is involved.
local function region_winbar_text(r, width)
  local left = {}
  local function add(text, hl)
    table.insert(left, { text = text, hl = hl })
  end
  local region = require("uatis.region")
  local st = region.state(r)
  add(region.name_of(r.bufnr, r.first, r.last), "UatisHeader")
  add("← " .. st.a, "UatisHeader")
  if st.pending then
    add("comparing…", "UatisMeta")
  else
    add(string.format("+%d -%d", st.added, st.removed), "UatisMeta")
    if st.degraded then
      add("line · no difftastic", "UatisMeta")
    elseif st.backend ~= "line" and st.prose then
      add("structural · no parser", "UatisMeta")
    else
      add(st.backend == "line" and "line" or "structural", "UatisMeta")
    end
  end
  local quit = require("uatis.config").keys.region.quit
  return compose(left, quit and { quit .. " end" } or {}, width)
end

M.region_winbar_text = region_winbar_text

function M.region_winbar_expr()
  local win = tonumber(vim.g.statusline_winid)
  local buf = win and vim.api.nvim_win_is_valid(win)
    and vim.api.nvim_win_get_buf(win) or nil
  local r = buf and require("uatis.region").get(buf) or nil
  if not r then
    return ""
  end
  local width = (win and vim.api.nvim_win_is_valid(win))
    and vim.api.nvim_win_get_width(win) or vim.o.columns
  return region_winbar_text(r, width)
end

M.REGION_WINBAR = "%!v:lua.require'uatis.ui'.region_winbar_expr()"

-- ------------------------------------------------------------------
-- Old-revision window
-- ------------------------------------------------------------------

--- Names the revision rather than the comparison. This window holds one
--- file at one revision and nothing is being measured in it, so a `+N -M`
--- here would be describing the window next door.
local function old_winbar_text(view, width)
  local left = {}
  local function add(text, hl)
    table.insert(left, { text = text, hl = hl })
  end

  -- Region A beside a comparison of two selections: no revision, only
  -- where A was taken from.
  if view.region then
    add(view.a_name, "UatisHeader")
    add(string.format("%d removed", view.removed or 0), "UatisMeta")
    local keys = require("uatis.config").keys
    local hints = { keys.old.jump .. " jump to B" }
    if keys.region.quit then
      table.insert(hints, keys.region.quit .. " end")
    end
    return compose(left, hints, width)
  end
  add(view.old_path or view.relpath, "UatisHeader")
  -- Both halves of the identity: the name the reviewer asked for and the
  -- revision it resolved to. A branch moves, a tag is not a sha, and
  -- `HEAD~3` means something different by tomorrow -- naming only one of
  -- the two leaves the window ambiguous about exactly the thing it
  -- exists to pin down.
  add(view.ref, "UatisHeader")
  if view.rev then
    add(view.rev:sub(1, 7), "UatisMeta")
  end
  add(string.format("%d removed", view.removed or 0), "UatisMeta")

  local k = require("uatis.config").keys.old
  return compose(left, {
    k.jump .. " jump to now",
    k.quit .. " close",
  }, width)
end

M.old_winbar_text = old_winbar_text

function M.old_winbar_expr()
  local win = tonumber(vim.g.statusline_winid)
  local buf = win and vim.api.nvim_win_is_valid(win)
    and vim.api.nvim_win_get_buf(win) or nil
  local view = buf and require("uatis.oldside").view_for(buf) or nil
  if not view then
    return ""
  end
  local width = (win and vim.api.nvim_win_is_valid(win))
    and vim.api.nvim_win_get_width(win) or vim.o.columns
  return old_winbar_text(view, width)
end

M.OLD_WINBAR = "%!v:lua.require'uatis.ui'.old_winbar_expr()"

--- How long ago `epoch` was, in words: "3 days ago" (common.time).
function M.ago(epoch)
  return require("common.time").ago(epoch, { long = true })
end

--- How long ago `epoch` was in whole calendar days: `today`, `3d`, `2w`,
--- `2mo` -- a gutter column is paid for in its widest label. Days
--- counted between dates, not 86400s spans, so last night at 23:00 is
--- 1d ago at 08:00 this morning.
function M.days_ago(epoch)
  return require("common.time").ago(epoch, { days = true })
end

return M
