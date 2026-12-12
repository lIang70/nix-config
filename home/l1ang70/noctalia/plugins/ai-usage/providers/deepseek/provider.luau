--!nonstrict
-- DeepSeek balance provider. The poller calls refresh(store); this module owns
-- the HTTP request, normalization and status transitions.

local format = require("../../core/format.luau")

local meta = {
  id = "deepseek",
  name = "DeepSeek",
  short_name = "DeepSeek",
  glyph = "wallet",
  kind = "http",
  enable_key = "enable_deepseek",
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

local function deepseekKey()
  local configured = trim(noctalia.getConfig("deepseek_api_key"))
  if configured ~= "" then return configured end

  local fromEnv = trim(noctalia.getenv("DEEPSEEK_API_KEY"))
  if fromEnv ~= "" then return fromEnv end
  return nil
end

local function refresh(store)
  if not enabled() then
    store.set(meta.id, {
      status = "disabled",
      enabled = false,
      configured = false,
      balance = nil,
      wallets = {},
      updated_at = nil,
    })
    return
  end
  if busy then return end

  local key = deepseekKey()
  if key == nil then
    store.set(meta.id, {
      status = "unconfigured",
      enabled = true,
      configured = false,
      balance = nil,
      wallets = {},
      updated_at = nil,
    })
    return
  end

  store.set(meta.id, {
    enabled = true,
    configured = true,
    status = current(store).balance == nil and "loading" or current(store).status,
  })
  -- Publish before marking the read in flight; a throw from the host's JSON
  -- encode would otherwise leave `busy` stuck true for the whole session.
  busy = true

  local started = noctalia.http({
    url = "https://api.deepseek.com/user/balance",
    method = "GET",
    headers = {
      "Authorization: Bearer " .. key,
      "Accept: application/json",
    },
  }, function(res)
    busy = false

    if res == nil or not res.ok or res.status ~= 200 then
      local message = "request failed"
      if res ~= nil then
        if res.status == 401 then
          message = noctalia.tr("error.invalid_key")
        else
          message = "HTTP " .. tostring(res.status)
        end
      end
      store.set(meta.id, {
        status = current(store).balance ~= nil and "stale" or "error",
        configured = true,
        error = message,
      })
      return
    end

    local ok, data = pcall(noctalia.json.decode, res.body or "")
    if not ok or type(data) ~= "table" then
      store.set(meta.id, {
        status = current(store).balance ~= nil and "stale" or "error",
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
      store.set(meta.id, {
        status = current(store).balance ~= nil and "stale" or "error",
        configured = true,
        error = noctalia.tr("error.no_wallet"),
      })
      return
    end

    store.set(meta.id, {
      status = data.is_available == false and "empty" or "ok",
      enabled = true,
      configured = true,
      balance = wallets[1].total,
      currency = wallets[1].currency,
      wallets = wallets,
      updated_at = format.clock(),
    })
  end)

  -- The host answers false (and never calls back) when it cannot start the
  -- request, which would leave the capsule on "loading" forever.
  if not started then
    busy = false
    store.set(meta.id, {
      status = current(store).balance ~= nil and "stale" or "error",
      enabled = true,
      configured = true,
      error = noctalia.tr("error.http_start_failed"),
    })
  end
end

return {
  meta = meta,
  newState = function()
    return {
      currency = "CNY",
      wallets = {},
    }
  end,
  refresh = refresh,
}
