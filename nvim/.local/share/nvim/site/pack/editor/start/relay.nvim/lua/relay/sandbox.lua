-- Claude Code's sandbox for its commands, as its `/sandbox` sets it,
-- which `-p` does not offer: the mode picked written to the project's
-- `.claude/settings.local.json`, which claude reads again at its next
-- turn, so that a conversation running, the next one and the user's
-- own claude all have it.
--
--   "auto"  commands sandboxed and run without asking
--           (`autoAllowBashIfSandboxed`), in every mode of relay's
--           but claude's plan and auto, as in claude
--   "on"    commands sandboxed, and asked about as without
--   "off"   no sandbox
local M = {}

M.CHOICES = {
  { id = "auto", name = "Sandbox commands, with auto-allow" },
  { id = "on", name = "Sandbox commands, with regular permissions" },
  { id = "off", name = "No sandbox" },
}

--- Whether the configured backend is Claude Code, which has one.
function M.supported()
  local spec = require("relay.session").spec()
  return spec ~= nil and spec.kind == "stream-json"
end

-- The project claude saves it for: the git repository the working
-- directory is in, or that directory.
local function root()
  local cwd = vim.fn.getcwd()
  return vim.fs.root(cwd, ".git") or cwd
end

--- The file the mode is written to.
function M.file()
  return root() .. "/.claude/settings.local.json"
end

-- Claude's settings, from the least to the most specific: the user's
-- (under the backend's `CLAUDE_CONFIG_DIR`), the project's, its local.
local function files()
  local env = require("relay.backend").env() or {}
  local base = env.CLAUDE_CONFIG_DIR or vim.env.CLAUDE_CONFIG_DIR
  if not base or base == "" then
    base = vim.fn.expand("~/.claude")
  end
  return { base .. "/settings.json", root() .. "/.claude/settings.json", M.file() }
end

-- The settings in `path`, a table, or nil and whether it was there.
local function parse(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  if not ok then
    return nil
  end
  local decoded, settings = pcall(vim.json.decode, table.concat(lines, "\n"))
  return decoded and type(settings) == "table" and settings or nil
end

-- Each file's settings, read again only when it has changed: the status
-- line asks at every redraw.
local cache = {}
local function read(path)
  local st = vim.uv.fs_stat(path)
  if not st then
    cache[path] = nil
    return nil
  end
  local c = cache[path]
  if c and c.mtime == st.mtime.sec and c.nsec == st.mtime.nsec and c.size == st.size then
    return c.settings
  end
  local settings = parse(path)
  cache[path] = { mtime = st.mtime.sec, nsec = st.mtime.nsec, size = st.size, settings = settings }
  return settings
end

--- The mode the settings say, "auto", "on" or "off"; `enabled`, where
--- given, is whether claude says it is on (it may be unavailable).
function M.state(enabled)
  local on, auto = false, false
  for _, path in ipairs(files()) do
    local sandbox = (read(path) or {}).sandbox
    if type(sandbox) == "table" then
      if sandbox.enabled ~= nil then
        on = sandbox.enabled == true
      end
      if sandbox.autoAllowBashIfSandboxed ~= nil then
        auto = sandbox.autoAllowBashIfSandboxed == true
      end
    end
  end
  if enabled ~= nil then
    on = enabled
  end
  return not on and "off" or auto and "auto" or "on"
end

--- What the status line says of it, nil when there is none.
function M.label(enabled)
  if not M.supported() then
    return nil
  end
  local state = M.state(enabled)
  return state == "auto" and "sandbox, auto-allow" or state == "on" and "sandbox" or nil
end

-- `settings` written to `path` as JSON, indented where nvim can.
local function write(path, settings)
  local ok, text = pcall(vim.json.encode, settings, { indent = "  " })
  if not ok then
    text = vim.json.encode(settings)
  end
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  return pcall(vim.fn.writefile, vim.split(text, "\n"), path)
end

--- Puts the project's sandbox in mode `id` ("auto", "on" or "off").
--- The settings already in the file are kept. Nil and why where it
--- could not.
function M.set(id)
  local path = M.file()
  local settings = {}
  if vim.uv.fs_stat(path) then
    settings = parse(path)
    if not settings then
      return nil, path .. " is not valid JSON; left as it is"
    end
  end
  local sandbox = type(settings.sandbox) == "table" and settings.sandbox or {}
  sandbox.enabled = id ~= "off"
  if id ~= "off" then
    sandbox.autoAllowBashIfSandboxed = id == "auto"
  end
  settings.sandbox = sandbox
  local ok, err = write(path, settings)
  if not ok then
    return nil, "could not write " .. path .. ": " .. tostring(err)
  end
  -- What claude said at its last turn is out of date until the next.
  for _, s in ipairs(require("relay.session").all()) do
    if s.info then
      s.info.sandbox = nil
    end
  end
  require("relay.session").changed()
  return true
end

--- `/sandbox [mode]`: mode `name` (an id) set, or picked from claude's
--- choices.
function M.pick(name)
  local notify = require("common.notify").new("relay")
  if not M.supported() then
    return notify.warn(require("relay.backend").current() .. " has no sandbox")
  end
  local function set(choice)
    local ok, err = M.set(choice.id)
    if not ok then
      return notify.warn(err)
    end
    notify.info(
      ("sandbox: %s (%s)"):format(choice.name:lower(), vim.fn.fnamemodify(M.file(), ":~:."))
    )
  end
  name = vim.trim(name or "")
  if name ~= "" then
    for _, c in ipairs(M.CHOICES) do
      if c.id == name then
        return set(c)
      end
    end
    return notify.warn("no sandbox mode " .. name .. " (auto, on or off)")
  end
  local now = M.state()
  require("common.pick").select(M.CHOICES, {
    prompt = "relay: sandbox",
    format = function(c)
      return c.id == now and c.name .. " (current)" or c.name
    end,
  }, function(c)
    if c then
      set(c)
    end
  end)
end

return M
