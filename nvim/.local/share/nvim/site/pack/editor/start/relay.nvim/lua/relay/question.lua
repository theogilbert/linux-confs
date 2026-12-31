-- The agent's questions to the user (claude's AskUserQuestion), as a
-- form, as claude's own prompt puts them: one question at a time, with
-- keys to go between them, its options numbered, an answer of one's own
-- as the last, typed in a box docked under the form. The answers go
-- back as claude takes them, `{ [question] = label }`, several labels
-- joined with ", " where it allows several.
--
-- Docked at the bottom of the answers pane, in place of the prompt,
-- while the pane shows the conversation that asks: with another shown,
-- or the pane closed, it is put away until that one is back.
local M = {}

local ns = vim.api.nvim_create_namespace("relay.question")

require("common.hl").define({
  RelayForm = { link = "Normal" },
  RelayFormBorder = { link = "WinSeparator" },
  RelayFormTitle = { link = "Title" },
  RelayFormHint = { link = "Comment" },
})

-- An answer typed rather than picked, as the last row says it.
local OTHER = "Type something else…"

-- Rows of the answers left in sight over a tall form, its border one.
local LEAST = 4

-- By conversation (its buffer): `{ buf, win, pane, title, row, typing,
-- dismiss }`, `win` the window while it is shown, over `pane`, `row`
-- the line its cursor goes to, `typing` the buffer of the box an answer
-- is typed in.
local forms = {}

local function valid(win)
  return win ~= nil and vim.api.nvim_win_is_valid(win)
end

-- The window of the box an answer to `f` is typed in, or nil.
local function box_of(f)
  local prompt = require("common.prompt")
  return f.typing and prompt.buf == f.typing and valid(prompt.win) and prompt.win or nil
end

-- The form's window taken away, and the box under it, the form kept.
-- Whether the cursor was in one of them; it is left in the pane.
local function hide(f)
  local win, box = f.win, box_of(f)
  f.win, f.typing = nil, nil
  local here = vim.api.nvim_get_current_win()
  local inside = here == win or (box ~= nil and here == box)
  if box then
    require("common.prompt").cancel()
  end
  if valid(win) then
    f.row = vim.api.nvim_win_get_cursor(win)[1]
    if vim.api.nvim_get_current_win() == win and valid(f.pane) then
      vim.api.nvim_set_current_win(f.pane)
    end
    vim.api.nvim_win_close(win, true)
  end
  return inside
end

--- Whether conversation `conv` has a form waiting to be answered.
function M.up(conv)
  local f = conv and forms[conv]
  return f ~= nil and vim.api.nvim_buf_is_valid(f.buf)
end

--- Whether that form is out of sight in this tab: its conversation is
--- not the one the pane shows, or there is no pane.
function M.away(conv)
  local answer = require("relay.answer")
  return M.up(conv) and (answer.pane(0) == -1 or answer.selected(0) ~= conv)
end

--- The window of the form shown in this tab, or nil.
function M.win()
  for _, f in pairs(forms) do
    if
      valid(f.win) and vim.api.nvim_win_get_tabpage(f.win) == vim.api.nvim_get_current_tabpage()
    then
      return f.win
    end
  end
end

--- The rows the form covers at the bottom of `pane`, its border and the
--- box under it among them; 0 where there is none.
function M.rows(pane)
  for _, f in pairs(forms) do
    if valid(f.win) and f.pane == pane then
      local box = box_of(f)
      return vim.api.nvim_win_get_height(f.win)
        + 1
        + (box and vim.api.nvim_win_get_height(box) + 2 or 0)
    end
  end
  return 0
end

