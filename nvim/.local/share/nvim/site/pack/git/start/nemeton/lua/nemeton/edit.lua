-- Acting on a thread that is already there: answering it, rewriting one
-- of its comments, deleting one.
--
-- Its own module because every surface that shows a conversation needs
-- these and none of them owns the others -- a thread on a line is
-- answered from the buffer, the same thread from the window that lists
-- them all, and the part in the middle is the same every time.

local compose = require("nemeton.compose")
local config = require("nemeton.config")
local emoji = require("nemeton.emoji")
local glab = require("nemeton.glab")
local prompt = require("nemeton.prompt")
local session = require("nemeton.session")
local threads = require("nemeton.threads")

local M = {}

-- The composers open on a posted or unsent comment, by which one: a
-- comment deleted while its rewrite is still being written leaves a
-- window whose send has nothing to land on, and whose words would be
-- refused by the forge after they had been typed.
local editing = {}

local function key(thread, note)
  return ((note.draft or thread.draft) and "draft:" or "note:") .. tostring(note.id)
end

--- What `thread` hangs off: the issue it was drawn from, which says so
--- by carrying itself as `on`, or else the merge request under review.
---
--- Carried by the thread rather than passed beside it, because every
--- one of these verbs is reached from a window that holds a thread and
--- nothing else -- and a thread is the one thing that window cannot
--- confuse with another.
---
--- An issue refetches and draws a comment on its way through functions
--- of its own -- `refetch`, `show_sending` -- since it is not
--- `session.current` and none of the session's drawing is its; it says
--- what it is called (`label`, `noteable`); and `drafts = false`,
--- because GitLab keeps no unsent comments on an issue.
local function on(thread)
  return thread and thread.on or session.current
end

--- How the composer's title names it: `!7`, or `#12`.
local function named(subject)
  return subject.label or ("!%d"):format(subject.iid)
end

--- The endpoint's noun for it: the number of a merge request, or the
--- path of anything else (`glab.noteable`).
local function at(subject)
  return subject.noteable or subject.iid
end

local function refresh(subject, after)
  if subject.refetch then
    return subject.refetch(after)
  end
  return session.refresh(after)
end

--- What a write that came back a failure does, for whatever it was a
--- write to: says so, and asks the forge anyway -- `session.refused`'s
--- reason, which is that a call can land and still come back an error.
local function refused(subject, said, err)
  if subject.refetch then
    session.notify(said .. ": " .. tostring(err), vim.log.levels.ERROR)
    subject.refetch()
    return
  end
  session.refused(said, err)
end

local function sending(subject, what)
  if subject.show_sending then
    return subject.show_sending(what)
  end
  return session.sending(what)
end

--- Whether the thing a key was pressed on is still on its way to the
--- forge, said out loud.
---
--- A comment drawn while it is being posted |nemeton-sending| is a
--- comment the forge has never heard of: there is no id to reply to,
--- resolve, rewrite, delete or react to, and a call built out of the
--- one this plugin invented would come back a 404 with a confusing
--- message on it. The answer is a second's wait, so that is what it
--- says.
local function in_flight(thread, note)
  if not ((note and note.sending) or (thread and thread.sending)) then
    return false
  end
  session.notify("that comment is still on its way to the forge", vim.log.levels.WARN)
  return true
end

--- The lines a thread is about as the branch has them now, and the
--- language they are in: what the composer's `suggest` key drops in,
--- the same as for a comment being written for the first time. Out of
--- the buffer where the file is open, because that is what you are
--- looking at, and off the disk otherwise -- an edit is as often made
--- from the window that lists every thread as from the code. Nothing
--- for a thread on the old side, which is code the branch has nothing
--- to patch, nor for one about no line at all.
local function code_of(thread)
  local mr = on(thread)
  if not (thread.path and thread.line) or thread.side == "old" then
    return nil
  end
  local full = mr.root .. "/" .. thread.path
  local first = thread.first_line or thread.line
  local bufnr = vim.fn.bufnr(full)
  local lines
  if bufnr ~= -1 and vim.api.nvim_buf_is_loaded(bufnr) then
    lines = vim.api.nvim_buf_get_lines(bufnr, first - 1, thread.line, false)
  else
    local ok, all = pcall(vim.fn.readfile, full)
    lines = ok and vim.list_slice(all, first, thread.line) or {}
  end
  if #lines == 0 then
    return nil
  end
  local syntax = require("nemeton.syntax")
  return lines, bufnr ~= -1 and syntax.of_buf(bufnr) or syntax.of_path(thread.path)
