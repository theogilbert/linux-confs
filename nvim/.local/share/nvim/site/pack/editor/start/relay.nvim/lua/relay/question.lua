-- The agent's questions to the user (claude's AskUserQuestion), as a
-- form, as claude's own prompt puts them: one question at a time, with
-- keys to go between them, its options numbered, an answer of one's own
-- as the last, typed in a box docked under the form. The answers go
-- back as claude takes them, `{ [question] = label }`, several labels
-- joined with ", " where it allows several.
local M = {}

local ns = vim.api.nvim_create_namespace("relay.question")

-- An answer typed rather than picked, as the last row says it.
local OTHER = "Type something else…"

local function wrap(text, width)
  local ok, t = pcall(require, "common.text")
  if ok and t.wrap then
    return t.wrap(text, width)
  end
  return vim.split(text, "\n", { plain = true })
end

-- Rows kept free above the box an answer is typed in, for it to grow.
local ROOM = 4

--- Puts up the questions of `input` (`{ questions = { { question,
--- header, options = { { label, description } }, multiSelect } } }`),
--- asked by `agent`, and calls `cb(answers)` once each is answered, or
--- `cb(nil)` where the user dismisses the form. `keys.prev_question` and
--- `keys.next_question` go between them, what was picked kept. Returns a
--- function that takes it down unanswered, `cb` not called.
function M.open(input, agent, cb)
  local questions = type(input) == "table" and type(input.questions) == "table" and input.questions
    or {}
  -- Of each question: the options `picked`, by index, the answer
  -- `typed`, the row the cursor was `at`, and whether it is `answered`.
  local states = {}
  for i = 1, #questions do
    states[i] = { picked = {} }
  end
  local index = 1
  local origin = vim.api.nvim_get_current_win()
  local win, buf, typing
  local gone = false
  local guard = require("relay.permission").GUARD
  local keys = require("relay.config").keys

  local function close()
    local prompt = require("common.prompt")
    if typing and prompt.buf == typing then
      prompt.cancel()
    end
    typing = nil
    if win and vim.api.nvim_win_is_valid(win) then
      local inside = vim.api.nvim_get_current_win() == win
      vim.api.nvim_win_close(win, true)
      if inside and vim.api.nvim_win_is_valid(origin) then
        vim.api.nvim_set_current_win(origin)
      end
    end
    win = nil
  end

  local function finish(result)
    if gone then
      return
    end
    gone = true
    close()
    cb(result)
  end

  local function options_of(q)
    return type(q.options) == "table" and q.options or {}
  end

  local function answers()
    local out = {}
    for n, q in ipairs(questions) do
      local labels = {}
      for i, o in ipairs(options_of(q)) do
        if states[n].picked[i] then
          table.insert(labels, tostring(o.label or o))
        end
      end
      table.insert(labels, states[n].typed)
      out[tostring(q.question)] = table.concat(labels, ", ")
    end
    return out
  end

  local show

  -- The question shown is answered: on to the next that is not, from
  -- the first again after the last, or done.
  local function answered()
    states[index].answered = true
    for by = 1, #questions do
      local n = (index + by - 1) % #questions + 1
      if not states[n].answered then
        index = n
        return show(true)
      end
    end
    finish(answers())
  end

  -- `guarded` where the question comes up by itself: its keys are
  -- ignored at first, one may have been meant for the last.
  function show(guarded)
    local q = questions[index]
    local state = states[index]
    local options = options_of(q)
    local multi = q.multiSelect == true
    local other = #options + 1
    local width = math.min(80, vim.o.columns - 6)

    local function row_text(i)
      local on, label
      if i == other then
        on = state.typed ~= nil
        label = OTHER
        if on then
          local line = vim.split(state.typed, "\n", { plain = true })[1]
          label = vim.fn.strcharpart(line, 0, width - 12)
          label = label == state.typed and label or label .. "…"
        end
      else
        on = state.picked[i] == true
        label = tostring(options[i].label or options[i])
      end
      if multi then
        local box = on and "[x] " or i == other and "    " or "[ ] "
        return ("%s%d. %s"):format(box, i, label)
      end
      return ("%d. %s%s"):format(i, label, on and " ✓" or "")
    end

    local lines = wrap(tostring(q.question or ""), width)
    table.insert(lines, "")
    local rows, dim = {}, {}
    for i = 1, other do
      table.insert(lines, row_text(i))
      rows[i] = #lines
      local about = options[i] and options[i].description
      if about and about ~= "" then
        for _, d in ipairs(wrap(tostring(about), width - 6)) do
          table.insert(lines, "      " .. d)
          table.insert(dim, #lines)
        end
      end
    end
    table.insert(lines, "")
    local hint = multi and "1-9/<Space> toggle · <CR> send" or "1-9 or <CR> pick"
    if #questions > 1 then
      local between = vim.tbl_filter(function(k)
        return k and k ~= ""
      end, { keys.prev_question or "", keys.next_question or "" })
      if #between > 0 then
        hint = hint .. " · " .. table.concat(between, " ") .. " question"
      end
    end
    table.insert(lines, hint .. " · q dismiss")
    table.insert(dim, #lines)

    close()
    buf = vim.api.nvim_create_buf(false, true)
    vim.bo[buf].bufhidden = "wipe"
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    for _, l in ipairs(dim) do
      vim.api.nvim_buf_set_extmark(buf, ns, l - 1, 0, { line_hl_group = "Comment" })
    end
    local header = q.header and q.header ~= "" and (" · " .. q.header) or ""
    local count = #questions > 1 and (" (%d/%d)"):format(index, #questions) or ""
    win = require("common.float").open(buf, {
      width = width + 2,
      height = #lines,
      title = (" %s asks%s%s "):format(agent or "the agent", header, count),
      wo = { cursorline = true, wrap = false },
    })
    vim.api.nvim_win_set_cursor(win, { rows[state.at or 1], 0 })
    local opened = guarded and vim.uv.now() or nil

    local function early()
      return opened ~= nil and vim.uv.now() - opened < guard
    end

    local function at()
      local row = vim.api.nvim_win_get_cursor(win)[1]
      for i, r in ipairs(rows) do
        if r >= row then
          return i
        end
      end
      return #rows
    end

    local function redraw(i)
      vim.bo[buf].modifiable = true
      vim.api.nvim_buf_set_lines(buf, rows[i] - 1, rows[i], false, { row_text(i) })
      vim.bo[buf].modifiable = false
    end

    -- The answer of one's own, typed in a box docked at the bottom of
    -- the window the form came up over, the form left in sight above
    -- it. Sent empty, it takes back what was typed before.
    local function type_other()
      local prompt = require("common.prompt")
      local form = win
      local dock = require("common.pane").splittable(
        vim.api.nvim_win_is_valid(origin) and origin or vim.api.nvim_tabpage_get_win(0)
      )
      local was = vim.api.nvim_win_get_config(form)
      local bottom = vim.fn.win_screenpos(dock)[1] - 1 + vim.api.nvim_win_get_height(dock)
      local function move_to(row)
        if vim.api.nvim_win_is_valid(form) then
          vim.api.nvim_win_set_config(form, { relative = "editor", row = row, col = was.col })
        end
      end
      -- Up where the box, its rules and its text, would be over it.
      move_to(math.max(0, math.min(was.row, bottom - 3 - ROOM - was.height - 2)))
      local _, box = prompt.open({
        title = "your answer" .. header,
        text = state.typed,
        multiline = true,
        dock = dock,
        submit = keys.submit,
        newline = keys.newline,
        normal = keys.normal,
        on_cancel = function()
          typing = nil
          move_to(was.row)
        end,
      }, function(text)
        typing = nil
        if gone then
          return
        end
        if text == "" then
          move_to(was.row)
          if state.typed then
            state.typed, state.answered = nil, nil
            redraw(other)
          end
          return
        end
        state.typed, state.at = text, other
        if not multi then
          state.picked = {}
        end
        answered()
      end)
      typing = box
    end

    local function choose(i)
      if early() then
        return
      end
      if i == other then
        return type_other()
      end
      if multi then
        state.picked[i] = not state.picked[i] or nil
        -- To be sent again, as it is now.
        state.answered = nil
        return redraw(i)
      end
      state.picked, state.typed, state.at = { [i] = true }, nil, i
      answered()
    end

    local function send()
      if early() then
        return
      end
      if not multi then
        return choose(at())
      end
      if not next(state.picked) and not state.typed then
        if at() == other then
          type_other()
        end
        return
      end
      state.at = at()
      answered()
    end

    local function move(by)
      local i = math.max(1, math.min(#rows, at() + by))
      vim.api.nvim_win_set_cursor(win, { rows[i], 0 })
    end

    local function go(by)
      if questions[index + by] then
        state.at = at()
        index = index + by
        show()
      end
    end

    local function map(lhs, fn, ...)
      if not lhs or lhs == "" then
        return
      end
      local args = { ... }
      vim.keymap.set("n", lhs, function()
        fn(unpack(args))
      end, { buffer = buf, nowait = true, silent = true })
    end
    for i = 1, math.min(9, #rows) do
      map(tostring(i), function()
        move(i - at())
        choose(i)
      end)
    end
    map("j", move, 1)
    map("k", move, -1)
    map("<Down>", move, 1)
    map("<Up>", move, -1)
    map(keys.next_question, go, 1)
    map(keys.prev_question, go, -1)
    map("<CR>", send)
    map("<Space>", function()
      if multi then
        choose(at())
      end
    end)
    for _, lhs in ipairs({ "q", "<Esc>", "<C-c>" }) do
      map(lhs, finish, nil)
    end
  end

  if #questions == 0 then
    vim.schedule(function()
      finish({})
    end)
  else
    show(true)
  end
  return function()
    gone = true
    close()
  end
end

return M
