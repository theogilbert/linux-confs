-- The agent's questions to the user (claude's AskUserQuestion), as a
-- form, as claude's own prompt puts them: one question at a time, its
-- options numbered, an answer of one's own as the last. The answers go
-- back as claude takes them, `{ [question] = label }`, several labels
-- joined with ", " where it allows several.
local M = {}

local ns = vim.api.nvim_create_namespace("relay.question")

-- An answer typed rather than picked, as the last row says it.
local OTHER = "Type something else…"

local function wrap(text, width)
  local ok, t = pcall(require, "common.text")
  if ok and t.wrap then
    return t.wrap(text, width)
  end
  return vim.split(text, "\n", { plain = true })
end

--- Puts up the questions of `input` (`{ questions = { { question,
--- header, options = { { label, description } }, multiSelect } } }`),
--- asked by `agent`, and calls `cb(answers)` once each is answered, or
--- `cb(nil)` where the user dismisses the form. Returns a function that
--- takes it down unanswered, `cb` not called.
function M.open(input, agent, cb)
  local questions = type(input) == "table" and type(input.questions) == "table" and input.questions
    or {}
  local answers = {}
  local index = 0
  local win, buf
  local gone = false
  local guard = require("relay.permission").GUARD

  local function close()
    if win and vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
    win = nil
  end

  local show
  local function finish(result)
    if gone then
      return
    end
    gone = true
    close()
    cb(result)
  end

  local function next_question()
    index = index + 1
    if index > #questions then
      return finish(answers)
    end
    show()
  end

  function show()
    local q = questions[index]
    local options = type(q.options) == "table" and q.options or {}
    local multi = q.multiSelect == true
    local picked = {}
    local width = math.min(80, vim.o.columns - 6)
    local lines = wrap(tostring(q.question or ""), width)
    table.insert(lines, "")
    local first = #lines + 1
    local hls = {}
    for i, o in ipairs(options) do
      local label = tostring(o.label or o)
      local row = ("%s%d. %s"):format(multi and "[ ] " or "", i, label)
      table.insert(lines, row)
      if o.description and o.description ~= "" then
        for _, d in ipairs(wrap(tostring(o.description), width - 6)) do
          table.insert(lines, "      " .. d)
          table.insert(hls, #lines)
        end
      end
    end
    local rows = {}
    for i = first, #lines do
      if not vim.tbl_contains(hls, i) then
        table.insert(rows, i)
      end
    end
    table.insert(lines, ("%s%d. %s"):format(multi and "    " or "", #options + 1, OTHER))
    table.insert(rows, #lines)
    table.insert(lines, "")
    local hint = multi and "1-9/<Space> toggle · <CR> send · q dismiss"
      or "1-9 or <CR> pick · q dismiss"
    table.insert(lines, hint)

    buf = vim.api.nvim_create_buf(false, true)
    vim.bo[buf].bufhidden = "wipe"
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    for _, l in ipairs(hls) do
      vim.api.nvim_buf_set_extmark(buf, ns, l - 1, 0, { line_hl_group = "Comment" })
    end
    vim.api.nvim_buf_set_extmark(buf, ns, #lines - 1, 0, { line_hl_group = "Comment" })
    local header = q.header and q.header ~= "" and (" · " .. q.header) or ""
    local count = #questions > 1 and (" (%d/%d)"):format(index, #questions) or ""
    close()
    win = require("common.float").open(buf, {
      width = width + 2,
      height = #lines,
      title = (" %s asks%s%s "):format(agent or "the agent", header, count),
      wo = { cursorline = true, wrap = false },
    })
    vim.api.nvim_win_set_cursor(win, { rows[1], 0 })
    local opened = vim.uv.now()

    local function at()
      local row = vim.api.nvim_win_get_cursor(win)[1]
      for i, r in ipairs(rows) do
        if r >= row then
          return i
        end
      end
      return #rows
    end

    local function toggle_mark(i)
      picked[i] = not picked[i] or nil
      vim.bo[buf].modifiable = true
      local line = lines[rows[i]]:gsub("^%[.%]", picked[i] and "[x]" or "[ ]")
      lines[rows[i]] = line
      vim.api.nvim_buf_set_lines(buf, rows[i] - 1, rows[i], false, { line })
      vim.bo[buf].modifiable = false
    end

    -- The answer of one's own, typed in a prompt; back to the question
    -- where nothing is typed.
    local function other()
      close()
      require("common.prompt").open(
        { title = " " .. tostring(q.question or "Your answer") .. " " },
        function(typed)
          if gone then
            return
          end
          if not typed or vim.trim(typed) == "" then
            return show()
          end
          local mine = vim.trim(typed)
          if multi then
            local labels = {}
            for i, o in ipairs(options) do
              if picked[i] then
                table.insert(labels, tostring(o.label or o))
              end
            end
            table.insert(labels, mine)
            mine = table.concat(labels, ", ")
          end
          answers[tostring(q.question)] = mine
          next_question()
        end
      )
    end

    local function choose(i)
      if vim.uv.now() - opened < guard then
        return
      end
      if i == #rows then
        return other()
      end
      if multi then
        return toggle_mark(i)
      end
      answers[tostring(q.question)] = tostring(options[i].label or options[i])
      next_question()
    end

    local function send()
      if vim.uv.now() - opened < guard then
        return
      end
      if not multi then
        return choose(at())
      end
      if at() == #rows and not next(picked) then
        return other()
      end
      local labels = {}
      for i, o in ipairs(options) do
        if picked[i] then
          table.insert(labels, tostring(o.label or o))
        end
      end
      if #labels == 0 then
        return
      end
      answers[tostring(q.question)] = table.concat(labels, ", ")
      next_question()
    end

    local function move(by)
      local i = math.max(1, math.min(#rows, at() + by))
      vim.api.nvim_win_set_cursor(win, { rows[i], 0 })
    end

    local function map(lhs, fn)
      vim.keymap.set("n", lhs, fn, { buffer = buf, nowait = true, silent = true })
    end
    for i = 1, math.min(9, #rows) do
      map(tostring(i), function()
        move(i - at())
        choose(i)
      end)
    end
    map("j", function()
      move(1)
    end)
    map("k", function()
      move(-1)
    end)
    map("<Down>", function()
      move(1)
    end)
    map("<Up>", function()
      move(-1)
    end)
    map("<CR>", send)
    map("<Space>", function()
      if multi then
        choose(at())
      end
    end)
    for _, lhs in ipairs({ "q", "<Esc>", "<C-c>" }) do
      map(lhs, function()
        finish(nil)
      end)
    end
  end

  if #questions == 0 then
    vim.schedule(function()
      finish({})
    end)
  else
    next_question()
  end
  return function()
    gone = true
    close()
  end
end

return M
