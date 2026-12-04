-- Who gave a reaction, in a float over it.
--
-- The names are not drawn under the note: a row of pictures with a
-- count beside each is what the page shows, and a review is read for
-- what people wrote. But "who" is a question asked of a row -- three
-- thumbs from three maintainers is an argument being over, and three
-- from the author's friends is not -- and on the page the answer is a
-- hover. This is the hover here: the cursor resting on a reaction, or
-- `K` on it, and a float beside it that the next move takes away. No
-- state, no key to close it, nothing to leave open over the prose.
--
-- And when, on the head of a note. The head says "2d" and eight digits
-- of a sha, which is what a head has room for and not what is wanted
-- the moment the question is "was this before or after the push on
-- Tuesday": the same float, on `K` over the age, says when to the
-- second and with the day of the week, and on `K` over the sha, the
-- commit -- its time, its message and the lines it changed in each
-- file. The key only: the head is the line the cursor crosses on the
-- way into every note, and a float that rose on each of them was one
-- over the words being read.
--
-- And where, on a link. A link is drawn as the words it was given and
-- not the URL behind them, which is the right trade until the question
-- is "is that the docs, or somebody's fork of them": `K` on it says
-- the address, whole. The key only again -- a link is in the middle of
-- a sentence, and a float over the next line of it is in the way of
-- the reading the link was shortened for.
--
-- And what CI did, on the "failed" of a merge request's window: its
-- stages and the jobs in each, the way the page shows them on hovering
-- the pipeline's icon. On the cursor resting as well as on the key,
-- like a reaction -- it is a word on a row of its own, not one in the
-- middle of a sentence, and the question it starts is always the same
-- one.
--
-- And what a `#12` or a `!7` is called. A number is what a comment has
-- room for and not what anybody remembers a thing by; the page says
-- the title on hovering it, and so does this -- on the cursor resting,
-- since the question is the same every time and the answer one line.
--
-- `K` again, on any of them, goes into the float: to scroll a
-- long list of names, or to yank the URL out of it.

local config = require("nemeton.config")
local log = require("nemeton.log")
local follow = require("nemeton.follow")
local threads = require("nemeton.threads")

local M = {}

-- The float (common.hover), and what it was opened for -- its key -- so
-- that the hold that fires after `K` on the same reaction does not take
-- it down to put it back up. `M.win` is its window while it is up.
local hover = require("common.hover").new()
setmetatable(M, {
  __index = function(_, k)
    if k == "win" then
      return hover.win
    end
  end,
})

function M.close()
  hover:close()
end

--- Where a link goes, whole: the address it was written with where that
--- is one, and otherwise the page `follow` would open for it -- a path
--- or a fragment is only half an address.
local function address(ref, on)
  if ref.href:match("^https?://") then
    return ref.href
  end
  return follow.href(ref, on) or ref.href
end

--- The names as one line: whoever gave it, in the order the forge
--- listed them, and "you" for the reader -- which is what the colour of
--- the row already said, so the float agrees with it.
local function names(ref, on)
  local me = on and on.me
  local out = {}
  for _, user in ipairs(ref.who or {}) do
    table.insert(out, (me and user == me) and "you" or user)
  end
  return table.concat(out, ", ")
end

-- sha -> what git says of it: asked once each, since a hover is asked
-- again every time the cursor rests. Only what git answered is kept --
-- a commit this clone has not got yet is one the session may fetch a
-- moment later (`session.fetch_commit`).
local committed = {}

--- What the clone knows of `sha`, to `cb`: its time, its message, and
--- the lines it changed in each file, or nil. Asked without waiting: a
--- `git show` on a large repository or a cold disk is not instant, and
--- an editor that stops for it stops on a keypress that was only a
--- question. The float goes up when git answers, if the cursor is still
--- there to have it.
local function commit_of(sha, on, cb)
  if committed[sha] ~= nil then
    return cb(committed[sha])
  end
  local root = on and on.root
  if not root then
    return cb(nil)
  end
  local cmd = { "git", "show", "--numstat", "--format=%H%x00%ct%x00%s%x00%b%x00", sha }
  local done = log.exec(cmd, { cwd = root })
  local ok = pcall(
    vim.system,
    cmd,
    { text = true, cwd = root },
    vim.schedule_wrap(function(res)
      done(res.code, res.stderr)
      local full, at, subject, body, stat = (res.stdout or ""):match(
        "^(%x+)%z(%d+)%z([^%z]*)%z([^%z]*)%z(.*)$"
      )
      if res.code == 0 and full then
        local files = {}
        for added, removed, path in stat:gmatch("([%d-]+)\t([%d-]+)\t([^\n]+)") do
          table.insert(files, { tonumber(added), tonumber(removed), path })
        end
        committed[sha] = {
          sha = full,
          at = tonumber(at),
          subject = subject,
          body = vim.trim(body),
          files = files,
        }
      end
      cb(committed[sha])
    end)
  )
  if not ok then
    cb(nil)
  end
