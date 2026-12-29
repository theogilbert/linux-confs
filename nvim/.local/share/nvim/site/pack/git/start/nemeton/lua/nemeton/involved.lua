-- The open merge requests you are in, across the whole forge, in a
-- float.
--
-- "In" four ways, which the forge keeps in four places: assigned to
-- you and asked of you as a reviewer are scopes of its merge request
-- list; a comment that named you is a to-do, pending or done; and one
-- you have commented on is only in your activity, as events that name
-- a project and a number and nothing else. So this is several calls,
-- drawn as each lands, and one row per merge request however many of
-- them found it.
--
-- Open ones, and closed ones once `f` asks for them: what was closed
-- on you may still want an answer, but it is a second look.
--
-- Like the to-do list it is yours and not a project's: it needs no
-- review open and no repository, and opens one of the repository you
-- are in here and anything else on the forge.

local activity = require("nemeton.activity")
local checklist = require("nemeton.checklist")
local config = require("nemeton.config")
local detail = require("nemeton.detail")
local follow = require("nemeton.follow")
local glab = require("nemeton.glab")
local marks = require("nemeton.marks")
local session = require("nemeton.session")
local spin = require("nemeton.spin")
local text = require("common.text")
local threads = require("nemeton.threads")
local win = require("nemeton.win")

local M = {}

M.win = nil
M.buf = nil
-- Every merge request found so far, by its forge-wide id: `{ mr =
-- <GitLab's object>, why = { [reason] = true } }`.
local found = {}
-- The entries drawn, in order. Each takes several lines of the buffer:
-- `first[i]` is the line entry `i` starts on, and `owner[line]` the
-- entry a line is of (all 1-based).
local rows = {}
local first, owner = {}, {}
-- What is shown: `{ [reason] = true, [state] = true }`, by name in
-- `M.REASONS` and `M.STATES`; nil is `M.SHOWN`. Back to that on every
-- opening, like any filter: the next look is a fresh one.
local filter = nil
-- What `i` narrowed the rows to, "" for nothing. Back to that on every
-- opening, like the filter.
local query = ""
-- Whether the closed ones have been asked for since the last load.
local asked_closed = false
-- How many calls have yet to land, and what the ones that failed said.
local pending, failed = 0, {}
-- `project_id!iid` -> when the forge last pointed you at it: the
-- newest to-do about it, or comment of yours on it.
local dates = {}
-- What the rows are in order of, by name in `M.SORTS`, and which way
-- round. Kept across opening and closing it, for the editor session.
local sort = { by = "moved", newest = true }
local where, here, back = nil, nil, nil
-- Where the rows in memory were found -- the repository, or the host
-- outside one -- once a load has landed whole, nil until then. Opening
-- the window again from the same place draws them and asks nothing:
-- the list is a dozen calls, and closing it to read the code and
-- coming back is not a question for the forge. `R` asks.
local loaded = nil
-- Forge-wide id -> what your part in it has come to, as
-- `glab.involved_facts` reads it; asked once a load, a batch at a time,
-- once the rows have stopped arriving. `me` is whose token answered.
local facts, asked_facts, me = {}, {}, nil
-- Forge-wide id -> how many comments you have written on it and not
-- sent, and the place (as `loaded`) those ids are of.
local unsent, unsent_at = {}, nil
-- How many merge requests one request asks about. See
-- `glab.involved_facts`.
local FACTS_BATCH = 12

-- The ways in, in the order they are said and `f` offers them: what
-- somebody is waiting on you for first, what was said to you, and what
-- you said last.
M.REASONS = {
  { name = "review", word = "review", hl = "NemetonKey" },
  { name = "assigned", word = "assigned", hl = "NemetonAuthor" },
  { name = "mentioned", word = "@you", hl = "NemetonMention" },
  { name = "commented", word = "commented", hl = "NemetonMeta" },
}

-- Where your part in each merge request has got to, in the order they
-- are worth acting on: an answer waiting for yours, a review whose
-- every question was settled and only wants the approval, one not yet
-- started, one where the ball is with somebody else, and one done.
M.STATUSES = {
  { name = "reply", word = "to reply", hl = "NemetonSignOpen" },
  { name = "approve", word = "to approve", hl = "NemetonKey" },
  { name = "review", word = "to review", hl = "NemetonThread" },
  { name = "reviewed", word = "reviewed", hl = "NemetonMeta" },
  { name = "approved", word = "approved", hl = "NemetonResolved" },
}
local STATUS_WIDTH = 10

--- Where `me`'s part in `mr` has got to, by name in `M.STATUSES`, out
--- of `f` (one entry of `glab.involved_facts`). `reviewed` is whether
--- the push in front of the forge is one you last reviewed here. Nil
--- where it is not known yet, and for one of your own: nobody reviews
--- what they wrote.
---
--- Approved by you is the end of it. Before that, a thread you are in
--- whose last word is somebody else's and that is still open is an
--- answer owed. Every resolvable thread of yours resolved is a review
--- that only wants the approval. Having said something -- the last
--- word yours -- or having read the latest push is reviewed: the ball
--- is with the author. Nothing at all is a review still to do.
function M.status(mr, f, me_, reviewed)
  if not (f and me_) then
    return nil
  end
  if type(mr.author) == "table" and mr.author.username == me_ then
    return nil
  end
  if vim.tbl_contains(f.approved_by or {}, me_) then
    return "approved"
  end
  local spoke, open_mine, settled_mine, answered = false, false, false, false
  for _, d in ipairs(f.discussions or {}) do
    local last_mine = nil
    for i, n in ipairs(d.notes or {}) do
      if n.author == me_ then
        last_mine = i
      end
    end
    if last_mine then
      spoke = true
      if d.resolvable and d.resolved then
        settled_mine = true
      else
        answered = answered or last_mine < #d.notes
        open_mine = open_mine or d.resolvable
      end
    end
  end
  if answered then
    return "reply"
  end
  if settled_mine and not open_mine then
    return "approve"
  end
  if spoke or reviewed then
    return "reviewed"
  end
  return "review"
