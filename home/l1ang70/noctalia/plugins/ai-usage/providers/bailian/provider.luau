--!nonstrict
-- Bailian Token Plan provider. The poller calls refresh(store); this module
-- owns the bl invocation, normalization and status transitions.

local format = require("../../core/format.luau")

local meta = {
  id = "bailian",
  name = "Bailian Token Plan",
  short_name = "Bailian",
  glyph = "cloud",
  kind = "cli",
  enable_key = "enable_bailian",
}

local BAILIAN_UNIT_HOURS = { Hour = 1, Day = 24, Week = 24 * 7, Month = 24 * 30 }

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

local function bailianCommand()
  local configured = trim(noctalia.getConfig("bl_path"))
  if configured ~= "" then return configured end
  if noctalia.commandExists("bl") then return "bl" end
  if noctalia.commandExists("bailian") then return "bailian" end

  local home = noctalia.getenv("HOME") or ""
  if home ~= "" then
    for _, name in ipairs({ "bl", "bailian" }) do
      local fallback = home .. "/.local/bin/" .. name
      if noctalia.fileExists(fallback) then return fallback end
    end
  end
  return "bl"
end

local function bailianArgs()
  return { bailianCommand(), "usage", "token-plan", "--output", "json" }
end

-- Suffixes follow `core/windows.luau`'s ranking table, so a custom plan window
-- (3 months, 2 weeks) still stacks in the right order.
local UNIT_SUFFIX = { Hour = "h", Day = "d", Week = "w", Month = "mo" }

local function bailianWindowLabel(count, unit)
  if count == 1 and unit == "Month" then return "monthly" end
  if count == 1 and unit == "Week" then return "weekly" end
  if count == 1 and unit == "Day" then return "daily" end
  if count == 5 and unit == "Hour" then return "5h" end
  return tostring(count) .. (UNIT_SUFFIX[unit] or string.sub(unit, 1, 1):lower())
end

local function bailianResetText(value)
  local ms = tonumber(value)
  if ms == nil or ms <= 0 then return nil end
  local ok, text = pcall(os.date, "%Y-%m-%d %H:%M", math.floor(ms / 1000))
  if ok and text ~= nil then return text end
  return nil
end

-- bl emits one flat object such as
--   { per5HourPercentage = 0.42, per1WeekResetTime = 176..., hasQuotaData = true }
-- Percentages are ratios in [0, 1]; reset times are epoch milliseconds. Discover
-- the windows instead of hard-coding 5h/7d/30d, because plans differ.
local function bailianWindows(decoded)
  local found = {}
  for key, value in pairs(decoded) do
    -- Lua patterns have no alternation, so split the suffix explicitly.
    local countText, body = string.match(tostring(key), "^per(%d+)(.+)$")
    local unit, kind = nil, nil
    if body ~= nil then
      if string.sub(body, -10) == "Percentage" then
        unit = string.sub(body, 1, -11)
        kind = "Percentage"
      elseif string.sub(body, -9) == "ResetTime" then
        unit = string.sub(body, 1, -10)
        kind = "ResetTime"
      end
    end
    local numberValue = tonumber(value)
    if countText ~= nil and kind ~= nil and BAILIAN_UNIT_HOURS[unit] ~= nil and numberValue ~= nil then
      local id = "per" .. countText .. unit
      local window = found[id]
      if window == nil then
        window = { count = tonumber(countText), unit = unit }
        found[id] = window
      end
      if kind == "Percentage" then
        window.ratio = numberValue
      else
        window.reset_ms = numberValue
      end
    end
  end

  local windows = {}
  for _, window in pairs(found) do
    local percent = nil
    -- Normal contract is a ratio, but accept an already-percent value too if a
    -- future CLI changes the unit. Anything else stays absent rather than 0%.
    if window.ratio ~= nil then
      if window.ratio >= 0 and window.ratio <= 1 then
        percent = window.ratio * 100
      elseif window.ratio > 1 and window.ratio <= 100 then
        percent = window.ratio
      end
    end
    windows[#windows + 1] = {
      label = bailianWindowLabel(window.count, window.unit),
      percent = percent,
      reset_at = bailianResetText(window.reset_ms),
      sort_hours = window.count * (BAILIAN_UNIT_HOURS[window.unit] or 0),
    }
  end

  table.sort(windows, function(left, right) return left.sort_hours < right.sort_hours end)
  local hasQuotaData = false
  for _, window in ipairs(windows) do
    if window.percent ~= nil then hasQuotaData = true end
    window.sort_hours = nil
  end
  return windows, hasQuotaData
