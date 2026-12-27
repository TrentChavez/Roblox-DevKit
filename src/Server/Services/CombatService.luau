--!strict
-- SPDX-License-Identifier: MIT
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("DevKit")
local Combat = require(Shared.Core.Combat)
local Config = require(Shared.Config)
local Network = require(script.Parent.Network)
local CombatService = {}
CombatService.__index = CombatService
type Session = {state: Combat.State, character: Model}
export type Service = typeof(setmetatable({} :: {
    sessions: {[Player]: Session}, connection: RBXScriptConnection?, network: Network.Network,
    onHit: (Player) -> (),
}, CombatService))
local function actor(player: Player): (Model?, Humanoid?, BasePart?)
    local character = player.Character
    if not character then return nil, nil, nil end
    local hum = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    if not hum or hum.Health <= 0 or not root or not root:IsA("BasePart") then return nil, nil, nil end
    return character, hum, root
end

function CombatService.new(network: Network.Network, onHit: (Player) -> ()): Service
    local self: Service = setmetatable({sessions = {}, connection = nil, network = network, onHit = onHit}, CombatService)
    local function stateFor(player: Player, character: Model): Combat.State
        local session = self.sessions[player]
        if not session or session.character ~= character then
            session = {state = Combat.new(), character = character}
            self.sessions[player] = session
        end
        return session.state
    end
    self.connection = Players.PlayerRemoving:Connect(function(player) self.sessions[player] = nil end)
    network:register("block", {active = {kind = "boolean"}}, 5, 3, function(player, payload)
        local character = actor(player)
        if not character then return end
        stateFor(player, character).blocking = payload.active
        character:SetAttribute("DevKitBlocking", payload.active)
    end)
    network:register("attack", {kind = {kind = "string", choices = {"light", "heavy"}}}, 4, 3, function(player, payload)
        local character, _, root = actor(player)
        if not character or not root then return end
        local attack = if payload.kind == "heavy" then Config.attacks.heavy else Config.attacks.light
        local strike = Combat.tryAttack(stateFor(player, character), attack, os.clock())
        if not strike then return end
        local params = OverlapParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = {character}
        params.MaxParts = 80
        local center = root.Position + root.CFrame.LookVector * strike.range * 0.5
        local parts = workspace:GetPartBoundsInRadius(center, strike.range * 0.65, params)
        local nearest: Model? = nil
        local nearestHum: Humanoid? = nil
        local nearestPart: BasePart? = nil
        local nearestDistance = strike.range
        local seen: {[Model]: boolean} = {}
        for _, part in ipairs(parts) do
            local target = part:FindFirstAncestorOfClass("Model")
            if not target or seen[target] then continue end
            seen[target] = true
            -- Only explicitly tagged NPCs, never other players in the starter implementation.
            if not CollectionService:HasTag(target, "DevKitTarget") or Players:GetPlayerFromCharacter(target) then continue end
            local hum, targetRoot = target:FindFirstChildOfClass("Humanoid"), target:FindFirstChild("HumanoidRootPart")
            if not hum or hum.Health <= 0 or not targetRoot or not targetRoot:IsA("BasePart") then continue end
            local offset = targetRoot.Position - root.Position
            local distance = offset.Magnitude
            if distance > nearestDistance or distance < 0.01 or root.CFrame.LookVector:Dot(offset.Unit) < 0.1 then continue end
            local ray = RaycastParams.new()
            ray.FilterType = Enum.RaycastFilterType.Exclude
            ray.FilterDescendantsInstances = {character}
            local obstruction = workspace:Raycast(root.Position, offset, ray)
            if obstruction and not obstruction.Instance:IsDescendantOf(target) then continue end
            nearest, nearestHum, nearestPart, nearestDistance = target, hum, targetRoot, distance
        end
        if nearest and nearestHum and nearestPart then
            local damage = Combat.damage(strike.damage, nearest:GetAttribute("DevKitBlocking") == true, 0.7)
            local before = nearestHum.Health
            nearestHum:TakeDamage(damage)
            if nearestHum.Health < before then
                self.onHit(player)
                network:send(player, "hit", {position = nearestPart.Position, combo = strike.combo})
            end
        end
    end)
    return self
end

function CombatService.destroy(self: Service)
    if self.connection then self.connection:Disconnect() end
    table.clear(self.sessions)
end
return CombatService
