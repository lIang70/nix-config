--!nonstrict
-- Volcengine Ark panel card.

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

  if state.status == "not_installed" then
    body[#body + 1] = ui.label({ text = noctalia.tr("panel.ark.not_installed"), fontSize = 12, color = "error" })
    body[#body + 1] = ui.label({
      text = "npm install -g --prefix ~/.local @volcengine/ark-cli@latest",
      fontSize = 10,
      color = "on_surface_variant",
      maxLines = 2,
    })
    local button = common.copyButton(noctalia.tr("panel.copy_command"), "npm install -g --prefix ~/.local @volcengine/ark-cli@latest")
    if button ~= nil then body[#body + 1] = button end
    body[#body + 1] = common.updatedRow(state)
    return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
  end

  if state.status == "auth_required" then
    body[#body + 1] = ui.label({ text = noctalia.tr("panel.ark.login_required"), fontSize = 12, color = "error" })
    body[#body + 1] = ui.label({ text = "arkcli auth login", fontSize = 11, color = "on_surface_variant" })
    local button = common.copyButton(noctalia.tr("panel.copy_command"), "arkcli auth login")
    if button ~= nil then body[#body + 1] = button end
    body[#body + 1] = common.updatedRow(state)
    return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
  end

  local line = common.errorLine(state)
  if line ~= nil then body[#body + 1] = line end

  local items = type(state.items) == "table" and state.items or {}
  if #items == 0 then
    body[#body + 1] = ui.label({
      text = state.status == "loading" and noctalia.tr("widget.loading") or noctalia.tr("panel.ark.no_plan"),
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
          text = noctalia.tr("panel.ark.not_subscribed"),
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
      local color = format.usageColor(percent)
      local detail = format.percentText(period)
      if period.used ~= nil and period.total ~= nil then
        detail = detail .. "  " .. string.format("%.2f / %.2f", period.used, period.total)
      end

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
            text = noctalia.tr("panel.ark.resets", { time = format.shortReset(period.reset_at) }),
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

  body[#body + 1] = common.updatedRow(state)

  return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
end

return M
