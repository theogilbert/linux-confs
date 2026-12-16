-- Diff backends behind one interface.
--
--   diff.compute(old_text, new_text, opts, cb)
--   opts: { backend, path, bufnr, filetype }
--   cb({ hunks, spans, dropped, engine })
--
--     hunks  = { { start_a, count_a, start_b, count_b }, ... }, 1-based,
--              `a` = old_text, `b` = new_text (vim.diff's own naming).
--              count_a > 0, count_b == 0 is a pure deletion; the reverse
--              is a pure addition.
--     spans  = { { line, col_start, col_end, kind }, ... } | nil
--              character ranges within a line of `b` ("add") or `a`
--              ("delete"), when the backend can produce them.
--     pairs  = { [new line] = old line } | nil
--     anchor = { [old line] = new line } | nil
--              the backend's own row alignment, where it has one: which
--              old line a new line answers to, and which new line an old
--              line belongs above. `vim.diff` has neither -- a hunk is
--              all it can say.
--     dropped = changes difftastic reported as cosmetic.
--     unavailable = true when structural was asked for and difftastic
--              could not answer -- not installed, or it failed here.
--     prose  = true when difftastic answered but had no parser for this
--              file, so what it compared were words and not a tree.
--     engine  = what actually ran, for the header.
--
-- The callback is real, not decorative: vim.diff is synchronous and
-- in-process, difftastic is a subprocess costing tens to hundreds of
-- milliseconds. Both report back through vim.schedule so callers never
-- have to care which one they got.
--
-- Failures degrade, they do not raise. A missing binary, a nonzero exit or
-- unparseable output all fall back to the line backend rather than showing
-- the reviewer a stack trace.

local config = require("uatis.config")

local M = {}

-- ------------------------------------------------------------------
-- Line backend -- vim.diff
-- ------------------------------------------------------------------

-- No `linematch`. It re-pairs lines inside a replacement block by
-- similarity, which sounds like what a reviewer wants and empirically is
-- not: rewriting one line and appending a new function below it makes it
-- pair the rewritten line with a line in the NEW function instead, so the
-- removed line is drawn several lines away from where it lived, next to
-- unrelated code.
--
-- Histogram rather than Myers, though, which is where this parts company
-- with git's default. Both are minimal; where they differ is WHICH
-- minimal edit script they pick, and Myers picks badly on a file that has
-- been restructured. A test file whose functions moved into a class comes
-- back from Myers as one hunk over the whole body -- a one-word change to
-- an import three lines above gets swallowed by it -- and from histogram
-- as three, with that import line paired 1:1 as its own hunk.
--
-- The cost of a lumpy hunk is higher here than in a patch view. Git
-- prints the unchanged lines inside a hunk with a space in front of them;
-- this renderer draws the whole old block in red above the whole new
-- block in green, so a hunk that reaches too far reads as "all of this
-- was replaced". Hunk boundaries are a rendering decision here, not just
-- a presentational one, which is what tips it -- and `diff.line.algorithm`
-- puts it back if matching the forge's default matters more.
-- Both sides get a trailing newline. Without one, `vim.diff` treats the
-- final line as incomplete and stops reporting minimal hunks at the end
-- of the text: appending a line comes back as "replace the last line with
-- these two" rather than "add one line". Verified directly -- `semaphore`
-- vs `semaphores` split per character gives `{9,1,9,2}` unterminated and
-- `{9,0,10,1}` terminated. Blob text arrives here with its trailing
-- newline already stripped, so this is always the unterminated case.
--- ...with one exception: an empty side has NO lines, and `"" .. "\n"` is
--- one empty line. That phantom line then pairs with the first blank line
--- in the other side, so a wholly new file comes back as two additions
--- with one of its blank lines left unmarked, sitting between them as
--- though it had always been there.
local function terminate(text)
  return text == "" and "" or (text .. "\n")
end

local function line_hunks(old_text, new_text)
  local indices = vim.diff(terminate(old_text), terminate(new_text), {
    result_type = "indices",
    algorithm = config.diff.line.algorithm,
  }) or {}
  local hunks = {}
  for _, h in ipairs(indices) do
    table.insert(hunks, { start_a = h[1], count_a = h[2], start_b = h[3], count_b = h[4] })
  end
  return hunks
end

local function is_word_byte(s, i0)
  local c = s:sub(i0 + 1, i0 + 1)
  return c ~= "" and c:match("[%w_]") ~= nil
end

--- The part of `new_line` that differs from `old_line`, as 0-based
--- col_start (inclusive) and col_end (exclusive), expanded outwards to
--- whole words. Returns nil when the two lines are identical.
---
--- Trimming the shared prefix and suffix is what the eye is doing anyway.
--- Expanding to word boundaries afterwards matters because a raw
--- character trim cuts inside words wherever the old and new text happen
--- to share letters -- `semaphore` becoming `semaphores` would otherwise
--- highlight a lone `s`, which points at the change without showing it.
function M.word_span(old_line, new_line)
  if old_line == new_line then
    return nil
  end
  local pre = 0
  while pre < #old_line and pre < #new_line
    and old_line:byte(pre + 1) == new_line:byte(pre + 1) do
    pre = pre + 1
  end
  local suf = 0
  while suf < (#old_line - pre) and suf < (#new_line - pre)
    and old_line:byte(#old_line - suf) == new_line:byte(#new_line - suf) do
    suf = suf + 1
  end
  local s, e = pre, #new_line - suf
  while s > 0 and is_word_byte(new_line, s - 1) and is_word_byte(new_line, s) do
    s = s - 1
  end
  while e < #new_line and is_word_byte(new_line, e - 1) and is_word_byte(new_line, e) do
    e = e + 1
  end
  if e <= s then
    return nil
  end
  return s, e
end

-- ------------------------------------------------------------------
-- Intra-line diff
-- ------------------------------------------------------------------

--- Splits a block of lines into words, whitespace runs, and single other
--- characters. Punctuation stays one token per character so that `(`,
--- `,` and `)` can be marked independently of the identifiers near them.
---
--- Every token carries the line it came from, and the line breaks
--- themselves are tokens. That is what lets a change be tracked ACROSS
--- lines: reflowing a signature onto three lines is then an insertion of
--- two line breaks and some indentation, rather than one line replaced by
--- three unrelated ones.
---
--- `limit`, where given, is a ceiling this gives up at: past that many
--- tokens it returns nil instead of finishing. Counted as it goes rather
--- than measured afterwards, because splitting the block IS the cost the
--- ceiling exists to avoid -- a rewritten fifty-thousand-line file is
--- half a second of it, and finding that out at the end means having
--- already spent it.
local function tokenize(lines, limit)
  local toks, n = {}, 0
  for ln, line in ipairs(lines) do
    local i = 1
    while i <= #line do
      local a, b = line:find("^[%w_]+", i)
      if not a then
        a, b = line:find("^%s+", i)
      end
      if not a then
        a, b = i, i
      end
      n = n + 1
      toks[n] = { text = line:sub(a, b), line = ln, col = a - 1 }
      i = b + 1
    end
    if ln < #lines then
      -- Zero width on purpose: it aligns, but there is nothing to paint.
      n = n + 1
      toks[n] = { text = "\n", line = ln, col = #line, newline = true }
    end
    if limit and n > limit then
      return nil
    end
  end
  return toks
end

--- Diffs two sequences of strings by handing them to `vim.diff` as lines.
--- Reuses the built-in implementation rather than writing an LCS by hand;
--- the tokens come from a single line, so none of them can contain the
--- newline used to join them.
---
--- Deliberately NOT `config.diff.line.algorithm`. That setting is about where
--- a HUNK should begin and end, which is a question about how a file
--- reads. This is a token stream inside one replacement, already re-paired
--- afterwards by `align_block`, and it wants the plain minimal answer
--- whatever the file-level setting says.
local function seq_diff(a, b)
  if #a == 0 and #b == 0 then
    return {}
  end
  -- An empty side is answered here rather than handed on. Joining no
  -- tokens gives `""`, and the termination below turns that into `"\n"`
  -- -- one empty line, not none -- so vim.diff reports a replacement of
  -- one token that is not there, and the caller indexes past the end of
  -- the array. Comparing an empty line against a real one is enough to
  -- reach it.
  if #a == 0 then
    return { { 0, 0, 1, #b } }
  end
  if #b == 0 then
    return { { 1, #a, 0, 0 } }
  end
  -- Terminated, for the same reason line_hunks terminates its input:
  -- otherwise an edit at the end of a line stops being reported
  -- minimally, and every intra-line diff has an end.
  return vim.diff(table.concat(a, "\n") .. "\n", table.concat(b, "\n") .. "\n", {
    result_type = "indices",
  }) or {}
end

local function levenshtein(a, b)
  if a == b then
    return 0
  end
  local prev, cur = {}, {}
  for j = 0, #b do
    prev[j] = j
  end
  for i = 1, #a do
    cur[0] = i
    local ai = a:byte(i)
    for j = 1, #b do
      local cost = (ai == b:byte(j)) and 0 or 1
      cur[j] = math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
    end
    prev, cur = cur, prev
  end
  return prev[#b]
end

--- How alike two tokens are, 0..1. Decides whether a replaced token is
--- worth diffing character by character: `semaphore` and `semaphores`
--- share almost everything and reward it, whereas `hello` and `goodbye`
--- share only an `o` and would produce scattered single-character marks
--- that read as noise rather than as a change.
local function similarity(a, b)
  local longest = math.max(#a, #b)
  if longest == 0 then
    return 1
  end
  return 1 - (levenshtein(a, b) / longest)
end

M.similarity = similarity

--- `partial` marks a range that is PART of a token rather than a whole
--- one -- the letters that differ inside a word. Callers that draw a
--- range where the code is, rather than beside it, ask about it: a mark
--- that narrow says what it means only while there is one of it on the
--- line.
local function push(list, line, from, to, partial)
  if to <= from then
    return
  end
  local last = list[#list]
  if last and last.line == line and last.col_end == from then
    last.col_end = to -- merge touching ranges so the mark reads as one
    last.partial = last.partial or partial or nil
  else
    table.insert(list, { line = line, col_start = from, col_end = to, partial = partial or nil })
  end
end

--- Pushes a run of tokens, split per line, skipping the line breaks --
--- they have no width to paint.
local function push_tokens(list, toks, first, count)
  for i = first, first + count - 1 do
    local t = toks[i]
    if t and not t.newline then
      push(list, t.line, t.col, t.col + #t.text)
    end
  end
end

local function chars_of(s)
  local out = {}
  for i = 1, #s do
    table.insert(out, s:sub(i, i))
  end
  return out
end

--- Char-level diff of one token against the token it replaced, pushing
--- the differing byte ranges onto `adds` and `dels`.
--- How many bytes two strings share at the front and at the back.
local function affixes(a, b)
  local limit = math.min(#a, #b)
  local pre = 0
  while pre < limit and a:byte(pre + 1) == b:byte(pre + 1) do
    pre = pre + 1
  end
  local suf = 0
  while suf < limit - pre and a:byte(#a - suf) == b:byte(#b - suf) do
    suf = suf + 1
  end
  return pre, suf
end

--- Whether marking a replaced word character by character will read as
--- anything.
---
--- Similarity alone is not enough. `closer` and `whose` share `ose` in the
--- middle and score exactly at the threshold, so they were diffed per
--- character and came out as `cl`/`r` removed against `wh` added -- three
--- fragments of two different words, pointing at nothing. `semaphore` and
--- `semaphores` share the entire stem, and marking the `s` is exactly
--- right.
---
--- The difference is WHERE the shared text is. A common prefix or suffix
--- is a stem the eye can anchor on, so the marked part reads as the edit.
--- Letters shared only in the middle are a coincidence of spelling. Below
--- the threshold both words are marked whole, which is the honest
--- statement: this word became that one.
---
--- ...unless the comparison only goes one way. A word that merely LOST a
--- character -- `and` -> `ad`, `for` -> `fr` -- shares too little at
--- either end to pass the affix test, and marking both words whole then
--- says something false: the new word is drawn as inserted text when
--- every character of it is the old word's, with the character that went
--- in red beside it, and it reads as though `and` had been replaced by
--- `ad`. There are no fragments of two different words to be misled by
--- here, because one of the two sides has no marks on it at all -- every
--- mark is a character genuinely removed, or genuinely inserted, and
--- that is exactly the edit.
--- How many bytes an edit script takes out and puts in.
local function edit_counts(ops)
  local added, removed = 0, 0
  for _, c in ipairs(ops) do
    removed = removed + c[2]
    added = added + c[4]
  end
  return added, removed
end

local function worth_char_diff(a, b, ops)
  local pre, suf = affixes(a, b)
  if math.max(pre, suf) >= config.diff.line.word_affix then
    return true
  end
  local added, removed = edit_counts(ops)
  return added == 0 or removed == 0
end

--- Pushes the byte ranges of a token that was edited rather than replaced.
---
--- A one-sided edit -- characters only removed, or only added -- is pushed
--- as the comparison found it. Every mark there is a character that
--- genuinely went or genuinely arrived, and only one of the two sides
--- carries any, so `foobar` -> `fobar` marks the `o` and nothing else
--- however scattered the losses are.
---
--- A two-sided one is pushed as ONE range per side: the stretch between
--- the shared prefix and the shared suffix, marked whole. The affix test
--- above says there is a stem for the eye to anchor on; it does not say
--- the part BETWEEN the stems is anything more than one word replacing
--- another, and taking that apart character by character lands on
--- whichever letters the two words happen to share. `report_flags` ->
--- `parsed_flags` came back as `a` and `sed` marked inside the new word,
--- with the `p` and the `r` between them left bare as though they had
--- come through the change untouched -- two fragments of `parsed` where
--- the edit is the whole of it. That is the coincidence of spelling
--- `word_affix` exists to catch, one level down: shared letters in the
--- middle of the differing part are worth no more than shared letters in
--- the middle of the word.
local function char_pair(a_tok, b_tok, ops, adds, dels)
  local added, removed = edit_counts(ops)
  if added == 0 or removed == 0 then
    for _, c in ipairs(ops) do
      if c[2] > 0 then
        push(dels, a_tok.line, a_tok.col + c[1] - 1, a_tok.col + c[1] - 1 + c[2], true)
      end
      if c[4] > 0 then
        push(adds, b_tok.line, b_tok.col + c[3] - 1, b_tok.col + c[3] - 1 + c[4], true)
      end
    end
    return
  end
  local pre, suf = affixes(a_tok.text, b_tok.text)
  push(dels, a_tok.line, a_tok.col + pre, a_tok.col + #a_tok.text - suf, true)
  push(adds, b_tok.line, b_tok.col + pre, b_tok.col + #b_tok.text - suf, true)
end

--- Re-aligns one replacement block by similarity rather than by equality.
---
--- Myers only knows whether two tokens are equal, so where a word is
--- edited AND words are inserted beside it, it is free to pair the edited
--- word with an inserted one: adding `updated ` before `semaphore` and an
--- `s` after it aligns `semaphore` with `updated`, and the whole run then
--- reads as replaced. Both alignments cost the same number of edits, so
--- there is nothing for Myers to prefer.
---
--- This re-pairs the block with a small alignment that scores a match by
--- how alike the two tokens are, so `semaphore` finds `semaphores` and
--- everything else falls out as inserted. Blocks are short -- a run
--- inside one line -- so the quadratic table is cheap.
local function align_block(A, sa, ca, B, sb, cb, adds, dels)
  local function key(i, j)
    return i * (cb + 1) + j
  end
  local score, back = { [key(0, 0)] = 0 }, {}

  for i = 0, ca do
    for j = 0, cb do
      if i > 0 or j > 0 then
        local best, from = -math.huge, nil
        if i > 0 then
          best, from = score[key(i - 1, j)], "del"
        end
        if j > 0 and score[key(i, j - 1)] > best then
          best, from = score[key(i, j - 1)], "add"
        end
        if i > 0 and j > 0 then
          local sim = similarity(A[sa + i - 1].text, B[sb + j - 1].text)
          if sim >= config.diff.line.word_similarity and score[key(i - 1, j - 1)] + sim > best then
            best, from = score[key(i - 1, j - 1)] + sim, "match"
          end
        end
        score[key(i, j)], back[key(i, j)] = best, from
      end
    end
  end

  local ops, i, j = {}, ca, cb
  while i > 0 or j > 0 do
    local from = back[key(i, j)]
    table.insert(ops, 1, { from, i, j })
    if from == "match" then
      i, j = i - 1, j - 1
    elseif from == "del" then
      i = i - 1
    else
      j = j - 1
    end
  end

  for _, op in ipairs(ops) do
    local kind, i2, j2 = op[1], op[2], op[3]
    if kind == "match" then
      local a_tok, b_tok = A[sa + i2 - 1], B[sb + j2 - 1]
      if a_tok.text ~= b_tok.text then
        local ops = seq_diff(chars_of(a_tok.text), chars_of(b_tok.text))
        if worth_char_diff(a_tok.text, b_tok.text, ops) then
          char_pair(a_tok, b_tok, ops, adds, dels)
        else
          -- Aligned, but not alike enough to take apart: one word became
          -- another, and that is what the marks should say.
          push_tokens(dels, A, sa + i2 - 1, 1)
          push_tokens(adds, B, sb + j2 - 1, 1)
        end
      end
    elseif kind == "del" then
      push_tokens(dels, A, sa + i2 - 1, 1)
    else
      push_tokens(adds, B, sb + j2 - 1, 1)
    end
  end
end

--- Character-and-word-level diff of one line against the line it
--- replaced.
---
--- Returns { adds, dels }: byte ranges (0-based, end exclusive) of what
--- was inserted into `new_line` and what was removed from `old_line`.
--- A range that came from taking a token apart carries `partial`.
---
--- Two granularities, chosen per replaced token. A token replaced by a
--- similar one is diffed character by character, so adding an `s` marks
--- the `s`. A token replaced by an unrelated one is marked whole, because
--- character-level marks between unrelated words land on whichever
--- letters they happen to share and point at nothing.
---
--- Works over a BLOCK of lines rather than a line pair, so a hunk that
--- replaces one line with three is still tracked character by character.
--- Reflowing a signature is then two inserted line breaks and some
--- indentation -- not one line vanishing and three unrelated ones
--- appearing, which is what a per-line comparison is forced to say and
--- what makes a reflow read as though the code were rewritten.
---
--- Two limits, because there are two costs. The quadratic one is
--- `align_block`, which scores every old token in a REPLACEMENT RUN
--- against every new one, and it is rationed per run rather than per
--- block: a run is only as big as the code that was actually rewritten,
--- and charging the whole block for its total token count charged the
--- wrong thing. One line appended to a forty-line SQL string is a pure
--- insertion with no alignment in it at all, and it came back as
--- nothing -- so the string was drawn emphasized end to end when a
--- single line of it was new. `inline_token_limit` squared is the
--- budget, spent across the block, which is exactly the work the old
--- block-wide cap allowed at its own worst case; past it a run is
--- marked token by token, which is what a wholesale rewrite reads as
--- anyway.
---
--- The other cost is linear and therefore easy to miss: tokenizing a
--- block and pushing a range per token is nothing on a hunk and most of
--- a second on a rewritten twenty-thousand-line file, all of it on the
--- main loop. `inline_block_limit` is where that stops being free, and
--- past it there is no comparison at all -- the caller falls back to
--- whole-line highlighting, which is what a hunk that size reads as.
--- Takes the leading whitespace of each line out of `spans`, in place.
local function clip_indent(spans, lines)
  local kept = {}
  for _, sp in ipairs(spans) do
    local indent = #((lines[sp.line] or ""):match("^%s*"))
    if sp.col_start < indent then
      sp.col_start = math.min(indent, sp.col_end)
    end
    if sp.col_end > sp.col_start then
      table.insert(kept, sp)
    end
  end
  for i = #spans, 1, -1 do
    spans[i] = nil
  end
  for i, sp in ipairs(kept) do
    spans[i] = sp
  end
end

function M.block_diff(old_lines, new_lines)
  local adds, dels = {}, {}

  local ceiling = config.diff.inline_block_limit
  local A, B = tokenize(old_lines, ceiling), tokenize(new_lines, ceiling)
  if not A or not B then
    return nil -- caller falls back to whole-line highlighting
  end
  local limit = config.diff.inline_token_limit
  local budget = limit * limit
  if #A == 0 and #B == 0 then
    return { adds = adds, dels = dels }
  end

  -- One entry per token, and a line break is a token whose text IS a
  -- newline -- which `seq_diff` is about to join tokens with. Left as it
  -- is, joining three tokens produces four lines, every index after a
  -- line break points at the wrong token, and a block long enough to run
  -- the drift past the end of the array crashes on the token that is not
  -- there. Stood in for by a character no source line contains, the
  -- lines and the tokens count the same.
  local a_text, b_text = {}, {}
  for i, t in ipairs(A) do
    a_text[i] = t.newline and "\1" or t.text
  end
  for i, t in ipairs(B) do
    b_text[i] = t.newline and "\1" or t.text
  end

  for _, h in ipairs(seq_diff(a_text, b_text)) do
    local sa, ca, sb, cb = h[1], h[2], h[3], h[4]
    if ca > 0 and cb > 0 and ca * cb <= budget then
      budget = budget - ca * cb
      align_block(A, sa, ca, B, sb, cb, adds, dels)
    elseif ca > 0 and cb > 0 then
      -- Too big to pair up. Both sides marked whole: these tokens went,
      -- those arrived, which is all an alignment nobody can afford to
      -- compute would have said more precisely.
      push_tokens(dels, A, sa, ca)
      push_tokens(adds, B, sb, cb)
    elseif ca > 0 then
      push_tokens(dels, A, sa, ca)
    elseif cb > 0 then
      push_tokens(adds, B, sb, cb)
    end
  end

  -- Nothing about leading whitespace. Indentation is a token here like
  -- any other, and a token diff matches by content and not by row: an
  -- eight-space indent on old row one paired with the eight spaces on
  -- new row one, a row that had never been there, and the eight spaces
  -- on new row two -- the row it had actually become -- came back as
  -- added, on a row whose indent had not moved. A row reindented under
  -- a `try:` had its whole twelve-space token lit, not the four columns
  -- it gained. Whether a row's indentation changed is a question about
  -- that row and the row it was a version of, and this comparison does
  -- not know which that is; `indent_delta` answers it where a caller
  -- does.
  clip_indent(adds, new_lines)
  clip_indent(dels, old_lines)

  return { adds = adds, dels = dels }
end

--- The columns a row's indentation changed by, against the row it was
--- a version of: `{ gained = { from, to } }` on the new row, or
--- `{ lost = { from, to } }` on the old one, or nil where the two are
--- indented alike or either is blank. The one claim about leading
--- whitespace worth drawing, and the one `block_diff` leaves to a
--- caller that knows the pairing -- which is the same claim
--- `indent_marks` in overlay.lua makes for a row outside any hunk.
function M.indent_delta(was, now)
  if was == nil or now == nil or was:match("^%s*$") or now:match("^%s*$") then
    return nil
  end
  local before = #was:match("^[ \t]*")
  local after = #now:match("^[ \t]*")
  if after > before then
    return { gained = { before, after } }
  elseif before > after then
    return { lost = { after, before } }
  end
  return nil
end

--- Whether two blocks of lines correspond line for line, closely enough
--- that comparing them pairwise says something true.
---
--- Equal line counts are not enough on their own. Wrapping an expression
--- in parentheses keeps the count while moving the content down a line,
--- so pairing by position compares `region = self._client...get(` against
--- `region = (` and reports the tail as removed -- which is where the
--- before-image stops being readable as the old code and turns into red
--- fragments spread over dimmed context. Requiring every pair to be
--- similar catches that, while still allowing the common case of a few
--- consecutive lines each getting a small edit.
---
--- Skipped for large or very long blocks, where the check would cost more
--- than the precision buys.
function M.lines_correspond(old_lines, new_lines)
  if #old_lines ~= #new_lines or #old_lines == 0 or #old_lines > 20 then
    return false
  end
  for i = 1, #old_lines do
    local a, b = old_lines[i], new_lines[i]
    if #a > 400 or #b > 400 then
      return false
    end
    if similarity(a, b) < config.diff.line.word_similarity then
      return false
    end
  end
  return true
end

--- True when the code in `old_lines` is still there in `new_lines`: the
--- edit moved it, reindented it, reflowed it or wrapped it, and took none
--- of it away. What decides whether a removal gets a before-image drawn.
---
--- Compared token by token, not character by character, and that is the
--- whole of it. Characters make near-misses look like survivals: a
--- helptags line reading `:DbConnect ... /*:DbConnect*` is a character
--- subsequence of `:DbConnections ... /*:DbConnections*` one row below
--- it, so deleting the tag looked like moving it and the removal was
--- drawn nowhere at all. As tokens, `DbConnect` and `DbConnections` are
--- two different words and the answer is immediate.
---
--- Tokens also say the right thing about the edits that really are moves.
--- Reindenting and reflowing change only whitespace, which is not a
--- token; wrapping inserts tokens -- a bracket, a `self` -- BETWEEN the
--- old ones without touching them. Growing a word is the one thing it
--- refuses, which is what distinguishes a similar line from the same one.
---
--- Deliberately NOT read off the token diff. Alignment there is a guess:
--- wrapping an expression in parentheses made it pair the old opening
--- quote against `self` and report the quote as deleted, which is an
--- artifact of how the two token streams line up rather than anything
--- that happened to the code. A subsequence test cannot produce that --
--- it only ever asks whether the old tokens are all still there, in order.
local function words_of(lines)
  local out = {}
  for _, tok in ipairs(tokenize(lines)) do
    if not tok.newline and not tok.text:match("^%s") then
      table.insert(out, tok.text)
    end
  end
  return out
end

function M.content_survives(old_lines, new_lines)
  local old_toks = words_of(old_lines)
  local new_toks = words_of(new_lines)
  if #old_toks == 0 then
    return true
  end

  -- Forward pass: where does the old content finish matching, at the
  -- earliest.
  local i, to = 1, nil
  for j = 1, #new_toks do
    if i > #old_toks then
      break
    end
    if old_toks[i] == new_toks[j] then
      to = j
      i = i + 1
    end
  end
  if i <= #old_toks then
    return false
  end

  -- Backward pass from there, to find the LATEST start that still works.
  -- Matching forwards alone starts as early as some token happens to
  -- appear, so leading context stretches the span and makes a genuine
  -- move look scattered. Walking back from the end gives the tightest
  -- region the old content actually occupies.
  local k, from = #old_toks, to
  for j = to, 1, -1 do
    if k < 1 then
      break
    end
    if old_toks[k] == new_toks[j] then
      from = j
      k = k - 1
    end
  end

  -- The match also has to be TIGHT. Spread thinly enough, any short line
  -- is a subsequence of the code around it -- `return a` matches a word
  -- here and a word three rows down, which would excuse a real removal as
  -- a move. Code that genuinely moved keeps its shape, so the span it
  -- matched into should be about its own length: a quarter's growth, plus
  -- a few tokens so the allowance does not round to nothing on a short
  -- line, covers what a wrap inserts around and inside what it wrapped.
  --
  -- Three and not two, which is what a wrap actually costs: `x` becoming
  -- `str(x)` inserts a name and both brackets, and `VARCHAR2` becoming
  -- `VARCHAR2(50)` inserts the brackets and what is between them. At two
  -- the same edit was a move on a long line and a removal on a short one
  -- -- `assert by_name["VAL"].types == ["VARCHAR2"]` has sixteen tokens
  -- and a quarter of that covers three, while `assert desc.types ==
  -- ["VARCHAR2"]` has eleven and a quarter of eleven is two. One edit
  -- drawn two ways in one file, for no reason the reader can see.
  local span = to - from + 1
  return span <= #old_toks + math.max(3, math.floor(#old_toks / 4))
end

--- Single-line convenience wrapper, for callers and tests that only ever
--- compare one line against one line.
function M.inline_diff(old_line, new_line)
  local r = M.block_diff({ old_line }, { new_line }) or { adds = {}, dels = {} }
  -- One line against one line is a pairing, so the indentation's answer
  -- is known here.
  M.add_indent(r, old_line, new_line, 1, 1)
  return r
end

--- Adds the indentation `now` gained or `was` lost to `r`, a
--- `block_diff` answer, as a span on new line `i` or old line `j`.
function M.add_indent(r, was, now, j, i)
  local d = M.indent_delta(was, now)
  if not d then
    return
  end
  if d.gained then
    table.insert(r.adds, { line = i, col_start = d.gained[1], col_end = d.gained[2] })
  else
    table.insert(r.dels, { line = j, col_start = d.lost[1], col_end = d.lost[2] })
  end
end

-- Character-level spans for the even case only. A 1:1 line replacement can
-- be diffed character by character and mapped straight back onto real
-- positions; an uneven replacement (a signature reflowed from one line to
-- three, say) has no such mapping, and vim.diff does not expose the
-- internal alignment table that would give one, so those keep whole-line
-- highlighting. Structural mode is the answer for that case.
local function char_spans(old_lines, new_lines, hunks)
  local spans = {}
  for _, h in ipairs(hunks) do
    if h.count_a > 0 and h.count_a == h.count_b then
      for i = 0, h.count_a - 1 do
        local a = old_lines[h.start_a + i] or ""
        local b = new_lines[h.start_b + i] or ""
        local s, e = M.word_span(a, b)
        if s then
          table.insert(spans, {
            line = h.start_b + i, col_start = s, col_end = e, kind = "add",
          })
        end
      end
    end
  end
  return spans
end

local function line_compute(old_text, new_text, opts, cb)
  local hunks = line_hunks(old_text, new_text)
  local old_lines = vim.split(old_text, "\n", { plain = true })
  local new_lines = vim.split(new_text, "\n", { plain = true })
  cb({
    hunks = hunks,
    spans = char_spans(old_lines, new_lines, hunks),
    dropped = 0,
    engine = "vim.diff",
    precise = false,
  })
end

-- ------------------------------------------------------------------
-- Structural backend -- difftastic, with a vim.diff fallback
-- ------------------------------------------------------------------

-- difftastic's JSON output is gated behind this even though it is not in
-- the visible --help option list; it only shows up in the error message
-- when omitted.
-- The last `DIFFT_KEPT` answers: every pause in the typing is another
-- pair of whole texts, and an editor stays up for days.
local difft_cache, difft_keys = {}, {}
local DIFFT_KEPT = 64

local function difft_keep(ck, result)
  if difft_cache[ck] == nil then
    table.insert(difft_keys, ck)
    if #difft_keys > DIFFT_KEPT then
      difft_cache[table.remove(difft_keys, 1)] = nil
    end
  end
  difft_cache[ck] = result
end

local function write_temp(text, ext)
  local path = vim.fn.tempname() .. (ext ~= "" and ("." .. ext) or "")
  local fd = io.open(path, "wb")
  if not fd then
    return nil
  end
  fd:write(text)
  fd:close()
  return path
end

--- Re-aligns the stretches where difftastic paired rows by POSITION
--- rather than by content.
---
--- Four lines inserted into the middle of a docstring is one node
--- changing, and difftastic walks the node's rows in order: the last old
--- row of it comes back paired against the FIRST inserted one, and an
--- identical copy of that old row turns up four rows further down as an
--- insertion. Read literally that says a line was removed and the same
--- line added below -- a red before-image of a line that never went
--- anywhere, sitting above a green line that was already there. The
--- deletion direction is the same thing mirrored, and worse: every row
--- below the cut is paired one off from the row it actually is.
---
--- So the rows between two the two sides already agree on are diffed
--- again by LINE, which aligns on identical text and cannot get this
--- wrong. It is a repair and not a second opinion, though: where the
--- rows genuinely changed difftastic's pairing is the better one -- a
--- block rewritten six lines into three has no line-for-line anything
--- to say, and a line diff over a rewritten FILE is the re-pairing by
--- coincidence that `linematch` is turned off for above. So it has to
--- bring most of the region back matched before it is taken at all.
local function realign(rows, old_lines, new_lines, classify, in_atom)
  --- A row both sides have and agree on -- what a region is bounded by,
  --- and the only thing a line diff could match anyway.
  local function settled(r)
    return r.lhs ~= nil and r.rhs ~= nil and r.kind == "same"
  end

  --- A line the line diff matched that difftastic itself contradicts:
  --- the old copy a row it says was removed, the new copy one it says
  --- was added. That is the reading this whole repair exists to undo --
  --- a line gone from one place and the same line arrived in another.
  local function gone_and_back(p)
    return classify(p.lhs, nil) ~= "same" and classify(nil, p.rhs) ~= "same"
  end

  -- ...and the plainest form of it: each copy a row difftastic gave no
  -- partner at all, deleted outright in one place and inserted outright
  -- in another. A row of a multi-line atom is marked changed whether or
  -- not it changed -- a docstring's closing `"""` is -- and paired by
  -- position with a row of the other side's atom; that is its reading of
  -- the node, not a claim about the line.
  local alone_a, alone_b = {}, {}
  for _, r in ipairs(rows) do
    if r.lhs and not r.rhs then alone_a[r.lhs] = true end
    if r.rhs and not r.lhs then alone_b[r.rhs] = true end
  end
  local function deleted_and_inserted(p)
    return alone_a[p.lhs] and alone_b[p.rhs] and gone_and_back(p)
  end

  --- Rows `i`..`j - 1` diffed by line: each side's rows and text, how
  --- many of the old ones are not blank, and -- where both sides have
  --- rows -- the pairing the line diff gives, how many non-blank rows
  --- it matched, and which (`solid`, and grouped by the stretch between
  --- two hunks they were matched in, `runs`).
  local function by_line(i, j)
    -- The region's own lines, in the order the alignment has them,
    -- which for either side is simply that side's rows in file order.
    local a_idx, b_idx, a_text, b_text = {}, {}, {}, {}
    local a_solid = 0
    for k = i, j - 1 do
      if rows[k].lhs then
        table.insert(a_idx, rows[k].lhs)
        table.insert(a_text, old_lines[rows[k].lhs + 1] or "")
        a_solid = a_solid + (a_text[#a_text]:match("%S") and 1 or 0)
      end
      if rows[k].rhs then
        table.insert(b_idx, rows[k].rhs)
        table.insert(b_text, new_lines[rows[k].rhs + 1] or "")
      end
    end

    local function diffed(a, b)
      return vim.diff(terminate(table.concat(a, "\n")), terminate(table.concat(b, "\n")),
        { result_type = "indices", algorithm = config.diff.line.algorithm })
    end
    local function walk(hunks)
      local fixed = {}
      local ai, bi, matched, solid, runs = 1, 1, 0, {}, {}
      local function context_to(a_stop)
        -- Each stretch between two hunks is one run of lines matched in
        -- order, kept apart for the gate below.
        local run = {}
        if ai < a_stop then
          table.insert(runs, run)
        end
        while ai < a_stop do
          -- Identical by construction -- this is what the line diff
          -- matched -- so `same` whatever difftastic said about the
          -- node the row belongs to. Blank rows do not count towards
          -- the tally: two files almost always have a blank line to
          -- spare, and re-cutting a region around one is a
          -- coincidence, not an alignment.
          if a_text[ai]:match("%S") then
            matched = matched + 1
            table.insert(solid, { lhs = a_idx[ai], rhs = b_idx[bi] })
            table.insert(run, solid[#solid])
          end
          table.insert(fixed, { lhs = a_idx[ai], rhs = b_idx[bi], kind = "same" })
          ai, bi = ai + 1, bi + 1
        end
      end
      for _, h in ipairs(hunks) do
        local sa, ca, sb, cb = h[1], h[2], h[3], h[4]
        context_to(ca > 0 and sa or sa + 1)
        bi = cb > 0 and sb or sb + 1
        -- Inside a hunk the rows really are different, and pairing
        -- them off in order is what difftastic would have done had it
        -- been looking at these rows alone.
        for k = 0, math.max(ca, cb) - 1 do
          local lhs = k < ca and a_idx[ai + k] or nil
          local rhs = k < cb and b_idx[bi + k] or nil
          table.insert(fixed, { lhs = lhs, rhs = rhs, kind = classify(lhs, rhs) })
        end
        ai, bi = ai + ca, bi + cb
      end
      context_to(#a_idx + 1)
      return { a_idx = a_idx, b_idx = b_idx, a_text = a_text, b_text = b_text,
        a_solid = a_solid, fixed = fixed, matched = matched, solid = solid, runs = runs }
    end
    if #a_idx == 0 or #b_idx == 0 then
      return { a_idx = a_idx, b_idx = b_idx, a_text = a_text, b_text = b_text,
        a_solid = a_solid }
    end
    local m = walk(diffed(a_text, b_text))
    -- A blank line is a line like any other to the diff, and where it and
    -- a real one cross, the diff may keep the blank: five rows put in
    -- above an untouched `# Get request line`, the old blank under the
    -- comment and the new one above it, and the region matched the
    -- blanks -- which the tally does not count -- and nothing else. So
    -- it is diffed again with no blank line able to match, and that
    -- answer is taken where it matches more lines that are not blank.
    local function masked(text, side)
      local out = {}
      for k, t in ipairs(text) do
        out[k] = t:match("%S") and t or ("\1" .. side .. k)
      end
      return out
    end
    local solid_only = walk(diffed(masked(a_text, "a"), masked(b_text, "b")))
    return solid_only.matched > m.matched and solid_only or m
  end

  local out, i = {}, 1
  while i <= #rows do
    if settled(rows[i]) then
      table.insert(out, rows[i])
      i = i + 1
    else
      local j = i
      while j <= #rows and not settled(rows[j]) do
        j = j + 1
      end
      local m = by_line(i, j)

      -- A region ends at the first row the two sides agree on, and one
      -- such row can be a coincidence of the damage rather than the end
      -- of it: a blank line, or a `c = Config()` inside a method
      -- difftastic matched with a different one. Taking the header off
      -- a class hands its methods to the class above, so to difftastic
      -- they are new there and gone from below, and its tree matcher
      -- paired the method that WAS removed with one that stayed, by the
      -- two lines they share. Three single agreed rows cut that into
      -- four regions, and the line diff of each alone could not see an
      -- unchanged method in one region as the same method in another:
      -- it came out drawn as an edit of the removed method, as removed
      -- again lower down, and as moved.
      --
      -- So the run of regions that follow one another with ONE agreed
      -- row between each is diffed as one, and taken up to the furthest
      -- of those rows that a match crosses: a line found identical on
      -- both sides, not blank, with its old copy on one side of the row
      -- and its new copy on the other. That is what says the row was a
      -- coincidence -- the text went past it. A blank line re-paired
      -- does not say so, since a blank line pairs with any other: taken
      -- as enough, two edits either side of one were diffed as one and
      -- the rows inside paired off in order, `await self._drain()`
      -- pulled under a new `if` losing the columns that said so.
      --
      -- Checked over the whole run at once and not a row at a time: the
      -- method that crossed here crossed three of them.
      --
      -- And only a match difftastic itself contradicts (`gone_and_back`).
      -- A line difftastic left unmarked on either side was in place, and
      -- its twin elsewhere is a coincidence the line diff fell into: a
      -- new method calling `self._write_locked()` matched the call an
      -- old method kept.
      local ends = { j }
      local e = j
      while e + 1 <= #rows and settled(rows[e]) and not settled(rows[e + 1]) do
        e = e + 1
        while e <= #rows and not settled(rows[e]) do
          e = e + 1
        end
        table.insert(ends, e)
      end
      if #ends > 1 then
        local wide = by_line(i, ends[#ends])
        -- Each row's position in the run, by side.
        local at_a, at_b = {}, {}
        for k = i, ends[#ends] - 1 do
          if rows[k].lhs then at_a[rows[k].lhs] = k end
          if rows[k].rhs then at_b[rows[k].rhs] = k end
        end
        local reach = nil
        for _, p in ipairs(wide.solid or {}) do
          local lo = math.min(at_a[p.lhs], at_b[p.rhs])
          local hi = math.max(at_a[p.lhs], at_b[p.rhs])
          for n = 1, #ends - 1 do
            if lo < ends[n] and hi > ends[n] and gone_and_back(p) then
              reach = math.max(reach or 0, n)
            end
          end
        end
        if reach then
          j = ends[reach + 1]
          m = j == ends[#ends] and wide or by_line(i, j)
        end
      end
      local a_idx, b_idx, a_text, b_text = m.a_idx, m.b_idx, m.a_text, m.b_text
      local a_solid, fixed, matched = m.a_solid, m.fixed, m.matched

      if fixed then
        -- Two gates, both of them about not overruling difftastic where
        -- it was right. The answer has to DIFFER from the pairing
        -- difftastic gave -- otherwise there was nothing wrong with it
        -- and its reading of the region stands, down to which rows of a
        -- replacement it called changed. And it has to be a repair
        -- rather than a re-diff: most of the old side comes back
        -- matched where a literal only grew or shrank, and a handful of
        -- braces matched out of a rewritten file is the coincidence
        -- this must not act on.
        local moved = #fixed ~= (j - i)
        for k = 1, #fixed do
          local was = rows[i + k - 1]
          moved = moved or not was or fixed[k].lhs ~= was.lhs or fixed[k].rhs ~= was.rhs
        end
        -- ...unless every match it makes is one difftastic contradicts
        -- itself. The majority gate is against overruling a pairing on
        -- coincidence, and a line difftastic calls removed here and
        -- added there, byte for byte the same, overrules nothing: it
        -- already said the line went and came back. Five rows put in
        -- above an untouched `# Handle the request` and the block under
        -- it collapsed to one line matched that comment and nothing
        -- else -- one row of twelve -- and refused, the comment was
        -- drawn removed above the insertion and added six rows lower.
        local contradicted = matched > 0
        for _, p in ipairs(m.solid or {}) do
          contradicted = contradicted and deleted_and_inserted(p)
        end
        -- ...or where it matches a RUN of such lines: two or more in a
        -- row, in order on both sides, every copy one difftastic marked.
        -- That is difftastic's own failure inside a multi-line atom, the
        -- one this repair is for: a docstring whose middle paragraph went
        -- from six lines to five paired the `Args:`, `event: ...` and
        -- `"""` under it each against the row above its twin, and the
        -- paragraph outweighed them three to six. A lone match stays a
        -- coincidence: a rewritten docstring's closing `"""` would cut
        -- it in two.
        for _, run in ipairs(m.runs or {}) do
          local all = #run >= 2
          for _, p in ipairs(run) do
            all = all and gone_and_back(p)
          end
          contradicted = contradicted or all
        end
        -- ...or where the lines it matches are statements, each a row of
        -- its own. A lone match is a coincidence inside a multi-line
        -- atom, whose rows difftastic pairs by position whatever they
        -- hold; a statement it pairs with a different statement while
        -- the same one stands on the other side, also marked, is no
        -- coincidence of position. An import list reordered paired an
        -- untouched import with the new one above it, and its twin with
        -- the one taken out below: drawn removed above itself and lit as
        -- an edit of another module's import.
        local statements = matched > 0
        for _, p in ipairs(m.solid or {}) do
          statements = statements and gone_and_back(p)
            and not in_atom("a", p.lhs) and not in_atom("b", p.rhs)
        end
        contradicted = contradicted or statements
        if not moved or (matched * 2 < a_solid and not contradicted) or matched == 0 then
          fixed = nil
        end
      end

      -- Refused as a repair, the region still gives up its EDGES: the
      -- rows at either end that are byte-identical on both sides, read
      -- inwards from the rows the two sides already agree on. That is
      -- no coincidence of a rewrite -- it is the rewrite not having
      -- started yet. difftastic calls such rows novel when the node
      -- they open was rebuilt around them (a `follow = {` whose table
      -- gained a field), and taken literally the before-image drew them
      -- in red above the same text drawn in green.
      if not fixed and #a_idx > 0 and #b_idx > 0 then
        local head = 0
        while head < math.min(#a_text, #b_text) and a_text[head + 1] == b_text[head + 1] do
          head = head + 1
        end
        local tail = 0
        while tail < math.min(#a_text, #b_text) - head
          and a_text[#a_text - tail] == b_text[#b_text - tail] do
          tail = tail + 1
        end
        -- ...and only where that is a repair, as above: an edge
        -- difftastic already paired with its twin is one
        -- `quiet_unchanged` answers, and re-cutting the hunk around it
        -- changes what a node rewritten inside is drawn as.
        local partner = {}
        for k = i, j - 1 do
          if rows[k].lhs then
            partner[rows[k].lhs] = rows[k].rhs or false
          end
        end
        local repairs = false
        for k = 1, head do
          repairs = repairs or partner[a_idx[k]] ~= b_idx[k]
        end
        for k = 0, tail - 1 do
          repairs = repairs or partner[a_idx[#a_idx - k]] ~= b_idx[#b_idx - k]
        end
        if repairs then
          local gone = { a = {}, b = {} }
          local function edge(list, ka, kb)
            gone.a[a_idx[ka]], gone.b[b_idx[kb]] = true, true
            table.insert(list, { lhs = a_idx[ka], rhs = b_idx[kb], kind = "same" })
          end
          fixed = {}
          for k = 1, head do
            edge(fixed, k, k)
          end
          local suffix = {}
          for k = tail - 1, 0, -1 do
            edge(suffix, #a_idx - k, #b_idx - k)
          end
          for k = i, j - 1 do
            local lhs = rows[k].lhs and not gone.a[rows[k].lhs] and rows[k].lhs or nil
            local rhs = rows[k].rhs and not gone.b[rows[k].rhs] and rows[k].rhs or nil
            if lhs or rhs then
              local kind = (lhs == rows[k].lhs and rhs == rows[k].rhs) and rows[k].kind
                or classify(lhs, rhs)
              table.insert(fixed, { lhs = lhs, rhs = rhs, kind = kind })
            end
          end
          vim.list_extend(fixed, suffix)
        end
      end

      for _, r in ipairs(fixed or {}) do
        table.insert(out, r)
      end
      if not fixed then
        for k = i, j - 1 do
          table.insert(out, rows[k])
        end
      end
      i = j
    end
  end
  return out
end

--- Hangs a removed block below the blank lines that separated it from
--- the code above, not above them.
---
--- difftastic matches blank lines like any others, and around a block
--- removed whole it tends to keep the blanks AFTER the block and leave
--- the ones before it unpaired. Both readings are the same edit, but the
--- before-image is drawn where the alignment puts it: a deleted class
--- came back hung straight under the last line of the method above it,
--- the two blank rows that separated them below it, reading as more of
--- that method. git hangs it after the blanks, and so does this: the old
--- blank rows just above the block are paired with the new blank rows
--- just below it, and the old blanks that came after it go unpaired.
local function slide_deletions(rows, old_lines, new_lines, classify)
  local function blank(lines, row)
    return row ~= nil and not (lines[row + 1] or ""):match("%S")
  end
  local function old_only(n)
    return rows[n] and rows[n].lhs and not rows[n].rhs
  end
  local i = 1
  while i <= #rows do
    if not old_only(i) then
      i = i + 1
    else
      -- The whole run of rows only the old side has, blank rows inside it
      -- included -- a class's own blank lines are part of what went --
      -- and the blank rows it opens with.
      local e = i
      while old_only(e + 1) do
        e = e + 1
      end
      local d = i
      while d <= e and blank(old_lines, rows[d].lhs) do
        d = d + 1
      end
      local removed = false
      for n = d, e do
        removed = removed or rows[n].kind ~= "same"
      end
      -- ...and the blank rows just below it, on either side.
      local f, after_a, after_b = e, {}, {}
      while f + 1 <= #rows do
        local n = rows[f + 1]
        if (n.lhs and not blank(old_lines, n.lhs)) or (n.rhs and not blank(new_lines, n.rhs))
          or (n.lhs and not n.rhs) then
          break
        end
        if n.lhs then table.insert(after_a, n.lhs) end
        if n.rhs then table.insert(after_b, n.rhs) end
        f = f + 1
      end
      -- Only a block that is a sibling of what follows it, starting no
      -- deeper than the next line kept: the deleted tail of a body
      -- (`return None` under a method, the method after it four columns
      -- out) belongs to the code above, before the blank line, and slid
      -- past it would hang from the next `def` instead.
      local function indent(text)
        return #(text:match("^%s*") or "")
      end
      local next_kept
      for n = f + 1, #rows do
        if rows[n].rhs and not blank(new_lines, rows[n].rhs) then
          next_kept = new_lines[rows[n].rhs + 1]
          break
        end
      end
      local sibling = d <= e and (next_kept == nil
        or indent(old_lines[rows[d].lhs + 1] or "") <= indent(next_kept))
      local k = math.min(d - i, #after_b)
      if removed and sibling and k > 0 then
        local rebuilt = {}
        for n = 1, i - 1 do
          table.insert(rebuilt, rows[n])
        end
        for n = 0, k - 1 do
          table.insert(rebuilt, { lhs = rows[i + n].lhs, rhs = after_b[n + 1], kind = "same" })
        end
        for n = i + k, e do
          table.insert(rebuilt, rows[n])
        end
        -- What is left below pairs in order where both sides still have
        -- a blank, and stands alone where only one does.
        for n = 1, math.max(#after_a, #after_b - k) do
          local lhs, rhs = after_a[n], after_b[k + n]
          table.insert(rebuilt, { lhs = lhs, rhs = rhs,
            kind = (lhs and rhs) and "same" or classify(lhs, rhs) })
        end
        for n = f + 1, #rows do
          table.insert(rebuilt, rows[n])
        end
        rows = rebuilt
      end
      i = f + 1
    end
  end
  return rows
end

--- Slides a block one side has whole to where it starts after a blank
--- line, across lines it ends and begins with that are the same on both
--- sides.
---
--- A test put in above another, both under the same three
--- `@mock.patch` decorators, can be read two ways that are the same
--- edit: the new test inserted whole, decorators and all, or the old
--- test's decorators handed to the new one and a fresh set inserted
--- under it. difftastic took the second -- the new test's decorators
--- drawn as old code, and the untouched test below painted as though it
--- had gained its own -- and git, sliding by where a block starts, the
--- first. So does this: among the positions the identical lines allow,
--- the nearest one where the block opens on a line of its own after a
--- blank one (or the top of the file), and only where the backend's
--- does not. A row that leaves a pairing for the block is marked whole
--- (`alone`); difftastic had nothing to say about it, it being one half
--- of an unchanged pair.
local function slide_runs(rows, old_lines, new_lines, alone)
  for _, side in ipairs({ "lhs", "rhs" }) do
    local other = side == "lhs" and "rhs" or "lhs"
    local lines = side == "lhs" and old_lines or new_lines
    local lone = side == "lhs" and alone.a or alone.b
    local function text(row)
      return lines[row + 1] or ""
    end
    local function blank(row)
      return not text(row):match("%S")
    end
    local function only(n)
      return rows[n] and rows[n][side] and not rows[n][other]
    end
    -- A pair either side of the block that may change places with it:
    -- byte for byte the same, so nothing it is drawn as depends on
    -- which copy it is paired with.
    local function swappable(n)
      local r = rows[n]
      return r and r.lhs and r.rhs and r.kind == "same"
        and old_lines[r.lhs + 1] == new_lines[r.rhs + 1]
    end
    local i = 1
    while i <= #rows do
      if not only(i) then
        i = i + 1
      else
        local e = i
        while only(e + 1) do
          e = e + 1
        end
        local first, last = rows[i][side], rows[e][side]
        -- Lines that went or arrived, every one: a continuation row a
        -- reflow left on one side carries no change and is not a block
        -- of anything.
        local whole = true
        for n = i, e do
          whole = whole and (blank(rows[n][side]) or rows[n].kind ~= "same")
        end
        -- How far it can go: up while the pair above carries the line
        -- the block ends with, down while the pair below carries the
        -- line it starts with.
        local up = 0
        while swappable(i - up - 1) and text(rows[i - up - 1][side]) == text(last - up) do
          up = up + 1
        end
        local down = 0
        while swappable(e + down + 1) and text(rows[e + down + 1][side]) == text(first + down) do
          down = down + 1
        end
        -- Blank lines it opens with are its own: two of them and then a
        -- `def` is a block that starts after a blank line. Measured from
        -- the first line, a function put in after two blank lines slid
        -- up onto the `return` above it.
        local function starts(top)
          local t = top
          while t < top + (last - first) and blank(t) do
            t = t + 1
          end
          return not blank(t) and (t == 0 or blank(t - 1))
        end
        -- ...and only across a line that is not blank. Which end of a
        -- block its blank lines are drawn at is `slide_deletions`' to
        -- say, and moved for its own sake it took an empty row into an
        -- inserted block and banded it.
        local function opens(s)
          local crossed = false
          for k = 0, math.abs(s) - 1 do
            crossed = crossed or not blank(s < 0 and last - k or first + k)
          end
          return crossed and starts(first + s)
        end
        local s
        if whole and not starts(first) then
          for d = 1, math.max(up, down) do
            if d <= up and opens(-d) then
              s = -d
              break
            elseif d <= down and opens(d) then
              s = d
              break
            end
          end
        end
        if s then
          -- The pairs crossed keep their other side's rows, in order,
          -- and take the lines the block gives up at the far end.
          local lo, hi = math.min(i, i + s), math.max(e, e + s)
          local crossed = {}
          for n = lo, hi do
            if rows[n][other] then
              table.insert(crossed, rows[n][other])
            end
          end
          local span, rebuilt = last - first + 1, {}
          local from = first + s
          local function block()
            for row = from, from + span - 1 do
              local kind = blank(row) and "same" or "gap"
              if kind == "gap" then
                lone[row] = true
              end
              table.insert(rebuilt, { [side] = row, kind = kind })
            end
          end
          -- Rows from `lo` to `hi` cover the block's old and new places;
          -- the side's rows there run consecutively from `first + min(s, 0)`.
          local base = first + math.min(s, 0)
          local k = 1
          if s > 0 then
            for _, o in ipairs(crossed) do
              local row = base + k - 1
              lone[row] = nil
              table.insert(rebuilt, { [side] = row, [other] = o, kind = "same" })
              k = k + 1
            end
            block()
          else
            block()
            for _, o in ipairs(crossed) do
              local row = from + span + k - 1
              lone[row] = nil
              table.insert(rebuilt, { [side] = row, [other] = o, kind = "same" })
              k = k + 1
            end
          end
          local out = {}
          for n = 1, lo - 1 do
            table.insert(out, rows[n])
          end
          vim.list_extend(out, rebuilt)
          for n = hi + 1, #rows do
            table.insert(out, rows[n])
          end
          rows = out
          i = lo + #rebuilt
        else
          i = e + 1
        end
      end
    end
  end
  return rows
end

--- Takes the line diff's reading of a stretch where it leaves fewer lines
--- drawn as removed and added back than difftastic's does.
---
--- `realign` repairs difftastic inside the stretches it got wrong, bounded
--- by the rows it got right. But "right" is its own word, and a function
--- split in two has two readings that are each right somewhere. Moving the
--- body of `send_response` into a new `send_response_headers` above it and
--- leaving the old `def` and docstring to call it: difftastic follows the
--- BODY -- the new function is the old one renamed -- and draws the
--- unchanged `def` and fourteen-row docstring red where they were and green
--- where they are; the line diff follows the lines, and draws the body
--- moved. The body rows difftastic matched are long agreed runs, so no
--- region `realign` sees ever holds both copies of the docstring.
---
--- So the whole file is diffed by line once, and the two alignments
--- compared between the rows they agree on. In each stretch between, the
--- line diff's matches difftastic contradicts -- an identical line it calls
--- removed on one side and added on the other -- are weighed against
--- difftastic's own matches the line diff would undo, non-blank lines
--- only. Where the first outnumber the second, the line diff's reading
--- leaves fewer lines drawn as both, and it is taken; otherwise the stretch
--- is left as difftastic read it, which is most of the time, since it
--- contradicts itself on nothing there.
local function prefer_lines(rows, old_lines, new_lines, classify)
  local hunks = vim.diff(
    terminate(table.concat(old_lines, "\n")),
    terminate(table.concat(new_lines, "\n")),
    { result_type = "indices", algorithm = config.diff.line.algorithm })
  -- The line diff's pairs, 0-based like the rows.
  local line_b = {}
  local a, b = 0, 0
  local function context_to(a_stop)
    while a < a_stop do
      line_b[a] = b
      a, b = a + 1, b + 1
    end
  end
  for _, h in ipairs(hunks) do
    local sa, ca, sb, cb = h[1], h[2], h[3], h[4]
    context_to(ca > 0 and sa - 1 or sa)
    a = a + ca
    b = (cb > 0 and sb - 1 or sb) + cb
  end
  context_to(#old_lines)

  local function solid(lhs)
    return (old_lines[lhs + 1] or ""):match("%S") ~= nil
  end
  local function agreed(r)
    return r.lhs ~= nil and r.rhs ~= nil and r.kind == "same" and line_b[r.lhs] == r.rhs
  end

  local paired_a, paired_b, partner_b, partner_a = {}, {}, {}, {}
  for _, r in ipairs(rows) do
    if r.lhs and r.rhs then
      paired_a[r.lhs], paired_b[r.rhs] = true, true
      partner_b[r.lhs], partner_a[r.rhs] = r.rhs, r.lhs
    end
  end
  local alone = { a = {}, b = {} }

  local count_a, count_b = {}, {}
  for _, text in ipairs(old_lines) do
    count_a[text] = (count_a[text] or 0) + 1
  end
  for _, text in ipairs(new_lines) do
    count_b[text] = (count_b[text] or 0) + 1
  end
  local function trim(text)
    return vim.trim(text or "")
  end
  local function file_once(la, lb)
    return count_a[old_lines[la + 1]] == 1 and count_b[new_lines[lb + 1]] == 1
  end

  local out, i = {}, 1
  while i <= #rows do
    if agreed(rows[i]) then
      table.insert(out, rows[i])
      i = i + 1
    else
      local j = i
      while j <= #rows and not agreed(rows[j]) do
        j = j + 1
      end
      -- The stretch's rows on each side, in file order.
      local a_idx, b_idx, identical = {}, {}, {}
      for k = i, j - 1 do
        local r = rows[k]
        if r.lhs then table.insert(a_idx, r.lhs) end
        if r.rhs then table.insert(b_idx, r.rhs) end
        -- Byte for byte only. A row difftastic kept across a reindent did
        -- change -- where the language counts the column, that is the
        -- edit -- and drawn as changed it claims nothing false.
        if r.lhs and r.rhs and r.kind == "same" and solid(r.lhs)
          and old_lines[r.lhs + 1] == new_lines[r.rhs + 1] then
          table.insert(identical, r)
        end
      end
      local in_b = {}
      for _, rb in ipairs(b_idx) do
        in_b[rb] = true
      end
      -- ...and where the line diff pairs that same line with another copy
      -- of it in the stretch, the two readings agree the line stayed and
      -- differ only on which copy is the old one. A test gaining a sibling
      -- below it with the same eleven-row setup came back with the setup
      -- handed to the sibling, under its new name, and the untouched
      -- test's own body painted added; a function gaining a sibling below
      -- it that does what it used to do came back, read the line diff's
      -- way, with its own body handed to the sibling instead. The copy
      -- that is the old one is the one that keeps the line in step with
      -- the agreed row ABOVE the stretch -- the `def` it sits under --
      -- and the reading that picks it is the one that weighs. Above, not
      -- nearest: a line belongs to the block it is under, and the row
      -- below a stretch is as often the first line of whatever was
      -- inserted's neighbour as anything of this block's.
      local near = rows[i - 1] or rows[j]
      local function step(lhs, rhs)
        return near and math.abs((rhs - lhs) - (near.rhs - near.lhs)) or 0
      end
      local function weigh(counts)
        local won, kept, misattributed, sole = 0, 0, false, 0
        for _, r in ipairs(identical) do
          if counts(r.lhs) then
            local lb = line_b[r.lhs]
            if lb and lb ~= r.rhs and in_b[lb] and step(r.lhs, lb) < step(r.lhs, r.rhs) then
              won = won + 1
            else
              kept = kept + 1
            end
          end
        end
        for _, la in ipairs(a_idx) do
          local lb = line_b[la]
          if lb and in_b[lb] and solid(la) and counts(la) then
            local a_off = partner_b[la] and new_lines[partner_b[la] + 1] ~= old_lines[la + 1]
            local b_off = partner_a[lb] and old_lines[partner_a[lb] + 1] ~= new_lines[lb + 1]
            -- Or paired with different text at BOTH ends, where each file
            -- has the line once: a test put in above another came back
            -- with every test below it handed to the one before, the
            -- untouched `def` drawn as one test renamed into it and as
            -- another renamed out of it -- a chain with no unpaired end,
            -- misattributed twice. Once in each, because a `try:` or a
            -- `)` paired that way is only difftastic choosing another
            -- copy, and counted, a block wrapped in a new `try:` was
            -- drawn removed and added back instead of reindented. And
            -- different past the indentation: the one `return` of that
            -- block, paired with its reindented self, is a line that
            -- moved in, not one difftastic gave to something else.
            local twice = a_off and b_off and file_once(la, lb)
              and trim(new_lines[partner_b[la] + 1]) ~= trim(old_lines[la + 1])
              and trim(old_lines[partner_a[lb] + 1]) ~= trim(new_lines[lb + 1])
            if (a_off and not partner_a[lb]) or (b_off and not partner_b[la]) or twice then
              won, misattributed = won + 1, true
              if file_once(la, lb) then
                sole = sole + 1
              end
            elseif not partner_b[la] and not partner_a[lb] and classify(la, nil) ~= "same"
              and classify(nil, lb) ~= "same" then
              won = won + 1
            end
          end
        end
        return won, kept, misattributed, sole
      end
      -- The line diff's matches in the stretch, in order, and which
      -- segment between them each other row falls in.
      local function cut()
        local matches, seg_a, seg_b = {}, {}, {}
        local pos_b = {}
        for k, rb in ipairs(b_idx) do
          pos_b[rb] = k
        end
        local last_kb = 0
        for _, la in ipairs(a_idx) do
          local lb = line_b[la]
          local kb = lb and pos_b[lb]
          if kb and kb > last_kb then
            table.insert(matches, { lhs = la, rhs = lb, kind = "same" })
            last_kb = kb
          end
        end
        local is_match_a, is_match_b = {}, {}
        for _, mt in ipairs(matches) do
          is_match_a[mt.lhs], is_match_b[mt.rhs] = true, true
        end
        local s = 0
        for _, la in ipairs(a_idx) do
          if is_match_a[la] then s = s + 1 else seg_a[la] = s end
        end
        s = 0
        for _, rb in ipairs(b_idx) do
          if is_match_b[rb] then s = s + 1 else seg_b[rb] = s end
        end
        return matches, seg_a, seg_b
      end
      -- Whether taking the line diff's reading would split a pairing of
      -- a line with itself reindented: that line did not go anywhere,
      -- and split, it is drawn removed where it was and added where it
      -- is.
      local function splits_reindent()
        local _, seg_a, seg_b = cut()
        for k = i, j - 1 do
          local r = rows[k]
          if r.lhs and r.rhs and seg_a[r.lhs] ~= seg_b[r.rhs]
            and old_lines[r.lhs + 1] ~= new_lines[r.rhs + 1]
            and vim.trim(old_lines[r.lhs + 1] or "") == vim.trim(new_lines[r.rhs + 1] or "") then
            return true
          end
        end
        return false
      end
      -- Two at least: one line matched across is the coincidence the
      -- majority gate in `realign` is against -- a bare `return`
      -- difftastic paired elsewhere while its twin stood unpaired cut a
      -- rewrite in two around it.
      --
      -- And with nothing of difftastic's to undo but rows it kept across
      -- a reindent, no misattribution is needed: two blocks that swapped
      -- places, one of them pushed under a new `if`, came back with the
      -- reindented one kept and the untouched one -- five lines byte for
      -- byte the same -- drawn deleted where it was and inserted where it
      -- is. Where difftastic does keep identical lines, a stretch of
      -- lines deleted and inserted whole is a definition that moved, and
      -- `moves.lua` draws that.
      --
      -- ...or one, where it is the only copy in each file. A comment
      -- moved below a block put in above it, its first line untouched
      -- and the rest reworded, came back with the old comment paired to
      -- the new block's comment and its own unchanged first line drawn
      -- removed and added back twelve rows apart. A `return` is a line
      -- every function has; a sentence the file says once is not a
      -- coincidence. Not where the reading it carries would split a
      -- line from its reindented self, though: one assignment moved
      -- out of a block that was wrapped in a new `try:` would have had
      -- the whole block drawn removed and added back, where difftastic
      -- has it reindented.
      local function taken(won, kept, misattributed, sole)
        return (won >= 2 or (sole == 1 and not splits_reindent()))
          and won > kept and (misattributed or kept == 0)
      end
      -- Where that count does not carry it, counted again over the lines
      -- the stretch's old side has once. Tests rewritten in a class
      -- whose every member ends `try:`, `conn.init()`, `finally:`,
      -- `conn.sock.close()`, `client.close()` came back with difftastic
      -- pairing each test with the one AFTER it -- an untouched test
      -- handed to a new neighbour, and itself painted added -- and
      -- holding twenty-one identical lines to the line diff's eleven,
      -- every one of them that boilerplate. A line the old side has four
      -- of says nothing about which reading is right: either can pair it
      -- with a copy, and difftastic's pairing of it is wherever the rest
      -- of its reading put it. A line it has once is where that line
      -- went, and those all went the line diff's way.
      local seen = {}
      for _, la in ipairs(a_idx) do
        local text = old_lines[la + 1] or ""
        seen[text] = (seen[text] or 0) + 1
      end
      local function once(la)
        return seen[old_lines[la + 1] or ""] == 1
      end
      local won, kept, misattributed, sole = weigh(function() return true end)
      if not taken(won, kept, misattributed, sole) then
        won, kept, misattributed, sole = weigh(once)
      end
      if taken(won, kept, misattributed, sole) then
        -- Rebuilt around the line diff's matches. They cut the stretch
        -- into segments, and every pairing difftastic made inside one
        -- segment stands -- a signature edited in place is still that
        -- signature's edit. A pairing that reaches across a match cannot
        -- stand beside it, and is split: each half then has no partner,
        -- and what difftastic marked on it described the partner it lost,
        -- so it is drawn whole (`alone`) -- the body moved into the new
        -- function is code that function gained, not code it had.
        local matches, seg_a, seg_b = cut()
        local function lone_a(lhs)
          local kind = classify(lhs, nil)
          if paired_a[lhs] and solid(lhs) then
            kind, alone.a[lhs] = "gap", true
          end
          return { lhs = lhs, kind = kind }
        end
        local function lone_b(rhs)
          local kind = classify(nil, rhs)
          if paired_b[rhs] and (new_lines[rhs + 1] or ""):match("%S") then
            kind, alone.b[rhs] = "gap", true
          end
          return { rhs = rhs, kind = kind }
        end
        local by_seg = {}
        for n = 0, #matches do
          by_seg[n] = {}
        end
        for k = i, j - 1 do
          local r = rows[k]
          local sa = r.lhs and seg_a[r.lhs]
          local sb = r.rhs and seg_b[r.rhs]
          if r.lhs and r.rhs and sa and sa == sb then
            table.insert(by_seg[sa], r)
          else
            if sa then table.insert(by_seg[sa], lone_a(r.lhs)) end
            if sb then table.insert(by_seg[sb], lone_b(r.rhs)) end
          end
        end
        for n = 0, #matches do
          vim.list_extend(out, by_seg[n])
          if matches[n + 1] then
            table.insert(out, matches[n + 1])
          end
        end
      else
        for k = i, j - 1 do
          table.insert(out, rows[k])
        end
      end
      i = j
    end
  end
  return out, alone
end

--- Which rows are part of a string or comment that runs over several:
--- `in_atom(side, row)`, 0-based, side "a" or "b". Read off the spans --
--- an atom of that kind reaching the end of one row and the next row's
--- opening at its first character is one atom carried over -- since the
--- JSON says what each range is but not where a node starts and ends.
local function atom_rows(spans, old_lines, new_lines)
  local edges = { a = {}, b = {} }
  for _, sp in ipairs(spans) do
    if sp.atom == "string" or sp.atom == "comment" then
      local side = sp.kind == "delete" and "a" or "b"
      local lines = side == "a" and old_lines or new_lines
      local text = lines[sp.line] or ""
      local e = edges[side][sp.line] or {}
      if sp.col_start <= (text:find("%S") or 1) - 1 then e.opens = true end
      if sp.col_end >= #text then e.closes = true end
      edges[side][sp.line] = e
    end
  end
  local carried = { a = {}, b = {} }
  for side, lines in pairs({ a = old_lines, b = new_lines }) do
    local prev = nil
    for row = 1, #lines do
      if lines[row]:match("%S") then
        local e = edges[side][row]
        local p = prev and edges[side][prev]
        if e and e.opens and p and p.closes then
          carried[side][row], carried[side][prev] = true, true
        end
        prev = row
      end
    end
  end
  return function(side, row)
    return carried[side][row + 1] == true
  end
end

--- Builds hunks and spans from difftastic's JSON.
---
--- `chunks` gives which lines carry real changes (a line can appear in
--- `aligned_lines` as a matched pair and still be the changed side of an
--- edit within that line). `aligned_lines` gives the pairing, including
--- the gaps. Combining them classifies every aligned row as gap, changed
--- or same; runs of non-same rows coalesce into one hunk each, anchored
--- the way vim.diff anchors an addition or deletion so that the renderer
--- does not have to know which backend produced the hunk.
local function from_json(data, old_lines, new_lines)
  local lhs_changed, rhs_changed, spans = {}, {}, {}
  for _, chunk in ipairs(data.chunks or {}) do
    for _, entry in ipairs(chunk) do
      if entry.lhs and entry.lhs.changes and #entry.lhs.changes > 0 then
        lhs_changed[entry.lhs.line_number] = true
        for _, ch in ipairs(entry.lhs.changes) do
          table.insert(spans, {
            line = entry.lhs.line_number + 1,
            col_start = ch.start,
            col_end = ch["end"],
            kind = "delete",
            atom = ch.highlight,
          })
        end
      end
      if entry.rhs and entry.rhs.changes and #entry.rhs.changes > 0 then
        rhs_changed[entry.rhs.line_number] = true
        for _, ch in ipairs(entry.rhs.changes) do
          table.insert(spans, {
            line = entry.rhs.line_number + 1,
            col_start = ch.start,
            col_end = ch["end"],
            kind = "add",
            -- What difftastic called the thing this range is part of:
            -- `string`, `comment`, `keyword`, `type`, `normal`,
            -- `delimiter`. The only thing in the JSON that says where its
            -- own display goes further and picks out the words inside --
            -- which it does for prose atoms and nowhere else.
            atom = ch.highlight,
          })
        end
      end
    end
  end

  -- A row present on only one side is NOT automatically a change. When a
  -- signature is reflowed onto three lines, difftastic reports the two
  -- continuation lines as right-hand-only rows carrying no `changes` at
  -- all: the content is the same code, laid out differently. Treating
  -- every one-sided row as a hunk paints those lines as freshly added,
  -- which is exactly the claim a structural diff exists to avoid making.
  -- A genuinely new line always carries `changes` for its tokens --
  -- verified against a reflow and a new function in the same file, where
  -- the reflowed rows come back with none and the new function's rows
  -- come back with one per token.
  local function classify(lhs, rhs)
    if lhs == nil and rhs == nil then
      return "same"
    elseif lhs == nil then
      return rhs_changed[rhs] and "gap" or "same"
    elseif rhs == nil then
      return lhs_changed[lhs] and "gap" or "same"
    elseif lhs_changed[lhs] or rhs_changed[rhs] then
      return "changed"
    end
    return "same"
  end

  local rows = {}
  for _, pair in ipairs(data.aligned_lines or {}) do
    local lhs, rhs = pair[1], pair[2]
    table.insert(rows, { lhs = lhs, rhs = rhs, kind = classify(lhs, rhs) })
  end
  rows = realign(rows, old_lines, new_lines, classify, atom_rows(spans, old_lines, new_lines))
  local alone
  rows, alone = prefer_lines(rows, old_lines, new_lines, classify)
  rows = slide_deletions(rows, old_lines, new_lines, classify)
  rows = slide_runs(rows, old_lines, new_lines, alone)
  if next(alone.a) or next(alone.b) then
    local kept = {}
    for _, span in ipairs(spans) do
      local side = span.kind == "delete" and alone.a or alone.b
      if not side[span.line - 1] then
        table.insert(kept, span)
      end
    end
    for side, how in pairs({ a = { "delete", old_lines }, b = { "add", new_lines } }) do
      for row in pairs(alone[side]) do
        local text = how[2][row + 1] or ""
        local lead = (text:find("%S") or 1) - 1
        table.insert(kept, { line = row + 1, col_start = lead, col_end = #text, kind = how[1] })
      end
    end
    spans = kept
  end

  -- A row the realignment matched carries no marks, on either side.
  -- difftastic tints every atom of a changed node and it had these rows
  -- against the wrong partners, so they arrive here with a full set of
  -- spans saying every word of them went and every word of them
  -- arrived. Drawn, that is a block of red beside a block of green over
  -- text which is character for character the same.
  local intact = { a = {}, b = {} }
  for _, r in ipairs(rows) do
    if r.lhs and r.rhs and r.kind == "same" then
      intact.a[r.lhs + 1], intact.b[r.rhs + 1] = true, true
    end
  end
  local kept = {}
  for _, span in ipairs(spans) do
    local side = span.kind == "delete" and intact.a or intact.b
    if not side[span.line] then
      table.insert(kept, span)
    end
  end
  spans = kept

  -- A single unchanged row between two changed ones stays inside the run.
  -- Wrapping an expression in parentheses reports the `(` and the `)` as
  -- separate one-row changes with the untouched expression between them;
  -- kept apart, each is judged on its own and the expression looks like
  -- it was removed and replaced. Together they are one edit, which is
  -- what they are.
  --
  -- Not, though, when that row exists on BOTH sides and one of the rows
  -- around it does not. A row with a partner is one the alignment says
  -- went nowhere, and swallowing it puts it inside the hunk's OLD range,
  -- where the before-image draws it in red -- directly above the
  -- identical green row it is still sitting on. Between a deletion and
  -- an insertion that is the whole hunk: one line removed, one line
  -- added, and an untouched line between them redrawn as though it were
  -- both. It is the removed-and-added-back-at-once reading `realign`
  -- exists to undo, put back a layer further down, and it is what a
  -- regex literal that lost one line and gained another below it came
  -- out as. Between two rows that DO have both sides -- the `(`/`)`
  -- case -- the hunk covers the row on both sides alike and there is
  -- nothing to draw twice.
  --
  -- ...unless the row is byte for byte the same on both sides. A wrap
  -- reindents what it wraps, so the row it is there for differs by its
  -- whitespace; one that does not differ at all was not part of the
  -- edit. `except Exception:` becoming `except BaseException:` over an
  -- untouched `if` and a rewritten comment came out as one 4-into-4 hunk
  -- whose rows did not mostly resemble their partners, so it went up as
  -- one block -- the `if` in red above itself, and the old comment
  -- hoisted above the `except` rather than above the comment that
  -- replaced it.
  --
  -- A one-sided same row is free either way: a blank line in the middle
  -- of an added block has no old row to be drawn as, and belongs to the
  -- block.
  local function same_at(k)
    return rows[k] ~= nil and rows[k].kind == "same"
  end

  --- A row the alignment gave a partner on each side.
  local function two_sided(k)
    return rows[k] ~= nil and rows[k].lhs ~= nil and rows[k].rhs ~= nil
  end

  --- A two-sided row whose two sides are byte for byte the same.
  local function untouched(k)
    local r = rows[k]
    return two_sided(k) and old_lines[r.lhs + 1] == new_lines[r.rhs + 1]
  end

  --- Whether a lone unchanged row is one the run can take with it.
  local function absorbs(k)
    return not two_sided(k)
      or (two_sided(k - 1) and two_sided(k + 1) and not untouched(k))
  end

  -- difftastic's own line pairing, kept as it stated it rather than left
  -- to be re-derived from the hunk shapes below.
  --
  -- A hunk is a start and a count on each side, which is all `vim.diff`
  -- can say and less than difftastic said: it aligned the two files row
  -- by row, and knows that this new row answers to that old one. Thrown
  -- away, the renderer has to guess the correspondence back from the two
  -- counts, and guesses wrong exactly where the alignment is interesting
  -- -- a six-into-three replacement has no line-for-line anything by the
  -- counts, while difftastic paired the first three of them.
  --
  --   pairs[new row]  = the old row it answers to
  --   anchor[old row] = the new row it belongs directly above, which for
  --                     a paired row is its partner and for a row with no
  --                     partner is wherever the alignment put it: above
  --                     the next new row there is one for.
  local pairs_of, anchor_of, next_rhs = {}, {}, nil
  for i = #rows, 1, -1 do
    local r = rows[i]
    if r.rhs then
      next_rhs = r.rhs + 1
    end
    if r.lhs then
      anchor_of[r.lhs + 1] = next_rhs
      if r.rhs then
        pairs_of[r.rhs + 1] = r.lhs + 1
      end
    end
  end

  local hunks = {}
  local i = 1
  while i <= #rows do
    if rows[i].kind == "same" then
      i = i + 1
    else
      local j, a_first, a_last, b_first, b_last = i, nil, nil, nil, nil
      while j <= #rows and (rows[j].kind ~= "same" or (same_at(j) and not same_at(j + 1)
        and j + 1 <= #rows and absorbs(j))) do
        if rows[j].lhs then
          a_first = a_first or rows[j].lhs
          a_last = rows[j].lhs
        end
        if rows[j].rhs then
          b_first = b_first or rows[j].rhs
          b_last = rows[j].rhs
        end
        j = j + 1
      end
      local start_a = a_first and (a_first + 1) or 0
      local count_a = a_first and (a_last - a_first + 1) or 0
      local start_b = b_first and (b_first + 1) or 0
      local count_b = b_first and (b_last - b_first + 1) or 0
      -- A one-sided run anchors after the last row that side did have, so
      -- "inserted here" and "deleted here" both land in the right place.
      if count_a == 0 then
        for k = i - 1, 1, -1 do
          if rows[k].lhs then
            start_a = rows[k].lhs + 1
            break
          end
        end
      end
      if count_b == 0 then
        for k = i - 1, 1, -1 do
          if rows[k].rhs then
            start_b = rows[k].rhs + 1
            break
          end
        end
      end
      table.insert(hunks, { start_a = start_a, count_a = count_a, start_b = start_b, count_b = count_b })
      i = j
    end
  end

  return hunks, spans, pairs_of, anchor_of
end

--- What structural mode falls back to when difftastic cannot answer: the
--- LINE diff, said plainly, and not an imitation of a structural one.
---
--- `vim.diff` with blank-line-only hunks suppressed was tried here. It
--- could recognise the crudest reformatting and nothing else, which meant
--- structural mode sometimes meant difftastic and sometimes meant a line
--- diff wearing its name, with nothing on screen to say which. A frontend
--- for a tool says what that tool said, or says it could not ask.
---
--- `unavailable` is how it says so: the caller puts it in the header, once
--- and quietly, rather than a notification per redraw.
local function no_difft(old_text, new_text, opts, cb)
  line_compute(old_text, new_text, opts, function(result)
    result.unavailable = true
    cb(result)
  end)
end

--- Whether difftastic parsed this file at all.
---
--- It says so in `language`, and says it the same way whether there is no
--- parser for the extension (`Text`) or the parser was there and the file
--- would not go through it (`Text (2 Lua parse errors, exceeded
--- DFT_PARSE_ERROR_LIMIT)`) -- which is the common case while a file is
--- being edited, not a rare one.
---
--- Either way what came back is a comparison of WORDS, and that changes
--- what the marks mean: in a tree, an atom is a token and a changed token
--- is new in its entirety; in text, every atom is prose, and the words
--- that actually differ are worth picking out of the line the way they
--- are inside a docstring. Without this the two are indistinguishable and
--- a text file comes back banded line by line -- a line diff, drawn by
--- the structural engine and not saying so.
local function textual(language)
  return type(language) == "string" and language:match("^Text") ~= nil
end

--- Why, where difftastic had a parser and did not use it. The reason
--- rides in `language` -- `Text (exceeded DFT_GRAPH_LIMIT)`, `Text (3
--- Python parse errors, exceeded DFT_PARSE_ERROR_LIMIT)` -- and is worth
--- keeping: "no parser" is what a reader takes from a text answer on a
--- `.py` file, and the truth is that the file was too changed, or would
--- not parse just now, each of which they can do something about. nil
--- where there was no parser to begin with.
function M.fallback_of(language)
  if not textual(language) then
    return nil
  end
  local limit = language:match("exceeded DFT_([%u_]+)_LIMIT")
  if limit == "GRAPH" then
    return "graph limit"
  elseif limit == "PARSE_ERROR" then
    return "parse errors"
  elseif limit == "BYTE" then
    return "byte limit"
  end
  return nil
end

--- The environment difftastic runs under: the editor's, with every
--- `DFT_*` taken out, then JSON output and whichever of its limits the
--- reader raised.
---
--- Taken out because a reader who uses difftastic as their git difftool
--- tends to export its options, and they meant them for that. Inherited
--- here, `DFT_IGNORE_COMMENTS=true` made a comment-only change come back
--- unchanged -- the very trade `run_difft` refuses -- and the others
--- (`DFT_OVERRIDE`, `DFT_CHECK_ONLY`, `DFT_STRIP_CR`, ...) change what is
--- compared or what is printed. Only this module says how difftastic is
--- asked; the env table goes in whole, with `clear_env`, since a
--- variable cannot be unset through a table merged over the editor's.
local function difft_env()
  local env = {}
  for k, v in pairs(vim.fn.environ()) do
    if not k:match("^DFT_") then
      env[k] = v
    end
  end
  env.DFT_UNSTABLE = "yes"
  if config.diff.struct.graph_limit then
    env.DFT_GRAPH_LIMIT = tostring(config.diff.struct.graph_limit)
  end
  if config.diff.struct.parse_error_limit then
    env.DFT_PARSE_ERROR_LIMIT = tostring(config.diff.struct.parse_error_limit)
  end
  return env
end

--- One difftastic run over two texts, written out with `ext` so it picks
--- its parser. `cb(data)` with the decoded answer, or `cb(nil)` where
--- there was none to decode.
local function run_difft(old_text, new_text, ext, cb)
  local old_file = write_temp(old_text, ext)
  local new_file = write_temp(new_text, ext)
  if not old_file or not new_file then
    if old_file then os.remove(old_file) end
    if new_file then os.remove(new_file) end
    return cb(nil)
  end
  vim.system(
    -- No --ignore-comments. difftastic can drop comment changes and once
    -- did here, on the reasoning that structural mode is about code. It is
    -- the wrong trade: a comment is where the reasoning behind the code
    -- lives, rewriting one is a real edit, and a reviewer who cannot see
    -- it has no way to know it happened -- the file simply reports as
    -- unchanged. Structural mode hides how code was *formatted*, not what
    -- was *said*.
    { config.diff.struct.bin, "--display", "json", old_file, new_file },
    { text = true, env = difft_env(), clear_env = true },
    function(res)
      os.remove(old_file)
      os.remove(new_file)
      vim.schedule(function()
        if res.code ~= 0 or not res.stdout or res.stdout == "" then
          return cb(nil)
        end
        -- luanil matters: without it a JSON null inside an array -- every
        -- gap in aligned_lines -- decodes to the vim.NIL sentinel rather
        -- than Lua nil, so the `pair[1] == nil` gap test silently never
        -- matches and every gap is misread as a matched pair.
        local ok, data = pcall(vim.json.decode, res.stdout, {
          luanil = { object = true, array = true },
        })
        if not ok or type(data) ~= "table" then
          return cb(nil)
        end
        cb(data)
      end)
    end
  )
end

--- Files difftastic has given up on whole, by path: cut first next time.
local cut_first = {}

--- The file in pieces, where difftastic would not take it whole: see
--- `regions.lua`. `cb(data)` with one answer stitched from the pieces'
--- own, or `cb(nil)` where the file cannot be cut -- no tree-sitter
--- parser for it -- or a piece got no answer.
local function in_pieces(old_text, new_text, opts, ext, cb)
  local regions = require("uatis.regions")
  local lang = require("uatis.syntax").lang_of(vim.filetype.match({ filename = opts.path }))
  if not lang then
    return cb(nil)
  end
  local old_lines = vim.split(old_text, "\n", { plain = true })
  local new_lines = vim.split(new_text, "\n", { plain = true })
  local units_a = regions.units(old_text, lang)
  local units_b = regions.units(new_text, lang)
  if not units_a or not units_b then
    return cb(nil)
  end
  local pieces = regions.pieces(line_hunks(old_text, new_text), units_a, units_b,
    #old_lines, #new_lines)
  if #pieces == 0 then
    return cb(nil)
  end
  local pending, failed = 0, false
  local function one_done()
    pending = pending - 1
    if pending == 0 then
      if failed then
        return cb(nil)
      end
      local data = regions.stitch(pieces, old_lines, new_lines)
      data.pieces = #pieces
      cb(data)
    end
  end
  for _, p in ipairs(pieces) do
    if p.hi_a >= p.lo_a and p.hi_b >= p.lo_b then
      pending = pending + 1
    end
  end
  if pending == 0 then
    local data = regions.stitch(pieces, old_lines, new_lines)
    data.pieces = #pieces
    return cb(data)
  end
  for _, p in ipairs(pieces) do
    if p.hi_a >= p.lo_a and p.hi_b >= p.lo_b then
      run_difft(table.concat(old_lines, "\n", p.lo_a + 1, p.hi_a + 1),
        table.concat(new_lines, "\n", p.lo_b + 1, p.hi_b + 1), ext, function(data)
          if not data then
            failed = true
          else
            p.data = data
          end
          one_done()
        end)
    end
  end
end

--- Answers still out, by the same key as `difft_cache`: the callbacks
--- waiting on each. A second ask for a pair already running joins it
--- rather than starting difftastic again -- which is what a prefetch is
--- for, since the reader is as likely as not to arrive at the commit
--- before its answer does.
local inflight = {}

local function struct_compute(old_text, new_text, opts, cb)
  if vim.fn.executable(config.diff.struct.bin) ~= 1 then
    return no_difft(old_text, new_text, opts, cb)
  end

  local ck = table.concat({ old_text, new_text, opts.path or "",
    tostring(config.diff.struct.graph_limit), tostring(config.diff.struct.parse_error_limit) }, "\1")
  if difft_cache[ck] then
    cb(difft_cache[ck])
    return
  end
  if inflight[ck] then
    table.insert(inflight[ck], cb)
    return
  end
  inflight[ck] = { cb }
  cb = function(result)
    local waiting = inflight[ck] or {}
    inflight[ck] = nil
    for _, w in ipairs(waiting) do
      w(result)
    end
  end

  -- difftastic reads paths, not stdin, and detects the language from the
  -- extension, so both sides are written out with the real extension.
  local ext = (opts.path or ""):match("%.([%w_]+)$") or ""

  local function finish(data)
    local result
    if data.status == "created" or data.status == "deleted" then
      -- One side is empty, and difftastic says so at file level and
      -- stops: no chunks, no aligned lines, nothing to align them
      -- against. The hunks are then not a matter of opinion -- every
      -- line of the side that exists -- and `precise = false` says
      -- what is true, that there is no token detail to be had here.
      local hunks = line_hunks(old_text, new_text)
      result = { hunks = hunks, spans = {}, dropped = 0,
        engine = "difftastic", precise = false,
        prose = textual(data.language), fallback = M.fallback_of(data.language) }
    elseif data.status == "unchanged" then
      -- An unchanged response omits chunks and aligned_lines entirely
      -- rather than sending empty arrays. Reaching here with texts
      -- that genuinely differ means the whole change was comments or
      -- formatting.
      local differ = old_text ~= new_text
      result = { hunks = {}, spans = {}, dropped = differ and 1 or 0,
        engine = "difftastic", precise = true,
        prose = textual(data.language), fallback = M.fallback_of(data.language) }
      -- ...with no alignment either, which the indentation marks are read
      -- off. Where every row is its partner moved sideways, the rows pair
      -- one for one and that can be said without difftastic: a block
      -- reindented whole, which is all two selections at different depths
      -- are (`opts.indent_anywhere` in overlay.lua). A reformat that
      -- joined or split a row pairs nothing by position, and gets none.
      if differ then
        local was = vim.split(old_text, "\n", { plain = true })
        local now = vim.split(new_text, "\n", { plain = true })
        if #was == #now then
          local pairs_of = {}
          for i = 1, #now do
            if was[i]:gsub("^%s+", "") ~= now[i]:gsub("^%s+", "") then
              pairs_of = nil
              break
            end
            pairs_of[i] = i
          end
          result.pairs = pairs_of
        end
      end
    else
      local hunks, spans, pairs_of, anchor_of = from_json(data,
        vim.split(old_text, "\n", { plain = true }),
        vim.split(new_text, "\n", { plain = true }))
      result = { hunks = hunks, spans = spans, dropped = 0,
        pairs = pairs_of, anchor = anchor_of,
        engine = "difftastic", precise = true,
        prose = textual(data.language), fallback = M.fallback_of(data.language),
        pieces = data.pieces }
    end
    difft_keep(ck, result)
    cb(result)
  end

  -- Whole first, pieces as the rescue -- unless this file has needed
  -- the rescue before, in which case the whole is three seconds spent
  -- finding that out again, per keystroke while it is being edited.
  local function whole()
    run_difft(old_text, new_text, ext, function(data)
      if not data then
        return no_difft(old_text, new_text, opts, cb)
      end
      if M.fallback_of(data.language) == "graph limit" and opts.path then
        cut_first[opts.path] = true
        return in_pieces(old_text, new_text, opts, ext, function(stitched)
          finish(stitched or data)
        end)
      end
      finish(data)
    end)
  end
  if opts.path and cut_first[opts.path] then
    return in_pieces(old_text, new_text, opts, ext, function(stitched)
      if stitched then
        return finish(stitched)
      end
      cut_first[opts.path] = nil
      whole()
    end)
  end
  whole()
end

local BACKENDS = { line = line_compute, struct = struct_compute }

--- Reads `result` again for definitions that moved (`moves.lua`), and
--- where there are any hangs the answer to DRAW on it as `result.drawn`:
--- each moved definition compared against its old self by the same
--- backend, spliced in where the backend saw only an addition. Worked
--- out once per answer -- difftastic's are cached, and `drawn` with them.
local function with_moves(result, old_text, new_text, opts, backend, cb)
  if result.drawn ~= nil or not opts.path then
    return cb(result)
  end
  local moves = require("uatis.moves")
  local ft = (opts.bufnr and vim.api.nvim_buf_is_valid(opts.bufnr) and vim.bo[opts.bufnr].filetype ~= ""
    and vim.bo[opts.bufnr].filetype) or vim.filetype.match({ filename = opts.path })
  local found = moves.find(result, old_text, new_text, require("uatis.syntax").lang_of(ft))
  if not found then
    result.drawn = false
    return cb(result)
  end
  local old_lines = vim.split(old_text, "\n", { plain = true })
  local new_lines = vim.split(new_text, "\n", { plain = true })
  local inners, pending = {}, #found
  for k, mv in ipairs(found) do
    backend(table.concat(old_lines, "\n", mv.old.first, mv.old.last),
      table.concat(new_lines, "\n", mv.new.first, mv.new.last), { path = opts.path }, function(inner)
        inners[k] = inner
        pending = pending - 1
        if pending == 0 then
          result.drawn = moves.rewrite(result, found, inners, old_text, new_text)
          cb(result)
        end
      end)
  end
end

function M.compute(old_text, new_text, opts, cb)
  opts = opts or {}
  local backend = BACKENDS[opts.backend or "line"] or line_compute
  backend(old_text, new_text, opts, function(result)
    with_moves(result, old_text, new_text, opts, backend, function()
      vim.schedule(function()
        cb(result)
      end)
    end)
  end)
end

return M
