-- An edit is never written straight into the file: it opens in a tab
-- of its own, the file on the left and the file as the edit would
-- leave it on the right, in diff mode -- or, with uatis installed
-- (`review.uatis`), the proposal drawn against the file by
-- `uatis.compare`. The proposal is an ordinary buffer either way, so it
-- can be touched up before it is accepted.
local config = require("relay.config")
local notify = require("common.notify").new("relay")

local M = {}

local diff = vim.text and vim.text.diff or vim.diff

-- Writes into `buf` only what differs between its lines and `want`,
-- bottom up so earlier hunks keep their line numbers. Marks, folds
-- and signs away from the edit stay where they were.
function M.apply(buf, want)
  local have = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local hunks = diff(table.concat(have, "\n") .. "\n", table.concat(want, "\n") .. "\n", {
    result_type = "indices",
  })
  for i = #hunks, 1, -1 do
    local a, na, b, nb = unpack(hunks[i])
    local new = vim.list_slice(want, b, b + nb - 1)
    if na == 0 then
      vim.api.nvim_buf_set_lines(buf, a, a, false, new)
    else
      vim.api.nvim_buf_set_lines(buf, a - 1, a - 1 + na, false, new)
    end
  end
end

local function close(state)
  if state.closed then
    return
  end
  state.closed = true
  -- The prompt asking what to change goes with it.
  local prompt = package.loaded["common.prompt"]
  if prompt and state.prompt and prompt.buf == state.prompt then
    prompt.cancel()
  end
  if state.uatis then
    state.uatis.close()
  end
  -- Closed without accepting: refused, for a caller that asked to be
  -- told; or answered with what to change instead.
  if state.replied then
    vim.schedule(function()
      state.on_reply(state.replied)
    end)
  elseif not state.accepted and state.on_reject then
    vim.schedule(state.on_reject)
  end
  if vim.api.nvim_tabpage_is_valid(state.tab) and #vim.api.nvim_list_tabpages() > 1 then
    vim.cmd.tabclose(vim.api.nvim_tabpage_get_number(state.tab))
  end
  if vim.api.nvim_buf_is_valid(state.review) then
    vim.api.nvim_buf_delete(state.review, { force = true })
  end
end

local function accept(state)
  -- A caller that writes the edit itself (an agent asking permission)
  -- gets the proposal as it now stands, touched up or not.
  if state.on_accept then
    -- The agent writes the file itself, over what the buffer holds:
    -- changed during the review, nvim would then ask which to keep.
    if
      vim.api.nvim_buf_is_valid(state.buf)
      and not vim.deep_equal(vim.api.nvim_buf_get_lines(state.buf, 0, -1, false), state.lines)
    then
      notify.warn("the file changed during the review; undo that to accept, or reject the edit")
      return
    end
    local lines = vim.api.nvim_buf_get_lines(state.review, 0, -1, false)
    state.accepted = true
    close(state)
    vim.schedule(function()
      state.on_accept(lines)
    end)
    return
  end
  if not vim.api.nvim_buf_is_valid(state.buf) then
    close(state)
    return
  end
  -- The proposal was made from the file as it was; written over a
  -- file that has changed since, it would undo those changes.
  if vim.api.nvim_buf_get_changedtick(state.buf) ~= state.tick then
    notify.warn("the file changed during the review; edit not applied")
    return
  end
  M.apply(state.buf, vim.api.nvim_buf_get_lines(state.review, 0, -1, false))
  close(state)
end

