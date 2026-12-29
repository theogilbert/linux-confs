-- What a buffer shows: the file behind it, which of its lines, at which
-- commit. A plugin that draws a file in a buffer of its own -- a reader,
-- a commit's copy, the old side of a diff -- says so here, and a plugin
-- that acts on "the file under the cursor" asks here, neither knowing
-- the other.
--
-- A resolver is `fn(buf, first, last)`, returning nil for a buffer that
-- is not its own, else what the buffer shows of lines `first`-`last`
-- (1-based, inclusive):
--
--   path      the file, absolute, where it is in the working tree
--   first     its lines shown, as the file numbers them; nil where the
--   last      rows shown are none of the file's (padding)
--   rev       the commit it is at; nil for the working tree
--   change    on the old side of what one commit did: that commit,
--             `rev` being the parent it is compared with. nil for
--             anything else, a commit's own copy of the file included
--   root      the repository's root, where it is known
--   buf       a buffer holding the file as it is at `rev`, numbered as
--             the file is, where there is one; nil where its text has
--             to be read from git
--   editable  `buf` is the file itself: an edit there is an edit of
--             the file
--
-- A resolver may hand off to another: render's reader of a commit's
-- copy answers with the copy's buffer, and `of` asks again about that.

local M = {}

local resolvers = {}

--- Adds resolver `fn` as `name`, in place of one of that name.
function M.register(name, fn)
  for _, r in ipairs(resolvers) do
    if r.name == name then
      r.fn = fn
      return
    end
  end
  table.insert(resolvers, { name = name, fn = fn })
end

function M.unregister(name)
  for i, r in ipairs(resolvers) do
    if r.name == name then
      table.remove(resolvers, i)
      return
    end
  end
end

-- What a buffer no resolver claims shows: itself.
local function plain(buf, first, last)
  local name = vim.api.nvim_buf_get_name(buf)
  local file = vim.bo[buf].buftype == "" and name ~= ""
  return {
    path = name ~= "" and vim.fs.normalize(vim.fn.fnamemodify(name, ":p")) or nil,
    first = first,
    last = last,
    buf = buf,
    editable = file and vim.bo[buf].modifiable,
  }
end

--- What `buf` (0 for the current) shows of its lines `first`-`last`
--- (the cursor's line by default). Never nil: a buffer no resolver
--- claims is itself, its `path` nil where it has no name.
--- `opts.hops` -- how many hand-offs to follow (4)
function M.of(buf, first, last, opts)
  buf = (buf == nil or buf == 0) and vim.api.nvim_get_current_buf() or buf
  if not first then
    first = vim.api.nvim_get_current_buf() == buf and vim.fn.line(".") or 1
  end
  last = last or first
  local hops = (opts and opts.hops) or 4
  for _, r in ipairs(resolvers) do
    local ok, info = pcall(r.fn, buf, first, last)
    if ok and info then
      -- Handed off to another buffer, which may be claimed in turn.
      if info.buf and info.buf ~= buf and hops > 0 and info.first then
        local further = M.of(info.buf, info.first, info.last, { hops = hops - 1 })
        if further.path then
          return further
        end
      end
      return info
    end
  end
  return plain(buf, first, last)
end

return M
