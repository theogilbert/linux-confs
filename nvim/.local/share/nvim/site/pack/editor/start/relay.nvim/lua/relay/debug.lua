-- What the debugger (nvim-dap) is paused at, as text for a message:
-- the frame it stopped in, the line, and its variables, structured ones
-- opened one level. `keys.debug` in a prompt puts it in.
local notify = require("common.notify").new("relay")

local M = {}

-- Past these, the rest is counted rather than listed: a frame's
-- variables by scope, a variable's own, and a value's characters.
M.MAX_VARS = 50
M.MAX_CHILDREN = 20
M.MAX_VALUE = 200
-- Milliseconds the debugger is given to answer.
M.TIMEOUT = 3000

local function cut(value)
  value = tostring(value or ""):gsub("[\r\n]+", " ")
  if vim.fn.strchars(value) > M.MAX_VALUE then
    value = vim.fn.strcharpart(value, 0, M.MAX_VALUE) .. "…"
  end
  return value
end

local function describe(var, indent)
  local kind = var.type and var.type ~= "" and (" (" .. var.type .. ")") or ""
  return ("%s%s%s = %s"):format(indent, var.name, kind, cut(var.value))
end

-- `vars` as lines, each structured one's own under it where they came.
local function list(out, vars, max, indent, children)
  for i, var in ipairs(vars) do
    if i > max then
      table.insert(out, ("%s… %d more"):format(indent, #vars - max))
      break
    end
    table.insert(out, describe(var, indent))
    local own = children and children[var]
    if own then
      list(out, own, M.MAX_CHILDREN, indent .. "  ")
    end
  end
end

-- The line `line` of `path`, where it can be read.
local function source_line(path, line)
  if not path or not line or vim.fn.filereadable(path) == 0 then
    return nil
  end
  local buf = vim.fn.bufnr(path)
  if buf ~= -1 and vim.api.nvim_buf_is_loaded(buf) then
    return vim.api.nvim_buf_get_lines(buf, line - 1, line, false)[1]
  end
  return vim.fn.readfile(path, "", line)[line]
end

--- What the paused session's current frame holds, as lines, given to
--- `cb(lines)`; `cb(nil, why)` where there is no paused session or it
--- did not answer.
function M.gather(cb)
  local ok, dap = pcall(require, "dap")
  if not ok then
    return cb(nil, "nvim-dap is not installed")
  end
  local session = dap.session()
  local frame = session and session.stopped_thread_id and session.current_frame
  if not frame then
    return cb(nil, "no debug session is paused")
  end
  local finished = false
  local function finish(lines, why)
    if finished then
      return
    end
    finished = true
    vim.schedule(function()
      cb(lines, why)
    end)
  end
  vim.defer_fn(function()
    finish(nil, "the debugger did not answer")
  end, M.TIMEOUT)

  -- Requests out, and what each scope and variable gave.
  local pending = 0
  local scopes = {}
  local vars_of, children = {}, {}
  local function format()
    local path = frame.source and frame.source.path
    local where = path and ("%s:%d"):format(vim.fn.fnamemodify(path, ":."), frame.line or 0)
      or ("line %d"):format(frame.line or 0)
    local out = { ("Debugger paused in `%s` at %s"):format(frame.name or "?", where) }
    local code = source_line(path, frame.line)
    if code then
      table.insert(out, ("  %d | %s"):format(frame.line, code))
    end
    for _, scope in ipairs(scopes) do
      local vars = vars_of[scope]
      if vars then
        table.insert(out, scope.name .. ":")
        if #vars == 0 then
          table.insert(out, "  (none)")
        end
        list(out, vars, M.MAX_VARS, "  ", children)
      end
    end
    return out
  end
  local function request(command, args, on_result)
    pending = pending + 1
    session:request(command, args, function(err, resp)
      pending = pending - 1
      if not err and resp then
        on_result(resp)
      end
      if pending == 0 then
        finish(format())
      end
    end)
  end

  request("scopes", { frameId = frame.id }, function(resp)
    for _, scope in ipairs(resp.scopes or {}) do
      -- Globals and the like, many and slow: left out.
      if not scope.expensive and (scope.variablesReference or 0) > 0 then
        table.insert(scopes, scope)
        request("variables", { variablesReference = scope.variablesReference }, function(r)
          local vars = r.variables or {}
          vars_of[scope] = vars
          for i, var in ipairs(vars) do
            if i <= M.MAX_VARS and (var.variablesReference or 0) > 0 then
              request("variables", { variablesReference = var.variablesReference }, function(c)
                children[var] = c.variables or {}
              end)
            end
          end
        end)
      end
    end
  end)
end

--- Puts what the debugger is paused at into the prompt in `buf`, at
--- its cursor, as a paste: a long one is collapsed as one is. Warns
--- where nothing is paused.
function M.insert(buf)
  M.gather(function(lines, why)
    if not lines then
      return notify.warn(why)
    end
    local win = vim.fn.bufwinid(buf)
    if win == -1 then
      return
    end
    vim.api.nvim_win_call(win, function()
      vim.paste(lines, -1)
    end)
  end)
end

return M