--- Shows the form of conversation `conv`, if it has one, at the bottom
--- of `pane`, `tall` rows high, in tab `tab`, and puts away any other
--- there. As tall as it is, but for a few rows of the answers.
function M.place(tab, pane, conv, tall)
  local f = M.up(conv) and forms[conv] or nil
  for _, o in pairs(forms) do
    if
      valid(o.win)
      and vim.api.nvim_win_get_tabpage(o.win) == tab
      and (o ~= f or o.pane ~= pane)
    then
      hide(o)
    end
  end
  if not f or f.closing then
    return
  end
  -- Shown in another tab, where the user no longer is.
  if valid(f.win) and f.pane ~= pane then
    hide(f)
  end
  local width = vim.api.nvim_win_get_width(pane)
  local cfg = { relative = "win", win = pane, row = 0, col = 0, width = width, height = 1 }
  if not valid(f.win) then
    f.pane = pane
    local win = vim.api.nvim_open_win(
      f.buf,
      false,
      vim.tbl_extend("force", cfg, {
        style = "minimal",
        border = { "─", "─", "─", "", "", "", "", "" },
        title = f.title,
        zindex = 40,
      })
    )
    f.win = win
    local wo = vim.wo[win]
    wo.cursorline = true
    wo.wrap, wo.linebreak = true, true
    -- A long option goes on under its text, not its number.
    wo.breakindent, wo.breakindentopt = true, "list:-1"
    wo.winhighlight = "Normal:RelayForm,NormalFloat:RelayForm,EndOfBuffer:RelayForm,"
      .. "FloatBorder:RelayFormBorder"
    vim.api.nvim_win_set_cursor(win, { f.row or 1, 0 })
    -- `:q` in it dismisses it, as `q`. Gone with its pane, or closed
    -- from another window (`:only`), it is kept.
    vim.api.nvim_create_autocmd("WinClosed", {
      pattern = tostring(win),
      once = true,
      callback = function()
        if f.win ~= win or vim.api.nvim_get_current_win() ~= win then
          return
        end
        -- Not put up again meanwhile, as another window's closing does.
        f.closing = true
        vim.schedule(function()
          f.closing = nil
          if valid(pane) then
            f.dismiss()
          else
            require("relay.answer").dock()
          end
        end)
      end,
    })
  end
  local under = 0
  local box = box_of(f)
  if box then
    local rows = vim.api.nvim_win_get_height(box)
    under = rows + 2
    -- Where the prompt is typed: `common.prompt` counts the pane's
    -- header among its rows, and would be one too low.
    vim.api.nvim_win_set_config(box, {
      relative = "win",
      win = pane,
      row = math.max(0, tall - under),
      col = 0,
      width = width,
      height = rows,
    })
  end
  vim.api.nvim_win_set_config(f.win, vim.tbl_extend("force", cfg, { title = f.title }))
  local text = vim.api.nvim_win_text_height(f.win, {}).all
  cfg.height = math.max(1, math.min(text, tall - under - LEAST))
  cfg.row = math.max(0, tall - under - cfg.height - 1)
  vim.api.nvim_win_set_config(f.win, cfg)
  -- Scrolled while it was shorter: back to its top once it all fits.
  if text <= cfg.height then
    vim.api.nvim_win_call(f.win, function()
      vim.fn.winrestview({ topline = 1 })
    end)
  end
end

--- The cursor in the form of conversation `conv`, its answers shown
--- where they are not: true where it has one.
function M.focus(conv)
  if not M.up(conv) then
    return false
  end
  local answer = require("relay.answer")
  if answer.pane(0) == -1 then
    answer.show(conv)
  end
  answer.dock()
  local f = forms[conv]
  if valid(f.win) then
    vim.api.nvim_set_current_win(box_of(f) or f.win)
  end
  return true
end

