-- Discussions as the rest of the plugin wants them.
--
-- What GitLab returns is a flat list of discussions, each a list of
-- notes, each note carrying a copy of the position of the thread it
-- belongs to. What a reviewer wants is "which threads are on line 42 of
-- this file". This module is the whole of that translation, and it is
-- pure -- tables in, tables out, no editor state -- so it is the part
-- that can be tested without a forge.

local config = require("nemeton.config")
local markdown = require("nemeton.markdown")
local draw = require("render.draw")
local sha1 = require("nemeton.sha1")

local M = {}

--- A note is "real" if a person wrote it. GitLab records label changes,
--- assignments and branch pushes as notes too; they belong on the
--- activity feed, not in the gutter next to someone's code.
local function is_system(note)
  return note.system == true
end

--- Where a thread lives. Prefers the new side, because that is the side
--- the reviewer has checked out and is looking at; a thread against a
--- deleted line has only an old side, and is kept with `side = "old"` so
--- the caller can say so rather than silently dropping it.
---
--- `path` and `line` are always the branch's: the file that is open
--- and the row the marker goes on. An old-side thread starts out on
--- its old number, which is the only one a position carries, and
--- `M.place` moves it to where the change took that line out once the
--- diff has said where that is. The old number and the old name stay
--- on it as `old_line`, `old_first` and `old_path`, because they are
--- the coordinates of the code it is about -- which is read out of the
--- base, not out of the buffer.
local function anchor(position)
  if not position or position.position_type ~= "text" then
    return nil
  end
  -- A multi-line comment reports its span in `line_range`; the line it
  -- is drawn against is the last one, which is where the reviewer's
  -- cursor was when they wrote it. The first is kept as well -- not to
  -- draw the marker anywhere else, but because "the code this comment
  -- is about" is the whole of the span and not just the row it ends on.
  local range = position.line_range or {}
  local range_end = range["end"]
  local new_line = (range_end and range_end.new_line) or position.new_line
  local old_line = (range_end and range_end.old_line) or position.old_line
  -- Where an end of the range carries no line numbers -- a forge older
  -- than 18.6 is sent the line codes alone (see `glab.lua`), and a
  -- span starting on a removed line has no new one -- its line code
  -- still says both: `<sha1 of the path>_<old>_<new>`. Without this
  -- the span was its last line, and the code quoted above it was one
  -- line of a comment written about ten.
  local function coded(one, side)
    if not one then
      return nil
    end
    if one[side] then
      return one[side]
    end
    local old, new = (one.line_code or ""):match("^%x+_(%d+)_(%d+)$")
    local n = tonumber(side == "old_line" and old or new)
    return n and n > 0 and n or nil
  end
  if new_line then
    local first = coded(range.start, "new_line") or new_line
    return {
      path = position.new_path or position.old_path,
      line = new_line,
      first = first <= new_line and first or new_line,
      side = "new",
    }
  end
  if old_line then
    local old_first = coded(range.start, "old_line") or old_line
    old_first = old_first <= old_line and old_first or old_line
    return {
      path = position.new_path or position.old_path,
      line = old_line,
      first = old_first,
      side = "old",
      old_line = old_line,
      old_first = old_first,
      old_path = position.old_path or position.new_path,
    }
  end
  -- A file-level comment: a position, but no line on either side.
  return nil
end

--- One discussion, flattened. Returns nil for a thread with nothing a
--- person said in it.
local function thread_of(discussion)
  local notes = {}
  local resolvable, resolved, resolved_by, resolved_at = false, true, nil, nil
  local changed = nil
  local followed = {}
  for _, note in ipairs(discussion.notes or {}) do
    local body = is_system(note) and note.body or ""
    if body:match("^changed this line in ") or body:match("^changed this file in ") then
      -- The one system note a thread keeps: the forge's own word that a
      -- push has changed the code it is about. The comment may now be
      -- about code that is not there, or already answered by the push,
      -- and the reader of it should know which push before reading the
      -- argument. The version's id is in its link; `attach_commits`
      -- turns it into the commit.
      changed = {
        at = note.created_at,
        diff_id = tonumber(body:match("[?&]diff_id=(%d+)")),
        version = tonumber(body:match("version (%d+) of the diff")),
      }
    elseif body:match("^created %S+ to continue this discussion") then
      -- ...and the other: an issue filed to follow the thread up, which
      -- is where the argument went on. Filing it from the forge's page
      -- (or from here) resolves the thread too, and a tick with no
      -- reason beside it reads as "answered" when it is "moved".
      table.insert(followed, {
        at = note.created_at,
        ref = body:match("^created (%S+) to continue"),
        by = note.author and (note.author.username or note.author.name),
      })
    elseif not is_system(note) then
      table.insert(notes, {
        id = note.id,
        author = (note.author and (note.author.username or note.author.name)) or "?",
        body = note.body or "",
        created_at = note.created_at,
        -- The commit this was said against. GitLab gives every note of
        -- a diff discussion a copy of the position, and the head sha in
        -- it is what the merge request was at when it was written --
        -- which is the difference between "this is wrong" about the
        -- code you are looking at and about the code from four pushes
        -- ago. Per note rather than per thread: an answer three days
        -- later is an answer to a different branch.
        head_sha = note.position and note.position.head_sha,
      })
      if note.resolvable then
        resolvable = true
        if not note.resolved then
          resolved = false
        end
        resolved_by = resolved_by or (note.resolved_by and note.resolved_by.username)
        resolved_at = resolved_at or note.resolved_at
      end
    end
  end
  if #notes == 0 then
    return nil
  end

  -- The forge resolves the thread and writes its note in the same
  -- request, milliseconds apart: an issue filed within a minute of the
  -- thread being resolved is what resolved it. One filed earlier, with
  -- the thread resolved by hand later, did not.
  local settled = resolvable and resolved and M.epoch(resolved_at)
  for _, f in ipairs(followed) do
    local at = M.epoch(f.at)
    f.resolved = settled and at and math.abs(at - settled) <= 60 or nil
  end

  local first = (discussion.notes or {})[1]
  local place = anchor(first and first.position)
  return {
    id = discussion.id,
    notes = notes,
    resolvable = resolvable,
    -- GitLab's two kinds of overall comment. One posted on its own is
    -- an "individual note" and cannot be replied to -- the API refuses
    -- it -- while one started as a thread can. The difference is
    -- invisible on the page and has to be carried here, because it
    -- decides whether the reply key does anything.
    individual_note = discussion.individual_note == true,
    -- `resolved` only means anything on a resolvable thread; an overall
    -- comment is never resolvable and must not read as "handled".
    resolved = resolvable and resolved or false,
    -- Who settled it. Settling your own question is closing it; somebody
    -- else settling it is an answer you have not read yet.
    resolved_by = resolvable and resolved and resolved_by or nil,
    path = place and place.path,
    line = place and place.line,
    first_line = place and place.first,
    side = place and place.side,
    old_line = place and place.old_line,
    old_first = place and place.old_first,
    old_path = place and place.old_path,
    -- The shas the thread was written against. Kept because a reply is
    -- fine without them but a *comparison* -- "is this thread still
    -- pointing at the code it was written about" -- needs them. The
    -- base as well as the head: a thread on a deleted line is against
    -- the old side of the diff, and the old side is the base.
    head_sha = first and first.position and first.position.head_sha,
    base_sha = first and first.position and first.position.base_sha,
    -- ...and the one commit it is on, for a comment on what that commit
    -- did: its lines are counted in that commit's diff and not in the
    -- merge request's.
    commit_id = first and first.commit_id,
    -- `{ at, diff_id, version }` when a push has changed the code since.
    changed = changed,
    -- `{ at, ref, by, resolved }` per issue filed to follow it up, oldest
    -- first; `resolved` when filing it is what resolved the thread.
    followed = followed[1] and followed or nil,
  }
end

--- Whether `thread` is one `me` started: its first comment is theirs,
--- or it is not sent yet, which only its author can see. Pure.
function M.started_by(thread, me)
  if thread.draft then
    return true
  end
  local first = thread.notes and thread.notes[1]
  return me ~= nil and first ~= nil and first.author == me
end

--- Whether `thread` is one `me` started and somebody else resolved.
--- Pure.
function M.resolved_by_other(thread, me)
  local first = thread.notes and thread.notes[1]
  return thread.resolved == true
    and me ~= nil
    and first ~= nil
    and first.author == me
    and thread.resolved_by ~= nil
    and thread.resolved_by ~= me
end

--- How much `thread` is waiting on `me`, as a rank: the lower, the
--- sooner `]r` gets to it. Pure.
---
--- 1. somebody answered in a conversation you are in, and you have not
---    answered back -- the one thing in a review only you can unblock;
--- 2. a conversation you have not taken part in yet -- what reviewing
---    is, once the answers are given;
--- 3. one you started that somebody else resolved -- settled, but by an
---    answer you have not read;
--- 4. one with something of yours unsent in it -- owed a send, and
---    already read;
--- 5. one where you spoke last -- the ball is in somebody else's court;
--- 6. a settled one, which is history.
---
--- With `me` unknown nobody is anybody, and every open conversation is
--- a 2: the walk is then the order of the files, as it was before it
--- knew who was walking.
function M.owed(thread, me)
  if M.unsent(thread) then
    return 4
  end
  if thread.resolved then
    return M.resolved_by_other(thread, me) and 3 or 6
  end
  if not me then
    return 2
  end
  local mine, last = false, nil
  for _, note in ipairs(thread.notes or {}) do
    if note.author == me then
      mine = true
    end
    last = note.author
  end
  if last == me then
    return 5
  end
  return mine and 1 or 2
