-- What a conversation has been sent of each file, so a question about
-- code it already has is sent as a reference to it, and what changed
-- since as a diff, rather than the code again.
local M = {}

-- A diff longer than this many lines is not worth it: the code is sent
-- again instead.
M.DIFF_LINES = 40

-- Where a file's record is kept: its path, or its buffer when it has
-- no name (every unnamed buffer is "[No Name]").
local function key(ctx)
  return ctx.path ~= "[No Name]" and ctx.path or ("buffer " .. tostring(ctx.buf))
end

local function diff(a, b)
  local f = (vim.text and vim.text.diff) or vim.diff
  local text = function(lines)
    return #lines > 0 and table.concat(lines, "\n") .. "\n" or ""
  end
  return f(text(a), text(b), { result_type = "indices" }) or {}
end

-- `known` (one flag per line of `old`) carried over to `new` through
-- `hunks`: an unchanged line keeps its flag, a changed one is known
-- when its change touches what was known, and is then in the diff.
-- Returns the new flags and the lines of that diff (nil for none).
local function carry(known, old, new, hunks)
  local out, lines = {}, {}
  local oi, ni = 1, 1
  local function copy(upto_old)
    while oi <= upto_old do
      out[ni] = known[oi]
      oi, ni = oi + 1, ni + 1
    end
  end
  for _, h in ipairs(hunks) do
    local as, ac, bs, bc = h[1], h[2], h[3], h[4]
    copy(ac > 0 and as - 1 or as)
    -- An insertion is about the lines either side of it.
    local lo, hi = as, as + ac - 1
    if ac == 0 then
      lo, hi = as, as + 1
    end
    local touches = false
    for i = lo, hi do
      touches = touches or known[i] == true
    end
    if touches then
      table.insert(lines, ("@@ -%d,%d +%d,%d @@"):format(as, ac, bs, bc))
      for i = as, as + ac - 1 do
        table.insert(lines, "-" .. old[i])
      end
      for i = bs, bs + bc - 1 do
        table.insert(lines, "+" .. new[i])
      end
    end
    oi = ac > 0 and as + ac or as + 1
    for _ = 1, bc do
      out[ni] = touches
      ni = ni + 1
    end
  end
  copy(#old)
  return out, #lines > 0 and lines or nil
end

local function mark(known, first, last)
  for i = first, last do
    known[i] = true
  end
end

local function all_known(known, first, last)
  for i = first, last do
    if not known[i] then
      return false
    end
  end
  return true
end

local function same(a, b)
  return table.concat(a or {}, "\n") == table.concat(b or {}, "\n")
end

--- What `seen` (a conversation's records, by file) needs of `ctx` sent
--- with a question: `{ full = true }` when its code has to be sent,
--- else `{ diff, changes }` -- what changed in the code it has, nil when
--- nothing did, and whether the changes since the last commit are new
--- to it. Either way `seen` is updated as though it were sent.
function M.next(seen, ctx)
  local lines = vim.api.nvim_buf_get_lines(ctx.buf, 0, -1, false)
  local w = ctx.window
  local rec = seen[key(ctx)]
  local result = { full = true }
  if rec then
    local known, lines_diff = carry(rec.known, rec.lines, lines, diff(rec.lines, lines))
    local too_long = lines_diff and #lines_diff > M.DIFF_LINES
    if not too_long and all_known(known, w.first, w.last) then
      result = { diff = lines_diff, changes = not same(rec.changes, ctx.changes) }
      rec.known = known
    elseif not too_long then
      -- Code it has not seen: sent, with what changed in what it has.
      result.diff = lines_diff
      rec.known = known
    else
      rec.known = {}
    end
  else
    rec = { known = {} }
    seen[key(ctx)] = rec
  end
  if result.full then
    mark(rec.known, w.first, w.last)
  end
  rec.lines = lines
  rec.changes = ctx.changes
  return result
end

--- Records that `ctx`'s code was sent in full.
function M.saw(seen, ctx)
  seen[key(ctx)] = nil
  M.next(seen, ctx)
end

return M