end

local function bailianError(decoded)
  local err = decoded.error
  if err == nil or err == false then return nil end

  local message = "bl failed"
  local hint = ""
  if type(err) == "table" then
    message = tostring(err.message or err.code or message)
    hint = tostring(err.hint or "")
  else
    message = tostring(err)
  end

  local lower = string.lower(message .. " " .. hint)
  local auth = string.find(lower, "login", 1, true) ~= nil
    or string.find(lower, "auth", 1, true) ~= nil
    or string.find(lower, "credential", 1, true) ~= nil
    or string.find(lower, "session", 1, true) ~= nil
  if hint ~= "" then message = message .. " (" .. hint .. ")" end
  local clipped = format.clipUtf8(message, 300)
  if #clipped < #message then clipped = clipped .. "..." end
  return clipped, auth
end

local function bailianFailure(store, status, detail, configured)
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
      has_quota_data = false,
      updated_at = nil,
    })
    return
  end
  if busy then return end

  store.set(meta.id, {
    enabled = true,
    status = #current(store).windows == 0 and "loading" or current(store).status,
  })
  -- Publish before marking the read in flight; a throw from the host's JSON
  -- encode would otherwise leave `busy` stuck true for the whole session.
  busy = true

  local started = noctalia.runAsync(bailianArgs(), function(result)
    busy = false

    local stdout = tostring(result and result.stdout or "")
    local stderr = tostring(result and result.stderr or "")
    local decoded = nil
    if stdout ~= "" then
      local ok, value = pcall(noctalia.json.decode, stdout)
      if ok and type(value) == "table" then decoded = value end
    end
    -- Errors are JSON on stderr with --output json; fall back to it only when
    -- stdout had no payload, so a warning envelope cannot mask a good result.
    if decoded == nil and stderr ~= "" then
      local ok, value = pcall(noctalia.json.decode, stderr)
      if ok and type(value) == "table" then decoded = value end
    end

    if decoded ~= nil then
      local message, auth = bailianError(decoded)
      if message ~= nil then
        local status = #current(store).windows > 0 and "stale"
          or (auth and "auth_required" or "error")
        bailianFailure(store, status, message, not auth)
        return
      end

      local windows, hasQuotaData = bailianWindows(decoded)
      store.set(meta.id, {
        status = hasQuotaData and "ok" or "empty",
        enabled = true,
        configured = true,
        windows = windows,
        has_quota_data = hasQuotaData,
        updated_at = format.clock(),
      })
      return
    end

    local code = result and result.exitCode or -1
    if result ~= nil and result.timedOut then
      bailianFailure(store, #current(store).windows > 0 and "stale" or "error", noctalia.tr("error.bl_timeout"), true)
    elseif code == 127 then
      store.set(meta.id, {
        status = "not_installed",
        enabled = true,
        configured = false,
        windows = {},
        has_quota_data = false,
        error = noctalia.tr("error.bl_missing"),
      })
    else
      local detail = trim(stderr)
      local clipped = format.clipUtf8(detail, 300)
      detail = #clipped < #detail and clipped .. "..." or clipped
      bailianFailure(
        store,
        #current(store).windows > 0 and "stale" or "error",
        detail ~= "" and detail or ("bl exited " .. tostring(code)),
        true
      )
    end
  end, 30000)

  if not started then
    busy = false
    bailianFailure(store, #current(store).windows > 0 and "stale" or "error", noctalia.tr("error.bl_spawn_failed"), true)
  end
end

return {
  meta = meta,
  newState = function()
    return {
      windows = {},
      has_quota_data = false,
    }
  end,
  refresh = refresh,
}