end

--- `after` is what the window this was pressed in does with itself
--- once the forge has been asked again: the comments window stays open
--- over the list it just changed, and a list that still has the note
--- in it is a window that has to be refetched by hand to be believed.
local function write(thread, note, after)
  local mr = on(thread)
  local suggest, lang = code_of(thread)
  editing[key(thread, note)] = compose.open({
    suggest = suggest,
    lang = lang,
    title = ("%s  edit %s"):format(
      named(mr),
      (note.draft or thread.draft) and "the comment you have not sent"
        or (note.author .. "'s comment")
    ),
    body = note.body,
    on_submit = function(body)
      if body == vim.trim(note.body) then
        session.notify("unchanged")
        return
      end
      -- The new words on the note straight away, marked as not yet the
      -- forge's: a rewrite is a round trip, and a comment that goes on
      -- saying the old thing for half a second is a keypress you cannot
      -- tell worked.
      local sent = sending(mr, { body = body, note_id = note.id, author = note.author })
      local function done(data, err)
        if not data then
          sent(false)
          refused(mr, "could not edit", err)
          return
        end
        session.notify("edited")
        sent(true)
        refresh(mr, after)
      end
      -- An unsent comment lives at its own endpoint until it is sent --
      -- a whole thread of one, or a reply folded into somebody else's --
      -- and the line it was written against goes back with the new
      -- text, because GitLab keeps only the position the update
      -- carries. A posted note keeps its own.
      if note.draft or thread.draft then
        glab.update_draft(mr.root, mr.iid, note.id, body, note.position, done)
      else
        glab.update_note(mr.root, at(mr), note.id, body, done)
      end
    end,
  })
end

--- An unsent comment is yours by definition: GitLab shows nobody else
--- a draft.
local function rewrite(thread, note, after)
  if in_flight(thread, note) then
    return
  end
  if note.draft or thread.draft then
    return write(thread, note, after)
  end
  M.if_theirs(on(thread), note.author, "This comment", function()
    write(thread, note, after)
  end)
end

--- The confirmation, as one replaceable function: deleting a comment
--- is the only thing in this plugin that cannot be undone -- GitLab
--- keeps no copy and neither do we -- and the suite has to be able to
--- answer a prompt that a headless Neovim cannot see.
---
--- common.confirm rather than `vim.ui.select`: behind the hook a
--- question is two rows in whatever picker the user has, fzf for "Delete
--- this comment?", where one key would do. Nor `vim.fn.confirm`, a
--- modal on the command line, where nothing else in this plugin is
--- drawn. "Cancel" is first, so the reflex `<CR>` is the harmless answer.
---
--- `verb` is the other answer, "Delete" unless said: the merge request
--- window asks the same way before it merges or closes anything.
function M.confirm(question, done, verb)
  verb = verb or "Delete"
  require("common.confirm").ask(question, function(index)
    done(index == 2)
  end, { choices = { "Cancel", verb }, title = "nemeton" })
end

--- Runs `go` once it is settled that what is about to be rewritten is
--- yours to rewrite, asking first where it is somebody else's.
---
--- Asked rather than refused: a maintainer may edit anybody's comment
--- and anybody's description, and fixing a broken link in one is a
--- thing people do. But the forge keeps no history of a comment, so
--- the words replaced are gone, and the composer opened on somebody
--- else's text reads exactly like one opened on your own. Asked before
--- the composer opens rather than at the send, so nothing is typed
--- into a window you were about to back out of.
---
--- `subject` is the merge request or issue it is on: its `root`, and
--- its `me` where the review already knows whose token this is --
--- otherwise `glab.me`, asked once per repository. Where the forge will
--- not say, or the author is not known, nothing is asked: a question
--- that comes up for every edit teaches you to click through it.
function M.if_theirs(subject, author, what, go)
  if not author or author == "you" or author == "?" then
    return go()
  end
  local function decide(me)
    if not me or me == author then
      return go()
    end
    M.confirm(("%s was written by %s: overwrite their words?"):format(what, author), function(yes)
      if yes then
        go()
      end
    end, "Overwrite")
  end
  if subject.me then
    return decide(subject.me)
  end
  glab.me(subject.root, function(who)
    decide(who and who.username)
  end)
end

