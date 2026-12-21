-- `g?` in a prompt: its keys, as `config.keys` has them now, listed in a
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

--- The rows for the prompt's keys: over the answers (`over`) or docked.
function M.rows(over)
  local k = config.keys
  local rows = {}
  local function add(key, desc, group)
    local lhs = keys(key)
    if lhs then
      table.insert(rows, { key = lhs, desc = desc, group = group })
    end
  end
  local TYPING, MODES, EDIT = "typing", "where it goes", "editing"
  add(k.submit, "send", TYPING)
  add(k.newline, "new line", TYPING)
  if over then
    add(k.steer, "send now, while it answers; with nothing typed, what is queued", TYPING)
    add("<Up> <Down>", "the last message queued back, else the messages sent before", TYPING)
    add("<Esc>", "back to the answers, what was typed kept", TYPING)
    add("<C-c>", "stop the answer being written, else as <Esc>", TYPING)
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

--- Binds `g?` in normal mode on the prompt `buf`.
function M.bind(buf, over)
  vim.keymap.set("n", "g?", function()
    local function show()
      require("common.help").float(M.rows(over), {
        title = over and " relay prompt " or " relay prompt (docked) ",
        close = "g?",
      })
    end
    -- The docked prompt is `common.prompt`'s, which closes once left:
    -- for the float, it is not.
    if over then
      show()
    else
      require("common.prompt").over(show)
    end
  end, { buffer = buf, nowait = true, silent = true, desc = "relay: these keys" })
end

return M
