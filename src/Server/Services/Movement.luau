--!strict
-- SPDX-License-Identifier: MIT
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("DevKit")
local Stamina = require(Shared.Core.Stamina)
local Config = require(Shared.Config).movement
local Network = require(script.Parent.Network)
local Movement = {}
Movement.__index = Movement
type Session = { stamina: Stamina.State, sprint: boolean, burstUntil: number, nextBurst: number, mode: string }
export type Service = typeof(setmetatable({} :: {
    sessions: {[Player]: Session}, connections: {RBXScriptConnection}, network: Network.Network,
}, Movement))

local function humanoid(player: Player): Humanoid?
    local character = player.Character
    local hum = if character then character:FindFirstChildOfClass("Humanoid") else nil
    if hum and hum.Health > 0 then return hum end
    return nil
end

function Movement.new(network: Network.Network): Service
    local self: Service = setmetatable({sessions = {}, connections = {}, network = network}, Movement)
    local function add(player: Player)
        if self.sessions[player] then return end
        self.sessions[player] = {stamina = Stamina.new(Config.maxStamina), sprint = false, burstUntil = 0, nextBurst = 0, mode = "walk"}
    end
    for _, player in ipairs(Players:GetPlayers()) do add(player) end
    table.insert(self.connections, Players.PlayerAdded:Connect(add))
    table.insert(self.connections, Players.PlayerRemoving:Connect(function(player) self.sessions[player] = nil end))
    network:register("sprint", {active = {kind = "boolean"}}, 6, 3, function(player, payload)
        local session = self.sessions[player]
        if session and humanoid(player) then session.sprint = payload.active end
    end)
    network:register("burst", {mode = {kind = "string", choices = {"dash", "slide"}}}, 3, 2, function(player, payload)
        local session, hum = self.sessions[player], humanoid(player)
        local now = os.clock()
        if not session or not hum or hum.FloorMaterial == Enum.Material.Air or now < session.nextBurst then return end
        local dash = payload.mode == "dash"
        if not Stamina.spend(session.stamina, if dash then Config.dashCost else Config.slideCost) then return end
        session.mode = payload.mode
        session.burstUntil = now + (if dash then Config.dashTime else Config.slideTime)
        session.nextBurst = now + 0.9
        self.network:send(player, "burst", {mode = session.mode})
    end)
    local accumulator = 0
    table.insert(self.connections, RunService.Heartbeat:Connect(function(dt)
        local now = os.clock()
        accumulator += dt
        local publish = accumulator >= 0.2
        if publish then accumulator = 0 end
        for player, session in pairs(self.sessions) do
            local hum = humanoid(player)
            if not hum then
                session.sprint = false
                session.burstUntil = 0
            else
                local burst = now < session.burstUntil
                local wantsSprint = session.sprint and session.stamina.value > 0 and hum.MoveDirection.Magnitude > 0.05
                if not burst then
                    if wantsSprint then Stamina.tick(session.stamina, dt, -Config.sprintDrain)
                    else Stamina.tick(session.stamina, dt, Config.regen) end
                    if session.stamina.value <= 0 then session.sprint = false end
                    session.mode = if wantsSprint and session.sprint then "sprint" else "walk"
                end
                local speed = if session.mode == "dash" then Config.dash elseif session.mode == "slide" then Config.slide elseif session.mode == "sprint" then Config.sprint else Config.walk
                if hum.WalkSpeed ~= speed then hum.WalkSpeed = speed end
                if publish then network:send(player, "stamina", {value = math.floor(session.stamina.value), max = session.stamina.max}) end
            end
        end
    end))
    return self
end

function Movement.destroy(self: Service)
    for _, connection in ipairs(self.connections) do connection:Disconnect() end
    table.clear(self.sessions)
end
return Movement
