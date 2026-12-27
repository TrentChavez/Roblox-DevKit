--!strict
-- SPDX-License-Identifier: MIT
local RateLimiter = require("../../src/Shared/Core/RateLimiter")
local Schema = require("../../src/Shared/Core/Schema")
local Inventory = require("../../src/Shared/Core/Inventory")
local Quest = require("../../src/Shared/Core/Quest")
local Combat = require("../../src/Shared/Core/Combat")
local Stamina = require("../../src/Shared/Core/Stamina")
local StateMachine = require("../../src/Shared/Core/StateMachine")
local Pool = require("../../src/Shared/Core/Pool")
local Grid = require("../../src/Shared/Core/Grid")
local Metrics = require("../../src/Shared/Core/Metrics")
local Logger = require("../../src/Shared/Core/Logger")
local Cache = require("../../src/Shared/Core/Cache")
local Profile = require("../../src/Shared/Core/Profile")
local Config = require("../../src/Shared/Config")

local passed, failed = 0, 0
local function test(name: string, run: () -> ())
    local ok, err = pcall(run)
    if ok then passed += 1; print("PASS " .. name)
    else failed += 1; print("FAIL " .. name .. ": " .. tostring(err)) end
end
local function equal(actual: any, expected: any)
    assert(actual == expected, string.format("expected %s, got %s", tostring(expected), tostring(actual)))
end

test("rate limiter burst, refill, isolation", function()
    local time = 0
    local limiter = RateLimiter.new(2, 1, function() return time end)
    assert(limiter:allow("a")); assert(limiter:allow("a")); assert(not limiter:allow("a"))
    assert(limiter:allow("b")); time = 0.9; assert(not limiter:allow("a"))
    time = 1; assert(limiter:allow("a"))
end)
test("rate limiter rejects invalid costs and backwards clock", function()
    local time = 10
    local limiter = RateLimiter.new(1, 1, function() return time end)
    assert(not limiter:allow("a", 0)); assert(not limiter:allow("a", 2)); assert(not limiter:allow("a", 0 / 0))
    assert(limiter:allow("a")); time = 2; assert(not limiter:allow("a")); time = 10; assert(not limiter:allow("a"))
    limiter:clear("a"); assert(limiter:allow("a"))
end)
test("schema accepts valid scalars", function()
    assert(Schema.validate({id = {kind = "string", max = 5}, n = {kind = "number", integer = true}, b = {kind = "boolean"}}, {id = "safe", n = 1, b = false}))
end)
test("schema rejects missing, unexpected, non-string keys", function()
    local shape: Schema.Shape = {id = {kind = "string"}}
    assert(not Schema.validate(shape, {})); assert(not Schema.validate(shape, {id = "ok", admin = true}))
    assert(not Schema.validate(shape, {id = "ok", [1] = true})); assert(not Schema.validate(shape, "ok"))
end)
test("schema rejects nested tables, NaN, infinity, long strings and fractions", function()
    local shape: Schema.Shape = {n = {kind = "number", min = 1, max = 10, integer = true}}
    for _, bad in ipairs({0/0, math.huge, -math.huge, 1.5, 11, 0}) do assert(not Schema.validate(shape, {n = bad})) end
    assert(not Schema.validate(shape, {n = {}}))
    assert(not Schema.validate({id = {kind = "string", max = 4}}, {id = "12345"}))
end)
test("schema supports optionals and choices", function()
    local shape: Schema.Shape = {kind = {kind = "string", choices = {"light", "heavy"}, optional = true}}
    assert(Schema.validate(shape, {})); assert(Schema.validate(shape, {kind = "heavy"}))
    assert(not Schema.validate(shape, {kind = "special"}))
end)

