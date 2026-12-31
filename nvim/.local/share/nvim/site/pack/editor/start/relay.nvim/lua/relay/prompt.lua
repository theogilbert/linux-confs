-- The text sent to the model, and the reply read back out of it.
local M = {}

-- How an answer is written. The language named on every fence, so the
-- answers can colour the code: an answer's code is rarely in the
-- language of the file asked about. `relay.transcript` finds a
-- question's end by the first sentence.
local MARKDOWN = "Answer in markdown, briefly. "
  .. "Name the language after the opening backticks of every code fence (```lua)."

-- The code that is sent, numbered, the selected lines marked with `>`
-- so the model can tell what it is asked about from what is only there
-- to read.
local function numbered(ctx)
  local width = #tostring(ctx.window.last)
  local out = {}
  for i, line in ipairs(ctx.window.lines) do
    local n = ctx.window.first + i - 1
    local picked = ctx.range and n >= ctx.range[1] and n <= ctx.range[2]
      or (not ctx.range and n == ctx.cursor)
    table.insert(out, ("%s%" .. width .. "d | %s"):format(picked and ">" or " ", n, line))
  end
  return table.concat(out, "\n")
end

local function diagnostics(parts, ctx)
  if #ctx.diagnostics > 0 then
    vim.list_extend(parts, { "", "Diagnostics:" })
    for _, d in ipairs(ctx.diagnostics) do
      local source = d.source and " [" .. d.source .. "]" or ""
      table.insert(parts, ("- line %d, %s%s: %s"):format(d.line, d.severity, source, d.message))
    end
  end
end

local function changes(parts, ctx)
  vim.list_extend(parts, {
    "",
    "What changed on these lines since the last commit (line numbers as now):",
    "````diff",
  })
  vim.list_extend(parts, ctx.changes)
  table.insert(parts, "````")
end

local function header(ctx)
  local parts = {
    ("File: %s%s"):format(ctx.path, ctx.filetype ~= "" and " (" .. ctx.filetype .. ")" or ""),
  }
  local w = ctx.window
  local span = w.first == 1 and w.last == ctx.total and "the whole file"
    or ("lines %d-%d of %d"):format(w.first, w.last, ctx.total)
  if w.scope and span ~= "the whole file" then
    local kind = w.scope:gsub("_", " ")
    span = ("the enclosing %s, %s"):format(kind, span)
  end
  table.insert(parts, "")
  table.insert(parts, ("The code (%s), as `marker line | text`:"):format(span))
  table.insert(parts, "````")
  table.insert(parts, numbered(ctx))
  table.insert(parts, "````")
  diagnostics(parts, ctx)
  if ctx.changes then
    changes(parts, ctx)
  end
  return parts
end

local function range_name(range)
  if range[1] == range[2] then
    return "line " .. range[1]
  end
  return ("lines %d-%d"):format(range[1], range[2])
end

-- `rounds`, optional: the earlier replies to this instruction, each
-- `{ lines, feedback }`, with what the user said to change in it.
function M.edit(ctx, instruction, rounds)
  local which = range_name(ctx.range)
  local parts = {
    "You are rewriting part of a file in the user's editor.",
    "The lines to rewrite are marked with `>`.",
    "",
  }
  vim.list_extend(parts, header(ctx))
  vim.list_extend(parts, {
    "",
    "Instruction: " .. instruction,
    "",
  })
  for _, r in ipairs(rounds or {}) do
    vim.list_extend(parts, { "You replied:", "```" })
    vim.list_extend(parts, r.lines)
    vim.list_extend(parts, { "```", "", "The user wants it changed: " .. r.feedback, "" })
  end
  vim.list_extend(parts, {
    ("Reply with only the new text that replaces %s: no line numbers, no markers, "):format(which)
      .. "no markdown fences, no explanation. Keep the indentation of the surrounding code. "
      .. "Do not repeat any line outside the marked ones.",
  })
  return table.concat(parts, "\n")
end

-- What the agent may do to see more than it is sent: the tools it has,
-- or the plain fact that it has none -- which, left unsaid, it fills by
-- writing out the calls it would have made as text in the answer.
-- `mode` is the conversation's (`relay.permission`): read-only unless
-- it says otherwise.
local function reach(ctx, tools, mode)
  if mode == "plan" then
    return "You are in plan mode: look around with your read and search tools, and propose "
      .. "what you would change rather than change it. "
      .. ("Paths are relative to %s."):format(vim.fn.getcwd())
  end
  if mode and mode ~= "read" then
    return "You may use your tools, including ones that change files or run commands: call "
      .. "them directly. The editor may ask the user to approve such a call as you make it "
      .. "(an edit is shown to them as a diff), so do not ask for permission in your reply; "
      .. "if a call is refused, say what you would have done instead. "
      .. ("Paths are relative to %s."):format(vim.fn.getcwd())
  end
  if tools and #tools > 0 then
    local where = ctx and ("the rest of %s, or other files of the project"):format(ctx.path)
      or "the files of the project"
    return ("If what you are given is not enough, you may look further with %s, read-only: "):format(
      table.concat(tools, ", ")
    ) .. ("%s. Paths are relative to %s."):format(where, vim.fn.getcwd())
  end
  return "You have no tools and cannot read files: answer from the code above, and if it "
    .. "is not enough, say what else you would need to see."
