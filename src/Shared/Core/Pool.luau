--!strict
-- SPDX-License-Identifier: MIT
local Pool = {}
Pool.__index = Pool
export type Pool<T> = {
    free: {T}, used: {[T]: boolean}, count: number, maximum: number,
    create: () -> T, reset: (T) -> (), dispose: (T) -> (),
    acquire: (Pool<T>) -> T?, release: (Pool<T>, T) -> boolean, destroy: (Pool<T>) -> (),
    destroyed: boolean,
}
function Pool.new<T>(maximum: number, create: () -> T, reset: (T) -> (), dispose: (T) -> ()): Pool<T>
    assert(maximum >= 1 and maximum < math.huge and maximum == math.floor(maximum))
    return (setmetatable({
        free = {}, used = {}, count = 0, maximum = maximum, create = create, reset = reset, dispose = dispose,
        destroyed = false,
    }, Pool) :: any) :: Pool<T>
end
function Pool.acquire<T>(self: Pool<T>): T?
    if self.destroyed then return nil end
    local value = table.remove(self.free)
    if value == nil then
        if self.count >= self.maximum then return nil end
        value = self.create()
        self.count += 1
    end
    self.used[value] = true
    return value
end
function Pool.release<T>(self: Pool<T>, value: T): boolean
    if not self.used[value] then return false end
    self.used[value] = nil
    self.reset(value)
    table.insert(self.free, value)
    return true
end
function Pool.destroy<T>(self: Pool<T>)
    if self.destroyed then return end
    self.destroyed = true
    for _, value in ipairs(self.free) do self.dispose(value) end
    for value in pairs(self.used) do self.dispose(value) end
    table.clear(self.free)
    table.clear(self.used)
    self.count = 0
end
return Pool
