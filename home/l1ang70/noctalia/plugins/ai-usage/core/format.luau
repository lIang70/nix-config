--!nonstrict
-- Text and color formatting shared by the bar capsule and the panel.

local M = {}

local SYMBOLS = {
  CNY = "¥",
  USD = "$",
  EUR = "€",
  GBP = "£",
  JPY = "¥",
}

local STATUS_COLOR = {
  ok = "primary",
  stale = "secondary",
  empty = "secondary",
  error = "error",
  auth_required = "error",
  not_installed = "error",
  unconfigured = "error",
  disabled = "on_surface_variant",
  loading = "on_surface_variant",
}

-- Lua strings are byte arrays, so `string.sub(text, 1, n)` can cut a
-- multi-byte character in half. Noctalia serialises published state with
-- nlohmann::json, which throws on invalid UTF-8 and unwinds through the plugin
-- call, so a half character in a CLI stderr message used to abort a refresh.
-- Clip on character boundaries and drop bytes that are not part of a valid
-- sequence: arkcli/bl error text is translated, not sanitised.
local function sequenceLength(byte)
  if byte == nil then return 0 end
  if byte < 0x80 then return 1 end
  if byte >= 0xC2 and byte <= 0xDF then return 2 end
  if byte >= 0xE0 and byte <= 0xEF then return 3 end
  if byte >= 0xF0 and byte <= 0xF4 then return 4 end
  return 0
end

-- Returns the codepoint of a well-formed sequence, or nil for an overlong
-- encoding, a surrogate or an out-of-range value.
local function decodeSequence(text, index, length)
  local first = string.byte(text, index)
  if length == 1 then return first end

  local codepoint = first % (2 ^ (7 - length))
  for offset = 1, length - 1 do
    local byte = string.byte(text, index + offset)
    if byte == nil or byte < 0x80 or byte > 0xBF then return nil end
    codepoint = codepoint * 64 + (byte - 0x80)
  end

  if length == 2 and codepoint < 0x80 then return nil end
  if length == 3 and codepoint < 0x800 then return nil end
  if length == 4 and codepoint < 0x10000 then return nil end
  if codepoint > 0x10FFFF then return nil end
  if codepoint >= 0xD800 and codepoint <= 0xDFFF then return nil end
  return codepoint
end

