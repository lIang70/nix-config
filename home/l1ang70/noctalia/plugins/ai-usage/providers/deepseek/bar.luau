--!nonstrict
-- DeepSeek bar capsule renderer.

local format = require("../../core/format.luau")

local M = {}

function M.render(meta, state, baseTooltip)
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
  local text = format.money(state.balance, state.currency)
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

return M
