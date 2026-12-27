--!strict
-- SPDX-License-Identifier: MIT
-- Asset-free effect: geometry, particles and TweenService only.
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Effects = {}
local live = 0
function Effects.hit(position: Vector3, combo: number)
    if live >= 16 then return end
    live += 1
    local flash = Instance.new("Part")
    flash.Shape = Enum.PartType.Ball
    flash.Anchored = true
    flash.CanCollide = false
    flash.CanTouch = false
    flash.CanQuery = false
    flash.Material = Enum.Material.Neon
    flash.Color = if combo == 3 then Color3.fromRGB(255, 183, 86) else Color3.fromRGB(92, 224, 232)
    flash.Size = Vector3.new(0.4, 0.4, 0.4)
    flash.Position = position
    flash.Parent = workspace
    local tween = TweenService:Create(flash, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {Size = Vector3.new(4, 4, 4), Transparency = 1})
    tween:Play()
    Debris:AddItem(flash, 0.3)
    task.delay(0.3, function() live = math.max(0, live - 1) end)
end
-- Camera shake is opt-in, additive for a single frame, with a unique binding.
local shakeUntil = 0
local active = false
function Effects.shake(enabled: boolean)
    if not enabled then return end
    shakeUntil = os.clock() + 0.14
    if active then return end
    active = true
    local run = game:GetService("RunService")
    run:BindToRenderStep("DevKitShake", Enum.RenderPriority.Camera.Value + 1, function()
        if os.clock() >= shakeUntil then
            active = false
            run:UnbindFromRenderStep("DevKitShake")
            return
        end
        local camera = workspace.CurrentCamera
        if camera then
            local weight = math.clamp((shakeUntil - os.clock()) / 0.14, 0, 1)
            camera.CFrame *= CFrame.new(math.noise(os.clock() * 80, 0) * 0.12 * weight, math.noise(0, os.clock() * 80) * 0.12 * weight, 0)
        end
    end)
end
return Effects
