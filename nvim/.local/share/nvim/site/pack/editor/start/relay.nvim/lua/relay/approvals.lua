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
  ["custom-tool"] = "custom tools",
  hook = "hooks",
}

-- The strings in `v`, a string or a list of them, added to `into`.
local function strings(v, into)
  if type(v) == "string" then
    table.insert(into, v)
  elseif type(v) == "table" then
    for _, item in ipairs(v) do
      if type(item) == "string" then
        table.insert(into, item)
      end
    end
  end
  return into
end

-- An approval as `{ kind, items, server }`, the kind as it reads
-- (`commands`), what it allows (`{ "git push", "printf" }`, none for
-- all of them) and, for an MCP tool, its server; nil for one not
-- understood.
local function describe(a)
  if type(a) ~= "table" or type(a.kind) ~= "string" then
    return nil
  end
  if a.kind == "mcp" then
    if type(a.serverName) ~= "string" then
      return nil
    end
    return { kind = "MCP", server = a.serverName, items = strings(a.toolName, {}) }
  end
  local kind, what = KINDS[a.kind] or a.kind, {}
  if a.kind == "path" and type(a.accessKind) == "string" then
    kind = a.accessKind .. " paths"
    strings(a.paths, what)
  else
    for key, v in pairs(a) do
      if key ~= "kind" then
        strings(v, what)
      end
    end
  end
  table.sort(what)
  return { kind = kind, items = what }
end

local cache = { mtime = nil, cwd = nil, list = nil }

