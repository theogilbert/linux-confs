-- Two selections compared: what region B does differently from region A.
--
-- Nothing to do with git. The first selection is held, the second is
-- compared against it, and B is drawn exactly as a view draws a file --
-- marks on its own rows, A's lines as before-images above them -- by
-- the same `diff.compute` and `overlay.render`, told where in the buffer
-- the region starts (`opts.first_row`). The premise holds as far as a
-- region can hold it: B is the reader's own rows, in their own buffer,
-- with their own colours; only A is a copy.
--
-- A sibling of `view.lua`, not a mode of it, as `conflict.lua` is. A
-- view is a root, a revision, the list, read marks and a walk to the
-- next file, and none of that has anything to say about two selections.
--
-- Both sides are taken when the comparison is made. An edit inside B
-- ends it: the marks would go on describing lines that are no longer
-- there. An edit above B only moves it, and the marks move with it --
-- they are extmarks.
--
-- It opens in a tab of its own, as one commit on show does, and `q`
-- closes the tab: a comparison of two selections is somewhere to go and
-- come back from, not a mode the tab it was started in is left in.
--
-- The buffer is still the reader's, and marks are the buffer's, so they
-- show in the tab it was started from too while the comparison lasts.
-- That is also why it has the buffer while it is on: a review annotating
-- the same buffer is closed first and handed the buffer back after,
-- since both draw in the overlay's one namespace and each would clear
-- the other's marks on its next render.

local config = require("uatis.config")
local diff = require("uatis.diff")
local overlay = require("uatis.overlay")
local oldside = require("uatis.oldside")
local keys = require("uatis.keys")
local ui = require("uatis.ui")
local notify = require("uatis.notify")

local M = {}

-- B's bufnr -> state. One comparison per buffer, like a view.
local regions = {}

--- The selection waiting for a second one: { bufnr, id }, `id` the
--- extmark spanning it. One at a time: a second selection is what it is
--- waiting for.
local pending

--- Where the selections are kept: one extmark per region, spanning its
--- rows, so a region moves with edits above it. Apart from the overlay's
--- namespace, which every render clears.
M.ns = vim.api.nvim_create_namespace("uatis_region")

function M.get(bufnr)
  local r = regions[bufnr]
  if r and not vim.api.nvim_buf_is_valid(bufnr) then
    regions[bufnr] = nil
    return nil
  end
  return r
end

-- ------------------------------------------------------------------
-- Selections
-- ------------------------------------------------------------------

--- An extmark over rows `first`..`last` (1-based, inclusive) of `bufnr`.
--- Ends at the end of the last row rather than at the start of the one
--- after, which does not exist when the region runs to the end of the
--- buffer.
---
--- `look`, where given, is how it is drawn: { hl, label } bands the rows
--- in `hl` and hangs `label` off the end of the first. `id` re-draws an
--- extmark already there.
local function span(bufnr, first, last, look, id)
  local text = vim.api.nvim_buf_get_lines(bufnr, last - 1, last, false)[1] or ""
  local opts = {
    id = id,
    end_row = last - 1,
    end_col = #text,
    right_gravity = false,
    end_right_gravity = true,
  }
  if look then
    opts.hl_group = look.hl
    opts.hl_eol = true
    opts.virt_text = { { "  " .. look.label, "UatisMeta" } }
    opts.virt_text_pos = "eol"
    opts.priority = 90
  end
  return vim.api.nvim_buf_set_extmark(bufnr, M.ns, first - 1, 0, opts)
end

--- How A looks while it waits for B, and once B is compared against it.
local WAITING = { hl = "UatisRegionPending", label = "A · select B" }
local COMPARED = { hl = "UatisRegionA", label = "A" }

--- The rows an extmark spans now, 1-based and inclusive; nil where it
--- is gone.
local function rows_of(bufnr, id)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return nil
  end
  local m = vim.api.nvim_buf_get_extmark_by_id(bufnr, M.ns, id, { details = true })
  if not m[1] then
    return nil
  end
  return m[1] + 1, (m[3].end_row or m[1]) + 1
