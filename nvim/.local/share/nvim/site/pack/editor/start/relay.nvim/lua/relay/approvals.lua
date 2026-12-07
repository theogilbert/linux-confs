-- What copilot approves by itself in this project: the answers to its
-- own "don't ask again in this repo" prompts, kept per folder in
-- `~/.copilot/permissions-config.json`. Copilot runs these without
-- asking relay, so relay's mode does not hold for them; it has no
-- command that lists them, so they are read from that file. Its format
-- is copilot's and undocumented: anything not understood is left out.
local config = require("relay.config")

local M = {}

--- copilot's file of saved approvals.
function M.path()
  local home = vim.env.COPILOT_HOME
  if not home or home == "" then
    home = vim.fn.expand("~/.copilot")
  end
  return home .. "/permissions-config.json"
end

--- Whether the configured backend is copilot over ACP, whose approvals
--- these are.
function M.applies()
  local backend = config.backends[require("relay.backend").current()] or {}
  local session = backend.session
  if type(session) ~= "table" or session.kind ~= "acp" or not session.cmd then
    return false
  end
  return vim.fn.fnamemodify(session.cmd[1] or "", ":t") == "copilot"
end

-- How each kind of approval reads.
local KINDS = {
  commands = "commands",
  write = "file writes",
  read = "file reads",
  url = "URLs",
  urls = "URLs",
  memory = "memories",
}

-- An approval as a line, `commands: printf, git push`, and how many
-- things it allows; nil for one not understood.
local function describe(a)
  if type(a) ~= "table" or type(a.kind) ~= "string" then
    return nil
  end
  local what = {}
  for key, v in pairs(a) do
    if key ~= "kind" then
      if type(v) == "string" then
        table.insert(what, v)
      elseif type(v) == "table" then
        for _, item in ipairs(v) do
          if type(item) == "string" then
            table.insert(what, item)
          end
        end
      end
    end
  end
  table.sort(what)
  local name = KINDS[a.kind] or a.kind
  if #what == 0 then
    return ("%s: all"):format(name), 1
  end
  return ("%s: %s"):format(name, table.concat(what, ", ")), #what
end

local cache = { mtime = nil, cwd = nil, list = nil }

--- The approvals that hold in `cwd` (nvim's by default): those saved
--- for it or a folder above it. `{ location, text, count }` each.
function M.list(cwd)
  cwd = cwd or vim.fn.getcwd()
  local stat = vim.uv.fs_stat(M.path())
  if not stat then
    return {}
  end
  local mtime = stat.mtime.sec .. "." .. stat.mtime.nsec
  if cache.mtime == mtime and cache.cwd == cwd then
    return cache.list
  end
  local data = require("common.store").read(M.path(), { luanil = true })
  local out = {}
  local locations = type(data.locations) == "table" and data.locations or {}
  for location, entry in pairs(locations) do
    local loc = tostring(location):gsub("/+$", "")
    if cwd == loc or vim.startswith(cwd, loc .. "/") then
      local approvals = type(entry) == "table" and entry.tool_approvals or nil
      for _, a in ipairs(type(approvals) == "table" and approvals or {}) do
        local text, count = describe(a)
        if text then
          table.insert(out, { location = loc, text = text, count = count })
        end
      end
    end
  end
  table.sort(out, function(a, b)
    return a.location .. a.text < b.location .. b.text
  end)
  cache = { mtime = mtime, cwd = cwd, list = out }
  return out
end

--- How many things copilot allows by itself here: 0 where it is not
--- the backend.
function M.count()
  if not M.applies() then
    return 0
  end
  local n = 0
  for _, a in ipairs(M.list()) do
    n = n + a.count
  end
  return n
end

-- Clears them the way copilot does: its `/reset-allowed-tools`, on the
-- conversation's agent where one runs, else on one started for it.
-- `cb(err)`.
local function reset(cb)
  local th = require("relay.answer").current_thread()
  local agent = th and th:alive() and th.agent or nil
  local started = false
  if not agent then
    local err
    agent, err = require("relay.session").open()
    if not agent then
      return cb(err)
    end
    started = true
  end
  agent:on_ready(function(err)
    if err then
      if started then
        agent:close()
      end
      return cb(err)
    end
    agent:command("/reset-allowed-tools", function(err2, said)
      if started then
        agent:close()
      end
      if not err2 and said and said:find("Failed to run", 1, true) then
        err2 = said
      end
      cb(err2)
    end)
  end)
end

--- A float listing them, with keys to open copilot's file and to clear
--- them.
function M.show()
  if not M.applies() then
    return require("common.notify").new("relay").info("only copilot keeps approvals of its own")
  end
  local list = M.list()
  if #list == 0 then
    return require("common.notify")
      .new("relay")
      .info("copilot has no approvals saved for this project: it asks relay about everything")
  end
  local lines = {
    "copilot runs these here without asking relay,",
    "whatever the conversation's mode:",
    "",
  }
  local at
  for _, a in ipairs(list) do
    if a.location ~= at then
      at = a.location
      table.insert(lines, vim.fn.fnamemodify(at, ":~"))
    end
    table.insert(lines, "  " .. a.text)
  end
  vim.list_extend(lines, {
    "",
    "From " .. vim.fn.fnamemodify(M.path(), ":~"),
    "o  open that file    R  clear them (/reset-allowed-tools)    q  close",
  })
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"
  local width = 0
  for _, l in ipairs(lines) do
    width = math.max(width, vim.fn.strdisplaywidth(l))
  end
  local win = require("common.float").open(buf, {
    width = width + 2,
    height = #lines,
    title = " copilot's own approvals ",
  })
  local function close()
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
  end
  local function map(key, fn)
    vim.keymap.set("n", key, fn, { buffer = buf, nowait = true, silent = true })
  end
  map("q", close)
  map("<Esc>", close)
  map("o", function()
    close()
    vim.cmd.tabedit(vim.fn.fnameescape(M.path()))
  end)
  map("R", function()
    close()
    require("common.pick").confirm(
      "Clear copilot's approvals for this project? It also clears what was approved in the "
        .. "conversation's session.",
      function()
        reset(function(err)
          local notify = require("common.notify").new("relay")
          if err then
            return notify.error("could not clear copilot's approvals: " .. err)
          end
          notify.info("copilot's approvals for this project cleared: it asks relay again")
          require("relay.session").changed()
        end)
      end,
      { yes = "&Clear", title = " relay " }
    )
  end)
  return win
end

return M
