--!nonstrict
-- Poll lifecycle: refresh all providers, schedule the next run, and react to
-- config changes, IPC and the panel's refresh flag.

local registry = require("./registry.luau")
local state = require("./state.luau")
local store = require("./store.luau")

local function refreshAll()
  for _, id in ipairs(registry.order) do
    local module = registry.modules[id]
    if type(module.refresh) == "function" then module.refresh(store) end
  end
end

local function schedule()
  local minutes = tonumber(noctalia.getConfig("refresh_minutes")) or 5
  minutes = math.max(1, math.min(120, minutes))
  noctalia.setUpdateInterval(math.floor(minutes * 60 * 1000))
end

local M = {}

function M.update()
  schedule()
  refreshAll()
end

function M.onConfigChanged()
  refreshAll()
end

function M.onIpc(event)
  if event == "refresh" then refreshAll() end
end

function M.start()
  noctalia.state.watch(state.REFRESH_FLAG, function(value)
    if value then
      noctalia.state.set(state.REFRESH_FLAG, false)
      refreshAll()
    end
  end)

  store.publish()
  schedule()
  refreshAll()
end

return M
