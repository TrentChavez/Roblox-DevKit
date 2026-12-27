--!strict
-- SPDX-License-Identifier: MIT
local Metrics = {}
export type Stats = { count: number, sum: number, min: number, max: number }
export type State = {[string]: Stats}
function Metrics.record(state: State, name: string, value: number)
    if not (value == value and math.abs(value) < math.huge) then return end
    local stats = state[name]
    if stats then
        stats.count += 1
        stats.sum += value
        stats.min = math.min(stats.min, value)
        stats.max = math.max(stats.max, value)
    else
        state[name] = {count = 1, sum = value, min = value, max = value}
    end
end
function Metrics.mean(state: State, name: string): number?
    local stats = state[name]
    if not stats then return nil end
    return stats.sum / stats.count
end
return Metrics
