-- What a request knows about the editor: the file, the selection, the
-- code around it and the diagnostics on it.
local config = require("relay.config")

local M = {}

local severity = { "error", "warning", "info", "hint" }

-- Node types that are a unit of code someone asks about, in any of the
-- grammars: a function, a method, a class and its kin.
local SCOPES = { "function", "method", "class", "struct", "impl", "interface", "trait", "enum" }

local function is_scope(kind)
  for _, word in ipairs(SCOPES) do
    if kind:find(word, 1, true) and not kind:find("call", 1, true) then
      return true
    end
  end
  return false
end

-- The smallest function, method or class around lines `first`-`last`
-- (1-based), as `{ first, last, kind }`; nil without a parser, outside
-- any, or where it is longer than `most` lines -- a class of a thousand
-- lines is not "the code around it".
local function scope_of(buf, first, last, most)
  local ok, parser = pcall(vim.treesitter.get_parser, buf)
  if not ok or not parser then
    return nil
  end
  local tree = parser:parse()[1]
  if not tree then
    return nil
  end
  local line = vim.api.nvim_buf_get_lines(buf, first - 1, first, false)[1] or ""
  local tail = vim.api.nvim_buf_get_lines(buf, last - 1, last, false)[1] or ""
  local col = #(line:match("^%s*") or "")
  local node = tree:root():named_descendant_for_range(first - 1, col, last - 1, #tail)
  while node do
    local s, _, e = node:range()
    if is_scope(node:type()) and s <= first - 1 and e >= last - 1 then
      if e - s + 1 > most then
        return nil
      end
      return { s + 1, e + 1, node:type() }
    end
    node = node:parent()
  end
end

-- At most this many lines of changes are sent.
local DIFF_LINES = 40

-- What changed since the last commit on lines `lo`-`hi` of `buf` (as
-- it is now, unsaved changes too), widened by `config.context.diff`:
-- the lines of a diff, `@@ line N @@` before each change; nil where
-- nothing did, or the file is not in a git repository.
local function changes(buf, lines, lo, hi)
  local around = config.context.diff
  local name = vim.api.nvim_buf_get_name(buf)
  if not around or name == "" or vim.fn.executable("git") == 0 then
    return nil
  end
  local ok, res = pcall(function()
    return vim
      .system({
        "git",
        "-C",
        vim.fn.fnamemodify(name, ":h"),
        "show",
        "HEAD:./" .. vim.fn.fnamemodify(name, ":t"),
      }, { text = true })
      :wait(2000)
  end)
  if not ok or res.code ~= 0 then
    return nil
  end
  local now = table.concat(lines, "\n") .. "\n"
  local diff = (vim.text and vim.text.diff) or vim.diff
  local hunks = diff(res.stdout or "", now, { result_type = "indices" })
  local old = vim.split(res.stdout or "", "\n", { plain = true })
  lo, hi = lo - around, hi + around
  local out, cut = {}, false
  for _, h in ipairs(hunks or {}) do
    local a_start, a_count, b_start, b_count = h[1], h[2], h[3], h[4]
    local first, last = b_start, math.max(b_start, b_start + b_count - 1)
    if last >= lo and first <= hi then
      local hunk = { ("@@ line %d @@"):format(math.max(b_start, 1)) }
      for i = a_start, a_start + a_count - 1 do
        table.insert(hunk, "-" .. (old[i] or ""))
      end
      for i = b_start, b_start + b_count - 1 do
        table.insert(hunk, "+" .. (lines[i] or ""))
      end
      if #out + #hunk > DIFF_LINES then
        vim.list_extend(out, vim.list_slice(hunk, 1, DIFF_LINES - #out))
        cut = true
        break
      end
      vim.list_extend(out, hunk)
    end
  end
  if #out == 0 then
    return nil
  end
  if cut then
    table.insert(out, "… (more changes, not shown)")
  end
  return out
end

-- `range` is `{ first, last }` (1-based, inclusive) or nil for none;
-- `cursor` is the line to centre on when there is no range.
-- `opts.near`: with a range, only the code around it, whatever the
-- file's length -- for an agent that can read the rest itself.
function M.gather(buf, range, cursor, opts)
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local name = vim.api.nvim_buf_get_name(buf)
  local ctx = {
    buf = buf,
    path = name ~= "" and vim.fn.fnamemodify(name, ":.") or "[No Name]",
    filetype = vim.bo[buf].filetype,
    total = #lines,
    range = range,
    cursor = cursor,
  }

  local focus = range or { cursor or 1, cursor or 1 }
  local first, last = 1, #lines
  local kind
  if #lines > config.context.max_file_lines or (range and opts and opts.near) then
    local scope = config.context.scope
      and scope_of(buf, focus[1], focus[2], config.context.max_file_lines)
    if scope then
      first, last, kind = scope[1], scope[2], scope[3]
    else
      first = math.max(1, focus[1] - config.context.around)
      last = math.min(#lines, focus[2] + config.context.around)
    end
  end
  ctx.window =
    { first = first, last = last, lines = vim.list_slice(lines, first, last), scope = kind }
  if range then
    ctx.selection = vim.list_slice(lines, range[1], range[2])
  end

  -- On the selection when there is one, else on what is sent.
  local lo, hi = first, last
  if range then
    lo, hi = range[1], range[2]
  end
  ctx.diagnostics = {}
  for _, d in ipairs(vim.diagnostic.get(buf)) do
    local line = d.lnum + 1
    if line >= lo and line <= hi then
      table.insert(ctx.diagnostics, {
        line = line,
        severity = severity[d.severity] or "info",
        message = d.message,
        source = d.source,
      })
    end
  end
  table.sort(ctx.diagnostics, function(a, b)
    return a.line < b.line
  end)
  ctx.changes = changes(buf, lines, focus[1], focus[2])
  return ctx
end

return M
