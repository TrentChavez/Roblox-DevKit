--!strict
-- SPDX-License-Identifier: MIT
-- Treat public configuration as informational; the server always uses its own copy.
local inventory: {[string]: {stack: number, slot: string?}} = { trainingBlade = {stack = 1, slot = "weapon"}, token = {stack = 99} }
local quests: {[string]: {event: string, target: number, reward: number}} = { training = {event = "trainingHit", target = 5, reward = 25} }
local Config = {
    version = "0.1.0",
    inventory = inventory,
    quests = quests,
    attacks = { light = {damage = 12, cooldown = 0.44, range = 8}, heavy = {damage = 24, cooldown = 1.15, range = 7} },
    movement = { walk = 16, sprint = 24, dash = 48, slide = 30, maxStamina = 100, sprintDrain = 14, regen = 18,
        dashCost = 24, slideCost = 18, dashTime = 0.18, slideTime = 0.55 },
}
return Config
