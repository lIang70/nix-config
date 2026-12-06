--!nonstrict
-- Provider registry shared by the poller, the bar capsule and the panel.
--
-- Adding a provider means adding one entry here plus its fetch function in
-- service.luau. The UI reads `order` and never hard-codes a provider list.

local M = {}

M.order = { "deepseek", "ark", "bailian" }

M.providers = {
  deepseek = {
    id = "deepseek",
    name = "DeepSeek",
    short_name = "DeepSeek",
    glyph = "wallet",
    kind = "http",
    enable_key = "enable_deepseek",
  },
  ark = {
    id = "ark",
    name = "Volcengine Ark",
    short_name = "Ark",
    glyph = "brain",
    kind = "cli",
    enable_key = "enable_ark",
  },
  bailian = {
    id = "bailian",
    name = "Bailian Token Plan",
    short_name = "Bailian",
    glyph = "cloud",
    kind = "cli",
    enable_key = "enable_bailian",
  },
}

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
