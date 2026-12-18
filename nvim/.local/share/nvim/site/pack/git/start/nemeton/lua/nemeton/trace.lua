-- What one CI job printed, in a tab of its own.
--
-- A tab rather than a float, which is what every other window here is: a
-- build log is thousands of lines and is read by searching it -- `/
-- error`, `n`, `G` -- and a float over the middle of the editor is the
-- wrong shape for that. It is also the one thing this plugin shows that
-- you want to keep open while you go back to the code and look at what
-- it is complaining about, which is what tabs are.
--
-- The jobs window is left standing in the tab it was opened in, so
-- closing this one puts you back in front of the list of jobs.

local config = require("nemeton.config")
local detail = require("nemeton.detail")
local follow = require("nemeton.follow")
local glab = require("nemeton.glab")
local marks = require("nemeton.marks")
local session = require("nemeton.session")

local M = {}

M.buf = nil

-- The sixteen colours a runner names by number, as xterm draws them,
-- for a colourscheme that has not set `g:terminal_color_N`. One that has
-- is asked first: those are the colours its own terminal buffers use.
local XTERM = {
  "#000000",
  "#cd0000",
  "#00cd00",
  "#cdcd00",
  "#0000ee",
  "#cd00cd",
  "#00cdcd",
  "#e5e5e5",
  "#7f7f7f",
  "#ff0000",
  "#00ff00",
  "#ffff00",
  "#5c5cff",
  "#ff00ff",
  "#00ffff",
  "#ffffff",
}

--- Colour `n` of the 256 a terminal numbers: the sixteen above, then a
--- 6x6x6 cube, then a ramp of greys.
local function indexed(n)
  if n < 16 then
    local own = vim.g["terminal_color_" .. n]
    return type(own) == "string" and own or XTERM[n + 1]
  end
  if n < 232 then
    local steps = { 0, 95, 135, 175, 215, 255 }
    n = n - 16
    return ("#%02x%02x%02x"):format(
      steps[math.floor(n / 36) + 1],
      steps[math.floor(n / 6) % 6 + 1],
      steps[n % 6 + 1]
    )
  end
  local grey = 8 + 10 * (n - 232)
  return ("#%02x%02x%02x"):format(grey, grey, grey)
end

--- A colour with its saturation scaled by `config.job_log.saturation`,
--- lightness and hue left where they were. A runner picks its colours
--- for a terminal a glance away, and xterm's red at full strength is a
--- siren on every line of a stack trace; scaled down it still says red.
local function mute(hex)
  local factor = (config.job_log or {}).saturation
  if type(factor) ~= "number" or factor == 1 then
    return hex
  end
  local r = tonumber(hex:sub(2, 3), 16) / 255
  local g = tonumber(hex:sub(4, 5), 16) / 255
  local b = tonumber(hex:sub(6, 7), 16) / 255
  local hi, lo = math.max(r, g, b), math.min(r, g, b)
  local l = (hi + lo) / 2
  if hi == lo then
    return hex
  end
  local d = hi - lo
  local s = d / (1 - math.abs(2 * l - 1))
  local h
  if hi == r then
    h = ((g - b) / d) % 6
  elseif hi == g then
    h = (b - r) / d + 2
  else
    h = (r - g) / d + 4
  end
  s = math.max(0, math.min(1, s * factor))
  local c = (1 - math.abs(2 * l - 1)) * s
  local x = c * (1 - math.abs(h % 2 - 1))
  local m = l - c / 2
  local rgb = ({
    { c, x, 0 },
    { x, c, 0 },
    { 0, c, x },
    { 0, x, c },
    { x, 0, c },
    { c, 0, x },
  })[math.floor(h) % 6 + 1]
  local function byte(v)
    return math.floor((v + m) * 255 + 0.5)
  end
  return ("#%02x%02x%02x"):format(byte(rgb[1]), byte(rgb[2]), byte(rgb[3]))
end