end

-- More files than this and the float is a list to scroll rather than a
-- glance; the rest are counted, and `K` again goes in for the whole.
local FILES = 20

--- The float over a note's sha: the commit whole, its time, what it says
--- and what it changed -- `git show --stat` in the room of a hover. For
--- one this clone has not got, when it was pushed, which is what the
--- merge request's versions know of it.
local function commit(ref, c)
  local lines, hls = {}, {}
  local function add(text, spans)
    table.insert(lines, text)
    for _, s in ipairs(spans or {}) do
      local stop = s[2] == -1 and #text or s[2]
      table.insert(hls, { row = #lines - 1, col = s[1], end_col = stop, hl = s[3] })
    end
  end
  if not c then
    add(ref.sha, { { 0, #ref.sha, "NemetonMeta" } })
    local pushed = threads.when(threads.epoch(ref.pushed))
    add(pushed and ("pushed " .. pushed) or "not in this clone", { { 0, 6, "NemetonMeta" } })
    return lines, hls
  end
  add(c.sha, { { 0, #c.sha, "NemetonMeta" } })
  add(threads.when(c.at) or "", { { 0, -1, "NemetonMeta" } })
  add("")
  add(c.subject, { { 0, #c.subject, "NemetonAuthor" } })
  if c.body ~= "" then
    add("")
    for _, l in ipairs(vim.split(c.body, "\n", { plain = true })) do
      add(l)
    end
  end
  if #c.files == 0 then
    return lines, hls
  end
  add("")
  -- Binary files count no lines (`-` from git), and are named all the
  -- same: a commit's files are what it touched, not only what diffs.
  local plus, minus = 0, 0
  local cells = {}
  for _, f in ipairs(c.files) do
    plus, minus = plus + (f[1] or 0), minus + (f[2] or 0)
    table.insert(cells, { f[1] and ("+" .. f[1]) or "bin", f[2] and ("−" .. f[2]) or "" })
  end
  local a, r = "+" .. plus, "−" .. minus
  local total = ("%s %s · %d file%s"):format(a, r, #c.files, #c.files == 1 and "" or "s")
  add(total, {
    { 0, #a, "NemetonAdded" },
    { #a + 1, #a + 1 + #r, "NemetonRemoved" },
    { #a + 1 + #r, -1, "NemetonMeta" },
  })
  local wa, wr = 0, 0
  for _, cell in ipairs(cells) do
    wa = math.max(wa, vim.fn.strdisplaywidth(cell[1]))
    wr = math.max(wr, vim.fn.strdisplaywidth(cell[2]))
  end
  for i, f in ipairs(c.files) do
    if i > FILES then
      add(("… %d more"):format(#c.files - FILES), { { 0, -1, "NemetonMeta" } })
      break
    end
    local ca, cr = cells[i][1], cells[i][2]
    local left = "  " .. ca .. (" "):rep(wa - vim.fn.strdisplaywidth(ca)) .. " "
    local mid = cr .. (" "):rep(wr - vim.fn.strdisplaywidth(cr)) .. "  "
    add(left .. mid .. f[3], {
      { 2, 2 + #ca, f[1] and "NemetonAdded" or "NemetonMeta" },
      { #left, #left + #cr, "NemetonRemoved" },
      { #left + #mid, -1, "NemetonPath" },
    })
  end
  return lines, hls
end

-- pipeline id -> its jobs, once it is over: a finished pipeline's jobs
-- do not change, and one still running is asked again on every hover,
-- because what is running is the thing being hovered for.
local finished = {}
local OVER = { success = true, failed = true, canceled = true, skipped = true }

--- The jobs of `ref`'s pipeline to `cb`, as lines and highlights --
--- stage by stage, as the jobs window draws them -- or nil and why.
local function jobs_of(ref, on, cb)
  local function drawn(jobs)
    local lines, hls = require("nemeton.jobs").lines(jobs)
    cb(lines, hls)
  end
  if finished[ref.id] then
    return drawn(finished[ref.id])
  end
  local session = require("nemeton.session")
  local root = (on and on.root) or (session.current and session.current.root) or session.root()
  require("nemeton.glab").pipeline_jobs(root, ref.id, function(jobs, err)
    if not jobs then
      cb(nil, nil, err)
      return
    end
    if OVER[ref.status] then
      finished[ref.id] = jobs
    end
    drawn(jobs)
  end)
end

-- "issue group/proj 12" -> { title, state }, as the forge last said:
-- a title is renamed rarely enough that asking once an editor is right
-- often enough for a hover.
local titles = {}

--- What `ref` (an issue's or a merge request's) is called and the
--- state it is in, out of what the editor already has where it can be,
--- and otherwise asked: `cb({ title, state })`, or `cb(nil, why)`.
local function title_of(ref, on, cb)
  local project, number = ref.text:match("^(.-)[#!](%d+)$")
  local iid = tonumber(number)
  if not iid then
    return cb(nil, "not a reference")
  end
  project = project ~= "" and project or nil
  local session = require("nemeton.session")
  local root = (on and on.root) or (session.current and session.current.root) or session.root()
  local key = ("%s %s %d"):format(ref.kind, project or root or "", iid)
  if titles[key] then
    return cb(titles[key])
  end
  -- This project's own, where they are already in hand: the review
  -- open, the issues kept for searching, the merge requests the queue
  -- last listed.
  if not project and root then
    local current = session.current
    if ref.kind == "mr" and current and current.iid == iid and current.root == root then
      return cb({ title = current.title, state = current.state })
    end
    if ref.kind == "issue" then
      local store = require("nemeton.issue_cache").peek(root)
      local r = store and store.issues[iid]
      if r then
        return cb({ title = r.title, state = r.state })
      end
    end
  end
  require("nemeton.glab").titled(root, project, ref.kind, iid, function(data, err)
    if type(data) ~= "table" or not data.title then
      cb(nil, err or "no title")
      return
    end
    titles[key] = { title = data.title, state = data.state }
    cb(titles[key])
  end)
end

--- The title as a hover: the reference as it was written, then what it
--- is called, then its state where that is not "still open".
local function titled(ref, t)
  local text = ref.text .. "  " .. t.title
  local hls = {
    { row = 0, col = 0, end_col = #ref.text, hl = "NemetonKey" },
    { row = 0, col = #ref.text + 2, end_col = #text, hl = "NemetonThread" },
  }
  if t.state and t.state ~= "opened" then
    local from = #text
    text = text .. " · " .. t.state
    table.insert(hls, {
      row = 0,
      col = from,
      end_col = #text,
      hl = t.state == "merged" and "NemetonOk" or "NemetonMeta",
    })
  end
  return { text }, hls
end

--- The float itself, under the cursor, `lines` painted with `hls`,
--- at most `most` columns wide, and gone on the next move in `buf`.
local function float(buf, ref, lines, hls, most)
  -- Sized to the text, wrapped: half the screen at most of a commit's
  -- message, and `K` again goes in to read the rest. Dismissed by moving,
  -- like the hover it is, on this buffer: a float over a window that has
  -- just been left is a float over nothing.
  hover:open(lines, {
    key = ref,
    buf = buf,
    max_width = math.max(math.min(vim.o.columns - 10, most), 20),
    paint = function(fbuf)
      require("nemeton.marks").paint(fbuf, hls)
    end,
    winhighlight = "NormalFloat:Normal",
  })
  return hover.win
end

--- Says who gave the reaction under the cursor, when the note under it
--- was written, or where the link under it goes. Nothing at all on
--- anything else: this runs on every rest of the cursor in a window of
--- prose, and a window that says "no" every time the cursor stops was
--- a window to read past. `resting` is the hover asking rather than
--- the key, and a rest answers for a reaction, a pipeline and an
--- issue's or a merge request's number only.
function M.show(resting)
  local buf = vim.api.nvim_get_current_buf()
  local pos = vim.api.nvim_win_get_cursor(0)
  local ref = follow.under(buf, pos[1] - 1, pos[2])
  if resting and ref and ref.kind == "stamp" and hover.key == ref then
    return hover.win
  end
  local link = ref and ref.href ~= nil
  if resting and link and hover.key == ref then
    return hover.win
  end
  local pipeline = ref and ref.kind == "pipeline" and ref.id ~= nil
  local numbered = ref and (ref.kind == "issue" or ref.kind == "mr") and ref.text ~= nil
  -- A sha the caller already knows to be a commit -- a push listed in
  -- the activity -- is the float the head of a note has.
  local sha = ref and ref.kind == "commit" and ref.sha
  if
    not (
      ref
      and (
        ref.kind == "reaction"
        or pipeline
        or numbered
        or (not resting and (ref.kind == "stamp" or link or sha))
      )
    )
  then
    M.close()
    return nil
  end
  if hover:is_open() and hover.key == ref then
    if not resting then
      hover:enter(ref)
    end
    return hover.win
  end
  M.close()

  local on = follow.subject(buf)
  -- Asked of the forge, so put up when it answers -- and only if the
  -- cursor is still on it: a float over where the cursor was is a
  -- float over nothing. By what it names rather than which table: the
  -- window may have been drawn again while the forge was answering.
  -- Said only to the key: a rest that fails is a rest.
  -- A commit is git's to say, asked the same way: not waited on.
  local git = ref.kind ~= "reaction" and ref.sha ~= nil
  if pipeline or numbered or git then
    local win = vim.api.nvim_get_current_win()
    local function shown(lines, hls, err)
      if not (vim.api.nvim_win_is_valid(win) and vim.api.nvim_get_current_win() == win) then
        return
      end
      local now = vim.api.nvim_win_get_cursor(win)
      local still = follow.under(buf, now[1] - 1, now[2])
      if
        not (
          still
          and still.kind == ref.kind
          and still.id == ref.id
          and still.text == ref.text
          and still.sha == ref.sha
        )
      then
        return
      end
      if not lines then
        if not resting then
          require("nemeton.session").notify(
            ("could not read %s: %s"):format(pipeline and "the jobs" or ref.text, tostring(err)),
            vim.log.levels.WARN
          )
        end
        return
      end
      float(buf, ref, lines, hls, 80)
    end
    if git then
      commit_of(ref.sha, on, function(c)
        shown(commit(ref, c))
      end)
    elseif pipeline then
      jobs_of(ref, on, shown)
    else
      title_of(ref, on, function(t, err)
        if not t then
          return shown(nil, nil, err)
        end
        shown(titled(ref, t))
      end)
    end
    return hover.win
  end
  local lines, hls = {}, {}
  if ref.kind == "reaction" then
    local picture = threads.emoji(":" .. ref.name .. ":")
    lines[1] = picture .. "  " .. names(ref, on)
    hls[1] = {
      row = 0,
      col = 0,
      end_col = #picture,
      hl = ref.mine and "NemetonReactionMine" or "NemetonReaction",
    }
  elseif link then
    lines[1] = address(ref, on)
  else
    local written = threads.when(threads.epoch(ref.written))
    if not written then
      return nil
    end
    lines[1] = written
  end
  -- Wider for a time than for names: a date that wraps is two halves
  -- of one fact, where a list of names wraps between two of them. And
  -- as wide as there is for an address, which is one word.
  local most = link and vim.o.columns - 10 or (ref.kind == "stamp" or sha) and 80 or 60
  return float(buf, ref, lines, hls, most)
end

--- `lines` in the float this module shows, over the cursor in the
--- current window, for a hover of a caller's own: `key` is what it is
--- about, so that the same `K` again on the same thing goes into it
--- rather than putting it back up. `most` is how wide it may get.
function M.popup(key, lines, hls, most)
  if hover:is_open() and hover.key == key then
    hover:enter(key)
    return hover.win
  end
  M.close()
  return float(vim.api.nvim_get_current_buf(), key, lines, hls, most or 80)
end

--- Puts the hover on `buf`: `CursorHold`, which is the cursor resting
--- for `updatetime` -- four seconds as Neovim ships, and a few hundred
--- milliseconds in most configs, where it is what makes a hover a
--- hover. `comments.hover = false` leaves only the key. The head of a
--- note is the key's alone (see the top of this file).
function M.attach(buf)
  if not config.comments.hover then
    return
  end
  vim.api.nvim_create_autocmd("CursorHold", {
    buffer = buf,
    callback = function()
      M.show(true)
    end,
  })
end

return M