end

--- What a region is called where the reader is told about it:
--- `calc.lua:10–30`.
local function name_of(bufnr, first, last)
  local name = vim.api.nvim_buf_get_name(bufnr)
  name = name ~= "" and vim.fn.fnamemodify(name, ":~:.") or ("[buffer " .. bufnr .. "]")
  return ("%s:%d–%d"):format(name, first, last)
end

M.name_of = name_of

-- ------------------------------------------------------------------
-- Drawing
-- ------------------------------------------------------------------

--- The window B is shown in: the one it was compared in while that still
--- shows it, else any.
local function window(r)
  if r.win and vim.api.nvim_win_is_valid(r.win) and vim.api.nvim_win_get_buf(r.win) == r.bufnr then
    return r.win
  end
  local win = vim.fn.bufwinid(r.bufnr)
  return win ~= -1 and win or nil
end

local function render(r)
  r.gen = r.gen + 1
  local gen = r.gen
  local first, last = rows_of(r.bufnr, r.id)
  if not first then
    return M.close(r.bufnr)
  end
  local new_lines = vim.api.nvim_buf_get_lines(r.bufnr, first - 1, last, false)
  if r.backend ~= "line" then
    r.pending = true
    vim.cmd("redrawstatus")
  end
  diff.compute(table.concat(r.old_lines, "\n"), table.concat(new_lines, "\n"), {
    backend = r.backend,
    path = r.path,
    bufnr = r.bufnr,
  }, function(result)
    if regions[r.bufnr] ~= r or r.gen ~= gen or not vim.api.nvim_buf_is_valid(r.bufnr) then
      return
    end
    local added, removed = 0, 0
    for _, hk in ipairs(result.hunks or {}) do
      added, removed = added + hk.count_b, removed + hk.count_a
    end
    r.added, r.removed, r.pending = added, removed, false
    r.engine, r.unavailable, r.prose = result.engine, result.unavailable, result.prose
    r.first, r.last = first, last
    -- The fields `oldside` reads a view by, for the window A goes in side
    -- by side: the old text and the backend's alignment, and where in
    -- the buffer the new side starts.
    r.first_row, r.rows = first - 1, last - first + 1
    r.old_text = table.concat(r.old_lines, "\n")
    r.hunks, r.pairs, r.anchor, r.precise = result.hunks or {}, result.pairs, result.anchor, result.precise
    r.del_hunks = (result.drawn or result).hunks or {}
    local refit, rowwise
    r.anchors, r.del_fine, refit, rowwise = overlay.render(r.bufnr, window(r), result,
      result.drawn and result.drawn.old_lines or r.old_lines,
      { first_row = r.first_row, rows = r.rows, indent_anywhere = true,
        before = r.layout ~= "side" })
    r.del_spans = oldside.deletions(result, r.old_lines, function(row)
      return vim.api.nvim_buf_get_lines(r.bufnr, r.first_row + row - 1, r.first_row + row, false)[1]
    end, refit, rowwise)
    if r.layout == "side" then
      oldside.refresh(r)
    end
    r.renders = r.renders + 1
    vim.cmd("redrawstatus")
  end)
end

-- ------------------------------------------------------------------
-- Moving
-- ------------------------------------------------------------------

--- To the next or previous change, as `]c` does in a view. Nothing
--- beyond the region: there is no next file to step into.
function M.step(r, dir)
  local win = window(r)
  if not win then
    return
  end
  local cur = vim.api.nvim_win_get_cursor(win)[1]
  local base = r.first - 1
  local target
  if dir > 0 then
    for _, a in ipairs(r.anchors or {}) do
      if a + base > cur then
        target = a + base
        break
      end
    end
  else
    for i = #(r.anchors or {}), 1, -1 do
      if r.anchors[i] + base < cur then
        target = r.anchors[i] + base
        break
      end
    end
  end
  if not target then
    notify.info(dir > 0 and "no change below" or "no change above")
    return
  end
  local text = vim.api.nvim_buf_get_lines(r.bufnr, target - 1, target, false)[1] or ""
  vim.api.nvim_win_set_cursor(win, { target, (text:find("%S") or 1) - 1 })
  vim.api.nvim_win_call(win, function()
    vim.cmd("normal! zz")
  end)
  if r.layout == "side" then
    oldside.land(r, target)
  end