--- One SGR escape's parameters, applied to the pen. Italic is not
--- among them: a log is not prose, and a terminal without the face
--- draws it as reverse video, which reads as a selection.
local function sgr(pen, params)
  local codes = {}
  for p in (params .. ";"):gmatch("([^;]*);") do
    table.insert(codes, tonumber(p) or 0)
  end
  local i = 1
  while i <= #codes do
    local c = codes[i]
    if c == 0 then
      for k in pairs(pen) do
        pen[k] = nil
      end
    elseif c == 1 then
      pen.bold = true
    elseif c == 22 then
      pen.bold = nil
    elseif c == 4 then
      pen.underline = true
    elseif c == 24 then
      pen.underline = nil
    elseif c == 7 then
      pen.reverse = true
    elseif c == 27 then
      pen.reverse = nil
    elseif c == 9 then
      pen.strikethrough = true
    elseif c == 29 then
      pen.strikethrough = nil
    elseif c >= 30 and c <= 37 then
      pen.fg = c - 30
    elseif c >= 90 and c <= 97 then
      pen.fg = c - 90 + 8
    elseif c == 39 then
      pen.fg = nil
    elseif c >= 40 and c <= 47 then
      pen.bg = c - 40
    elseif c >= 100 and c <= 107 then
      pen.bg = c - 100 + 8
    elseif c == 49 then
      pen.bg = nil
    elseif c == 38 or c == 48 then
      -- `38;5;n` is one of the 256, `38;2;r;g;b` any colour at all.
      local side = c == 38 and "fg" or "bg"
      if codes[i + 1] == 5 and codes[i + 2] then
        pen[side] = codes[i + 2] % 256
        i = i + 2
      elseif codes[i + 1] == 2 and codes[i + 4] then
        pen[side] = ("#%02x%02x%02x"):format(
          codes[i + 2] % 256,
          codes[i + 3] % 256,
          codes[i + 4] % 256
        )
        i = i + 4
      end
    end
    i = i + 1
  end
end

local FLAGS = { bold = "b", underline = "u", reverse = "r", strikethrough = "s" }

--- The group the pen draws in, and what it is: one group per distinct
--- pen, named for it, so a log of a thousand red lines makes one.
local function group(pen, groups)
  if not (pen.fg or pen.bg or pen.bold or pen.underline or pen.reverse or pen.strikethrough) then
    return nil
  end
  local function key(c)
    return type(c) == "number" and tostring(c) or c and c:sub(2) or "x"
  end
  local flags = ""
  for attr, letter in pairs(FLAGS) do
    if pen[attr] then
      flags = flags .. letter
    end
  end
  local letters = vim.split(flags, "")
  table.sort(letters)
  local name = ("NemetonAnsi_%s_%s_%s"):format(key(pen.fg), key(pen.bg), table.concat(letters))
  if not groups[name] then
    local hl, cterm = {}, {}
    for attr in pairs(FLAGS) do
      if pen[attr] then
        hl[attr], cterm[attr] = true, true
      end
    end
    for side, c in pairs({ fg = pen.fg, bg = pen.bg }) do
      if type(c) == "number" then
        hl[side] = mute(indexed(c))
        hl["cterm" .. side] = c
      elseif c then
        hl[side] = mute(c)
      end
    end
    hl.cterm = next(cterm) and cterm or nil
    groups[name] = hl
  end
  return name
end

