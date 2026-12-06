--!nonstrict
-- Headless poller for all providers.
--
-- Providers are fetched independently and published as one map:
--   aiusage.providers[id] = { status, enabled, configured, ...provider fields }
--   aiusage.order         = { "deepseek", "ark", "bailian" }
--
-- The bar and panel never fetch, parse credentials, or branch on a provider
-- list; they only render this map.

local registry = require("./providers.luau")

local PROVIDERS_STATE = "aiusage.providers"
local ORDER_STATE = "aiusage.order"
local REFRESH_FLAG = "aiusage.refresh_requested"

local snapshots = {}
for _, id in ipairs(registry.order) do
  snapshots[id] = {
    id = id,
    status = "loading",
    enabled = registry.enabled(id),
    configured = false,
    updated_at = nil,
    error = nil,
  }
  if id == "deepseek" then
    snapshots[id].balance = nil
    snapshots[id].currency = "CNY"
    snapshots[id].wallets = {}
  elseif id == "ark" then
    snapshots[id].items = {}
    snapshots[id].viewer = nil
  elseif id == "bailian" then
    snapshots[id].windows = {}
    snapshots[id].has_quota_data = false
  end
end

local deepseekBusy = false
local arkBusy = false
local bailianBusy = false

local function trim(value)
  if type(value) ~= "string" then return "" end
  return noctalia.string.trim(value)
end

local function publish()
  local out = {}
  for _, id in ipairs(registry.order) do
    local source = snapshots[id]
    local item = {
      id = id,
      status = source.status,
      enabled = source.enabled,
      configured = source.configured,
      updated_at = source.updated_at,
      error = source.error,
    }
    if id == "deepseek" then
      item.balance = source.balance
      item.currency = source.currency
      item.wallets = source.wallets
    elseif id == "ark" then
      item.items = source.items
      item.viewer = source.viewer
    elseif id == "bailian" then
      item.windows = source.windows
      item.has_quota_data = source.has_quota_data
    end
    out[id] = item
  end

  noctalia.state.set(PROVIDERS_STATE, out)
  noctalia.state.set(ORDER_STATE, registry.order)
end

local function setProvider(id, patch)
  local target = snapshots[id]
  if target == nil then return end
  for key, value in pairs(patch) do target[key] = value end
  -- A table cannot carry an explicit nil, so clear the old error on a status
  -- update unless the caller supplied a new one.
  if patch.status ~= nil and patch.error == nil then target.error = nil end
  publish()
end

local function formatClock()
  return noctalia.formatTime("%H:%M", os.time())
end

-- ── DeepSeek ─────────────────────────────────────────────────────────────────

local function deepseekKey()
  local configured = trim(noctalia.getConfig("deepseek_api_key"))
  if configured ~= "" then return configured end

  local fromEnv = trim(noctalia.getenv("DEEPSEEK_API_KEY"))
  if fromEnv ~= "" then return fromEnv end
  return nil
end

local function refreshDeepSeek()
  if not registry.enabled("deepseek") then
    setProvider("deepseek", {
      status = "disabled",
      enabled = false,
      configured = false,
      balance = nil,
      wallets = {},
      updated_at = nil,
    })
    return
  end
  if deepseekBusy then return end

  local key = deepseekKey()
  if key == nil then
    setProvider("deepseek", {
      status = "unconfigured",
      enabled = true,
      configured = false,
      balance = nil,
      wallets = {},
      updated_at = nil,
    })
    return
  end

  deepseekBusy = true
  setProvider("deepseek", {
    enabled = true,
    configured = true,
    status = snapshots.deepseek.balance == nil and "loading" or snapshots.deepseek.status,
  })

  noctalia.http({
    url = "https://api.deepseek.com/user/balance",
    method = "GET",
    headers = {
      "Authorization: Bearer " .. key,
      "Accept: application/json",
    },
  }, function(res)
    deepseekBusy = false

    if res == nil or not res.ok or res.status ~= 200 then
      local message = "request failed"
      if res ~= nil then
        if res.status == 401 then
          message = noctalia.tr("error.invalid_key")
        else
          message = "HTTP " .. tostring(res.status)
        end
      end
      setProvider("deepseek", {
        status = snapshots.deepseek.balance ~= nil and "stale" or "error",
        configured = true,
        error = message,
      })
      return
    end

    local ok, data = pcall(noctalia.json.decode, res.body or "")
    if not ok or type(data) ~= "table" then
      setProvider("deepseek", {
        status = snapshots.deepseek.balance ~= nil and "stale" or "error",
        configured = true,
        error = noctalia.tr("error.parse_failed"),
      })
      return
    end

    local wallets = {}
    for _, wallet in ipairs(type(data.balance_infos) == "table" and data.balance_infos or {}) do
      local total = tonumber(wallet.total_balance)
      if total ~= nil then
        wallets[#wallets + 1] = {
          currency = tostring(wallet.currency or "CNY"),
          total = total,
          granted = tonumber(wallet.granted_balance) or 0,
          topped_up = tonumber(wallet.topped_up_balance) or 0,
        }
      end
    end

    if #wallets == 0 then
      setProvider("deepseek", {
        status = snapshots.deepseek.balance ~= nil and "stale" or "error",
        configured = true,
        error = noctalia.tr("error.no_wallet"),
      })
      return
    end

    setProvider("deepseek", {
      status = data.is_available == false and "empty" or "ok",
      enabled = true,
      configured = true,
      balance = wallets[1].total,
      currency = wallets[1].currency,
      wallets = wallets,
      updated_at = formatClock(),
    })
  end)
