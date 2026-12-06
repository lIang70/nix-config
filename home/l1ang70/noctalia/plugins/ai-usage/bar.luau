--!nonstrict
-- One bar capsule. The poller publishes every provider; this entry selects one
-- using the persisted `provider` setting and renders only that provider.

local registry = require("./providers.luau")

local selected = "deepseek"
local SYMBOLS = {
  CNY = "¥",
  USD = "$",
  EUR = "€",
  GBP = "£",
  JPY = "¥",
}

local function providerId()
  local id = tostring(noctalia.getConfig("provider") or "deepseek")
  if registry.get(id) == nil then id = registry.first_enabled() end
  if id ~= nil and not registry.enabled(id) then
    local fallback = registry.first_enabled()
    if fallback ~= nil then id = fallback end
  end
  return id
end

local function snapshot()
  local all = noctalia.state.get("aiusage.providers")
  if type(all) ~= "table" then return nil end
  return all[selected]
end

local function money(value, currency)
  if value == nil then return "--" end
  local symbol = SYMBOLS[currency or ""] or ""
  if symbol ~= "" then return string.format("%s%.2f", symbol, value) end
  return string.format("%.2f %s", value, currency or "")
end

local function shortReset(value)
  if value == nil then return nil end
  local text = tostring(value):gsub("T", " "):gsub("%+%d%d:%d%d$", "")
  if #text > 16 then text = string.sub(text, 1, 16) end
  return text
end

local function periodLabel(label)
  local key = "period." .. tostring(label)
  local translated = noctalia.tr(key)
  if translated ~= key then return translated end
  return tostring(label or "?")
end

local function bestArkPeriod(state, wanted)
  local bestItem, bestPeriod, bestPercent = nil, nil, -1
  for _, item in ipairs(type(state.items) == "table" and state.items or {}) do
    if item.subscribed ~= false then
      for _, period in ipairs(type(item.periods) == "table" and item.periods or {}) do
        local matches = wanted == nil or tostring(period.label) == wanted
        if matches and period.percent ~= nil and period.percent > bestPercent then
          bestPercent = period.percent
          bestItem, bestPeriod = item, period
        end
      end
    end
  end
  return bestItem, bestPeriod
end

local function bestBailianWindow(state, wanted)
  local best, bestPercent = nil, -1
  for _, period in ipairs(type(state.windows) == "table" and state.windows or {}) do
    local matches = wanted == nil or tostring(period.label) == wanted
    local percent = tonumber(period.percent)
    if matches and percent ~= nil and percent > bestPercent then
      bestPercent = percent
      best = period
    end
  end
  return best
end

local function baseTooltip(meta, status)
  return {
    { key = noctalia.tr("tooltip.provider"), value = meta.name },
    { key = noctalia.tr("tooltip.status"), value = status },
    { key = noctalia.tr("tooltip.action"), value = noctalia.tr("tooltip.click_to_open") },
  }
end

