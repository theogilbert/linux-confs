-- Text measured in display cells, as a window shows it, rather than in
-- bytes: a name with an accent, a CJK title or an emoji is cut and
-- wrapped where it reaches the edge, not some bytes before or after.

local M = {}

local width = vim.fn.strdisplaywidth

--- `s` cut to `w` cells, whole characters, with `…` where it was cut.
--- Left as it is when it fits.
---
--- `opts.keep`     -- "start" (default) keeps the beginning: a subject
---                    keeps the words that say what it did. "end" keeps
---                    the end: a path keeps its file name.
--- `opts.ellipsis` -- "…"; "" to cut without saying so
function M.fit(s, w, opts)
  opts = opts or {}
  s = tostring(s)
  if width(s) <= w then
    return s
  end
  local mark = opts.ellipsis or "…"
  local room = w - width(mark)
  if room < 0 then
    -- No room even for the mark: as much of it as fits, never wider
    -- than asked.
    return w > 0 and M.fit(mark, w, { ellipsis = "" }) or ""
  end
  local chars = vim.fn.split(s, "\\zs")
  local out, used = {}, 0
  local from, to, step = 1, #chars, 1
  if opts.keep == "end" then
    from, to, step = #chars, 1, -1
  end
  for i = from, to, step do
    local cw = width(chars[i])
    if used + cw > room then
      break
    end
    used = used + cw
    out[#out + 1] = chars[i]
  end
  if opts.keep == "end" then
    -- Gathered back to front: put back in reading order.
    local tail = {}
    for i = #out, 1, -1 do
      tail[#tail + 1] = out[i]
    end
    return mark .. table.concat(tail)
  end
  return table.concat(out) .. mark
end

--- One line of `text` (no line break in it) as pieces at most `w`
--- cells wide.
local function wrap_line(line, w)
  if width(line) <= w then
    return { line }
  end
  local out = {}
  local cur, empty = line:match("^%s*"), true
  for space, word in line:gmatch("(%s*)(%S+)") do
    local candidate = empty and (cur .. word) or (cur .. space .. word)
    if width(candidate) <= w then
      cur, empty = candidate, false
    else
      if not empty then
        out[#out + 1] = cur
      else
        -- The first word, too long for the line: cut with the line's
        -- indent in front of it, which would otherwise be lost.
        word = cur .. word
      end
      while width(word) > w do
        local head = M.fit(word, w, { ellipsis = "" })
        if head == "" then
          -- A first character wider than the whole line goes in anyway,
          -- or nothing would ever fit and the cut would never end.
          head = vim.fn.strcharpart(word, 0, 1)
        end
        out[#out + 1] = head
        word = word:sub(#head + 1)
      end
      cur, empty = word, false
    end
  end
  if not empty then
    out[#out + 1] = cur
  end
  return out
end

--- `text` as lines at most `w` cells wide: broken at spaces, and inside
--- a word only when the word is wider than a line on its own (a URL in
--- a narrow window -- cut, rather than running off the edge unsaid).
---
--- Its own line breaks stay breaks, a blank line a blank line, and each
--- line keeps its leading whitespace on its first piece, so an indented
--- error message or a list keeps the shape it was written in. A
--- trailing `\r` is dropped.
function M.wrap(text, w)
  local out = {}
  for _, line in ipairs(vim.split(tostring(text or ""), "\n", { plain = true })) do
    line = line:gsub("\r$", "")
    if not w or w < 1 then
      out[#out + 1] = line
    else
      vim.list_extend(out, wrap_line(line, w))
    end
  end
  return out
end

return M
