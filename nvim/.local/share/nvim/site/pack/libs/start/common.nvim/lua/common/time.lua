-- How long ago something happened, said the same way by every plugin:
-- `40m`, `3d`, `2mo` where a column has to stay narrow, `3 days ago`
-- where there is room for words.
--
-- Timestamps are ISO 8601 as a forge writes them (`2024-06-01T11:20:00Z`,
-- an offset, fractions of a second) or epoch seconds as git writes them.
-- The ISO ones are turned into epoch seconds by arithmetic rather than
-- by `os.time`, which reads its argument as local time and leaves every
-- caller correcting for the zone and for summer time.

local M = {}

-- Days from 1970-01-01 to the civil date y-m-d (proleptic Gregorian).
local function days_from_civil(y, m, d)
  y = m <= 2 and y - 1 or y
  local era = math.floor(y / 400)
  local yoe = y - era * 400
  local doy = math.floor((153 * (m + (m > 2 and -3 or 9)) + 2) / 5) + d - 1
  local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
  return era * 146097 + doe - 719468
end

--- Epoch seconds for `t`: a number is taken as it is, an ISO 8601
--- string is read as UTC unless it carries an offset. nil for anything
--- else.
function M.parse(t)
  if type(t) == "number" then
    return t
  end
  if type(t) ~= "string" then
    return nil
  end
  local y, mo, d, rest = t:match("^(%d%d%d%d)-(%d%d)-(%d%d)(.*)$")
  if not y then
    return nil
  end
  local h, mi, s = rest:match("^[T ](%d%d):(%d%d):?(%d?%d?)")
  local epoch = days_from_civil(tonumber(y), tonumber(mo), tonumber(d)) * 86400
    + (tonumber(h) or 0) * 3600
    + (tonumber(mi) or 0) * 60
    + (tonumber(s) or 0)
  -- The minutes may be left out: `+02` is as much an offset as `+0200`.
  local sign, oh, om = rest:match("([+-])(%d%d):?(%d?%d?)$")
  if sign then
    local off = tonumber(oh) * 3600 + (tonumber(om) or 0) * 60
    epoch = sign == "+" and epoch - off or epoch + off
  end
  return epoch
end

local SECONDS = {
  { 365 * 86400, "y", "year" },
  { 30 * 86400, "mo", "month" },
  { 7 * 86400, "w", "week" },
  { 86400, "d", "day" },
  { 3600, "h", "hour" },
  { 60, "m", "minute" },
}

local function say(n, unit, long)
  if long then
    return ("%d %s%s ago"):format(n, unit[3], n == 1 and "" or "s")
  end
  return ("%d%s"):format(n, unit[2])
end

-- Noon of `t`'s local day: days counted between two noons are whole
-- whatever summer time did in between.
local function noon(t)
  local d = os.date("*t", t)
  return os.time({ year = d.year, month = d.month, day = d.day, hour = 12 })
end

--- How long before `opts.now` (the present) `t` was, or nil where `t`
--- cannot be read.
---
--- `opts.long`       -- "3 days ago" rather than "3d"
--- `opts.days`       -- counted in calendar days, so last night at 23:00
---                      is 1d ago at 08:00: "today" for anything since
---                      midnight. For a column of dates, not of moments
--- `opts.date_after` -- seconds past which the date is said instead
---                      ("12 Mar", "12 Mar 2023"): an age of 63 days is
---                      a number nobody converts back into a date
function M.ago(t, opts)
  opts = opts or {}
  local at = M.parse(t)
  if not at then
    return nil
  end
  local now = opts.now or os.time()
  local since = math.max(now - at, 0)
  if opts.date_after and since >= opts.date_after then
    local d = os.date("*t", at)
    local month = os.date("%b", at)
    if d.year == os.date("*t", now).year then
      return ("%d %s"):format(d.day, month)
    end
    return ("%d %s %d"):format(d.day, month, d.year)
  end
  if opts.days then
    local days = math.floor((noon(now) - noon(at)) / 86400 + 0.5)
    if days <= 0 then
      return "today"
    end
    for i = 1, 4 do
      local unit = SECONDS[i]
      local per = unit[1] / 86400
      if days >= per then
        return say(math.floor(days / per), unit, opts.long)
      end
    end
  end
  for _, unit in ipairs(SECONDS) do
    if since >= unit[1] then
      return say(math.floor(since / unit[1]), unit, opts.long)
    end
  end
  return opts.long and "just now" or "now"
end

--- How long something took, as a terminal agent says it: `12s`,
--- `1m 05s`, `1h 02m`.
function M.duration(ms)
  local s = math.floor((ms or 0) / 1000 + 0.5)
  if s < 60 then
    return s .. "s"
  end
  if s < 3600 then
    return ("%dm %02ds"):format(math.floor(s / 60), s % 60)
  end
  return ("%dh %02dm"):format(math.floor(s / 3600), math.floor(s % 3600 / 60))
end

return M