--- A trace as lines a buffer can hold, and the colours to draw on them.
---
--- A runner's output is a terminal's: SGR escapes for the colours, `\r`
--- to rewrite a line in place, and GitLab's own `section_start:` markers
--- around each step. The escapes are read rather than drawn -- left in,
--- they are `<89>` soup with the log somewhere inside it -- and the
--- colours they set are what GitLab's own page shows: the command in
--- green, the failure in red, and the eye goes to both.
---
--- The carriage returns are a progress bar: each one rewrote the line,
--- so what the line ended up saying is the piece after the last of them
--- and the pieces before it are frames of an animation nobody is
--- watching. Keeping only the last is what a terminal would have shown.
--- The colour set in a frame that is thrown away still holds after it,
--- as it would on the terminal, and so does one set on a line above:
--- a pen stays down until it is reset.
---
--- Returns the lines; the spans `{ row, col, end_col, group }` on them,
--- zero-based, columns in bytes; and the groups those name, as
--- `nvim_set_hl` takes them. Pure, and public, because it is the half of
--- this module that can be tested without a forge or a window.
function M.log_lines(text)
  local out, spans, groups = {}, {}, {}
  local pen = {}
  for _, raw in ipairs(vim.split(tostring(text or ""), "\n", { plain = true })) do
    -- A line ending in `\r` was not rewritten, only ended twice.
    raw = raw:gsub("\r+$", "")
    -- `section_start:1699999999:step_script[collapsed=true]` and its
    -- `section_end` twin: machine-readable, and written in front of the
    -- heading a person actually wants. The marker goes, the heading
    -- stays.
    raw = raw:gsub("section_%a+:%d+:[%w_%-%.]+%[?[%w_=,]*%]?", "")
    local pieces, row_spans, col = {}, {}, 0
    local pos = 1
    while pos <= #raw do
      local at = raw:find("[%z\1-\8\11-\31\127]", pos)
      local chunk = raw:sub(pos, (at or #raw + 1) - 1)
      if #chunk > 0 then
        table.insert(pieces, chunk)
        local hl = group(pen, groups)
        local last = row_spans[#row_spans]
        if hl and last and last[3] == hl and last[2] == col then
          last[2] = col + #chunk
        elseif hl then
          table.insert(row_spans, { col, col + #chunk, hl })
        end
        col = col + #chunk
      end
      if not at then
        break
      end
      local c = raw:sub(at, at)
      pos = at + 1
      if c == "\r" then
        pieces, row_spans, col = {}, {}, 0
      elseif c == "\27" then
        local params, final = raw:match("^%[([%d;?]*)(%a)", pos)
        if final then
          if final == "m" and not params:find("?", 1, true) then
            sgr(pen, params)
          end
          pos = pos + 1 + #params + 1
        elseif raw:sub(pos, pos) == "]" then
          -- A window title or a hyperlink, ended by a bell or by `ESC \`;
          -- one never ended takes the rest of the line with it.
          local stop = raw:find("[\7\27]", pos)
          if not stop then
            pos = #raw + 1
          elseif raw:sub(stop, stop) == "\27" and raw:sub(stop + 1, stop + 1) == "\\" then
            pos = stop + 2
          else
            pos = stop + 1
          end
        end
        -- Anything else after an escape is not something this reads,
        -- and the escape alone goes.
      end
      -- ...as does any other control character: a bell, a backspace.
    end
    local row = #out
    table.insert(out, table.concat(pieces))
    for _, sp in ipairs(row_spans) do
      table.insert(spans, { row, sp[1], sp[2], sp[3] })
    end
  end
  -- A trace ends in a newline, and splitting on it leaves one empty
  -- string past the end that is not a line of anything.
  if out[#out] == "" then
    table.remove(out)
  end
  if #out == 0 then
    out = { "(this job printed nothing)" }
  end
  return out, spans, groups
end

local function draw(lines, spans, groups)
  if not (M.buf and vim.api.nvim_buf_is_valid(M.buf)) then
    return
  end
  vim.bo[M.buf].modifiable = true
  vim.api.nvim_buf_set_lines(M.buf, 0, -1, false, lines)
  vim.bo[M.buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(M.buf, marks.ui_ns, 0, -1)
  -- Set on every draw rather than once: a colourscheme loaded since
  -- clears them, and may have changed what colour 1 is.
  for name, hl in pairs(groups or {}) do
    vim.api.nvim_set_hl(0, name, hl)
  end
  for _, sp in ipairs(spans or {}) do
    vim.api.nvim_buf_set_extmark(M.buf, marks.ui_ns, sp[1], sp[2], {
      end_col = sp[3],
      hl_group = sp[4],
    })
  end
end

--- The tab this opened, closed. Only the tab: the buffer goes with it,
--- and the jobs window it was opened from is in another one.
local function close()
  if #vim.api.nvim_list_tabpages() > 1 then
    vim.cmd("tabclose")
  else
    -- The one tab there is cannot be closed. Wiping the buffer is the
    -- same gesture in a window that has nowhere to go.
    vim.cmd("bwipeout")
  end
  M.buf = nil
end

--- `job` is one of the objects `pipeline_jobs` returned: its id is what
--- the trace is asked for, and its name and status are what the tab is
--- called.
function M.open(job)
  local mr = session.current
  if not mr then
    session.notify("no merge request open — :Nemeton to pick one", vim.log.levels.WARN)
    return
  end
  if not (job and job.id) then
    return
  end

  vim.cmd("tabnew")
  M.buf = vim.api.nvim_get_current_buf()
  vim.bo[M.buf].buftype = "nofile"
  vim.bo[M.buf].bufhidden = "wipe"
  vim.bo[M.buf].swapfile = false
  -- Named after the job rather than after the plugin (in `head`): this
  -- is what the tabline has room to say, and "unit" is the answer to
  -- "which of these tabs is the failing one".
  local win = vim.api.nvim_get_current_win()
  vim.wo[win].wrap = false
  vim.wo[win].number = false
  vim.wo[win].relativenumber = false
  vim.wo[win].signcolumn = "no"
  vim.wo[win].spell = false

  local k = config.keys.log
  -- Named and headed again when a retry swaps the job in it.
  local function head()
    local was = vim.api.nvim_buf_get_name(M.buf)
    vim.api.nvim_buf_set_name(M.buf, ("nemeton://job/%s/%s"):format(job.id, job.name or "job"))
    -- A rename leaves the old name behind as a buffer of its own, the
    -- alternate file; a log of a job retried is not one to go back to.
    local stale = was ~= "" and vim.fn.bufnr(was) or -1
    if stale > 0 and stale ~= M.buf then
      vim.api.nvim_buf_delete(stale, { force = true })
    end
    local status = detail.status(job.status)
    vim.wo[win].winbar = ("%%#NemetonAuthor#%s%%*  %%#%s#%s %s%%*  %s"):format(
      job.name or "job",
      status and status.hl or "NemetonMeta",
      status and status.glyph or "",
      status and status.word or "",
      detail.hint({
        { k.refresh, "refresh" },
        { k.retry, "retry" },
      }, k.help)
    )
  end
  head()

  -- What a job is still doing, as GitLab spells it: more log to come.
  local LIVE = { running = true, pending = true, created = true, preparing = true }

  -- `quiet` is the refetch nobody asked for: no placeholder over the
  -- log being read, and the cursor left where it is unless it was
  -- following the end.
  local loading = false
  local function load(quiet)
    if not quiet then
      draw({ "…" })
    end
    loading = true
    local done = quiet and function() end or require("nemeton.spin").busy(M.buf)
    glab.job_trace(mr.root, job.id, function(text, err)
      loading = false
      done()
      if not (M.buf and vim.api.nvim_buf_is_valid(M.buf)) then
        return
      end
      if not text then
        if not quiet then
          draw({ "could not read the log: " .. tostring(err) })
        end
        return
      end
      local w = vim.fn.bufwinid(M.buf)
      local tailing = not quiet
        or w ~= -1 and vim.api.nvim_win_get_cursor(w)[1] == vim.api.nvim_buf_line_count(M.buf)
      local cursor = w ~= -1 and vim.api.nvim_win_get_cursor(w)
      draw(M.log_lines(text))
      w = vim.fn.bufwinid(M.buf)
      if w == -1 then
        return
      end
      local last = vim.api.nvim_buf_line_count(M.buf)
      if tailing then
        -- At the end of it, where a failure is. A log is read backwards
        -- from what went wrong far more often than forwards from the
        -- runner picking the job up.
        vim.api.nvim_win_set_cursor(w, { last, 0 })
      elseif cursor then
        vim.api.nvim_win_set_cursor(w, { math.min(cursor[1], last), cursor[2] })
      end
    end)
  end

  -- A running job, watched: its status asked for every few seconds and
  -- its log with it, until it stops. Only while the tab is in front --
  -- a log behind another tab is not being read, and a forge is not
  -- asked on its behalf; the next tick after it is back catches it up.
  local every = (config.job_log or {}).refresh
  if type(every) == "number" and every > 0 then
    local timer = vim.uv.new_timer()
    local buf = M.buf
    local function stop()
      if timer and not timer:is_closing() then
        timer:stop()
        timer:close()
      end
    end
    local ms = math.max(1, math.floor(every * 1000))
    timer:start(
      ms,
      ms,
      vim.schedule_wrap(function()
        if not vim.api.nvim_buf_is_valid(buf) then
          stop()
          return
        end
        if loading or not LIVE[job.status] then
          return
        end
        local shown = false
        for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
          if vim.api.nvim_win_get_buf(w) == buf then
            shown = true
          end
        end
        if not shown then
          return
        end
        loading = true
        glab.job(mr.root, job.id, function(now)
          loading = false
          if M.buf ~= buf or not vim.api.nvim_buf_is_valid(buf) then
            return
          end
          -- A retry swapped the job while this was asked: the answer is
          -- about the old one.
          if now and now.id == job.id and now.status and now.status ~= job.status then
            -- A copy: the one passed in is the jobs window's row.
            job = vim.tbl_extend("force", job, { status = now.status })
            head()
          end
          load(true)
        end)
      end)
    )
    vim.api.nvim_create_autocmd("BufWipeout", { buffer = buf, once = true, callback = stop })
  end

  local bindings = {
    { k.quit, close, "close this log" },
    -- A running job has more of it every second, and this is the one
    -- window here whose subject is still being written.
    {
      k.refresh,
      function()
        load()
      end,
      "refetch the log",
    },
    -- From the log, because the log is where you learn the failure was
    -- the runner's and not the code's. The tab follows the run it
    -- started: the retried job's log is finished, and the new one is
    -- what there is to watch.
    {
      k.retry,
      function()
        local buf = M.buf
        require("nemeton.jobs").retry(mr, job, function(new)
          if M.buf ~= buf or not vim.api.nvim_buf_is_valid(buf) then
            return
          end
          job = new
          head()
          load()
        end)
      end,
      "run this job again, after asking",
    },
    {
      k.browser,
      function()
        if job.web_url then
          follow.browse(job.web_url)
        end
      end,
      "open this job on GitLab",
    },
  }
  detail.bind(M.buf, bindings, k.help, " log ")

  load()
  return M.buf
end

return M
