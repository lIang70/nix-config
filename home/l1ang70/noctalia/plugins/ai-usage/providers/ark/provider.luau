--!nonstrict
-- Volcengine Ark quota provider. The poller calls refresh(store); this module
-- owns the arkcli invocation, normalization and status transitions.

local format = require("../../core/format.luau")

local meta = {
  id = "ark",
  name = "Volcengine Ark",
  short_name = "Ark",
  glyph = "brain",
  kind = "cli",
  enable_key = "enable_ark",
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

local function arkFailure(store, status, detail, configured)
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
      items = {},
      viewer = nil,
      updated_at = nil,
    })
    return
  end
  if busy then return end

  store.set(meta.id, {
    enabled = true,
    status = #current(store).items == 0 and "loading" or current(store).status,
  })
  -- Mark the read in flight only after the publish: the host encodes state as
  -- JSON and a throw from there used to leave `busy` set forever, so this
  -- provider never polled again.
  busy = true
  local started = noctalia.runAsync(arkArgs(), function(result)
    busy = false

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
      arkFailure(store, #current(store).items > 0 and "stale" or "auth_required", detail, false)
      return
    end

    if decoded == nil then
      local code = result and result.exitCode or -1
      if result ~= nil and result.timedOut then
        arkFailure(store, #current(store).items > 0 and "stale" or "error", noctalia.tr("error.timeout"), true)
      elseif code == 127 then
        store.set(meta.id, {
          status = "not_installed",
          enabled = true,
          configured = false,
          items = {},
          viewer = nil,
          error = noctalia.tr("error.arkcli_missing"),
        })
      else
        local stderr = trim(tostring(result and result.stderr or ""))
        local clipped = format.clipUtf8(stderr, 300)
        stderr = #clipped < #stderr and clipped .. "..." or clipped
        arkFailure(
          store,
          #current(store).items > 0 and "stale" or "error",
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

    store.set(meta.id, {
      status = #items == 0 and "empty" or "ok",
      enabled = true,
      configured = true,
      items = items,
      viewer = viewer,
      updated_at = format.clock(),
    })
  end, 30000)

  if not started then
    busy = false
    arkFailure(store, #current(store).items > 0 and "stale" or "error", noctalia.tr("error.spawn_failed"), true)
  end
end

return {
  meta = meta,
  newState = function()
    return {
      items = {},
    }
  end,
  refresh = refresh,
}
