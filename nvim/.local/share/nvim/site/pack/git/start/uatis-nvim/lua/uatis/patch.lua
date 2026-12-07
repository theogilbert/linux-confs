-- Unified diff parser. Turns raw `git diff` / `git show` text into:
--
--   { { path, old_path, status = "M"|"A"|"D"|"R", binary, added, removed,
--       hunks = { { old_start, old_count, new_start, new_count, lines } } } }
--
-- `lines` keeps the raw " "/"+"/"-" prefixes verbatim -- the prefix is what
-- tells added, removed and context apart, so stripping it here would throw
-- away the only signal.
--
-- Handles renames, binary files (a hunk-less stub entry rather than a
-- crash), mode-only changes (no hunks, status stays "M") and an empty
-- patch (an empty result table).

local M = {}

local function new_file(path)
  return {
    path = path,
    old_path = nil,
    status = "M",
    binary = false,
    added = 0,
    removed = 0,
    hunks = {},
  }
end

-- ------------------------------------------------------------------
-- Paths
-- ------------------------------------------------------------------

local ESCAPES = { a = "\a", b = "\b", t = "\t", n = "\n", v = "\v", f = "\f",
  r = "\r", ['"'] = '"', ["\\"] = "\\" }

--- A C-quoted path at the start of `s` -- how git prints a name holding
--- a `"`, a backslash or a control character, whatever `core.quotepath`
--- says -- read back to the bytes it stands for. Returns the path and
--- what follows the closing quote, or nil where `s` is not one.
local function unquote(s)
  if s:sub(1, 1) ~= '"' then
    return nil
  end
  local out, i = {}, 2
  while i <= #s do
    local c = s:sub(i, i)
    if c == '"' then
      return table.concat(out), s:sub(i + 1)
    elseif c == "\\" then
      local oct = s:match("^[0-7][0-7][0-7]", i + 1)
      if oct then
        table.insert(out, string.char(tonumber(oct, 8)))
        i = i + 4
      else
        local e = s:sub(i + 1, i + 1)
        table.insert(out, ESCAPES[e] or e)
        i = i + 2
      end
    else
      table.insert(out, c)
      i = i + 1
    end
  end
  return nil
end

--- A path as git prints it on a `---`/`+++`/`rename` line: quoted or
--- bare, `prefix` taken off, and the tab git appends after a name with
--- a space in it dropped. nil for `/dev/null`.
local function path_of(s, prefix)
  s = unquote(s) or s:gsub("\t$", "")
  if s == "/dev/null" then
    return nil
  end
  if prefix and s:sub(1, #prefix) == prefix then
    s = s:sub(#prefix + 1)
  end
  return s
end

--- The two paths of a `diff --git a/<old> b/<new>` header.
---
--- Not a pattern split on " b/": a path may hold " b/" itself (a folder
--- whose name ends in " b"), and the first one found then cut the name
--- in two -- a phantom rename to a file that does not exist. Where
--- neither side is quoted and the two are the same path, which is every
--- header but a rename's, the line is two halves of one length and is
--- cut down the middle. A rename's paths are also on its own `rename
--- from`/`rename to` lines, which overrule what is read here.
local function header(rest)
  local a, after = unquote(rest)
  if a then
    after = after:gsub("^ ", "")
    local b = unquote(after) or after
    return (a:gsub("^a/", "")), (b:gsub("^b/", ""))
  end
  local n = #rest
  if n % 2 == 1 then
    local half = (n - 1) / 2
    local left, right = rest:sub(1, half), rest:sub(half + 2)
    if rest:sub(half + 1, half + 1) == " " and left:sub(1, 2) == "a/"
      and right:sub(1, 2) == "b/" and left:sub(3) == right:sub(3) then
      return left:sub(3), right:sub(3)
    end
  end
  local q = rest:find(' "b/', 1, true)
  if q then
    local b = unquote(rest:sub(q + 1))
    if b then
      return rest:sub(1, q - 1):gsub("^a/", ""), b:sub(3)
    end
  end
  return rest:match("^a/(.-) b/(.*)$")
end

--- Parses every `diff --git` section in `text`. Anything before the first
--- one (a commit header, for instance) is skipped, so raw `git show`
--- output can be passed straight in.
function M.parse(text)
  local files, cur, hunk = {}, nil, nil

  local function flush_hunk()
    if cur and hunk then
      table.insert(cur.hunks, hunk)
      hunk = nil
    end
  end
  local function flush_file()
    flush_hunk()
    if cur then
      table.insert(files, cur)
      cur = nil
    end
  end

  for line in (text .. "\n"):gmatch("([^\n]*)\n") do
    local rest = line:match("^diff %-%-git (.+)$")
    local a, b
    if rest then
      a, b = header(rest)
    end
    if a then
      flush_file()
      cur = new_file(b)
      if a ~= b then
        cur.status = "R"
        cur.old_path = a
      end
    elseif cur then
      local renamed_from = line:match("^rename from (.+)$")
      local renamed_to = line:match("^rename to (.+)$")
      -- Before the first hunk only: with `--unified=0` a removed line
      -- reading `-- x` comes back as `--- x` inside one.
      local minus = not hunk and #cur.hunks == 0 and line:match("^%-%-%- (.+)$")
      local plus = not hunk and #cur.hunks == 0 and line:match("^%+%+%+ (.+)$")
      if renamed_from then
        cur.status = "R"
        cur.old_path = path_of(renamed_from)
      elseif renamed_to then
        cur.path = path_of(renamed_to)
      elseif minus then
        local p = path_of(minus, "a/")
        if p and cur.status == "R" then
          cur.old_path = p
        end
      elseif plus then
        local p = path_of(plus, "b/")
        if p then
          cur.path = p
        end
      elseif line:match("^new file mode") then
        cur.status = "A"
      elseif line:match("^deleted file mode") then
        cur.status = "D"
      elseif line:match("^Binary files .* differ$") then
        cur.binary = true
      else
        local os_, oc, ns, nc = line:match("^@@ %-(%d+),?(%d*) %+(%d+),?(%d*) @@")
        if os_ then
          flush_hunk()
          hunk = {
            old_start = tonumber(os_),
            old_count = oc ~= "" and tonumber(oc) or 1,
            new_start = tonumber(ns),
            new_count = nc ~= "" and tonumber(nc) or 1,
            lines = {},
          }
        elseif hunk then
          local c = line:sub(1, 1)
          if c == " " or c == "+" or c == "-" then
            table.insert(hunk.lines, line)
            if c == "+" then
              cur.added = cur.added + 1
            elseif c == "-" then
              cur.removed = cur.removed + 1
            end
          end
        end
      end
    end
  end
  flush_file()
  return files
end

--- Total added/removed across a parsed file list.
function M.total(files)
  local added, removed = 0, 0
  for _, f in ipairs(files) do
    added = added + f.added
    removed = removed + f.removed
  end
  return added, removed
end

--- Looks a file up by either side of a rename -- callers know the path
--- under one revision and may be asking about the other.
function M.find(files, path)
  for _, f in ipairs(files) do
    if f.path == path or f.old_path == path then
      return f
    end
  end
  return nil
end

return M
