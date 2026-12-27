--!strict
-- SPDX-License-Identifier: MIT
local CollectionService = game:GetService("CollectionService")
local Grid = require(game:GetService("ReplicatedStorage").DevKit.Core.Grid)
local World = {}
local function block(parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3): Part
    local part = Instance.new("Part")
    part.Name = name
    part.Anchored = true
    part.Size = size
    part.Position = position
    part.Color = color
    part.Material = Enum.Material.SmoothPlastic
    part.Parent = parent
    return part
end
function World.maze(parent: Instance, origin: Vector3, width: number, height: number, seed: number): Folder
    assert(width <= 20 and height <= 20, "demo geometry budget exceeded")
    local maze = Grid.generate(width, height, seed)
    local folder = Instance.new("Folder")
    folder.Name = "DevKitMaze"
    folder.Parent = parent
    local step = 12
    block(folder, "Floor", Vector3.new(width * step, 1, height * step),
        origin + Vector3.new(width * step / 2, -0.5, height * step / 2), Color3.fromRGB(55, 65, 80))
    local wallColor = Color3.fromRGB(107, 126, 145)
    for _, cell in ipairs(maze.cells) do
        local x, z = (cell.x - 1) * step, (cell.y - 1) * step
        if not cell.passages.N and not (cell.x == 1 and cell.y == 1) then
            block(folder, "Wall", Vector3.new(step, 7, 0.7), origin + Vector3.new(x + step / 2, 3.5, z), wallColor)
        end
        if not cell.passages.W then
            block(folder, "Wall", Vector3.new(0.7, 7, step), origin + Vector3.new(x, 3.5, z + step / 2), wallColor)
        end
        if cell.x == width then
            block(folder, "Wall", Vector3.new(0.7, 7, step), origin + Vector3.new(x + step, 3.5, z + step / 2), wallColor)
        end
        if cell.y == height and cell.x ~= width then
            block(folder, "Wall", Vector3.new(step, 7, 0.7), origin + Vector3.new(x + step / 2, 3.5, z + step), wallColor)
        end
    end
    return folder
end

-- Deterministic low-height primitive terrain, not a replacement for Roblox Terrain streaming.
function World.terrain(parent: Instance, origin: Vector3, size: number, seed: number): Folder
    assert(size >= 1 and size <= 24 and size == math.floor(size))
    local folder = Instance.new("Folder")
    folder.Name = "DevKitTerrain"
    folder.Parent = parent
    for x = 1, size do
        for z = 1, size do
            local h = math.max(1, math.floor((math.noise(x * 0.15, z * 0.15, seed * 0.001) + 1) * 4))
            block(folder, "Tile", Vector3.new(6, h, 6), origin + Vector3.new(x * 6, h / 2 - 1, z * 6), Color3.fromRGB(70 + h * 5, 106 + h * 5, 92))
        end
    end
    return folder
end

function World.trainingTarget(parent: Instance, position: Vector3): Model
    local model = Instance.new("Model")
    model.Name = "Training Target"
    local root = block(model, "HumanoidRootPart", Vector3.new(2, 2, 1), position + Vector3.new(0, 3, 0), Color3.fromRGB(196, 140, 74))
    root.Transparency = 1
    root.CanCollide = false
    local torso = block(model, "Torso", Vector3.new(2, 2, 1), root.Position, Color3.fromRGB(196, 140, 74))
    local head = block(model, "Head", Vector3.new(2, 1, 1), root.Position + Vector3.new(0, 1.5, 0), Color3.fromRGB(238, 197, 132))
    local function joint(name: string, first: BasePart, second: BasePart)
        local motor = Instance.new("Motor6D")
        motor.Name = name
        motor.Part0, motor.Part1 = first, second
        motor.C0 = first.CFrame:ToObjectSpace(second.CFrame)
        motor.Parent = first
        second.Anchored = false
    end
    joint("RootJoint", root, torso)
    joint("Neck", torso, head)
    head.CanCollide = false
    for _, side in ipairs({-1, 1}) do
        local prefix = if side == -1 then "Left " else "Right "
        local arm = block(model, prefix .. "Arm", Vector3.new(1, 2, 1), root.Position + Vector3.new(side * 1.5, 0, 0), torso.Color)
        local leg = block(model, prefix .. "Leg", Vector3.new(1, 2, 1), root.Position + Vector3.new(side * 0.5, -2, 0), torso.Color)
        arm.CanCollide, leg.CanCollide = false, false
        joint(prefix .. "Shoulder", torso, arm)
        joint(prefix .. "Hip", torso, leg)
    end
    local hum = Instance.new("Humanoid")
    hum.RequiresNeck = false
    hum.BreakJointsOnDeath = false
    hum.MaxHealth = 200
    hum.Health = 200
    hum.DisplayName = "Training Target"
    hum.Parent = model
    model.PrimaryPart = root
    CollectionService:AddTag(model, "DevKitTarget")
    model.Parent = parent
    hum.Died:Connect(function()
        task.delay(3, function()
            if model.Parent then model:Destroy() end
            if parent.Parent then World.trainingTarget(parent, position) end
        end)
    end)
    return model
end

function World.demo(parent: Instance): Folder
    local folder = Instance.new("Folder")
    folder.Name = "DevKitDemo"
    folder.Parent = parent
    block(folder, "Arena", Vector3.new(100, 1, 100), Vector3.new(0, -0.5, 0), Color3.fromRGB(46, 54, 64))
    local spawn = Instance.new("SpawnLocation")
    spawn.Size = Vector3.new(6, 1, 6)
    spawn.Anchored = true
    spawn.Position = Vector3.new(0, 0.5, 12)
    spawn.Neutral = true
    spawn.Parent = folder
    for _, x in ipairs({-10, 0, 10}) do World.trainingTarget(folder, Vector3.new(x, 0, -8)) end
    World.maze(folder, Vector3.new(52, 0, -30), 4, 4, 2026)
    World.terrain(folder, Vector3.new(-96, -2, -28), 6, 83)
    return folder
end
return World
