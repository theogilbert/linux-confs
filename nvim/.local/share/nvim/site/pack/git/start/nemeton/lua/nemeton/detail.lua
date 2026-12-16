-- What a merge request says about itself: the commits it carries, and
-- the description somebody wrote for it.
--
-- Both are read *before* the diff is -- "what is in this", "what is it
-- for" -- and neither is a question a row in a list can answer. One
-- module because they are the same shape: one fetch per merge request,
-- cached for as long as it is being looked at, rendered into lines that
-- somebody else puts in a window.

local config = require("nemeton.config")
local glab = require("nemeton.glab")
local marks = require("nemeton.marks")
local threads = require("nemeton.threads")

local M = {}

-- iid -> { commits = { line, ... }, description = { line, ... } }
local cache = {}

-- iid -> { inline = { thread, ... }, overview = { thread, ... } }
--
-- The conversation kept as threads rather than as lines, apart from
-- the rest: the description counts it and the comments pane draws it,
-- and the second of those is drawn to the width of the pane, which
-- moves with the editor -- so it is the threads that are kept, and the
-- lines made again for whatever width there is.
local talk = {}

-- iid -> the discussions as the forge sent them, system notes and all:
-- the threads leave those out, and they are most of the activity.
local heard = {}

--- Drops everything fetched so far.
---
--- Called when the list is refreshed: `r` there means "the queue has
--- moved on", and a changelog from before the last push is exactly what
--- must not still be on the screen afterwards.
function M.forget()
  cache = {}
  talk = {}
  heard = {}
end

--- "3d" / "4h" / "12m" -- how long ago an ISO timestamp was (common.time).
---
--- Here rather than in the list because both windows are read the same
--- way: a queue is scanned for what is stale, and a changelog for what
--- landed since you last looked.
function M.ago(iso)
  return require("common.time").ago(iso) or ""
end

-- GitLab's pipeline statuses, as the state this plugin draws them as
-- (`config.ci`), the word GitLab's own UI uses, and a colour. "success"
-- is the API's word and "passed" is the one on the page; the page is
-- what the reviewer has read a thousand times.
local PIPELINE = {
  success = { "passed", "passed", "NemetonOk" },
  failed = { "failed", "failed", "NemetonBad" },
  running = { "running", "running", "NemetonBusy" },
  pending = { "waiting", "pending", "NemetonBusy" },
  created = { "waiting", "created", "NemetonBusy" },
  waiting_for_resource = { "waiting", "waiting", "NemetonBusy" },
  preparing = { "waiting", "preparing", "NemetonBusy" },
  manual = { "manual", "manual", "NemetonBusy" },
  scheduled = { "manual", "scheduled", "NemetonBusy" },
  canceled = { "canceled", "canceled", "NemetonMeta" },
  skipped = { "skipped", "skipped", "NemetonMeta" },
}

--- One CI status -- a pipeline's or a job's, which are the same
--- vocabulary -- as a glyph, a word and a colour.
function M.status(status)
  if type(status) ~= "string" then
    return nil
  end
  local known = PIPELINE[status] or { "unknown", status, "NemetonMeta" }
  return { glyph = config.ci[known[1]] or config.ci.unknown, word = known[2], hl = known[3] }
end

--- What CI says about a merge request, or nil when the payload carried
--- no pipeline at all.
---
--- `head_pipeline` is the one the single-merge-request endpoint sends
--- and `pipeline` the older field some list endpoints still send; a
--- merge request with neither has never been built, which is not the
--- same fact as a pipeline that has not finished, and is why this
--- returns nil rather than "pending".
function M.ci(mr)
  local p = mr.head_pipeline or mr.pipeline
  local status = type(p) == "table" and p.status or nil
  if not status then
    return nil
  end
  local out = M.status(status)
  out.url = p.web_url
  out.id = p.id
  out.status = status
  return out
end

