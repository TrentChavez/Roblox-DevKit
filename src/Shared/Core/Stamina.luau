--!strict
-- SPDX-License-Identifier: MIT
local Stamina = {}
export type State = { value: number, max: number }
function Stamina.new(maximum: number): State
    assert(maximum > 0 and maximum < math.huge)
    return {value = maximum, max = maximum}
end
function Stamina.spend(state: State, cost: number): boolean
    if not (cost >= 0 and cost <= state.value) then return false end
    state.value -= cost
    return true
end
function Stamina.tick(state: State, delta: number, rate: number): number
    if delta >= 0 and delta < math.huge and math.abs(rate) < math.huge then
        state.value = math.clamp(state.value + delta * rate, 0, state.max)
    end
    return state.value
end
return Stamina
