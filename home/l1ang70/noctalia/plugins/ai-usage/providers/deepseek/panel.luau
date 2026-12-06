--!nonstrict
-- DeepSeek panel card.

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
    body[#body + 1] = ui.label({ text = noctalia.tr("panel.deepseek.unconfigured"), fontSize = 12, color = "error" })
    body[#body + 1] = ui.label({
      text = noctalia.tr("panel.deepseek.unconfigured_desc"),
      fontSize = 10,
      color = "on_surface_variant",
      maxLines = 3,
    })
    body[#body + 1] = common.settingsButton()
    return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
  end

  if state.balance == nil then
    local isError = state.status == "error" or state.status == "stale"
    body[#body + 1] = ui.label({
      text = isError and noctalia.tr("widget.error") or noctalia.tr("widget.loading"),
      fontSize = 18,
      fontWeight = "bold",
      color = isError and "error" or "on_surface_variant",
    })
    local line = common.errorLine(state)
    if line ~= nil then body[#body + 1] = line end
    body[#body + 1] = common.updatedRow(state)
    return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
  end

  local threshold = tonumber(noctalia.getConfig("low_balance_threshold")) or 10.0
  local low = state.balance < threshold or state.status == "empty"
  body[#body + 1] = ui.row({ justify = "space_between", align = "end", gap = 8 }, {
    ui.column({ gap = 1 }, {
      ui.label({
        text = format.money(state.balance, state.currency),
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
      text = noctalia.tr("panel.deepseek.low_balance"),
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
        text = noctalia.tr("panel.deepseek.wallet_detail", {
          total = format.money(wallet.total, wallet.currency),
          granted = format.money(wallet.granted, wallet.currency),
          topped = format.money(wallet.topped_up, wallet.currency),
        }),
        fontSize = 10,
        color = "on_surface",
      }),
    })
  end

  local line = common.errorLine(state)
  if line ~= nil then body[#body + 1] = line end
  body[#body + 1] = common.updatedRow(state)

  return ui.column({ fill = "surface_container/0.3", radius = 14, padding = 14, gap = 9 }, body)
end

return M