-- `proposal` is the whole file as the edit leaves it; `line` is where
-- the edit starts, for the cursor.
--
-- `opts.on_accept(lines)` takes the place of applying the proposal to
-- `buf`, and `opts.on_reject()` is called when it is dropped or its tab
-- closed; `opts.title` is what the winbar calls it. `opts.on_reply(text)`,
-- when given, makes `keys.reply` ask what to change, in a prompt docked
-- under the proposal, and is called with it once the review is closed.
-- `opts.guard`: milliseconds after it opens that its keys do nothing
-- (its commands are typed, not stray).
function M.open(buf, proposal, line, opts)
  opts = opts or {}
  local opened = vim.uv.now()
  local function guarded(fn)
    return function()
      if opts.guard and vim.uv.now() - opened < opts.guard then
        return
      end
      fn()
    end
  end
  require("relay.permission").stop_typing()
  local state = {
    buf = buf,
    tick = vim.api.nvim_buf_get_changedtick(buf),
    lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false),
    on_accept = opts.on_accept,
    on_reject = opts.on_reject,
    on_reply = opts.on_reply,
  }
  -- Asked over the review, still in sight: answered, it closes with
  -- what was typed; dismissed, the review is left as it was.
  local function reply()
    local prompt = require("common.prompt")
    prompt.open({
      title = "what to change",
      multiline = true,
      dock = config.prompt.style ~= "float" and vim.api.nvim_get_current_win() or nil,
      submit = config.keys.submit,
      newline = config.keys.newline,
      normal = config.keys.normal,
    }, function(text)
      if text == "" or state.closed then
        return
      end
      state.replied = text
      close(state)
    end)
    state.prompt = prompt.buf
  end

  local rb = vim.api.nvim_create_buf(false, true)
  state.review = rb
  vim.bo[rb].buftype = "nofile"
  vim.bo[rb].bufhidden = "wipe"
  vim.bo[rb].swapfile = false
  vim.api.nvim_buf_set_lines(rb, 0, -1, false, proposal)
  vim.bo[rb].filetype = vim.bo[buf].filetype
  pcall(vim.api.nvim_buf_set_name, rb, "relay://review/" .. vim.fn.bufname(buf))
  -- Bound with `common.help`, so `g?` lists them.
  local keys = {
    {
      config.keys.accept,
      guarded(function()
        accept(state)
      end),
      "apply this edit",
    },
    {
      config.keys.reject,
      guarded(function()
        close(state)
      end),
      "drop this edit",
    },
  }
  if state.on_reply then
    table.insert(keys, { config.keys.reply, guarded(reply), "say what to change instead" })
    vim.api.nvim_buf_create_user_command(rb, "RelayRevise", reply, {
      desc = "relay: drop this edit and say what to change",
    })
  end
  require("common.help").bind(rb, keys, { title = " relay review ", prefix = "relay: " })
  vim.api.nvim_buf_create_user_command(rb, "RelayAccept", function()
    accept(state)
  end, { desc = "relay: apply this edit" })
  vim.api.nvim_buf_create_user_command(rb, "RelayReject", function()
    close(state)
  end, { desc = "relay: drop this edit" })
  -- `:q` on the proposal is a reject too, and takes its tab along.
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = rb,
    once = true,
    callback = function()
      vim.schedule(function()
        close(state)
      end)
    end,
  })

  local title = opts.title or "relay: proposed edit"
  local hints = { { config.keys.accept, "accept" }, { config.keys.reject, "reject" } }
  if state.on_reply then
    table.insert(hints, { config.keys.reply, "reply" })
  end
  -- uatis, where it is there and can: it has the window's winbar, so
  -- the title and keys are said once instead.
  local ok, uatis = pcall(require, "uatis")
  if config.review.uatis and ok and type(uatis.compare) == "function" then
    state.uatis = uatis.compare(rb, vim.api.nvim_buf_get_lines(buf, 0, -1, false), {
      name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":~:."),
      live = true,
      on_close = function()
        state.uatis = nil
        vim.schedule(function()
          close(state)
        end)
      end,
    })
  end
  if state.uatis then
    state.tab = state.uatis.tab
    local win = vim.fn.bufwinid(rb)
    pcall(vim.api.nvim_win_set_cursor, win, { math.min(line, #proposal), 0 })
    local said = vim.tbl_map(function(h)
      return h[1] .. " " .. h[2]
    end, hints)
    notify.info(title .. " · " .. table.concat(said, " · "))
    return state
  end

  -- Not `:tab sbuffer`, which 'switchbuf' can turn into a jump to a
  -- window already showing the file.
  vim.cmd("tab split")
  vim.api.nvim_win_set_buf(0, buf)
  state.tab = vim.api.nvim_get_current_tabpage()
  local left = vim.api.nvim_get_current_win()
  vim.cmd("rightbelow vsplit")
  local right = vim.api.nvim_get_current_win()
  vim.api.nvim_win_set_buf(right, rb)
  for _, win in ipairs({ left, right }) do
    vim.api.nvim_win_call(win, function()
      vim.cmd("diffthis")
    end)
  end
  pcall(vim.api.nvim_win_set_cursor, right, { math.min(line, #proposal), 0 })
  local bar = require("common.bar")
  vim.wo[right].winbar = title:gsub("%%", "%%%%") .. "  " .. bar.hints(hints)
  -- One on the file's side too: a winbar on one window only would put
  -- the two sides a row apart.
  local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":~:.")
  vim.wo[left].winbar = (name ~= "" and name or "[No Name]"):gsub("%%", "%%%%")
  return state
end

--- Closes the review `open` returned, as a reject.
M.dismiss = close

return M