end

--- Inline, or A in a window of its own to the left of B.
function M.choose_layout(r, layout)
  if regions[r.bufnr] ~= r then
    return
  end
  r.layout = layout
  if layout == "side" then
    r.win = window(r)
    oldside.open(r)
  else
    oldside.close(r)
  end
  render(r)
end

local function toggle_backend(r)
  r.backend = r.backend == "line" and "struct" or "line"
  render(r)
end

-- ------------------------------------------------------------------
-- Lifetime
-- ------------------------------------------------------------------

local function setup_keymaps(r)
  local v = config.keys.view
  r.saved_keys = keys.apply(r.bufnr, "n", {
    { lhs = v.hunk_next, rhs = function() M.step(r, 1) end,
      opts = { desc = "Uatis - Next change in the region" } },
    { lhs = v.hunk_prev, rhs = function() M.step(r, -1) end,
      opts = { desc = "Uatis - Previous change in the region" } },
    { lhs = v.diff_mode, rhs = function() toggle_backend(r) end,
      opts = { desc = "Uatis - Toggle structural/line diff" } },
    { lhs = config.keys.region.quit, rhs = function() M.close(r.bufnr) end,
      opts = { desc = "Uatis - End the region comparison" } },
    { lhs = v.layout, rhs = function()
      M.choose_layout(r, r.layout == "side" and "inline" or "side")
    end, opts = { desc = "Uatis - Toggle region A beside B" } },
  })
end

local function setup_watchers(r)
  vim.api.nvim_buf_attach(r.bufnr, false, {
    -- An edit inside B ends the comparison; one above or below it leaves
    -- the marks where the extmarks carry them. Rows as they were before
    -- the edit, which is what `first`/`last` still hold.
    on_lines = function(_, _, _, top, bottom)
      if regions[r.bufnr] ~= r then
        return true
      end
      if top < r.last and bottom >= r.first and r.live then
        vim.schedule(function()
          if regions[r.bufnr] == r then
            render(r)
          end
        end)
        return
      end
      if top < r.last and bottom >= r.first then
        vim.schedule(function()
          if regions[r.bufnr] == r then
            M.close(r.bufnr)
            notify.info("region comparison ended: B was edited")
          end
        end)
        return true
      end
      vim.schedule(function()
        if regions[r.bufnr] == r then
          local first, last = rows_of(r.bufnr, r.id)
          if first then
            r.first, r.last = first, last
          end
        end
      end)
    end,
    on_detach = function()
      vim.schedule(function()
        M.close(r.bufnr)
      end)
    end,
  })
  r.augroup = vim.api.nvim_create_augroup("UatisRegion" .. r.bufnr, { clear = true })
  -- The window A is in follows the cursor through B, as the old window
  -- beside a reviewed file follows it.
  vim.api.nvim_create_autocmd("CursorMoved", {
    group = r.augroup,
    buffer = r.bufnr,
    callback = function()
      local win = window(r)
      if regions[r.bufnr] == r and r.layout == "side" and win then
        oldside.sync(r, vim.api.nvim_win_get_cursor(win)[1])
      end
    end,
  })
  -- It ends with its tab, or its window, or B going from that window --
  -- not with B leaving some other window, since B is the reader's buffer
  -- and is likely open in the tab the comparison started from.
  local function gone()
    vim.schedule(function()
      if regions[r.bufnr] ~= r then
        return
      end
      if not (r.win and vim.api.nvim_win_is_valid(r.win)
          and vim.api.nvim_win_get_buf(r.win) == r.bufnr) then
        M.close(r.bufnr)
      end
    end)
  end
  vim.api.nvim_create_autocmd("BufUnload", {
    group = r.augroup,
    buffer = r.bufnr,
    callback = function()
      vim.schedule(function()
        M.close(r.bufnr)
      end)
    end,
  })
  vim.api.nvim_create_autocmd({ "TabClosed", "WinClosed", "BufWinEnter" }, {
    group = r.augroup,
    callback = gone,
  })
