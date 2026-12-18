-- The branches the forge protects, for another plugin to offer.
--
-- A diff view's "compare against" picker wants the branches work lands
-- on -- `main`, `release/2.1` -- and only the forge knows which those
-- are: a protected branch is a setting on the project, not a fact git
-- can see. The default branch is in it too, protected or not.
--
-- Asked of a picker that is about to go up, so the answer from last
-- time is written down and handed out at once; the forge is still
-- asked, once per editor session, and what it says goes back to disk
-- for next time. Protection is changed about as often as a project is
-- reorganised, so the copy on disk is almost always the answer.
--
-- Read off `repository/branches` rather than `protected_branches`: the
-- second names patterns (`release/*`) and may be refused to anybody
-- below maintainer, while every branch on the first says whether it is
-- protected, to anybody who can read the project.

local config = require("nemeton.config")
local glab = require("nemeton.glab")
local jsonfile = require("common.store")

local M = {}

-- root -> names, as last heard (from disk or the forge). nil: not read.
local all = nil
-- root -> true once the forge has been asked this session.
local asked = {}
-- root -> callbacks waiting on the forge, for a root nothing is known of.
local waiting = {}

--- Beside the merge requests `seen.lua` keeps, so that one setting
--- moves both and one directory is deleted to forget both.
function M.path()
  local seen = require("nemeton.seen").path()
  return seen and (vim.fn.fnamemodify(seen, ":h") .. "/protected-branches.json") or nil
end

local function load()
  if all then
    return all
  end
  all = {}
  if not config.list.remember then
    return all
  end
  for root, names in pairs(jsonfile.read(M.path(), { luanil = true })) do
    if type(names) == "table" and vim.uv.fs_stat(root) then
      all[root] = vim.tbl_filter(function(n)
        return type(n) == "string"
      end, names)
    end
  end
  return all
end

local function save()
  if config.list.remember and M.path() then
    jsonfile.write(M.path(), all or {})
  end
end

--- The protected and default branches out of `repository/branches`,
--- the default first and the rest in the forge's (alphabetical) order.
function M.of(branches)
  local first, rest = {}, {}
  for _, b in ipairs(type(branches) == "table" and branches or {}) do
    if type(b) == "table" and type(b.name) == "string" then
      if b.default then
        table.insert(first, b.name)
      elseif b.protected then
        table.insert(rest, b.name)
      end
    end
  end
  return vim.list_extend(first, rest)
end

local function ask(root)
  if asked[root] then
    return
  end
  asked[root] = true
  glab.protected_branches(root, function(branches)
    local cbs = waiting[root] or {}
    waiting[root] = nil
    if branches then
      load()[root] = M.of(branches)
      save()
    end
    for _, cb in ipairs(cbs) do
      cb(load()[root] or {})
    end
  end)
end

--- `cb(names)` -- at once where they are known, after the forge
--- answers where they are not, `{}` where it does not. `root` is the
--- repository's top level.
function M.get(root, cb)
  local known = load()[root]
  if known then
    cb(known)
    ask(root)
    return
  end
  if asked[root] and not waiting[root] then
    -- Asked already this session, and nothing came of it.
    cb({})
    return
  end
  waiting[root] = waiting[root] or {}
  table.insert(waiting[root], cb)
  ask(root)
end

--- For the tests.
function M.reset()
  all, asked, waiting = nil, {}, {}
end

return M
