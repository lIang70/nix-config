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

function M.percentText(period)
  if period == nil or period.percent == nil then return "--" end
  return string.format("%.0f%%", period.percent)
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
