--!nonstrict
-- Window selection for the bar capsule and the panel. Ranking lives here so the
-- `worst` setting and the capsule's shortest-first stacking agree on order.

local M = {}

-- Labels the CLIs emit, mapped to hours so a plan with custom windows still
-- sorts sensibly. `5h`/`session` are the same rolling window.
local NAMED_HOURS = {
  ["5h"] = 5,
  session = 5,
  daily = 24,
  weekly = 24 * 7,
  monthly = 24 * 30,
}

local function windowHours(label)
  local text = string.lower(tostring(label or ""))
  local named = NAMED_HOURS[text]
  if named ~= nil then return named end
  local count, unit = string.match(text, "^(%d+)(%a+)$")
  count = tonumber(count)
  if count == nil or count <= 0 then return nil end
  if unit == "h" then return count end
  if unit == "d" then return count * 24 end
  if unit == "w" then return count * 24 * 7 end
  if unit == "mo" then return count * 24 * 30 end
  -- Bare "m" is ambiguous: Bailian's custom plan windows are months while Kimi
  -- uses it for sub-hour windows. Unknown units sort last instead of guessing.
  return nil
end

-- Public: the capsule and the panel turn a window label into a length so the
-- pace helpers can compare usage against elapsed time.
M.hours = windowHours

-- Rows keep their source index so equal or unknown windows stay in provider
-- order instead of shuffling between refreshes.
local function sortRanked(rows)
  table.sort(rows, function(left, right)
    local leftHours = left.hours or math.huge
    local rightHours = right.hours or math.huge
    if leftHours ~= rightHours then return leftHours < rightHours end
    return left.index < right.index
  end)

  local result = {}
  for _, row in ipairs(rows) do result[#result + 1] = row.value end
  return result
end

local function matches(period, wanted)
  return wanted == nil or tostring(period.label) == wanted
end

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

-- Every window with a percentage, shortest first. `wanted` pins one label;
-- when that label is absent the full ranking is returned, matching the old
-- fallback from a stale `*_window` setting to the busiest window.
function M.ranked(state, wanted)
  local rows = {}
  for index, period in ipairs(type(state.windows) == "table" and state.windows or {}) do
    if type(period) == "table" and tonumber(period.percent) ~= nil and matches(period, wanted) then
      rows[#rows + 1] = { value = period, hours = windowHours(period.label), index = index }
    end
  end
  if #rows == 0 and wanted ~= nil then return M.ranked(state, nil) end
  return sortRanked(rows)
end

-- Ark nests windows under items, so the capsule needs the pair to name the
-- product in the value line. Ordering is the same label ranking.
function M.rankedArk(state, wanted)
  local rows = {}
  local index = 0
  for _, item in ipairs(type(state.items) == "table" and state.items or {}) do
    if item.subscribed ~= false then
      for _, period in ipairs(type(item.periods) == "table" and item.periods or {}) do
        index = index + 1
        if type(period) == "table" and tonumber(period.percent) ~= nil and matches(period, wanted) then
          rows[#rows + 1] = {
            value = { item = item, period = period },
            hours = windowHours(period.label),
            index = index,
          }
        end
      end
    end
  end
  if #rows == 0 and wanted ~= nil then return M.rankedArk(state, nil) end
  return sortRanked(rows)
end

return M
