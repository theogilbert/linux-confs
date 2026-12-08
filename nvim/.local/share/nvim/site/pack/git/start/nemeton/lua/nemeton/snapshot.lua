-- The review of a merge request as the forge last answered it, on disk.
--
-- An editor started on the branch of a merge request opens its review
-- by itself (`nemeton.resume`), and until this it opened it on the
-- forge's answer: five calls and a diff, a second or several, with the
-- gutter empty in the meantime and the first `]m` a key that did
-- nothing. What it is drawn from is written down here instead, as the
-- payloads came, and drawn from the moment the editor is up; the forge
-- is asked all the same, and what it says replaces every table of it.
--
-- One file per merge request, under a directory per repository, beside
-- `merge-requests.json`: what `seen.lua` knows to be open is the only
-- thing ever read back, and a repository it forgets is one `rm -r`.
-- Written when a review has opened, when its diff lands and when the
-- editor quits -- not on every refresh, which is every note posted, and
-- the diff is the largest thing this plugin ever asks for.
--
-- Unlike `merge-requests.json` this is what people wrote, and so is
-- 0600 in a 0700 directory, like the composer's leftovers. Nothing in
-- it is a credential.

local config = require("nemeton.config")
local jsonfile = require("common.store")

local M = {}

-- What a file of an older shape is: not read, and overwritten by the
-- next write.
local VERSION = 1

local function enabled()
  return config.list.remember and config.list.resume and config.list.cache_review
end

--- The directory of `root`'s, or nil without a state directory.
function M.dir(root)
  local seen = require("nemeton.seen").path()
  local base = seen and seen:match("^(.*)/[^/]+$")
  if not (base and root) then
    return nil
  end
  return ("%s/reviews/%s"):format(base, vim.fn.sha256(root):sub(1, 16))
end

local function file(root, iid)
  local dir = M.dir(root)
  return dir and ("%s/%d.json"):format(dir, iid), dir
end

--- `review` is the open review (`session.current`): what is kept is the
--- payloads it was built from (`review.raw`) and the facts that came
--- with them, which is everything `session.open` needs to build it again.
function M.write(review)
  if not (enabled() and type(review) == "table" and review.raw and review.raw.mr) then
    return
  end
  local path = file(review.root, review.iid)
  if not path then
    return
  end
  -- The reactions are keyed by note id, which JSON would have to make
  -- an array a million entries long of.
  local reactions = {}
  for id, list in pairs(review.reactions or {}) do
    table.insert(reactions, { id = id, list = list })
  end
  local data = {
    version = VERSION,
    root = review.root,
    mr = review.raw.mr,
    discussions = review.raw.discussions,
    draft_notes = review.raw.draft_notes,
    changes = review.raw.changes,
    versions = review.versions,
    me = review.me,
    reactions = reactions,
    approvals = review.approvals,
  }
  -- Written aside and moved into place (common.store). A payload JSON
  -- cannot hold is a review opened the slow way next time, which is what
  -- it was before there was a file.
  if not jsonfile.write(path, data) then
    require("nemeton.log").note("review not kept: " .. path)
  end
end

--- What `M.write` kept of `iid` in `root`, or nil. Only one that is
--- still the merge request on `branch`: a snapshot from before the
--- branch was given to another one is not this review.
function M.read(root, iid, branch)
  if not enabled() then
    return nil
  end
  local path = file(root, iid)
  local snap = jsonfile.read(path, { luanil = true })
  if
    not (snap.version == VERSION and snap.root == root)
    or type(snap.mr) ~= "table"
    or snap.mr.iid ~= iid
    or (branch and snap.mr.source_branch ~= branch)
  then
    return nil
  end
  local reactions = {}
  for _, one in ipairs(snap.reactions or {}) do
    if type(one) == "table" and one.id then
      reactions[one.id] = one.list
    end
  end
  snap.reactions = reactions
  return snap
end

-- A list, as the forge last answered it, for the queue to come up on
-- while it is asked again (`list.cache`). The first page only: it is
-- what is on the screen when the window opens, and the rest is asked
-- for a key at a time.
local function list_file(root, asking)
  local dir = M.dir(root)
  return dir and asking and ("%s/list-%s.json"):format(dir, asking:gsub("[^%w]", "-"))
end

--- Keeps `mrs`, what the forge listed for `asking` in `root`.
function M.write_list(root, asking, mrs)
  local path = config.list.cache and type(mrs) == "table" and list_file(root, asking)
  if path and not jsonfile.write(path, { version = VERSION, root = root, mrs = mrs }) then
    require("nemeton.log").note("list not kept: " .. path)
  end
end

--- What `M.write_list` kept for `asking` in `root`, or nil.
function M.read_list(root, asking)
  local path = config.list.cache and list_file(root, asking)
  if not path then
    return nil
  end
  local kept = jsonfile.read(path, { luanil = true })
  if not (kept.version == VERSION and kept.root == root and type(kept.mrs) == "table") then
    return nil
  end
  return #kept.mrs > 0 and kept.mrs or nil
end

--- Forgets one: a merge request merged or closed, or moved off its
--- branch, is one no editor will be started on the review of.
function M.drop(root, iid)
  local path = root and iid and file(root, iid)
  if path then
    os.remove(path)
  end
end

-- The merge requests you are in, across the forge, as they were last
-- found (`list.cache_involved`): the rows, your part in each, and when
-- each was last pointed at you. One file per place it is asked from --
-- a repository, or a host where there is none -- since that is what
-- says which forge and whose token.
local function involved_file(where)
  local seen = require("nemeton.seen").path()
  local base = seen and seen:match("^(.*)/[^/]+$")
  local key = where and (where.root or (where.host and "host:" .. where.host))
  return base and key and ("%s/involved/%s.json"):format(base, vim.fn.sha256(key):sub(1, 16))
end

--- Keeps `found` (a list of `{ mr, why }`), `facts` (a list of `{ id,
--- facts }`), `dates` and `me`, all of what the window draws.
function M.write_involved(where, kept)
  local path = config.list.cache_involved and involved_file(where)
  if not path then
    return
  end
  local data = vim.tbl_extend("force", kept, { version = VERSION, key = where.root or where.host })
  if not jsonfile.write(path, data) then
    require("nemeton.log").note("involved not kept: " .. path)
  end
end

--- What `M.write_involved` kept for `where`, or nil.
function M.read_involved(where)
  local path = config.list.cache_involved and involved_file(where)
  if not path then
    return nil
  end
  local kept = jsonfile.read(path, { luanil = true })
  if
    not (kept.version == VERSION and kept.key == (where.root or where.host))
    or not vim.islist(kept.found)
    or #kept.found == 0
  then
    return nil
  end
  return kept
end

--- ...and every one of a repository that is gone.
function M.drop_all(root)
  local dir = M.dir(root)
  if dir and vim.uv.fs_stat(dir) then
    vim.fn.delete(dir, "rf")
  end
end

return M