local function remove(thread, note, after)
  local mr = on(thread)
  if in_flight(thread, note) then
    return
  end
  local first = vim.split(threads.drawn(note.body), "\n", { plain = true })[1] or ""
  M.confirm(
    ("Delete %s: %s"):format(
      (note.draft or thread.draft) and "the comment you have not sent"
        or (note.author .. "'s comment"),
      first:sub(1, 60)
    ),
    function(yes)
      if not yes then
        return
      end
      local drop = (note.draft or thread.draft) and glab.delete_draft or glab.delete_note
      drop(mr.root, at(mr), note.id, function(ok, err)
        if not ok then
          refused(mr, "could not delete", err)
          return
        end
        session.notify("deleted")
        local open = editing[key(thread, note)]
        editing[key(thread, note)] = nil
        if open and vim.api.nvim_buf_is_valid(open) then
          for _, window in ipairs(vim.fn.win_findbuf(open)) do
            vim.api.nvim_win_close(window, true)
          end
        end
        refresh(mr, after)
      end)
    end
  )
end

--- An issue to follow `thread` up, in the issue form with what the
--- forge's own button fills it with -- the conversation quoted and
--- linked -- and, where the thread is open, the thread resolved by the
--- filing of it: handing an argument on to an issue is how it is
--- settled, and the forge does both in the one call it is asked.
function M.issue(thread)
  local mr = session.current
  if not (mr and thread and thread.notes and thread.notes[1]) then
    session.notify("no thread here", vim.log.levels.WARN)
    return
  end
  if in_flight(thread, nil) then
    return
  end
  local url = require("nemeton.follow").note_link(thread.notes[1])
  if thread.draft or not url then
    session.notify(
      thread.draft and "not sent yet — nothing on the forge to follow up"
        or "no page to link to — the merge request has no url",
      vim.log.levels.WARN
    )
    return
  end
  local title, description = threads.follow_up(mr, thread, url)
  local resolves = thread.resolvable and not thread.resolved
  require("nemeton.issue_create").open({
    slot = thread.id,
    title = title,
    description = description,
    fields = resolves and {
      merge_request_to_resolve_discussions_of = mr.iid,
      discussion_to_resolve = thread.id,
    } or nil,
    filed = resolves and function()
      if session.current == mr then
        session.refresh()
      end
    end or nil,
  })
end

--- Picks one note out of a thread and hands it to `fn`, asking which
--- when there is more than one to ask about.
---
--- The ones still on their way are not among them: there is nothing on
--- the forge to act on yet, and a list that offers one is a list with a
--- wrong answer in it.
local function pick(thread, question, fn, after)
  if not thread or not on(thread) then
    session.notify("no thread here", vim.log.levels.WARN)
    return
  end
  if in_flight(thread, nil) then
    return
  end
  local notes = vim.tbl_filter(function(note)
    return not note.sending
  end, thread.notes or {})
  if #notes == 0 then
    return
  end
  if #notes == 1 then
    return fn(thread, notes[1], after)
  end
  vim.ui.select(notes, {
    prompt = question,
    format_item = function(note)
      return ("%s: %s"):format(
        note.author,
        vim.split(threads.drawn(note.body), "\n", { plain = true })[1]
      )
    end,
  }, function(choice)
    if choice then
      fn(thread, choice, after)
    end
  end)
end

--- A reply into `thread`: posted on the spot, or kept for the review by
--- the composer's other key.
---
--- Posted by default, unlike a new thread. A reply is half of a
--- conversation somebody else is already in: kept, it is invisible to
--- them and invisible in the thread it answers -- GitLab files an
--- unsent reply with your other drafts rather than under the note it
--- was written against -- until the review is published. A remark of
--- your own can wait for the whole review; an answer to a question
--- cannot.
function M.reply(thread)
  local mr = on(thread)
  if not mr or not thread then
    session.notify("no thread here", vim.log.levels.WARN)
    return
  end
  if in_flight(thread, nil) then
    return
  end
  if thread.draft then
    session.notify("that comment has not been sent yet — edit it instead", vim.log.levels.WARN)
    return
  end
  -- GitLab's Comment button and its Start thread are two different
  -- things for good: a note posted on its own has no discussion to
  -- answer into, and the API refuses the reply rather than making one.
  -- Not on an issue, whose comment a reply turns into a thread -- which
  -- is what its page offers, and what 19.3 was seen to do.
  if thread.individual_note and mr.kind ~= "issue" then
    session.notify(
      "GitLab does not take replies to a comment posted on its own — start a thread on the merge request instead",
      vim.log.levels.WARN
    )
    return
  end
  local to = thread.notes[1].author
  compose.open({
    title = ("%s  reply to %s"):format(named(mr), to),
    -- Filed under the thread it answers: an unfinished reply is one
    -- reply to one conversation, wherever in the review you go and
    -- whenever you come back. See `nemeton.kept`.
    remember = ("%s reply %s"):format(named(mr), thread.id),
    default = "post",
    on_draft = mr.drafts ~= false and function(body)
      local sent = sending(mr, { body = body, discussion_id = thread.id })
      glab.create_draft(mr.root, mr.iid, body, nil, thread.id, function(data, err)
        if not data then
          sent(false)
          refused(mr, "could not keep", err)
          return
        end
        session.notify("kept a reply to " .. to)
        sent(true)
        refresh(mr)
      end)
    end or nil,
    on_submit = function(body)
      local sent = sending(mr, { body = body, discussion_id = thread.id })
      glab.reply(mr.root, at(mr), thread.id, body, function(data, err)
        if not data then
          sent(false)
          refused(mr, "could not reply", err)
          return
        end
        session.notify("replied")
        sent(true)
        refresh(mr)
      end)
    end,
  })
