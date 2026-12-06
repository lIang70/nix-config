--!nonstrict
-- One bar capsule. The poller publishes every provider; this module selects one
-- using the persisted `provider` setting and dispatches to its renderer.

local registry = require("../core/registry.luau")
local stateKeys = require("../core/state.luau")
local capsule = require("./capsule.luau")

local renderers = {
  deepseek = require("../providers/deepseek/bar.luau").render,
  ark = require("../providers/ark/bar.luau").render,
  bailian = require("../providers/bailian/bar.luau").render,
  kimi = require("../providers/kimi/bar.luau").render,
}

local selected = "deepseek"

local function providerId()
  local id = tostring(noctalia.getConfig("provider") or "deepseek")
  if registry.get(id) == nil then id = registry.first_enabled() end
  if id ~= nil and not registry.enabled(id) then
    local fallback = registry.first_enabled()
    if fallback ~= nil then id = fallback end
  end
  return id
end

local function snapshot()
  local all = noctalia.state.get(stateKeys.PROVIDERS)
  if type(all) ~= "table" then return nil end
  return all[selected]
end

local function baseTooltip(meta, status)
  return {
    { key = noctalia.tr("tooltip.provider"), value = meta.name },
    { key = noctalia.tr("tooltip.status"), value = status },
    { key = noctalia.tr("tooltip.action"), value = noctalia.tr("tooltip.click_to_open") },
  }
end

local function render()
  selected = providerId()
  local meta = registry.get(selected)
  if meta == nil then return end

  local state = snapshot()
  if type(state) ~= "table" then
    capsule.render({
      meta = meta,
      glyph = "refresh",
      status = "loading",
      text = "…",
      tint = "on_surface_variant",
      tooltip = baseTooltip(meta, noctalia.tr("status.loading")),
    })
    return
  end

  local renderer = renderers[selected]
  if renderer ~= nil then renderer(meta, state, baseTooltip) end
end

local M = {}

function M.render()
  render()
end

function M.selected()
  return selected
end

function M.start()
  noctalia.state.watch(stateKeys.PROVIDERS, function(value)
    if type(value) == "table" then render() end
  end)

  selected = providerId()
  render()
end

return M
