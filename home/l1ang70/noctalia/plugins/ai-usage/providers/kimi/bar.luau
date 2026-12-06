--!nonstrict
-- Kimi Code bar adapter. Window choice and tooltip rows belong to the provider;
-- the capsule shape belongs to ui/capsule.luau.

local format = require("../../core/format.luau")
local capsule = require("../../ui/capsule.luau")
local windows = require("../../core/windows.luau")

local M = {}

local function tooltipRows(meta, ranked, display)
  local rows = {
    { key = noctalia.tr("tooltip.provider"), value = meta.name },
  }
  for _, period in ipairs(ranked) do
    local detail = format.percentText(period, display)
    if period.reset_at ~= nil then
      detail = detail .. " · " .. noctalia.tr("tooltip.kimi_reset") .. " "
        .. (format.shortReset(period.reset_at) or noctalia.tr("status.never"))
    end
    rows[#rows + 1] = { key = format.periodLabel(period.label), value = detail }
  end
  return rows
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

  if state.status == "unconfigured" then
    capsule.render({
      meta = meta,
      glyph = "key",
      status = state.status,
      text = noctalia.tr("widget.kimi.no_key"),
      tint = "error",
      tooltip = {
        { key = noctalia.tr("tooltip.provider"), value = meta.name },
        { key = noctalia.tr("tooltip.status"), value = noctalia.tr("status.unconfigured") },
        { key = noctalia.tr("tooltip.action"), value = noctalia.tr("tooltip.click_to_configure") },
      },
    })
    return
  end

  if state.status == "auth_required" then
    capsule.render({
      meta = meta,
      glyph = "lock",
      status = state.status,
      text = noctalia.tr("widget.kimi.login"),
      tint = "error",
      tooltip = {
        { key = noctalia.tr("tooltip.provider"), value = meta.name },
        { key = noctalia.tr("tooltip.status"), value = noctalia.tr("status.auth_required") },
        { key = noctalia.tr("tooltip.action"), value = noctalia.tr("tooltip.kimi_auth") },
      },
    })
    return
  end

  local wanted = tostring(noctalia.getConfig("kimi_window") or "worst")
  local ranked = windows.ranked(state, wanted ~= "worst" and wanted or nil)

  if #ranked == 0 then
    local isError = state.status == "error" or state.status == "stale"
    capsule.render({
      meta = meta,
      glyph = isError and "alert-circle" or meta.glyph,
      status = state.status,
      text = isError and noctalia.tr("widget.error")
        or (state.status == "loading" and "…" or noctalia.tr("widget.kimi.no_plan")),
      tint = isError and "error" or "on_surface_variant",
      tooltip = baseTooltip(meta, state.error or noctalia.tr("status." .. tostring(state.status or "empty"))),
    })
    return
  end

  local display = tostring(noctalia.getConfig("usage_display") or "used")
  local tooltip = tooltipRows(meta, ranked, display)
  tooltip[#tooltip + 1] = { key = noctalia.tr("tooltip.updated"), value = state.updated_at or noctalia.tr("status.never") }
  if state.error ~= nil then
    tooltip[#tooltip + 1] = { key = noctalia.tr("tooltip.status"), value = tostring(state.error) }
  end

  capsule.render({ meta = meta, status = state.status, periods = ranked, tooltip = tooltip })
end

return M