-- `max_bytes` counts bytes, matching how the providers size their CLI output;
-- the cut itself lands on a character boundary.
function M.clipUtf8(value, max_bytes)
  local text = value ~= nil and tostring(value) or ""
  local limit = tonumber(max_bytes) or #text
  if limit < 0 then limit = 0 end

  local out = {}
  local used = 0
  local index = 1
  while index <= #text do
    local length = sequenceLength(string.byte(text, index))
    if length == 0 or decodeSequence(text, index, length) == nil then
      index = index + 1
    else
      if used + length > limit then break end
      out[#out + 1] = string.sub(text, index, index + length - 1)
      used = used + length
      index = index + length
    end
  end
  return table.concat(out)
end

function M.money(value, currency)
  if value == nil then return "--" end
  local symbol = SYMBOLS[currency or ""] or ""
  if symbol ~= "" then return string.format("%s%.2f", symbol, value) end
  return string.format("%.2f %s", value, currency or "")
end

-- `display` is the `usage_display` setting: the reading flips to what is
-- left, while tint tiers still follow consumption.
function M.displayPercent(percent, display)
  local value = tonumber(percent) or 0
  if display == "remaining" then return math.max(0, 100 - value) end
  return value
end

function M.percentText(period, display)
  if period == nil or period.percent == nil then return "--" end
  return string.format("%.0f%%", M.displayPercent(period.percent, display))
end

function M.ratio(percent)
  local value = tonumber(percent) or 0
  if value < 0 then value = 0 end
  if value > 100 then value = 100 end
  return value / 100
end

function M.usageColor(percent)
  local value = tonumber(percent) or 0
  if value >= 90 then return "error" end
  if value >= 75 then return "secondary" end
  return "primary"
end

function M.shortReset(value)
  if value == nil then return nil end
  local text = tostring(value):gsub("T", " "):gsub("%+%d%d:%d%d$", "")
  if #text > 16 then text = string.sub(text, 1, 16) end
  return text
end

-- Reset stamps arrive as `YYYY-MM-DD HH:MM[:SS]` (what shortReset trims) and
-- arkcli appends a zone offset. Returns an epoch both duration() and the pace
-- helpers can subtract from os.time().
local function parseStamp(value)
  if value == nil then return nil end
  local year, month, day, hour, minute, second, tail = string.match(
    tostring(value),
    "^(%d%d%d%d)%-(%d%d)%-(%d%d)[T ](%d%d):(%d%d):?(%d*)%s*(.*)$"
  )
  if year == nil then return nil end

  local target = os.time({
    year = tonumber(year),
    month = tonumber(month),
    day = tonumber(day),
    hour = tonumber(hour),
    min = tonumber(minute),
    sec = tonumber(second) or 0,
    isdst = false,
  })
  if target == nil then return nil end

  local zone = string.match(tail or "", "^%.%d+(.*)$") or (tail or "")
  zone = string.match(zone, "^%s*(.-)%s*$") or zone
  if zone == "Z" then
    -- Luau reads an os.time() table as UTC, so a UTC stamp needs no shift.
  elseif string.match(zone, "^[+-]%d%d:%d%d$") ~= nil then
    local sign, hours, minutes = string.match(zone, "^([+-])(%d%d):(%d%d)$")
    local offset = (tonumber(hours) * 3600 + tonumber(minutes) * 60) * (sign == "+" and 1 or -1)
    target = target - offset
  else
    -- No zone: these stamps are local wall time (bailian and kimi already
    -- converted before publishing), so remove the local offset.
    local localNow = os.time(os.date("*t"))
    local utcNow = os.time(os.date("!*t"))
    target = target - os.difftime(localNow, utcNow)
  end

  return target
end

-- Countdown from a reset stamp.
function M.duration(value)
  local target = parseStamp(value)
  if target == nil then return nil end

  local seconds = target - os.time()
  if seconds <= 0 then return noctalia.tr("widget.now") end
  local minutes = math.floor(seconds / 60)
  local days = math.floor(minutes / 1440)
  local hours = math.floor((minutes % 1440) / 60)
  local rest = minutes % 60
  if days > 0 then return string.format("%dd %dh", days, hours) end
  if hours > 0 then return string.format("%dh %dm", hours, rest) end
  return string.format("%dm", rest)
end

-- How much of a window has already elapsed, from its reset stamp and length.
-- nil when the stamp sits outside the window: a stale reading or a label that
-- does not match the plan would make any pace from it fiction.
function M.elapsedPercent(value, spanHours)
  local span = tonumber(spanHours)
  if span == nil or span <= 0 then return nil end
  local target = parseStamp(value)
  if target == nil then return nil end

  local spanSeconds = span * 3600
  local left = target - os.time()
  -- Calendar months run 28-31 days while the label says 30, so allow a ten per
  -- cent overshoot before calling the label wrong for this window.
  if left <= 0 or left > spanSeconds * 1.1 then return nil end
  if left > spanSeconds then left = spanSeconds end
  return (spanSeconds - left) / spanSeconds * 100
end

-- Consumption pace in percentage points: positive means the quota is burning
-- ahead of the clock, negative means it is behind. Needs a reset stamp and a
-- window length; callers print the arrow (bar) or the sentence (panel).
function M.paceDelta(percent, value, spanHours)
  local used = tonumber(percent)
  local elapsed = M.elapsedPercent(value, spanHours)
  if used == nil or elapsed == nil then return nil end
  return math.floor(used - elapsed + 0.5)
end

function M.periodLabel(label)
  local key = "period." .. tostring(label)
  local translated = noctalia.tr(key)
  if translated ~= key then return translated end
  return tostring(label or "?")
end

function M.statusColor(status)
  return STATUS_COLOR[tostring(status or "")] or "on_surface_variant"
end

function M.statusLabel(status)
  local value = tostring(status or "loading")
  local key = "status." .. value
  local translated = noctalia.tr(key)
  if translated ~= key then return translated end
  return value
end

function M.clock()
  return noctalia.formatTime("%H:%M", os.time())
end

return M
