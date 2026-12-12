--!nonstrict
-- Kimi Code usage provider. The poller calls refresh(store); this module owns
-- the HTTP request, normalization and status transitions.

local format = require("../../core/format.luau")

local meta = {
  id = "kimi",
  name = "Kimi Code",
  short_name = "Kimi",
  glyph = "moon",
  kind = "http",
  enable_key = "enable_kimi",
}

local KIMI_WINDOW_MINUTES = {
  TIME_UNIT_MINUTE = 1,
  TIME_UNIT_HOUR = 60,
  TIME_UNIT_DAY = 1440,
  TIME_UNIT_WEEK = 10080,
}

local busy = false

local function trim(value)
  if type(value) ~= "string" then return "" end
  return noctalia.string.trim(value)
end

local function enabled()
  return noctalia.getConfig(meta.enable_key) ~= false
end

local function current(store)
  return store.get(meta.id) or {}
end

local function kimiKey()
  local configured = trim(noctalia.getConfig("kimi_api_key"))
  if configured ~= "" then return configured end

  local fromEnv = trim(noctalia.getenv("KIMI_API_KEY"))
  if fromEnv ~= "" then return fromEnv end
  return nil
end

local function kimiUrl()
  local region = tostring(noctalia.getConfig("kimi_region") or "cn")
  if region == "global" then return "https://api.kimi.ai/coding/v1/usages" end
  return "https://api.kimi.com/coding/v1/usages"
end

-- Kimi's reset times are ISO-8601 UTC strings. Luau's os.time() reads a table
-- as UTC, so that epoch is already correct; os.date() then formats it in local
-- time, which is the wall-clock shape `format.duration()` expects.
local function kimiResetText(value)
  if type(value) ~= "string" then return nil end
  local year, month, day, hour, minute, second = string.match(
    value,
    "^(%d%d%d%d)-(%d%d)-(%d%d)T(%d%d):(%d%d):(%d%d)"
  )
  if year == nil then return nil end

  local at = os.time({
    year = tonumber(year),
    month = tonumber(month),
    day = tonumber(day),
    hour = tonumber(hour),
    min = tonumber(minute),
    sec = tonumber(second),
    isdst = false,
  })
  if at == nil then return nil end

  local ok, text = pcall(os.date, "%Y-%m-%d %H:%M", at)
  if ok and text ~= nil then return text end
  return nil
end

local function kimiWindowLabel(minutes)
  if minutes == 300 then return "5h" end
  if minutes == 1440 then return "daily" end
  if minutes == 10080 then return "weekly" end
  if minutes == 43200 then return "monthly" end
  if minutes % 1440 == 0 then return tostring(minutes / 1440) .. "d" end
  if minutes % 60 == 0 then return tostring(minutes / 60) .. "h" end
  return tostring(minutes) .. "m"
end

local function kimiCountWindow(row)
  local limit = tonumber(row.limit)
  local used = tonumber(row.used)
  local remaining = tonumber(row.remaining)
  if limit == nil or limit <= 0 then return nil end
  if used == nil and remaining ~= nil then used = limit - remaining end
  if used == nil then used = 0 end
  if used < 0 then used = 0 end

  local percent = used / limit * 100
  percent = math.max(0, math.min(100, percent))
  return percent, used, limit, kimiResetText(row.resetTime or row.reset_time)
end

local function kimiRatioWindow(row)
  local ratio = tonumber(row.used_ratio)
  if ratio == nil or ratio < 0 or ratio > 1 then return nil end
  return ratio * 100, nil, nil, kimiResetText(row.reset_time or row.resetTime)
end