end

local function status_of(name)
  for _, st in ipairs(M.STATUSES) do
    if st.name == name then
      return st
    end
  end
  return nil
end

-- The states a row can be in. Closed is kept, unlike merged: a merge
-- request closed on you is a question that may still want an answer
-- -- why, and whether it is coming back -- where a merged one has been
-- answered.
M.STATES = {
  { name = "opened", word = "open" },
  { name = "closed", word = "closed" },
}

-- What the window shows when it opens: every way in, and what is open.
-- The closed ones cost two calls more and are a second look, not the
-- first.
M.SHOWN = {
  review = true,
  assigned = true,
  mentioned = true,
  commented = true,
  opened = true,
}

-- What the rows can be in order of, in the order the sort float offers
-- them: when it last moved, which is what is worth reading first; when
-- you were last pointed at it -- asked to review it, assigned it,
-- named in a comment on it, or commenting on it yourself; and when it
-- was opened.
M.SORTS = {
  { name = "moved", word = "last moved" },
  { name = "you", word = "last pointed at you" },
  { name = "opened", word = "opened" },
}

-- The to-dos that are a comment naming you.
local MENTIONS = { mentioned = true, directly_addressed = true }

-- Pages of your comments read, at a hundred each: the most recent five
-- hundred. Somebody who has written more than that since commenting on
-- a merge request that is still open has stopped waiting on it.
local COMMENT_PAGES = 5

--- Adds `mrs` (GitLab merge request objects) under `reason` to `into`,
--- keyed by id, and gives `into` back. Only what is open or closed:
--- a to-do keeps naming a merge request that has since merged.
function M.add(into, mrs, reason)
  for _, mr in ipairs(mrs or {}) do
    if type(mr) == "table" and mr.id and (mr.state == "opened" or mr.state == "closed") then
      local e = into[mr.id] or { mr = mr, why = {} }
      e.why[reason] = true
      into[mr.id] = e
    end
  end
  return into
end

--- The merge requests the to-dos `todos` say named you.
function M.mentioned(todos)
  local out = {}
  for _, t in ipairs(todos or {}) do
    if MENTIONS[t.action_name] and t.target_type == "MergeRequest" then
      -- With the to-do's project where the target came without its
      -- own, which is what it is found by again.
      local mr = t.target
      if type(mr) == "table" and not mr.project_id and t.project then
        mr = vim.tbl_extend("force", mr, { project_id = t.project.id })
      end
      table.insert(out, mr)
    end
  end
  return out
end

--- `{ [project_id] = { iid, ... } }`: the merge requests the comment
--- events `events` were written on that `known` does not have yet.
--- Those it does have are marked commented on where they are, rather
--- than asked for again.
function M.commented(events, known)
  local have = {}
  for _, e in pairs(known or {}) do
    if e.mr.project_id then
      have[e.mr.project_id .. "!" .. e.mr.iid] = e
    end
  end
  local out = {}
  for _, ev in ipairs(events or {}) do
    local note = ev.note
    if note and note.noteable_type == "MergeRequest" and note.noteable_iid and ev.project_id then
      local key = ev.project_id .. "!" .. note.noteable_iid
      if have[key] then
        if have[key] ~= true then
          have[key].why.commented = true
        end
      else
        have[key] = true
        out[ev.project_id] = out[ev.project_id] or {}
        table.insert(out[ev.project_id], note.noteable_iid)
      end
    end
  end
  return out
end

local function key(project, iid)
  return tostring(project) .. "!" .. tostring(iid)
end

-- The part of a timestamp that sorts as a string: GitLab writes them
-- in UTC, and the fraction of a second is not always there.
local function stamp(iso)
  return type(iso) == "string" and iso:match("^%d+%-%d+%-%d+T%d+:%d+:%d+") or nil
end

local function later(into, k, iso)
  local s = stamp(iso)
  if s and (not into[k] or stamp(into[k]) < s) then
    into[k] = iso
  end
end

--- Adds to `into` when each merge request the to-dos `todos` are about
--- was last pointed at you -- whatever the to-do was for -- and the
--- same for the comment events `events`, and gives `into` back.
function M.dated(into, todos, events)
  for _, t in ipairs(todos or {}) do
    local mr = t.target
    -- The project is the to-do's as well as its target's, and some
    -- forges fill in only the one.
    local project = type(mr) == "table" and mr.project_id or (t.project and t.project.id)
    if t.target_type == "MergeRequest" and project then
      later(into, key(project, mr.iid), t.created_at)
    end
  end
  for _, ev in ipairs(events or {}) do
    local note = ev.note
    if note and note.noteable_type == "MergeRequest" and ev.project_id then
      later(into, key(ev.project_id, note.noteable_iid), ev.created_at)
    end
  end
  return into
end

--- The timestamp of `e` that `by` (a name in `M.SORTS`) sorts on, or
--- nil where it has none.
function M.when(e, by, known)
  if by == "you" then
    return (known or {})[key(e.mr.project_id, e.mr.iid)]
  end
  return by == "opened" and e.mr.created_at or e.mr.updated_at
end