local function renderDeepSeek(meta, state)
  if state.status == "disabled" then
    barWidget.setGlyph(meta.glyph)
    barWidget.setText(noctalia.tr("widget.disabled"))
    barWidget.setColor("on_surface_variant")
    barWidget.setTooltip(baseTooltip(meta, noctalia.tr("status.disabled")))
    return
  end

  if state.status == "unconfigured" then
    barWidget.setGlyph("key")
    barWidget.setText(noctalia.tr("widget.deepseek.no_key"))
    barWidget.setColor("error")
    barWidget.setTooltip({
      { key = noctalia.tr("tooltip.provider"), value = meta.name },
      { key = noctalia.tr("tooltip.status"), value = noctalia.tr("status.unconfigured") },
      { key = noctalia.tr("tooltip.action"), value = noctalia.tr("tooltip.click_to_configure") },
    })
    return
  end

  if state.balance == nil then
    local isError = state.status == "error" or state.status == "stale"
    barWidget.setGlyph(isError and "alert-circle" or "refresh")
    barWidget.setText(isError and noctalia.tr("widget.error") or "…")
    barWidget.setColor(isError and "error" or "on_surface_variant")
    barWidget.setTooltip(baseTooltip(meta, state.error or noctalia.tr("status." .. tostring(state.status or "loading"))))
    return
  end

  local threshold = tonumber(noctalia.getConfig("low_balance_threshold")) or 10.0
  local text = money(state.balance, state.currency)
  barWidget.setGlyph(meta.glyph)
  barWidget.setText(text)

  if state.balance < threshold or state.status == "empty" then
    barWidget.setColor("error")
  elseif state.status == "stale" then
    barWidget.setColor("secondary")
  else
    barWidget.setColor("primary")
  end

  local tooltip = {
    { key = noctalia.tr("tooltip.provider"), value = meta.name },
    { key = noctalia.tr("tooltip.balance"), value = text .. " " .. tostring(state.currency or "") },
    { key = noctalia.tr("tooltip.updated"), value = state.updated_at or noctalia.tr("status.never") },
  }
  if state.error ~= nil then
    tooltip[#tooltip + 1] = { key = noctalia.tr("tooltip.status"), value = tostring(state.error) }
  elseif state.balance < threshold then
    tooltip[#tooltip + 1] = { key = noctalia.tr("tooltip.status"), value = noctalia.tr("status.low_balance") }
  end
  barWidget.setTooltip(tooltip)
end

local function renderArk(meta, state)
  if state.status == "disabled" then
    barWidget.setGlyph(meta.glyph)
    barWidget.setText(noctalia.tr("widget.disabled"))
    barWidget.setColor("on_surface_variant")
    barWidget.setTooltip(baseTooltip(meta, noctalia.tr("status.disabled")))
    return
  end

  if state.status == "not_installed" then
    barWidget.setGlyph("terminal")
    barWidget.setText("arkcli")
    barWidget.setColor("error")
    barWidget.setTooltip({
      { key = noctalia.tr("tooltip.provider"), value = meta.name },
      { key = noctalia.tr("tooltip.status"), value = noctalia.tr("status.not_installed") },
      { key = noctalia.tr("tooltip.action"), value = noctalia.tr("tooltip.install_arkcli") },
    })
    return
  end

  if state.status == "auth_required" then
    barWidget.setGlyph("lock")
    barWidget.setText(noctalia.tr("widget.ark.login"))
    barWidget.setColor("error")
    barWidget.setTooltip({
      { key = noctalia.tr("tooltip.provider"), value = meta.name },
      { key = noctalia.tr("tooltip.status"), value = noctalia.tr("status.auth_required") },
      { key = noctalia.tr("tooltip.action"), value = "arkcli auth login" },
    })
    return
  end

  local wanted = tostring(noctalia.getConfig("ark_window") or "worst")
  local item, period = bestArkPeriod(state, wanted ~= "worst" and wanted or nil)
  if item == nil and wanted ~= "worst" then
    item, period = bestArkPeriod(state, nil)
  end

  if item == nil or period == nil then
    local isError = state.status == "error" or state.status == "stale"
    barWidget.setGlyph(isError and "alert-circle" or meta.glyph)
    barWidget.setText(isError and noctalia.tr("widget.error")
      or (state.status == "loading" and "…" or noctalia.tr("widget.ark.no_plan")))
    barWidget.setColor(isError and "error" or "on_surface_variant")
    barWidget.setTooltip(baseTooltip(meta, state.error or noctalia.tr("status." .. tostring(state.status or "empty"))))
    return
  end

  local percent = period.percent or 0
  barWidget.setGlyph(meta.glyph)
  barWidget.setText(string.format("%.0f%%", percent))
  if percent >= 90 then
    barWidget.setColor("error")
  elseif percent >= 75 then
    barWidget.setColor("secondary")
  elseif state.status == "stale" then
    barWidget.setColor("on_surface_variant")
  else
    barWidget.setColor("primary")
  end

  local detail = periodLabel(period.label)
  if period.used ~= nil and period.total ~= nil and period.total > 0 then
    detail = detail .. "  " .. string.format("%.2f/%.2f", period.used, period.total)
  end

  local tooltip = {
    { key = noctalia.tr("tooltip.provider"), value = meta.name },
    { key = noctalia.tr("tooltip.ark_product"), value = tostring(item.product or "Ark") },
    { key = noctalia.tr("tooltip.ark_window"), value = detail },
    { key = noctalia.tr("tooltip.ark_reset"), value = shortReset(period.reset_at) or noctalia.tr("status.never") },
    { key = noctalia.tr("tooltip.updated"), value = state.updated_at or noctalia.tr("status.never") },
  }
  if state.error ~= nil then
    tooltip[#tooltip + 1] = { key = noctalia.tr("tooltip.status"), value = tostring(state.error) }
  end
  barWidget.setTooltip(tooltip)
end

local function renderBailian(meta, state)
  if state.status == "disabled" then
    barWidget.setGlyph(meta.glyph)
    barWidget.setText(noctalia.tr("widget.disabled"))
    barWidget.setColor("on_surface_variant")
    barWidget.setTooltip(baseTooltip(meta, noctalia.tr("status.disabled")))
    return
  end

  if state.status == "not_installed" then
    barWidget.setGlyph("terminal")
    barWidget.setText("bl")
    barWidget.setColor("error")
    barWidget.setTooltip({
      { key = noctalia.tr("tooltip.provider"), value = meta.name },
      { key = noctalia.tr("tooltip.status"), value = noctalia.tr("status.not_installed") },
      { key = noctalia.tr("tooltip.action"), value = noctalia.tr("tooltip.install_bl") },
    })
    return
  end

  if state.status == "auth_required" then
    barWidget.setGlyph("lock")
    barWidget.setText(noctalia.tr("widget.bailian.login"))
    barWidget.setColor("error")
    barWidget.setTooltip({
      { key = noctalia.tr("tooltip.provider"), value = meta.name },
      { key = noctalia.tr("tooltip.status"), value = noctalia.tr("status.auth_required") },
      { key = noctalia.tr("tooltip.action"), value = "bl auth login --oauth" },
    })
    return
  end

  local wanted = tostring(noctalia.getConfig("bailian_window") or "worst")
  local period = bestBailianWindow(state, wanted ~= "worst" and wanted or nil)
  if period == nil and wanted ~= "worst" then
    period = bestBailianWindow(state, nil)
  end

  if period == nil then
    local isError = state.status == "error" or state.status == "stale"
    barWidget.setGlyph(isError and "alert-circle" or meta.glyph)
    barWidget.setText(isError and noctalia.tr("widget.error")
      or (state.status == "loading" and "…" or noctalia.tr("widget.bailian.no_plan")))
    barWidget.setColor(isError and "error" or "on_surface_variant")
    barWidget.setTooltip(baseTooltip(meta, state.error or noctalia.tr("status." .. tostring(state.status or "empty"))))
    return
  end

  local percent = period.percent or 0
  barWidget.setGlyph(meta.glyph)
  barWidget.setText(string.format("%.0f%%", percent))
  if percent >= 90 then
    barWidget.setColor("error")
  elseif percent >= 75 then
    barWidget.setColor("secondary")
  elseif state.status == "stale" then
    barWidget.setColor("on_surface_variant")
  else
    barWidget.setColor("primary")
  end

  local tooltip = {
    { key = noctalia.tr("tooltip.provider"), value = meta.name },
    { key = noctalia.tr("tooltip.bailian_window"), value = periodLabel(period.label) },
    { key = noctalia.tr("tooltip.bailian_reset"), value = shortReset(period.reset_at) or noctalia.tr("status.never") },
    { key = noctalia.tr("tooltip.updated"), value = state.updated_at or noctalia.tr("status.never") },
  }
  if state.error ~= nil then
    tooltip[#tooltip + 1] = { key = noctalia.tr("tooltip.status"), value = tostring(state.error) }
  end
  barWidget.setTooltip(tooltip)
end

local function render()
  selected = providerId()
  local meta = registry.get(selected)
  if meta == nil then return end

  local state = snapshot()
  if type(state) ~= "table" then
    barWidget.setGlyph("refresh")
    barWidget.setText("…")
    barWidget.setColor("on_surface_variant")
    barWidget.setTooltip(baseTooltip(meta, noctalia.tr("status.loading")))
    return
  end

  if selected == "deepseek" then
    renderDeepSeek(meta, state)
  elseif selected == "ark" then
    renderArk(meta, state)
  elseif selected == "bailian" then
    renderBailian(meta, state)
  end
end

function update()
  render()
end

function onClick()
  noctalia.togglePanel("l1ang70/ai-usage:panel", selected)
end

noctalia.state.watch("aiusage.providers", function(value)
  if type(value) == "table" then render() end
end)

selected = providerId()
render()