end

-- `tools` is what the agent may use to look further (`relay.session`),
-- nil for none; `mode` the conversation's.
function M.ask(ctx, question, tools, mode)
  local about = ctx.range and ("the marked %s"):format(range_name(ctx.range))
    or ("this file (the cursor is on line %d, marked with `>`)"):format(ctx.cursor or 1)
  local parts = { "The user has a question about " .. about .. ".", "" }
  vim.list_extend(parts, header(ctx))
  vim.list_extend(parts, {
    "",
    "Question: " .. question,
    "",
    reach(ctx, tools, mode),
    "",
    MARKDOWN .. " Refer to code by line number where it helps.",
  })
  return table.concat(parts, "\n")
end

-- The code a question is about, sent along with it in a conversation
-- already going: what `ask` puts around a first question.
function M.about(ctx)
  local about = ctx.range and ("the marked %s"):format(range_name(ctx.range))
    or ("this file (the cursor is on line %d, marked with `>`)"):format(ctx.cursor or 1)
  local parts = { "The question is about " .. about .. ".", "" }
  vim.list_extend(parts, header(ctx))
  return table.concat(parts, "\n")
end

-- At most this many marked lines are quoted again with a question about
-- code the conversation already has; more are named by number only.
local QUOTED = 20

-- The marked lines of `ctx` (the range, else the cursor's), quoted as
-- `line | text`, where there are few enough: appended to `parts`.
local function quote(parts, ctx)
  local first = ctx.range and ctx.range[1] or ctx.cursor or 1
  local last = ctx.range and ctx.range[2] or first
  if last - first + 1 > QUOTED then
    return
  end
  local width = #tostring(last)
  vim.list_extend(parts, { "", "The lines, as `line | text`:", "````" })
  local lines = vim.api.nvim_buf_get_lines(ctx.buf, first - 1, last, false)
  for i, line in ipairs(lines) do
    table.insert(parts, ("%" .. width .. "d | %s"):format(first + i - 1, line))
  end
  table.insert(parts, "````")
end

-- Said of a question asked later in a conversation, after its lines: a
-- short one ("why?") is read against the last answer otherwise.
local BACKGROUND = "The question below is about these lines: what was said earlier in this "
  .. "conversation is background, unless the question refers to it."

-- The code a question or an edit is about, in a conversation that has
-- it already (`relay.known`): where it is, the marked lines, what
-- changed since it was sent (`known.diff`), and the diagnostics.
-- `known.changes`: the changes since the last commit are new to it.
-- `edit`: the lines are to be edited rather than asked about.
local function known_parts(ctx, known, edit)
  local first = ctx.range and ctx.range[1] or ctx.cursor or 1
  local where = ctx.range and range_name(ctx.range) or ("line %d (the cursor)"):format(first)
  local parts = {
    (
      (edit and "The lines to edit are" or "The question is about")
      .. " %s of %s, whose code you were sent earlier in this conversation."
    ):format(where, ctx.path),
  }
  quote(parts, ctx)
  if not edit then
    vim.list_extend(parts, { "", BACKGROUND })
  end
  if known.diff then
    vim.list_extend(parts, {
      "",
      "It has changed since (old and new line numbers):",
      "````diff",
    })
    vim.list_extend(parts, known.diff)
    table.insert(parts, "````")
  end
  diagnostics(parts, ctx)
  if known.changes and ctx.changes then
    changes(parts, ctx)
  end
  return parts
end

-- The code a question is about, sent along with it later in a
-- conversation that does not have it: what `about` sends, with the
-- marked lines quoted first.
function M.about_later(ctx)
  local first = ctx.range and ctx.range[1] or ctx.cursor or 1
  local where = ctx.range and ("the marked %s"):format(range_name(ctx.range))
    or ("line %d (the cursor, marked with `>`)"):format(first)
  local parts = { ("The question is about %s of %s."):format(where, ctx.path) }
  quote(parts, ctx)
  vim.list_extend(parts, { "", BACKGROUND, "", "The file, for the rest:", "" })
  vim.list_extend(parts, header(ctx))
  return table.concat(parts, "\n")
end

local function earlier_diff(parts, diff)
  if diff then
    vim.list_extend(parts, {
      "",
      "Code of this file you were sent earlier has changed since (old and new line numbers):",
      "````diff",
    })
    vim.list_extend(parts, diff)
    table.insert(parts, "````")
  end
  return parts
end

function M.about_known(ctx, known)
  return table.concat(known_parts(ctx, known), "\n")
end

-- The code a question is about, sent again: what `about_later` sends,
-- after what changed elsewhere in code the conversation already has.
function M.about_again(ctx, diff)
  return table.concat(earlier_diff({ M.about_later(ctx) }, diff), "\n")
end

--- A question asked later in a conversation, with `about`, what it is
--- about (`about_later`, `about_known`, `about_again`): that first, so
--- the question is read as about it.
function M.asked_about(question, about)
  return about .. "\n\nQuestion: " .. question
end

-- The most lines of a proposal quoted back to the agent that wrote it.
local PLACED = 20

--- `text`, what the user says about the edit proposed to file `name`,
--- with where in the proposal they were (`at`, from `relay.review`):
--- the lines they selected, which it is about, or the line the cursor
--- was on, which it may be. Quoted, since a proposal not written has no
--- lines for the agent to look up.
function M.placed(text, name, at)
  local where = ("%s of %s as you propose it"):format(range_name({ at.first, at.last }), name)
  where = at.selected and ("This is about %s"):format(where)
    or ("The user's cursor was on %s; this may be about the whole edit"):format(where)
  local quoted = vim.list_slice(at.text, 1, PLACED)
  if vim.trim(table.concat(quoted)) == "" then
    return ("%s\n\n(%s.)"):format(text, where)
  end
  if #at.text > PLACED then
    table.insert(quoted, "...")
  end
  return ("%s\n\n(%s:)\n```\n%s\n```"):format(text, where, table.concat(quoted, "\n"))
end

--- `said`, a comment on the edit of file `name` the user is reviewing.
function M.comment(said, name)
  return table.concat({
    ("A comment from the user on your edit of %s, sent while they review it;"):format(name),
    "whether they accept the edit comes apart from this. If it was accepted, keep it and",
    "make a small further one if the comment needs it, before you go on to anything else",
    "(a commit, for one). If it was refused, do not make it again for this alone. Follow",
    "the comment in what you do next.",
  }, " ") .. "\n\n" .. said
end

-- An edit asked of an agent in a conversation: it makes it with its
-- own edit tool, and the user reviews it as a diff. `known`, optional:
-- what the conversation has of the file (`relay.known`).
function M.edit_request(ctx, instruction, known)
  local parts = {
    ("Edit %s of %s: %s"):format(range_name(ctx.range), ctx.path, instruction),
    "",
    "Make the change with your edit tool now, whatever mode the conversation is in: the user "
      .. "reviews it as a diff before it is written. Change only the marked lines unless the "
      .. "instruction needs more, and keep the indentation of the surrounding code. "
      .. ("Paths are relative to %s. Then say in a sentence what you changed."):format(
        vim.fn.getcwd()
      ),
    "",
  }
  if known and not known.full then
    vim.list_extend(parts, known_parts(ctx, known, true))
  else
    vim.list_extend(parts, header(ctx))
    earlier_diff(parts, known and known.diff)
  end
  return table.concat(parts, "\n")
end

-- An edit asked for from a copy of a file at a commit (`ctx.rev`):
-- made in the working copy, and with `how` "amend" folded into that
-- commit. `name` is the file as the agent is told it, without the
-- commit.
function M.edit_at(ctx, instruction, name, how, known)
  local rev = ctx.rev
  local parts = {
    ("Edit %s of %s as it is at commit %s: %s"):format(
      range_name(ctx.range),
      name,
      rev,
      instruction
    ),
    "",
    ("The code below is %s at commit %s, which may differ from the working copy. "):format(
      name,
      rev
    )
      .. "Make the change with your edit tool now, whatever mode the conversation is in, in "
      .. ("the working copy of %s: find the code there, where it may have moved or "):format(name)
      .. "changed since. The user reviews it as a diff before it is written. Keep the "
      .. "indentation of the surrounding code. "
      .. ("Paths are relative to %s."):format(vim.fn.getcwd()),
  }
  if how == "amend" then
    table.insert(
      parts,
      ("Then fold the change into commit %s, committing %s only: where %s is HEAD, "):format(
        rev,
        name,
        rev
      )
        .. ("`git commit --amend --no-edit -- %s`; otherwise `git commit --fixup=%s -- %s` "):format(
          name,
          rev,
          name
        )
        .. ("then `git -c sequence.editor=: rebase -i --autosquash --autostash %s~1`. "):format(rev)
        .. ("If %s has other uncommitted changes, which would go in too, ask the "):format(name)
        .. "user before committing. If the rebase stops on a conflict, abort it and say so."
    )
  end
  vim.list_extend(parts, { "Then say in a sentence what you did.", "" })
  if known and not known.full then
    vim.list_extend(parts, known_parts(ctx, known, true))
  else
    vim.list_extend(parts, header(ctx))
  end
  return table.concat(parts, "\n")
end

-- The first message of a chat: no code of its own, only where the user
-- is, and what they wrote -- code they send along comes in the message.
function M.chat(message, tools, mode)
  return table.concat({
    ("The user is talking to you from their editor (Neovim), in the project at %s."):format(
      vim.fn.getcwd()
    ),
    "They may send code from it along with a message, as a path, its lines and a fence.",
    "",
    message,
    "",
    reach(nil, tools, mode),
    "",
    MARKDOWN,
  }, "\n")
end

-- A selection sent along with a message: where it is and the code.
function M.attachment(path, first, last, lines, filetype)
  local where = first == last and ("%s:%d"):format(path, first)
    or ("%s:%d-%d"):format(path, first, last)
  return table.concat(
    { where .. ":", "````" .. (filetype or ""), table.concat(lines, "\n"), "````" },
    "\n"
  )
end

-- A thread picked up by a new agent, the last one having gone: the
-- question as it was first asked, what was said since, and the reply.
function M.resume(ctx, turns, reply, tools, mode)
  local first = ctx and M.ask(ctx, turns[1].question, tools, mode)
    or M.chat(turns[1].question, tools, mode)
  local parts = { first, "", "Your answer:", turns[1].answer }
  for i = 2, #turns do
    vim.list_extend(
      parts,
      { "", "The user replied: " .. turns[i].question, "", "Your answer:", turns[i].answer }
    )
  end
  vim.list_extend(parts, { "", "The user replied: " .. reply })
  return table.concat(parts, "\n")
end

-- A side question (`/btw`) about a conversation, asked apart from it:
-- what was said, and the question, answered from that alone.
function M.btw(ctx, turns, question)
  if #turns == 0 then
    return question .. "\n\n" .. MARKDOWN
  end
  local first = ctx and M.about(ctx) .. "\n\n" .. turns[1].question or turns[1].question
  local parts = {
    "Here is a conversation between the user and an assistant, held in their editor.",
    "",
    "The user: " .. first,
    "",
    "The assistant: " .. turns[1].answer,
  }
  for i = 2, #turns do
    vim.list_extend(parts, { "", "The user: " .. turns[i].question })
    vim.list_extend(parts, { "", "The assistant: " .. turns[i].answer })
  end
  vim.list_extend(parts, {
    "",
    "The user now asks a side question about it, apart from the conversation: "
      .. "answer it from what is above, in markdown, briefly, naming the language "
      .. "after the opening backticks of every code fence (```lua).",
    "",
    question,
  })
  return table.concat(parts, "\n")
end

-- How wide the user reads the answer, for what is drawn to it: a
-- table wider than that has its cells wrapped, which reads worse than
-- a narrower one. `again`: said again since, the pane resized.
function M.width(columns, again)
  if again then
    return ("(The user's answers pane is now %d columns wide.)"):format(columns)
  end
  return ("The user reads your answers in a pane %d columns wide: keep a table to the few short "):format(
    columns
  ) .. "columns that fit it, and put long text in a list instead."
end

-- Put before the first message of a fork, whose agent has what was said
-- as if it had been said to it: that it is one, of the conversation
-- `from`, and its own `name`.
function M.forked(from, name)
  return (
    '(This conversation is a fork, named "%s", of the conversation "%s". All that was said '
    .. "before this message was said there, by you and to you; that conversation goes on "
    .. "without you, and neither sees what is said in the other from here on.)"
  ):format(name or "fork", from)
end

-- Put before the next message when the user has switched mode since
-- the last: what the agent may do now.
function M.switched(mode, tools)
  return ("(The user switched to %s mode. %s)"):format(
    require("relay.permission").name(mode),
    reach(nil, tools, mode)
  )
end

-- The reply to an edit as lines: blank lines around it dropped, and a
-- fence around the whole of it, which a model adds however it is told.
function M.lines(reply)
  local lines = vim.split(reply, "\n", { plain = true })
  while #lines > 0 and vim.trim(lines[1]) == "" do
    table.remove(lines, 1)
  end
  while #lines > 0 and vim.trim(lines[#lines]) == "" do
    table.remove(lines)
  end
  if #lines >= 2 and lines[1]:match("^%s*```") and lines[#lines]:match("^%s*```%s*$") then
    lines = vim.list_slice(lines, 2, #lines - 1)
  end
  return lines
end

return M
