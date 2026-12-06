--!nonstrict
-- Provider-aware panel. Tabs switch the selected provider; each provider has one
-- detail card. The panel never merges providers into a single list.

local registry = require("./providers.luau")

local providers = {}
local selected = nil
local render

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

local PERIOD_KEYS = {
  ["5h"] = "period.5h",
  session = "period.session",
  weekly = "period.weekly",
  monthly = "period.monthly",
  daily = "period.daily",
}

local function tr(key, args)
  return noctalia.tr(key, args)
end

local function load()
  local all = noctalia.state.get("aiusage.providers")
  if type(all) == "table" then providers = all end
end

local function stateFor(id)
  local value = providers[id]
  if type(value) == "table" then return value end
  return { id = id, status = "loading", enabled = true, configured = false }
end

local function money(value, currency)
  if value == nil then return "--" end
  local symbol = SYMBOLS[currency or ""] or ""
  if symbol ~= "" then return string.format("%s%.2f", symbol, value) end
  return string.format("%.2f %s", value, currency or "")
end

local function percentText(period)
  if period == nil or period.percent == nil then return "--" end
  return string.format("%.0f%%", period.percent)
end

local function ratio(percent)
  local value = tonumber(percent) or 0
  if value < 0 then value = 0 end
  if value > 100 then value = 100 end
  return value / 100
end

local function usageColor(percent)
  local value = tonumber(percent) or 0
  if value >= 90 then return "error" end
  if value >= 75 then return "secondary" end
  return "primary"
end

local function shortReset(value)
  if value == nil then return nil end
  local text = tostring(value):gsub("T", " "):gsub("%+%d%d:%d%d$", "")
  if #text > 16 then text = string.sub(text, 1, 16) end
  return text
end

local function periodLabel(label)
  local key = PERIOD_KEYS[tostring(label)]
  if key ~= nil then return tr(key) end
  return tostring(label or "?")
end

local function statusColor(status)
  return STATUS_COLOR[tostring(status or "")] or "on_surface_variant"
end

local function statusLabel(status)
  local value = tostring(status or "loading")
  local key = "status." .. value
  local translated = tr(key)
  if translated ~= key then return translated end
  return value
end

local function statusBadge(status)
  local color = statusColor(status)
  local glyph = "check"
  if status == "error" or status == "auth_required" or status == "not_installed"
    or status == "unconfigured" then
    glyph = "alert-circle"
  elseif status == "stale" or status == "empty" then
    glyph = "clock"
  elseif status == "disabled" then
    glyph = "power"
  elseif status == "loading" then
    glyph = "refresh"
  end

  return ui.row({
    gap = 4,
    align = "center",
    paddingH = 7,
    paddingV = 3,
    radius = 6,
    fill = color .. "/0.12",
  }, {
    ui.glyph({ name = glyph, size = 10, color = color }),
    ui.label({ text = statusLabel(status), fontSize = 10, color = color, maxLines = 1 }),
  })
end

local function providerHeader(meta, state)
  local children = {
    ui.row({ gap = 8, align = "center" }, {
      ui.glyph({ name = meta.glyph, size = 18, color = statusColor(state.status) }),
      ui.column({ gap = 1 }, {
        ui.label({ text = meta.name, fontSize = 15, fontWeight = "bold", color = "on_surface" }),
        state.viewer ~= nil and ui.label({
          text = tostring(state.viewer),
          fontSize = 10,
          color = "on_surface_variant",
          maxLines = 1,
        }) or ui.label({ text = "", fontSize = 1 }),
      }),
      ui.spacer({ flexGrow = 1 }),
      statusBadge(state.status),
    }),
  }
  return ui.column({ gap = 8 }, children)
end

local function updatedRow(state)
  return ui.row({ justify = "space_between", gap = 8 }, {
    ui.label({ text = tr("panel.updated"), fontSize = 10, color = "on_surface_variant" }),
    ui.label({
      text = state.updated_at ~= nil and tostring(state.updated_at) or tr("status.never"),
      fontSize = 10,
      color = "on_surface_variant",
    }),
  })