--- Who has approved a merge request, from the approvals endpoint's
--- payload, or nil when it was never fetched.
---
--- The names, not just the count: "1 of 2" is a progress bar, and what
--- a reviewer coming back to a merge request actually wants to know is
--- whether the one person whose opinion decides it has been in yet.
function M.approval(a)
  if type(a) ~= "table" then
    return nil
  end
  local names, at = {}, {}
  for _, entry in ipairs(a.approved_by or {}) do
    local user = entry.user or entry
    local name = user.username or user.name or "?"
    table.insert(names, name)
    at[name] = entry.approved_at
  end
  local required = tonumber(a.approvals_required) or 0
  local enough = required > 0 and (tonumber(a.approvals_left) or 0) == 0
    or (required == 0 and #names > 0)
  -- The same tick CI passing is drawn with: "it is through" is one
  -- fact in this window, whoever is saying it.
  local glyph = enough and config.ci.passed or config.ci.waiting
  -- The verdict on its own, apart from the names it was reached by: the
  -- two are read as separate facts -- is it through, and who has been
  -- in -- and the window that draws them draws them in two colours.
  local count
  if required > 0 then
    count = ("%s %d of %d"):format(glyph, #names, required)
  elseif #names > 0 then
    count = glyph .. " approved"
  else
    count = glyph .. " nobody has approved it"
  end
  local text = count
  if #names > 0 then
    text = ("%s · %s"):format(count, table.concat(names, ", "))
  elseif required > 0 then
    text = count .. " · nobody yet"
  end
  return {
    text = text,
    count = count,
    -- The verdict as one character, for the row of a list, where the
    -- names do not fit and the count barely does.
    glyph = glyph,
    names = names,
    -- When each of them approved, by name, where the payload says: the
    -- REST endpoint does, GraphQL does not.
    at = at,
    required = required,
    enough = enough,
    -- Whether *you* have approved it, which decides what the approve
    -- key does next. Newer GitLab sends it; older does not, and the
    -- caller falls back to looking for itself in `names`.
    mine = a.user_has_approved,
    -- Not yet approved is a state something is waiting on, which is
    -- what the busy colour means everywhere else here -- and dim, which
    -- is what it was, is the colour of a fact nobody is waiting on.
    hl = enough and "NemetonOk" or "NemetonBusy",
  }
end

--- When each person last approved, by username, out of the system
--- notes among `discussions` (GitLab's own payload): the newest
--- "approved this merge request" of each that no "unapproved" came
--- after. The record GraphQL's approvals leave out, and the one REST
--- keeps only on its own endpoint.
function M.approved_times(discussions)
  local approved, unapproved = {}, {}
  for _, d in ipairs(discussions or {}) do
    for _, n in ipairs(d.notes or {}) do
      local who = type(n.author) == "table" and n.author.username
      local body = n.body or ""
      local into = body:match("^approved this merge request") and approved
        or body:match("^unapproved this merge request") and unapproved
        or nil
      if n.system and who and n.created_at and into then
        if not into[who] or into[who] < n.created_at then
          into[who] = n.created_at
        end
      end
    end
  end
  for who, at in pairs(approved) do
    if unapproved[who] and unapproved[who] > at then
      approved[who] = nil
    end
  end
  return approved
end

--- How big the change is: files touched, lines added, lines removed.
---
--- Counted out of the diffs because GitLab publishes no totals. Its own
--- merge request payload carries `changes_count`, which is a count of
--- files and a string, and nothing at all about lines.
---
--- The `+++`/`---` file headers are two of the characters being counted
--- and are the first thing to get this wrong; a diff of a file whose
--- only change is its mode has neither, and contributes nothing, which
--- is right.
function M.diff_stats(changes)
  local list = changes and changes.changes or changes
  if type(list) ~= "table" then
    return nil
  end
  local stats = { files = 0, added = 0, removed = 0 }
  for _, change in ipairs(list) do
    stats.files = stats.files + 1
    for line in tostring(change.diff or ""):gmatch("[^\n]+") do
      if line:sub(1, 3) == "+++" or line:sub(1, 3) == "---" then -- luacheck: ignore
        -- a file header, not a line of the file
      elseif line:sub(1, 1) == "+" then
        stats.added = stats.added + 1
      elseif line:sub(1, 1) == "-" then
        stats.removed = stats.removed + 1
      end
    end
  end
  return stats
end

--- "+120 −34 in 7 files", or nil when nothing has counted them yet.
function M.stats_text(stats)
  if type(stats) ~= "table" or not stats.files then
    return nil
  end
  return ("+%d −%d in %d file%s"):format(
    stats.added or 0,
    stats.removed or 0,
    stats.files,
    stats.files == 1 and "" or "s"
  )
end

--- The same, as coloured pieces.
---
--- The two numbers in the colours a diff is read in -- as foreground,
--- not as the filled blocks DiffAdd and DiffDelete paint: this is a
--- count in a sentence, and a coloured tile in the middle of one reads
--- as highlighting rather than as a number. The queue draws its own
--- column this way; this is for the windows that draw it in prose.
function M.stats_chunks(stats)
  if type(stats) ~= "table" or not stats.files then
    return nil
  end
  return {
    { ("+%d"):format(stats.added or 0), "NemetonAdded" },
    { " ", "NemetonMeta" },
    { ("−%d"):format(stats.removed or 0), "NemetonRemoved" },
    { (" in %d file%s"):format(stats.files, stats.files == 1 and "" or "s"), "NemetonMeta" },
  }
end

--- "1m12s", "8s", "—". Seconds as GitLab sends them: a float, and null
--- for a job that has not run.
local function duration(secs)
  if type(secs) ~= "number" then
    return "—"
  end
  secs = math.floor(secs + 0.5)
  if secs < 60 then
    return ("%ds"):format(secs)
  end
  return ("%dm%02ds"):format(math.floor(secs / 60), secs % 60)
end

--- The jobs of a pipeline, grouped under their stages, and the job on
--- each line -- for the window that reads them and the pane under the
--- queue that previews them, which are one drawing asked for from two
--- places.
---
--- Grouped in the order the stages first appear rather than sorted:
--- that order is the pipeline's own, and a reviewer reading down the
--- window is reading the build in the order it happened.
function M.job_chunks(jobs)
  local out, map = {}, {}
  local seen, order = {}, {}
  for _, job in ipairs(jobs or {}) do
    local stage = job.stage or "?"
    if not seen[stage] then
      seen[stage] = {}
      table.insert(order, stage)
    end
    table.insert(seen[stage], job)
  end

  for _, stage in ipairs(order) do
    if #out > 0 then
      table.insert(out, {})
    end
    table.insert(out, { { stage, "NemetonAuthor" } })
    for _, job in ipairs(seen[stage]) do
      local status = M.status(job.status) or { glyph = "•", hl = "NemetonMeta" }
      -- The glyph in the status's own colour and the name in the
      -- window's own: a column of names read down, with the verdict
      -- beside each one to be found without reading it. Nothing asked
      -- for on the name itself -- it is the text of the window, and a
      -- group that says so is a group that paints a background through
      -- whatever the window is drawn on.
      local rest = ("%-34s %8s  %s"):format(
        (job.name or "?"):sub(1, 34),
        duration(job.duration),
        job.allow_failure and "(allowed to fail)" or ""
      )
      table.insert(out, {
        { "  " .. status.glyph .. " ", status.hl },
        { (rest:gsub("%s+$", "")) },
      })
      map[#out] = job
    end
  end
  if #out == 0 then
    out = { { { "this pipeline has no jobs", "NemetonMeta" } } }
  end
  return out, map
end

--- The commits, newest first, as GitLab hands them over.
---
--- Only the subject line of each: a commit message's body is written
--- for whoever runs `git log`, and a reviewer deciding whether to open
--- a merge request wants the shape of the branch, not its prose.
function M.commit_chunks(commits)
  if not commits or #commits == 0 then
    return { { { "(no commits)", "NemetonMeta" } } }
  end
  local out = {
    { { ("%d commit%s"):format(#commits, #commits == 1 and "" or "s"), "NemetonMeta" } },
    {},
  }
  for _, c in ipairs(commits) do
    local title = vim.split(c.title or c.message or "", "\n", { plain = true })[1]:sub(1, 58)
    local author = (c.author_name or "?"):sub(1, 14)
    table.insert(out, {
      { ("%-8s  "):format((c.short_id or c.id or ""):sub(1, 8)), "NemetonMeta" },
      { title, "NemetonThread" },
      { (" "):rep(math.max(60 - vim.fn.strdisplaywidth(title), 2)) },
      { author, "NemetonAuthor" },
      { (" "):rep(math.max(15 - vim.fn.strdisplaywidth(author), 1)) },
      { M.ago(c.created_at or c.authored_date), "NemetonMeta" },
    })
  end
  return out
end

--- The author, whoever is asking.
---
--- GitLab sends a user object; `session.current` keeps the username it
--- pulled out of one. Both arrive here, because both windows that draw
--- a description have one of them and not the other.
local function author_of(mr)
  local a = mr.author
  if type(a) == "table" then
    return a.username or a.name or "?"
  end
  return a or "?"
end

--- How much conversation there is on a merge request.
---
--- Every number says what it counts, because two of them nearly do not:
--- a *thread* is one conversation however many people have been in it,
--- and a thread on a line and a thread on the merge request as a whole
--- are different enough to be counted apart. So: conversations anchored
--- to code, how many of those are settled, conversations anchored to
--- nothing, and -- separately -- how many comments were written across
--- all of them.
---
--- Nil when none of it is known: a row of the list carries no threads,
--- and "0 threads" there would be a lie rather than a count.
---
--- `awaiting` is the open threads somebody other than you spoke in
--- last, on a line or not -- the ones a reply from you would move --
--- and nil when who you are is not known, for the same reason.
--- Unsent replies do not count as speaking: nobody else has read them.
function M.counts(mr)
  if not mr.inline and not mr.overview then
    return nil
  end
  local awaiting = mr.me and 0 or nil
  if mr.me then
    for _, list in ipairs({ mr.inline or {}, mr.overview or {} }) do
      for _, t in ipairs(list) do
        if t.resolvable and not t.resolved then
          local last
          for _, n in ipairs(t.notes or {}) do
            if not n.draft then
              last = n
            end
          end
          if last and last.author ~= mr.me then
            awaiting = awaiting + 1
          end
        end
      end
    end
  end
  local resolved, comments = 0, 0
  for _, t in ipairs(mr.inline or {}) do
    if t.resolved then
      resolved = resolved + 1
    end
    comments = comments + #(t.notes or {})
  end
  for _, t in ipairs(mr.overview or {}) do
    comments = comments + #(t.notes or {})
  end
  return {
    on_lines = #(mr.inline or {}),
    resolved = resolved,
    overall = #(mr.overview or {}),
    comments = comments,
    awaiting = awaiting,
    unsent = #(mr.drafts or {}) + #(mr.draft_overview or {}) + #(mr.draft_replies or {}),
  }
end

--- The merge request as coloured lines: what it is, what state it is
--- in, and then what it says it is for.
---
--- Chunks rather than strings, and one highlight per fact rather than
--- one per line, for the same reason a note is drawn that way: this is
--- a window that is *read at a glance* to decide something -- is it
--- green, has anybody approved it, how much is left -- and a wall of
--- one colour has to be read word by word to answer any of that.
---
--- The state is a column of labels and a column of values, rather than
--- the ragged unlabelled lines this began as. "◌ 1 of 2 · reviewer"
--- alone on a line has to be parsed before it can be recognised, so
--- five such lines are read in order, one at a time, every time the
--- window opens. A label column is not read at all: the eye goes down
--- the left edge to the word it came for and across once. It also costs
--- nothing when a fact is missing -- an unbuilt branch simply has no CI
--- row, and everything else stays in the column it was in.
---
--- The heading is repeated here rather than left to the window title
--- because this is also what `:Nemeton description` shows, on its own,
--- over a file three days into a review -- at which point "which merge
--- request is this" is a real question.

-- Wide enough for the longest label, and every value starts after it.
local LABEL = "%-10s"

--- The highlight a label is drawn in (`nemeton.labels`).
M.label_hl = require("nemeton.labels").hl

--- The labels as chips: each in its own colour, a space either side.
function M.label_chunks(labels)
  local out = {}
  for i, l in ipairs(labels) do
    if i > 1 then
      table.insert(out, { " " })
    end
    table.insert(out, { " " .. l.title .. " ", M.label_hl(l) })
  end
  return out
end

--- One labelled row: the label dim, the value in whatever colour the
--- value means.
local function fact(out, label, chunks)
  local line = { { LABEL:format(label), "NemetonMeta" } }
  vim.list_extend(line, chunks)
  table.insert(out, line)
end

function M.description_chunks(mr)
  local out = {}
  local ci = M.ci(mr)
  local approval = M.approval(mr.approvals)
  local counts = M.counts(mr)

  -- The number in the colour a key is drawn in and the title in the
  -- colour the list draws it in: the head of this window is the row of
  -- the list you came from, and the one thing on it that is looked up
  -- rather than read is the number.
  local head = {
    { ("!%d"):format(mr.iid or 0), "NemetonKey" },
    { "  " },
    { mr.title or "", "NemetonThread" },
  }
  -- Whether it is a draft belongs beside the title: it is the one state
  -- that says nothing here can be merged yet, however green the rest of
  -- the window is.
  if mr.draft or mr.work_in_progress then
    table.insert(head, { "  draft", "NemetonDraft" })
  end
  table.insert(out, head)

  -- Three facts in three colours rather than one line of prose: whose
  -- it is, where it goes, and when it last moved are looked for
  -- separately, and a run of one colour has to be read from the left
  -- every time to find any of them.
  local who = {
    { author_of(mr), "NemetonAuthor" },
    { " · ", "NemetonMeta" },
    { mr.source_branch or "?", "NemetonBranch" },
    { " → ", "NemetonMeta" },
    { mr.target_branch or "?", "NemetonBranch" },
  }
  if mr.updated_at then
    table.insert(who, { " · updated " .. M.ago(mr.updated_at) .. " ago", "NemetonMeta" })
  end
  table.insert(out, who)

  local facts = {}
  -- Only when it is not the state everything here is written for: a
  -- merged merge request is still full of threads to read, and nothing
  -- else in the window says the argument is over.
  local state = mr.state
  if state == "merged" or state == "closed" or state == "locked" then
    -- With when and by whom: "merged" says the argument is over, and
    -- who ended it, and how long ago, is the next thing asked.
    local chunks = { { state, state == "merged" and "NemetonOk" or "NemetonMeta" } }
    local when = state == "merged" and mr.merged_at or state == "closed" and mr.closed_at or nil
    local by = state == "merged" and (mr.merge_user or mr.merged_by)
      or state == "closed" and mr.closed_by
      or nil
    if when then
      table.insert(chunks, { " " .. M.ago(when) .. " ago", "NemetonMeta" })
    end
    if type(by) == "table" and (by.username or by.name) then
      table.insert(chunks, { " by ", "NemetonMeta" })
      table.insert(chunks, { by.username or by.name, "NemetonAuthor" })
    end
    fact(facts, "State", chunks)
  elseif mr.merge_when_pipeline_succeeds then
    -- ...and one that is not over yet but will be by itself: the next
    -- green pipeline merges it, which is worth knowing before a push.
    fact(facts, "State", { { "merges when the pipeline succeeds", "NemetonOk" } })
  end
  if type(mr.labels) == "table" and #mr.labels > 0 then
    local chips = {}
    for _, name in ipairs(mr.labels) do
      local d = type(mr.label_details) == "table" and mr.label_details[name] or {}
      table.insert(chips, { title = name, color = d.color, text_color = d.text_color })
    end
    fact(facts, "Labels", M.label_chunks(chips))
  end
  if type(mr.reviewers) == "table" and #mr.reviewers > 0 then
    local names = {}
    for _, u in ipairs(mr.reviewers) do
      table.insert(names, u.username or u.name or "?")
    end
    fact(facts, "Reviewers", { { table.concat(names, ", "), "NemetonAuthor" } })
  end
  if ci then
    -- A reference, as a link is: "failed" is where the question starts,
    -- and the stages and jobs under it are a hover away (`who.lua`), and
    -- the jobs window a `<C-]>` (`follow.lua`).
    fact(facts, "CI", {
      {
        ci.glyph .. " " .. ci.word,
        ci.hl,
        ref = {
          kind = "pipeline",
          text = ci.word,
          status = ci.status,
          id = ci.id,
          url = ci.url,
          iid = mr.iid,
        },
      },
    })
  end
  if approval then
    -- The count and the names in colours of their own: the count is a
    -- verdict -- enough, or not yet -- and the names are people, drawn
    -- the way this plugin draws people everywhere else.
    local chunks = { { approval.count, approval.hl } }
    if #approval.names > 0 then
      -- Each name with how long ago, where that is known: the payload's
      -- own time, or the system note the approval left.
      local noted = nil
      table.insert(chunks, { " · ", "NemetonMeta" })
      for i, name in ipairs(approval.names) do
        local when = approval.at[name]
        if not when then
          noted = noted or M.approved_times(mr.raw and mr.raw.discussions)
          when = noted[name]
        end
        if i > 1 then
          table.insert(chunks, { ", ", "NemetonMeta" })
        end
        table.insert(chunks, { name, "NemetonAuthor" })
        if when then
          table.insert(chunks, { " " .. M.ago(when) .. " ago", "NemetonMeta" })
        end
      end
    elseif approval.required > 0 then
      table.insert(chunks, { " · nobody yet", "NemetonMeta" })
    end
    fact(facts, "Approval", chunks)
  end
  -- The size of the change, in the colours a diff is read in -- as
  -- foreground, because this is a count of lines and not a block of
  -- them; DiffAdd would put two filled tiles in the middle of a table.
  if type(mr.diff_stats) == "table" and mr.diff_stats.files then
    fact(facts, "Change", {
      { ("+%d"):format(mr.diff_stats.added or 0), "NemetonAdded" },
      { " ", "NemetonMeta" },
      { ("−%d"):format(mr.diff_stats.removed or 0), "NemetonRemoved" },
      {
        ("  in %d file%s"):format(mr.diff_stats.files, mr.diff_stats.files == 1 and "" or "s"),
        "NemetonMeta",
      },
    })
  end

  -- Conversations on two rows rather than one: threads are places to go
  -- and comments are how much there is to read, and the single line
  -- that carried all five numbers wrapped into a paragraph in a float
  -- this width -- which is the shape prose has, not the shape a count
  -- has.
  if counts then
    -- Open first, and counted rather than left to be worked out: "3 on
    -- lines · 1 resolved" is a subtraction, and the number that decides
    -- whether there is anything here for you is the answer to it. In
    -- the colour the gutter marks an unanswered thread in, so the
    -- number and the markers you are about to go and read are the same
    -- fact in the same colour.
    local open = counts.on_lines - counts.resolved
    fact(facts, "Threads", {
      { ("%d open"):format(open), open > 0 and "NemetonSignOpen" or "NemetonMeta" },
      { (", %d resolved"):format(counts.resolved), "NemetonSignResolved" },
      { (" · %d on the merge request itself"):format(counts.overall), "NemetonMeta" },
    })
    -- Its own row rather than a bracket on the one above, which this
    -- would push past the width of the float -- and because it counts
    -- the threads on no line as well, it is not a part of "open" there.
    if counts.awaiting then
      local n = counts.awaiting
      fact(facts, "Waiting", {
        {
          ("%d open thread%s whose last comment is not yours"):format(n, n == 1 and "" or "s"),
          n > 0 and "NemetonSignOpen" or "NemetonMeta",
        },
      })
    end
    local comments = { { ("%d in all"):format(counts.comments), "NemetonMeta" } }
    if counts.unsent > 0 then
      table.insert(comments, { (" · %d unsent"):format(counts.unsent), "NemetonDraft" })
    end
    fact(facts, "Comments", comments)
  end

  if #facts > 0 then
    table.insert(out, {})
    vim.list_extend(out, facts)
  end

  table.insert(out, {})

  local body = vim.trim(mr.description or "")
  if body == "" then
    table.insert(out, { { "(no description)", "NemetonMeta" } })
    return out
  end
  -- The description drawn as the page draws it, as a comment is
  -- (`threads.prose`): a link as its words, a table ruled. Starting
  -- where the labels do rather than where their values do, which is
  -- what separates it from the block above without a rule -- and a
  -- rule would have to know how wide the window is, which this does
  -- not.
  vim.list_extend(out, require("nemeton.threads").prose((body:gsub("\r\n", "\n"))))
  return out
end

--- The threads on a merge request, asked for once and kept: the
--- description pane and the comments pane read the same answer, so
--- moving from one to the other on a row is not a second call.
--- cb(parsed) or cb(nil, err), synchronously when it is kept.
local function talk_of(root, iid, cb)
  if talk[iid] then
    cb(talk[iid])
    return
  end
  glab.discussions(root, iid, function(data, err)
    if type(data) ~= "table" then
      cb(nil, err)
      return
    end
    heard[iid] = data
    talk[iid] = threads.parse(data)
    cb(talk[iid])
  end)
end

--- Everything said on a merge request, as lines for a pane `width`
--- wide: the threads on the code by file and line, then the ones on
--- the merge request as a whole -- the order the comments window reads
--- them in, and the same drawing of each.
---
--- Without the code a thread is about. That is read out of the files
--- on disk, and the merge request a row of the list stands for is
--- almost never the branch checked out: the code quoted would be some
--- other branch's, which is worse than none. The file and the line
--- say where it was; opening the merge request shows it.
function M.comment_lines(parsed, width)
  local inline = vim.list_slice(parsed.inline or {})
  table.sort(inline, function(a, b)
    if a.path ~= b.path then
      return (a.path or "") < (b.path or "")
    end
    return (a.line or 0) < (b.line or 0)
  end)
  -- What is somebody's words and what is this pane's own: a file
  -- name, a line number and the blank between two threads stay on the
  -- window's background, as they do in the comments window.
  local chunks, ground = {}, {}
  local function heading(text)
    if #chunks > 0 then
      table.insert(chunks, {})
    end
    table.insert(chunks, { { text, "NemetonAuthor" } })
  end
  local function thread(t)
    for _, line in ipairs(threads.render(t, { width = width, edge = true })) do
      table.insert(chunks, line)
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
    thread(t)
  end
  if #(parsed.overview or {}) > 0 then
    heading("on the merge request")
    for _, t in ipairs(parsed.overview) do
      thread(t)
      table.insert(chunks, {})
    end
  end
  if #chunks == 0 then
    return threads.flatten({
      { { "nothing has been said on this merge request yet.", "NemetonMeta" } },
    }, 0)
  end
  local lines, hls = marks.shade_lines(chunks, 0, ground)
  return lines, hls
end

--- Everything the block at the top of a description is drawn from,
--- for a merge request that is only a row of a list.
---
--- The window under the list and the merge request's own window are
--- meant to be the same window, and a row carries about half of what
--- that window says: no approvals, and nothing about the conversation.
--- So the missing half is asked for here -- up to four calls at once,
--- once per merge request, cached with the rendering they go into -- rather
--- than leaving the pane a poorer version of the thing it is showing.
---
--- `mr list` carries the description itself on the GitLab versions that
--- send it, and the merge request is asked for in full only when it did
--- not: a round trip saved on the common path.
local function facts(root, mr, cb)
  local whole, pending, failed = vim.tbl_extend("keep", {}, mr), 4, false
  local function fill(data)
    for k, v in pairs(data or {}) do
      if whole[k] == nil then
        whole[k] = v
      end
    end
  end
  local function done()
    pending = pending - 1
    if pending == 0 and not failed then
      cb(whole)
    end
  end

  if mr.description ~= nil then
    done()
  else
    glab.mr_get(root, mr.iid, function(full, err)
      if not full then
        failed = true
        cb(nil, err)
        return
      end
      fill(full)
      done()
    end)
  end

  -- Both quietly: approvals are a paid feature and the endpoint 404s
  -- where they are not enabled, and a forge that will not answer either
  -- of these leaves its row out rather than putting an error in a
  -- window somebody is reading a description in. Not asked at all where
  -- the row already has them: the queue asks for a page's approvals in
  -- one call, and this is the same answer a moment later.
  if mr.approvals ~= nil then
    done()
  else
    glab.approvals(root, mr.iid, function(data)
      whole.approvals = data
      done()
    end)
  end
  talk_of(root, mr.iid, function(parsed)
    if parsed then
      whole.inline, whole.overview = parsed.inline, parsed.overview
    end
    done()
  end)
  -- Who you are, for which threads are waiting on you: asked once per
  -- repository and kept, so this is a call for the first row only.
  glab.me(root, function(who)
    whole.me = who and who.username or nil
    done()
  end)
end

local function remember(iid, mode, chunks)
  cache[iid] = cache[iid] or {}
  cache[iid][mode] = chunks
  return chunks
end

--- Everything that has happened to a merge request, as the events
--- `activity.events` makes of it: the discussions the comments pane
--- reads, and the resource events and edits beside them. `root` as
--- `glab.discussions` takes it, and `hear` what to ask for the
--- discussions instead of it, for a caller that keeps them.
--- cb(events) or cb(nil, err).
function M.happened(root, iid, cb, hear)
  local discussions = nil
  local extra, failed, left = nil, nil, 2
  local function done()
    left = left - 1
    if left > 0 then
      return
    end
    if failed then
      cb(nil, failed)
      return
    end
    cb(require("nemeton.activity").events(discussions, extra))
  end
  hear = hear or glab.discussions
  hear(root, iid, function(data, err)
    if type(data) == "table" then
      discussions = data
    else
      failed = err or "no answer"
    end
    done()
  end)
  glab.mr_activity(root, iid, function(data)
    extra = data
    done()
  end)
end

--- `mode` is "commits", "description", "jobs", "comments" or
--- "activity" -- the comments drawn `opts.width` wide. cb(lines, highlights) or
--- cb(nil, err), and called *synchronously* on a cache hit -- which is
--- what lets the preview pane redraw without a flash of "…" every time
--- the cursor moves back over a row it has already been on.
---
--- The same lines and the same colours the merge request's own window
--- draws, because it is the same question being asked from two places:
--- what is this, and is it worth opening.
function M.fetch(root, mr, mode, cb, opts)
  opts = opts or {}
  if mode == "comments" then
    talk_of(root, mr.iid, function(parsed, err)
      if not parsed then
        cb(nil, err)
        return
      end
      cb(M.comment_lines(parsed, opts.width))
    end)
    return
  end

  -- The events kept rather than the lines: an age is drawn against
  -- now, and a row gone back to a minute later is a minute older.
  if mode == "activity" then
    local function draw(events)
      local lines, hls = require("nemeton.activity").lines(events)
      cb(lines, hls)
    end
    local kept = cache[mr.iid] and cache[mr.iid].activity
    if kept then
      draw(kept)
      return
    end
    M.happened(root, mr.iid, function(events, err)
      if not events then
        cb(nil, err)
        return
      end
      draw(remember(mr.iid, mode, events))
    end, function(_, iid, heard_it)
      talk_of(root, iid, function(parsed, err)
        heard_it(parsed and heard[iid], err)
      end)
    end)
    return
  end

  local function hand(chunks)
    local lines, hls = threads.flatten(chunks, 0)
    cb(lines, hls)
  end

  local hit = cache[mr.iid] and cache[mr.iid][mode]
  if hit then
    hand(hit)
    return
  end

  if mode == "description" then
    facts(root, mr, function(whole, err)
      if not whole then
        cb(nil, err)
        return
      end
      hand(remember(mr.iid, mode, M.description_chunks(whole)))
    end)
    return
  end

  if mode == "jobs" then
    -- Whatever the queue already knows about this row: the CI column is
    -- the head pipeline, fetched once per row, and the jobs are what is
    -- inside it. A merge request with no pipeline says so rather than
    -- reading as one whose jobs would not load -- most branches on most
    -- projects have never been built.
    local pipeline = M.ci(mr)
    if not (pipeline and pipeline.id) then
      hand({ { { "no pipeline on this merge request", "NemetonMeta" } } })
      return
    end
    glab.pipeline_jobs(root, pipeline.id, function(jobs, err)
      if not jobs then
        cb(nil, err)
        return
      end
      hand(remember(mr.iid, mode, M.job_chunks(jobs)))
    end)
    return
  end

  glab.mr_commits(root, mr.iid, function(commits, err)
    if not commits then
      cb(nil, err)
      return
    end
    hand(remember(mr.iid, mode, M.commit_chunks(commits)))
  end)
end

--- The winbar of a float that has keys: the keys themselves in one
--- colour and what they do in another.
---
--- Two colours because of how a hint row is used. It is not read, it is
--- searched -- "what was approve again" -- and a single dim run of
--- "a approve · c comments · p jobs" answers that only after the whole
--- line has been read word by word. The letters standing out turns the
--- row into a column of answers with their labels beside them.
---
--- `%<` at the end rather than nowhere: a statusline with no truncation
--- point is truncated at its *start*, which on a narrow window would
--- take away the first key and leave the least useful one.
---
--- `help` is the key that lists all of them (`M.bind`), and it goes
--- first: the bar names the few keys reached for every time, and the
--- one that names the rest is the one a narrow window must not cut.
function M.hint(pairs_, help)
  return require("common.bar").hints(pairs_, {
    help = help,
    key = "NemetonKey",
    desc = "NemetonHint",
  })
end

-- The help float in nemeton's colours: the keys as `NemetonKey`, what
-- they do in the colour of a thread's prose.
local HELP_HL = { key = "NemetonKey", desc = "NemetonThread" }

--- What can be done in a window, in a float over it (common.help).
---
--- Out of the bindings themselves rather than out of a list written
--- beside them: a help that is a second copy of the keymaps is a help
--- that is wrong the first time one of them moves. The order is the
--- order they are bound in, which is the order they are worth reading.
---
--- `g?` because that is what vim already asks it with, and because a
--- winbar has room to name three keys and these windows have a dozen:
--- naming them all there was a row cut off at the edge, with the keys
--- that end a merge request the ones that fell off it.
function M.help(bindings, title)
  return require("common.help").show(bindings, {
    title = title or " keys ",
    hl = HELP_HL,
    help = false,
  })
end

--- Binds `{ lhs, fn, desc }` on `buf`, buffer-local and without waiting
--- on a longer mapping -- and `help`, which lists them (`M.help`).
--- Skips the keys a user has set to `false`.
function M.bind(buf, bindings, help, title)
  require("common.help").bind(buf, bindings, {
    help = help or false,
    title = title or " keys ",
    hl = HELP_HL,
    prefix = "nemeton: ",
  })
end

--- A float in the middle of the editor, for reading one of these on its
--- own rather than under the list.
---
--- Focused, unlike the peek float: a description is a page of prose you
--- scroll, and a window that closes on the first cursor movement cannot
--- be scrolled.
--- `opts.winbar` -- a winbar string, for a float that has keys of its own
--- `opts.keys`   -- { { lhs, fn, desc }, ... }, bound in the float
--- `opts.help`   -- the key that lists them, `q` among them
--- `opts.quit`   -- what closes it, if not `q`. `<Esc>` always does.
--- `opts.width`  -- columns, for a float holding something narrower than
---                  prose. Fitted to the editor either way.
--- `opts.filetype` -- `false` for a float this plugin has coloured
---                  itself: markdown over a table of keys is a syntax
---                  with an opinion about `_` and `*` in somebody's
---                  keymap.
function M.float(lines, title, opts)
  opts = opts or {}
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  if opts.hls then
    require("nemeton.marks").paint(buf, opts.hls)
  end
  if opts.filetype ~= false then
    vim.bo[buf].filetype = "markdown"
  end
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"

  local width = math.min(opts.width or math.floor(vim.o.columns * 0.7), 100, vim.o.columns - 4)
  local height = math.max(3, math.min(#lines + 1, math.floor(vim.o.lines * 0.6)))
  local back = require("nemeton.win").came_from()
  local win = require("common.float").open(buf, {
    width = width,
    height = height,
    title = title,
  })
  require("nemeton.win").wrap(buf)
  vim.wo[win].linebreak = true
  if opts.winbar then
    vim.wo[win].winbar = opts.winbar
  end

  local function shut()
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
    back()
  end
  vim.keymap.set("n", "<Esc>", shut, { buffer = buf, nowait = true, desc = "nemeton: close" })
  local bindings = vim.list_extend({}, opts.keys or {})
  table.insert(bindings, { opts.quit or "q", shut, "close" })
  M.bind(buf, bindings, opts.help, title)
  return win, buf
end

return M