end

--- Compares rows `first`..`last` of `bufnr` against `a`: { lines,
--- name }, in a tab of its own showing `bufnr`. `opts.live` redraws on
--- an edit inside B instead of ending; `opts.on_close()` is called once
--- when it ends, however it ends.
local function open(bufnr, first, last, a, opts)
  opts = opts or {}
  M.close(bufnr)
  -- The buffer is ours while this lasts: see the module comment.
  local view = require("uatis.view")
  if view.get(bufnr) then
    view.close(bufnr)
  end
  local name = vim.api.nvim_buf_get_name(bufnr)
  local ft = vim.bo[bufnr].filetype
  -- B's window, copied into a tab of its own: same buffer, same place.
  vim.cmd("tab split")
  local win = vim.api.nvim_get_current_win()
  -- A caller handing over a buffer that is not on screen (`compare`).
  if vim.api.nvim_win_get_buf(win) ~= bufnr then
    vim.api.nvim_win_set_buf(win, bufnr)
  end
  local tab = vim.api.nvim_get_current_tabpage()
  if config.tab.name then
    vim.api.nvim_tabpage_set_var(tab, config.tab.name, "region")
  end
  local r = {
    tab = tab,
    bufnr = bufnr,
    win = win,
    id = span(bufnr, first, last),
    first = first,
    last = last,
    old_lines = a.lines,
    old_text = table.concat(a.lines, "\n"),
    a_name = a.name,
    a_buf = a.bufnr,
    a_id = a.id,
    -- difftastic picks its parser from the extension; a buffer with no
    -- name is asked about by its filetype instead.
    path = name ~= "" and name or ("region." .. (ft ~= "" and ft or "txt")),
    backend = config.diff.default_backend,
    layout = "inline",
    -- For `oldside`, which takes this for a view.
    region = true,
    live = opts.live,
    on_close = opts.on_close,
    old_name = "uatis://region/" .. a.name,
    filetype = ft ~= "" and ft or nil,
    gen = 0,
    renders = 0,
    added = 0,
    removed = 0,
    -- Never our own expression, nor another annotator's: see
    -- `saved_winbar` in view.lua.
    saved_winbar = (function()
      local w = vim.wo[win].winbar
      if w == ui.VIEW_WINBAR or w == ui.CONFLICT_WINBAR or w == ui.REGION_WINBAR then
        return ""
      end
      return w
    end)(),
  }
  regions[bufnr] = r
  overlay.setup_highlights()
  setup_keymaps(r)
  setup_watchers(r)
  vim.wo[win].winbar = ui.REGION_WINBAR
  vim.api.nvim_win_set_cursor(win, { first, 0 })
  vim.api.nvim_win_call(win, function()
    vim.cmd("normal! zt")
  end)
  render(r)
  return r
end

--- Compares `bufnr` (rows `opts.first`..`opts.last`, the whole buffer
--- by default) against `old_lines`, which need not be in any buffer:
--- the comparison `select` makes of two selections, for a caller that
--- has the old text already. `opts.name` is what the old side is
--- called; `opts.live` and `opts.on_close` as `open` takes them.
--- Returns the comparison, nil where `bufnr` is empty or invalid.
function M.compare(bufnr, old_lines, opts)
  opts = opts or {}
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return nil
  end
  local count = vim.api.nvim_buf_line_count(bufnr)
  local first = math.max(1, opts.first or 1)
  local last = math.min(count, opts.last or count)
  if first > last then
    return nil
  end
  return open(bufnr, first, last, { lines = old_lines, name = opts.name or "before" }, opts)
end