end

-- ── Volcengine Ark ───────────────────────────────────────────────────────────

local function arkCommand()
  local configured = trim(noctalia.getConfig("arkcli_path"))
  if configured ~= "" then return configured end
  if noctalia.commandExists("arkcli") then return "arkcli" end

  local home = noctalia.getenv("HOME") or ""
  local fallback = home .. "/.local/bin/arkcli"
  if home ~= "" and noctalia.fileExists(fallback) then return fallback end
  return "arkcli"
end

local function arkArgs()
  local args = { arkCommand(), "usage", "plan", "--format", "json" }
  local product = tostring(noctalia.getConfig("ark_product") or "auto")
  if product ~= "auto" and product ~= "" then
    args[#args + 1] = "--product"
    args[#args + 1] = product
  end
  return args
end

local function normalizeItem(item)
  local result = {
    product = tostring(item.product or "unknown"),
    edition = item.edition ~= nil and tostring(item.edition) or nil,
    tier = item.tier ~= nil and tostring(item.tier) or nil,
    seat_id = item.seat_id ~= nil and tostring(item.seat_id) or nil,
    subscribed = item.subscribed ~= false,
    periods = {},
    error = item.error ~= nil and tostring(item.error) or nil,
  }

  for _, period in ipairs(type(item.periods) == "table" and item.periods or {}) do
    local used = tonumber(period.used)
    local total = tonumber(period.total)
    local percent = tonumber(period.percent)
    if percent == nil and used ~= nil and total ~= nil and total > 0 then
      percent = used / total * 100
    end
    result.periods[#result.periods + 1] = {
      label = tostring(period.label or "?"),
      used = used,
      total = total,
      percent = percent,
      reset_at = period.reset_at ~= nil and tostring(period.reset_at) or nil,
    }
  end

  return result
end

local function arkFailure(status, detail, configured)
  setProvider("ark", {
    status = status,
    enabled = true,
    configured = configured == true,
    error = detail,
  })
end

local function refreshArk()
  if not registry.enabled("ark") then
    setProvider("ark", {
      status = "disabled",
      enabled = false,
      configured = false,
      items = {},
      viewer = nil,
      updated_at = nil,
    })
    return
  end
  if arkBusy then return end

  arkBusy = true
  setProvider("ark", {
    enabled = true,
    status = #snapshots.ark.items == 0 and "loading" or snapshots.ark.status,
  })

  local started = noctalia.runAsync(arkArgs(), function(result)
    arkBusy = false

    local stdout = tostring(result and result.stdout or "")
    local decoded = nil
    -- arkcli writes its structured "not configured" envelope to stderr and exits
    -- non-zero. Accept either stream so that becomes auth_required, not a generic
    -- execution error.
    for _, payload in ipairs({ stdout, tostring(result and result.stderr or "") }) do
      if decoded == nil and payload ~= "" then
        local ok, value = pcall(noctalia.json.decode, payload)
        if ok and type(value) == "table" then decoded = value end
      end
    end

    if decoded ~= nil and decoded.ok == false then
      local detail = "login required"
      if type(decoded.error) == "table" and decoded.error.message ~= nil then
        detail = tostring(decoded.error.message)
      end
      arkFailure(#snapshots.ark.items > 0 and "stale" or "auth_required", detail, false)
      return
    end

    if decoded == nil then
      local code = result and result.exitCode or -1
      if result ~= nil and result.timedOut then
        arkFailure(#snapshots.ark.items > 0 and "stale" or "error", noctalia.tr("error.timeout"), true)
      elseif code == 127 then
        setProvider("ark", {
          status = "not_installed",
          enabled = true,
          configured = false,
          items = {},
          viewer = nil,
          error = noctalia.tr("error.arkcli_missing"),
        })
      else
        local stderr = trim(tostring(result and result.stderr or ""))
        if #stderr > 300 then stderr = string.sub(stderr, 1, 300) .. "..." end
        arkFailure(
          #snapshots.ark.items > 0 and "stale" or "error",
          stderr ~= "" and stderr or ("arkcli exited " .. tostring(code)),
          true
        )
      end
      return
    end

    local items = {}
    for _, item in ipairs(type(decoded.items) == "table" and decoded.items or {}) do
      if type(item) == "table" then items[#items + 1] = normalizeItem(item) end
    end

    local viewer = nil
    if type(decoded.viewer) == "table" then
      viewer = decoded.viewer.user_name or decoded.viewer.account_id or decoded.viewer.user_id
      if viewer ~= nil then viewer = tostring(viewer) end
    end

    setProvider("ark", {
      status = #items == 0 and "empty" or "ok",
      enabled = true,
      configured = true,
      items = items,
      viewer = viewer,
      updated_at = formatClock(),
    })
  end, 30000)

  if not started then
    arkBusy = false
    arkFailure(#snapshots.ark.items > 0 and "stale" or "error", noctalia.tr("error.spawn_failed"), true)
  end
end

-- ── Bailian Token Plan ───────────────────────────────────────────────────────

local BAILIAN_UNIT_HOURS = { Hour = 1, Day = 24, Week = 24 * 7, Month = 24 * 30 }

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

local function bailianWindowLabel(count, unit)
  if count == 1 and unit == "Month" then return "monthly" end
  if count == 1 and unit == "Week" then return "weekly" end
  if count == 1 and unit == "Day" then return "daily" end
  if count == 5 and unit == "Hour" then return "5h" end
  return tostring(count) .. string.sub(unit, 1, 1):lower()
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
  if #message > 300 then message = string.sub(message, 1, 300) .. "..." end
  return message, auth
end

local function bailianFailure(status, detail, configured)
  setProvider("bailian", {
    status = status,
    enabled = true,
    configured = configured == true,
    error = detail,
  })
end

local function refreshBailian()
  if not registry.enabled("bailian") then
    setProvider("bailian", {
      status = "disabled",
      enabled = false,
      configured = false,
      windows = {},
      has_quota_data = false,
      updated_at = nil,
    })
    return
  end
  if bailianBusy then return end

  bailianBusy = true
  setProvider("bailian", {
    enabled = true,
    status = #snapshots.bailian.windows == 0 and "loading" or snapshots.bailian.status,
  })

  local started = noctalia.runAsync(bailianArgs(), function(result)
    bailianBusy = false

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
        local status = #snapshots.bailian.windows > 0 and "stale"
          or (auth and "auth_required" or "error")
        bailianFailure(status, message, not auth)
        return
      end

      local windows, hasQuotaData = bailianWindows(decoded)
      setProvider("bailian", {
        status = hasQuotaData and "ok" or "empty",
        enabled = true,
        configured = true,
        windows = windows,
        has_quota_data = hasQuotaData,
        updated_at = formatClock(),
      })
      return
    end

    local code = result and result.exitCode or -1
    if result ~= nil and result.timedOut then
      bailianFailure(#snapshots.bailian.windows > 0 and "stale" or "error", noctalia.tr("error.bl_timeout"), true)
    elseif code == 127 then
      setProvider("bailian", {
        status = "not_installed",
        enabled = true,
        configured = false,
        windows = {},
        has_quota_data = false,
        error = noctalia.tr("error.bl_missing"),
      })
    else
      local detail = trim(stderr)
      if #detail > 300 then detail = string.sub(detail, 1, 300) .. "..." end
      bailianFailure(
        #snapshots.bailian.windows > 0 and "stale" or "error",
        detail ~= "" and detail or ("bl exited " .. tostring(code)),
        true
      )
    end
  end, 30000)

  if not started then
    bailianBusy = false
    bailianFailure(#snapshots.bailian.windows > 0 and "stale" or "error", noctalia.tr("error.bl_spawn_failed"), true)
  end
end

-- ── Lifecycle ────────────────────────────────────────────────────────────────

local function refreshAll()
  refreshDeepSeek()
  refreshArk()
  refreshBailian()
end

local function schedule()
  local minutes = tonumber(noctalia.getConfig("refresh_minutes")) or 5
  minutes = math.max(1, math.min(120, minutes))
  noctalia.setUpdateInterval(math.floor(minutes * 60 * 1000))
end

function update()
  schedule()
  refreshAll()
end

function onConfigChanged()
  refreshAll()
end

function onIpc(event)
  if event == "refresh" then refreshAll() end
end

noctalia.state.watch(REFRESH_FLAG, function(value)
  if value then
    noctalia.state.set(REFRESH_FLAG, false)
    refreshAll()
  end
end)

publish()
schedule()
refreshAll()