end

--- Splits the API's discussions into the ones that sit on a line and the
--- ones that sit on the merge request as a whole.
function M.parse(discussions)
  local inline, overview = {}, {}
  for _, d in ipairs(discussions or {}) do
    local t = thread_of(d)
    if t then
      table.insert(t.line and inline or overview, t)
    end
  end
  return { inline = inline, overview = overview }
end

--- The draft notes, in the same shape as the threads above, so that
--- everything that draws a conversation can draw an unsent one without
--- knowing the difference.
---
--- A draft is one note and can never be more: it has no discussion to
--- be replied into until it is sent. The author is "you" because that
--- is the only person it can be -- GitLab shows a draft note to nobody
--- else, which is the whole reason the feature is safe to use in the
--- middle of somebody else's review.
---
--- ...except an unsent *reply*, which does have a discussion. GitLab
--- files it with your other drafts rather than under the note it
--- answers, and carries the discussion it belongs to: `replies` is
--- those, kept apart so that `attach_drafts` can put them back where
--- they were written. Left here they would be comments on the merge
--- request as a whole -- an answer to a question about line 42, filed
--- under "on the merge request", where nobody reading the thread would
--- ever find it.
---
--- The note carries GitLab's `position` verbatim as well as the anchor
--- read out of it, because rewriting a draft has to send it back:
--- GitLab replaces a draft note's position with whatever the update
--- says, and a rewrite that says nothing unpins the comment from its
--- line and leaves it on the merge request as a whole.
function M.parse_drafts(drafts)
  local inline, overview, replies = {}, {}, {}
  for _, d in ipairs(drafts or {}) do
    local into = d.discussion_id or d.in_reply_to_discussion_id
    local place = anchor(d.position)
    local t = {
      id = d.id,
      draft = true,
      notes = {
        {
          id = d.id,
          author = "you",
          body = d.note or "",
          position = d.position,
          head_sha = d.position and d.position.head_sha,
        },
      },
      resolvable = false,
      resolved = false,
      individual_note = false,
      path = place and place.path,
      line = place and place.line,
      first_line = place and place.first,
      side = place and place.side,
      old_line = place and place.old_line,
      old_first = place and place.old_first,
      old_path = place and place.old_path,
      head_sha = d.position and d.position.head_sha,
      base_sha = d.position and d.position.base_sha,
      commit_id = d.commit_id,
    }
    if into then
      table.insert(replies, { id = d.id, discussion_id = into, body = d.note or "" })
    else
      table.insert(t.line and inline or overview, t)
    end
  end
  return { inline = inline, overview = overview, replies = replies }
end