end

local function settingsButton()
  return ui.button({
    text = tr("panel.open_settings"),
    variant = "primary",
    controlSize = "sm",
    onClick = "openSettings",
  })
end

local function errorLine(state)
  if state.error == nil then return nil end
  return ui.label({
    text = tostring(state.error),
    fontSize = 10,
    color = "error",
    maxLines = 3,
  })
end

local function deepseekCard(meta)
  local state = stateFor("deepseek")
  local body = { providerHeader(meta, state), ui.separator({}) }

  if state.status == "disabled" then
    body[#body + 1] = ui.label({ text = tr("panel.disabled"), fontSize = 12, color = "on_surface_variant" })
    body[#body + 1] = ui.label({ text = tr("panel.disabled_hint"), fontSize = 10, color = "on_surface_variant", maxLines = 2 })
    body[#body + 1] = settingsButton()
    return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
  end

  if state.status == "unconfigured" then
    body[#body + 1] = ui.label({ text = tr("panel.deepseek.unconfigured"), fontSize = 12, color = "error" })
    body[#body + 1] = ui.label({
      text = tr("panel.deepseek.unconfigured_desc"),
      fontSize = 10,
      color = "on_surface_variant",
      maxLines = 3,
    })
    body[#body + 1] = settingsButton()
    return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
  end

  if state.balance == nil then
    local isError = state.status == "error" or state.status == "stale"
    body[#body + 1] = ui.label({
      text = isError and tr("widget.error") or tr("widget.loading"),
      fontSize = 18,
      fontWeight = "bold",
      color = isError and "error" or "on_surface_variant",
    })
    local line = errorLine(state)
    if line ~= nil then body[#body + 1] = line end
    body[#body + 1] = updatedRow(state)
    return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
  end

  local threshold = tonumber(noctalia.getConfig("low_balance_threshold")) or 10.0
  local low = state.balance < threshold or state.status == "empty"
  body[#body + 1] = ui.row({ justify = "space_between", align = "end", gap = 8 }, {
    ui.column({ gap = 1 }, {
      ui.label({
        text = money(state.balance, state.currency),
        fontSize = 28,
        fontWeight = "bold",
        color = low and "error" or "primary",
      }),
      ui.label({ text = tostring(state.currency or ""), fontSize = 10, color = "on_surface_variant" }),
    }),
    low and ui.glyph({ name = "alert-circle", size = 18, color = "error" }) or ui.box({ width = 1, height = 1 }),
  })

  if low then
    body[#body + 1] = ui.label({
      text = tr("panel.deepseek.low_balance"),
      fontSize = 10,
      color = "error",
    })
  end

  for _, wallet in ipairs(type(state.wallets) == "table" and state.wallets or {}) do
    body[#body + 1] = ui.row({ justify = "space_between", gap = 8 }, {
      ui.row({ gap = 5, align = "center" }, {
        ui.glyph({ name = "wallet", size = 11, color = "on_surface_variant" }),
        ui.label({ text = tostring(wallet.currency or "CNY"), fontSize = 11, color = "on_surface_variant" }),
      }),
      ui.label({
        text = tr("panel.deepseek.wallet_detail", {
          total = money(wallet.total, wallet.currency),
          granted = money(wallet.granted, wallet.currency),
          topped = money(wallet.topped_up, wallet.currency),
        }),
        fontSize = 10,
        color = "on_surface",
      }),
    })
  end

  local line = errorLine(state)
  if line ~= nil then body[#body + 1] = line end
  body[#body + 1] = updatedRow(state)

  return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
end

local function copyButton(text, command)
  if type(noctalia.copyToClipboard) ~= "function" then return nil end
  return ui.button({
    text = text,
    variant = "ghost",
    controlSize = "sm",
    onClick = function()
      noctalia.copyToClipboard(command, "text/plain")
    end,
  })
end

local function arkCard(meta)
  local state = stateFor("ark")
  local body = { providerHeader(meta, state), ui.separator({}) }

  if state.status == "disabled" then
    body[#body + 1] = ui.label({ text = tr("panel.disabled"), fontSize = 12, color = "on_surface_variant" })
    body[#body + 1] = ui.label({ text = tr("panel.disabled_hint"), fontSize = 10, color = "on_surface_variant", maxLines = 2 })
    body[#body + 1] = settingsButton()
    return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
  end

  if state.status == "not_installed" then
    body[#body + 1] = ui.label({ text = tr("panel.ark.not_installed"), fontSize = 12, color = "error" })
    body[#body + 1] = ui.label({
      text = "npm install -g --prefix ~/.local @volcengine/ark-cli@latest",
      fontSize = 10,
      color = "on_surface_variant",
      maxLines = 2,
    })
    local button = copyButton(tr("panel.copy_command"), "npm install -g --prefix ~/.local @volcengine/ark-cli@latest")
    if button ~= nil then body[#body + 1] = button end
    body[#body + 1] = updatedRow(state)
    return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
  end

  if state.status == "auth_required" then
    body[#body + 1] = ui.label({ text = tr("panel.ark.login_required"), fontSize = 12, color = "error" })
    body[#body + 1] = ui.label({ text = "arkcli auth login", fontSize = 11, color = "on_surface_variant" })
    local button = copyButton(tr("panel.copy_command"), "arkcli auth login")
    if button ~= nil then body[#body + 1] = button end
    body[#body + 1] = updatedRow(state)
    return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
  end

  local line = errorLine(state)
  if line ~= nil then body[#body + 1] = line end

  local items = type(state.items) == "table" and state.items or {}
  if #items == 0 then
    body[#body + 1] = ui.label({
      text = state.status == "loading" and tr("widget.loading") or tr("panel.ark.no_plan"),
      fontSize = 12,
      color = "on_surface_variant",
    })
  end

  for _, item in ipairs(items) do
    local title = tostring(item.product or "Ark")
    if item.edition ~= nil then title = title .. " · " .. tostring(item.edition) end
    if item.tier ~= nil then title = title .. " · " .. tostring(item.tier) end

    local itemBody = {
      ui.row({ justify = "space_between", gap = 8, align = "center" }, {
        ui.label({ text = title, fontSize = 12, fontWeight = "bold", color = "on_surface", maxLines = 1 }),
        item.subscribed == false and ui.label({
          text = tr("panel.ark.not_subscribed"),
          fontSize = 9,
          color = "on_surface_variant",
        }) or ui.box({ width = 1, height = 1 }),
      }),
    }

    if item.error ~= nil then
      itemBody[#itemBody + 1] = ui.label({ text = tostring(item.error), fontSize = 10, color = "error", maxLines = 2 })
    end

    for _, period in ipairs(type(item.periods) == "table" and item.periods or {}) do
      local percent = period.percent
      local color = usageColor(percent)
      local detail = percentText(period)
      if period.used ~= nil and period.total ~= nil then
        detail = detail .. "  " .. string.format("%.2f / %.2f", period.used, period.total)
      end

      local periodRow = {
        ui.row({ justify = "space_between", gap = 8, align = "center" }, {
          ui.label({ text = periodLabel(period.label), fontSize = 11, color = "on_surface" }),
          ui.label({ text = detail, fontSize = 11, fontWeight = "medium", color = color }),
        }),
      }

      if percent ~= nil then
        periodRow[#periodRow + 1] = ui.progress({
          progress = ratio(percent),
          height = 5,
          radius = 2,
          fill = color,
          track = "on_surface/0.10",
        })
      end

      if period.reset_at ~= nil then
        periodRow[#periodRow + 1] = ui.row({ gap = 4, align = "center" }, {
          ui.glyph({ name = "clock", size = 9, color = "on_surface_variant" }),
          ui.label({
            text = tr("panel.ark.resets", { time = shortReset(period.reset_at) }),
            fontSize = 9,
            color = "on_surface_variant",
          }),
        })
      end

      itemBody[#itemBody + 1] = ui.column({
        gap = 4,
        padding = 9,
        radius = 9,
        fill = "surface_container/0.2",
      }, periodRow)
    end

    body[#body + 1] = ui.column({ gap = 5 }, itemBody)
  end

  body[#body + 1] = updatedRow(state)

  return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
end

local function bailianCard(meta)
  local state = stateFor("bailian")
  local body = { providerHeader(meta, state), ui.separator({}) }

  if state.status == "disabled" then
    body[#body + 1] = ui.label({ text = tr("panel.disabled"), fontSize = 12, color = "on_surface_variant" })
    body[#body + 1] = ui.label({ text = tr("panel.disabled_hint"), fontSize = 10, color = "on_surface_variant", maxLines = 2 })
    body[#body + 1] = settingsButton()
    return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
  end

  if state.status == "not_installed" then
    local command = "npm install -g --prefix ~/.local bailian-cli"
    body[#body + 1] = ui.label({ text = tr("panel.bailian.not_installed"), fontSize = 12, color = "error" })
    body[#body + 1] = ui.label({
      text = command,
      fontSize = 10,
      color = "on_surface_variant",
      maxLines = 2,
    })
    local button = copyButton(tr("panel.copy_command"), command)
    if button ~= nil then body[#body + 1] = button end
    body[#body + 1] = updatedRow(state)
    return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
  end

  if state.status == "auth_required" then
    body[#body + 1] = ui.label({ text = tr("panel.bailian.login_required"), fontSize = 12, color = "error" })
    body[#body + 1] = ui.label({ text = "bl auth login --oauth", fontSize = 11, color = "on_surface_variant" })
    local button = copyButton(tr("panel.copy_command"), "bl auth login --oauth")
    if button ~= nil then body[#body + 1] = button end
    body[#body + 1] = updatedRow(state)
    return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
  end

  local line = errorLine(state)
  if line ~= nil then body[#body + 1] = line end

  local windows = type(state.windows) == "table" and state.windows or {}
  if #windows == 0 then
    body[#body + 1] = ui.label({
      text = state.status == "loading" and tr("widget.loading") or tr("panel.bailian.no_data"),
      fontSize = 12,
      color = "on_surface_variant",
    })
  end

  for _, period in ipairs(windows) do
    local percent = period.percent
    local color = percent ~= nil and usageColor(percent) or "on_surface_variant"
    local detail = percent ~= nil and percentText(period) or tr("panel.bailian.no_quota")

    local periodRow = {
      ui.row({ justify = "space_between", gap = 8, align = "center" }, {
        ui.label({ text = periodLabel(period.label), fontSize = 11, color = "on_surface" }),
        ui.label({ text = detail, fontSize = 11, fontWeight = "medium", color = color }),
      }),
    }

    if percent ~= nil then
      periodRow[#periodRow + 1] = ui.progress({
        progress = ratio(percent),
        height = 5,
        radius = 2,
        fill = color,
        track = "on_surface/0.10",
      })
    end

    if period.reset_at ~= nil then
      periodRow[#periodRow + 1] = ui.row({ gap = 4, align = "center" }, {
        ui.glyph({ name = "clock", size = 9, color = "on_surface_variant" }),
        ui.label({
          text = tr("panel.bailian.resets", { time = shortReset(period.reset_at) }),
          fontSize = 9,
          color = "on_surface_variant",
        }),
      })
    end

    body[#body + 1] = ui.column({
      gap = 4,
      padding = 9,
      radius = 9,
      fill = "surface_container/0.2",
    }, periodRow)
  end

  if state.has_quota_data == false then
    body[#body + 1] = ui.label({
      text = tr("panel.bailian.unlimited"),
      fontSize = 10,
      color = "on_surface_variant",
      maxLines = 3,
    })
  end

  body[#body + 1] = updatedRow(state)

  return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
end

local function providerTab(id, meta)
  local state = stateFor(id)
  local active = id == selected
  local color = active and "primary" or "on_surface"
  local alert = state.status == "error" or state.status == "auth_required"
    or state.status == "not_installed" or state.status == "unconfigured"

  local children = {
    ui.glyph({ name = meta.glyph, size = 15, color = color }),
    ui.label({
      text = meta.short_name or meta.name,
      fontSize = 11,
      fontWeight = active and "bold" or "medium",
      color = color,
      maxLines = 1,
    }),
  }
  if alert then
    children[#children + 1] = ui.glyph({ name = "alert-circle", size = 11, color = "error" })
  end

  return ui.row({
    key = "tab-" .. id,
    gap = 6,
    align = "center",
    justify = "center",
    paddingH = 10,
    minHeight = 30,
    paddingV = 4,
    radius = 8,
    flexGrow = 1,
    fill = active and "primary/0.14" or "surface_container/0.22",
    border = active and "primary/0.45" or "outline_variant/0.10",
    borderWidth = 1,
    onClick = function()
      selected = id
      render()
    end,
  }, children)
end

local function header()
  return ui.row({ align = "center", justify = "space_between", gap = 8 }, {
    ui.row({ gap = 8, align = "center" }, {
      ui.glyph({ name = "chart-line", size = 18, color = "primary" }),
      ui.label({ text = tr("panel.title"), fontSize = 16, fontWeight = "bold", color = "on_surface" }),
    }),
    ui.row({ gap = 4, align = "center" }, {
      ui.button({
        glyph = "refresh",
        variant = "ghost",
        controlSize = "sm",
        onClick = "refresh",
        tooltip = tr("panel.refresh_tooltip"),
      }),
      ui.button({
        glyph = "settings",
        variant = "ghost",
        controlSize = "sm",
        onClick = "openSettings",
        tooltip = tr("panel.settings_btn"),
      }),
      ui.button({ glyph = "close", variant = "ghost", controlSize = "sm", onClick = "closePanel" }),
    }),
  })
end

local function tabs()
  local children = {}
  for _, id in ipairs(registry.order) do
    local meta = registry.get(id)
    if meta ~= nil then children[#children + 1] = providerTab(id, meta) end
  end
  return ui.row({ gap = 6, align = "center" }, children)
end

render = function()
  local meta = registry.get(selected) or registry.get(registry.order[1])
  if meta == nil then return end

  local card
  if selected == "ark" then
    card = arkCard(meta)
  elseif selected == "bailian" then
    card = bailianCard(meta)
  else
    card = deepseekCard(meta)
  end

  panel.render(ui.column({ flexGrow = 1, gap = 10, padding = 12 }, {
    header(),
    tabs(),
    ui.separator({}),
    ui.scroll({ flexGrow = 1, gap = 10 }, { card }),
  }))
end

function closePanel()
  panel.close()
end

function openSettings()
  noctalia.openSettings()
end

function refresh()
  noctalia.state.set("aiusage.refresh_requested", true)
end

function onOpen(context)
  load()
  if type(context) == "string" and registry.get(context) ~= nil then
    selected = context
  end
  if selected == nil or registry.get(selected) == nil then
    selected = registry.first_enabled()
  end
  render()
end

noctalia.state.watch("aiusage.providers", function(value)
  if type(value) == "table" then
    providers = value
    if selected ~= nil then render() end
  end
end)

load()
local configured = tostring(noctalia.getConfig("provider") or "")
selected = registry.get(configured) ~= nil and configured or registry.first_enabled()
