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

local comments_ns = vim.api.nvim_create_namespace("relay.review.comments")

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
      state.on_reply(unpack(state.replied))
    end)
  elseif not state.accepted and state.on_reject then
    vim.schedule(state.on_reject)
  end
  -- Back to the tab it was opened from rather than the one after it,
  -- where the user was in the review: in it still, or it gone already
  -- (uatis closed it, or `:q`).
  local here = not vim.api.nvim_tabpage_is_valid(state.tab)
    or vim.api.nvim_get_current_tabpage() == state.tab
  if vim.api.nvim_tabpage_is_valid(state.tab) and #vim.api.nvim_list_tabpages() > 1 then
    vim.cmd.tabclose(vim.api.nvim_tabpage_get_number(state.tab))
  end
  if here and state.from ~= state.tab and vim.api.nvim_tabpage_is_valid(state.from) then
    vim.api.nvim_set_current_tabpage(state.from)
  end
  if vim.api.nvim_buf_is_valid(state.review) then
    vim.api.nvim_buf_delete(state.review, { force = true })
  end
end

-- Something else opened in `win`, the proposal's (a definition gone to,
-- `:edit`): in a tab of its own instead, the proposal back where it was
-- with `view`. Left like that, it would be refused unsaid.
local function aside(state, win, view)
  local buf, at = vim.api.nvim_win_get_buf(win), vim.api.nvim_win_get_cursor(win)
  vim.api.nvim_win_set_buf(win, state.review)
  vim.api.nvim_win_call(win, function()
    if not state.uatis then
      vim.cmd("diffthis")
      vim.wo[win].winbar = state.winbar
    end
    vim.fn.winrestview(view)
  end)
  vim.cmd("tabnew")
  local empty = vim.api.nvim_get_current_buf()
  vim.api.nvim_win_set_buf(0, buf)
  pcall(vim.api.nvim_win_set_cursor, 0, at)
  if empty ~= buf and vim.api.nvim_buf_is_valid(empty) then
    vim.api.nvim_buf_delete(empty, { force = true })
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

-- Where in the proposal the user is, for what they say about it:
-- `{ first, last, text, selected }`, `text` the lines there, or just
-- what is selected, which is then left.
local function place(range)
  if range then
    local text = vim.api.nvim_buf_get_lines(0, range[1] - 1, range[2], false)
    return { first = range[1], last = range[2], text = text, selected = true }
  end
  local mode = vim.fn.mode()
  if not mode:find("^[vV\22]") then
    local at = vim.api.nvim_win_get_cursor(0)[1]
    return { first = at, last = at, text = { vim.api.nvim_get_current_line() }, selected = false }
  end
  local from, to = vim.fn.getpos("v"), vim.fn.getpos(".")
  local text = vim.fn.getregion(from, to, { type = mode })
  vim.cmd("normal! \27")
  return {
    first = math.min(from[2], to[2]),
    last = math.max(from[2], to[2]),
    text = text,
    selected = true,
  }
end

-- The review's winbar: its title, the conversation's mode where there
-- is one, and its keys.
local function winbar(state)
  local mode = state.mode and ("  mode: " .. state.mode) or ""
  return (state.title .. mode):gsub("%%", "%%%%")
    .. "  "
    .. require("common.bar").hints(state.hints)
end

