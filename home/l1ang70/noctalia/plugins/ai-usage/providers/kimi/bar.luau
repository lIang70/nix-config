--!nonstrict
-- Kimi Code bar capsule renderer.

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

  if state.status == "unconfigured" then
    barWidget.setGlyph("key")
    barWidget.setText(noctalia.tr("widget.kimi.no_key"))
    barWidget.setColor("error")
    barWidget.setTooltip({
      { key = noctalia.tr("tooltip.provider"), value = meta.name },
      { key = noctalia.tr("tooltip.status"), value = noctalia.tr("status.unconfigured") },
      { key = noctalia.tr("tooltip.action"), value = noctalia.tr("tooltip.click_to_configure") },
    })
    return
  end

  if state.status == "auth_required" then
    barWidget.setGlyph("lock")
    barWidget.setText(noctalia.tr("widget.kimi.login"))
    barWidget.setColor("error")
    barWidget.setTooltip({
      { key = noctalia.tr("tooltip.provider"), value = meta.name },
      { key = noctalia.tr("tooltip.status"), value = noctalia.tr("status.auth_required") },
      { key = noctalia.tr("tooltip.action"), value = noctalia.tr("tooltip.kimi_auth") },
    })
    return
  end

  local wanted = tostring(noctalia.getConfig("kimi_window") or "worst")
  local period = windows.bestWindow(state, wanted ~= "worst" and wanted or nil)
  if period == nil and wanted ~= "worst" then
    period = windows.bestWindow(state, nil)
  end

  if period == nil then
    local isError = state.status == "error" or state.status == "stale"
    barWidget.setGlyph(isError and "alert-circle" or meta.glyph)
    barWidget.setText(isError and noctalia.tr("widget.error")
      or (state.status == "loading" and "…" or noctalia.tr("widget.kimi.no_plan")))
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
    { key = noctalia.tr("tooltip.kimi_window"), value = format.periodLabel(period.label) },
    { key = noctalia.tr("tooltip.kimi_reset"), value = format.shortReset(period.reset_at) or noctalia.tr("status.never") },
    { key = noctalia.tr("tooltip.updated"), value = state.updated_at or noctalia.tr("status.never") },
  }
  if state.error ~= nil then
    tooltip[#tooltip + 1] = { key = noctalia.tr("tooltip.status"), value = tostring(state.error) }
  end
  barWidget.setTooltip(tooltip)
end

return M
