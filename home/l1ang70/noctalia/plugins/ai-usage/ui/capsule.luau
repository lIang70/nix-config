--!nonstrict
-- The one bar capsule shape. Providers hand in their windows and tooltip rows;
-- the tree is built here so every provider draws through `barWidget.render`.
-- Once a tree is active the widget ignores `setText`/`setGlyph`, so the capsule
-- is the only place that decides between horizontal and vertical layouts.

local format = require("../core/format.luau")
local windows = require("../core/windows.luau")

local M = {}

local GAUGE_WIDTH = 32
local MINI_HEIGHT = 14
local MINI_WIDTH = 6

-- Statuses that mean the read itself failed, not just that the number is old.
local FAILED = {
  error = true,
  auth_required = true,
  not_installed = true,
  unconfigured = true,
}

-- Tiers keep the old capsule semantics: a nearly full window is the alarm,
-- then a stale reading, then the calm primary.
local function tintFor(percent, status)
  local value = tonumber(percent) or 0
  if status == "error" then return "error" end
  if value >= 90 then return "error" end
  if value >= 75 then return "secondary" end
  if status == "stale" then return "on_surface_variant" end
  return "primary"
end

local function glyphNode(name, color)
  return ui.glyph({ name = name, size = 16, width = 18, height = 18, color = color })
end

local function countdownNode(text, color)
  return ui.row({ gap = 3, align = "center" }, {
    ui.glyph({ name = "clock", size = 11, color = color }),
    ui.label({ text = text, fontSize = 11, color = color, maxLines = 1 }),
  })
end

-- The shortest window gets the tall bar; a second window stacks under it.
local function bars(periods, display)
  local children = {
    ui.progress({
      progress = format.ratio(format.displayPercent(periods[1].percent, display)),
      fill = periods[1].tint,
      track = "on_surface/0.14",
      radius = 3,
      width = GAUGE_WIDTH,
      height = 6,
    }),
  }
  if periods[2] ~= nil then
    children[#children + 1] = ui.progress({
      progress = format.ratio(format.displayPercent(periods[2].percent, display)),
      fill = periods[2].tint,
      track = "on_surface/0.10",
      radius = 2,
      width = GAUGE_WIDTH,
      height = 3,
    })
  end
  return ui.column({ gap = 2, align = "center" }, children)
end

-- Vertical bars get a track box with the fill pinned to its bottom.
local function miniGauge(percent, tint)
  local level = math.max(0, math.min(100, tonumber(percent) or 0)) / 100
  local filled = math.max(2, math.floor(MINI_HEIGHT * level + 0.5))
  return ui.column({
    width = MINI_WIDTH,
    height = MINI_HEIGHT,
    radius = 2,
    fill = "on_surface/0.16",
    justify = "end",
    align = "stretch",
  }, {
    ui.box({ width = MINI_WIDTH, height = filled, radius = 2, fill = tint }),
  })
end

-- options: { meta, glyph, status, tint, periods, text, tooltip }
-- `periods` is shortest-first; only the first two are drawn. `text` carries
-- balance-style readings and status messages that have no window. The
-- `usage_display`, `extras` and `visualization` settings decide the reading,
-- the countdown/pace extras and whether the bars are drawn.
function M.render(options)
  local opts = options or {}
  local meta = opts.meta or {}
  local status = tostring(opts.status or "")
  local glyph = tostring(opts.glyph or meta.glyph or "chart-line")
  local failed = FAILED[status] == true
  local glyphColor = opts.glyphColor or (failed and "error" or "on_surface")
  local vertical = type(barWidget.isVertical) == "function" and barWidget.isVertical() == true

  local display = tostring(noctalia.getConfig("usage_display") or "used")
  local extras = tostring(noctalia.getConfig("extras") or "countdown")
  local visualization = tostring(noctalia.getConfig("visualization") or "gauge")
  local showCountdown = extras == "countdown" or extras == "both"
  local showPace = extras == "pace" or extras == "both"

  local periods = {}
  for _, period in ipairs(type(opts.periods) == "table" and opts.periods or {}) do
    if type(period) == "table" and tonumber(period.percent) ~= nil then
      local used = tonumber(period.percent) or 0
      periods[#periods + 1] = {
        percent = used,
        shown = format.displayPercent(used, display),
        tint = tintFor(used, status),
        reset_at = period.reset_at,
        label = period.label,
      }
    end
  end

  -- The number and the countdown follow the busiest window, the way the capsule
  -- behaved before the bars existed: a quiet 5h window must not hide an
  -- exhausted monthly one. Only the bars are ordered by window length.
  local primary, busiest = nil, -1
  for _, period in ipairs(periods) do
    if period.percent > busiest then primary, busiest = period, period.percent end
  end
  local tint = opts.tint or (primary ~= nil and primary.tint or "on_surface_variant")
  local nodes = { glyphNode(glyph, glyphColor) }

  if primary ~= nil then
    if visualization ~= "none" then
      nodes[#nodes + 1] = vertical and miniGauge(primary.shown, primary.tint) or bars(periods, display)
    end

    local countdown = nil
    if showCountdown and primary.percent >= 90 then
      countdown = format.duration(primary.reset_at)
    end
    -- An exhausted window has no useful percentage left; the countdown is the
    -- reading then, while the tooltip still carries both numbers.
    if countdown == nil or primary.percent < 100 then
      nodes[#nodes + 1] = ui.label({
        text = format.percentText({ percent = primary.shown }),
        color = tint,
        maxLines = 1,
      })
    end
    if countdown ~= nil then
      nodes[#nodes + 1] = countdownNode(countdown, primary.percent >= 100 and "error" or "on_surface/0.8")
    end
    -- Pace is the reading against the clock, so it only means something when
    -- the window length and its reset stamp line up (see format.elapsedPercent).
    if showPace then
      local delta = format.paceDelta(primary.percent, primary.reset_at, windows.hours(primary.label))
      if delta ~= nil and delta ~= 0 then
        local ahead = delta > 0
        local color = ahead and "secondary" or "on_surface_variant"
        nodes[#nodes + 1] = ui.row({ gap = 1, align = "center" }, {
          ui.glyph({ name = ahead and "arrow-up" or "arrow-down", size = 10, color = color }),
          ui.label({ text = tostring(math.abs(delta)), fontSize = 10, color = color, maxLines = 1 }),
        })
      end
    end
  elseif opts.text ~= nil and tostring(opts.text) ~= "" then
    nodes[#nodes + 1] = ui.label({ text = tostring(opts.text), color = tint, maxLines = 1 })
  end

  if vertical then
    barWidget.render(ui.column({ gap = 2, align = "center" }, nodes))
  else
    barWidget.render(ui.row({ gap = 6, align = "center" }, nodes))
  end
  if type(opts.tooltip) == "table" then barWidget.setTooltip(opts.tooltip) end
end

return M