--- Takes rows `line1`..`line2` of the current buffer: as A where nothing
--- is held, else as B, compared against the A held.
function M.select(line1, line2)
  local bufnr = vim.api.nvim_get_current_buf()
  local first, last = math.min(line1, line2), math.max(line1, line2)
  if pending then
    local a_first, a_last = rows_of(pending.bufnr, pending.id)
    if not a_first then
      pending = nil
    elseif pending.bufnr == bufnr and first <= a_last and last >= a_first then
      notify.warn("B overlaps A; :UatisRegion cancel to choose A again")
      return
    else
      local a = {
        lines = vim.api.nvim_buf_get_lines(pending.bufnr, a_first - 1, a_last, false),
        name = name_of(pending.bufnr, a_first, a_last),
        -- The band goes with A into the comparison, greyed: where it was
        -- taken from stays visible for as long as B is measured by it.
        bufnr = pending.bufnr,
        id = span(pending.bufnr, a_first, a_last, COMPARED, pending.id),
      }
      pending = nil
      return open(bufnr, first, last, a)
    end
  end
  overlay.setup_highlights()
  pending = { bufnr = bufnr, id = span(bufnr, first, last, WAITING) }
  notify.info(("region A is %s; select B to compare"):format(name_of(bufnr, first, last)))
  vim.cmd("redrawstatus")
end

--- Drops the selection waiting for a second one.
function M.cancel_pending()
  if not pending then
    return false
  end
  if vim.api.nvim_buf_is_valid(pending.bufnr) then
    pcall(vim.api.nvim_buf_del_extmark, pending.bufnr, M.ns, pending.id)
  end
  pending = nil
  vim.cmd("redrawstatus")
  return true
end

--- The selection waiting for a second one, as { bufnr, first, last },
--- or nil.
function M.pending()
  if not pending then
    return nil
  end
  local first, last = rows_of(pending.bufnr, pending.id)
  if not first then
    pending = nil
    return nil
  end
  return { bufnr = pending.bufnr, first = first, last = last }
end

function M.close(bufnr)
  local r = regions[bufnr]
  if not r then
    return
  end
  regions[bufnr] = nil
  if r.augroup then
    pcall(vim.api.nvim_del_augroup_by_id, r.augroup)
  end
  oldside.close(r)
  if r.a_buf and vim.api.nvim_buf_is_valid(r.a_buf) then
    pcall(vim.api.nvim_buf_del_extmark, r.a_buf, M.ns, r.a_id)
  end
  if vim.api.nvim_buf_is_valid(bufnr) then
    overlay.clear(bufnr)
    pcall(vim.api.nvim_buf_del_extmark, bufnr, M.ns, r.id)
    keys.restore(bufnr, "n", r.saved_keys)
  end
  local win = r.win
  if win and vim.api.nvim_win_is_valid(win) and vim.wo[win].winbar == ui.REGION_WINBAR then
    vim.wo[win].winbar = r.saved_winbar
  end
  -- ...and its tab. Never the last one: nvim will not close it.
  if r.tab and vim.api.nvim_tabpage_is_valid(r.tab) and #vim.api.nvim_list_tabpages() > 1 then
    pcall(vim.cmd, "tabclose " .. vim.api.nvim_tabpage_get_number(r.tab))
  end
  -- ...and the buffer handed back to a review that would have it.
  vim.schedule(function()
    require("uatis.pane").refollow()
  end)
  if r.on_close then
    r.on_close()
  end
end

--- Ends what the current buffer has: its comparison, else the selection
--- waiting for B. Says so when there was neither.
function M.cancel()
  local bufnr = vim.api.nvim_get_current_buf()
  -- A's window is part of the comparison: ending it from there ends B's.
  local beside = oldside.view_for(bufnr)
  if beside and beside.region then
    bufnr = beside.bufnr
  end
  if regions[bufnr] then
    M.close(bufnr)
    return
  end
  if not M.cancel_pending() then
    notify.info("no region selected")
  end
end

--- What the winbar and `status()` say about a comparison.
function M.state(r)
  return {
    a = r.a_name,
    b = name_of(r.bufnr, r.first, r.last),
    added = r.added,
    removed = r.removed,
    backend = r.backend,
    pending = r.pending == true,
    degraded = r.unavailable == true,
    prose = r.prose == true,
  }
end

return M
