--!nonstrict
-- Reusable panel UI. This module must not read the poller store; the panel
-- passes provider snapshots in.

local format = require("../core/format.luau")
local windows = require("../core/windows.luau")

local M = {}

local function tr(key, args)
  return noctalia.tr(key, args)
end

function M.statusBadge(status)
  local color = format.statusColor(status)
  local glyph = "check"
  if status == "error" or status == "auth_required" or status == "not_installed"
    or status == "unconfigured" then
    glyph = "alert-circle"
  elseif status == "stale" or status == "empty" then
    glyph = "clock"
  elseif status == "disabled" then
    glyph = "power"
  elseif status == "loading" then
    glyph = "refresh"
  end

  return ui.row({
    gap = 4,
    align = "center",
    paddingH = 7,
    paddingV = 3,
    radius = 6,
    fill = color .. "/0.12",
  }, {
    ui.glyph({ name = glyph, size = 10, color = color }),
    ui.label({ text = format.statusLabel(status), fontSize = 10, color = color, maxLines = 1 }),
  })
end

function M.providerHeader(meta, state)
  local children = {
    ui.row({ gap = 8, align = "center" }, {
      ui.glyph({ name = meta.glyph, size = 18, color = format.statusColor(state.status) }),
      ui.column({ gap = 1 }, {
        ui.label({ text = meta.name, fontSize = 15, fontWeight = "bold", color = "on_surface" }),
        state.viewer ~= nil and ui.label({
          text = tostring(state.viewer),
          fontSize = 10,
          color = "on_surface_variant",
          maxLines = 1,
        }) or ui.label({ text = "", fontSize = 1 }),
      }),
      ui.spacer({ flexGrow = 1 }),
      M.statusBadge(state.status),
    }),
  }
  return ui.column({ gap = 8 }, children)
end

function M.updatedRow(state)
  return ui.row({ justify = "space_between", gap = 8 }, {
    ui.label({ text = tr("panel.updated"), fontSize = 10, color = "on_surface_variant" }),
    ui.label({
      text = state.updated_at ~= nil and tostring(state.updated_at) or tr("status.never"),
      fontSize = 10,
      color = "on_surface_variant",
    }),
  })
end

-- Consumption pace for one window: a positive delta means the quota is burning
-- faster than the window elapses. nil when the stamp or the label cannot
-- support the comparison, so the row falls back to the bare reset stamp.
function M.paceText(period)
  local delta = format.paceDelta(period.percent, period.reset_at, windows.hours(period.label))
  if delta == nil then return nil, nil end
  if delta == 0 then return tr("panel.pace_on_track"), "on_surface_variant" end
  local key = delta > 0 and "panel.pace_ahead" or "panel.pace_behind"
  return tr(key, { points = math.abs(delta) }), (delta > 0 and "secondary" or "on_surface_variant")
end

-- Reset stamp on the left, pace on the right: one line reads a window's timing
-- without a second row of its own.
function M.resetRow(period, text)
  local stamp = ui.row({ gap = 4, align = "center" }, {
    ui.glyph({ name = "clock", size = 9, color = "on_surface_variant" }),
    ui.label({ text = text, fontSize = 9, color = "on_surface_variant" }),
  })
  local pace, color = M.paceText(period)
  if pace == nil then return stamp end
  return ui.row({ justify = "space_between", gap = 8, align = "center" }, {
    stamp,
    ui.label({ text = pace, fontSize = 9, color = color }),
  })
end

function M.settingsButton()
  return ui.button({
    text = tr("panel.open_settings"),
    variant = "primary",
    controlSize = "sm",
    onClick = "openSettings",
  })
end

function M.copyButton(text, command)
  if type(noctalia.copyToClipboard) ~= "function" then return nil end
  return ui.button({
    text = text,
    variant = "ghost",
    controlSize = "sm",
    onClick = function()
      noctalia.copyToClipboard(command, "text/plain")
    end,
  })
end

function M.errorLine(state)
  if state.error == nil then return nil end
  return ui.label({
    text = tostring(state.error),
    fontSize = 10,
    color = "error",
    maxLines = 3,
  })
end

function M.header()
  return ui.row({ align = "center", justify = "space_between", gap = 8 }, {
    ui.row({ gap = 8, align = "center" }, {
      ui.glyph({ name = "chart-line", size = 18, color = "primary" }),
      ui.label({ text = tr("panel.title"), fontSize = 16, fontWeight = "bold", color = "on_surface" }),
    }),
    ui.row({ gap = 4, align = "center" }, {
      ui.button({
        glyph = "refresh",
        variant = "ghost",
        controlSize = "sm",
        onClick = "refresh",
        tooltip = tr("panel.refresh_tooltip"),
      }),
      ui.button({
        glyph = "settings",
        variant = "ghost",
        controlSize = "sm",
        onClick = "openSettings",
        tooltip = tr("panel.settings_btn"),
      }),
      ui.button({ glyph = "close", variant = "ghost", controlSize = "sm", onClick = "closePanel" }),
    }),
  })
end

return M
