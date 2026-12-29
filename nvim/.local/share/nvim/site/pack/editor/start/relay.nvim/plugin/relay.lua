-- Commands and keys, and nothing else at startup: each loads the
-- plugin the first time it is used.

if vim.g.loaded_relay then
  return
end
vim.g.loaded_relay = true

if vim.fn.has("nvim-0.10") == 0 then
  vim.notify("relay: needs Neovim 0.10 or newer", vim.log.levels.ERROR)
  return
end

vim.api.nvim_create_user_command("RelayEdit", function(o)
  require("relay").edit(o.line1, o.line2, o.args)
end, { range = true, nargs = "*", desc = "relay: rewrite the lines as instructed" })

-- Without a range, about the file around the cursor.
vim.api.nvim_create_user_command("RelayAsk", function(o)
  local first, last
  if o.range > 0 then
    first, last = o.line1, o.line2
  end
  require("relay").ask(first, last, o.args)
end, { range = true, nargs = "*", desc = "relay: ask about the lines or the file" })

-- Without a range, a reference to the file alone.
vim.api.nvim_create_user_command("RelaySend", function(o)
  local first, last
  if o.range > 0 then
    first, last = o.line1, o.line2
  end
  require("relay").send(first, last)
end, { range = true, desc = "relay: refer the running agent to the lines or the file" })

-- A reference to the lines (the current line without a range) yanked,
-- to paste into a prompt.
vim.api.nvim_create_user_command("RelayYank", function(o)
  require("relay.terminal").yank(o.line1, o.line2)
end, { range = true, desc = "relay: yank a reference to the lines" })

-- A conversation of its own; with a range, the lines go along.
vim.api.nvim_create_user_command("RelayChat", function(o)
  local first, last
  if o.range > 0 then
    first, last = o.line1, o.line2
  end
  require("relay").chat(first, last, o.args)
end, { range = true, nargs = "*", desc = "relay: start a conversation with the agent" })

-- The answers split, with the last session's conversations in it the
-- first time.
vim.api.nvim_create_user_command("RelayAnswers", function()
  require("relay.answer").toggle()
end, { desc = "relay: show or close the answers" })

-- A new conversation, apart from the others, typed in over the answers.
vim.api.nvim_create_user_command("RelayNew", function(o)
  require("relay").new(o.args)
end, { nargs = "*", desc = "relay: start a new conversation" })

-- A fork of the conversation shown, to go on with apart from it.
vim.api.nvim_create_user_command("RelayFork", function(o)
  require("relay").fork(o.args)
end, { nargs = "*", desc = "relay: fork the conversation shown" })

-- The conversation shown ended and forgotten, another shown instead:
-- after asking, as `Q` does, but with a bang.
vim.api.nvim_create_user_command("RelayClose", function(o)
  require("relay.answer").close({ ask = not o.bang })
end, { bang = true, desc = "relay: end the conversation shown" })

-- The conversation shown named as you say, in place of relay's title:
-- asked for without a name.
vim.api.nvim_create_user_command("RelayRename", function(o)
  require("relay.answer").rename(o.args)
end, { nargs = "*", desc = "relay: rename the conversation shown" })

-- The conversations, one to show picked from them.
vim.api.nvim_create_user_command("RelayConversations", function()
  require("relay.answer").pick()
end, { desc = "relay: list the conversations" })

-- The agents listed in the answers pane, or back to the conversation.
vim.api.nvim_create_user_command("RelayAgents", function()
  require("relay.agents").toggle()
end, { desc = "relay: list the agents in the answers pane" })

-- Back into the prompt over the answers, else a new one.
vim.api.nvim_create_user_command("RelayPrompt", function()
  require("relay").prompt()
end, { desc = "relay: type in the prompt over the answers" })

-- A conversation picked up by its id, wherever it was started.
vim.api.nvim_create_user_command("RelayResume", function(o)
  require("relay").resume(o.args)
end, { nargs = "?", desc = "relay: resume a conversation by its id" })

-- What the agent may do in the conversation: read-only, ask, ...
-- Claude's sandbox for its commands, for the project.
vim.api.nvim_create_user_command("RelaySandbox", function(o)
  require("relay.sandbox").pick(o.args)
end, {
  nargs = "?",
  complete = function()
    return { "auto", "on", "off" }
  end,
  desc = "relay: sandbox claude's commands in this project",
})

vim.api.nvim_create_user_command("RelayMode", function(o)
  require("relay").mode(o.args)
end, {
  nargs = "?",
  complete = function()
    return require("relay").mode_names()
  end,
  desc = "relay: switch the conversation's mode",
})

-- Who answers: another of the configured backends, its conversations
-- started afresh.
vim.api.nvim_create_user_command("RelayBackend", function(o)
  require("relay").backend(o.args)
end, {
  nargs = "?",
  complete = function()
    return require("relay").backend_names()
  end,
  desc = "relay: switch to another backend",
})

vim.api.nvim_create_user_command("RelayCancel", function()
  require("relay").cancel()
end, { desc = "relay: stop the requests in flight" })

require("relay.keys").bind()
