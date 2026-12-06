--!nonstrict
-- Provider-aware panel. Visible tabs switch the selected provider; each
-- provider has one detail card. The panel never merges providers into a single
-- list, and disabled providers are not shown as tabs.

local registry = require("../core/registry.luau")
local stateKeys = require("../core/state.luau")
local common = require("./common.luau")

local cards = {
  deepseek = require("../providers/deepseek/panel.luau"),
  ark = require("../providers/ark/panel.luau"),
  bailian = require("../providers/bailian/panel.luau"),
  kimi = require("../providers/kimi/panel.luau"),
}

local providers = {}
local selected = nil
local render

local function load()
  local all = noctalia.state.get(stateKeys.PROVIDERS)
  if type(all) == "table" then providers = all end
end

local function stateFor(id)
  local value = providers[id]
  if type(value) == "table" then return value end
  return { id = id, status = "loading", enabled = true, configured = false }
end

local function providerTab(id, meta)
  local state = stateFor(id)
  local active = id == selected
  local color = active and "primary" or "on_surface"
  local alert = state.status == "error" or state.status == "auth_required"
    or state.status == "not_installed" or state.status == "unconfigured"

  local children = {
    ui.glyph({ name = meta.glyph, size = 15, color = color }),
    ui.label({
      text = meta.short_name or meta.name,
      fontSize = 11,
      fontWeight = active and "bold" or "medium",
      color = color,
      maxLines = 1,
    }),
  }
  if alert then
    children[#children + 1] = ui.glyph({ name = "alert-circle", size = 11, color = "error" })
  end

  return ui.row({
    key = "tab-" .. id,
    gap = 6,
    align = "center",
    justify = "center",
    paddingH = 10,
    minHeight = 30,
    paddingV = 4,
    radius = 8,
    flexGrow = 1,
    fill = active and "primary/0.14" or "surface_container/0.22",
    border = active and "primary/0.45" or "outline_variant/0.10",
    borderWidth = 1,
    onClick = function()
      selected = id
      render()
    end,
  }, children)
end

local function visibleProviders()
  local ids = {}
  for _, id in ipairs(registry.order) do
    if registry.get(id) ~= nil and registry.enabled(id) then ids[#ids + 1] = id end
  end
  return ids
end

local function firstVisible()
  return visibleProviders()[1]
end

local function selectProvider(context)
  if type(context) == "string" and registry.get(context) ~= nil and registry.enabled(context) then
    selected = context
    return
  end
  if selected == nil or registry.get(selected) == nil or not registry.enabled(selected) then
    selected = firstVisible()
  end
end

local function tabs()
  local children = {}
  for _, id in ipairs(visibleProviders()) do
    local meta = registry.get(id)
    if meta ~= nil then children[#children + 1] = providerTab(id, meta) end
  end
  return ui.row({ gap = 6, align = "center" }, children)
end

render = function()
  selectProvider(nil)
  local meta = selected ~= nil and registry.get(selected) or nil
  if meta == nil then
    panel.render(ui.column({ flexGrow = 1, gap = 10, padding = 12 }, {
      common.header(),
      tabs(),
      ui.separator({}),
      ui.column({ gap = 8, padding = 14 }, {
        ui.label({ text = noctalia.tr("panel.no_providers"), fontSize = 13, fontWeight = "bold", color = "error" }),
        ui.label({ text = noctalia.tr("panel.no_providers_hint"), fontSize = 10, color = "on_surface_variant", maxLines = 3 }),
        common.settingsButton(),
      }),
    }))
    return
  end

  local cardModule = cards[selected]
  local card = cardModule ~= nil and cardModule.render(meta, stateFor(selected)) or nil
  local content = {
    common.header(),
    tabs(),
    ui.separator({}),
  }
  if card ~= nil then
    content[#content + 1] = ui.scroll({ flexGrow = 1, gap = 10 }, { card })
  end

  panel.render(ui.column({ flexGrow = 1, gap = 10, padding = 12 }, content))
end

local M = {}

function M.closePanel()
  panel.close()
end

function M.openSettings()
  noctalia.openSettings()
end

function M.refresh()
  noctalia.state.set(stateKeys.REFRESH_FLAG, true)
end

function M.onOpen(context)
  load()
  selectProvider(context)
  render()
end

function M.start()
  noctalia.state.watch(stateKeys.PROVIDERS, function(value)
    if type(value) == "table" then
      providers = value
      if selected ~= nil then render() end
    end
  end)

  load()
  local configured = tostring(noctalia.getConfig("provider") or "")
  selected = registry.get(configured) ~= nil and registry.enabled(configured) and configured or firstVisible()
end

return M
