-- Hands a reference to the selection to an agent already running in a
-- terminal, typed into its prompt for you to finish the sentence.
local config = require("relay.config")
local notify = require("common.notify").new("relay")

local M = {}

-- `@path#L10-20 `: Claude Code and Copilot CLI both read it as the
-- file, and the lines when given. A file at a commit (`ref.rev`) is
-- `path#L10-20 at abc1234 `, without the `@`, which would have the
-- agent read the working copy, whose lines are not those.
function M.reference(ref)
  if config.terminal.format then
    return config.terminal.format(ref)
  end
  local lines = ""
  if ref.first then
    lines = ref.first == ref.last and ("#L%d"):format(ref.first)
      or ("#L%d-%d"):format(ref.first, ref.last)
  end
  if ref.rev then
    return ("%s%s at %s "):format(ref.path, lines, ref.rev)
  end
  return "@" .. ref.path .. lines .. " "
end

-- Lines `first`-`last` of the current buffer as a reference, yanked
-- into the register the key was given (unnamed by default) to paste
-- into a prompt: of the file the buffer shows (`relay.source`), a
-- reader's or a commit's copy's.
function M.yank(first, last)
  local src = require("relay.source").at(0, first, last)
  if not src.file then
    return notify.warn("this buffer has no file to refer to")
  end
  local text = M.reference({ path = src.name, first = src.first, last = src.last, rev = src.rev })
  vim.fn.setreg(vim.v.register, text)
  notify.info("yanked " .. vim.trim(text))
end

local function matches(name)
  for _, want in ipairs(config.terminal.match) do
    if name == want then
      return true
    end
  end
  return false
end

-- The agent's name and pid when `pid` or a process under it is one. An
-- agent is rarely the terminal's own process: there is a shell in
-- between, and sometimes a wrapper too.
local function agent_under(pid, depth)
  local ok, proc = pcall(vim.api.nvim_get_proc, pid)
  if ok and proc and matches(proc.name) then
    return proc.name, pid
  end
  if depth == 0 then
    return nil
  end
  for _, child in ipairs(vim.api.nvim_get_proc_children(pid)) do
    local name, at = agent_under(child, depth - 1)
    if name then
      return name, at
    end
  end
end

-- The directory a process runs in, where the system says (Linux).
local function cwd_of(pid)
  return pid and vim.uv.fs_readlink("/proc/" .. pid .. "/cwd") or nil
end

-- How a target is told apart from the others in the picker: the agent,
-- the project it runs in, the title it set (Claude Code's is what it is
-- working on), and where it is. `title` is dropped where it says
-- nothing, as nvim's default, the command, does.
function M.label(t)
  local parts = { t.agent }
  if t.cwd and t.cwd ~= "" then
    table.insert(parts, vim.fn.fnamemodify(t.cwd, ":t"))
  end
  local title = vim.trim(t.title or "")
  if title ~= "" and title ~= t.agent and not t.dull[title] and not title:find("^term://") then
    table.insert(parts, title)
  end
  return ("%s (%s)"):format(table.concat(parts, " · "), t.where)
end

local function nvim_targets()
  local out = {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buftype == "terminal" then
      local chan = vim.bo[buf].channel
      local ok, pid = pcall(vim.fn.jobpid, chan)
      local name, at
      if ok and pid > 0 then
        name, at = agent_under(pid, 4)
      end
      if name then
        table.insert(out, {
          label = M.label({
            agent = name,
            cwd = cwd_of(at),
            title = vim.b[buf].term_title,
            where = "terminal " .. buf,
            dull = {},
          }),
          send = function(text)
            vim.api.nvim_chan_send(chan, text)
          end,
          focus = function()
            local win = vim.fn.win_findbuf(buf)[1]
            if win then
              vim.api.nvim_set_current_win(win)
              vim.cmd.startinsert()
            end
          end,
        })
      end
    end
  end
  return out
end

-- Agents in this nvim's own terminals only: the one beside the code,
-- not one left running elsewhere on another project.
function M.targets()
  return nvim_targets()
end

local function deliver(target, text)
  target.send(text)
  if config.terminal.focus then
    target.focus()
  end
end

-- Sends `text` to the one agent there is, or the one picked. With none
-- it goes to the unnamed register, to paste wherever the agent is.
function M.send(text)
  local targets = M.targets()
  if #targets == 0 then
    vim.fn.setreg('"', text)
    notify.info("no agent terminal found; the reference is in the unnamed register")
  elseif #targets == 1 then
    deliver(targets[1], text)
  else
    require("common.pick").select(targets, {
      prompt = "relay: send to",
      format = function(t)
        return t.label
      end,
    }, function(choice)
      deliver(choice, text)
    end)
  end
end

return M
