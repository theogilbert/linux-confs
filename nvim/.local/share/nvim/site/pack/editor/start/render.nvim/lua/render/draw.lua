-- Blocks, as the lines they are drawn as.
--
-- `render.markdown` says what each part of a text is; this says what it
-- looks like: prose wrapped to the width there is, a heading without its
-- hashes, a table ruled and padded, a list item hanging under its
-- bullet, a citation behind a bar. What comes out is lines of chunks --
-- `{ text, hl }`, with `ref` on the ones that point somewhere and
-- `style` on the ones written with a weight -- which is the shape
-- virtual text takes as it is, and which `M.flatten` turns into lines
-- and extmarks for a real buffer.
--
-- Everything a caller might draw differently is an option, so that the
-- same drawing serves a page of its own and a comment set inside
-- something else:
--
--   width        the most a line of prose may reach, `lead` included;
--                nil for no wrapping at all
--   code         the same for what means what it means by its columns
--                -- a fence, a table -- and `false` for never; `width`
--                when it is left out
--   tables       the most a table may reach, `lead` included, where
--                its cells may wrap: its columns narrowed and the
--                words in them wrapped onto more lines of the row, and
--                each row drawn as a record (`head: value` on a line
--                each) where a column would be narrower than
--                `M.NARROWEST`. nil for a table held to `code`, a cell
--                that does not fit cut with an ellipsis
--   table_floor  with `tables`, `"word"` to narrow no column below its
--                longest word, and to draw a table that cannot fit
--                even so at that width, past `tables`, rather than as
--                records: for a window that scrolls sideways. nil for
--                `M.NARROWEST` and records
--   lead         what stands in front of every line (a rail, a margin),
--                in `lead_hl`
--   hl           the colour of the words; nil for the window's own
--   groups       `{ meta, citation, heading, head, ok, math, rule,
--                band, ruler }` -- `heading` and `ruler` are prefixes,
--                and the level goes on the end; `band` is a heading's
--   headings     how each level of heading stands out, beyond its
--                colour: a list, by level, of `{ above, band, rule }`
--                -- `above` blank lines before it at the least, `band`
--                a ground across the whole width under it (`true` for
--                `groups.band`, or a group), `rule` a character ruled
--                across the width under it, in `groups.ruler`. nil, or
--                `false` for a level, is the colour alone
--   glyphs       `{ bullets, tasks, citation }`
--   inline(text) a line as `drawn, runs` (`render.markdown.inline`)
--   paint(lines, lang)  code, coloured, as `render.syntax.paint` gives
--                it; nil for code in one colour
--   custom(block, ctx, lead, hl)  draws a block this module does not
--                know, and says so by returning true; `ctx` is `{ body,
--                front, emit, code, width }`, the pieces it is drawn
--                with, where `body(lead, text, hl, sign, runs, cap, band)`
--                is one line wrapped and put down
--
-- Each line carries `row`, the line of the source its block began on,
-- and a heading's first line `heading`, its words -- which is what a
-- reader needs to put the cursor back and to follow `#a-heading`. A
-- line of a fence's box carries `code`, its borders being a table's, and
-- `fence`, `{ lines, at }`: the code as it was typed, which the box pads,
-- untabs and may fold, and which line of it this is (nil on a border).

local M = {}

--- How many columns `s` takes. Not `strdisplaywidth` alone: that
--- measures as the current window would wrap it, and with 'breakindent'
--- or 'showbreak' there a line longer than the window is counted wider
--- than it is drawn -- a box whose right border is a few columns out.
--- A tab is the one character whose width is the window's to say.
local function width_of(s)
  if s:find("\t", 1, true) then
    return vim.fn.strdisplaywidth(s)
  end
  return vim.api.nvim_strwidth(s)
end
M.width = width_of

M.GROUPS = {
  meta = "RenderMeta",
  citation = "RenderCitation",
  heading = "RenderHeading",
  head = "RenderTableHead",
  ok = "RenderOk",
  math = "RenderMath",
  rule = "RenderMeta",
  band = "RenderHeadingBand",
  ruler = "RenderHeadingRule",
}

