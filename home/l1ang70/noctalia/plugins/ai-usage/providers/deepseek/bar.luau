--!nonstrict
-- DeepSeek bar capsule renderer. Balance-only, but it still draws through
-- ui/capsule.luau so the widget never mixes a render tree with text setters.

local format = require("../../core/format.luau")
local capsule = require("../../ui/capsule.luau")

local M = {}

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
      text = noctalia.tr("widget.deepseek.no_key"),
      tint = "error",
      tooltip = {
        { key = noctalia.tr("tooltip.provider"), value = meta.name },
        { key = noctalia.tr("tooltip.status"), value = noctalia.tr("status.unconfigured") },
        { key = noctalia.tr("tooltip.action"), value = noctalia.tr("tooltip.click_to_configure") },
      },
    })
    return
  end

  if state.balance == nil then
    local isError = state.status == "error" or state.status == "stale"
    capsule.render({
      meta = meta,
      glyph = isError and "alert-circle" or "refresh",
      status = state.status,
      text = isError and noctalia.tr("widget.error") or "…",
      tint = isError and "error" or "on_surface_variant",
      tooltip = baseTooltip(meta, state.error or noctalia.tr("status." .. tostring(state.status or "loading"))),
    })
    return
  end

  local threshold = tonumber(noctalia.getConfig("low_balance_threshold")) or 10.0
  local text = format.money(state.balance, state.currency)

  local tint = "primary"
  if state.balance < threshold or state.status == "empty" then
    tint = "error"
  elseif state.status == "stale" then
    tint = "secondary"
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

  capsule.render({ meta = meta, status = state.status, text = text, tint = tint, tooltip = tooltip })
end

return M
