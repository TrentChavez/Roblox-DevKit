--!strict
-- SPDX-License-Identifier: MIT
local Cache = {}
export type Entry<T> = { value: T, expiry: number }
export type State<T> = { entries: {[string]: Entry<T>}, capacity: number, clock: () -> number }
function Cache.new<T>(capacity: number, clock: (() -> number)?): State<T>
    assert(capacity >= 1 and capacity < math.huge and capacity == math.floor(capacity))
    return {entries = {}, capacity = capacity, clock = clock or os.clock}
end
function Cache.get<T>(state: State<T>, key: string): T?
    local entry = state.entries[key]
    if not entry then return nil end
    if entry.expiry <= state.clock() then state.entries[key] = nil; return nil end
    return entry.value
end
function Cache.put<T>(state: State<T>, key: string, value: T, ttl: number): boolean
    if not (ttl > 0 and ttl < math.huge) then return false end
    local now = state.clock()
    local size = 0
    for k, entry in pairs(state.entries) do
        if entry.expiry <= now then state.entries[k] = nil else size += 1 end
    end
    if not state.entries[key] and size >= state.capacity then return false end
    state.entries[key] = {value = value, expiry = now + ttl}
    return true
end
return Cache
