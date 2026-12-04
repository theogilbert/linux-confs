-- The global keys, bound from `config.keys` at startup and moved by
-- `setup{}`. The review's own keys are bound on its buffer instead.
local config = require("relay.config")

local M = {}

-- Normal mode works on the current line (or, for ask and send, the
-- file); visual mode goes through `:` so the command gets the
-- selection as its range.
local actions = {
  edit = "RelayEdit",
  ask = "RelayAsk",
  send = "RelaySend",
  chat = "RelayChat",
}

-- Normal mode only: about no lines.
local plain = {
  answers = "RelayAnswers",
  prompt = "RelayPrompt",
}

local function each(keys, fn)
  for _, list in ipairs({ actions, plain }) do
    for name, cmd in pairs(list) do
      local key = keys[name]
      if key and key ~= "" then
        fn(key, name, cmd, list == plain)
      end
    end
  end
end

function M.bind()
  each(config.keys, function(key, name, cmd, normal_only)
    vim.keymap.set("n", key, "<Cmd>" .. cmd .. "<CR>", { silent = true, desc = "relay: " .. name })
    if not normal_only then
      vim.keymap.set("x", key, ":" .. cmd .. "<CR>", { silent = true, desc = "relay: " .. name })
    end
  end)
end

-- Takes back what the previous keys bound, so a moved key is moved
-- rather than doubled.
function M.rebind(old)
  each(old, function(key)
    pcall(vim.keymap.del, "n", key)
    pcall(vim.keymap.del, "x", key)
  end)
  M.bind()
end

M.actions = actions
return M
