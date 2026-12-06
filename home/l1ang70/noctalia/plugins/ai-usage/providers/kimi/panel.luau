--!nonstrict
-- Kimi Code panel card.

local format = require("../../core/format.luau")
local common = require("../../ui/common.luau")

local M = {}

function M.render(meta, state)
  local body = { common.providerHeader(meta, state), ui.separator({}) }

  if state.status == "disabled" then
    body[#body + 1] = ui.label({ text = noctalia.tr("panel.disabled"), fontSize = 12, color = "on_surface_variant" })
    body[#body + 1] = ui.label({ text = noctalia.tr("panel.disabled_hint"), fontSize = 10, color = "on_surface_variant", maxLines = 2 })
    body[#body + 1] = common.settingsButton()
    return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
  end

  if state.status == "unconfigured" then
    body[#body + 1] = ui.label({ text = noctalia.tr("panel.kimi.unconfigured"), fontSize = 12, color = "error" })
    body[#body + 1] = ui.label({
      text = noctalia.tr("panel.kimi.unconfigured_desc"),
      fontSize = 10,
      color = "on_surface_variant",
      maxLines = 3,
    })
    body[#body + 1] = common.settingsButton()
    return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
  end

  if state.status == "auth_required" then
    body[#body + 1] = ui.label({ text = noctalia.tr("panel.kimi.login_required"), fontSize = 12, color = "error" })
    local line = common.errorLine(state)
    if line ~= nil then body[#body + 1] = line end
    body[#body + 1] = ui.label({
      text = noctalia.tr("panel.kimi.key_hint"),
      fontSize = 10,
      color = "on_surface_variant",
      maxLines = 3,
    })
    body[#body + 1] = common.settingsButton()
    return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
  end

  local line = common.errorLine(state)
  if line ~= nil then body[#body + 1] = line end

  local windows = type(state.windows) == "table" and state.windows or {}
  if #windows == 0 then
    body[#body + 1] = ui.label({
      text = state.status == "loading" and noctalia.tr("widget.loading") or noctalia.tr("panel.kimi.no_data"),
      fontSize = 12,
      color = "on_surface_variant",
    })
  end

  for _, period in ipairs(windows) do
    local percent = period.percent
    local color = percent ~= nil and format.usageColor(percent) or "on_surface_variant"
    local detail = percent ~= nil and format.percentText(period) or noctalia.tr("panel.kimi.no_quota")

    local periodRow = {
      ui.row({ justify = "space_between", gap = 8, align = "center" }, {
        ui.label({ text = format.periodLabel(period.label), fontSize = 11, color = "on_surface" }),
        ui.label({ text = detail, fontSize = 11, fontWeight = "medium", color = color }),
      }),
    }

    if percent ~= nil then
      periodRow[#periodRow + 1] = ui.progress({
        progress = format.ratio(percent),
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
          text = noctalia.tr("panel.kimi.resets", { time = format.shortReset(period.reset_at) }),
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

  if #windows > 0 then
    body[#body + 1] = ui.label({
      text = noctalia.tr("panel.kimi.percent_only"),
      fontSize = 10,
      color = "on_surface_variant",
      maxLines = 3,
    })
  end

  body[#body + 1] = common.updatedRow(state)

  return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
end

return M