-- `proposal` is the whole file as the edit leaves it; `line` is where
-- the edit starts, for the cursor.
--
-- `opts.on_accept(lines)` takes the place of applying the proposal to
-- `buf`, and `opts.on_reject()` is called when it is dropped or its tab
-- closed; `opts.title` is what the winbar calls it. `opts.on_reply(text,
-- sent)`, when given, makes `keys.reply` ask what to change, in a prompt
-- docked under the proposal, and is called once the review is closed
-- with what was typed, as it is and with where in the proposal the user
-- was, for the agent. `opts.on_comment(text, sent)`, when given, is
-- what `keys.reply` calls instead, at once, the review left open to be
-- accepted or not; only `keys.redo` is `on_reply` then.
-- `opts.mode` is the conversation's mode, shown with the title, and
-- `opts.on_mode(state)` switches it on `keys.mode`, returning the mode
-- it is then in.
-- `opts.guard`: milliseconds after it opens that its keys do nothing,
-- and while keys keep coming closer together than that (its commands
-- are typed, not stray).
function M.open(buf, proposal, line, opts)
  opts = opts or {}
  -- Held while keys keep coming, as a question's are.
  local held = opts.guard and require("common.confirm").guard(opts.guard)
  local function guarded(fn)
    return function()
      if held and held() then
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
    mode = opts.mode,
    -- Where it goes back to once closed.
    from = vim.api.nvim_get_current_tabpage(),
  }
  -- Asked over the review, still in sight: answered, it closes with
  -- what was typed, or with `comment` is left open, marked with it;
  -- dismissed, it is left as it was.
  local function say(range, comment)
    local prompt = require("common.prompt")
    local at = place(range)
    local lines = at.first == at.last and ("line %d"):format(at.first)
      or ("lines %d-%d"):format(at.first, at.last)
    prompt.open({
      title = (comment and "comment · " or "what to change · ") .. lines,
      multiline = true,
      dock = config.prompt.style ~= "float" and vim.api.nvim_get_current_win() or nil,
      submit = config.keys.submit,
      newline = config.keys.newline,
      normal = config.keys.normal,
    }, function(text)
      if text == "" or state.closed then
        return
      end
      local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":.")
      local said = { text, require("relay.prompt").placed(text, name, at) }
      if comment then
        local row = math.min(at.last, vim.api.nvim_buf_line_count(state.review)) - 1
        vim.api.nvim_buf_set_extmark(state.review, comments_ns, row, 0, {
          virt_text = { { " ▸ " .. text:gsub("\n.*", " …"), "DiagnosticVirtualTextInfo" } },
        })
        return opts.on_comment(unpack(said))
      end
      state.replied = said
      close(state)
    end)
    state.prompt = prompt.buf
  end

  local rb = vim.api.nvim_create_buf(false, true)
  state.review = rb
  vim.bo[rb].buftype = "nofile"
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
    local redo = { config.keys.redo }
    if opts.on_comment then
      table.insert(keys, {
        config.keys.reply,
        guarded(function()
          say(nil, true)
        end),
        "send a comment, still to accept or drop it (on the selection, in visual mode)",
        mode = { "n", "x" },
      })
      vim.api.nvim_buf_create_user_command(rb, "RelayComment", function(args)
        say(args.range > 0 and { args.line1, args.line2 } or nil, true)
      end, { range = true, desc = "relay: send a comment on this edit" })
    else
      table.insert(redo, 1, config.keys.reply)
    end
    table.insert(keys, {
      redo,
      guarded(function()
        say()
      end),
      "drop this edit and say what to change (about the selection, in visual mode)",
      mode = { "n", "x" },
    })
    vim.api.nvim_buf_create_user_command(rb, "RelayRevise", function(args)
      say(args.range > 0 and { args.line1, args.line2 } or nil)
    end, {
      range = true,
      desc = "relay: drop this edit and say what to change",
    })
  end
  if opts.on_mode then
    table.insert(keys, {
      config.keys.mode,
      function()
        state.mode = opts.on_mode(state)
        if state.winbar then
          state.winbar = winbar(state)
          for _, win in ipairs(vim.fn.win_findbuf(rb)) do
            vim.wo[win].winbar = state.winbar
          end
        end
      end,
      "switch the conversation's mode (this edit is still to accept or drop)",
    })
  end
  require("common.help").bind(rb, keys, { title = " relay review ", prefix = "relay: " })
  vim.api.nvim_buf_create_user_command(rb, "RelayAccept", function()
    accept(state)
  end, { desc = "relay: apply this edit" })
  vim.api.nvim_buf_create_user_command(rb, "RelayReject", function()
    close(state)
  end, { desc = "relay: drop this edit" })
  -- Before uatis is told, which would end with the proposal's window
  -- showing something else.
  vim.api.nvim_create_autocmd("BufWinLeave", {
    buffer = rb,
    callback = function()
      local win = vim.fn.win_findbuf(rb)[1]
      local view = win and vim.api.nvim_win_call(win, vim.fn.winsaveview)
      vim.schedule(function()
        if state.closed or #vim.fn.win_findbuf(rb) > 0 then
          return
        end
        if win and vim.api.nvim_win_is_valid(win) then
          return aside(state, win, view)
        end
        close(state)
      end)
    end,
  })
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

  require("relay.lsp").attach(rb, buf)

  local title = opts.title or "relay: proposed edit"
  local hints = { { config.keys.accept, "accept" }, { config.keys.reject, "reject" } }
  if state.on_reply then
    if opts.on_comment then
      table.insert(hints, { config.keys.reply, "comment" })
    end
    table.insert(hints, { config.keys.redo, "redo" })
  end
  if opts.on_mode then
    table.insert(hints, { config.keys.mode, "mode" })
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
    local mode = state.mode and (" · mode: " .. state.mode) or ""
    notify.info(title .. mode .. " · " .. table.concat(said, " · "))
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
  state.title, state.hints = title, hints
  state.winbar = winbar(state)
  vim.wo[right].winbar = state.winbar
  -- One on the file's side too: a winbar on one window only would put
  -- the two sides a row apart.
  local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":~:.")
  vim.wo[left].winbar = (name ~= "" and name or "[No Name]"):gsub("%%", "%%%%")
  return state
end

--- Closes the review `open` returned, as a reject.
M.dismiss = close
M.accept = accept

return M
