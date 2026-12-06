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

-- Countdown from a reset stamp (`YYYY-MM-DD HH:MM`, what shortReset trims).
-- arkcli appends a zone offset; honour it so the hours do not drift.
function M.duration(value)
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
