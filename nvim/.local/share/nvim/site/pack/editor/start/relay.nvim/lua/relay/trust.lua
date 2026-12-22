-- Whether the project may be handed to an agent: the first time in each
-- one, as claude asks in a terminal. Run with `-p`, claude skips that
-- question and loads what the folder holds for it -- settings, hooks,
-- MCP servers -- as trusted; relay asks it instead.
--
-- A folder is trusted where it, or a folder above it, is: in relay's
-- own list (`stdpath("state")/relay/trusted.json`), or in claude's, as
-- accepted in its terminal dialog.
local config = require("relay.config")

local M = {}

local function store_path()
  return require("common.store").path("relay", "trusted.json", "state")
end

-- The folder asked about: nvim's working directory.
local function folder()
  return vim.fn.getcwd()
end

-- `dir` and each folder above it, the root last.
local function upward(dir)
  local out = { dir }
  for parent in vim.fs.parents(dir) do
    table.insert(out, parent)
  end
  return out
end

-- The folders claude's own dialog was accepted for, in its
-- `.claude.json` (under `$CLAUDE_CONFIG_DIR` where that is set).
local function claude_trusted()
  local base = vim.env.CLAUDE_CONFIG_DIR
  local path = base and base ~= "" and (vim.fn.expand(base) .. "/.claude.json")
    or (vim.fn.expand("~") .. "/.claude.json")
  local projects = require("common.store").read(path).projects
  local out = {}
  if type(projects) == "table" then
    for dir, p in pairs(projects) do
      if type(p) == "table" and p.hasTrustDialogAccepted == true then
        out[dir] = true
      end
    end
  end
  return out
end

--- Whether `dir` (nvim's working directory by default) is trusted, or
--- the question is turned off (`config.trust` false).
function M.trusted(dir)
  if not config.trust then
    return true
  end
  dir = dir or folder()
  local own = require("common.store").read(store_path()).folders or {}
  local claude
  for _, d in ipairs(upward(dir)) do
    if own[d] then
      return true
    end
    claude = claude or claude_trusted()
    if claude[d] then
      return true
    end
  end
  return false
end

--- Puts `dir` in relay's list.
function M.trust(dir)
  local path = store_path()
  local data = require("common.store").read(path)
  data.folders = type(data.folders) == "table" and data.folders or {}
  data.folders[dir] = true
  require("common.store").write(path, data)
end

-- The question open, and what waits on its answer.
local waiting = nil

--- `fn()` once the working directory is trusted: at once where it is,
--- else after asking; not at all where the user says no.
function M.ensure(fn)
  local dir = folder()
  if M.trusted(dir) then
    return fn()
  end
  if waiting then
    return table.insert(waiting, fn)
  end
  waiting = { fn }
  require("common.confirm").ask(
    "Do you trust the files in this folder? The agent may read, edit and run them, "
      .. "and load the settings, hooks and MCP servers the folder sets for it.",
    function(choice)
      local fns = waiting or {}
      waiting = nil
      if choice ~= 2 then
        return vim.notify("relay: not trusted, nothing sent", vim.log.levels.WARN)
      end
      M.trust(dir)
      for _, f in ipairs(fns) do
        f()
      end
    end,
    {
      title = " relay ",
      detail = { { { dir, "Directory" } } },
      wrap = true,
      choices = { "&No, nothing sent", "&Yes, trust it" },
    }
  )
end

--- Why an agent was not started: nil where the folder is trusted.
function M.refusal()
  if M.trusted() then
    return nil
  end
  return ("%s is not trusted yet: send a message to be asked"):format(folder())
end

return M
