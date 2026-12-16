-- The merge requests waiting on you, in a float.
--
-- A window of our own rather than `vim.ui.select`: a review queue is
-- read as a table -- who, which branch, how many comments already, how
-- stale -- and a picker that renders one line per item throws all of
-- that away to save writing this file once.
--
-- Under it, optionally, a second float: the changelog of whichever row
-- the cursor is on, or what that row says it is for. Which merge
-- request to open is a question about what is *in* them and what they
-- are *for*, and neither answer fits in a row.

local config = require("nemeton.config")
local detail = require("nemeton.detail")
local follow = require("nemeton.follow")
local glab = require("nemeton.glab")
local marks = require("nemeton.marks")
local session = require("nemeton.session")
local spin = require("nemeton.spin")
local threads = require("nemeton.threads")
local win = require("nemeton.win")

local M = {}

M.win = nil
M.buf = nil
-- The pane under the list. `mode` is nil when it is closed.
M.preview = { win = nil, buf = nil, mode = nil }
-- Row number (1-based) -> the merge request on it.
local rows = {}
-- Which merge requests the queue is asking for -- a set of states, any
-- of them -- once it has been asked for something other than the
-- configured ones. A review queue is what
-- is open, and that is what this opens on; "how did we end up doing it
-- that way" is a question about one that is merged, and it is asked
-- often enough to deserve a key and rarely enough not to deserve a
-- setting of its own. Reset when the window is closed: the next queue
-- is a queue again.
local state = nil

-- Which page of the queue has been asked for, and whether the forge has
-- run out of them. A queue is one page until `]`; the merged and closed
-- ones are a history, and what you are looking for in a history is
-- usually further down it than thirty rows.
local page = 1
local exhausted = false

-- The states, in the order the float offers them, each a box of its
-- own: open first because that is what a review is. Any of them
-- together -- open and merged is "what is not abandoned", merged and
-- closed is the history.
local STATES = {
  { key = "opened", label = "open" },
  { key = "merged", label = "merged" },
  { key = "closed", label = "closed" },
}

--- The configured states as a set: `list.state` is one of them,
--- "all", or a list of them.
local function configured()
  local want = config.list.state or "opened"
  local set = {}
  if want == "all" then
    for _, s in ipairs(STATES) do
      set[s.key] = true
    end
  elseif type(want) == "table" then
    for _, k in ipairs(want) do
      set[k] = true
    end
  else
    set[want] = true
  end
  return set
end

--- What is being listed, whether or not the key has been pressed.
local function states()
  return state or configured()
end

--- ...as the forge is asked it, and which rows of its answer to keep.
---
--- The forge lists one state or all of them. Two of the three are
--- asked as all of them and the third taken out here: a page then
--- comes back with fewer rows than it was asked for, and `]` is what
--- fetches the rest. `locked` is a merge request between open and
--- merged for the second the merge takes, and is kept with the open.
local function query()
  local on, ticked = states(), {}
  for _, s in ipairs(STATES) do
    if on[s.key] then
      table.insert(ticked, s.key)
    end
  end
  if #ticked == 1 then
    return ticked[1], nil
  end
  if #ticked == #STATES then
    return "all", nil
  end
  return "all",
    function(mrs)
      return vim.tbl_filter(function(mr)
        local st = mr.state == "locked" and "opened" or mr.state
        return on[st] == true
      end, mrs)
    end
end

--- The states in words, for the title and what the window says: "all"
--- for the three, nothing for none.
local function listing()
  local on, words = states(), {}
  for _, s in ipairs(STATES) do
    if on[s.key] then
      table.insert(words, s.key)
    end
  end
  if #words == #STATES then
    return "all"
  end
  return table.concat(words, ", ")
end
-- What the window is saying instead of rows: that it is fetching them,
-- that it is opening one, what went wrong when it tried. Its lines,
-- wrapped to the width of the window, or nil while the queue itself is
-- on the screen.
--
-- In the body rather than along the border: a checkout fails in whole
-- sentences -- "the working tree has changes that would be lost by
-- reset, commit, stash or remove them first" -- and a sentence cut off
-- at the width of a border is a sentence you have to go to the log to
-- finish reading. `rows` is left alone underneath it, so the queue
-- comes back on a keypress rather than on a round trip.
local message = nil

local function preview_open()
  return M.preview.win ~= nil and vim.api.nvim_win_is_valid(M.preview.win)
end

local function close_preview()
  if preview_open() then
    vim.api.nvim_win_close(M.preview.win, true)
  end
  M.preview = { win = nil, buf = nil, mode = nil }
end

local function close()
  close_preview()
  if M.win and vim.api.nvim_win_is_valid(M.win) then
    vim.api.nvim_win_close(M.win, true)
  end
  M.win, M.buf, rows, message, state = nil, nil, {}, nil, nil
  page, exhausted = 1, false
  spin.stop("list")
end

--- Whether a row is a merge request anything is still waiting on.
---
--- Three of the columns below -- CI, approvals, the size of the change
--- -- are the state of something in flight, and every one of them
--- costs a call to fill. On a merged or closed merge request they are
--- history: nobody is going to approve it now, and what its pipeline
--- did is a question for the merge request's own window on the rare
--- occasion it is asked at all. So a queue of them is fetched as it is
--- read -- quickly, and without asking the forge anything a row does
--- not say.
local function live(mr)
  return (mr.state or "opened") == "opened"