M.GLYPHS = {
  bullets = { "•", "◦", "▪" },
  tasks = { "☐", "✓" },
  citation = "▎ ",
}

--- The longest prefix of `s` that fits in `width` columns, whole
--- characters only.
function M.fit(s, width)
  local out, w = "", 0
  for i = 0, vim.fn.strchars(s) - 1 do
    local ch = vim.fn.strcharpart(s, i, 1)
    local cw = width_of(ch)
    if w + cw > width then
      -- A first character wider than the room it is given goes in
      -- anyway; otherwise nothing ever fits and the cut never ends.
      if out == "" then
        out = ch
      end
      break
    end
    out, w = out .. ch, w + cw
  end
  return out
end

--- `text`, cut into lines no wider than `width` columns.
---
--- Broken at spaces, and inside a word only when the word is wider than
--- a whole line on its own -- a URL in a narrow split. Cutting one is
--- ugly; the alternative is a line that stops in the middle and does
--- not say so.
---
--- The line's own leading whitespace survives on the first piece, so an
--- indented line keeps the shape it was written in.
function M.wrap(text, width)
  if not width or width < 1 or width_of(text) <= width then
    return { text }
  end
  local out = {}
  local line, empty = text:match("^%s*"), true
  for space, word in text:gmatch("(%s*)(%S+)") do
    local candidate = empty and (line .. word) or (line .. space .. word)
    if width_of(candidate) <= width then
      line, empty = candidate, false
    else
      if not empty then
        table.insert(out, line)
      end
      while width_of(word) > width do
        local head = M.fit(word, width)
        table.insert(out, head)
        word = word:sub(#head + 1)
      end
      line, empty = word, false
    end
  end
  if not empty then
    table.insert(out, line)
  end
  return #out > 0 and out or { text }
end

--- The chunks of `runs` covering bytes [from, to) of the line they were
--- made for, cut to fit -- which is what a wrapped line needs, since
--- the colours were worked out against the line whole.
function M.slice(runs, from, to)
  local out, at = {}, 1
  for _, run in ipairs(runs) do
    local first, last = at, at + #run[1]
    at = last
    local a, b = math.max(first, from), math.min(last, to)
    if b > a then
      -- What the run points at goes with every piece of it: a link
      -- wrapped across two lines is one link, and the key that follows
      -- it is pressed on whichever half the cursor is on.
      table.insert(
        out,
        { run[1]:sub(a - first + 1, b - first), run[2], ref = run.ref, style = run.style }
      )
    end
  end
  return out
end

--- `text` wrapped to `room`, as the pieces it comes to and the colours
--- of each (`{ text, runs }`): the cut a wrapped line makes, for what is
--- drawn inside something -- a cell, a box -- rather than on a line.
function M.pieces(text, runs, room)
  local cut, cursor = {}, 1
  for _, piece in ipairs(M.wrap(text, room)) do
    local at = text:find(piece, cursor, true) or cursor
    cursor = at + #piece
    table.insert(cut, { text = piece, runs = runs and M.slice(runs, at, at + #piece) or nil })
  end
  return cut
end

--- How wide `chunks` is drawn.
function M.measure(chunks)
  local w = 0
  for _, chunk in ipairs(chunks) do
    w = w + width_of(chunk[1])
  end
  return w
end

--- How narrow a column of a table whose cells wrap may get: narrower,
--- and the words in it are broken more than they are read, so the
--- table is drawn as records instead.
M.NARROWEST = 8

-- The rules of a table: the corners, the tees and the cross.
local RULE = {
  top = { "┌", "┬", "┐" },
  head = { "├", "┼", "┤" },
  bottom = { "└", "┴", "┘" },
}

--- `runs` with each tab as the spaces it reaches the next stop with: a
--- tab behind a border would stop somewhere else than it did at the
--- start of a line, and is not one width to measure.
local function untabbed(runs)
  local stop = vim.go.tabstop
  local out, col = {}, 0
  for _, run in ipairs(runs) do
    local text = ""
    for plain, tab in run[1]:gmatch("([^\t]*)(\t?)") do
      text, col = text .. plain, col + width_of(plain)
      if tab ~= "" then
        local gap = stop - col % stop
        text, col = text .. (" "):rep(gap), col + gap
      end
    end
    table.insert(out, { text, run[2] })
  end
  return out
end

--- `blocks` (`render.markdown.blocks`) as lines of chunks. See the top
--- of this file for `opts`.
function M.blocks(blocks, opts)
  opts = opts or {}
  local groups = vim.tbl_extend("force", M.GROUPS, opts.groups or {})
  local glyphs = vim.tbl_extend("force", M.GLYPHS, opts.glyphs or {})
  local inline = opts.inline
    or function(text)
      return require("render.markdown").inline(text)
    end
  local limit = opts.width
  -- The width a line of *code* may reach, which is not the same
  -- question. A sentence broken at a space is the same sentence; a
  -- fence and a ruled table mean what they mean by their columns, and
  -- folding one at the edge of a narrow window destroys the thing being
  -- shown. A caller with somewhere for a long line to go -- a real
  -- window, which can be scrolled sideways -- says `code = false`.
  local code = opts.code
  if code == nil then
    code = limit
  end
  local out = {}
  local heading
  local bar = glyphs.citation or ""
  local cited = 0
  -- The source line the block being drawn began on.
  local row

  local spaced = require("render.emoji").spaced
  local function emit(line)
    -- Whatever drew it, and the file itself, may have put U+FE0F in.
    for _, chunk in ipairs(line) do
      chunk[1] = spaced(chunk[1])
    end
    line.row = row
    table.insert(out, line)
  end

  --- What stands at the front of a line: `lead` as chunks, the margin's
  --- part in the lead's colour and each citation bar in its own.
  local function front(lead)
    local chunks = {}
    local own = lead:sub(1, #lead - #bar * cited)
    if own ~= "" then
      table.insert(chunks, { own, opts.lead_hl })
    end
    for _ = 1, cited do
      table.insert(chunks, { bar, groups.citation })
    end
    return chunks
  end

  -- One line of text, wrapped and put down behind `lead`. `sign` is
  -- what stands in front of the first piece only -- a bullet, a number
  -- -- and the pieces after it are indented past where it would be, so
  -- a wrapped item stays inside its column. `{ text, hl }` for a sign
  -- in a colour of its own. `cap` is the width to break at: absent is
  -- the prose limit, and `false` is no breaking at all. `band` is a
  -- ground under the words -- the half of a diff a line is in -- with
  -- the words' own colours laid over it.
  local function body(lead, text, hl, sign, runs, cap, band)
    local sign_hl
    if type(sign) == "table" then
      sign, sign_hl = sign[1], sign[2]
    end
    sign = sign or ""
    local pad = (" "):rep(width_of(sign))
    if cap == nil then
      cap = limit
    end
    local room = cap and (cap - width_of(lead) - #pad)
    local cursor = 1
    for j, piece in ipairs(M.wrap(text, room)) do
      local marker = j > 1 and pad or sign
      local line = front(lead)
      if not runs and not sign_hl then
        table.insert(line, { marker .. piece, band or hl })
      elseif not runs then
        table.insert(line, { marker, sign_hl })
        table.insert(line, { piece, band or hl })
      else
        local at = text:find(piece, cursor, true) or cursor
        cursor = at + #piece
        if marker ~= "" then
          table.insert(line, { marker, j == 1 and sign_hl or band or hl })
        end
        for _, run in ipairs(M.slice(runs, at, at + #piece)) do
          local colour = run[2] or hl
          table.insert(line, {
            run[1],
            band and { band, colour } or colour,
            ref = run.ref,
            style = run.style,
          })
        end
      end
      emit(line)
    end
  end

  --- A table too wide to be one in `room`: each row a record, its
  --- values one under the other behind the column's name, wrapped
  --- under themselves, and a rule between records.
  local function records(lead, grid, columns, room, hl)
    local head = grid[1] or {}
    local names, widest = {}, 0
    for c = 1, columns do
      local name = vim.trim(head[c] and head[c].text or "")
      names[c] = (name ~= "" and name or ("#" .. c)) .. ":"
      widest = math.max(widest, width_of(names[c]))
    end
    -- The names take a third of the room at most; one longer is on a
    -- line of its own, above its value.
    widest = math.min(widest, math.max(math.floor(room / 3), 4))
    local value = math.max(room - widest - 1, 1)
    local first = row
    for r = 2, #grid do
      row = first + r
      if r > 2 then
        local line = front(lead)
        table.insert(line, { ("╌"):rep(math.min(room, 40)), groups.meta })
        emit(line)
      end
      for c = 1, columns do
        local name = names[c]
        if width_of(name) > widest then
          local line = front(lead)
          table.insert(line, { name, groups.head })
          emit(line)
          name = ""
        end
        local cell = grid[r][c] or { text = "" }
        for n, piece in ipairs(M.pieces(cell.text, cell.runs, value)) do
          local line = front(lead)
          local label = n == 1 and name or ""
          table.insert(line, { label, groups.head })
          table.insert(line, { (" "):rep(widest - width_of(label) + 1) })
          for _, run in ipairs(piece.runs or { { piece.text } }) do
            table.insert(line, { run[1], run[2] or hl, ref = run.ref, style = run.style })
          end
          emit(line)
        end
      end
    end
  end

  --- A pipe table, drawn as a table.
  ---
  --- Markdown's own is a table only in the sense that the columns are
  --- named: the cells line up in the source when its author lined them
  --- up by hand and not otherwise. Ruled and padded, the columns line up
  --- because they are columns, which is the whole reason the author
  --- reached for a table instead of a list.
  ---
  --- Too wide for the room, the columns give up room from the widest
  --- first -- a table of ids and sentences is nearly all sentence. Held
  --- to `code`, a cell that then does not fit is cut with an ellipsis:
  --- a ruled table cannot wrap at the window's edge, a rule that wraps
  --- being two rules. Given `tables`, its cells wrap inside their rows
  --- instead, nothing cut, with a rule between rows once one takes more
  --- than a line; and where even that leaves a column too narrow to
  --- read, each row is a record.
  local function tabled(lead, block, hl)
    local grid, widths, columns = {}, {}, 0
    for r, cells in ipairs(block.rows) do
      grid[r] = {}
      for c, cell in ipairs(cells) do
        local text, runs = inline(cell)
        grid[r][c] = { text = text, runs = runs }
        widths[c] = math.max(widths[c] or 0, width_of(text))
        columns = math.max(columns, c)
      end
    end
    if columns == 0 then
      return
    end
    for c = 1, columns do
      widths[c] = widths[c] or 0
    end

    local wrap = opts.tables ~= nil
    -- Three columns per cell that are not the cell: a rule and the
    -- space on either side of the words, plus the rule that closes the
    -- last one.
    local fence = wrap and opts.tables or code
    local room = fence and (fence - width_of(lead))
    -- The narrowest a column is made: a column of cells wrapped keeps
    -- room for a few words, one cut keeps room for its ellipsis.
    local floor = wrap and M.NARROWEST or 3
    -- ...or, asked to, no narrower than its longest word: a word broken
    -- across two lines of a cell is read as two, and a window that can
    -- be scrolled sideways is a better place for the rest of the table.
    local by_word = wrap and opts.table_floor == "word"
    local floors = {}
    for c = 1, columns do
      floors[c] = floor
      if by_word then
        floors[c] = 1
        for r = 1, #grid do
          local cell = grid[r][c]
          for word in (cell and cell.text or ""):gmatch("%S+") do
            floors[c] = math.max(floors[c], width_of(word))
          end
        end
      end
    end
    if room then
      local total = 1
      for c = 1, columns do
        total = total + widths[c] + 3
      end
      while total > room do
        local widest, at = 0, nil
        for c = 1, columns do
          if widths[c] > widest and widths[c] > floors[c] then
            widest, at = widths[c], c
          end
        end
        -- Nothing left to give.
        if not at then
          break
        end
        widths[at], total = widths[at] - 1, total - 1
      end
      -- Too narrow even so: records, which any width can hold. Held to
      -- `code`, a window this narrow gets a table that runs past its
      -- edge, which is at least a table -- and so does one whose
      -- columns are held to their words.
      if wrap and not by_word and total > room then
        return records(lead, grid, columns, room, hl)
      end
    end

    local function rule(kind, dash)
      local parts = { RULE[kind][1] }
      for c = 1, columns do
        table.insert(parts, (dash or "─"):rep(widths[c] + 2))
        table.insert(parts, c < columns and RULE[kind][2] or RULE[kind][3])
      end
      local line = front(lead)
      table.insert(line, { table.concat(parts), groups.meta })
      return line
    end

    -- Each row's cells as the lines they take: one, cut to fit, held to
    -- `code`; as many as their words need, given `tables`.
    local tall = false
    local laid = {}
    for r, cells in ipairs(grid) do
      laid[r] = {}
      for c = 1, columns do
        local cell = cells[c] or { text = "" }
        local text, runs = cell.text, cell.runs
        if wrap then
          laid[r][c] = M.pieces(text, runs, widths[c])
          tall = tall or (r > 1 and #laid[r][c] > 1)
        else
          if width_of(text) > widths[c] then
            local kept = M.fit(text, math.max(widths[c] - 1, 0))
            runs = runs and M.slice(runs, 1, #kept + 1) or nil
            text = kept .. "…"
            if runs then
              table.insert(runs, { "…" })
            end
          end
          laid[r][c] = { { text = text, runs = runs } }
        end
      end
    end

    local first = row
    emit(rule("top"))
    for r = 1, #grid do
      -- The source has a delimiter row under the head, so the second
      -- row of the table is the third line of it.
      row = first + (r == 1 and 0 or r)
      -- The head in a colour of its own: it is what the columns are
      -- called and not one of the values in them.
      local colour = r == 1 and groups.head or hl
      local height = 1
      for c = 1, columns do
        height = math.max(height, #laid[r][c])
      end
      for n = 1, height do
        local line = front(lead)
        for c = 1, columns do
          local piece = laid[r][c][n] or { text = "" }
          local text, runs = piece.text, piece.runs
          local slack = widths[c] - width_of(text)
          local left = (block.align[c] == "right" and slack)
            or (block.align[c] == "center" and math.floor(slack / 2))
            or 0
          table.insert(line, { "│", groups.meta })
          table.insert(line, { (" "):rep(left + 1), colour })
          for _, run in ipairs(runs or { { text } }) do
            table.insert(line, { run[1], run[2] or colour, ref = run.ref, style = run.style })
          end
          table.insert(line, { (" "):rep(slack - left + 1), colour })
        end
        table.insert(line, { "│", groups.meta })
        emit(line)
      end
      if r == 1 then
        emit(rule("head"))
      elseif tall and r < #grid then
        -- Rows of several lines each, told apart.
        emit(rule("head", "╌"))
      end
    end
    emit(rule("bottom"))
  end

  --- A fence, as a box around its code: the borders say where the code
  --- starts and stops, which is all the backticks were for, and the top
  --- one carries the language. Nothing is rendered inside it: code that
  --- says `:tada:` says `:tada:`, and code that says `[a](b)` says
  --- `[a](b)`. In the colours of its language where there is a painter
  --- for it.
  local function coded(lead, block, hl)
    -- A fence set in under a list item has its box set in as far, and
    -- that much of the indent is not the code's.
    local indent = block.fence:match("^%s*")
    local inset = (" "):rep(width_of(indent))
    local lines = {}
    for k, l in ipairs(block.lines) do
      lines[k] = l:sub(math.min(#l:match("^%s*"), #indent) + 1)
    end
    local colours = opts.paint and block.lang and opts.paint(lines, block.lang) or {}

    -- A border and a space on either side of the code.
    local room = code and math.max(code - width_of(lead) - #inset - 4, 1)
    local name = block.lang or ""
    if room and width_of(name) + 2 > room then
      name = room > 2 and M.fit(name, room - 2) or ""
    end
    local width = name ~= "" and width_of(name) + 2 or 1
    local laid = {}
    for k, l in ipairs(lines) do
      local runs = untabbed(colours[k] or { { l } })
      local text = ""
      for _, run in ipairs(runs) do
        text = text .. run[1]
      end
      laid[k] = M.pieces(text, runs, room)
      for _, piece in ipairs(laid[k]) do
        width = math.max(width, width_of(piece.text))
      end
    end

    local at
    local function put(...)
      local line = front(lead)
      if inset ~= "" then
        table.insert(line, { inset })
      end
      vim.list_extend(line, { ... })
      line.code = true
      line.fence = { lines = lines, at = at }
      emit(line)
      return line
    end

    local first = row
    local title = name ~= "" and ("─ " .. name .. " ") or ""
    local rest = width + 2 - width_of(title)
    put({ RULE.top[1] .. title .. ("─"):rep(rest) .. RULE.top[3], groups.meta })
    for k, pieces in ipairs(laid) do
      row, at = first + k, k
      for _, piece in ipairs(pieces) do
        local line = put({ "│", groups.meta }, { " ", hl })
        for _, run in ipairs(piece.runs) do
          table.insert(line, { spaced(run[1]), run[2] or hl })
        end
        local slack = width - width_of(piece.text)
        table.insert(line, { (" "):rep(slack + 1), hl })
        table.insert(line, { "│", groups.meta })
      end
    end
    -- Closed even where the fence is not yet, on the last line it has.
    row, at = first + #lines + (block.close and 1 or 0), nil
    put({ RULE.bottom[1] .. ("─"):rep(width + 2) .. RULE.bottom[3], groups.meta })
  end

  --- Whether `line` is blank: nothing on it past what stands in front
  --- of every line.
  local function blank(line, lead)
    local text = ""
    for _, chunk in ipairs(line) do
      text = text .. chunk[1]
    end
    return vim.trim(text) == vim.trim(lead)
  end

  --- A heading without its hashes. There is no bigger type in a
  --- terminal, so rank is told by what a page has besides size: a
  --- colour and a weight per level (`groups.heading`), and for the
  --- levels `opts.headings` styles, space above, a band under the words
  --- and a rule under the line -- which read from across the room,
  --- whatever the colourscheme makes of the colours.
  function heading(left, block, prose, runs)
    local level = math.min(block.level or 1, 6)
    local colour = groups.heading .. level
    local style = opts.headings and opts.headings[level] or {}
    local across = math.max((limit or 72) - width_of(left), 3)

    -- Space above, made up to `above` from the blank lines the source
    -- already has -- and none at the top, where there is nothing to be
    -- apart from. Each one is the line before's, so that a heading is
    -- still found at its words.
    if style.above and #out > 0 then
      local have = 0
      while have < #out and blank(out[#out - have], left) do
        have = have + 1
      end
      for _ = have + 1, style.above do
        local line = front(left)
        line.row = out[#out].row
        table.insert(out, line)
      end
    end

    local band = style.band == true and groups.band or style.band or nil
    local before = #out
    if band then
      -- A space inside either end, as a label has, and the band carried
      -- on to the width of the page.
      body(left, prose, colour, { " ", band }, runs or { { prose } }, limit and limit - 1, band)
      for i = before + 1, #out do
        local line = out[i]
        local slack = across - (M.measure(line) - width_of(left))
        if slack > 0 then
          table.insert(line, { (" "):rep(slack), band })
        end
      end
    else
      body(left, prose, colour, nil, runs)
    end
    if out[before + 1] then
      out[before + 1].heading = prose
    end
    if style.rule then
      local line = front(left)
      table.insert(line, { style.rule:rep(across), groups.ruler .. level })
      emit(line)
    end
  end

  local ctx = { body = body, front = front, emit = emit }

  local function draw(left, list, hl)
    for _, block in ipairs(list) do
      row = block.row
      ctx.code, ctx.width = code, limit
      local custom = opts.custom and opts.custom(block, ctx, left, hl)
      if custom then
        row = block.row
      elseif block.kind == "code" then
        coded(left, block, hl)
      elseif block.kind == "definition" then
        -- Where a name goes, said for the links that use it: nothing to
        -- read on its own.
        row = block.row
      elseif block.kind == "table" then
        -- Under an item, hanging where the item's words do.
        local under = block.of and ("  "):rep(block.depth or 0) .. (" "):rep(block.of.width or 2)
          or ""
        tabled(left .. under, block, hl)
      elseif block.kind == "math" then
        -- A displayed formula on lines of its own, one per row of it,
        -- set in from the prose as a page centres one. Measured like
        -- code: a formula broken at a space is not the formula.
        local tex = require("render.tex")
        for _, l in ipairs(tex.lines(table.concat(block.lines, " "))) do
          body(left, l, groups.math, "  ", nil, code)
        end
      elseif block.kind == "rule" then
        local across = (limit or 72) - width_of(left)
        local line = front(left)
        table.insert(line, { ("─"):rep(math.max(across, 3)), groups.rule })
        emit(line)
      elseif block.kind == "item" then
        -- A list item, as a page draws one: a bullet for the level it is
        -- at, or its number, then its box if it is a task -- and every
        -- line it wraps to, and every line that carries it on, hanging
        -- under the words rather than under the bullet.
        local prose, runs = inline(block.text)
        local inset = ("  "):rep(block.depth)
        local sign
        if block.of then
          sign = inset .. (" "):rep(block.of.width or 2)
        else
          local glyph = block.marker
          if glyph == "-" then
            glyph = glyphs.bullets[block.depth % #glyphs.bullets + 1]
          end
          glyph = glyph .. " "
          -- A task is its box and not a bullet as well, as on a page:
          -- the box already says "this is an item".
          local tick = ""
          if block.task ~= nil then
            tick = (block.task and glyphs.tasks[2] or glyphs.tasks[1]) .. " "
            if block.marker == "-" then
              glyph = ""
            end
          end
          block.width = width_of(glyph .. tick)
          sign = {
            inset .. glyph .. tick,
            block.task and groups.ok or block.task == false and groups.meta or hl,
          }
        end
        body(left, prose, hl, sign, runs)
      elseif block.kind == "citation" then
        -- What somebody quoted, behind a bar and in the quiet colour:
        -- the one part of a text that is somebody else speaking. The
        -- bar goes on the left, so that a wrapped line keeps it and a
        -- table inside the citation is measured against what is left.
        cited = cited + 1
        draw(left .. bar, block.blocks, groups.citation)
        cited = cited - 1
      else
        local prose, runs = inline(block.text)
        if block.kind == "heading" then
          heading(left, block, prose, runs)
        else
          body(left, prose, hl, nil, runs)
        end
      end
    end
  end

  draw(opts.lead or "", blocks, opts.hl)
  return out
end

--- The same lines as plain strings, plus the highlights to paint over
--- them -- for a real buffer rather than virtual text. Rows are 0-based
--- and offset by `first_row`; columns are byte offsets, which is what
--- extmarks want.
---
--- ...and third, where each of the things the text points at ended up:
--- `{ row, col, end_col, ref }`, which is what a key that follows a
--- link looks the cursor up in.
---
--- `pause`, where given, is called every so many lines.
function M.flatten(rendered, first_row, pause)
  first_row = first_row or 0
  local lines, hls, refs = {}, {}, {}
  for i, chunks in ipairs(rendered) do
    local parts, col = {}, 0
    for _, chunk in ipairs(chunks) do
      if chunk.ref then
        table.insert(refs, {
          row = first_row + i - 1,
          col = col,
          end_col = col + #chunk[1],
          ref = chunk.ref,
        })
      end
      if chunk[2] or chunk.style then
        -- A chunk asking for a band behind a colour comes out as two
        -- highlights over the same bytes, the band first: extmarks are
        -- composed rather than replaced, so what is drawn is the band's
        -- background with the colour's foreground on it.
        local function over(group)
          table.insert(hls, {
            row = first_row + i - 1,
            col = col,
            end_col = col + #chunk[1],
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
      parts[#parts + 1] = chunk[1]
      col = col + #chunk[1]
    end
    table.insert(lines, table.concat(parts))
    if pause and i % 500 == 0 then
      pause()
    end
  end
  return lines, hls, refs
end

return M
