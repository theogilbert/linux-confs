-- A shell command laid out to be read: where it chains others.
local M = {}

-- Words a `;` is followed by in one construct, kept on its line.
local JOINED = { ["do"] = true, ["then"] = true }

--- The byte offsets (from 1) in `command` where each command it chains
--- starts a line of its own: on the `&&`, `||` or `|` before it, or
--- after a `;`. Only those of the command itself, not what is quoted,
--- nested (`$(`, `(`, `[[`, `case`) or a here-document, and none where
--- it already breaks there.
function M.breaks(command)
  local out = {}
  -- What is open around `i`, the innermost last.
  local open = {}
  local i, heredoc = 1, false
  local function at(s)
    return command:sub(i, i + #s - 1) == s
  end
  local function push(what, n)
    table.insert(open, what)
    i = i + n
  end
  local function pop(n)
    table.remove(open)
    i = i + n
  end
  while i <= #command do
    local c, top = command:sub(i, i), open[#open]
    local starts = i == 1 or command:sub(i - 1, i - 1):find("[%s;&|(]") ~= nil
    if c == "\\" then
      i = i + 2
    elseif c == "`" then
      if top == "`" then
        pop(1)
      else
        push("`", 1)
      end
    elseif at("$(") then
      push("(", 2)
    elseif at("${") then
      push("{", 2)
    elseif c == '"' then
      if top == '"' then
        pop(1)
      else
        push('"', 1)
      end
    elseif top == '"' then
      i = i + 1
    elseif c == "'" then
      -- `$'` has escapes; a plain one ends at the next quote.
      local ansi = command:sub(i - 1, i - 1) == "$"
      i = i + 1
      while i <= #command and command:sub(i, i) ~= "'" do
        i = i + (ansi and command:sub(i, i) == "\\" and 2 or 1)
      end
      i = i + 1
    elseif c == "}" and top == "{" or c == ")" and top == "(" then
      pop(1)
    elseif c == "(" then
      push("(", 1)
    elseif top == "[[" and at("]]") then
      pop(2)
    elseif top == "case" and starts and command:find("^esac%f[^%w_]", i) then
      pop(4)
    elseif starts and command:find("^%[%[%s", i) then
      push("[[", 2)
    elseif starts and command:find("^case%s.-%sin%f[%s]", i) then
      push("case", 4)
    elseif starts and c == "#" then
      i = command:find("\n", i, true) or #command + 1
    elseif at("<<<") then
      i = i + 3
    elseif at("<<") then
      heredoc = true
      i = i + 2
    elseif c == "\n" and heredoc then
      -- Its text, and whatever comes after: left as it is.
      break
    elseif #open == 0 and (at("&&") or (c == "|" and command:sub(i - 1, i - 1) ~= ">")) then
      local op = command:match("^&&", i) or command:match("^|[|&]?", i)
      local alone = command:sub(1, i - 1):find("\n[ \t]*$") or command:find("^[ \t]*\\?\n", i + #op)
      if not alone then
        table.insert(out, i)
      end
      i = i + #op
    elseif #open == 0 and c == ";" then
      local next = command:match("^;[ \t]*()[^%s;#]", i)
      if next and not JOINED[command:match("^%w*", next)] then
        table.insert(out, next)
      end
      i = i + 1
    else
      i = i + 1
    end
  end
  return out
end

--- `segs`, the segments `{ { text, group } }` of `command`, with a line
--- break at each of its `breaks`.
function M.broken(command, segs)
  local breaks, out, from = M.breaks(command), {}, 1
  local n = 1
  for _, s in ipairs(segs) do
    local text, start = s[1], from
    from = from + #text
    while breaks[n] and breaks[n] < from do
      local cut = breaks[n] - start
      table.insert(out, { text:sub(1, cut) .. "\n", s[2] })
      text, start = text:sub(cut + 1), breaks[n]
      n = n + 1
    end
    table.insert(out, { text, s[2] })
  end
  return out
end

--- `command` coloured as `lang` and by what each part may do, broken
--- where it chains another: segments `{ { text, group } }` with the
--- breaks in their text. As the question whether it may run shows it,
--- and wherever it is shown to be read rather than run past.
function M.painted(command, lang)
  local risk = require("relay.risk")
  local segs = require("relay.highlight").segments(command, lang, "RelayCommand")
  return M.broken(command, risk.paint(risk.commands(command), segs))
end

--- Segments with line breaks in their text as lines and the colours
--- over them, `{ row, col, end_col, group }` from 0.
function M.lines(segs)
  local lines, marks = { "" }, {}
  for _, s in ipairs(segs) do
    local parts = vim.split(s[1], "\n", { plain = true })
    for i, part in ipairs(parts) do
      if i > 1 then
        table.insert(lines, "")
      end
      local row, col = #lines - 1, #lines[#lines]
      lines[#lines] = lines[#lines] .. part
      if s[2] and #part > 0 then
        table.insert(marks, { row, col, col + #part, s[2] })
      end
    end
  end
  return lines, marks
end

return M
