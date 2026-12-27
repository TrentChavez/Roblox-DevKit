--!strict
-- SPDX-License-Identifier: MIT
local Players = game:GetService("Players")
local Network = require(script.Services.Network)
local ProfileStore = require(script.Services.ProfileStore)
local Movement = require(script.Services.Movement)
local Combat = require(script.Services.CombatService)
local Progression = require(script.Services.Progression)
local World = require(script.Services.World)
local Diagnostics = require(script.Services.Diagnostics)

-- Demo config: set true only after publishing a private test experience and validating saves.
local PERSIST_DEMO = false
local network = Network.new()
local store = ProfileStore.new(PERSIST_DEMO)
local progression = Progression.new(store, network)
local movement = Movement.new(network)
local combat = Combat.new(network, function(player) progression:hit(player) end)
local diagnostics = Diagnostics.start()
local scene = World.demo(workspace)
local shuttingDown = false

local function join(player: Player)
    if shuttingDown then return end
    if store:load(player) then progression:initialize(player)
    elseif player.Parent == Players then player:Kick("Profile unavailable. Please reconnect.") end
end
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(player) store:release(player) end)
for _, player in ipairs(Players:GetPlayers()) do task.spawn(join, player) end

game:BindToClose(function()
    shuttingDown = true
    combat:destroy()
    movement:destroy()
    diagnostics.stop()
    network:destroy()
    scene:Destroy()
    store:shutdown()
end)
