--!strict
-- SPDX-License-Identifier: MIT
local Profile = {}
export type ItemState = { items: {[string]: number}, equipped: {[string]: string} }
export type QuestState = {[string]: {count: number, claimed: boolean}}
export type Data = { version: number, coins: number, inventory: ItemState, quests: QuestState }
export type ItemCatalog = {[string]: {stack: number, slot: string?}}
export type QuestCatalog = {[string]: {event: string, target: number, reward: number}}
export type Envelope = { data: Data, owner: string, leaseUntil: number }
local function boundedInteger(value: any, maximum: number): number
    if type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then return 0 end
    return math.clamp(math.floor(value), 0, maximum)
end

function Profile.new(): Data
    return {version = 1, coins = 0, inventory = {items = {}, equipped = {}}, quests = {}}
end

-- Reconstruct a whitelist rather than trusting serialized fields.
function Profile.normalize(raw: any, items: ItemCatalog, quests: QuestCatalog): Data
    local result = Profile.new()
    if type(raw) ~= "table" then return result end
    result.coins = boundedInteger(raw.coins, 1000000000)
    if type(raw.inventory) == "table" then
        local storedItems = raw.inventory.items
        if type(storedItems) == "table" then
            for id, def in pairs(items) do
                local count = boundedInteger(storedItems[id], def.stack)
                if count > 0 then result.inventory.items[id] = count end
            end
        end
        local equipped = raw.inventory.equipped
        if type(equipped) == "table" then
            for id, def in pairs(items) do
                if def.slot and equipped[def.slot] == id and result.inventory.items[id] then
                    result.inventory.equipped[def.slot] = id
                end
            end
        end
    end
    if type(raw.quests) == "table" then
        for id, def in pairs(quests) do
            local previous = raw.quests[id]
            if type(previous) == "table" then
                local count = boundedInteger(previous.count, def.target)
                result.quests[id] = {count = count, claimed = previous.claimed == true and count == def.target}
            end
        end
    end
    return result
end

-- Pure UpdateAsync transforms: nil means cancel, never overwrite an active foreign lease.
function Profile.acquire(raw: any, owner: string, now: number, leaseSeconds: number, items: ItemCatalog, quests: QuestCatalog): Envelope?
    if type(raw) == "table" then
        if type(raw.data) == "table" and type(raw.data.version) == "number" and raw.data.version > 1 then return nil end
        if type(raw.owner) == "string" and raw.owner ~= "" and raw.owner ~= owner
            and type(raw.leaseUntil) == "number" and raw.leaseUntil > now then return nil end
    end
    local previous = if type(raw) == "table" then raw.data else nil
    return {data = Profile.normalize(previous, items, quests), owner = owner, leaseUntil = now + leaseSeconds}
end

function Profile.save(raw: any, owner: string, now: number, leaseSeconds: number, data: Data, release: boolean): Envelope?
    if type(raw) ~= "table" or raw.owner ~= owner or type(raw.leaseUntil) ~= "number" or raw.leaseUntil <= now then return nil end
    return {data = data, owner = if release then "" else owner, leaseUntil = if release then 0 else now + leaseSeconds}
end
return Profile
