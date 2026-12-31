-- `g?` in a prompt, or in the form of the agent's questions: its keys, as `config.keys` has them now, listed in a
-- float (`common.help`). Written out here, the docked prompt's own keys
-- (`common.prompt`) carrying no description to read back.
local config = require("relay.config")

local M = {}

-- `key` as one row's lhs: a list of keys joined, nil where unbound.
local function keys(key)
  if type(key) == "table" then
    local bound = vim.tbl_filter(function(k)
      return k and k ~= ""
    end, key)
    return #bound > 0 and table.concat(bound, " ") or nil
  end
  return key ~= "" and key or nil
end

-- Rows to fill, and what adds a key to them where it is bound.
local function listing()
  local rows = {}
  return rows,
    function(key, desc, group)
      local lhs = keys(key)
      if lhs then
        table.insert(rows, { key = lhs, desc = desc, group = group })
      end
    end
end

--- The rows for the prompt's keys: over the answers (`over`) or docked.
function M.rows(over)
  local k = config.keys
  local rows, add = listing()
  local TYPING, MODES, EDIT = "typing", "where it goes", "editing"
  add(k.submit, "send", TYPING)
  add(k.newline, "new line", TYPING)
  if over then
    add(k.steer, "send now, while it answers; with nothing typed, what is queued", TYPING)
    add("<Up> <Down>", "the last message queued back, else the messages sent before", TYPING)
    add("<Esc>", "back to the answers, what was typed kept", TYPING)
    add("<C-c>", "stop all the agent is doing, else as <Esc>", TYPING)
    add(k.normal, "back to the answers, as <Esc>", TYPING)
    add(k.mode, "the conversation's next mode", TYPING)
  else
    add("<Esc> <C-c>", "close, what was typed kept for the next prompt", TYPING)
    add("q", "out of typing: close, as <Esc>", TYPING)
    add(k.normal, "out of typing", TYPING)
  end
  add(k.fork, "fork mode on and off: sent to a fork of the conversation", MODES)
  add(k.new_mode, "new mode on and off: sent to a new conversation", MODES)
  add(k.debug, "put in where the debugger is paused", EDIT)
  add("<Tab> <S-Tab>", "the files the word may go on with, and through the menu", EDIT)
  add("<M-BS>", "delete the word before the cursor", EDIT)
  add("<C-a> <C-e>", "start and end of the line", EDIT)
  add("<BS> <M-BS>", "after a collapsed paste, delete it whole", EDIT)
  add("<C-o>K", "on a collapsed paste, what was pasted (again: into it)", EDIT)
  add("g?", "these keys (<C-o>g? while typing)", EDIT)
  table.insert(rows, "")
  table.insert(rows, {
    text = "/ at the start offers the agent's slash commands and relay's own.",
  })
  return rows
end

-- The rows for the form of the agent's questions (`relay.question`):
-- `multi` where several options may be picked, `several` where there is
-- more than one question.
local function form_rows(multi, several)
  local k = config.keys
  local rows, add = listing()
  add(
    "1 … 9",
    multi and "tick the option of that number, or not" or "pick the option of that number"
  )
  if multi then
    add("<Space>", "tick the option under the cursor, or not")
    add("<CR>", "send what is ticked")
  else
    add("<CR>", "pick the option under the cursor")
  end
  add("j k", "next and previous option")
  if several then
    add({ k.next_question, k.prev_question }, "next and previous question")
  end
  add("<Esc>", "back to the answers, the form left up")
  add("q", "dismiss the questions, which the agent is told")
  add("<C-c>", "stop all the agent is doing")
  add("g?", "these keys")
  return rows
end

-- The rows for the box an answer to one is typed in.
local function box_rows()
  local k = config.keys
  local rows, add = listing()
  add(k.submit, "send; with nothing typed, take back what was")
  add(k.newline, "new line")
  add("<Tab> <S-Tab>", "the files the word may go on with, and through the menu")
  add("<Esc> <C-c>", "back to the form")
  add("q", "out of typing: back to the form")
  add(k.normal, "out of typing")
  add("g?", "these keys (<C-o>g? while typing)")
  return rows
end

-- Binds `g?` in normal mode on `buf` to the rows `list()` gives.
-- `boxed`: a `common.prompt`, which closes once left: for the float, it
-- is not.
local function bind(buf, title, list, boxed)
  vim.keymap.set("n", "g?", function()
    local function show()
      require("common.help").float(list(), { title = title, close = "g?" })
    end
    if boxed then
      require("common.prompt").over(show)
    else
      show()
    end
  end, { buffer = buf, nowait = true, silent = true, desc = "relay: these keys" })
end

--- Binds `g?` in normal mode on the prompt `buf`.
function M.bind(buf, over)
  bind(buf, over and " relay prompt " or " relay prompt (docked) ", function()
    return M.rows(over)
  end, not over)
end

--- Binds `g?` on the form `buf`, as `multi` and `several` say it is.
function M.bind_form(buf, multi, several)
  bind(buf, " relay questions ", function()
    return form_rows(multi, several)
  end)
end

--- Binds `g?` on the box `buf` an answer is typed in.
function M.bind_box(buf)
  bind(buf, " relay answer ", box_rows, true)
end

return M
