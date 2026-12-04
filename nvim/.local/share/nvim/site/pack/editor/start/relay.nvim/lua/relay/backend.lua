-- Runs a prompt through the configured CLI and hands back its reply.
local config = require("relay.config")

local M = {}

-- Requests in flight, so `:RelayCancel` can stop them all.
local running = {}

-- The command line for `spec`, and what goes to its stdin.
local function command(spec, prompt)
  local cmd = vim.list_extend({}, spec.cmd)
  if spec.model and spec.model_flag then
    vim.list_extend(cmd, { spec.model_flag, spec.model })
  end
  if spec.prompt_flag then
    vim.list_extend(cmd, { spec.prompt_flag, prompt })
    return cmd, nil
  end
  return cmd, prompt
end

-- `on_done(err, text)` is called once, on the main loop. Returns false
-- (having called it) when the request could not start. `opts.quiet`:
-- one the user did not ask for, out of what `cancel` stops.
function M.run(prompt, on_done, opts)
  local name = config.backend
  local spec = config.backends[name]
  if not spec then
    on_done("no backend named " .. tostring(name))
    return false
  end
  local cmd, stdin = command(spec, prompt)
  if vim.fn.executable(cmd[1]) == 0 then
    on_done(cmd[1] .. " is not on $PATH")
    return false
  end

  local job = {}
  local function finish(res)
    running[job] = nil
    if job.cancelled then
      return on_done("cancelled")
    end
    if res.code == 124 then
      return on_done("timed out after " .. config.timeout .. "ms")
    end
    if res.code ~= 0 then
      local why = vim.trim(res.stderr or "")
      if why == "" then
        why = vim.trim(res.stdout or "")
      end
      return on_done(("%s exited %d: %s"):format(cmd[1], res.code, why:sub(1, 300)))
    end
    if not spec.parse then
      return on_done(nil, res.stdout or "")
    end
    local text, err = spec.parse(res.stdout or "")
    if text == nil then
      return on_done(err or "no reply")
    end
    on_done(nil, text)
  end

  local ok, handle = pcall(vim.system, cmd, {
    stdin = stdin,
    text = true,
    timeout = config.timeout,
  }, function(res)
    vim.schedule(function()
      finish(res)
    end)
  end)
  if not ok then
    on_done(tostring(handle))
    return false
  end
  job.handle = handle
  if not (opts and opts.quiet) then
    running[job] = true
  end
  return true
end

-- Stops every request in flight; each reports "cancelled". Returns how
-- many there were.
function M.cancel()
  local n = 0
  for job in pairs(running) do
    job.cancelled = true
    job.handle:kill(15)
    n = n + 1
  end
  return n
end

return M
