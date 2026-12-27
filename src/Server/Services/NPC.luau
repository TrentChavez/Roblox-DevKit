--!strict
-- SPDX-License-Identifier: MIT
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local StateMachine = require(game:GetService("ReplicatedStorage").DevKit.Core.StateMachine)
local NPC = {}
export type Controller = { stop: () -> (), state: StateMachine.State }
local function nearest(position: Vector3, radius: number): BasePart?
    local result: BasePart? = nil
    for _, player in ipairs(Players:GetPlayers()) do
        local model = player.Character
        local root = if model then model:FindFirstChild("HumanoidRootPart") else nil
        local humanoid = if model then model:FindFirstChildOfClass("Humanoid") else nil
        if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
            local distance = (root.Position - position).Magnitude
            if distance < radius then radius, result = distance, root end
        end
    end
    return result
end

-- Pass a developer-owned, unanchored humanoid rig with a HumanoidRootPart.
function NPC.follow(model: Model, radius: number): Controller
    assert(radius > 0 and radius <= 150)
    local hum = model:FindFirstChildOfClass("Humanoid")
    local root = model:FindFirstChild("HumanoidRootPart")
    assert(hum and root and root:IsA("BasePart") and not root.Anchored, "NPC needs an unanchored rig")
    local npcHumanoid: Humanoid = hum
    local npcRoot: BasePart = root
    pcall(function() npcRoot:SetNetworkOwner(nil) end)
    local state = StateMachine.new("idle", {idle = {"chase", "dead"}, chase = {"idle", "dead"}, dead = {}})
    local running = true
    task.spawn(function()
        while running and model.Parent and npcHumanoid.Health > 0 do
            local target = nearest(npcRoot.Position, radius)
            if target then
                StateMachine.transition(state, "chase")
                local path = PathfindingService:CreatePath({AgentRadius = 2, AgentHeight = 5, AgentCanJump = true})
                local ok = pcall(function() path:ComputeAsync(npcRoot.Position, target.Position) end)
                if running and model.Parent and npcHumanoid.Health > 0 and ok and path.Status == Enum.PathStatus.Success then
                    local waypoints = path:GetWaypoints()
                    local waypoint = waypoints[2] or waypoints[1]
                    if waypoint then
                        if waypoint.Action == Enum.PathWaypointAction.Jump then npcHumanoid.Jump = true end
                        npcHumanoid:MoveTo(waypoint.Position)
                    end
                elseif running and model.Parent then npcHumanoid:MoveTo(npcRoot.Position) end
                path:Destroy()
            else
                StateMachine.transition(state, "idle")
                npcHumanoid:MoveTo(npcRoot.Position)
            end
            task.wait(0.75)
        end
        StateMachine.transition(state, if npcHumanoid.Health <= 0 then "dead" else "idle")
    end)
    return {state = state, stop = function()
        running = false
        if model.Parent then npcHumanoid:MoveTo(npcRoot.Position) end
    end}
end
return NPC