--- The approvals that hold in `cwd` (nvim's by default): those saved
--- for it or a folder above it, `{ location, kind, items, server,
--- text, count }` each: `server` an MCP tool's, `items` empty where
--- the approval is for all of its kind (or of its server).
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
        local d = describe(a)
        if d then
          local what = #d.items == 0 and "all" or table.concat(d.items, ", ")
          d.location = loc
          d.text = ("%s: %s"):format(d.server and ("MCP " .. d.server) or d.kind, what)
          d.count = math.max(1, #d.items)
          table.insert(out, d)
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

local hl = require("common.hl")
hl.define({
  -- What the float says around the list, and its keys.
  RelayApprovalsNote = { link = "Comment" },
  RelayApprovalsKey = { link = "Special" },
  -- The folder they were saved for, each kind of approval, what it
  -- allows, and an MCP server.
  RelayApprovalsLocation = { link = "Directory" },
  RelayApprovalsKind = { link = "Label" },
  RelayApprovalsItem = { link = "Normal" },
  RelayApprovalsServer = { link = "Function" },
  -- An approval for all of its kind, the broadest there is.
  RelayApprovalsAll = { link = "DiagnosticWarn" },
})

local ns = vim.api.nvim_create_namespace("relay.approvals")

-- Each folder's approvals in the order they are shown: one row per
-- kind, what it allows merged, then one per MCP server with its tools.
local function grouped(list)
  local out, by = {}, {}
  for _, a in ipairs(list) do
    local key = a.location .. "\0" .. (a.server and ("\1" .. a.server) or a.kind)
    local row = by[key]
    if not row then
      row = { location = a.location, kind = a.kind, server = a.server, items = {} }
      by[key] = row
      table.insert(out, row)
    end
    -- An approval for all of them covers the others.
    if #a.items == 0 then
      row.all = true
    end
    for _, item in ipairs(a.items) do
      if not vim.tbl_contains(row.items, item) then
        table.insert(row.items, item)
      end
    end
  end
  for _, row in ipairs(out) do
    table.sort(row.items)
  end
  table.sort(out, function(x, y)
    if x.location ~= y.location then
      return x.location < y.location
    end
    if (x.server ~= nil) ~= (y.server ~= nil) then
      return y.server ~= nil
    end
    return (x.server or x.kind) < (y.server or y.kind)
  end)
  return out
end

-- The float's lines as segments `{ { text, group } }`, and the ranges
-- `{ first, last }` (1-based) each MCP server's tools fold over.
local function render(list)
  local note = "RelayApprovalsNote"
  local lines = {
    { { "copilot runs these here without asking relay,", note } },
    { { "whatever the conversation's mode:", note } },
  }
  local rows = grouped(list)
  local width = 0
  for _, row in ipairs(rows) do
    if not row.server then
      width = math.max(width, vim.fn.strdisplaywidth(row.kind))
    end
  end
  local folds, at = {}, nil
  for _, row in ipairs(rows) do
    if row.location ~= at then
      at = row.location
      table.insert(lines, {})
      table.insert(lines, { { vim.fn.fnamemodify(at, ":~"), "RelayApprovalsLocation" } })
    end
    if row.server then
      local n = #row.items
      local count = row.all and "all tools" or ("%d tool%s"):format(n, n == 1 and "" or "s")
      table.insert(lines, {
        { "  MCP ", "RelayApprovalsKind" },
        { row.server, "RelayApprovalsServer" },
        { "  " .. count, row.all and "RelayApprovalsAll" or note },
      })
      if n > 0 then
        local first = #lines
        for _, tool in ipairs(row.items) do
          table.insert(lines, { { "    " .. tool, "RelayApprovalsItem" } })
        end
        table.insert(folds, { first, #lines })
      end
    else
      local line = { { "  " .. row.kind, "RelayApprovalsKind" } }
      table.insert(line, { (" "):rep(width - vim.fn.strdisplaywidth(row.kind) + 2), nil })
      if row.all then
        table.insert(line, { "all", "RelayApprovalsAll" })
      else
        for i, item in ipairs(row.items) do
          if i > 1 then
            table.insert(line, { ", ", note })
          end
          table.insert(line, { item, "RelayApprovalsItem" })
        end
      end
      table.insert(lines, line)
    end
  end
  local keys = { { "o", "open that file" }, { "R", "clear them (/reset-allowed-tools)" } }
  if #folds > 0 then
    table.insert(keys, { "<Tab>", "tools" })
  end
  table.insert(keys, { "q", "close" })
  local footer = {}
  for i, k in ipairs(keys) do
    table.insert(footer, { (i > 1 and "    " or "") .. k[1], "RelayApprovalsKey" })
    table.insert(footer, { "  " .. k[2], note })
  end
  vim.list_extend(lines, {
    {},
    { { "From " .. vim.fn.fnamemodify(M.path(), ":~"), note } },
    footer,
  })
  return lines, folds
end

-- How many lines `win` shows, a closed fold counted as one.
local function shown(win)
  return vim.api.nvim_win_call(win, function()
    local n, lnum, last = 0, 1, vim.fn.line("$")
    while lnum <= last do
      local fold_end = vim.fn.foldclosedend(lnum)
      lnum = (fold_end > 0 and fold_end or lnum) + 1
      n = n + 1
    end
    return n
  end)
end

-- `win` as tall as what it shows, centred again.
local function fit(win)
  local height = math.max(1, math.min(shown(win), vim.o.lines - vim.o.cmdheight - 3))
  vim.api.nvim_win_set_config(win, {
    relative = "editor",
    height = height,
    row = math.max(0, math.floor((vim.o.lines - height - 2) / 2)),
    col = vim.api.nvim_win_get_config(win).col,
  })
end

--- A float listing them by folder and kind, each MCP server's tools
--- folded under it, with keys to open copilot's file and to clear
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
  local segments, folds = render(list)
  local lines, width = {}, 0
  for _, segs in ipairs(segments) do
    local text = ""
    for _, seg in ipairs(segs) do
      text = text .. seg[1]
    end
    table.insert(lines, text)
    width = math.max(width, vim.fn.strdisplaywidth(text))
  end
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  for i, segs in ipairs(segments) do
    local col = 0
    for _, seg in ipairs(segs) do
      if seg[2] and #seg[1] > 0 then
        vim.api.nvim_buf_set_extmark(buf, ns, i - 1, col, {
          end_col = col + #seg[1],
          hl_group = seg[2],
        })
      end
      col = col + #seg[1]
    end
  end
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"
  local win = require("common.float").open(buf, {
    width = width + 2,
    height = #lines,
    title = " copilot's own approvals ",
    -- A closed fold shows its server's line as it is, colours and all.
    wo = { foldmethod = "manual", foldenable = true, foldtext = "", fillchars = "fold: " },
  })
  vim.api.nvim_win_call(win, function()
    for _, f in ipairs(folds) do
      vim.cmd(("%d,%dfold"):format(f[1], f[2]))
    end
  end)
  fit(win)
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
  -- A server's tools shown or hidden, the float as tall as what it
  -- then shows.
  for _, key in ipairs({ "za", "zo", "zc", "zA", "zO", "zC", "zR", "zM", "zv", "zx" }) do
    map(key, function()
      vim.cmd("silent! normal! " .. key)
      fit(win)
    end)
  end
  local function toggle()
    vim.cmd("silent! normal! za")
    fit(win)
  end
  map("<Tab>", toggle)
  map("<CR>", toggle)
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