end

--- Resolves `thread`, or reopens it: whichever it is not.
---
--- Here rather than beside the key that used to be the only way to
--- press it, because it is the same verb from the pane, and a thread is
--- settled from wherever it is being read.
---
--- Drawn settled on the keypress, and confirmed after. The forge is
--- the source of truth for what a thread *says*, which is why a
--- comment is never invented locally -- but whether it is settled is
--- one bit, the verdict is the reviewer's own, and waiting for the PUT
--- and then the three calls of a refresh to draw a tick was four round
--- trips between the key and the thing it did. A refusal puts the bit
--- back and says so.
---
--- ...and moves on. Resolving is the end of reading a thread, and the
--- next thing owed an answer is where `]m` was about to go anyway
--- (`comments.resolve_next`). Not on reopening, which is the start of
--- one.
function M.resolve(thread)
  local mr = session.current
  if not mr or not thread then
    session.notify("no thread here", vim.log.levels.WARN)
    return
  end
  if in_flight(thread, nil) then
    return
  end
  if not thread.resolvable then
    session.notify("that thread cannot be resolved", vim.log.levels.WARN)
    return
  end
  local want = not thread.resolved
  thread.resolved = want
  session.redraw_all()
  if want and config.comments.resolve_next then
    -- Not on past a conversation still open on the same line: the pane
    -- is showing it, and walking on would step over it unread.
    local beside = session.open_beside(thread)
    if beside then
      require("nemeton.pane").focus(beside)
    else
      session.walk_on()
    end
  end
  glab.resolve(mr.root, mr.iid, thread.id, want, function(data, err)
    if not data then
      thread.resolved = not want
      session.redraw_all()
      session.refused("could not resolve", err)
      return
    end
    session.notify(want and "resolved" or "reopened")
    session.refresh()
  end)
end

--- Reacts to one note of `thread`, or takes the reaction back.
---
--- One key and one gesture, because GitLab has one: picking an emoji
--- you have already given is how a reaction is removed there, and a
--- second key for "un-react" would be a second key for the same
--- button. The picker says which are already yours, so the gesture is
--- visible before it is made.
---
--- Removing costs a second call. The reactions this plugin draws come
--- from GraphQL, in one request for the whole review, and GraphQL does
--- not name a reaction with the id REST needs to delete it -- so the
--- one note is asked over REST at the moment a reaction is taken back,
--- which is rare and is one call.
-- The last row of the picker below, and not a name: the list it is at
-- the end of is short on purpose, and this is the way past it. A table
-- rather than a string so it cannot be confused with an emoji called
-- something unlucky.
local MORE = {}