local function kimiWindows(decoded)
  local windows, seen = {}, {}

  local function add(label, sort_minutes, percent, used, limit, reset_at)
    if percent == nil or seen[label] then return end
    seen[label] = true
    windows[#windows + 1] = {
      label = label,
      percent = percent,
      used = used,
      limit = limit,
      reset_at = reset_at,
      sort_minutes = sort_minutes,
    }
  end

  -- Current contract: usages.limit_5h / limit_week / limit_month_total.
  -- Some responses put the same fields at the root.
  local ratio_specs = {
    { key = "limit_5h", label = "5h", sort = 300 },
    { key = "limit_week", label = "weekly", sort = 10080 },
    { key = "limit_7d", label = "weekly", sort = 10080 },
    { key = "limit_month_total", label = "monthly", sort = 43200 },
  }
  local sources = {}
  if type(decoded.usages) == "table" then sources[#sources + 1] = decoded.usages end
  sources[#sources + 1] = decoded
  for _, source in ipairs(sources) do
    for _, spec in ipairs(ratio_specs) do
      local row = source[spec.key]
      if type(row) == "table" then
        local percent, used, limit, reset_at = kimiRatioWindow(row)
        add(spec.label, spec.sort, percent, used, limit, reset_at)
      end
    end
  end

  -- Legacy/Code window: usage is the weekly row on older plans.
  if type(decoded.usage) == "table" then
    local percent, used, limit, reset_at = kimiCountWindow(decoded.usage)
    if percent == nil then
      percent, used, limit, reset_at = kimiRatioWindow(decoded.usage)
    end
    add("weekly", 10080, percent, used, limit, reset_at)
  end

  -- Current Code endpoint: limits[] with a proto-style window and detail row.
  for _, item in ipairs(type(decoded.limits) == "table" and decoded.limits or {}) do
    if type(item) == "table" and type(item.window) == "table" then
      local duration = tonumber(item.window.duration)
      local factor = KIMI_WINDOW_MINUTES[tostring(item.window.timeUnit or "")]
      if duration ~= nil and duration > 0 and factor ~= nil then
        local minutes = duration * factor
        local label = kimiWindowLabel(minutes)
        local detail = type(item.detail) == "table" and item.detail or nil
        local percent, used, limit, reset_at = nil, nil, nil, nil
        if detail ~= nil then
          percent, used, limit, reset_at = kimiCountWindow(detail)
          if percent == nil then
            percent, used, limit, reset_at = kimiRatioWindow(detail)
          end
        end
        add(label, minutes, percent, used, limit, reset_at)
      end
    end
  end

  table.sort(windows, function(left, right) return left.sort_minutes < right.sort_minutes end)
  for _, window in ipairs(windows) do window.sort_minutes = nil end
  return windows
end

local function kimiError(decoded)
  local err = decoded.error
  if err == nil or err == false then return nil end
  if type(err) == "table" then
    return tostring(err.message or err.code or "Kimi API error")
  end
  return tostring(err)
end

local function kimiFailure(store, status, detail, configured)
  store.set(meta.id, {
    status = status,
    enabled = true,
    configured = configured == true,
    error = detail,
  })
end

local function refresh(store)
  if not enabled() then
    store.set(meta.id, {
      status = "disabled",
      enabled = false,
      configured = false,
      windows = {},
      updated_at = nil,
    })
    return
  end
  if busy then return end

  local key = kimiKey()
  if key == nil then
    store.set(meta.id, {
      status = "unconfigured",
      enabled = true,
      configured = false,
      windows = {},
      updated_at = nil,
    })
    return
  end

  store.set(meta.id, {
    enabled = true,
    configured = true,
    status = #current(store).windows == 0 and "loading" or current(store).status,
  })
  -- Publish before marking the read in flight; a throw from the host's JSON
  -- encode would otherwise leave `busy` stuck true for the whole session.
  busy = true

  local started = noctalia.http({
    url = kimiUrl(),
    method = "GET",
    headers = {
      "Authorization: Bearer " .. key,
      "Accept: application/json",
    },
  }, function(res)
    busy = false

    if res == nil or not res.ok or res.status ~= 200 then
      local code = res and res.status or 0
      local auth = code == 401 or code == 403
      local detail = auth and noctalia.tr("error.kimi_auth") or ("HTTP " .. tostring(code))
      local status = #current(store).windows > 0 and "stale"
        or (auth and "auth_required" or "error")
      kimiFailure(store, status, detail, true)
      return
    end

    local ok, data = pcall(noctalia.json.decode, res.body or "")
    if not ok or type(data) ~= "table" then
      kimiFailure(
        store,
        #current(store).windows > 0 and "stale" or "error",
        noctalia.tr("error.parse_failed"),
        true
      )
      return
    end

    local message = kimiError(data)
    if message ~= nil then
      local lower = string.lower(message)
      local auth = string.find(lower, "auth", 1, true) ~= nil
        or string.find(lower, "key", 1, true) ~= nil
        or string.find(lower, "login", 1, true) ~= nil
      kimiFailure(
        store,
        #current(store).windows > 0 and "stale" or (auth and "auth_required" or "error"),
        message,
        true
      )
      return
    end

    local windows = kimiWindows(data)
    store.set(meta.id, {
      status = #windows == 0 and "empty" or "ok",
      enabled = true,
      configured = true,
      windows = windows,
      updated_at = format.clock(),
    })
  end)

  -- The host answers false (and never calls back) when it cannot start the
  -- request, which would leave the capsule on "loading" forever.
  if not started then
    busy = false
    kimiFailure(store, #current(store).windows > 0 and "stale" or "error", noctalia.tr("error.http_start_failed"), true)
  end
end

return {
  meta = meta,
  newState = function()
    return {
      windows = {},
    }
  end,
  refresh = refresh,
}