local catalog: Inventory.Catalog = { blade = {stack = 1, slot = "weapon"}, coin = {stack = 10}, berry = {stack = 5} }
test("inventory add, cap, invalid items", function()
    local bag = Inventory.new()
    assert(Inventory.add(bag, catalog, "coin", 8)); assert(not Inventory.add(bag, catalog, "coin", 3))
    equal(bag.items.coin, 8); assert(not Inventory.add(bag, catalog, "coin", -1))
    assert(not Inventory.add(bag, catalog, "coin", 0.5)); assert(not Inventory.add(bag, catalog, "missing", 1))
end)
test("inventory equip and last-item removal", function()
    local bag = Inventory.new()
    assert(not Inventory.equip(bag, catalog, "blade")); assert(Inventory.add(bag, catalog, "blade", 1))
    assert(Inventory.equip(bag, catalog, "blade")); equal(bag.equipped.weapon, "blade")
    assert(Inventory.remove(bag, "blade", 1)); equal(bag.equipped.weapon, nil); equal(bag.items.blade, nil)
end)
test("inventory atomic successful trade", function()
    local a, b = Inventory.new(), Inventory.new()
    Inventory.add(a, catalog, "coin", 4); Inventory.add(b, catalog, "berry", 2)
    assert(Inventory.trade(a, b, catalog, {{id = "coin", amount = 2}}, {{id = "berry", amount = 1}}))
    equal(a.items.coin, 2); equal(a.items.berry, 1); equal(b.items.coin, 2); equal(b.items.berry, 1)
end)
test("trade rollback on over-cap or duplicate debit", function()
    local a, b = Inventory.new(), Inventory.new()
    Inventory.add(a, catalog, "coin", 4); Inventory.add(b, catalog, "coin", 10)
    assert(not Inventory.trade(a, b, catalog, {{id = "coin", amount = 1}}, {}))
    equal(a.items.coin, 4); equal(b.items.coin, 10)
    assert(not Inventory.trade(a, b, catalog, {{id = "coin", amount = 3}, {id = "coin", amount = 3}}, {}))
    equal(a.items.coin, 4); assert(not Inventory.trade(a, a, catalog, {}, {}))
end)
test("trade permits reciprocal full-stack exchange", function()
    local a, b = Inventory.new(), Inventory.new()
    Inventory.add(a, catalog, "coin", 10); Inventory.add(b, catalog, "coin", 10)
    assert(Inventory.trade(a, b, catalog, {{id = "coin", amount = 10}}, {{id = "coin", amount = 10}}))
    equal(a.items.coin, 10); equal(b.items.coin, 10)
end)

local questCatalog: Quest.Catalog = {test = {event = "hit", target = 3, reward = 7}}
test("quest progress cap and exact-once claim", function()
    local state: Quest.State = {}
    assert(Quest.start(state, questCatalog, "test")); assert(not Quest.start(state, questCatalog, "test"))
    equal(Quest.claim(state, questCatalog, "test"), nil)
    Quest.advance(state, questCatalog, "hit", 50); equal(state.test.count, 3)
    equal(Quest.claim(state, questCatalog, "test"), 7); equal(Quest.claim(state, questCatalog, "test"), nil)
end)
test("quest ignores wrong events and bad amounts", function()
    local state: Quest.State = {}
    Quest.start(state, questCatalog, "test")
    Quest.advance(state, questCatalog, "other", 3); Quest.advance(state, questCatalog, "hit", 0/0)
    Quest.advance(state, questCatalog, "hit", -1); equal(state.test.count, 0)
end)

