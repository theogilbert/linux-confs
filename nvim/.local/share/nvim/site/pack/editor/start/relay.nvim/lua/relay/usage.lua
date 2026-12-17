-- How much of the account's allowance has gone: claude's quota windows
-- now, a copilot's credits later. Whatever the agent reports goes in as
-- meters -- `{ name, used, resets, state }`, `used` from 0 to 1, or
-- `text` for one that is not a share -- and comes out as one line, for
-- the answers window's winbar and for a statusline (`require("relay")
-- .usage()`).
local M = {}

-- The latest meters, by who reported them ("claude").
local reports = {}

-- Called with nothing whenever a report changes, so a winbar shown
-- elsewhere is drawn again.
local listeners = {}

function M.on_change(fn)
  table.insert(listeners, fn)
end

--- `meters` from `source` in place of what it said before.
function M.set(source, meters)
  reports[source] = meters
  for _, fn in ipairs(listeners) do
    pcall(fn)
  end
end

-- claude's windows, as its `rate_limit_event` names them; `hours`: named
-- by the hours left until it resets rather than by its length.
local WINDOWS = { { "five_hour", "5h", hours = true }, { "seven_day", "7d" } }

--- claude's `rate_limit_info`, as meters.
function M.claude(info)
  if type(info) ~= "table" then
    return
  end
  local windows = type(info.unifiedWindows) == "table" and info.unifiedWindows or {}
  local meters = {}
  for _, w in ipairs(WINDOWS) do
    local window = windows[w[1]]
    if not window and info.rateLimitType == w[1] then
      window = info
    end
    if type(window) == "table" and tonumber(window.utilization) then
      table.insert(meters, {
        name = w[2],
        hours = w.hours,
        used = tonumber(window.utilization),
        resets = tonumber(window.resetsAt),
        state = window.status,
      })
    end
  end
  if #meters > 0 then
    M.set("claude", meters)
  end
end

-- When a window starts again: the time today, the day otherwise.
local function when(ts)
  if not ts then
    return nil
  end
  local same_day = os.date("%Y-%m-%d", ts) == os.date("%Y-%m-%d")
  return os.date(same_day and "%H:%M" or "%a %H:%M", ts)
end

-- How a meter reads: a warning past `WARN`, an error once refused.
local WARN = 0.9

local function level(m)
  if m.state == "rejected" then
    return "error"
  end
  if (m.used and m.used >= WARN) or m.state == "allowed_warning" then
    return "warn"
  end
  return "ok"
end

-- A meter's name: the hours left until it resets, rounded up, for one
-- named so (`3h`), while that is still to come.
local function name(m)
  local left = m.hours and m.resets and m.resets - os.time()
  if left and left > 0 then
    return ("%dh"):format(math.ceil(left / 3600))
  end
  return m.name
end

--- The meters as `{ text, level }` pieces, by source, in the order
--- they came; empty before anything has reported.
function M.pieces()
  local out = {}
  for source, meters in pairs(reports) do
    local parts = {}
    for _, m in ipairs(meters) do
      local text
      if m.text then
        text = ("%s %s"):format(name(m), m.text)
      else
        text = ("%s %d%%"):format(name(m), math.floor(m.used * 100 + 0.5))
        if level(m) ~= "ok" and m.resets then
          text = text .. (" (resets %s)"):format(when(m.resets))
        end
      end
      table.insert(parts, { text, level(m) })
    end
    table.insert(out, { source = source, parts = parts })
  end
  table.sort(out, function(a, b)
    return a.source < b.source
  end)
  return out
end

--- One line: "claude · 3h 99% (resets 14:30) · 7d 13%"; "" before
--- anything has reported.
function M.line()
  local sources = {}
  for _, s in ipairs(M.pieces()) do
    local texts = { s.source }
    for _, p in ipairs(s.parts) do
      table.insert(texts, p[1])
    end
    table.insert(sources, table.concat(texts, " · "))
  end
  return table.concat(sources, "  ")
end

local GROUPS = { ok = "RelayUsage", warn = "RelayUsageWarn", error = "RelayUsageError" }

--- The meters coloured for a statusline: `only`'s, without its name,
--- or every source's after its name; "" before any has reported.
function M.colored(only)
  local sources = {}
  for _, s in ipairs(M.pieces()) do
    if not only or s.source == only then
      local texts = only and {} or { "%#RelayUsage#" .. s.source }
      for _, p in ipairs(s.parts) do
        table.insert(texts, "%#" .. GROUPS[p[2]] .. "#" .. p[1]:gsub("%%", "%%%%"))
      end
      table.insert(sources, table.concat(texts, "%#RelayUsage# · "))
    end
  end
  return table.concat(sources, "  ")
end

--- The same, every source, right-aligned, for a winbar or statusline.
function M.winbar()
  local colored = M.colored()
  if colored == "" then
    return ""
  end
  return "%=" .. colored .. " %*"
end

--- For the specs: forget every report.
function M.reset()
  reports = {}
end

return M
