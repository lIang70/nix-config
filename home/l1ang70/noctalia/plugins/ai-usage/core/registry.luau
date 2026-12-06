--!nonstrict
-- Provider registry shared by the poller, the bar capsule and the panel.
--
-- The module list is explicit and its order defines the UI tab order. Provider
-- modules supply their own metadata; the UI never hard-codes a provider list.

local modules = {
  require("../providers/deepseek/provider.luau"),
  require("../providers/ark/provider.luau"),
  require("../providers/bailian/provider.luau"),
  require("../providers/kimi/provider.luau"),
}

local M = {
  order = {},
  providers = {},
  modules = {},
}

for _, module in ipairs(modules) do
  local meta = module.meta
  M.order[#M.order + 1] = meta.id
  M.providers[meta.id] = meta
  M.modules[meta.id] = module
end

function M.get(id)
  return M.providers[id]
end

function M.enabled(id)
  local meta = M.providers[id]
  if meta == nil then return false end
  return noctalia.getConfig(meta.enable_key) ~= false
end

function M.first_enabled()
  for _, id in ipairs(M.order) do
    if M.enabled(id) then return id end
  end
  return M.order[1]
end

return M