local function react_to(thread, note, after)
  local mr = on(thread)
  if in_flight(thread, note) then
    return
  end
  if note.draft or thread.draft then
    session.notify(
      "that comment has not been sent yet — nothing to react to",
      vim.log.levels.WARN
    )
    return
  end

  -- What is offered: the names configured, and then anything already on
  -- the note that is not among them -- a reaction from the web page is
  -- one to join or, if it is yours, to take back.
  local given = {}
  for _, r in ipairs(note.reactions or {}) do
    given[r.name] = r
  end
  local names = vim.list_slice(config.comments.reaction_names or {})
  local offered = {}
  for _, name in ipairs(names) do
    offered[name] = true
  end
  for _, r in ipairs(note.reactions or {}) do
    if not offered[r.name] then
      table.insert(names, r.name)
    end
  end

  -- ...and the way past the list, which is short on purpose: the forge
  -- takes any name gemoji has, this plugin can draw the 258 it knows,
  -- and `vim.ui.select` is a numbered list for most people -- 258 rows
  -- of one is a wall rather than a picker. So the ten are the picker
  -- and this is the tail, on a prompt that completes over all of them
  -- |nemeton-prompt|.
  table.insert(names, MORE)

  --- Given, or -- where it is already yours -- taken back. One key and
  --- one gesture, because GitLab has one.
  local function toggle(name)
    if not (given[name] and given[name].mine) then
      glab.award(mr.root, at(mr), note.id, name, function(data, err)
        if not data then
          refused(mr, "could not react", err)
          return
        end
        refresh(mr, after)
      end)
      return
    end
    glab.note_awards(mr.root, at(mr), note.id, function(awards, err)
      local id = nil
      for _, award in ipairs(type(awards) == "table" and awards or {}) do
        if award.name == name and vim.tbl_get(award, "user", "username") == mr.me then
          id = award.id
        end
      end
      if not id then
        session.notify(
          "could not find that reaction to take back: " .. tostring(err or "it is not there"),
          vim.log.levels.ERROR
        )
        return
      end
      glab.unaward(mr.root, at(mr), note.id, id, function(ok, why)
        if not ok then
          refused(mr, "could not take it back", why)
          return
        end
        refresh(mr, after)
      end)
    end)
  end

  --- ...and the other 248, asked for by name.
  ---
  --- A prompt rather than a longer list, and this plugin's own prompt
  --- rather than `vim.ui.input` |nemeton-prompt|: the menu is the whole
  --- of what this window is for, and `completion` is the half of the
  --- `input` contract that half its replacements drop. So a float with
  --- the names behind it, coming up as they are typed and each with its
  --- picture beside it.
  ---
  --- What comes back is taken at its word. A name this plugin knows is
  --- the reaction; a prefix that only one name answers is that name,
  --- since the reader who typed it saw the menu say so; and anything
  --- else goes to the forge as it was typed, because gemoji is eighteen
  --- hundred names and this knows two hundred and fifty of them.
  local function ask()
    prompt.open({
      title = "react with",
      omnifunc = "v:lua.require'nemeton.emoji'.name_omnifunc",
      items = function(line)
        return emoji.name_omnifunc(0, line)
      end,
    }, function(answer)
      -- The name off the front, so a candidate chosen out of the menu
      -- and a name typed over it are one answer -- and `:tada:`, which
      -- is how it is written in a comment and so how it arrives pasted
      -- from one.
      local name = vim.trim(answer or ""):match("^:?([%w_+%-]+)")
      if not name then
        return
      end
      if not emoji.by_name[name] then
        local could_be = emoji.candidates(name)
        if #could_be == 1 then
          name = could_be[1]
        end
      end
      toggle(name)
    end)
  end

  vim.ui.select(names, {
    prompt = "react to " .. note.author,
    format_item = function(name)
      if name == MORE then
        return "…  another emoji"
      end
      local mine = given[name] and given[name].mine
      return ("%s  %s%s"):format(
        threads.emoji(":" .. name .. ":"),
        name,
        mine and "  (yours — take it back)" or ""
      )
    end,
  }, function(name)
    if not name then
      return
    end
    if name == MORE then
      return ask()
    end
    toggle(name)
  end)
end

--- ...and the same, asking which note when the caller does not say.
function M.react(thread, after, note)
  if not config.comments.reactions then
    session.notify("reactions are off — comments.reactions", vim.log.levels.WARN)
    return
  end
  if note then
    return react_to(thread, note, after)
  end
  pick(thread, "react to which comment", react_to, after)
end

--- Deletes one note of `thread`, after asking. A thread whose only note
--- goes is gone with it -- that is GitLab's rule, not ours.
---
--- `note` is the one to act on where the caller knows which: a window
--- that draws the whole conversation knows which comment the cursor is
--- standing on, and asking a reader to pick out of a list what they are
--- already pointing at is a question with the answer in it. Without
--- one -- a summary, a marker in the gutter -- the thread is asked
--- about instead.
function M.delete(thread, after, note)
  if note then
    return remove(thread, note, after)
  end
  pick(thread, "delete which comment", remove, after)
end

--- Edits one note of `thread`, asking which when the caller does not
--- say and the thread has more than one. Not filtered to your own: a
--- maintainer may edit anybody's, and a comment by somebody else is
--- asked about first (`M.if_theirs`) rather than left out of the list.
function M.thread(thread, after, note)
  if note then
    return rewrite(thread, note, after)
  end
  pick(thread, "edit which comment", rewrite, after)
end

return M
