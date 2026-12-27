--!strict
-- SPDX-License-Identifier: MIT
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local Effects = require(script.Effects)
local HUD = require(script.HUD)
local remotes = ReplicatedStorage:WaitForChild("DevKitRemotes")
local request = remotes:WaitForChild("Request") :: RemoteEvent
local response = remotes:WaitForChild("Response") :: RemoteEvent
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
local view = HUD.new(playerGui, function() request:FireServer("claim", {id = "training"}) end)
local shakeEnabled = false

local function bind(name: string, title: string, position: UDim2, handler: (Enum.UserInputState) -> (), ...: Enum.KeyCode | Enum.UserInputType)
    ContextActionService:BindAction(name, function(_, state)
        handler(state)
        return Enum.ContextActionResult.Sink
    end, true, ...)
    ContextActionService:SetTitle(name, title)
    ContextActionService:SetPosition(name, position)
end
bind("DevKitAttack", "Hit", UDim2.fromScale(0.82, 0.54), function(state)
    if state == Enum.UserInputState.Begin then request:FireServer("attack", {kind = "light"}) end
end, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2)
bind("DevKitHeavy", "Heavy", UDim2.fromScale(0.64, 0.46), function(state)
    if state == Enum.UserInputState.Begin then request:FireServer("attack", {kind = "heavy"}) end
end, Enum.KeyCode.F, Enum.KeyCode.ButtonR1)
bind("DevKitSprint", "Run", UDim2.fromScale(0.4, 0.72), function(state)
    if state == Enum.UserInputState.Begin or state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
        request:FireServer("sprint", {active = state == Enum.UserInputState.Begin})
    end
end, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)
bind("DevKitBlock", "Block", UDim2.fromScale(0.62, 0.64), function(state)
    if state == Enum.UserInputState.Begin or state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
        request:FireServer("block", {active = state == Enum.UserInputState.Begin})
    end
end, Enum.KeyCode.R, Enum.KeyCode.ButtonL2)
bind("DevKitDash", "Dash", UDim2.fromScale(0.83, 0.35), function(state)
    if state == Enum.UserInputState.Begin then request:FireServer("burst", {mode = "dash"}) end
end, Enum.KeyCode.Q, Enum.KeyCode.ButtonB)
bind("DevKitSlide", "Slide", UDim2.fromScale(0.45, 0.48), function(state)
    if state == Enum.UserInputState.Begin then request:FireServer("burst", {mode = "slide"}) end
end, Enum.KeyCode.C, Enum.KeyCode.ButtonX)

local receivedProfile = false
response.OnClientEvent:Connect(function(topic: string, payload: any)
    if topic == "profile" then
        receivedProfile = true
        view.setProfile(payload)
    elseif topic == "stamina" then view.setStamina(payload.value, payload.max)
    elseif topic == "hit" then
        Effects.hit(payload.position, payload.combo)
        Effects.shake(shakeEnabled)
    end
end)
-- Listener is attached first; retry startup snapshot while the server loads a profile.
task.spawn(function()
    for _ = 1, 8 do
        if receivedProfile then break end
        request:FireServer("snapshot", {})
        task.wait(2)
    end
end)
