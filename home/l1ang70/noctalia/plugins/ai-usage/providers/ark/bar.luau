--!nonstrict
-- Volcengine Ark bar capsule renderer.

local format = require("../../core/format.luau")
local windows = require("../../core/windows.luau")

local M = {}

function M.render(meta, state, baseTooltip)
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
  local item, period = windows.bestArkPeriod(state, wanted ~= "worst" and wanted or nil)
  if item == nil and wanted ~= "worst" then
    item, period = windows.bestArkPeriod(state, nil)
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

  local detail = format.periodLabel(period.label)
  if period.used ~= nil and period.total ~= nil and period.total > 0 then
    detail = detail .. "  " .. string.format("%.2f/%.2f", period.used, period.total)
  end

  local tooltip = {
    { key = noctalia.tr("tooltip.provider"), value = meta.name },
    { key = noctalia.tr("tooltip.ark_product"), value = tostring(item.product or "Ark") },
    { key = noctalia.tr("tooltip.ark_window"), value = detail },
    { key = noctalia.tr("tooltip.ark_reset"), value = format.shortReset(period.reset_at) or noctalia.tr("status.never") },
    { key = noctalia.tr("tooltip.updated"), value = state.updated_at or noctalia.tr("status.never") },
  }
  if state.error ~= nil then
    tooltip[#tooltip + 1] = { key = noctalia.tr("tooltip.status"), value = tostring(state.error) }
  end
  barWidget.setTooltip(tooltip)
end

return M
