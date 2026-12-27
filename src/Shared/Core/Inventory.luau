--!strict
-- SPDX-License-Identifier: MIT
local Inventory = {}
export type Item = { stack: number, slot: string? }
export type Catalog = {[string]: Item}
export type State = { items: {[string]: number}, equipped: {[string]: string} }
export type Offer = { id: string, amount: number }

local function positiveInt(n: number): boolean
    return n > 0 and n < math.huge and n == math.floor(n)
end

function Inventory.new(): State
    return {items = {}, equipped = {}}
end

function Inventory.copy(state: State): State
    return {items = table.clone(state.items), equipped = table.clone(state.equipped)}
end

function Inventory.add(state: State, catalog: Catalog, id: string, amount: number): boolean
    local def = catalog[id]
    if not def or not positiveInt(amount) or not positiveInt(def.stack) then return false end
    local nextCount = (state.items[id] or 0) + amount
    if nextCount > def.stack then return false end
    state.items[id] = nextCount
    return true
end

function Inventory.remove(state: State, id: string, amount: number): boolean
    if not positiveInt(amount) then return false end
    local count = state.items[id] or 0
    if amount > count then return false end
    if count == amount then
        state.items[id] = nil
        for slot, item in pairs(state.equipped) do
            if item == id then state.equipped[slot] = nil end
        end
    else
        state.items[id] = count - amount
    end
    return true
end

function Inventory.equip(state: State, catalog: Catalog, id: string): boolean
    local def = catalog[id]
    if not def or not def.slot or (state.items[id] or 0) < 1 then return false end
    state.equipped[def.slot] = id
    return true
end

-- Both inventories commit together in memory. Call only after a trusted trade coordinator
-- independently verifies consent, identity and ownership; this is not a persistent trade protocol.
function Inventory.trade(a: State, b: State, catalog: Catalog, fromA: {Offer}, fromB: {Offer}): boolean
    if a == b or a.items == b.items or a.equipped == b.equipped or #fromA > 32 or #fromB > 32 then return false end
    local aa, bb = Inventory.copy(a), Inventory.copy(b)
    for _, offer in ipairs(fromA) do
        if not Inventory.remove(aa, offer.id, offer.amount) then return false end
    end
    for _, offer in ipairs(fromB) do
        if not Inventory.remove(bb, offer.id, offer.amount) then return false end
    end
    for _, offer in ipairs(fromA) do
        if not Inventory.add(bb, catalog, offer.id, offer.amount) then return false end
    end
    for _, offer in ipairs(fromB) do
        if not Inventory.add(aa, catalog, offer.id, offer.amount) then return false end
    end
    a.items, a.equipped = aa.items, aa.equipped
    b.items, b.equipped = bb.items, bb.equipped
    return true
end

return Inventory