--- Puts up the questions of `input` (`{ questions = { { question,
--- header, options = { { label, description } }, multiSelect } } }`),
--- asked by `agent` in conversation `conv` (this
--- tab's by default), whose answers are shown, and calls `cb(answers)` once each is answered, or
--- `cb(nil)` where the user dismisses the form. `keys.prev_question` and
--- `keys.next_question` go between them, what was picked kept. Returns a
--- function that takes it down unanswered, `cb` not called.
function M.open(input, agent, cb, conv)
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
  local gone = false
  local guard = require("relay.permission").GUARD
  local keys = require("relay.config").keys
  local answer = require("relay.answer")
  conv = conv or answer.current()

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "hide"
  -- What a wrapped option hangs under: "1. ", "[x] 1. ".
  vim.bo[buf].formatlistpat = [[^\s*\(\[.\] \)\?\d\+\.\s]]
  local form = { buf = buf }

  -- Taken down, the prompt back in its place, the cursor back where it
  -- was before.
  local function close()
    gone = true
    if forms[conv] == form then
      forms[conv] = nil
    end
    if
      hide(form)
      and valid(origin)
      and vim.api.nvim_win_get_tabpage(origin) == vim.api.nvim_get_current_tabpage()
    then
      vim.api.nvim_set_current_win(origin)
    end
    if vim.api.nvim_buf_is_valid(buf) then
      vim.api.nvim_buf_delete(buf, { force = true })
    end
    -- Later: withdrawn with its conversation, a buffer is being wiped.
    vim.schedule(answer.dock)
  end

  local function finish(result)
    if gone then
      return
    end
    close()
    cb(result)
  end
  form.dismiss = finish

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

    local function row_text(i)
      local on, label
      if i == other then
        on = state.typed ~= nil
        label = OTHER
        if on then
          label = vim.split(state.typed, "\n", { plain = true })[1]
          label = label == state.typed and label or label .. "…"
        end
      else
        on = state.picked[i] == true
        label = tostring(options[i].label or options[i]):gsub("%s*\n%s*", " ")
      end
      if multi then
        local box = on and "[x] " or i == other and "    " or "[ ] "
        return ("%s%d. %s"):format(box, i, label)
      end
      return ("%d. %s%s"):format(i, label, on and " ✓" or "")
    end

    local lines = vim.split(tostring(q.question or ""), "\n", { plain = true })
    table.insert(lines, "")
    local rows, dim = {}, {}
    for i = 1, other do
      table.insert(lines, row_text(i))
      rows[i] = #lines
      local about = options[i] and options[i].description
      if about and about ~= "" then
        for d in vim.gsplit(tostring(about), "\n", { plain = true }) do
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
    table.insert(lines, hint .. " · q dismiss · esc leave")
    table.insert(dim, #lines)

    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    for _, l in ipairs(dim) do
      vim.api.nvim_buf_set_extmark(buf, ns, l - 1, 0, { line_hl_group = "RelayFormHint" })
    end
    local header = q.header and q.header ~= "" and (" · " .. q.header) or ""
    local count = #questions > 1 and (" (%d/%d)"):format(index, #questions) or ""
    form.title = {
      { (" %s asks%s%s "):format(agent or "the agent", header, count), "RelayFormTitle" },
    }
    form.row = rows[state.at or 1]
    if valid(form.win) then
      vim.api.nvim_win_set_cursor(form.win, { form.row, 0 })
      answer.dock()
    end
    local opened = guarded and vim.uv.now() or nil

    local function early()
      return opened ~= nil and vim.uv.now() - opened < guard
    end

    local function at()
      local row = vim.api.nvim_win_get_cursor(form.win)[1]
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

    -- The answer of one's own, typed in a box docked where the prompt
    -- is, the form left in sight above it. Sent empty, it takes back
    -- what was typed before.
    local function type_other()
      local menu, paths = require("relay.menu"), require("relay.paths")
      local by_cmp = menu.has_cmp()
      local _, box = require("common.prompt").open({
        title = "your answer" .. header,
        text = state.typed,
        multiline = true,
        dock = form.pane,
        submit = keys.submit,
        newline = keys.newline,
        normal = keys.normal,
        items = not by_cmp and paths.here or nil,
        live = true,
        menu = false,
        on_cancel = function()
          form.typing = nil
          answer.dock()
        end,
      }, function(text)
        form.typing = nil
        if gone then
          return
        end
        if text == "" then
          if state.typed then
            state.typed, state.answered = nil, nil
            redraw(other)
          end
          return answer.dock()
        end
        state.typed, state.at = text, other
        if not multi then
          state.picked = {}
        end
        answered()
      end)
      form.typing = box
      if by_cmp then
        menu.attach(box, paths.here)
      end
      paths.bind(box)
      require("relay.keyhelp").bind_box(box)
      -- Under the form as it grows: after the box has fitted itself.
      vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "TextChangedP" }, {
        buffer = box,
        callback = answer.dock,
      })
      answer.dock()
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
      vim.api.nvim_win_set_cursor(form.win, { rows[i], 0 })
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
    require("relay.keyhelp").bind_form(buf, multi, #questions > 1)
    map("q", finish, nil)
    -- All the agent is doing stopped, as in the answers and the prompt.
    map("<C-c>", function()
      require("relay").cancel()
      finish(nil)
    end)
    -- To the answers, as from the prompt, the form left up: the keys
    -- that start typing there come back to it.
    map("<Esc>", function()
      vim.api.nvim_set_current_win(form.pane)
    end)
  end

  if #questions == 0 then
    vim.schedule(function()
      finish({})
    end)
  else
    show(true)
    forms[conv] = form
    answer.show(conv)
    M.focus(conv)
  end
  return function()
    if not gone then
      close()
    end
  end
end

return M
