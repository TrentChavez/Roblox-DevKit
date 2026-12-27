--!strict
-- SPDX-License-Identifier: MIT
local Logger = {}
export type Level = "debug" | "info" | "warn" | "error"
export type Entry = { time: number, level: Level, message: string }
export type State = { entries: {Entry}, capacity: number, index: number, clock: () -> number }
function Logger.new(capacity: number, clock: (() -> number)?): State
    assert(capacity >= 1 and capacity <= 10000 and capacity == math.floor(capacity))
    return {entries = {}, capacity = capacity, index = 1, clock = clock or os.clock}
end
function Logger.write(state: State, level: Level, message: string)
    state.entries[state.index] = {time = state.clock(), level = level, message = string.sub(message, 1, 512)}
    state.index = state.index % state.capacity + 1
end
function Logger.read(state: State): {Entry}
    local results: {Entry} = {}
    local start = if #state.entries == state.capacity then state.index else 1
    for i = 0, #state.entries - 1 do
        table.insert(results, table.clone(state.entries[(start + i - 1) % state.capacity + 1]))
    end
    return results
end
return Logger