--- The entries `shown` lets through -- found one of the ways it
--- ticks, and in one of the states it ticks; `M.SHOWN` where it is nil
--- -- in the order `order` says: `{ by = <name in M.SORTS>, newest =
--- bool }`, the most recently moved first where it is nil. One with no
--- time to sort on is last either way round: it is not the oldest,
--- only unknown.
function M.only(all, shown, order, known)
  shown = shown or M.SHOWN
  order = order or { by = "moved", newest = true }
  local out = {}
  for _, e in pairs(all) do
    local why = false
    for r in pairs(e.why) do
      why = why or shown[r] or false
    end
    if why and shown[e.mr.state] then
      table.insert(out, e)
    end
  end
  table.sort(out, function(a, b)
    local x, y = stamp(M.when(a, order.by, known)), stamp(M.when(b, order.by, known))
    if x ~= y then
      if not (x and y) then
        return x ~= nil
      end
      if order.newest then
        return x > y
      end
      return x < y
    end
    return a.mr.id > b.mr.id
  end)
  return out
end

--- Whether `e` is what the search `q` asks for: every word of it, a
--- number being the merge request's own -- `12` and `!12` both, and
--- not the `!123` that has those digits in it -- and anything else
--- found, smartcase, in its `group/proj!12`, its title, its author,
--- the words for its state (`open`, `closed`, `draft`), or a way in.
function M.matches(e, q)
  local mr = e.mr
  local said = {
    M.reference(mr),
    mr.title or "",
    mr.author and mr.author.username or "",
    mr.state == "closed" and "closed" or "open",
    mr.draft and "draft" or "",
  }
  for _, r in ipairs(M.REASONS) do
    if e.why[r.name] then
      table.insert(said, r.word)
    end
  end
  local st = status_of(e.status)
  table.insert(said, st and st.word or nil)
  table.insert(said, (e.unsent or 0) > 0 and "unsent" or nil)
  local hay = table.concat(said, " ")
  for word in (q or ""):gmatch("%S+") do
    local n = word:match("^!?(%d+)$")
    if n then
      if tostring(mr.iid) ~= n then
        return false
      end
    elseif word:find("%u") then
      if not hay:find(word, 1, true) then
        return false
      end
    elseif not hay:lower():find(word, 1, true) then
      return false
    end
  end
  return true
end

