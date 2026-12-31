-- The files a path being typed in a prompt may go on with, for its
-- menu: from the project's directory, `~/` or `/`. Only a help to type
-- it: what is put in is the name, and nothing more is sent.
local M = {}

-- At most this many in the menu, and looked through in a directory: it
-- is asked for at each key.
local SHOWN, READ = 200, 10000

-- The word `line` ends with, a path or not: after what one is put in,
-- quotes, brackets, claude's `@`.
local function word_of(line)
  return (line:match("[^%s\"'`()%[%]{}<>,;=]*$"):gsub("^@", ""))
end

--- The files the path before the cursor may go on with, as `complete()`
--- takes them, and the column they replace from: those of its directory
--- that begin as its last part does, directories first, hidden ones
--- once a `.` is typed. `line` is the text before the cursor. A word
--- with no `/` in it is taken for a path only with `any`.
function M.items(line, any)
  local word = word_of(line)
  if word == "" or not (any or word:find("/", 1, true)) then
    return {}
  end
  local dir, last = word:match("^(.*/)([^/]*)$")
  dir, last = dir or "", last or word
  local at = dir:gsub("^~/", function()
    return vim.uv.os_homedir() .. "/"
  end)
  if at:sub(1, 1) ~= "/" then
    at = vim.fn.getcwd() .. "/" .. at
  end
  -- Whatever the case, unless a capital is typed.
  local as_typed = last:lower() ~= last
  local found, read = {}, 0
  for name, kind in vim.fs.dir(at) do
    read = read + 1
    if read > READ then
      break
    end
    local start = name:sub(1, #last)
    if
      (as_typed and start or start:lower()) == last
      and (name:sub(1, 1) ~= "." or last:sub(1, 1) == ".")
      and not name:find("[%c]")
    then
      local folder = kind == "directory" or kind == "link" and vim.fn.isdirectory(at .. name) == 1
      table.insert(found, { name = name, folder = folder })
    end
  end
  table.sort(found, function(a, b)
    if a.folder ~= b.folder then
      return a.folder
    end
    return a.name < b.name
  end)
  -- A directory's `/` is only shown: typed, it goes on into it.
  return vim.tbl_map(function(f)
    return { word = f.name, abbr = f.name .. (f.folder and "/" or ""), folder = f.folder }
  end, vim.list_slice(found, 1, SHOWN)),
    #line - #last + 1
end

-- The word `<Tab>` was last pressed on, as `spot` gives it: its menu
-- goes on as more of it is typed, a `/` in it or not.
local asked

-- The text before the cursor, and where its last word is.
local function spot(line)
  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  local before = line:sub(1, col)
  local start = #before - #word_of(before)
  return before, ("%d:%d:%d"):format(vim.api.nvim_get_current_buf(), row, start)
end

--- `items` for `line`, the cursor's in a prompt.
function M.here(line)
  local before, word = spot(line)
  return M.items(before, word == asked)
end

--- `<Tab>` in the prompt `buf`: the menu's next item, or the files the
--- word before the cursor may go on with, a `/` in it or not; the key
--- as ever where there are none.
function M.bind(buf)
  vim.keymap.set("i", "<Tab>", function()
    local menu = require("relay.menu")
    if menu.up() then
      return menu.go()
    end
    local before, word = spot(vim.api.nvim_get_current_line())
    local found, from = M.items(before, true)
    if #found == 0 then
      return vim.api.nvim_feedkeys("\t", "n", false)
    end
    asked = word
    menu.show(from, found)
  end, { buffer = buf, nowait = true, silent = true })
  vim.keymap.set("i", "<S-Tab>", function()
    local menu = require("relay.menu")
    if menu.up() then
      menu.go(true)
    end
  end, { buffer = buf, nowait = true, silent = true })
end

return M
