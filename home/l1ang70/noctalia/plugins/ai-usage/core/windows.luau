--!nonstrict
-- Window selection for the bar capsule.

local M = {}

function M.bestArkPeriod(state, wanted)
  local bestItem, bestPeriod, bestPercent = nil, nil, -1
  for _, item in ipairs(type(state.items) == "table" and state.items or {}) do
    if item.subscribed ~= false then
      for _, period in ipairs(type(item.periods) == "table" and item.periods or {}) do
        local matches = wanted == nil or tostring(period.label) == wanted
        if matches and period.percent ~= nil and period.percent > bestPercent then
          bestPercent = period.percent
          bestItem, bestPeriod = item, period
        end
      end
    end
  end
  return bestItem, bestPeriod
end

function M.bestWindow(state, wanted)
  local best, bestPercent = nil, -1
  for _, period in ipairs(type(state.windows) == "table" and state.windows or {}) do
    local matches = wanted == nil or tostring(period.label) == wanted
    local percent = tonumber(period.percent)
    if matches and percent ~= nil and percent > bestPercent then
      bestPercent = percent
      best = period
    end
  end
  return best
end

return M