end

-- iid -> what it was when you last had its review open (`seen.visit`),
-- read as the rows are drawn.
local visits = {}

--- Whether it has moved since you last had its review open: a push, a
--- comment, a label. Only an open one -- a merged merge request moving
--- is not a thing anybody is waiting on -- and only one you have
--- opened here, since "new" of a merge request never looked at is
--- every one of them. Not the one open now, which you are looking at.
---
--- A push and a comment are told by the head and the count of comments
--- and not by `updated_at`, which neither of them moves; see
--- `seen.visit`. More comments rather than other ones: one deleted is
--- not news, and an edit is not counted at all.
local function moved(mr)
  local was = visits[mr.iid]
  if not (live(mr) and was) then
    return false
  end
  if session.current and session.current.iid == mr.iid then
    return false
  end
  if was.sha and type(mr.sha) == "string" and mr.sha ~= was.sha then
    return true
  end
  if was.notes and type(mr.user_notes_count) == "number" and mr.user_notes_count > was.notes then
    return true
  end
  return type(mr.updated_at) == "string" and mr.updated_at:sub(1, 19) > was.at:sub(1, 19)
end

--- The rows, and the highlights to paint on them.
---
--- CI gets a column of its own, one glyph wide, immediately after the
--- number: whether the branch builds is the first thing a reviewer
--- wants off a queue, and it is a fact with a colour -- which is the
--- whole reason this returns highlights rather than only text. The
--- approvals come next, in the least room they fit into: the same tick
--- and the same two colours the merge request's own window says them
--- in, and a count rather than the names.
--- One row, as coloured chunks.
---
--- Chunks because half of what a row says is said in colour: whether
--- CI is green, whether the approvals are in, how much of the change
--- is additions, whose it is. The flattening into text and highlights
--- is `threads.flatten`, the same one the conversations go through.
local function row_chunks(mr)
  local ci = live(mr) and detail.ci(mr) or nil
  local approval = live(mr) and detail.approval(mr.approvals) or nil
  local stats = live(mr) and mr.diff_stats or nil
  -- One cell beside the number, so that what moved is seen down the
  -- left edge without reading across.
  local glyph = config.list.updated or ""
  local width = vim.fn.strdisplaywidth(glyph)
  local new = glyph ~= "" and moved(mr)
  local out = {
    { ("!%-5d "):format(mr.iid), "NemetonMeta" },
    { new and glyph or (" "):rep(width), new and "NemetonUpdated" or nil },
    { width > 0 and " " or "" },
    { ci and (ci.glyph .. "  ") or "   ", ci and ci.hl or nil },
  }
  -- Nothing at all where nobody is required and nobody has been in:
  -- that is a merge request nothing is waiting on rather than one that
  -- is short of an approval, and a dim zero says the opposite.
  local approved
  if approval and approval.required > 0 then
    approved = ("%s %d/%d"):format(approval.glyph, #approval.names, approval.required)
  elseif approval and approval.enough then
    approved = approval.glyph
  end
  if approved then
    table.insert(out, { approved, approval.hl })
    table.insert(out, { (" "):rep(math.max(7 - vim.fn.strdisplaywidth(approved), 1)) })
  else
    table.insert(out, { (" "):rep(7) })
  end
  if mr.draft then
    table.insert(out, { "draft ", "NemetonDraft" })
  end
  -- What state it is in, when that is not the state a review queue is
  -- about. Said in words rather than in a colour: a row of a mixed
  -- queue is read to decide whether it is worth opening, and "merged"
  -- is the answer to that, while a green title is a thing to work out.
  -- Nothing at all on an open one -- which is every row of the queue
  -- this opens on, and a column of "opened" is a column saying nothing.
  local mark = (mr.state == "merged" or mr.state == "closed" or mr.state == "locked") and mr.state
    or nil
  if mark then
    table.insert(out, { mark .. " ", mark == "merged" and "NemetonOk" or "NemetonMeta" })
  end
  local title = (mr.title or ""):sub(1, 58)
  local pad = 58
    - vim.fn.strdisplaywidth(title)
    + (mr.draft and -6 or 0)
    + (mark and -(#mark + 1) or 0)
  table.insert(out, { title, "NemetonThread" })
  table.insert(out, { (" "):rep(math.max(pad, 1)) })

  -- The size of the change, in the colours a diff is read in -- as
  -- foreground, not as the filled blocks DiffAdd and DiffDelete paint:
  -- these are two numbers in a table, and a row of coloured tiles is
  -- read as highlighting rather than as a count. Empty until the one
  -- call that counts them for the open rows comes back, and empty for
  -- good on the rows that call does not ask about.
  if stats then
    local added, removed = ("+%d"):format(stats.added), ("−%d"):format(stats.removed)
    table.insert(out, { (" "):rep(math.max(11 - #added - #removed - 1, 1)) })
    table.insert(out, { added, "NemetonAdded" })
    table.insert(out, { " " })
    table.insert(out, { removed, "NemetonRemoved" })
  else
    table.insert(out, { (" "):rep(11) })
  end

  local author = (mr.author and mr.author.username or "?"):sub(1, 14)
  table.insert(out, { " " .. author, "NemetonAuthor" })
  table.insert(out, { (" "):rep(math.max(15 - vim.fn.strdisplaywidth(author), 1)) })
  table.insert(out, { detail.ago(mr.updated_at), "NemetonMeta" })
  if (mr.user_notes_count or 0) > 0 then
    table.insert(out, { ("  %d💬"):format(mr.user_notes_count), "NemetonMeta" })
  end
  -- What you wrote on it and have not sent, in the colour and the glyph
  -- an unsent comment is drawn in everywhere else -- last on the row,
  -- because it is the one thing here that is about you rather than
  -- about the merge request.
  local unsent = #(mr.drafts or {}) + #(mr.draft_overview or {}) + #(mr.draft_replies or {})
  if unsent > 0 then
    table.insert(out, { ("  %d%s"):format(unsent, config.comments.sign_draft), "NemetonDraft" })
  end
  return out
end

--- Every row of the queue, drawn from `rows`.
---
--- All of them rather than the new ones: a page arriving is a page
--- appended, the highlights of a row are painted by clearing the
--- namespace and putting them back, and the cheapest correct thing to
--- do with thirty more rows is to draw the whole list again.
local function draw_rows()
  visits = require("nemeton.seen").visited(session.root())
  local chunks = {}
  for i, mr in ipairs(rows) do
    chunks[i] = row_chunks(mr)
  end
  local lines, hls = threads.flatten(chunks, 0)
  vim.bo[M.buf].modifiable = true
  vim.api.nvim_buf_set_lines(M.buf, 0, -1, false, lines)
  vim.bo[M.buf].modifiable = false
  marks.paint(M.buf, hls)
end

--- Redraws one row in place, for when its pipeline arrives after the
--- window is already up.
local function redraw_row(i)
  if message or not (M.buf and vim.api.nvim_buf_is_valid(M.buf)) or not rows[i] then
    return
  end
  local line, hls = threads.flatten({ row_chunks(rows[i]) }, i - 1)
  vim.bo[M.buf].modifiable = true
  vim.api.nvim_buf_set_lines(M.buf, i - 1, i, false, line)
  vim.bo[M.buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(M.buf, marks.ui_ns, i - 1, i)
  for _, h in ipairs(hls) do
    vim.api.nvim_buf_set_extmark(M.buf, marks.ui_ns, h.row, h.col, {
      end_col = h.end_col,
      hl_group = h.hl,
    })
  end
end

-- iid -> { at = updated_at, stats = ... }, for the life of the editor.
local stats_cache = {}

-- iid -> { at = updated_at, pipeline = ... }, for as long as the editor
-- lives. Keyed on `updated_at` as well as the number: a merge request
-- that has been pushed to since we asked is a merge request whose
-- pipeline we know nothing about, and one that has not been pushed to
-- has the pipeline we already have.
local pipeline_cache = {}

function M.forget_pipelines()
  pipeline_cache = {}
  stats_cache = {}
end

--- What a row of GitLab's list cannot say about itself, for every open
--- row in one call: how much it changes, what CI made of the branch,
--- and how far the approvals have got. See `glab.row_facts`, which is
--- one GraphQL request where REST wanted three per row.
---
--- Only of the rows that are still open, because on a merged one they
--- are history and this is a queue of what is left to do. The line
--- counts and the pipeline are kept against `updated_at` and not asked
--- again while it has not moved; the approvals are asked every time,
--- because an approval arrives without the merge request itself being
--- touched and `updated_at` -- the only thing there is to key a cache
--- on -- has not moved either.
---
--- One call, so there is no pool and no ordering to think about: it is
--- either known for every row a moment after the window is up, or not
--- known at all -- on a GitLab whose GraphQL will not answer, the
--- columns simply stay empty.
---
--- `from` is how many rows have already been asked about: a page
--- arriving asks about the page, not about the whole queue again.
local function fetch_facts(root, from)
  local want = {
    stats = config.list.stats and true or false,
    ci = config.list.ci and true or false,
    approvals = config.list.approvals and true or false,
  }
  local wanted, at_row = {}, {}
  for i = (from or 0) + 1, #rows do
    local mr = rows[i]
    if live(mr) then
      local asks = want.approvals
      local stats = stats_cache[mr.iid]
      if want.stats and stats and stats.at == mr.updated_at then
        mr.diff_stats = stats.stats
      elseif want.stats then
        asks = true
      end
      local ci = pipeline_cache[mr.iid]
      if want.ci and ci and ci.at == mr.updated_at then
        mr.head_pipeline = ci.pipeline
      elseif want.ci and not detail.ci(mr) then
        asks = true
      end
      redraw_row(i)
      if asks then
        table.insert(wanted, mr.iid)
        at_row[mr.iid] = i
      end
    end
  end
  if #wanted == 0 then
    return
  end
  glab.row_facts(root, wanted, want, function(data)
    for iid, facts in pairs(data or {}) do
      local i = at_row[iid]
      local mr = i and rows[i]
      if mr and mr.iid == iid then
        if facts.stats then
          stats_cache[iid] = { at = mr.updated_at, stats = facts.stats }
          mr.diff_stats = facts.stats
        end
        if facts.pipeline and not detail.ci(mr) then
          -- The page's own address, which GraphQL gives without the
          -- host in front: the host is the merge request's.
          local host = (mr.web_url or ""):match("^(%a+://[^/]+)")
          facts.pipeline.web_url = host and facts.pipeline.path and (host .. facts.pipeline.path)
            or nil
          pipeline_cache[iid] = { at = mr.updated_at, pipeline = facts.pipeline }
          mr.head_pipeline = facts.pipeline
        end
        if facts.approvals then
          mr.approvals = facts.approvals
        end
        redraw_row(i)
      end
    end
  end)
end

--- The one question a row cannot have answered for the whole list at
--- once: how many comments you wrote on it and have not sent. A draft
--- note is yours and is in nobody's list payload, and GraphQL does not
--- publish them at all, so it is one call per row. Worth the wait: an
--- unsent comment lives on the forge rather than in this editor, so it
--- is still there tomorrow, on a machine you are not sitting at, and
--- the queue is the only place you would ever be told.
---
--- A few at a time, in row order, each row redrawn as its own answer
--- lands: the list is readable the moment it opens and fills in
--- underneath you. A few, because every one of these is a process that
--- starts, authenticates and opens a connection of its own, and thirty
--- together are slower end to end than six at a time and take the
--- machine down with them while they run. In row order because the top
--- of the list is what is being read while the rest fills in.
local function fetch_rows(root, from)
  local queue = {}

  --- Runs `ask` for row `i` if the row is still the one it was asked
  --- about: the cursor moves faster than a forge answers, and `r`
  --- rebuilds the rows underneath a call that is still in flight.
  local function for_row(i, ask)
    local iid = rows[i].iid
    table.insert(queue, function(done)
      ask(iid, function(fill)
        if rows[i] and rows[i].iid == iid then
          fill(rows[i])
          redraw_row(i)
        end
        done()
      end)
    end)
  end

  for i = (from or 0) + 1, #rows do
    -- Not cached, and for a nearer reason than the approvals: what you
    -- have written and not sent changes because *you* changed it, and
    -- it changes without the merge request being touched at all. Quietly,
    -- too -- draft notes are GitLab 15.10 and the endpoint 404s on
    -- anything older, where the right answer is "you have none" rather
    -- than an error on every row.
    if config.list.drafts then
      for_row(i, function(iid, answered)
        glab.draft_notes(root, iid, function(data)
          local parsed = threads.parse_drafts(type(data) == "table" and data or {})
          answered(function(row)
            row.drafts, row.draft_overview = parsed.inline, parsed.overview
            row.draft_replies = parsed.replies
          end)
        end)
      end)
    end
  end

  local at_once = math.max(config.list.concurrency or 6, 1)
  local next_job
  next_job = function()
    local job = table.remove(queue, 1)
    if job then
      job(next_job)
    end
  end
  for _ = 1, math.min(at_once, #queue) do
    next_job()
  end
end

--- Where the list goes, and where the pane under it goes.
---
--- The list stays where it is: opening the pane must not move the
--- thing you are reading out from under you. So its top edge is the
--- fixed point of this, and the pane takes the room below it -- which
--- is why it is the pair that is centred, list and pane together,
--- and not the list alone: a pane twice the list's height opened under
--- a centred list has nowhere to go but over the list.
---
--- Where there is not enough room down there, the list gives up rows --
--- from the bottom, its top edge staying put -- and only if it has none
--- left to give does the pair move up the screen. A queue is scrolled;
--- a changelog four rows tall is a changelog nobody reads.
local function geometry()
  local width = math.floor(vim.o.columns * config.list.width)
  local col = math.floor((vim.o.columns - width) / 2)
  -- The winbar is drawn *inside* the window and takes a row out of its
  -- height, so the window has to be one taller than the list it holds.
  -- At a height of one -- a queue with a single merge request in it,
  -- which is most of them -- there is no row left for the list and
  -- Neovim refuses the winbar with "E36: Not enough room".
  local body = message and #message or math.max(#rows, 1)
  local height = math.max(
    2,
    math.min(math.floor(vim.o.lines * config.list.height), body + 1, config.list.rows + 1)
  )

  -- Each float costs its border on top of its height, and the last two
  -- rows of the editor belong to the status and command lines.
  local budget = vim.o.lines - 2
  local function below(r, h)
    return budget - (r + h + 3)
  end
  -- ...and never so much that the list is left a sliver: on a short
  -- screen the pane asking for thirty rows is the pane asking for the
  -- list.
  local wanted = math.max(math.min(config.list.preview_height, budget - 12), 3)
  -- Placed for the pair whether or not the pane is open, so that the
  -- row the list starts on does not depend on it.
  local row = math.max(math.floor((budget - (height + wanted + 4)) / 2), 1)

  if not preview_open() then
    return { width = width, col = col, height = height, row = row }
  end

  if below(row, height) < wanted then
    height = math.max(height - (wanted - below(row, height)), 2)
  end
  -- ...and the pane takes what that leaves, which is often less than it
  -- asked for. Only when it is less than a pane can be read in at all
  -- does the pair come up the screen: a shorter changelog is worth a
  -- list that stays where you left it, and four rows of one is not.
  local least = math.min(wanted, 6)
  if below(row, height) < least then
    row = math.max(row - (least - below(row, height)), 1)
  end

  return {
    width = width,
    col = col,
    height = height,
    row = row,
    -- Never taller than it was asked to be, however much room there is
    -- under a short queue: this is a pane, not the other half of the
    -- screen.
    preview = math.max(math.min(below(row, height), wanted), 3),
  }
end

local function current()
  if message or not (M.win and vim.api.nvim_win_is_valid(M.win)) then
    return nil
  end
  return rows[vim.api.nvim_win_get_cursor(M.win)[1]]
end

local function relayout()
  if not (M.win and vim.api.nvim_win_is_valid(M.win)) then
    return
  end
  local g = geometry()
  vim.api.nvim_win_set_config(M.win, {
    relative = "editor",
    row = g.row,
    col = g.col,
    width = g.width,
    height = g.height,
  })
  if preview_open() then
    local mr = current()
    vim.api.nvim_win_set_config(M.preview.win, {
      relative = "editor",
      row = g.row + g.height + 2,
      col = g.col,
      width = g.width,
      height = g.preview,
      title = mr and (" !%d · %s "):format(mr.iid, M.preview.mode)
        or (" %s "):format(M.preview.mode),
      title_pos = "center",
    })
  end
end

--- Broken into lines that fit, on whitespace, because the window does
--- not wrap: a row of the queue is wider than a narrow window and has
--- to be cut off rather than folded in half, and a sentence has to be
--- folded rather than cut off. So the folding is done here, where the
--- difference between the two is known.
local function fold(text, width)
  local lines = {}
  for _, para in ipairs(vim.split(text, "\n", { plain = true })) do
    local line = nil
    for word in para:gmatch("%S+") do
      if not line then
        line = word
      elseif vim.fn.strdisplaywidth(line .. " " .. word) <= width then
        line = line .. " " .. word
      else
        table.insert(lines, line)
        line = word
      end
    end
    table.insert(lines, line or "")
  end
  return lines
end

--- What the keys do, which is not the same list while a message is over
--- the queue: most of them have nothing to act on until it is gone.

--- The window's own title says which queue this is. The rows say it
--- one at a time; a window of nothing but merged merge requests has to
--- say it once, at the top, or an empty-looking review queue is a
--- filter nobody remembers turning on.
local function set_title()
  if M.win and vim.api.nvim_win_is_valid(M.win) then
    vim.api.nvim_win_set_config(M.win, {
      title = (" %smerge requests · %s "):format(spin.glyph("list"), listing()),
      title_pos = "center",
    })
  end
end

--- Which queue, chosen in a float: refetched as it is ticked, since
--- the forge is what answers it.
local function choose_state()
  require("nemeton.checklist").open({
    title = "merge requests",
    items = vim.tbl_map(function(s)
      return { key = s.key, label = s.label }
    end, STATES),
    on = vim.deepcopy(states()),
    on_change = function(on)
      state = on
      set_title()
      M.open()
    end,
  })
end

local function set_hint()
  if not (M.win and vim.api.nvim_win_is_valid(M.win)) then
    return
  end
  local k = config.keys.list
  local keys
  if message and #rows > 0 then
    keys = { { k.select, "back to the list" }, { k.refresh, "refetch" }, { k.quit, "quit" } }
  elseif message then
    -- With `new` on it, unlike the branch above: a queue with no rows
    -- is usually an empty one, and an empty one is exactly where a
    -- merge request of your own gets made. A hint bar offering nothing
    -- but "refetch" over "no opened merge requests" is a window that
    -- reads as a dead end, whatever the key underneath it does.
    --
    -- And the key that picks another queue, for the same reason and
    -- more so: "no opened merge requests" is the one message in this
    -- window whose likeliest answer is "then show me the merged ones",
    -- and the key that does it is the one thing a reader cannot guess
    -- from an empty window.
    keys = {
      { k.state, "state" },
      { k.create, "new" },
      { k.refresh, "refetch" },
      { k.quit, "quit" },
    }
  else
    -- The few reached for every time; `g?` has the rest.
    keys = {
      { k.select, "open" },
      { k.description, "description" },
      { k.state, "state" },
    }
    -- Only while there might be another page: a key offered for
    -- something that has already run out is a key you press twice.
    if not exhausted then
      table.insert(keys, { k.more, "more" })
    end
  end
  vim.wo[M.win].winbar = detail.hint(keys, k.help)
end

--- Says what the window is doing, in the window.
---
--- Where the notification line said it before. A picker that is asked
--- for and does not appear until the forge answers -- and then answers
--- again, in the corner of the screen, while it is being read -- is a
--- picker whose waiting happens somewhere other than where you are
--- looking. So the window opens on the keypress and carries its own
--- state: fetching, opening one, or what went wrong -- whole, however
--- many lines that takes.
local function set_message(text, hl)
  local width = math.floor(vim.o.columns * config.list.width)
  message = vim.tbl_map(function(line)
    return "  " .. line
  end, fold(text, width - 4))
  if not (M.buf and vim.api.nvim_buf_is_valid(M.buf)) then
    return
  end
  vim.bo[M.buf].modifiable = true
  vim.api.nvim_buf_set_lines(M.buf, 0, -1, false, message)
  vim.bo[M.buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(M.buf, marks.ui_ns, 0, -1)
  for i, line in ipairs(message) do
    vim.api.nvim_buf_set_extmark(M.buf, marks.ui_ns, i - 1, 0, {
      end_col = #line,
      hl_group = hl or "NemetonMeta",
    })
  end
  set_hint()
  relayout()
end

--- The queue itself, in place of whatever the window was saying.
local function set_rows(mrs)
  if not (M.buf and vim.api.nvim_buf_is_valid(M.buf)) then
    return
  end
  message, rows = nil, mrs
  draw_rows()
  vim.api.nvim_win_set_cursor(M.win, { 1, 0 })
  set_hint()
  relayout()
end

--- The next page, under the one you are reading.
---
--- The cursor goes to the first of the new rows rather than staying
--- where it was: you pressed the key because what you were looking for
--- was not on the screen, and the top of what has just arrived is where
--- to carry on reading.
local function add_rows(mrs)
  if not (M.buf and vim.api.nvim_buf_is_valid(M.buf)) then
    return
  end
  local from = #rows
  vim.list_extend(rows, mrs)
  draw_rows()
  set_hint()
  relayout()
  pcall(vim.api.nvim_win_set_cursor, M.win, { from + 1, 0 })
end

local function draw_preview(lines, hls)
  if not preview_open() then
    return
  end
  vim.bo[M.preview.buf].modifiable = true
  vim.api.nvim_buf_set_lines(M.preview.buf, 0, -1, false, lines)
  require("nemeton.win").wrap(M.preview.buf)
  vim.bo[M.preview.buf].modifiable = false
  marks.paint(M.preview.buf, hls or {})
  -- Another row is read from its top, wherever the last one was
  -- scrolled to.
  vim.api.nvim_win_set_cursor(M.preview.win, { 1, 0 })
end

--- Half a pane down, or up. From the list, because the pane cannot be
--- gone into; `<C-d>` in it rather than a count of lines, so the half
--- is the pane's own and not the list's.
function M.scroll_preview(down)
  if not preview_open() then
    return
  end
  vim.api.nvim_win_call(M.preview.win, function()
    vim.cmd("normal! " .. vim.keycode(down and "<C-d>" or "<C-u>"))
  end)
end

-- Which fetch the pane is still interested in. The cursor moves faster
-- than a forge answers, and a reply that arrives after the cursor has
-- left the row it was about must not be drawn.
local ticket = 0

local function update_preview(now)
  if not preview_open() then
    return
  end
  ticket = ticket + 1
  local mine = ticket
  local mr = current()
  relayout()
  if not mr then
    draw_preview({ "" })
    return
  end
  local function go()
    if mine ~= ticket or not preview_open() then
      return
    end
    local answered = false
    -- The second value is the highlights when there are lines, and the
    -- reason when there are not.
    detail.fetch(session.root(), mr, M.preview.mode, function(lines, hls_or_err)
      answered = true
      if mine ~= ticket then
        return
      end
      if not lines then
        draw_preview({
          ("could not read the %s: %s"):format(M.preview.mode, tostring(hls_or_err)),
        })
        return
      end
      draw_preview(lines, hls_or_err)
    end, { width = vim.api.nvim_win_get_width(M.preview.win) })
    -- Only when the fetch actually went out: a cached answer comes back
    -- inside the call above, and a "…" drawn either side of it is a
    -- flicker on every cursor move.
    if not answered then
      draw_preview({ "…" })
    end
  end
  if now then
    go()
  else
    -- Held down, `j` walks the queue faster than the network answers;
    -- the pane is for the row the cursor stopped on.
    vim.defer_fn(go, 80)
  end
end

--- Opens the pane, or closes it again. The mode it is already showing
--- toggles it shut, which is what pressing the same key twice means.
function M.toggle_preview(mode)
  if M.preview.mode == mode then
    close_preview()
    relayout()
    return nil
  end
  if not preview_open() then
    M.preview.buf = vim.api.nvim_create_buf(false, true)
    vim.bo[M.preview.buf].bufhidden = "wipe"
    vim.bo[M.preview.buf].modifiable = false
    M.preview.win = vim.api.nvim_open_win(M.preview.buf, false, {
      relative = "editor",
      row = 1,
      col = 0,
      width = 10,
      height = 3,
      style = "minimal",
      border = "rounded",
      -- Not focusable: it is a second view of the row under the cursor,
      -- and a pane you can end up inside is a pane you have to get out
      -- of before the list's keys work again.
      focusable = false,
    })
    require("nemeton.win").wrap(M.preview.buf)
    vim.wo[M.preview.win].linebreak = true
  end
  M.preview.mode = mode
  -- Drawn already, the description as a comment is: markdown's
  -- syntax over the top would colour the words a second time.
  vim.bo[M.preview.buf].filetype = ""
  update_preview(true)
  return mode
end

--- Merges the row under the cursor, after asking, or takes back a merge
--- waiting on its pipeline. The row then says what became of it where it
--- stands: one that vanished on the answer would leave the cursor on
--- another, under the key that merges.
local function merge()
  local row, mine = current(), M.buf
  if not row then
    return
  end
  require("nemeton").merge_listed(session.root(), row.iid, function(mr)
    if M.buf ~= mine then
      return
    end
    -- By number: the rows may have been replaced while it was asked.
    for i, one in ipairs(rows) do
      if one.iid == mr.iid then
        one.state = mr.state
        redraw_row(i)
      end
    end
  end)
end

-- Where the cursor was when the list was opened, so that closing it
-- puts the cursor back rather than in the top left window.
local back = function() end

local function open_window()
  back = win.came_from()
  M.buf = vim.api.nvim_create_buf(false, true)
  vim.bo[M.buf].modifiable = false
  vim.bo[M.buf].bufhidden = "wipe"

  local g = geometry()
  M.win = vim.api.nvim_open_win(M.buf, true, {
    relative = "editor",
    width = g.width,
    height = g.height,
    row = g.row,
    col = g.col,
    style = "minimal",
    border = "rounded",
    title = (" merge requests · %s "):format(listing()),
    title_pos = "center",
  })
  vim.wo[M.win].cursorline = true
  -- A row of the queue is wider than a narrow window, and a row folded
  -- in half is two rows that are not two merge requests. Cut them off
  -- instead; what a message says is folded by hand before it gets here.
  vim.wo[M.win].wrap = false
  set_hint()

  local keys = config.keys.list

  -- In the order `g?` lists them, which is the order they are worth
  -- reading: opening one, the three panes under it, then the queue.
  local bindings = {}
  table.insert(bindings, {
    keys.select,
    function()
      -- Reading a failure is the one thing this window does that ends
      -- with going back to what was on the screen before it.
      if message then
        if #rows > 0 then
          set_rows(rows)
        end
        return
      end
      local mr = current()
      if not mr then
        return
      end
      -- The window stays up, saying which one it is opening, until the
      -- merge request is actually open: that is a checkout and three
      -- round trips, and a picker that vanishes on the keypress leaves
      -- those seconds looking like nothing happened. It goes when there
      -- is something to go to; if the open fails, the queue comes back
      -- and another can be picked.
      local queue = rows
      close_preview()
      spin.start("list", set_title)
      set_title()
      set_message(("opening !%d — %s…"):format(mr.iid, mr.title or ""))
      -- Through the plugin's own entry point rather than straight to
      -- session.open: opening a merge request also binds the review keys
      -- on the buffers that are already loaded, and a session with no
      -- keys on the file you were already reading is a session you cannot
      -- use.
      require("nemeton").open(mr.iid, {
        on_open = close,
        -- Said here rather than notified: this window is what is being
        -- looked at, and a reason worth reading is a sentence, which is
        -- what the body of a window is for. The queue is still in `rows`
        -- underneath it; `<CR>` puts it back without asking the forge
        -- anything.
        on_error = function(why)
          rows = queue
          spin.stop("list")
          set_title()
          set_message(why, "NemetonBad")
        end,
      })
    end,
    "check this one out and load its comments",
  })
  for _, pane in ipairs({
    { keys.commits, "commits", "the commits on this merge request" },
    { keys.description, "description", "what this merge request is for" },
    { keys.jobs, "jobs", "what CI made of this merge request, job by job" },
    { keys.comments, "comments", "every comment on this merge request" },
    { keys.activity, "activity", "everything that has happened to it, newest first" },
  }) do
    table.insert(bindings, {
      pane[1],
      function()
        M.toggle_preview(pane[2])
      end,
      pane[3],
    })
  end
  vim.list_extend(bindings, {
    {
      keys.scroll_down,
      function()
        M.scroll_preview(true)
      end,
      "scroll the pane under the list down",
    },
    {
      keys.scroll_up,
      function()
        M.scroll_preview(false)
      end,
      "scroll it back up",
    },
    { keys.state, choose_state, "open, merged, closed, or all of them, in a float" },
    { keys.more, M.more, "another page of them" },
    {
      keys.create,
      function()
        require("nemeton").create()
      end,
      "open a merge request for this branch",
    },
    { keys.merge, merge, "merge it when its pipeline succeeds, or take that back, after asking" },
    {
      keys.browser,
      function()
        local mr = current()
        if mr and mr.web_url then
          follow.browse(mr.web_url)
        end
      end,
      "open on GitLab",
    },
    {
      keys.refresh,
      function()
        M.open()
      end,
      "refetch",
    },
    {
      keys.quit,
      function()
        close()
        back()
      end,
      "close the list",
    },
  })
  detail.bind(M.buf, bindings, keys.help, " merge requests ")

  vim.api.nvim_create_autocmd("CursorMoved", {
    buffer = M.buf,
    callback = function()
      update_preview(false)
    end,
  })
  -- The list is the only thing holding the pane up.
  vim.api.nvim_create_autocmd({ "WinClosed", "BufWipeout" }, {
    buffer = M.buf,
    callback = close_preview,
  })
end

--- The next page of the queue, under the one on the screen.
---
--- Appended rather than replacing it: what this key is for is a queue
--- longer than a page -- the merged and closed ones, where the answer
--- to "when did we stop doing it that way" is a year down the list --
--- and paging through one screenful at a time, losing the last, is how
--- you read the same thirty rows four times.
function M.more()
  local root = session.root()
  if not root or not (M.win and vim.api.nvim_win_is_valid(M.win)) then
    return
  end
  if exhausted then
    session.notify(("that is every %s merge request"):format(listing()))
    return
  end
  if message then
    return
  end
  local mine, asked = M.buf, page + 1
  local asking, keep = query()
  spin.start("list", set_title)
  glab.mr_list(root, asking, function(mrs, err)
    if M.buf ~= mine or not (M.buf and vim.api.nvim_buf_is_valid(M.buf)) then
      return
    end
    spin.stop("list")
    set_title()
    if not mrs then
      session.notify("could not list merge requests: " .. tostring(err), vim.log.levels.ERROR)
      return
    end
    page = asked
    -- A short page is the last page. A full one might be: GitLab says
    -- how many there are in a header `glab` does not pass on, so the
    -- only way to find out is to ask for the next one.
    exhausted = #mrs < (config.list.per_page or 30)
    mrs = keep and keep(mrs) or mrs
    if #mrs == 0 then
      session.notify(
        exhausted and ("that is every %s merge request"):format(listing())
          or ("none %s on that page — %s for the next"):format(listing(), config.keys.list.more)
      )
      set_hint()
      return
    end
    local from = #rows
    add_rows(mrs)
    fetch_rows(root, from)
    fetch_facts(root, from)
  end, asked)
end

function M.open()
  local root = session.root()
  if not root then
    session.notify("not inside a git repository", vim.log.levels.ERROR)
    return
  end
  if not glab.available() then
    session.notify("glab is not on your PATH", vim.log.levels.ERROR)
    return
  end

  -- `r` means the queue has moved on; a changelog from before the last
  -- push is exactly what must not survive it.
  local mode = M.preview.mode
  detail.forget()
  -- ...and what CI said, which can have moved on without the merge
  -- request itself moving at all: a pipeline that was running when the
  -- list was last up has finished since.
  M.forget_pipelines()

  -- The window first, the queue afterwards. `r` refetches into the
  -- window that is already there rather than closing it and opening
  -- another one in the same place.
  close_preview()
  if not (M.win and vim.api.nvim_win_is_valid(M.win)) then
    open_window()
  end
  page, exhausted = 1, false
  if listing() == "" then
    -- Nothing ticked is a queue of nothing, and asking the forge for it
    -- is a round trip to be told so.
    set_title()
    exhausted = true
    set_message(("no state ticked — %s to tick one"):format(config.keys.list.state))
    return
  end
  spin.start("list", set_title)
  set_title()
  set_message(("fetching %s merge requests…"):format(listing()))
  local mine = M.buf
  local asking, keep = query()
  local snapshot = require("nemeton.snapshot")

  -- What the forge listed last time, up while it is asked again: rows
  -- to read and open on the keypress, the title turning to say they
  -- are about to be replaced.
  local cached = snapshot.read_list(root, asking)
  cached = cached and (keep and keep(cached) or cached)
  if cached and #cached > 0 then
    set_rows(cached)
  else
    cached = nil
  end

  glab.mr_list(root, asking, function(mrs, err)
    -- Closed, or refetched, while the forge was thinking.
    if M.buf ~= mine or not (M.buf and vim.api.nvim_buf_is_valid(M.buf)) then
      return
    end
    if mrs then
      snapshot.write_list(root, asking, mrs)
    end
    -- One of the rows from last time is being opened, or another page
    -- of them asked for: that is the window now, and this answer is
    -- for the next time it opens.
    if cached and (message or page > 1) then
      return
    end
    spin.stop("list")
    set_title()
    if not mrs then
      -- Last time's rows stay up rather than give way to the error: they
      -- are still the likeliest list there is, and the title no longer
      -- turning says they were not replaced.
      if cached then
        session.notify("could not list merge requests: " .. tostring(err), vim.log.levels.WARN)
        return
      end
      set_message("could not list merge requests: " .. tostring(err), "NemetonBad")
      return
    end
    -- ...and written down where this is the list the prompt completes
    -- over, so that the next `:Nemeton open` comes up on it |nemeton-open|.
    if listing() == "opened" then
      require("nemeton.seen").set(root, mrs)
    else
      -- ...and a list with merged or closed ones in it says which of
      -- those are not open any more, which is the end of opening their
      -- review as the editor starts |nemeton-resume|.
      require("nemeton.seen").gone(root, mrs)
    end
    mrs = keep and keep(mrs) or mrs
    if #mrs == 0 then
      -- Last time's rows gone with it: there is no list to go back to.
      rows = {}
      set_message(("no %s merge requests"):format(listing()))
      return
    end
    -- The cursor stays on the merge request it was on in last time's
    -- rows, if this list still has it.
    local was = cached and current()
    set_rows(mrs)
    for i, mr in ipairs(was and rows or {}) do
      if mr.iid == was.iid then
        vim.api.nvim_win_set_cursor(M.win, { i, 0 })
        break
      end
    end
    fetch_rows(root)
    fetch_facts(root)

    if mode then
      M.toggle_preview(mode)
      -- The list, not the pane, keeps the cursor.
      vim.api.nvim_set_current_win(M.win)
    end
  end)
end

M.close = close

return M
