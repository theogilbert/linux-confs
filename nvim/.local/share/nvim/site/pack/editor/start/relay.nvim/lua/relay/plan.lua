-- The agent's plan: the list of steps it keeps while it works, shown as
-- a checklist in the answers rather than as the tool calls that write
-- it. Claude Code keeps it with `TaskCreate` and `TaskUpdate`, one step
-- at a time (`TodoWrite`, the whole list, in older versions); an ACP
-- agent sends it whole in `plan` updates.
local M = {}

local Plan = {}
Plan.__index = Plan

-- claude's tools that write the plan.
local TOOLS = { TodoWrite = true, TaskCreate = true, TaskUpdate = true }

local STATUS = { pending = true, in_progress = true, completed = true }

local function status(s)
  return STATUS[s] and s or "pending"
end

function M.new()
  return setmetatable({ steps = {}, calls = {} }, Plan)
end

--- The steps, `{ text, status }` each, status "pending", "in_progress"
--- or "completed": a copy.
function Plan:entries()
  return vim.tbl_map(function(s)
    return { text = s.text, status = s.status }
  end, self.steps)
end

--- Takes a claude tool call that writes the plan: true when it was one,
--- and the plan is changed.
function Plan:tool(call)
  if not TOOLS[call.name] then
    return false
  end
  local input = type(call.input) == "table" and call.input or {}
  self.calls[call.id] = call.name
  if call.name == "TodoWrite" then
    self.steps = {}
    for _, t in ipairs(type(input.todos) == "table" and input.todos or {}) do
      table.insert(self.steps, { text = tostring(t.content or ""), status = status(t.status) })
    end
  elseif call.name == "TaskCreate" then
    local step = { text = tostring(input.subject or input.description or ""), status = "pending" }
    table.insert(self.steps, step)
    self.calls[call.id] = step
  else
    local id = tostring(input.taskId or "")
    for i, s in ipairs(self.steps) do
      if s.id == id then
        if input.status == "deleted" then
          table.remove(self.steps, i)
        else
          s.status = input.status and status(input.status) or s.status
          s.text = input.subject and tostring(input.subject) or s.text
        end
        break
      end
    end
  end
  return true
end

--- Takes what a tool gave back: true when it was one of the plan's,
--- the step a `TaskCreate` made given the number claude gave it.
function Plan:tool_done(id, content)
  local call = self.calls[id]
  if not call then
    return false
  end
  self.calls[id] = nil
  if type(call) == "table" then
    call.id = tostring(content or ""):match("#(%d+)")
  end
  return true
end

--- Takes an ACP `plan` update, the whole of it.
function Plan:set(entries)
  self.steps = {}
  for _, e in ipairs(type(entries) == "table" and entries or {}) do
    table.insert(self.steps, { text = tostring(e.content or ""), status = status(e.status) })
  end
end

return M