test("combat cooldown, combo and reset", function()
    local state = Combat.new()
    local attack = {damage = 10, cooldown = 0.5, range = 6}
    local first = Combat.tryAttack(state, attack, 0); assert(first); equal(first.combo, 1)
    equal(Combat.tryAttack(state, attack, 0.49), nil)
    local second = Combat.tryAttack(state, attack, 0.5); assert(second); equal(second.combo, 2)
    local third = Combat.tryAttack(state, attack, 1); assert(third); equal(third.combo, 3); equal(third.damage, 13.5)
    local next = Combat.tryAttack(state, attack, 5); assert(next); equal(next.combo, 1)
end)
test("combat blocking and invalid attacks", function()
    local state = Combat.new()
    state.blocking = true; equal(Combat.tryAttack(state, Config.attacks.light, 0), nil)
    state.blocking = false; equal(Combat.tryAttack(state, {damage = 0/0, cooldown = 1, range = 4}, 0), nil)
    equal(Combat.damage(100, true, 0.75), 25); equal(Combat.damage(100, true, 10), 0)
    equal(Combat.damage(math.huge, false, 0), 0); equal(Combat.damage(100, false, 1), 100)
end)
test("stamina prevents overdraw and bounds regen", function()
    local state = Stamina.new(20)
    assert(Stamina.spend(state, 15)); equal(state.value, 5); assert(not Stamina.spend(state, 6))
    assert(not Stamina.spend(state, -1)); equal(Stamina.tick(state, 2, 12), 20)
    equal(Stamina.tick(state, 10, -10), 0); equal(Stamina.tick(state, 0/0, 1), 0)
end)
test("state machine rejects illegal state", function()
    local state = StateMachine.new("idle", {idle = {"chase"}, chase = {"idle", "dead"}, dead = {}})
    assert(not StateMachine.transition(state, "dead")); assert(StateMachine.transition(state, "chase"))
    assert(StateMachine.transition(state, "dead")); assert(not StateMachine.transition(state, "idle"))
end)
test("pool cap, reuse, double release and dispose", function()
    local count, disposed, reset = 0, 0, 0
    local pool = Pool.new(2, function() count += 1; return count end,
        function(_) reset += 1 end, function(_) disposed += 1 end)
    local first = pool:acquire(); local second = pool:acquire()
    assert(first and second); equal(pool:acquire(), nil); assert(pool:release(first))
    assert(not pool:release(first)); equal(pool:acquire(), first); equal(count, 2)
    pool:destroy(); pool:destroy(); equal(disposed, 2); equal(reset, 1); equal(pool:acquire(), nil)
end)
test("cache expiry and capacity", function()
    local time = 0
    local state: Cache.State<number> = Cache.new<<number>>(1, function() return time end)
    assert(Cache.put(state, "a", 3, 2)); equal(Cache.get(state, "a"), 3)
    assert(not Cache.put(state, "b", 5, 5)); assert(not Cache.put(state, "a", 4, 0))
    time = 2; equal(Cache.get(state, "a"), nil); assert(Cache.put(state, "b", 5, 3))
end)
test("logger ring preserves chronological order", function()
    local state = Logger.new(2)
    Logger.write(state, "info", "a"); Logger.write(state, "warn", "b"); Logger.write(state, "error", "c")
    local entries = Logger.read(state); equal(#entries, 2); equal(entries[1].message, "b"); equal(entries[2].level, "error")
    entries[1].message = "edited"; equal(Logger.read(state)[1].message, "b")
end)
test("metrics aggregates finite values", function()
    local state: Metrics.State = {}
    Metrics.record(state, "x", 1); Metrics.record(state, "x", 5); Metrics.record(state, "x", math.huge)
    equal(Metrics.mean(state, "x"), 3); equal(state.x.count, 2); equal(state.x.min, 1); equal(state.x.max, 5); equal(Metrics.mean(state, "missing"), nil)
end)
local function verifyMaze(width: number, height: number, seed: number)
    local maze = Grid.generate(width, height, seed)
    local seen: {[number]: boolean} = {[1] = true}
    local queue = {1}
    local directions = {N = {0, -1, "S"}, E = {1, 0, "W"}, S = {0, 1, "N"}, W = {-1, 0, "E"}}
    local head, edges = 1, 0
    while head <= #queue do
        local i = queue[head]; head += 1
        local cell = maze.cells[i]
        for side in pairs(cell.passages) do
            local d = directions[side]
            assert(d)
            local nx, ny = cell.x + (d[1] :: number), cell.y + (d[2] :: number)
            assert(nx >= 1 and nx <= width and ny >= 1 and ny <= height)
            local ni = (ny - 1) * width + nx
            assert(maze.cells[ni].passages[d[3] :: string])
            edges += 1
            if not seen[ni] then seen[ni] = true; table.insert(queue, ni) end
        end
    end
    equal(#maze.cells, width * height); equal(#queue, width * height); equal(edges, 2 * (width * height - 1))
end
test("maze 1x1, thin and rectangular connectivity", function()
    verifyMaze(1, 1, 0); verifyMaze(1, 20, -5); verifyMaze(8, 5, 123)
end)
test("maze many seeds: reciprocal passages and no cycles", function()
    for seed = 1, 50 do verifyMaze(12, 9, seed) end
end)
test("maze deterministic output for same seed", function()
    local a, b = Grid.generate(7, 7, 42), Grid.generate(7, 7, 42)
    for i, cell in ipairs(a.cells) do
        for _, dir in ipairs({"N", "E", "S", "W"}) do equal(cell.passages[dir], b.cells[i].passages[dir]) end
    end
end)
test("maze invalid dimensions rejected", function() assert(not pcall(Grid.generate, 0, 2, 1)); assert(not pcall(Grid.generate, 100, 2, 1)) end)

test("profile normalization whitelists and caps data", function()
    local data = Profile.normalize({coins = math.huge, inventory = {items = {trainingBlade = 10, fake = 555, token = -1}, equipped = {weapon = "fake"}}, quests = {training = {count = 500, claimed = true}}}, Config.inventory, Config.quests)
    equal(data.coins, 0); equal(data.inventory.items.trainingBlade, 1); equal(data.inventory.items.fake, nil)
    equal(data.inventory.equipped.weapon, nil); equal(data.quests.training.count, 5); assert(data.quests.training.claimed)
end)
test("profile rejects invalid claim and defaults old values", function()
    local data = Profile.normalize({coins = 4.7, inventory = {items = {trainingBlade = 1}, equipped = {weapon = "trainingBlade"}}, quests = {training = {count = 4, claimed = true}}}, Config.inventory, Config.quests)
    equal(data.coins, 4); equal(data.inventory.equipped.weapon, "trainingBlade"); assert(not data.quests.training.claimed)
    equal(Profile.normalize(false, Config.inventory, Config.quests).version, 1)
end)
test("profile lease lock and expired ownership", function()
    local a = Profile.acquire(nil, "A", 10, 20, Config.inventory, Config.quests); assert(a)
    equal(Profile.acquire(a, "B", 15, 20, Config.inventory, Config.quests), nil)
    local b = Profile.acquire(a, "B", 30, 20, Config.inventory, Config.quests); assert(b)
    equal(b.owner, "B"); equal(Profile.save(b, "A", 32, 20, a.data, false), nil)
    equal(Profile.save(b, "B", 51, 20, b.data, false), nil)
end)
test("profile renew, release, re-acquire preserved data", function()
    local a = Profile.acquire(nil, "A", 0, 20, Config.inventory, Config.quests); assert(a)
    a.data.coins = 42
    local renewed = Profile.save(a, "A", 15, 20, a.data, false); assert(renewed); equal(renewed.leaseUntil, 35)
    local released = Profile.save(renewed, "A", 20, 20, a.data, true); assert(released); equal(released.owner, "")
    local b = Profile.acquire(released, "B", 21, 20, Config.inventory, Config.quests); assert(b); equal(b.data.coins, 42)
end)
test("future profile version cannot be overwritten", function()
    equal(Profile.acquire({data = {version = 99}}, "A", 0, 20, Config.inventory, Config.quests), nil)
end)
print(string.format("%d passed, %d failed", passed, failed))
assert(failed == 0, "unit tests failed")
