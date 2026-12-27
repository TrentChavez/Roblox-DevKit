--!strict
-- SPDX-License-Identifier: MIT
local Shared = game:GetService("ReplicatedStorage").DevKit
local Inventory = require(Shared.Core.Inventory)
local Quest = require(Shared.Core.Quest)
local Config = require(Shared.Config)
local ProfileStore = require(script.Parent.ProfileStore)
local Network = require(script.Parent.Network)
local Progression = {}
Progression.__index = Progression
export type Service = typeof(setmetatable({} :: {store: ProfileStore.Store, network: Network.Network}, Progression))
function Progression.new(store: ProfileStore.Store, network: Network.Network): Service
    local self: Service = setmetatable({store = store, network = network}, Progression)
    network:register("snapshot", {}, 3, 1, function(player) self:publish(player) end)
    network:register("equip", {id = {kind = "string", max = 40}}, 5, 2, function(player, payload)
        local data = store:get(player)
        if data and Inventory.equip(data.inventory, Config.inventory, payload.id) then self:publish(player) end
    end)
    network:register("claim", {id = {kind = "string", max = 40}}, 3, 1, function(player, payload)
        local data = store:get(player)
        if not data then return end
        local def = Config.quests[payload.id]
        if not def or data.coins + def.reward > 1000000000 then return end
        local reward = Quest.claim(data.quests, Config.quests, payload.id)
        if reward then
            data.coins += reward
            self:publish(player)
        end
    end)
    return self
end
function Progression.initialize(self: Service, player: Player)
    local data = self.store:get(player)
    if not data then return end
    if not data.quests.training then
        Inventory.add(data.inventory, Config.inventory, "trainingBlade", 1)
        Inventory.equip(data.inventory, Config.inventory, "trainingBlade")
        Quest.start(data.quests, Config.quests, "training")
    end
    self:publish(player)
end
function Progression.hit(self: Service, player: Player)
    local data = self.store:get(player)
    if not data then return end
    Quest.advance(data.quests, Config.quests, "trainingHit", 1)
    self:publish(player)
end
function Progression.publish(self: Service, player: Player)
    local data = self.store:get(player)
    if data then self.network:send(player, "profile", data) end
end
return Progression
