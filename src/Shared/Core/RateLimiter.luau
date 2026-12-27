--!strict
-- SPDX-License-Identifier: MIT
local RateLimiter = {}
RateLimiter.__index = RateLimiter
type Bucket = { tokens: number, time: number }
export type Limiter = typeof(setmetatable({} :: {
    capacity: number, refill: number, clock: () -> number, buckets: {[string]: Bucket},
}, RateLimiter))

function RateLimiter.new(capacity: number, refill: number, clock: (() -> number)?): Limiter
    assert(capacity > 0 and capacity < math.huge and refill >= 0 and refill < math.huge, "invalid limit")
    return setmetatable({ capacity = capacity, refill = refill, clock = clock or os.clock, buckets = {} }, RateLimiter)
end

function RateLimiter.allow(self: Limiter, key: string, cost: number?): boolean
    local spend = cost or 1
    if not (spend > 0 and spend <= self.capacity) then return false end
    local now = self.clock()
    local bucket = self.buckets[key]
    if not bucket then
        bucket = {tokens = self.capacity, time = now}
        self.buckets[key] = bucket
    end
    local elapsed = math.max(0, now - bucket.time)
    bucket.tokens = math.min(self.capacity, bucket.tokens + elapsed * self.refill)
    bucket.time = math.max(bucket.time, now)
    if bucket.tokens < spend then return false end
    bucket.tokens -= spend
    return true
end

function RateLimiter.clear(self: Limiter, key: string)
    self.buckets[key] = nil
end

return RateLimiter
