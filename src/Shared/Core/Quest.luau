--!strict
-- SPDX-License-Identifier: MIT
local Quest = {}
export type Definition = { event: string, target: number, reward: number }
export type Catalog = {[string]: Definition}
export type Progress = { count: number, claimed: boolean }
export type State = {[string]: Progress}

function Quest.start(state: State, catalog: Catalog, id: string): boolean
    local def = catalog[id]
    if not def or state[id] or def.target <= 0 or def.target >= math.huge then return false end
    state[id] = {count = 0, claimed = false}
    return true
end

function Quest.advance(state: State, catalog: Catalog, event: string, amount: number)
    if amount <= 0 or amount >= math.huge or amount ~= math.floor(amount) then return end
    for id, progress in pairs(state) do
        local def = catalog[id]
        if def and def.event == event and not progress.claimed then
            progress.count = math.min(def.target, progress.count + amount)
        end
    end
end

function Quest.claim(state: State, catalog: Catalog, id: string): number?
    local def, progress = catalog[id], state[id]
    if not def or not progress or progress.claimed or progress.count < def.target then return nil end
    if not (def.reward >= 0 and def.reward < math.huge and def.reward == math.floor(def.reward)) then return nil end
    progress.claimed = true
    return def.reward
end

return Quest
