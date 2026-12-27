--!strict
-- SPDX-License-Identifier: MIT
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("DevKit")
local Schema = require(Shared.Core.Schema)
local RateLimiter = require(Shared.Core.RateLimiter)

local Network = {}
Network.__index = Network
type Route = { shape: Schema.Shape, handler: (Player, any) -> (), limiter: RateLimiter.Limiter }
export type Network = typeof(setmetatable({} :: {
    folder: Folder, request: RemoteEvent, response: RemoteEvent,
    routes: {[string]: Route}, global: RateLimiter.Limiter, connections: {RBXScriptConnection},
    rejected: number, errors: number,
}, Network))

function Network.new(): Network
    assert(not ReplicatedStorage:FindFirstChild("DevKitRemotes"), "DevKit network already running")
    local folder = Instance.new("Folder")
    folder.Name = "DevKitRemotes"
    local request = Instance.new("RemoteEvent")
    request.Name = "Request"
    request.Parent = folder
    local response = Instance.new("RemoteEvent")
    response.Name = "Response"
    response.Parent = folder
    folder.Parent = ReplicatedStorage
    local self: Network = setmetatable({
        folder = folder, request = request, response = response, routes = {},
        global = RateLimiter.new(24, 12), connections = {}, rejected = 0, errors = 0,
    }, Network)
    table.insert(self.connections, request.OnServerEvent:Connect(function(player: Player, action: any, payload: any, ...: any)
        local key = tostring(player.UserId)
        if not self.global:allow(key) then self.rejected += 1; return end
        if select("#", ...) > 0 or type(action) ~= "string" or #action > 32 then self.rejected += 1; return end
        local route = self.routes[action]
        if not route or not route.limiter:allow(key) then self.rejected += 1; return end
        if not Schema.validate(route.shape, payload) then self.rejected += 1; return end
        local ok = pcall(route.handler, player, payload)
        if not ok then self.errors += 1; warn("[DevKit] route handler failed:", action) end
    end))
    table.insert(self.connections, Players.PlayerRemoving:Connect(function(player)
        local key = tostring(player.UserId)
        self.global:clear(key)
        for _, route in pairs(self.routes) do route.limiter:clear(key) end
    end))
    return self
end

function Network.register(self: Network, action: string, shape: Schema.Shape, burst: number, refill: number, handler: (Player, any) -> ())
    assert(#action > 0 and #action <= 32 and not self.routes[action], "invalid or duplicate route")
    self.routes[action] = {shape = shape, handler = handler, limiter = RateLimiter.new(burst, refill)}
end

function Network.send(self: Network, player: Player, topic: string, data: any)
    if player.Parent == Players then self.response:FireClient(player, topic, data) end
end

function Network.destroy(self: Network)
    for _, connection in ipairs(self.connections) do connection:Disconnect() end
    self.folder:Destroy()
    table.clear(self.routes)
    table.clear(self.connections)
end
return Network