--- Puts the unsent replies back into the threads they answer, as the
--- last note of each -- which is where they will be once the review
--- goes out, and where the person reading the argument looks for them.
---
--- In place, and safe to run again: the threads are rebuilt from the
--- API on every refresh, so nothing here accumulates.
function M.attach_drafts(list, replies)
  if not (list and replies and #replies > 0) then
    return
  end
  local by_id = {}
  for _, t in ipairs(list) do
    by_id[t.id] = t
  end
  for _, d in ipairs(replies) do
    local t = by_id[d.discussion_id]
    if t then
      table.insert(t.notes, { id = d.id, author = "you", body = d.body, draft = true })
    end
  end
end

--- Puts the comments that are on their way to the forge where they are
--- going, so that a reviewer sees what they just wrote where they wrote
--- it rather than half a second later.
---
--- Three shapes, because there are three things you can be in the
--- middle of sending. A rewrite is a note that is already drawn, so it
--- gets the new words and a mark saying they have not landed. A reply
--- is a note the thread has not got yet, so it is added to the end of
--- it. A new comment is a thread nobody has, so it is a whole one --
--- inline where it carries a position and on the merge request where it
--- does not.
---
--- In place, and safe to run again: a refresh rebuilds the threads from
--- the forge and this puts back whatever is still in flight, and
--- between refreshes it is asked again for each new one. Nothing
--- accumulates, because a comment already drawn is recognised by the id
--- it was given here and left alone.
function M.attach_sending(inline, overview, list)
  if not (list and #list > 0) then
    return
  end
  local by_id, by_note = {}, {}
  for _, from in ipairs({ inline or {}, overview or {} }) do
    for _, t in ipairs(from) do
      by_id[t.id] = t
      for _, n in ipairs(t.notes or {}) do
        by_note[n.id] = n
      end
    end
  end
  for _, one in ipairs(list) do
    if one.note_id and by_note[one.note_id] then
      -- The words as they will read, and the mark that says they are
      -- not what the forge has yet.
      local note = by_note[one.note_id]
      note.body, note.sending = one.body, true
    elseif one.discussion_id and by_id[one.discussion_id] and not by_note[one.id] then
      table.insert(by_id[one.discussion_id].notes, {
        id = one.id,
        author = one.author,
        body = one.body,
        sending = true,
      })
    elseif not (one.note_id or one.discussion_id) and not by_id[one.id] then
      local place = one.position and anchor(one.position)
      local t = {
        id = one.id,
        sending = true,
        notes = { { id = one.id, author = one.author, body = one.body, sending = true } },
        -- Nothing on the forge to resolve or to answer, and nothing
        -- here pretending otherwise.
        resolvable = false,
        resolved = false,
        individual_note = false,
        path = place and place.path,
        line = place and place.line,
        first_line = place and place.first,
        side = place and place.side,
        old_line = place and place.old_line,
        old_first = place and place.old_first,
        old_path = place and place.old_path,
        head_sha = one.position and one.position.head_sha,
        base_sha = one.position and one.position.base_sha,
        commit_id = one.commit_id,
      }
      table.insert(t.line and inline or overview, t)
    end
  end
end

--- ...and takes one back off, for the ending where the forge refused
--- it. The threads are only rebuilt by a refresh, and a refusal is the
--- one ending that does not run one.
---
--- A rewrite cannot be undone here -- the words it put on the note are
--- the only copy of what the author typed, and the refresh that follows
--- the next fetch is what restores them -- so it keeps them and loses
--- only the mark.
function M.detach_sending(inline, overview, one)
  if not one then
    return
  end
  for _, from in ipairs({ inline or {}, overview or {} }) do
    for i = #from, 1, -1 do
      local t = from[i]
      if t.id == one.id and t.sending then
        table.remove(from, i)
      else
        for j = #(t.notes or {}), 1, -1 do
          local note = t.notes[j]
          if note.id == one.id and note.sending then
            table.remove(t.notes, j)
          elseif one.note_id and note.id == one.note_id then
            note.sending = nil
          end
        end
      end
    end
  end
end

--- Puts on each note the commit it was written against: the head of
--- the push that was current when it was, out of `versions` -- the
--- merge request's, oldest first, as `glab.versions` fetched them.
---
--- Not the note's `position.head_sha`, which is what this used to
--- draw and is the wrong fact: GitLab moves a position forward on
--- every push it can trace the line through, so a comment written on
--- the first push and still on its line after the fourth carries the
--- fourth's head. The reader wanting to `git show` what the author
--- was looking at was shown the wrong tree.
---
--- Only the threads on a line: a comment on the merge request as a
--- whole was written against no commit, and the same is said of it
--- as before. Compared to the second, which is what both timestamps
--- carry, and in UTC, which is what GitLab writes. In place, and safe
--- to run again. A note earlier than the first push, or no versions
--- at all, leaves `commit` unset and the position's head to stand in.
local function pushes_of(versions)
  local pushes = {}
  for _, v in ipairs(versions or {}) do
    if v.head_commit_sha and v.created_at then
      table.insert(pushes, {
        at = v.created_at:sub(1, 19),
        sha = v.head_commit_sha,
        pushed = v.created_at,
      })
    end
  end
  table.sort(pushes, function(a, b)
    return a.at < b.at
  end)
  return pushes
end

function M.attach_commits(list, versions)
  local pushes = pushes_of(versions)
  local by_id = {}
  for _, v in ipairs(versions or {}) do
    if v.id and v.head_commit_sha then
      by_id[v.id] = v.head_commit_sha
    end
  end
  for _, t in ipairs(list or {}) do
    -- ...and on a thread whose code a push has changed, that push: the
    -- version its note links to, or, where the link said none, the push
    -- current when the forge noticed.
    if t.changed then
      local sha = t.changed.diff_id and by_id[t.changed.diff_id]
      if not sha and t.changed.at then
        for _, push in ipairs(pushes) do
          if push.at <= t.changed.at:sub(1, 19) then
            sha = push.sha
          end
        end
      end
      t.changed.commit = sha
    end
    for _, note in ipairs(t.notes or {}) do
      note.commit, note.pushed_at = nil, nil
      if t.commit_id then
        -- Said of that commit, whatever had been pushed by then.
        note.commit = t.commit_id
      elseif t.path and note.created_at then
        local at = note.created_at:sub(1, 19)
        for _, push in ipairs(pushes) do
          if push.at <= at then
            note.commit, note.pushed_at = push.sha, push.pushed
          end
        end
      end
    end
  end
end

--- The push you last reviewed: `{ sha, at }` for the newest thing you
--- did on the merge request that says you read it -- a comment of
--- yours, anywhere on it, or an approval -- and the head it was at
--- then; nil for a merge request you have done neither on.
---
--- Out of the forge's own record rather than out of this editor's, so
--- that a review done on the page counts as much as one done here: an
--- approval is a system note in your name. `discussions` as the forge
--- sends them, system notes and all, `versions` its pushes, and `me`
--- your username. Pure.
function M.reviewed(discussions, versions, me)
  if not me then
    return nil
  end
  local latest
  for _, d in ipairs(discussions or {}) do
    for _, n in ipairs(d.notes or {}) do
      local by_me = type(n.author) == "table" and n.author.username == me
      local counts = not n.system or tostring(n.body or ""):match("^approved")
      if by_me and counts and type(n.created_at) == "string" then
        if not latest or n.created_at > latest then
          latest = n.created_at
        end
      end
    end
  end
  if not latest then
    return nil
  end
  local sha
  for _, push in ipairs(pushes_of(versions)) do
    if push.at <= latest:sub(1, 19) then
      sha = push.sha
    end
  end
  return sha and { sha = sha, at = latest } or nil
end

--- Puts the reactions on the notes they were given to.
---
--- `given` is `{ [note_id] = { { name, user }, ... } }` -- what
--- `glab.review_facts` fetched for the whole review in one call -- and
--- `me` is the username whose reactions are yours. In place, and safe
--- to run again: a note keeps whatever the last refresh said and
--- nothing accumulates, because the threads themselves are rebuilt from
--- the forge every time.
---
--- Gathered by name rather than left as the list the forge sent: a row
--- of reactions is one picture per emoji with a number beside it, and
--- who gave which is a question asked of the row and not read off it.
--- `mine` is the answer the key needs -- reacting twice with the same
--- emoji is how you take a reaction back.
function M.attach_reactions(list, given, me)
  for _, t in ipairs(list or {}) do
    for _, note in ipairs(t.notes or {}) do
      local awards = given and given[note.id]
      note.reactions = nil
      if awards and #awards > 0 then
        local by_name, order = {}, {}
        for _, award in ipairs(awards) do
          local seen = by_name[award.name]
          if not seen then
            seen = { name = award.name, count = 0, who = {}, mine = false }
            by_name[award.name] = seen
            table.insert(order, seen)
          end
          seen.count = seen.count + 1
          table.insert(seen.who, award.user)
          if me and award.user == me then
            seen.mine = true
          end
        end
        note.reactions = order
      end
    end
  end
end

--- Whether anything in a thread is yours and not sent yet -- the thread
--- itself, or a reply folded into it. What the gutter marks with a
--- pencil: an unsent comment is a state of you rather than of the
--- conversation, and it is owed an action wherever in the thread it is.
function M.unsent(thread)
  if thread.draft then
    return true
  end
  for _, note in ipairs(thread.notes or {}) do
    if note.draft then
      return true
    end
  end
  return false
end

--- Puts every old-side thread on the row of the branch that its line
--- was taken out of, which is the one place a buffer of the branch can
--- carry it.
---
--- A deleted line is in no buffer of the branch, and until the diff
--- has arrived the thread sits on its old number as if that were a row
--- of the new file -- which is a line of unrelated code, or nothing,
--- as soon as anything above it moved. `map` is `M.line_map`'s, and
--- `gone` in it says which new line each removed one went missing in
--- front of: the thread goes on the line above that, the last line
--- still there before the gap, so that a quotation of the rows above
--- the marker is the context the deleted lines had. Clamped to the
--- first line for a deletion at the top of the file, where there is
--- nothing above the gap to sit on.
---
--- Not one on a line a single commit took out: its number is in that
--- commit's parent, which this map says nothing about, and
--- `session.placer` finds its row.
---
--- The span is nothing, on purpose: no line of the branch is the code
--- this thread is about. The code it is about is `old_first` to
--- `old_line` of the base, which `session.quoted` reads from there.
---
--- In place, and safe to run again: it starts from the old number each
--- time, and a map that does not reach the line leaves the thread
--- where it was.
function M.place(inline, map)
  if not map then
    return
  end
  for _, t in ipairs(inline or {}) do
    if t.side == "old" and t.old_line and not t.commit_id then
      local file = map[t.path]
      if not file and t.old_path then
        for _, one in pairs(map) do
          if one.old_path == t.old_path then
            file = one
            break
          end
        end
      end
      local at = file and file.gone and file.gone[t.old_line]
      if at then
        t.line = math.max(at - 1, 1)
        t.first_line = t.line
      end
    end
  end
end

-- A file's lines as the diff takes them, kept for as long as the list
-- is: every push a file has threads from is compared with the same one.
local joined = setmetatable({}, { __mode = "k" })
local function text_of(lines)
  joined[lines] = joined[lines] or (table.concat(lines, "\n") .. "\n")
  return joined[lines]
end

--- `line -> row, changed`: where a line of the file a thread was
--- written against is in the file in front of you.
---
--- A thread's number is the forge's, and the forge numbers the commit
--- the position names -- which is not what is checked out once a pull
--- has added lines above it, nor what is in a buffer you have typed
--- into. `old` is that commit's file and `new` the buffer's lines, and
--- the diff between them is how far every line moved. A line in a
--- stretch the diff left alone moves by what was added and taken out
--- above it; one in a stretch it changed is no longer there to land
--- on, and goes to the first line of what replaced it -- or, where the
--- stretch was only taken out, to the line above the gap, which is
--- where `M.place` puts a thread on a deleted line too. `changed` is
--- true for those.
---
--- Pure: two lists of strings in, a function out.
function M.shift(old, new)
  local diff = vim.text and vim.text.diff or vim.diff
  local hunks = diff(text_of(old), text_of(new), { result_type = "indices" }) or {}
  return function(line)
    local offset = 0
    for _, h in ipairs(hunks) do
      local sa, ca, sb, cb = h[1], h[2], h[3], h[4]
      if ca > 0 and line >= sa and line < sa + ca then
        return cb > 0 and sb or math.max(sb, 1), true
      end
      -- The first line after the hunk, on either side: a hunk with no
      -- lines on a side is numbered by the line in front of it there.
      local next_a = ca == 0 and sa + 1 or sa + ca
      local next_b = cb == 0 and sb + 1 or sb + cb
      if line < next_a then
        break
      end
      offset = next_b - next_a
    end
    return line + offset, false
  end
end

--- by_file[path][line] = { thread, ... }, in the order they were opened.
function M.index(inline)
  local by_file = {}
  for _, t in ipairs(inline) do
    local lines = by_file[t.path]
    if not lines then
      lines = {}
      by_file[t.path] = lines
    end
    local at = lines[t.line]
    if not at then
      at = {}
      lines[t.line] = at
    end
    table.insert(at, t)
  end
  return by_file
end

--- How many lines above its own a thread reaches: 0 for a comment on
--- one line, and the rest of the span for a comment written across
--- several. The three windows that draw a thread all have to ask a file
--- for "the lines this is about", and this is the one number they need
--- to do it.
function M.span(thread)
  return math.max((thread.line or 0) - (thread.first_line or thread.line or 0), 0)
end

--- `text` with every `:name:` GitLab would have drawn as a picture
--- drawn as one. See `nemeton.emoji`, which owns the names.
function M.emoji(text)
  return require("nemeton.emoji").render(text)
end

--- A note's body as it is *drawn*, for the windows that show one line
--- of it: a link as the words it was given, a link to a commit as its
--- short sha, `:tada:` as the picture. All of it display only --
--- rewriting a comment sends back the text its author wrote, brackets
--- and colons and all.
function M.drawn(text)
  return M.emoji(markdown.plain(text))
end

--- The body of a suggestion comment: GitLab's fenced block, with the
--- lines it would replace already in it.
---
--- `suggestion:-N+0` means "this line and the N above it", counted from
--- the line the comment is anchored to -- which for a comment on a span
--- is the last of it, the same line GitLab anchors the thread to. The
--- lines start out as they are rather than empty: a suggestion is an
--- edit of what is there, and retyping four lines to change one word is
--- how a reviewer decides not to suggest anything.
function M.suggestion_body(lines)
  local out = { ("```suggestion:-%d+0"):format(math.max(#lines - 1, 0)) }
  vim.list_extend(out, lines)
  table.insert(out, "```")
  return table.concat(out, "\n")
end

--- Which lines of which files the merge request touches, and what each
--- one was numbered on the other side of the diff.
---
--- `map[new_path].lines[n]` is the old line number of new line `n` when
--- the line is unchanged, `true` when the line was added, and nil when
--- the diff does not cover it at all. The three are the three cases a
--- position has to spell differently, which is the whole reason this
--- exists -- see `M.position`.
---
--- `map[new_path].old_pos[n]` is where the old side of the diff had got
--- to at that line -- the same number for an unchanged line, and the
--- line an added one was inserted before. It is not part of a position
--- and is only ever half of a `line_code`, which GitLab builds out of
--- both sides even where one of them does not exist.
---
--- `map[new_path].gone[o]` is the other direction, and only for the
--- lines the change removed: old line `o` -> the new-side line it was
--- taken out in front of. A comment on a deleted line is a position on
--- the old side, and its line code still needs a number from both --
--- which for a line that is not on the new side at all is where it
--- would have been.
function M.line_map(changes)
  local list = changes and changes.changes or changes
  if type(list) ~= "table" then
    return nil
  end
  local map = {}
  for _, change in ipairs(list) do
    local path = change.new_path or change.old_path
    if path then
      local lines, old_pos, gone = {}, {}, {}
      -- `in_hunk` rather than "have we seen a line number yet": a file
      -- added by the merge request has a hunk header of `@@ -0,0 +1,N`,
      -- its old side starts at zero, and reading that zero as "no hunk
      -- yet" leaves every line of every new file out of the map -- and
      -- so refuses every comment on one.
      local in_hunk = false
      local old, new = 0, 0
      -- Split rather than iterated with a pattern: a blank context
      -- line arrives as "" in some diffs, and a `[^\n]*` match would
      -- also hand back an empty string between every pair of real
      -- lines -- which counts every line of the file twice.
      local body = vim.split(tostring(change.diff or ""), "\n", { plain = true })
      -- The diff ends in a newline, and splitting on it leaves one
      -- empty string past the end that is not a line of anything.
      if body[#body] == "" then
        table.remove(body)
      end
      for _, line in ipairs(body) do
        local a, b = line:match("^@@%s+%-(%d+)%D*%d*%s+%+(%d+)")
        if a then
          in_hunk = true
          old, new = tonumber(a), tonumber(b)
        elseif not in_hunk or line:sub(1, 1) == "\\" then -- luacheck: ignore
          -- a header, or "\ No newline at end of file". Only in front
          -- of the first hunk: `--- old` inside one is a removed Lua or
          -- SQL comment.
        elseif in_hunk and line:sub(1, 1) == "+" then
          lines[new], old_pos[new] = true, old
          new = new + 1
        elseif in_hunk and line:sub(1, 1) == "-" then
          -- The line is not on the new side, so `new` does not move:
          -- what is recorded is where on the new side it went missing,
          -- which is what a comment on it is anchored beside.
          gone[old] = new
          old = old + 1
        elseif in_hunk and (line == "" or line:sub(1, 1) == " ") then
          lines[new], old_pos[new] = old, old
          old, new = old + 1, new + 1
        end
      end
      -- A file with nothing in its map is a file whose diff did not
      -- arrive: GitLab caps the size of what `/changes` returns and
      -- sends the ones past the cap with an empty `diff`. Left out
      -- entirely, so that a comment on it is attempted rather than
      -- refused on the strength of a diff nobody has seen.
      -- A file with lines on neither side is a file whose diff did not
      -- arrive; one with only removals is a file this change empties,
      -- and every line of it is commentable on the old side.
      if next(lines) or next(gone) then
        map[path] = {
          old_path = change.old_path or path,
          lines = lines,
          old_pos = old_pos,
          gone = gone,
        }
      end
    end
  end
  return map
end

--- The position payload for a NEW thread on `line` of `path`, or nil
--- when the merge request's diff does not reach that line.
---
--- The new side, because you are commenting on a buffer you have
--- checked out -- but *which* fields go with it is not one answer.
--- GitLab turns a position into a "line code", and it can only do that
--- for a line it can find in the diff:
---
---   an added line   new_line alone -- there is no old line to name
---   an unchanged one BOTH lines; with only new_line GitLab answers
---                   `line_code ["can't be blank", "must be a valid
---                   line code"]` and rejects the note
---   anything else   not in the diff, and not commentable at all
---
--- `map` is `M.line_map`'s, and is optional: without it this sends what
--- it always sent, which is right for an added line and is the best
--- guess available when the diff could not be fetched.
---
--- `old_path` goes alongside `new_path` either way -- GitLab wants both,
--- and refuses the note outright if either is missing.
---
--- `first` makes it a comment on a span rather than on a line: GitLab
--- anchors a multi-line thread to the *last* line of it and describes
--- the rest in `line_range`, so `line` is where the comment sits and
--- `first` is where the selection started. Both ends have to be lines
--- of the diff -- a range half outside it is refused here rather than
--- half drawn on the page.
---
--- `side` is which file the numbers are line numbers *of*. "new" is the
--- branch as it is checked out, which is where a review is read and is
--- everything above. "old" is the revision it is being compared with,
--- read in whatever buffer is showing it |nemeton-old-side| -- and it
--- is the only way to say anything about a line the change deleted,
--- since a deleted line is in no buffer of the branch to put a cursor
--- on.
function M.position(diff_refs, path, line, map, first, side)
  local file = map and map[path]
  if side == "old" then
    -- Named on either side. The map is keyed by the path the merge
    -- request's new side has, and what is showing the old side of a
    -- file the branch renamed knows it by the name it had -- which is
    -- the only name that file has in that buffer.
    local at = path
    if not file and map then
      for new_path, one in pairs(map) do
        if one.old_path == path then
          file, at = one, new_path
          break
        end
      end
    end
    return M.old_position(diff_refs, at, line, file, first)
  end
  local pos = {
    base_sha = diff_refs.base_sha,
    start_sha = diff_refs.start_sha,
    head_sha = diff_refs.head_sha,
    position_type = "text",
    new_path = path,
    old_path = (file and file.old_path) or path,
    new_line = line,
  }
  if file then
    local was = file.lines[line]
    if was == nil then
      return nil
    end
    if was ~= true then
      pos.old_line = was
    end
    if first and first < line and file.lines[first] == nil then
      return nil
    end
  end
  if first and first < line then
    pos.line_range =
      { start = M.line_end(path, first, file), ["end"] = M.line_end(path, line, file) }
  end
  return pos
end

--- Where old line `o` is on the new side, and whether the change
--- removed it: the number for a line still there, and for one that is
--- not, the line it was taken out in front of.
---
--- Nil for a line the diff does not reach, which is most of a file: a
--- comment on one of those is refused here rather than by the forge.
local function on_new(file, o)
  if not file then
    return nil, false
  end
  if file.gone and file.gone[o] then
    return file.gone[o], true
  end
  for new, was in pairs(file.lines or {}) do
    if was == o then
      return new, false
    end
  end
  return nil, false
end

--- The position payload for a thread on the OLD side: a line of the
--- revision the merge request is measured against, which is the only
--- place a deleted line exists.
---
--- A line the change removed is `old_line` and nothing else -- there is
--- no new line to name. One it left alone is both, exactly as a comment
--- from the branch would be: it is the same line of the same file, and
--- a thread on it belongs where the reader of the branch will find it
--- rather than filed against a revision nobody has checked out.
---
--- Without a map -- the diff has not arrived -- nothing: on the new
--- side "no map" means "assume it is an added line and let GitLab
--- decide", and there is no equivalent guess here. The old line's code
--- needs the new-side number of a line that is not on the new side, and
--- only the diff knows it.
function M.old_position(diff_refs, path, line, file, first)
  local at, removed = on_new(file, line)
  if not at then
    return nil
  end
  local pos = {
    base_sha = diff_refs.base_sha,
    start_sha = diff_refs.start_sha,
    head_sha = diff_refs.head_sha,
    position_type = "text",
    new_path = path,
    old_path = (file and file.old_path) or path,
    old_line = line,
    new_line = not removed and at or nil,
  }
  if first and first < line then
    if not on_new(file, first) then
      return nil
    end
    pos.line_range = {
      start = M.line_end(path, first, file, "old"),
      ["end"] = M.line_end(path, line, file, "old"),
    }
  end
  return pos
end

--- One end of a `line_range`: a line named the way GitLab names the two
--- ends of a multi-line comment.
---
--- `type` is the side the selection was made on, and `old_line` and
--- `new_line` are there for whichever sides the line is on, exactly as
--- in the position itself.
---
--- The `line_code` is GitLab's own: the sha1 of the path and the line's
--- number on each side. It is left out when the diff could not be
--- fetched, which is the one case where its old half cannot be known --
--- GitLab stores a range without one, and the alternative is inventing
--- an identifier for a line and hoping nothing looks it up.
function M.line_end(path, line, file, side)
  if side == "old" then
    local at, removed = on_new(file, line)
    return {
      line_code = at and ("%s_%d_%d"):format(sha1.hex(path), line, at) or nil,
      type = "old",
      new_line = not removed and at or nil,
      old_line = line,
    }
  end
  local was = file and file.lines[line]
  local old = file and file.old_pos and file.old_pos[line]
  return {
    line_code = old and ("%s_%d_%d"):format(sha1.hex(path), old, line) or nil,
    type = "new",
    new_line = line,
    old_line = (was ~= nil and was ~= true) and was or nil,
  }
end

--- Seconds since the epoch for one of GitLab's timestamps, or nil for
--- anything that is not one. UTC unless it says otherwise: the REST API
--- writes a `Z`, and GraphQL and a self-hosted forge sometimes an
--- offset.
function M.epoch(iso)
  if type(iso) ~= "string" then
    return nil
  end
  local y, mo, d, h, mi, sec, rest = iso:match("^(%d+)-(%d+)-(%d+)T(%d+):(%d+):(%d+)(.*)$")
  if not y then
    return nil
  end
  -- `os.time` reads the fields as local time, which they are not; the
  -- difference between local and UTC at about that moment is what it
  -- is wrong by, asked of that moment rather than of now so that a
  -- summer timestamp read in winter is not an hour out.
  local guess = os.time({
    year = tonumber(y),
    month = tonumber(mo),
    day = tonumber(d),
    hour = tonumber(h),
    min = tonumber(mi),
    sec = tonumber(sec),
  })
  -- The UTC fields read back as local, with that moment's daylight
  -- saving: without it `os.time` takes them as standard time and the
  -- offset comes out an hour short all summer.
  local utc = os.date("!*t", guess)
  utc.isdst = os.date("*t", guess).isdst
  local at = guess + os.difftime(guess, os.time(utc))
  local sign, oh, om = rest:match("([+-])(%d%d):?(%d%d)$")
  if sign then
    local off = (tonumber(oh) * 60 + tonumber(om)) * 60
    at = sign == "+" and at - off or at + off
  end
  return at
end

--- An instant the way a person says one: the day of the week, the
--- date, the time to the second, and the zone it is in -- yours, since
--- "10:00 UTC" is a sum to do before it is a time.
function M.when(epoch)
  return epoch and os.date("%A %-d %B %Y, %H:%M:%S %Z", epoch) or nil
end

--- "2d", "4h", "12 Mar" -- how long ago a note was written.
---
--- Relative while it is recent and absolute once it is not, because the
--- two answer different questions. Under a week, what matters is
--- whether the conversation is still warm; past that, "63d" is a number
--- nobody converts back into a date, and the date is what you wanted.
---
--- `now` is epoch seconds, the present if not given (common.time).
function M.age(iso, now)
  return require("common.time").ago(iso, { now = now, date_after = 7 * 86400 })
end

-- What a line of the quoted code is drawn on, by whether the file
-- still has it. The quotation's own ground for the line it does, which
-- is most of them, and the colour a line taken away is read in for the
-- line it does not: the verdict is on the line and not on the block,
-- because the reader's question is about one line.
local WAS = {
  gone = "NemetonWas",
}
local QUOTE = "NemetonQuote"

-- What render.nvim draws a note's blocks in: this plugin's groups, so a
-- table's head is in the colour a name is and a heading takes the
-- weights `marks.setup_highlights` gives `NemetonHeading1`..`6`.
local GROUPS = {
  meta = "NemetonMeta",
  citation = "NemetonCitation",
  heading = "NemetonHeading",
  head = "NemetonAuthor",
  ok = "NemetonOk",
  math = "NemetonMath",
  rule = "NemetonMeta",
}

--- A thread as coloured lines, for the pane, the peek float and the two
--- windows that list every thread. One shape for all of them, so they
--- never drift apart.
---
--- Each line is a list of `{ text, highlight }` chunks rather than a
--- string, for two reasons. Virtual lines are drawn from exactly this
--- shape, so the in-buffer view needs no translation at all; and a note
--- is two things at once -- who said it, which you skim, and what they
--- said, which you read -- so they must not arrive as one colour.
---
--- A rail down the left rather than a box around the outside: a box has
--- to close, a closing rule has to know how wide the window is, and the
--- same thread is drawn into three windows of three different widths.
--- The rail carries the same boundary and needs no width to do it.
---
--- The first note sits against the rail and every reply to it is
--- indented, so that a line carrying two conversations reads as two
--- conversations. The rail runs unbroken through a thread; what breaks
--- it -- a blank line -- is what separates one thread from the next.
--- `opts.replaced(above, below)` -- the lines a suggestion would
--- replace, counted from the line the thread sits on. Given, a
--- suggestion is drawn as the diff it is; missing -- the overall-notes
--- window, where there is no file to read -- it is drawn as the block
--- of new lines alone.
---
--- `opts.paint(lines)` -- code, coloured: chunks per line,
--- concatenating back to the line they came from. Given, a suggestion
--- and the code the thread is about are drawn in the colours of the
--- language they are written in rather than in one colour end to end;
--- missing, they are drawn as they always were. `nemeton.syntax` is
--- what builds one.
---
--- `opts.original` -- the same, as the revision the thread was written
--- against had it, for the half of a suggestion that is what it would
--- take away. `opts.replaced` where there is none.
---
--- `opts.was` -- the code the thread is about, drawn above the first
--- note. A list of strings, or of `{ text = ..., state = ..., line = ... }`
--- where the caller knows what has become of each line -- "gone", or
--- nothing at all for the line the file still has -- and which line
--- of the file it is now, drawn in front of it -- and `covered`, for
--- the lines the thread was written over rather than the context above
--- them. `session.quoted` is what works those out.
---
--- `opts.paint_was(was)` -- the painter for that quotation, handed the
--- list whole, for the caller that can colour it better than
--- `opts.paint` can: out of the file it is quoted from, where a
--- docstring is a docstring. `opts.paint` where there is none.
---
--- `opts.width` -- how many columns the caller has to draw into, rail
--- included. Given, the notes are wrapped to fit; missing, they are
--- returned as they were written, which is what the one-line-per-thread
--- index wants.
---
--- `opts.edge = true` -- `opts.width` is a window's own width rather
--- than the most a window sized to its contents may grow to, so what
--- is ruled across the block -- the rule under the quotation -- runs
--- to the window's edge rather than to the band's.
---
--- `opts.bare = true` -- the words alone, without the head or the
--- rail: markdown that is not a conversation (`M.prose`).
---
--- `opts.wrap_code = false` -- keep the blocks whose meaning is in
--- their columns at the width they were written, wrapping only the
--- prose. For the caller drawing into a real window, where a line too
--- long to fit is scrolled to rather than lost.
function M.render(thread, opts)
  opts = opts or {}
  local out = {}
  -- The width a line of this thread may reach. The window is one half
  -- of it; `config.comments.wrap` is the other -- prose set across a
  -- 200-column editor is prose nobody's eye can get back from the end
  -- of a line to the start of the next -- and the narrower of the two
  -- wins.
  local limit = opts.width
  if limit and config.comments.wrap then
    limit = math.min(limit, config.comments.wrap)
  end
  -- ...and the width a line of *code* may reach, which is not the same
  -- question. A sentence broken at a space is the same sentence; a
  -- fence, a ruled table and the two halves of a suggestion mean what
  -- they mean by their columns, and folding one at the edge of a narrow
  -- window destroys the thing being shown. So a caller with somewhere
  -- for a long line to go -- a real window, which can be scrolled
  -- sideways -- says `wrap_code = false` and gets the code as it was
  -- written while the prose still fits. `false` rather than nil,
  -- because nil is the caller that did not ask.
  local code = limit
  if opts.wrap_code == false then
    code = false
  end
  -- The rail is the one part of a thread that is a colour before it is
  -- anything else -- it runs the height of the block and carries no
  -- words -- so it is where the state goes: unsent, settled, or still
  -- owed an answer. The resolved colour rather than the dim one it used
  -- to be: "settled" is a verdict, and it is the same green the tick at
  -- the end of the first line is drawn in and the same the ground under
  -- the block is tinted towards.
  local rail = {
    config.comments.rail .. " ",
    thread.draft and "NemetonDraft" or (thread.resolved and "NemetonResolved" or "NemetonSignOpen"),
  }
  -- A resolved thread is history: it is dimmed whole, and the tick is
  -- the only part of it that keeps a colour of its own.
  local body_hl = thread.resolved and "NemetonMeta" or "NemetonThread"

  -- A reply is indented under the note it answers. Two threads on one
  -- line are drawn one after the other, and without this the second
  -- thread's opening note and the first thread's third reply arrive in
  -- the same shape: the reviewer has to read both to find out which
  -- argument they are in. The first note of a thread starts at the
  -- rail, every answer to it is set in.
  local indent = config.comments.reply_indent or ""
  local mark = config.comments.reply_mark or ""

  -- The box a suggestion is drawn in. U+256D and friends.
  local BOX = { "╭", "╮", "╰", "╯", "─", "│" }

  --- What goes on the top rule: the fence's own word, and the span it
  --- covers.
  ---
  --- `-1 +0` is the whole of what the fence said that the block under
  --- it does not -- how much of the file this would replace, counted
  --- from the line the thread sits on. The red half shows those lines
  --- where there is a file to read them out of; where there is not --
  --- the every-thread window, a thread on a file the branch has since
  --- deleted -- the two numbers are the only thing saying how far the
  --- change reaches.
  local function label(block)
    return (" suggestion -%d +%d "):format(block.above or 0, block.below or 0)
  end

  --- A suggestion: the lines it would take away, then the lines it
  --- would put there, inside a box. Drawn here rather than by
  --- render.nvim, which has never heard of one: `ctx` is the pieces
  --- `render.draw` draws with, so it sits behind the same rail and bars.
  ---
  --- The fence itself is not drawn. ```suggestion:-1+0 is not something
  --- anybody wrote to be read -- it is markup GitLab invented so that a
  --- button on the page can apply the block, and the block underneath
  --- already says everything it says. What it *did* do was mark where
  --- the code started and stopped, and that is what the box is for: the
  --- two halves of a diff are two bands, and a band with a ragged right
  --- edge in the middle of a paragraph is a stain rather than a block.
  --- Every line padded to the same width inside a rule, and the
  --- suggestion is a thing on the page with a shape.
  local function suggestion(ctx, lead, block)
    -- What the suggestion would take away, as the revision it was
    -- written against had it. The file as it is now is the fallback and
    -- not the answer: a suggestion posted last week against a line
    -- edited since would otherwise draw the edit as the thing it
    -- replaces, and show a diff that never happened.
    local gone = (opts.original and opts.original(block.above, block.below))
      or (opts.replaced and opts.replaced(block.above, block.below))
      or {}
    local gone_colours = opts.paint and opts.paint(gone) or {}
    local new_colours = opts.paint and opts.paint(block.lines) or {}
    if not config.comments.suggest_box then
      -- What it was before there was a box: the fence as GitLab wrote
      -- it, and the two halves under it.
      ctx.body(lead, block.fence, "NemetonMeta", nil, nil, code)
      for j, l in ipairs(gone) do
        ctx.body(lead, l, "NemetonRemoved", "- ", gone_colours[j], code, "NemetonSuggestOld")
      end
      for j, l in ipairs(block.lines) do
        ctx.body(lead, l, "NemetonAdded", "+ ", new_colours[j], code, "NemetonSuggestNew")
      end
      if block.close then
        ctx.body(lead, block.close, "NemetonMeta", nil, nil, code)
      end
      return
    end

    -- Two columns of the box and two of the sign in front of the code.
    local room = code and (code - vim.fn.strdisplaywidth(lead) - 4)
    local rows, inner = {}, 0
    local function half(lines, colours, sign, hl, band)
      for j, l in ipairs(lines) do
        for k, piece in ipairs(draw.pieces(l, colours[j], room)) do
          local marker = k > 1 and "  " or sign
          table.insert(rows, { piece = piece, marker = marker, hl = hl, band = band })
          inner = math.max(inner, vim.fn.strdisplaywidth(marker .. piece.text))
        end
      end
    end
    -- What it would replace, above what it would put there: a
    -- suggestion is a diff, and half a diff is a block of code with
    -- nothing to compare it to.
    half(gone, gone_colours, "- ", "NemetonRemoved", "NemetonSuggestOld")
    half(block.lines, new_colours, "+ ", "NemetonAdded", "NemetonSuggestNew")
    if #rows == 0 then
      return
    end

    -- The label goes on the top rule where there is room for it, and a
    -- box too narrow to name is still a box.
    local said = label(block)
    local wide = vim.fn.strdisplaywidth(said)
    local top = inner >= wide + 1 and (BOX[5] .. said .. BOX[5]:rep(inner - wide - 1))
      or BOX[5]:rep(inner)
    local top_rule = ctx.front(lead)
    table.insert(top_rule, { BOX[1] .. top .. BOX[2], "NemetonMeta" })
    ctx.emit(top_rule)
    for _, row in ipairs(rows) do
      -- The rules are not on the band. Everywhere else in a
      -- conversation a band is the line, edge to edge, because there is
      -- nothing else on the line to say where it ends; here the box
      -- says it, and red running out through the rule and on to the
      -- right-hand side of the window is the colour escaping the thing
      -- that was drawn to hold it. So the rules stand on the
      -- conversation's own ground and the half of the diff is what is
      -- between them -- which is what `line.contained` tells the two
      -- shading passes, since both of them would otherwise take a band
      -- on a line to be the ground of the whole line.
      local line = ctx.front(lead)
      table.insert(line, { BOX[6], "NemetonMeta" })
      -- The `+` and the `-` are on the band and nothing else: they are
      -- not code, and the band's own foreground is the colour the whole
      -- half used to be drawn in.
      table.insert(line, { row.marker, row.band })
      for _, run in ipairs(row.piece.runs or { { row.piece.text } }) do
        table.insert(
          line,
          { run[1], { row.band, run[2] or row.hl }, ref = run.ref, style = run.style }
        )
      end
      -- The band reaches the closing rule: padded, so it is a rectangle
      -- inside the box rather than a strip with a ragged end in it.
      local pad = inner - draw.measure(line) + vim.fn.strdisplaywidth(lead) + 1
      if pad > 0 then
        table.insert(line, { (" "):rep(pad), row.band })
      end
      table.insert(line, { BOX[6], "NemetonMeta" })
      line.contained = true
      ctx.emit(line)
    end
    local bottom_rule = ctx.front(lead)
    table.insert(bottom_rule, { BOX[3] .. BOX[5]:rep(inner) .. BOX[4], "NemetonMeta" })
    ctx.emit(bottom_rule)
  end

  -- What the thread is *about*. Drawn above the first word anybody
  -- said, because it is what they were looking at when they said it.
  --
  -- A comment is half of a pair, and the code is the half that moves:
  -- somebody pushes, or you edit the file while you are reading it, and
  -- the note is still on line 42 while line 42 has come to say
  -- something else. Which is why the caller decides what goes here --
  -- the lines as they are, or the lines as they were.
  --
  -- On a band of its own, and with nothing written in front of it: this
  -- is a quotation of the file, and a label saying so is a word to read
  -- before every line of it. A background says it before anything is
  -- read, and leaves the code starting where code starts.
  --
  -- Every line padded to the width of the longest, so the band is a
  -- block rather than a ragged edge -- the same trick the ground under
  -- the whole conversation plays, at the width of what is on it rather
  -- than of the editor.
  --
  -- And in the colours of its language, with the same painter the
  -- suggestion under it gets: it is the same code, out of the same
  -- file, and code drawn in one colour end to end next to a suggestion
  -- drawn in its own is a before and an after that do not look like
  -- the same language. Painted whole rather than a line at a time, for
  -- the reason a suggestion is -- a string that opens on one line and
  -- closes on the next parses as neither of them on its own.
  if opts.was and #opts.was > 0 then
    -- One space inside the band on each side: text against the edge of
    -- a colour reads as text that has been cut off.
    local room = code and (code - vim.fn.strdisplaywidth(rail[1]) - 2)
    -- A line of the quotation is its text and, where the caller worked
    -- them out, whether the file still has it and which line of the
    -- file it is now. A plain string is the caller that had nothing to
    -- compare against.
    local texts, states, numbers, covered = {}, {}, {}, {}
    local digits = 0
    for i, line in ipairs(opts.was) do
      texts[i] = type(line) == "table" and line.text or line
      states[i] = type(line) == "table" and line.state or nil
      numbers[i] = type(line) == "table" and line.line or nil
      covered[i] = type(line) == "table" and line.covered or nil
      if numbers[i] and config.comments.quote_numbers ~= false then
        digits = math.max(digits, #tostring(numbers[i]))
      end
    end
    -- The line numbers, in a column of their own inside the band. The
    -- quotation is read to find the code out on the file, and a number
    -- is what the file is found by; a line that has gone is under no
    -- number, and a line wrapped in here is one line out there. Only
    -- where a caller knew them -- the every-thread window read with no
    -- file open has nothing to count from.
    local gutter = digits > 0 and (digits + 1) or 0
    if room then
      room = room - gutter
    end
    local colours = (opts.paint_was and opts.paint_was(opts.was))
      or (opts.paint and opts.paint(texts))
      or {}
    -- The lines the thread was written over, told from the context
    -- above them by a bar inside the band, in the colour the code
    -- window marks the same lines with while the thread is read: the
    -- quotation and the gutter out there are one span said twice.
    local span = config.comments.quote_span
    span = span and span ~= "" and span or nil
    local span_hl = thread.draft and "NemetonDraft"
      or (thread.resolved and "NemetonResolved" or "NemetonSignOpen")
    local band, widest = {}, 0
    for i, text in ipairs(texts) do
      local hl = WAS[states[i]] or QUOTE
      for j, piece in ipairs(draw.pieces(text, colours[i], room)) do
        piece.band = hl
        piece.covered = covered[i]
        piece.number = j == 1 and numbers[i] or nil
        table.insert(band, piece)
        widest = math.max(widest, vim.fn.strdisplaywidth(piece.text))
      end
    end
    for _, piece in ipairs(band) do
      local line = {
        { rail[1], rail[2] },
        (span and piece.covered) and { span, { piece.band, span_hl } } or { " ", piece.band },
      }
      if gutter > 0 then
        local n = piece.number and tostring(piece.number) or ""
        table.insert(line, { (" "):rep(digits - #n) .. n .. " ", { piece.band, "LineNr" } })
      end
      for _, run in ipairs(piece.runs or { { piece.text } }) do
        -- The language's colour on the line's band, or the band alone
        -- for what the language had no colour for -- which on a line
        -- that has not moved is text in the colour text is, and on one
        -- that has is the colour of the verdict.
        table.insert(line, { run[1], run[2] and { piece.band, run[2] } or piece.band })
      end
      local pad = widest - vim.fn.strdisplaywidth(piece.text) + 1
      table.insert(line, { (" "):rep(pad), piece.band })
      table.insert(out, line)
    end
    -- A rule under the band, between the file and the first thing
    -- anybody said about it. The band already says "this is the file";
    -- the rule says where the file stops, which on a quotation that
    -- ends in a line of code and a note that opens with a name on a
    -- band of its own was two colours meeting with nothing to say
    -- which side was which. Across the whole window where there is
    -- one -- a seam is drawn from edge to edge, and one as wide as the
    -- longest line of code above it stops wherever that line did --
    -- and the width of the band where the window is sized to what is
    -- in it and a rule to the edge would be what sized it.
    local rule = config.comments.quote_rule
    if rule and rule ~= "" then
      local across = widest + gutter + 2
      if opts.edge and opts.width then
        across = math.max(opts.width - vim.fn.strdisplaywidth(rail[1]), across)
      end
      table.insert(out, { { rail[1], rail[2] }, { rule:rep(across), "NemetonMeta" } })
    end
  end

  -- One entry per thread rather than the whole argument: an index of
  -- what has been said is read to decide what to open, and the answers
  -- to a note are read after it is opened. The heading carries what a
  -- list needs and the block does not -- where the thread sits, and
  -- whether it is over in so many words rather than in a tick.
  local notes = opts.summary and { thread.notes[1] } or thread.notes

  -- Where a push changed the code this is about, said in the thread
  -- at the moment it happened, the way the forge's page says it: the
  -- answers above it were about the code as it was, the ones under it
  -- about the code as it is. The commit a reference like any other --
  -- `<C-]>` follows it, `K` reads it -- because "changed" is a question
  -- before it is an answer, and what the push did is the answer.
  local events = {}
  local change = not opts.summary and config.comments.changed and thread.changed
  local function changed_line()
    local line = { { rail[1], rail[2] } }
    table.insert(out, { { config.comments.rail, rail[2] } })
    table.insert(line, { config.comments.changed .. " the code changed since", "NemetonMeta" })
    local sha = change.commit
    if sha then
      table.insert(line, { ", in ", "NemetonMeta" })
      table.insert(
        line,
        { sha:sub(1, 8), "NemetonCommit", ref = { kind = "commit", text = sha, sha = sha } }
      )
    elseif change.version then
      table.insert(line, { (", in version %d"):format(change.version), "NemetonMeta" })
    end
    local age = M.age(change.at)
    if age then
      table.insert(
        line,
        { " · " .. age, "NemetonMeta", ref = { kind = "stamp", written = change.at } }
      )
    end
    table.insert(out, line)
  end
  if change then
    table.insert(events, { at = change.at, draw = changed_line })
  end

  -- Where an issue was filed to follow this up, said the same way and
  -- at the same kind of moment: the argument went on there, and the
  -- issue a reference like one written in a comment, to follow and to
  -- read the title of. Where filing it is what resolved the thread it
  -- says so, in the resolved colour: that tick is not "answered".
  local follow_glyph = not opts.summary and config.comments.followed
  for _, f in ipairs(follow_glyph and thread.followed or {}) do
    table.insert(events, {
      at = f.at,
      draw = function()
        local line = { { rail[1], rail[2] } }
        table.insert(out, { { config.comments.rail, rail[2] } })
        table.insert(line, {
          (f.resolved and "✓" or follow_glyph) .. " ",
          f.resolved and "NemetonResolved" or "NemetonMeta",
        })
        table.insert(line, { (f.by or "somebody") .. " filed ", "NemetonMeta" })
        table.insert(line, { f.ref, "NemetonLink", ref = { kind = "issue", text = f.ref } })
        table.insert(line, {
          " to follow this up" .. (f.resolved and ", which resolved it" or ""),
          f.resolved and "NemetonResolved" or "NemetonMeta",
        })
        local age = M.age(f.at)
        if age then
          table.insert(
            line,
            { " · " .. age, "NemetonMeta", ref = { kind = "stamp", written = f.at } }
          )
        end
        table.insert(out, line)
      end,
    })
  end
  table.sort(events, function(a, b)
    return (a.at or "") < (b.at or "")
  end)

  for i, note in ipairs(notes) do
    -- A note with no time is one being written now, after all of them.
    while events[1] and i > 1 and (events[1].at or "") < (note.created_at or "~") do
      table.remove(events, 1).draw()
    end
    -- Where this note starts, so that every line of it can be marked as
    -- an answer once it is drawn -- and so that every line of it can
    -- say which note it is, which is what a window acting on "the
    -- comment under the cursor" looks up. An indent and an arrow were the whole
    -- of what said so, and both are two characters at the start of a
    -- line -- the one place the eye is not when it is reading the line
    -- above. A ground says it before the line is read at all.
    -- Every line of a reply, its heading included, carries the rail and
    -- then the indent -- so the rail stays a straight edge and the
    -- nesting happens inside it. The line the reply opens with spends
    -- that indent on the mark instead: the indent is what holds the
    -- shape, the mark is what names it.
    local lead = opts.bare and "" or i > 1 and (rail[1] .. indent) or rail[1]
    if i > 1 then
      -- The rail alone, unpadded: a separator that carries a trailing
      -- space is trailing whitespace in the two windows that are real
      -- buffers.
      table.insert(out, { { config.comments.rail, rail[2] } })
    end
    -- Where the answer itself starts, which is *after* the line that
    -- separates it from what it answers. That line is the gap between
    -- two notes and belongs to the thread: it is one character wide, so
    -- an answer's ground laid on it has nothing to be set in from and
    -- reaches the second column, where on every other line of the
    -- answer the thread's own ground is.
    local opened = #out + 1
    -- Who said it and when, on a band of its own inside the block.
    --
    -- A note is two things read two ways -- a line of bookkeeping that
    -- is skimmed, and a thing somebody said that is read -- and they
    -- were told apart by colour alone: a name in the title colour, a
    -- date in the comment colour, and then the words. In a thread with
    -- four answers in it that is four places the eye has to find by
    -- reading. A band finds them without being read, which is the whole
    -- of what a heading is for.
    --
    -- In the one-line index too, where each entry is a heading and then
    -- the comment under it: the same two things read the same two ways,
    -- and there the band does a second job -- it says where one entry
    -- ends and the next begins, which a blank line alone says quietly.
    -- A reply's head is on a band of its own, because a reply's body is
    -- on a ground of its own: the head of one drawn on the thread's
    -- band would be darker than the words under it, which is a heading
    -- upside down.
    -- ...and a band under the head as well, where it is asked for. Off
    -- by default, and for the reason a band is worth having at all: a
    -- thread with an answer and a suggestion in it already carries the
    -- block's ground, the answer's ground, the code it was written
    -- against and both halves of the diff, and a heading on top of
    -- those is a sixth background in a dozen lines. Of all of them the
    -- head is the one whose foreground already says what it is -- a
    -- name in the title colour, a date in the comment colour, and prose
    -- under both.
    --
    -- A reply's head takes the answer's band, because a reply's body
    -- sits on the answer's ground: the head of one drawn on the
    -- thread's band would be darker than the words under it, which is a
    -- heading upside down.
    local band = config.comments.head_band
      and (
        i > 1 and (thread.resolved and "NemetonHeadReplySettled" or "NemetonHeadReply")
        or (thread.resolved and "NemetonHeadSettled" or "NemetonHead")
      )
    --- `group`, on the heading's band where there is one.
    local function on_band(group)
      return band and { band, group } or group
    end
    local head = {
      { i > 1 and (rail[1] .. mark) or lead, on_band(rail[2]) },
      { note.author, on_band("NemetonAuthor") },
    }
    -- ...and, on a comment that is on its way to the forge, that it is.
    -- The one thing in a head that is about this second rather than
    -- about when something was said: it is here between the keypress
    -- and the answer, and then the refresh takes it away. Never spared
    -- on a narrow window, because a mark that is dropped exactly when
    -- there is least room is a mark that is missing when it is being
    -- looked for.
    if note.sending and config.comments.sending then
      table.insert(head, { " · " .. config.comments.sending, on_band("NemetonSending") })
    end
    -- Which pieces of it can be spared, in the order they can be, for a
    -- window too narrow to hold the whole line. A head cannot wrap --
    -- it is a name, a date and a state, and a date on a line of its own
    -- says nothing -- so what does not fit has to go.
    local spare = {}
    local age = M.age(note.created_at)
    if age then
      table.insert(head, { " · " .. age, on_band("NemetonMeta") })
      spare[2] = #head
    end
    -- ...and the commit it was said against, which is the other half of
    -- when. A review comment is about code at a moment: eight digits
    -- say which push it was written on, and `git show` on them says
    -- what it said then. The push current when it was written, where
    -- the versions have been fetched (`attach_commits`); the note's
    -- position otherwise, which is the last push its line survived and
    -- the right answer only for one written since -- and the thread's
    -- where the note has none, which is what an older GitLab gives.
    local sha = config.comments.head_commit and (note.commit or note.head_sha or thread.head_sha)
    if sha then
      table.insert(head, { " · " .. sha:sub(1, 8), on_band("NemetonMeta") })
      -- The first thing dropped: it is the finest-grained fact on the
      -- line and the one a narrow window can most afford to lose, and
      -- the date above it still says roughly when.
      spare[1] = #head
    end
    if i == 1 and opts.summary and thread.path then
      table.insert(head, { " · ", on_band("NemetonMeta") })
      table.insert(head, {
        thread.line and ("%s:%d"):format(thread.path, thread.line) or thread.path,
        on_band("NemetonPath"),
      })
    end
    if note.draft or (i == 1 and thread.draft) then
      table.insert(head, { " · unsent", on_band("NemetonDraft") })
    end
    if i == 1 and thread.resolved then
      table.insert(
        head,
        opts.summary and { " · ✓ resolved", on_band("NemetonResolved") }
          or { "  ✓", on_band("NemetonResolved") }
      )
      -- ...and in a list, where the thread is one line, what resolved
      -- it when that was an issue: the line is all of it that is read.
      local by = nil
      for _, f in ipairs(opts.summary and thread.followed or {}) do
        by = f.resolved and f.ref or by
      end
      if by then
        table.insert(head, { " in " .. by, on_band("NemetonResolved") })
      end
    end
    if i == 1 and opts.summary and #thread.notes > 1 then
      -- How much of the argument is not on the screen. A thread with
      -- answers in it is a thread to open; one with none is one you
      -- have read by reading this line.
      table.insert(head, {
        ("  +%d"):format(#thread.notes - 1),
        on_band(thread.resolved and "NemetonMeta" or "NemetonSignOpen"),
      })
    end
    -- ...and now it is trimmed to the room there is. The commit goes
    -- first, then the date; the name is cut only when dropping both was
    -- not enough, because a note nobody is named on is not a note. The
    -- state on the end -- the tick, the "unsent" -- is never dropped:
    -- it is three columns, and it is what the head is read for.
    if limit then
      local function measured()
        local w = 0
        for _, chunk in ipairs(head) do
          w = w + vim.fn.strdisplaywidth(chunk[1])
        end
        return w
      end
      for _, at in ipairs({ spare[1], spare[2] }) do
        if measured() <= limit then
          break
        end
        head[at][1] = ""
      end
      local over = measured() - limit
      if over > 0 then
        local room = vim.fn.strdisplaywidth(head[2][1]) - over
        head[2][1] = room > 0 and draw.fit(head[2][1], room) or ""
      end
    end
    -- What the head says in a word -- "2d", eight digits of a sha -- is
    -- said whole in the float `who.lua` opens over that word: the time
    -- over the age, the commit over the sha. Two answers and not one
    -- float of both, because the commit's is a page of its own -- the
    -- message, the files -- and the question asked of the age is only
    -- ever "when".
    if spare[2] and note.created_at then
      head[spare[2]].ref = { kind = "stamp", written = note.created_at }
    end
    if spare[1] then
      head[spare[1]].ref = {
        kind = "stamp",
        sha = sha,
        pushed = sha == note.commit and note.pushed_at or nil,
      }
    end
    if not opts.bare then
      table.insert(out, head)
    end

    -- What was said, as the markdown it was written in rather than as
    -- the characters it was typed with: `nemeton.markdown` decides what
    -- each block is and render.nvim draws it as the thing it is --
    -- behind the rail, in the thread's colour and this plugin's groups,
    -- with a suggestion the one block drawn here.
    local c = config.comments
    vim.list_extend(
      out,
      draw.blocks(markdown.blocks(vim.split(note.body or "", "\n", { plain = true })), {
        width = limit,
        code = code,
        -- A table to the window rather than to the prose's measure: its
        -- cells wrap to fit the pane, and a column is never narrower
        -- than its longest word -- a table that cannot fit so runs past
        -- the edge, where the window is scrolled to it.
        tables = opts.width,
        table_floor = "word",
        lead = lead,
        lead_hl = rail[2],
        hl = body_hl,
        groups = GROUPS,
        glyphs = { bullets = c.bullets, tasks = c.tasks, citation = c.citation or "" },
        inline = function(text)
          return markdown.inline(M.emoji(text))
        end,
        custom = function(block, ctx, left)
          if block.kind ~= "suggestion" then
            return false
          end
          suggestion(ctx, left, block)
          return true
        end,
      })
    )
    -- ...and what people said back without saying anything, under it.
    --
    -- A row of pictures with a count beside each, in the order they
    -- were first given, which is GitLab's own order and the order the
    -- page a comment was written on shows them in. Yours are drawn in
    -- a colour of their own: the key that adds one takes it back, so
    -- which of them are yours is what says what the key will do.
    --
    -- No names. Who reacted is a hover on the web page, and a hover in
    -- here too (`nemeton.who`): each picture carries them beside the
    -- chunk, the way a link carries where it goes, and a review is
    -- read for what people wrote, not for who thumbed it.
    if config.comments.reactions and note.reactions and #note.reactions > 0 then
      local row = { { lead, rail[2] } }
      for n, given in ipairs(note.reactions) do
        local picture = M.emoji(":" .. given.name .. ":")
        if n > 1 then
          table.insert(row, { "  ", "NemetonReaction" })
        end
        table.insert(row, {
          ("%s %d"):format(picture, given.count),
          given.mine and "NemetonReactionMine" or "NemetonReaction",
          ref = { kind = "reaction", name = given.name, who = given.who, mine = given.mine },
        })
      end
      table.insert(out, row)
    end
    -- Which note each line of it belongs to, on the line rather than in
    -- it: a field beside the chunks is invisible to everything that
    -- walks them with `ipairs`, and what draws a conversation walks
    -- them a great deal. The head included -- it is the line a reader
    -- is most likely to be standing on when they decide to rewrite what
    -- is under it.
    for j = opened, #out do
      out[j].note = note
    end
    if i > 1 then
      for j = opened, #out do
        out[j].reply = true
        -- ...and how much of the front of it is not the answer: the
        -- rail, which belongs to the thread and runs the height of it.
        -- An answer set in from the rail is a panel inside the block
        -- rather than a stripe across it, and the rail stays the one
        -- unbroken edge it is there to be.
        out[j].inset = #rail[1]
      end
    end
  end
  for _, event in ipairs(events) do
    event.draw()
  end
  return out
end

--- A description -- of a merge request, of an issue -- drawn as the
--- page draws it, the way a note is: links as their words with where
--- they go kept for `<C-]>`, tables ruled, headings without their
--- hashes. The same drawing and not a second one, so that what a
--- comment can say a description says the same way. `width` as for
--- `M.render`; the code keeps the columns it was written in.
function M.prose(text, width)
  return M.render(
    { notes = { { body = text } } },
    { bare = true, width = width, wrap_code = false }
  )
end

--- The same lines as plain strings, plus the highlights to paint over
--- them -- for the two surfaces that are real buffers rather than
--- virtual text. Rows are 0-based and offset by `first_row`; columns are
--- byte offsets, which is what extmarks want.
---
--- ...and third, where each of the things a comment points at ended up:
--- `{ row, col, end_col, ref }`, which is what `nemeton.follow` looks
--- the cursor up in. Nothing draws them -- they are already drawn, in
--- the colour of a reference -- and nothing has to ask for them.
function M.flatten(rendered, first_row)
  local lines, hls, refs = {}, {}, {}
  for i, chunks in ipairs(rendered) do
    local text = ""
    for _, chunk in ipairs(chunks) do
      if chunk.ref then
        table.insert(refs, {
          row = (first_row or 0) + i - 1,
          col = #text,
          end_col = #text + #chunk[1],
          ref = chunk.ref,
        })
      end
      if chunk[2] or chunk.style then
        -- A chunk asking for a band behind a colour comes out as two
        -- highlights over the same bytes, the band first: extmarks are
        -- composed rather than replaced, so what is drawn is the band's
        -- background with the colour's foreground on it. In the windows
        -- that draw a conversation as virtual lines the same pair is
        -- resolved differently -- see `marks.shade` -- because virtual
        -- text has one ground for the whole block and a chunk cannot
        -- punch a hole in it.
        local function over(group)
          table.insert(hls, {
            row = (first_row or 0) + i - 1,
            col = #text,
            end_col = #text + #chunk[1],
            hl = group,
          })
        end
        for _, group in ipairs(type(chunk[2]) == "table" and chunk[2] or { chunk[2] }) do
          over(group)
        end
        -- ...and the weight last of all: a group that says a word is
        -- bold says nothing about what colour it is, and going on top
        -- of the colour is what leaves the colour alone.
        for _, group in ipairs(chunk.style or {}) do
          over(group)
        end
      end
      text = text .. chunk[1]
    end
    table.insert(lines, text)
  end
  return lines, hls, refs
end

--- The title and description of an issue filed to follow up `thread`
--- on `mr`, as GitLab's own "create issue to resolve thread" writes
--- them: an issue that reads the same whichever of the two filed it is
--- one nobody has to wonder about. `url` is the opening comment's link.
function M.follow_up(mr, thread, url)
  local first = thread.notes[1]
  local others = #thread.notes - 1
  local head = ("- [ ] @%s started a [discussion](%s):"):format(first.author, url)
  if others > 0 then
    head = head .. (" (+%d comment%s)"):format(others, others == 1 and "" or "s")
  end
  local quote = {}
  for _, line in ipairs(vim.split(vim.trim(first.body), "\n", { plain = true })) do
    table.insert(quote, line == "" and "    >" or ("    > " .. line))
  end
  local description = ("The following discussion from !%d should be addressed:\n\n%s\n\n%s"):format(
    mr.iid,
    head,
    table.concat(quote, "\n")
  )
  return ('Follow-up from "%s"'):format(mr.title or ("!" .. mr.iid)), description
end

return M
