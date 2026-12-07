-- Keys lent to a buffer you do not own, and given back.
--
-- A plugin's own scratch buffer can take any key. A buffer the user is
-- working in cannot: a mode laid over it (a diff, a blame, a conflict
-- being resolved) binds its keys there and, on the way out, has to
-- leave the buffer exactly as it found it -- its own mappings back.
--
-- Several lenders can hold one key of one buffer at once, and they do
-- not give it back in the order they took it: a list lends `]f` to a
-- file, the file is then annotated and its view binds `]f` too, and the
-- list may close first or last. Each lender saving "what was there" and
-- putting that back undid the others: the first to close deleted the
-- live lender's mapping, and the last to close put back a dead one,
-- left bound to the buffer for the rest of the session. So the lenders
-- of a key are kept as a stack per buffer: the newest live one is in
-- effect, giving a key back takes only your own entry out wherever it
-- sits, and what the buffer had before the first lender comes back when
-- the last one goes.

local M = {}

-- held[bufnr][mode][lhs] = { own = <mapping found first, or false>,
--   stack = { { token, rhs, opts, seen }, ... } }
local held = {}

--- Binds entry `e` and remembers the mapping as `maparg` then reports
--- it, which is what "still ours" is checked against later.
local function set(bufnr, mode, lhs, e)
  vim.keymap.set(mode, lhs, e.rhs, vim.tbl_extend("force", {
    buffer = bufnr,
    nowait = true,
    silent = true,
  }, e.opts or {}))
  e.seen = vim.fn.maparg(lhs, mode, false, true)
end

--- Whether the mapping in effect for `lhs` here is entry `e`'s. Anything
--- else -- a plugin that mapped the key after we did -- is not ours to
--- move.
local function is(mode, lhs, e)
  local m = vim.fn.maparg(lhs, mode, false, true)
  return m.buffer == 1 and e.seen ~= nil
    and m.callback == e.seen.callback and m.rhs == e.seen.rhs
end

--- Applies `mappings` (a list of `{ lhs =, rhs =, opts = }`) to `bufnr`.
--- Returns a handle for restore().
---
--- Only a mapping that was already buffer-local to THIS buffer is worth
--- keeping. `maparg` reports the mapping in EFFECT, so a global one comes
--- back here too -- and putting that one "back" would re-create it
--- globally while our buffer-local mapping still shadowed it, leaving the
--- buffer permanently bound to us. A global mapping needs nothing doing:
--- deleting ours re-exposes it.
function M.apply(bufnr, mode, mappings)
  local token = { lhs = {} }
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return token
  end
  held[bufnr] = held[bufnr] or {}
  held[bufnr][mode] = held[bufnr][mode] or {}
  local per = held[bufnr][mode]
  -- maparg and mapset both read and write the CURRENT buffer's mappings,
  -- so both have to run with the target buffer current.
  vim.api.nvim_buf_call(bufnr, function()
    for _, m in ipairs(mappings) do
      if m.lhs and m.lhs ~= "" then
        local s = per[m.lhs]
        if not s then
          local prev = vim.fn.maparg(m.lhs, mode, false, true)
          s = {
            own = (prev.lhs and prev.lhs ~= "" and prev.buffer == 1) and prev or false,
            stack = {},
          }
          per[m.lhs] = s
        end
        -- An lhs listed twice by one lender: the later one is in effect.
        for i = #s.stack, 1, -1 do
          if s.stack[i].token == token then
            table.remove(s.stack, i)
          end
        end
        local e = { token = token, rhs = m.rhs, opts = m.opts }
        table.insert(s.stack, e)
        set(bufnr, mode, m.lhs, e)
        token.lhs[m.lhs] = true
      end
    end
  end)
  return token
end

--- Gives back what apply() took: this lender's keys only. A key another
--- lender still holds goes to the newest of them; one nobody holds goes
--- back to the buffer's own mapping, or to none.
function M.restore(bufnr, mode, token)
  if not token or not token.lhs then
    return
  end
  local per = held[bufnr] and held[bufnr][mode]
  if not per then
    return
  end
  if not vim.api.nvim_buf_is_valid(bufnr) then
    held[bufnr] = nil
    return
  end
  vim.api.nvim_buf_call(bufnr, function()
    for lhs in pairs(token.lhs) do
      local s = per[lhs]
      if s then
        local top = s.stack[#s.stack]
        -- Only where the mapping in effect is the one being given back:
        -- below the top nothing on screen changes, and a mapping someone
        -- else put over ours is theirs.
        local in_effect = top and top.token == token and is(mode, lhs, top)
        for i = #s.stack, 1, -1 do
          if s.stack[i].token == token then
            table.remove(s.stack, i)
          end
        end
        if in_effect then
          local nxt = s.stack[#s.stack]
          if nxt then
            set(bufnr, mode, lhs, nxt)
          else
            pcall(vim.keymap.del, mode, lhs, { buffer = bufnr })
            if s.own then
              pcall(vim.fn.mapset, mode, false, s.own)
            end
          end
        end
        if #s.stack == 0 then
          per[lhs] = nil
        end
      end
    end
  end)
  token.lhs = {}
end

--- The mapping `lhs` would have here without this lender: the lender
--- under it, else the buffer's own from before any lender, else nil.
--- For a key borrowed on some rows only, which falls through to it on
--- the others.
function M.below(bufnr, mode, token, lhs)
  local s = held[bufnr] and held[bufnr][mode] and held[bufnr][mode][lhs]
  if not s then
    return nil
  end
  for i = #s.stack, 1, -1 do
    if s.stack[i].token == token then
      for j = i - 1, 1, -1 do
        if s.stack[j].seen then
          return s.stack[j].seen
        end
      end
      break
    end
  end
  return s.own or nil
end

return M
