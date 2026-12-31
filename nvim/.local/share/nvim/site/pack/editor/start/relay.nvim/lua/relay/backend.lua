-- Runs a prompt through the configured CLI and hands back its reply.
local config = require("relay.config")

local M = {}

-- Requests in flight, so `:RelayCancel` can stop them all.
local running = {}

-- The backend `:RelayBackend` switched to; nil for the default.
local current

--- The name of the backend that answers: the one switched to, else
--- `default_backend`.
function M.current()
  return current or config.default_backend
end

--- The backend that answers as the waiting line names it, with its
--- model: "claude (opus)".
function M.label()
  local spec = config.backends[M.current()] or {}
  return M.current() .. (spec.model and (" (" .. spec.model .. ")") or "")
end

--- Makes `name` the backend that answers; nil goes back to the default.
function M.use(name)
  current = name
end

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

-- A backend's own `env`, a table or what its function gives; nil and
-- why when the function errors.
local function own_env(spec)
  if type(spec.env) ~= "function" then
    return spec.env
  end
  local ok, env = pcall(spec.env, spec)
  if not ok then
    return nil, tostring(env)
  end
  return env
end

--- The environment backend `name` (the configured one by default) sets
--- for its session, `session.env` over its own `env`; nil for none, or
--- nil and why it cannot be had.
function M.env(name)
  local spec = config.backends[name or M.current()] or {}
  local env, err = own_env(spec)
  if err then
    return nil, err
  end
  local session = type(spec.session) == "table" and spec.session.env or nil
  if not env and not session then
    return nil
  end
  return vim.tbl_extend("force", env or {}, session or {})
end

-- `on_done(err, text)` is called once, on the main loop. Returns false
-- (having called it) when the request could not start, else what stops
-- it. `opts.quiet`: one apart from the answers, out of what `cancel`
-- stops; `opts.conv`: the conversation (its buffer) it is asked in.
function M.run(prompt, on_done, opts)
  local name = M.current()
  local spec = config.backends[name]
  if not spec then
    on_done("no backend named " .. tostring(name))
    return false
  end
  local untrusted = require("relay.trust").refusal()
  if untrusted then
    on_done(untrusted)
    return false
  end
  local env, env_err = own_env(spec)
  if env_err then
    on_done(env_err)
    return false
  end
  local cmd, stdin = command(spec, prompt)
  if vim.fn.executable(cmd[1]) == 0 then
    on_done(cmd[1] .. " is not on $PATH")
    return false
  end

  local job = { conv = opts and opts.conv }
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
    env = env,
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
  return function()
    job.cancelled = true
    job.handle:kill(15)
  end
end

-- Stops every request in flight, or with `conv` all but those asked in
-- another conversation; each reports "cancelled". Returns how many
-- there were.
function M.cancel(conv)
  local n = 0
  for job in pairs(running) do
    if not conv or not job.conv or job.conv == conv then
      job.cancelled = true
      job.handle:kill(15)
      n = n + 1
    end
  end
  return n
end

return M
