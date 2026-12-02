-- A user's `setup()` table folded into a plugin's defaults, the same
-- way in every plugin.
--
-- In place, since every module of a plugin holds the table it required
-- at load time and a replaced one would leave them reading the old.
-- Tables are merged key by key; a list is replaced whole -- a user who
-- writes `{ "trunk" }` means that list, not it appended to the default.
-- A key the defaults do not have is a typo: warned about, so it does
-- not pass for a setting that silently did nothing, and left out.

local M = {}

local function set_of(paths)
  local out = {}
  for _, p in ipairs(paths or {}) do
    out[p] = true
  end
  return out
end

--- Folds `from` into `into`, in place, and returns `into`.
---
--- `opts.name`     -- the plugin, for its warnings; without it, none,
---                    and an unknown key is taken like any other
--- `opts.optional` -- dotted paths of options whose default is nil, and
---                    so absent from `into`: `{ "diff.graph_limit" }`
--- `opts.open`     -- dotted paths of tables whose keys are the user's
---                    own (a map of names to settings): merged, never
---                    warned about. One whose default is empty is
---                    replaced by the user's whole.
function M.merge(into, from, opts)
  opts = opts or {}
  local optional, open = set_of(opts.optional), set_of(opts.open)
  local log = opts.name and require("common.notify").new(opts.name)

  local function fold(dst, src, prefix, quiet)
    for k, v in pairs(src) do
      local path = prefix and (prefix .. "." .. tostring(k)) or tostring(k)
      local cur = dst[k]
      if cur == nil and log and not quiet and not optional[path] then
        log.warn(("unknown option '%s'"):format(path))
      -- By the default's shape rather than the value's: `{}` given for a
      -- table of settings changes none of them, where taken for a list
      -- it would remove every one.
      elseif type(v) == "table" and type(cur) == "table" and not vim.islist(cur) then
        fold(cur, v, path, quiet or open[path])
      else
        dst[k] = v
      end
    end
  end

  if from ~= nil then
    fold(into, from, nil, false)
  end
  return into
end

return M
