-- Language servers in the review of an edit: its errors, hover and
-- definitions on the proposal, before it is written.
--
-- Each server attached to the file is started once more for the
-- proposal: the file's own has to go on seeing the file as it is. The
-- copy is told the proposal is the file (`proxy` swaps their names both
-- ways), as a file that is not on disk has no project to some servers,
-- its imports then not found. It is kept a while for the next review.
local config = require("relay.config")

local M = {}

-- How long a copy is kept after the last review, in milliseconds.
M.IDLE = 600000

-- The copies, by server and root: `{ id, key, rpc, to_review, to_file,
-- told }`, the uri of the review by the file's and back, and how many of
-- `written` it was told of.
local copies = {}

-- The files written since there are copies, in order: a copy that was
-- running then is told of them, as nothing else does.
local written = {}

--- `path` is written, or about to be by an agent.
function M.wrote(path)
  if next(copies) then
    table.insert(written, vim.uri_from_fname(vim.fn.fnamemodify(path, ":p")))
  end
end

vim.api.nvim_create_autocmd("BufWritePost", {
  group = vim.api.nvim_create_augroup("relay.lsp", { clear = true }),
  callback = function(args)
    if vim.bo[args.buf].buftype == "" then
      M.wrote(vim.api.nvim_buf_get_name(args.buf))
    end
  end,
})

-- `value`, part of a message, with each uri in `names` replaced.
local function swap(value, names)
  if type(value) == "string" then
    if names[value] then
      return names[value]
    end
    -- Servers do not all escape the same characters.
    return value:find("^file:") and names[vim.uri_from_fname(vim.uri_to_fname(value))] or value
  elseif type(value) ~= "table" then
    return value
  end
  -- Its metatable says an empty one is an object rather than a list.
  local out = setmetatable({}, getmetatable(value))
  for k, v in pairs(value) do
    out[names[k] or k] = swap(v, names)
  end
  return out
end

-- `cmd`, a server's, as a function that runs it with the uris swapped.
local function proxy(cmd, copy)
  return function(dispatchers, conf)
    local to_review, to_file = copy.to_review, copy.to_file
    local own = vim.tbl_extend("force", dispatchers, {
      notification = function(method, params)
        return dispatchers.notification(method, swap(params, to_review))
      end,
      server_request = function(method, params)
        return dispatchers.server_request(method, swap(params, to_review))
      end,
    })
    local rpc
    if type(cmd) == "function" then
      rpc = cmd(own, conf)
    else
      conf = conf or {}
      rpc = vim.lsp.rpc.start(cmd, own, {
        cwd = conf.cmd_cwd or conf.root_dir,
        env = conf.cmd_env,
        detached = conf.detached,
      })
    end
    copy.rpc = rpc
    return setmetatable({
      request = function(method, params, callback, ...)
        return rpc.request(method, swap(params, to_file), function(err, result, ...)
          return callback(err, swap(result, to_review), ...)
        end, ...)
      end,
      notify = function(method, params)
        local sent = rpc.notify(method, swap(params, to_file))
        -- The review over: the file is itself again.
        if method == "textDocument/didClose" then
          local file = to_file[params.textDocument.uri]
          if file then
            to_review[file] = nil
          end
        end
        return sent
      end,
    }, { __index = rpc })
  end
end

-- What would change files that are not under review.
local function read_only(client)
  local can = client.server_capabilities
  can.renameProvider, can.codeActionProvider, can.executeCommandProvider = nil, nil, nil
end

local function wanted(name)
  local on = config.review.lsp
  if type(on) == "table" then
    return vim.tbl_contains(on, name)
  end
  -- A server that suggests code has nothing to say about an edit.
  return on == true and not name:lower():find("copilot")
end

local function stop(copy)
  copies[copy.key] = nil
  local client = vim.lsp.get_client_by_id(copy.id)
  if client then
    -- A method since nvim 0.11.
    if vim.fn.has("nvim-0.11") == 1 then
      client:stop()
    else
      client.stop()
    end
  end
end

--- Stops every copy.
function M.stop_all()
  for _, copy in pairs(copies) do
    stop(copy)
  end
end

-- The copy of `client` attached to `buf`, the proposal for `file` (a
-- uri), started where there is none.
local function mirror(client, buf, file)
  local base = client.config
  local key = client.name .. "\0" .. tostring(base.root_dir)
  local copy = copies[key]
  if copy and not vim.lsp.get_client_by_id(copy.id) then
    copy = nil
  end
  if copy and copy.timer then
    copy.timer:stop()
  end
  local fresh = not copy
  copy = copy or { key = key, to_review = {}, to_file = {}, told = #written }
  local uri = vim.uri_from_bufnr(buf)
  copy.to_review[file], copy.to_file[uri] = uri, file
  if fresh then
    copy.cmd = proxy(base.cmd, copy)
  elseif copy.told < #written then
    local changes = {}
    for i = copy.told + 1, #written do
      local there = vim.uv.fs_stat(vim.uri_to_fname(written[i])) ~= nil
      table.insert(changes, { uri = written[i], type = there and 2 or 3 })
    end
    copy.told = #written
    if copy.rpc then
      copy.rpc.notify("workspace/didChangeWatchedFiles", { changes = changes })
    end
  end
  local on_init = type(base.on_init) == "table" and base.on_init or { base.on_init }
  copy.id = vim.lsp.start(
    vim.tbl_extend("force", base, {
      -- Not the file's: nvim would give one for the other.
      name = client.name .. " (review)",
      cmd = copy.cmd,
      on_init = vim.list_extend({ read_only }, on_init),
      handlers = vim.tbl_extend("force", base.handlers or {}, {
        ["workspace/applyEdit"] = function()
          return { applied = false }
        end,
      }),
    }),
    {
      bufnr = buf,
      reuse_client = function(other)
        return other.id == copy.id
      end,
    }
  )
  if not copy.id then
    return
  end
  copies[key] = copy
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    once = true,
    callback = function()
      copy.timer = copy.timer or assert(vim.uv.new_timer())
      copy.timer:start(
        M.IDLE,
        0,
        vim.schedule_wrap(function()
          if copies[key] == copy then
            stop(copy)
          end
        end)
      )
    end,
  })
end

--- Attaches to `buf`, the proposal for the file in `of`, a copy of each
--- server that buffer has, and of those it gets while it is reviewed.
function M.attach(buf, of)
  if not config.review.lsp or vim.api.nvim_buf_get_name(buf) == "" then
    return
  end
  local file = vim.uri_from_bufnr(of)
  if not file:find("^file:") then
    return
  end
  local seen = {}
  local function each()
    if not vim.api.nvim_buf_is_valid(buf) or not vim.api.nvim_buf_is_valid(of) then
      return
    end
    for _, client in ipairs(vim.lsp.get_clients({ bufnr = of })) do
      if not seen[client.id] and wanted(client.name) then
        seen[client.id] = true
        -- One that cannot be started leaves the review as it is.
        local ok, err = pcall(mirror, client, buf, file)
        if not ok then
          require("common.notify").new("relay").warn(client.name .. " in the review: " .. err)
        end
      end
    end
  end
  each()
  local id = vim.api.nvim_create_autocmd("LspAttach", {
    buffer = of,
    callback = function()
      vim.schedule(each)
    end,
  })
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    once = true,
    callback = function()
      pcall(vim.api.nvim_del_autocmd, id)
    end,
  })
end

return M
