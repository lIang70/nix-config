--!nonstrict
-- Provider snapshots and state publication. Only the poller writes here.

local registry = require("./registry.luau")
local state = require("./state.luau")
local format = require("./format.luau")

-- Length cap for a published string; the providers clip CLI output to 300 bytes,
-- this only catches anything that slips past them.
local MAX_TEXT_BYTES = 512

local snapshots = {}

for _, id in ipairs(registry.order) do
  local module = registry.modules[id]
  local snapshot = {
    id = id,
    status = "loading",
    enabled = registry.enabled(id),
    configured = false,
    updated_at = nil,
    error = nil,
  }
  if type(module.newState) == "function" then
    for key, value in pairs(module.newState()) do snapshot[key] = value end
  end
  snapshots[id] = snapshot
end

-- The host encodes this table to JSON when it publishes, and a single invalid
-- byte anywhere in it fails the whole encode (one provider's stderr text then
-- breaks every provider). Every string is therefore normalised here, not just
-- at the call sites that build it.
local function sanitize(value)
  local kind = type(value)
  if kind == "string" then return format.clipUtf8(value, MAX_TEXT_BYTES) end
  if kind ~= "table" then return value end

  local out = {}
  for key, item in pairs(value) do out[sanitize(key)] = sanitize(item) end
  return out
end

local function publish()
  local out = {}
  for _, id in ipairs(registry.order) do
    local source = snapshots[id]
    local item = {}
    for key, value in pairs(source) do item[key] = value end
    out[id] = item
  end

  noctalia.state.set(state.PROVIDERS, sanitize(out))
  noctalia.state.set(state.ORDER, registry.order)
end

local M = {}

function M.get(id)
  return snapshots[id]
end

function M.set(id, patch)
  local target = snapshots[id]
  if target == nil then return end
  for key, value in pairs(patch) do target[key] = value end
  -- A table cannot carry an explicit nil, so clear the old error on a status
  -- update unless the caller supplied a new one.
  if patch.status ~= nil and patch.error == nil then target.error = nil end
  publish()
end

function M.publish()
  publish()
end

return M