--- What `shown` narrows the list to, in words for the title: the ways
--- in ticked where not all of them are, and the states where they are
--- not the open ones alone. Nil where it is `M.SHOWN`.
function M.describe(shown)
  local parts, ways = {}, {}
  for _, r in ipairs(M.REASONS) do
    if shown[r.name] then
      table.insert(ways, r.word)
    end
  end
  if #ways < #M.REASONS then
    table.insert(parts, #ways > 0 and table.concat(ways, " ") or "no way in")
  end
  local states = {}
  for _, st in ipairs(M.STATES) do
    if shown[st.name] then
      table.insert(states, st.word)
    end
  end
  if not (#states == 1 and shown.opened) then
    table.insert(parts, #states > 0 and table.concat(states, " + ") or "no state")
  end
  return #parts > 0 and table.concat(parts, " · ") or nil
end

--- `group/proj!12`.
function M.reference(mr)
  if type(mr.references) == "table" and mr.references.full then
    return mr.references.full
  end
  return "!" .. tostring(mr.iid)
end

-- `pieces`, a list of coloured chunks, laid out in lines of `width`
-- cells, two spaces between them: one that does not fit goes whole to
-- the next line, and one wider than a line is broken over several.
local function flow(pieces, width)
  local lines, used = { {} }, 0
  for _, piece in ipairs(pieces) do
    for i, part in ipairs(text.wrap(piece[1], width)) do
      local w = vim.fn.strdisplaywidth(part)
      if i > 1 or (used > 0 and used + 2 + w > width) then
        table.insert(lines, {})
        used = 0
      end
      if used > 0 then
        table.insert(lines[#lines], { "  " })
        used = used + 2
      end
      table.insert(lines[#lines], { part, piece[2] })
      used = used + w
    end
  end
  return lines
end

--- One merge request, as lines of coloured chunks none of them wider
--- than `width`: where your part in it has got to and its whole title,
--- then which it is, by whom, when -- `when`, the time it is sorted by,
--- since that is what says why it is where it is -- how many comments of
--- yours on it are unsent, where any are, and why it is here.
---
--- A bar down the left of them (`list.bar`) is what says they are one:
--- the status starts one too, but it is blank until it is known, and
--- for good on a merge request of your own. Its column is there either
--- way, so that nothing moves sideways when it lands.
function M.row(e, width, when)
  local mr = e.mr
  local st = status_of(e.status)
  local word = st and st.word or ""
  local bar = config.list.bar or { " ", " ", " " }
  local gutter = STATUS_WIDTH + 4
  local room = math.max(width - gutter, 1)

  -- What it is, where that is not open and ready: said once, before
  -- the title, as the queue says it.
  local said = (mr.state == "closed" and "closed " or "") .. (mr.draft and "draft " or "")
  local out = {}
  for i, part in ipairs(text.wrap(said .. vim.trim(mr.title or ""), room)) do
    local lead = i == 1 and math.min(#said, #part) or 0
    table.insert(out, {
      { part:sub(1, lead), "NemetonMeta" },
      { part:sub(lead + 1), "NemetonThread" },
    })
  end

  local pieces = {
    { M.reference(mr), "NemetonPath" },
    { mr.author and mr.author.username or "?", "NemetonAuthor" },
    { when and detail.ago(when) or "-", "NemetonMeta" },
  }
  if (e.unsent or 0) > 0 then
    table.insert(pieces, { ("%d unsent"):format(e.unsent), "NemetonDraft" })
  end
  for _, r in ipairs(M.REASONS) do
    if e.why[r.name] then
      table.insert(pieces, { r.word, r.hl })
    end
  end
  vim.list_extend(out, flow(pieces, room))

  for i, line in ipairs(out) do
    local status = i == 1 and word or ""
    table.insert(line, 1, { (" "):rep(gutter - 2 - #status) })
    table.insert(line, 1, { status, st and st.hl or nil })
    table.insert(line, 1, { bar[i == 1 and 1 or i == #out and 3 or 2] .. " ", "NemetonMeta" })
  end
  return out
end

local function valid()
  return M.win ~= nil and vim.api.nvim_win_is_valid(M.win)
end

-- The description of the row under the cursor, or what has happened to
-- it, in a pane under the list -- as the queue of this repository has
-- them (`d` and `a` there). The description is nothing to fetch: every
-- way in is a list of merge requests, and the forge's list carries each
-- one's description whole. `mode` is "description" or "activity".
M.preview = { win = nil, buf = nil, mode = nil }
-- Forge-wide id -> `{ events }`, `{ err }`, or `{}` while the forge is
-- being asked. The events rather than the lines: an age is drawn
-- against now. Until `r`, or the next opening.
local activities = {}
-- The list's height with no pane under it, to give back on closing it.
local full_height = nil

-- Below, after the rows it reads: `draw` asks it too.
local update_preview

local function preview_open()
  return M.preview.win ~= nil and vim.api.nvim_win_is_valid(M.preview.win)
end

local function close_preview()
  if preview_open() then
    vim.api.nvim_win_close(M.preview.win, true)
  end
  M.preview = { win = nil, buf = nil }
  if valid() and full_height then
    vim.api.nvim_win_set_config(M.win, { height = full_height })
  end
  full_height = nil
end

function M.close()
  close_preview()
  if valid() then
    vim.api.nvim_win_close(M.win, true)
  end
  -- What was found is kept for the next opening (`loaded`); only how
  -- it was being looked at goes.
  M.win, M.buf, rows, filter = nil, nil, {}, nil
  first, owner = {}, {}
  query = ""
  checklist.close()
  spin.stop("involved")
end

local function current()
  if not valid() then
    return nil
  end
  return rows[owner[vim.api.nvim_win_get_cursor(M.win)[1]]]
end

-- Every line of the merge request under the cursor on the cursor's
-- ground, 'cursorline' being one of them only.
local at_ns = vim.api.nvim_create_namespace("nemeton-involved-at")

local function mark_current()
  if not (valid() and vim.api.nvim_buf_is_valid(M.buf)) then
    return
  end
  vim.api.nvim_buf_clear_namespace(M.buf, at_ns, 0, -1)
  local i = owner[vim.api.nvim_win_get_cursor(M.win)[1]]
  local line = i and first[i]
  while line and owner[line] == i do
    vim.api.nvim_buf_set_extmark(M.buf, at_ns, line - 1, 0, { line_hl_group = "CursorLine" })
    line = line + 1
  end
end

--- To the merge request `by` further down the list, or up it where
--- that is negative. What is written under the rows -- a call that
--- failed -- is a line at a time.
local function step(by)
  if not valid() then
    return
  end
  local line, last = vim.api.nvim_win_get_cursor(M.win)[1], vim.api.nvim_buf_line_count(M.buf)
  local i = owner[line]
  local to
  if not i then
    to = line + by <= #owner and first[#rows] or math.max(line + by, 1)
  elseif i == #rows and by > 0 then
    to = #owner < last and #owner + 1 or first[i]
  else
    to = first[math.max(1, math.min(i + by, #rows))]
  end
  vim.api.nvim_win_set_cursor(M.win, { math.min(to, last), 0 })
end

local function set_title()
  if not valid() then
    return
  end
  local said = {}
  table.insert(said, filter and M.describe(filter) or nil)
  table.insert(said, query ~= "" and "/" .. query or nil)
  local title = #said > 0
      and (" merge requests · %s %d/%d "):format(
        table.concat(said, " · "),
        #rows,
        vim.tbl_count(found)
      )
    or (" merge requests · %d "):format(#rows)
  -- The order, where it is not the one the window opens in.
  if sort.by ~= "moved" or not sort.newest then
    for _, s in ipairs(M.SORTS) do
      if s.name == sort.by then
        title = title .. ("· %s %s "):format(s.word, sort.newest and "↓" or "↑")
      end
    end
  end
  if where and where.host then
    title = (" %s ·"):format(where.host) .. title
  end
  -- Still asking: turning, where there is something to turn.
  if pending > 0 then
    title = spin.on("involved") and " " .. spin.glyph("involved") .. title:sub(2) or title .. "… "
  end
  vim.api.nvim_win_set_config(M.win, { title = title, title_pos = "center" })
end

--- Whether `mr` is of the repository this was opened in.
local function is_ours(mr)
  return here ~= nil
    and type(mr.references) == "table"
    and mr.references.full == here .. "!" .. mr.iid
end

--- ...and its head is the push you last reviewed here
--- (`seen.last_review`).
local function reviewed_here(mr)
  if not (where and where.root and mr.sha and is_ours(mr)) then
    return false
  end
  local last = require("nemeton.seen").last_review(where.root, mr.iid)
  return last ~= nil and last.sha == mr.sha
end

local function draw()
  if not (M.buf and vim.api.nvim_buf_is_valid(M.buf)) then
    return
  end
  for _, e in pairs(found) do
    e.status = M.status(e.mr, facts[e.mr.id], me, reviewed_here(e.mr))
    e.unsent = unsent[e.mr.id]
  end
  -- The cursor stays on the merge request it was on as rows arrive, or
  -- as the forge's answer replaces last time's.
  local was = current()
  rows = M.only(found, filter, sort, dates)
  if query ~= "" then
    rows = vim.tbl_filter(function(e)
      return M.matches(e, query)
    end, rows)
  end
  local drawn = {}
  first, owner = {}, {}
  local width = valid() and vim.api.nvim_win_get_width(M.win) or vim.o.columns
  for i, e in ipairs(rows) do
    first[i] = #drawn + 1
    for _, line in ipairs(M.row(e, width, M.when(e, sort.by, dates))) do
      table.insert(drawn, line)
      owner[#drawn] = i
    end
  end
  local lines, hls = threads.flatten(drawn, 0)
  -- What went wrong stays under the rows rather than instead of them:
  -- three of the four ways in having answered is three quarters of the
  -- list, and worth reading.
  for _, said in ipairs(failed) do
    for _, line in ipairs(text.wrap(said, math.max(width - 2, 1))) do
      table.insert(lines, "  " .. line)
    end
  end
  if #lines == 0 then
    lines = {
      pending > 0 and "  …"
        or query ~= "" and "  nothing that matches /" .. query
        or "  nothing open that you are in",
    }
  end
  vim.bo[M.buf].modifiable = true
  vim.api.nvim_buf_set_lines(M.buf, 0, -1, false, lines)
  vim.bo[M.buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(M.buf, marks.ui_ns, 0, -1)
  marks.paint(M.buf, hls)
  for i, e in ipairs(was and rows or {}) do
    if e.mr.id == was.mr.id then
      vim.api.nvim_win_set_cursor(M.win, { first[i], 0 })
      break
    end
  end
  mark_current()
  set_title()
  update_preview()
end

--- Asks what has happened to `mr`, once, and draws the pane again when
--- the forge has answered.
local function ask_activity(mr)
  local one = {}
  activities[mr.id] = one
  detail.happened(glab.elsewhere(where, mr), mr.iid, function(events, err)
    one.events, one.err = events, err
    -- Unless `r` has forgotten it since.
    if activities[mr.id] == one then
      update_preview()
    end
  end)
end

--- What has happened to the merge request of `e`, as lines and
--- highlights: "…" until the forge has said.
local function activity_lines(e)
  local one = activities[e.mr.id]
  if not one then
    -- Held down, `j` walks the list faster than the forge answers, and
    -- each row is five calls: only the one the cursor stopped on.
    vim.defer_fn(function()
      local now = preview_open() and M.preview.mode == "activity" and current()
      if now and now.mr.id == e.mr.id and not activities[e.mr.id] then
        ask_activity(now.mr)
      end
    end, 80)
  elseif one.events then
    local lines, hls = activity.lines(one.events)
    return lines, hls
  elseif one.err then
    return vim.split("could not read the activity: " .. tostring(one.err), "\n"), {}
  end
  return { "…" }, {}
end

--- What the pane says of the row under the cursor.
update_preview = function()
  if not preview_open() then
    return
  end
  local e, mode = current(), M.preview.mode
  local lines, hls = { "" }, {}
  if e and mode == "activity" then
    lines, hls = activity_lines(e)
  elseif e then
    lines, hls = threads.flatten(detail.description_chunks(e.mr), 0)
  end
  -- The list is redrawn as each call lands: what is being read stays
  -- where it was scrolled to, and another row starts at its top.
  local showing = e and mode .. e.mr.id or nil
  local view = { topline = 1, lnum = 1, col = 0 }
  if showing == M.preview.showing then
    view = vim.api.nvim_win_call(M.preview.win, vim.fn.winsaveview)
  end
  M.preview.showing = showing
  vim.bo[M.preview.buf].modifiable = true
  vim.api.nvim_buf_set_lines(M.preview.buf, 0, -1, false, lines)
  vim.bo[M.preview.buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(M.preview.buf, marks.ui_ns, 0, -1)
  marks.paint(M.preview.buf, hls)
  vim.api.nvim_win_call(M.preview.win, function()
    vim.fn.winrestview(view)
  end)
  vim.api.nvim_win_set_config(M.preview.win, {
    title = e and (" %s · %s "):format(M.reference(e.mr), mode) or (" %s "):format(mode),
    title_pos = "center",
  })
end

--- Half a pane down, or up, from the list: the pane cannot be gone
--- into, and an activity is longer than it.
function M.scroll_preview(down)
  if not preview_open() then
    return
  end
  vim.api.nvim_win_call(M.preview.win, function()
    vim.cmd("normal! " .. vim.keycode(down and "<C-d>" or "<C-u>"))
  end)
end

--- Opens the pane under the list on `mode`, turns it over to that, or
--- closes it where it shows that already: the list gives up the lower
--- half of its height to it, and has it back after.
function M.toggle_preview(mode)
  if preview_open() then
    if M.preview.mode == mode then
      close_preview()
      return nil
    end
    M.preview.mode = mode
    update_preview()
    return mode
  end
  if not valid() then
    return nil
  end
  local at = vim.api.nvim_win_get_config(M.win)
  full_height = at.height
  local top = math.max(math.floor(full_height * 0.4), 4)
  -- Two rows of border between them: the list's bottom and the pane's
  -- top.
  local below = math.max(full_height - top - 2, 3)
  vim.api.nvim_win_set_config(M.win, { height = top })
  local row = type(at.row) == "table" and at.row[false] or at.row
  local col = type(at.col) == "table" and at.col[false] or at.col
  M.preview.buf = vim.api.nvim_create_buf(false, true)
  vim.bo[M.preview.buf].bufhidden = "wipe"
  vim.bo[M.preview.buf].modifiable = false
  M.preview.win = vim.api.nvim_open_win(M.preview.buf, false, {
    relative = "editor",
    row = row + top + 2,
    col = col,
    width = at.width,
    height = below,
    style = "minimal",
    border = "rounded",
    -- Not focusable, as the queue's own: a second view of the row the
    -- cursor is on, and a pane you could end up in is one you would
    -- have to get out of before the list's keys work again.
    focusable = false,
  })
  require("nemeton.win").wrap(M.preview.buf)
  vim.wo[M.preview.win].linebreak = true
  M.preview.mode = mode
  update_preview()
  return mode
end

--- What `snapshot.write_involved` keeps: the rows, your part in each,
--- and when each was pointed at you, as lists where JSON wants them.
local function kept()
  local rows_, facts_ = {}, {}
  for _, e in pairs(found) do
    table.insert(rows_, { mr = e.mr, why = e.why })
  end
  for id, f in pairs(facts) do
    table.insert(facts_, { id = id, facts = f })
  end
  return { found = rows_, facts = facts_, dates = dates, me = me }
end

--- ...and the tables drawn from it, or nil where nothing is kept.
local function unkept(k)
  if not k then
    return nil
  end
  local f, fa = {}, {}
  for _, e in ipairs(k.found) do
    if type(e) == "table" and type(e.mr) == "table" and e.mr.id and type(e.why) == "table" then
      f[e.mr.id] = { mr = e.mr, why = e.why }
    end
  end
  for _, one in ipairs(type(k.facts) == "table" and k.facts or {}) do
    if type(one) == "table" and one.id and type(one.facts) == "table" then
      fa[one.id] = one.facts
    end
  end
  return { found = f, facts = fa, dates = type(k.dates) == "table" and k.dates or {}, me = k.me }
end

--- Where the window is asked from, as `loaded` names it.
local function place()
  return where and (where.root or (where.host and "host:" .. where.host)) or nil
end

--- Counts your unsent comments on the merge requests `mrs`, each row
--- drawn again as its own answer lands.
---
--- One call each, a few at a time: a draft note is in no list the forge
--- sends, and GraphQL does not publish them. Quietly, as the queue asks
--- it -- a GitLab before 15.10 has none to count, and that is not news
--- on every row.
local function count_unsent(mrs)
  if not config.list.drafts then
    return
  end
  local mine, from = M.buf, place()
  local i = 0
  local function ask_next()
    i = i + 1
    local mr = mrs[i]
    if not mr or M.buf ~= mine or not valid() then
      return
    end
    glab.draft_notes(glab.elsewhere(where, mr), mr.iid, function(data)
      if unsent_at == from then
        unsent[mr.id] = type(data) == "table" and #data or unsent[mr.id] or 0
        if M.buf == mine then
          draw()
        end
      end
      ask_next()
    end)
  end
  for _ = 1, math.min(math.max(config.list.concurrency or 6, 1), #mrs) do
    ask_next()
  end
end

local function load()
  local mine = M.buf
  if unsent_at ~= place() then
    unsent, unsent_at = {}, place()
  end
  failed, pending = {}, 0
  asked_facts, loaded = {}, nil
  asked_closed = (filter or M.SHOWN).closed or false
  -- What the forge says goes in here, and is drawn as it lands -- or,
  -- where there are rows from last time up instead, once every row has
  -- landed: a list half of which has arrived is not a better list to
  -- read than yesterday's whole one. Your part in each is kept from
  -- last time until the forge says it again, a batch at a time.
  local fresh = { found = {}, dates = {} }
  local last = not asked_closed and unkept(require("nemeton.snapshot").read_involved(where))
  if last then
    found, facts, dates, me = last.found, last.facts, last.dates, last.me or me
  else
    found, facts, dates = fresh.found, {}, fresh.dates
  end
  -- The scopes are asked a state at a time: a page of "all" of what
  -- was ever assigned to you is mostly merged, and would crowd the
  -- open ones off it. A list of numbers is short whatever it is asked.
  local states = asked_closed and { "opened", "closed" } or { "opened" }
  -- Each call says it is out, and lands through here: what it found
  -- goes into the list, or what it said into the lines under it; then
  -- `after`, either way.
  local function ask(what, call, take, after)
    pending = pending + 1
    spin.start("involved", set_title)
    call(function(data, err)
      if M.buf ~= mine or not valid() then
        return
      end
      pending = pending - 1
      if pending <= 0 then
        spin.stop("involved")
      end
      if data then
        take(data)
      else
        table.insert(failed, ("could not read %s: %s"):format(what, tostring(err)))
      end
      if after then
        after()
      end
      -- The rows have stopped arriving: they are the list now, and what
      -- your part in each has come to is asked for every one not asked
      -- about yet. Once that has landed too, and nothing failed, it is
      -- what the window opens on next time.
      if pending <= 0 then
        -- Except where a way in failed: last time's rows stay up, with
        -- what went wrong under them, as the queue's do.
        if found ~= fresh.found and #failed == 0 then
          found, dates = fresh.found, fresh.dates
        end
        local ids = {}
        for id in pairs(found) do
          if not asked_facts[id] then
            asked_facts[id] = true
            table.insert(ids, id)
          end
        end
        table.sort(ids)
        count_unsent(vim.tbl_map(function(id)
          return found[id].mr
        end, ids))
        for i = 1, #ids, FACTS_BATCH do
          local batch = vim.list_slice(ids, i, i + FACTS_BATCH - 1)
          ask("how far your reviews have got", function(cb2)
            glab.involved_facts(where, batch, function(got, who)
              if got then
                me = who or me
              end
              cb2(got, who)
            end)
          end, function(got)
            for id, f in pairs(got) do
              facts[id] = f
            end
          end)
        end
        if pending <= 0 and #failed == 0 then
          loaded = place()
          if not asked_closed then
            require("nemeton.snapshot").write_involved(where, kept())
          end
        end
      end
      draw()
    end)
  end

  -- What you commented on is looked up last, because it is a set of
  -- numbers rather than merge requests: whatever the other ways in
  -- found need not be asked for again. Calls to wait on: two scopes a
  -- state, two kinds of to-do, and every page of comments.
  local pages, waiting = {}, 2 * #states + 2 + COMMENT_PAGES
  local function landed()
    waiting = waiting - 1
    if waiting > 0 then
      return
    end
    -- In page order, newest first, whatever order they landed in.
    local events = {}
    for n = 1, COMMENT_PAGES do
      vim.list_extend(events, pages[n] or {})
    end
    for project, iids in pairs(M.commented(events, fresh.found)) do
      ask("the merge requests you commented on", function(cb)
        glab.project_mrs(where, project, iids, asked_closed and "all" or "opened", cb)
      end, function(mrs)
        M.add(fresh.found, mrs, "commented")
      end)
    end
  end

  for _, state in ipairs(states) do
    for _, s in ipairs({
      { glab.assigned_mrs, "assigned", "what is assigned to you" },
      { glab.review_mrs, "review", "the reviews asked of you" },
    }) do
      ask(s[3], function(cb)
        s[1](where, state, cb)
      end, function(mrs)
        M.add(fresh.found, mrs, s[2])
      end, landed)
    end
  end
  for _, state in ipairs({ "pending", "done" }) do
    ask("the comments that name you", function(cb)
      glab.mr_todos(where, state, cb)
    end, function(todos)
      M.add(fresh.found, M.mentioned(todos), "mentioned")
      M.dated(fresh.dates, todos)
    end, landed)
  end
  -- Every page at once rather than each on the one before it: five
  -- round trips one after another were most of the wait, and somebody
  -- who comments a lot fills all five anyway. One who does not pays
  -- for a few empty pages.
  for n = 1, COMMENT_PAGES do
    ask("your comments", function(cb)
      glab.comment_events(where, n, cb)
    end, function(data)
      pages[n] = data
      M.dated(fresh.dates, nil, data)
    end, landed)
  end
  draw()
end

--- Asks again about the merge request of `e` alone: the merge request
--- itself, your part in it, your unsent comments, and what has happened
--- to it. Four calls where `R` is a dozen, for the one row that has moved while you were
--- looking at it. The rest of the list, and what is kept for next
--- time, is left as it is: one row fresher than the others is not a
--- list the forge has answered.
local function refresh_one(e)
  local mine, mr = M.buf, e.mr
  local function landed()
    pending = pending - 1
    if pending <= 0 then
      spin.stop("involved")
    end
  end
  local function ask(call)
    pending = pending + 1
    spin.start("involved", set_title)
    call()
  end
  -- Forgotten now, so the pane does not go on showing the old one; it
  -- asks again when it next draws this row.
  activities[mr.id] = nil
  count_unsent({ mr })
  ask(function()
    glab.project_mrs(where, mr.project_id, { mr.iid }, "all", function(mrs)
      if M.buf ~= mine or not valid() then
        return
      end
      landed()
      for _, got in ipairs(type(mrs) == "table" and mrs or {}) do
        if got.id == mr.id and found[mr.id] then
          found[mr.id].mr = got
        end
      end
      draw()
    end)
  end)
  ask(function()
    glab.involved_facts(where, { mr.id }, function(got, who)
      if M.buf ~= mine or not valid() then
        return
      end
      landed()
      if got then
        me = who or me
        facts[mr.id] = got[mr.id] or facts[mr.id]
      end
      draw()
    end)
  end)
  draw()
end

local function open(e)
  local mr = e.mr
  if is_ours(mr) then
    M.close()
    require("nemeton").open(mr.iid)
  else
    follow.browse(mr.web_url)
  end
end

--- What the rows are in order of, ticked in a float, redrawn on every
--- tick.
local function choose_sort()
  local items = {}
  for _, s in ipairs(M.SORTS) do
    table.insert(items, { key = s.name, label = s.word, group = "by" })
  end
  vim.list_extend(items, {
    { key = "newest", label = "newest first", group = "order" },
    { key = "oldest", label = "oldest first", group = "order" },
  })
  checklist.open({
    title = "sort by",
    items = items,
    on = { [sort.by] = true, [sort.newest and "newest" or "oldest"] = true },
    on_change = function(on)
      for _, s in ipairs(M.SORTS) do
        if on[s.name] then
          sort.by = s.name
        end
      end
      sort.newest = on.newest or false
      draw()
      if valid() then
        vim.api.nvim_win_set_cursor(M.win, { 1, 0 })
      end
    end,
  })
end

--- What is shown, ticked in a float: the ways in, and the states.
--- Redrawn as it is ticked, and asked of the forge again the first
--- time the closed ones are, which the opening load leaves out.
local function choose_filter()
  local items = {}
  for _, r in ipairs(M.REASONS) do
    table.insert(items, { key = r.name, label = r.word })
  end
  for i, st in ipairs(M.STATES) do
    table.insert(items, { key = st.name, label = st.word, gap = i == 1 })
  end
  checklist.open({
    title = "show",
    items = items,
    on = filter or M.SHOWN,
    on_change = function(on)
      filter = on
      if on.closed and not asked_closed then
        load()
      else
        draw()
      end
      if valid() then
        vim.api.nvim_win_set_cursor(M.win, { 1, 0 })
      end
    end,
  })
end

--- `i`: a box over the list, narrowing it as it is typed. `<CR>` keeps
--- what was typed; `<Esc>` puts back what the list showed before, the
--- way vim's own `/` does with `incsearch`.
function M.search()
  if not valid() then
    return
  end
  local before = query
  local g = vim.api.nvim_win_get_config(M.win)
  local row = type(g.row) == "table" and g.row[false] or g.row
  local function narrow(typed)
    query = vim.trim(typed or "")
    draw()
    if valid() then
      vim.api.nvim_win_set_cursor(M.win, { 1, 0 })
    end
  end
  require("nemeton.prompt").open({
    title = "search merge requests",
    text = query,
    menu = false,
    at = { row = math.max(row - 3, 0), col = g.col, width = g.width },
    on_change = narrow,
    on_cancel = function()
      narrow(before)
    end,
  }, narrow)
end

local function show()
  back = win.came_from()
  filter, query = nil, ""
  activities = {}

  local width = math.min(vim.o.columns - 4, 140)
  local height = math.max(4, math.floor(vim.o.lines * 0.6))
  M.buf = vim.api.nvim_create_buf(false, true)
  vim.bo[M.buf].bufhidden = "wipe"
  M.win = require("common.float").open(M.buf, {
    width = width,
    height = height,
    title = " merge requests ",
  })
  vim.wo[M.win].cursorline = true
  vim.wo[M.win].wrap = false
  -- So that a merge request stepped to at the edge of the window comes
  -- into it whole, and not by its first line.
  vim.wo[M.win].scrolloff = 2

  local k = config.keys.involved
  vim.wo[M.win].winbar = detail.hint({
    { k.open, "open" },
    { k.search, "search" },
    { k.filter, "filter" },
    { k.sort, "sort" },
    { k.description, "description" },
    { k.activity, "activity" },
    { k.browser, follow.browse_hint() },
  }, k.help)

  local bindings = {
    {
      k.open,
      function()
        local e = current()
        if e then
          open(e)
        end
      end,
      "open it: here if it is of this repository, on GitLab if not",
    },
    {
      k.next,
      function()
        step(vim.v.count1)
      end,
      "the next merge request",
    },
    {
      k.prev,
      function()
        step(-vim.v.count1)
      end,
      "the one before",
    },
    {
      k.search,
      M.search,
      "search: its number, group/proj, title, author, open closed draft unsent, why, status",
    },
    {
      k.filter,
      choose_filter,
      "what it shows, ticked in a float: review, assigned, @you, commented; open, closed",
    },
    {
      k.sort,
      choose_sort,
      "sort by when it last moved, was last pointed at you, or was opened",
    },
    {
      k.description,
      function()
        M.toggle_preview("description")
      end,
      "what the row under the cursor says it is for, in a pane under the list",
    },
    {
      k.activity,
      function()
        M.toggle_preview("activity")
      end,
      "everything that has happened to it, newest first, in the same pane",
    },
    {
      k.scroll_down,
      function()
        M.scroll_preview(true)
      end,
      "scroll the pane down",
    },
    {
      k.scroll_up,
      function()
        M.scroll_preview(false)
      end,
      "scroll the pane up",
    },
    {
      k.browser,
      function()
        local e = current()
        if e then
          follow.browse(e.mr.web_url)
        end
      end,
      "open it on GitLab",
    },
    {
      k.refresh,
      function()
        local e = current()
        if e then
          refresh_one(e)
        end
      end,
      "ask again about the row under the cursor",
    },
    {
      k.refresh_all,
      function()
        activities = {}
        load()
      end,
      "ask again about every row",
    },
    {
      k.quit,
      function()
        M.close()
        back()
      end,
      "close",
    },
  }
  detail.bind(M.buf, bindings, k.help, " merge requests ")
  vim.api.nvim_create_autocmd("CursorMoved", {
    buffer = M.buf,
    callback = function()
      mark_current()
      update_preview()
    end,
  })
  -- The list is the only thing holding the pane up.
  vim.api.nvim_create_autocmd({ "WinClosed", "BufWipeout" }, {
    buffer = M.buf,
    callback = function()
      if preview_open() then
        vim.api.nvim_win_close(M.preview.win, true)
      end
      M.preview, full_height = { win = nil, buf = nil }, nil
    end,
  })
  if loaded and loaded == place() then
    -- A call cut short by the window closing never said it had landed.
    pending, failed = 0, {}
    draw()
    -- Except your unsent comments in this repository, which you change
    -- by reviewing here, and any the window closed on before asking.
    local again = {}
    for id, e in pairs(found) do
      if is_ours(e.mr) or not unsent[id] then
        table.insert(again, e.mr)
      end
    end
    count_unsent(again)
  else
    load()
  end
  return M.win
end

--- The open merge requests you are in, across the forge, in a float.
function M.open()
  if not glab.available() then
    session.notify("glab is not on your PATH", vim.log.levels.ERROR)
    return
  end
  if valid() then
    vim.api.nvim_set_current_win(M.win)
    return
  end
  session.locate(function(at, project)
    if not at then
      session.notify(
        "not in a GitLab project, and glab names no host to ask instead — "
          .. "set glab.backup_host to the one whose merge requests to list outside one",
        vim.log.levels.ERROR
      )
      return
    end
    if valid() then
      return
    end
    where, here = at, project
    show()
  end)
end

return M
