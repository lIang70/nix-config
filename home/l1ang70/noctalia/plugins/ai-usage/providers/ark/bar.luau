--!nonstrict
-- Volcengine Ark bar adapter. arkcli nests windows under products, so the
-- capsule gets the periods and the tooltip names the product.

local format = require("../../core/format.luau")
local capsule = require("../../ui/capsule.luau")
local windows = require("../../core/windows.luau")

local M = {}

local function detailText(period, display)
  local detail = format.percentText(period, display)
  if period.used ~= nil and period.total ~= nil and period.total > 0 then
    detail = detail .. "  " .. string.format("%.2f/%.2f", period.used, period.total)
  end
  if period.reset_at ~= nil then
    detail = detail .. " · " .. noctalia.tr("tooltip.ark_reset") .. " "
      .. (format.shortReset(period.reset_at) or noctalia.tr("status.never"))
  end
  return detail
end

function M.render(meta, state, baseTooltip)
  if state.status == "disabled" then
    capsule.render({
      meta = meta,
      status = state.status,
      text = noctalia.tr("widget.disabled"),
      tint = "on_surface_variant",
      tooltip = baseTooltip(meta, noctalia.tr("status.disabled")),
    })
    return
  end

  if state.status == "not_installed" then
    capsule.render({
      meta = meta,
      glyph = "terminal",
      status = state.status,
      text = "arkcli",
      tint = "error",
      tooltip = {
        { key = noctalia.tr("tooltip.provider"), value = meta.name },
        { key = noctalia.tr("tooltip.status"), value = noctalia.tr("status.not_installed") },
        { key = noctalia.tr("tooltip.action"), value = noctalia.tr("tooltip.install_arkcli") },
      },
    })
    return
  end

  if state.status == "auth_required" then
    capsule.render({
      meta = meta,
      glyph = "lock",
      status = state.status,
      text = noctalia.tr("widget.ark.login"),
      tint = "error",
      tooltip = {
        { key = noctalia.tr("tooltip.provider"), value = meta.name },
        { key = noctalia.tr("tooltip.status"), value = noctalia.tr("status.auth_required") },
        { key = noctalia.tr("tooltip.action"), value = "arkcli auth login" },
      },
    })
    return
  end

  local wanted = tostring(noctalia.getConfig("ark_window") or "worst")
  local ranked = windows.rankedArk(state, wanted ~= "worst" and wanted or nil)

  if #ranked == 0 then
    local isError = state.status == "error" or state.status == "stale"
    capsule.render({
      meta = meta,
      glyph = isError and "alert-circle" or meta.glyph,
      status = state.status,
      text = isError and noctalia.tr("widget.error")
        or (state.status == "loading" and "…" or noctalia.tr("widget.ark.no_plan")),
      tint = isError and "error" or "on_surface_variant",
      tooltip = baseTooltip(meta, state.error or noctalia.tr("status." .. tostring(state.status or "empty"))),
    })
    return
  end

  local display = tostring(noctalia.getConfig("usage_display") or "used")
  local periods = {}
  local tooltip = {
    { key = noctalia.tr("tooltip.provider"), value = meta.name },
  }
  -- Windows from different products can share a label, so the product rides in
  -- each row instead of a single header that would mislabel the second bar.
  for _, pair in ipairs(ranked) do
    periods[#periods + 1] = pair.period
    tooltip[#tooltip + 1] = {
      key = tostring(pair.item.product or "Ark") .. " · " .. format.periodLabel(pair.period.label),
      value = detailText(pair.period, display),
    }
  end
  tooltip[#tooltip + 1] = { key = noctalia.tr("tooltip.updated"), value = state.updated_at or noctalia.tr("status.never") }
  if state.error ~= nil then
    tooltip[#tooltip + 1] = { key = noctalia.tr("tooltip.status"), value = tostring(state.error) }
  end

  capsule.render({ meta = meta, status = state.status, periods = periods, tooltip = tooltip })
end

return M
