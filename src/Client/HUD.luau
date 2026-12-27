--!strict
-- SPDX-License-Identifier: MIT
local HUD = {}
export type View = {gui: ScreenGui, setStamina: (number, number) -> (), setProfile: (any) -> (), destroy: () -> ()}
local function label(parent: Instance, height: number, text: string): TextLabel
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, 0, 0, height)
    l.BackgroundTransparency = 1
    l.TextColor3 = Color3.fromRGB(237, 244, 248)
    l.TextSize = 15
    l.Font = Enum.Font.GothamMedium
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Text = text
    l.Parent = parent
    return l
end
function HUD.new(parent: PlayerGui, claim: () -> ()): View
    local gui = Instance.new("ScreenGui")
    gui.Name = "DevKitHUD"
    gui.ResetOnSpawn = false
    gui.Parent = parent
    local card = Instance.new("Frame")
    card.Size = UDim2.new(0.46, 0, 0, 150)
    card.Position = UDim2.fromOffset(16, 16)
    card.BackgroundColor3 = Color3.fromRGB(22, 29, 38)
    card.BackgroundTransparency = 0.12
    card.Parent = gui
    local constraints = Instance.new("UISizeConstraint")
    constraints.MinSize = Vector2.new(155, 150)
    constraints.MaxSize = Vector2.new(300, 150)
    constraints.Parent = card
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = card
    local padding = Instance.new("UIPadding")
    padding.PaddingTop = UDim.new(0, 10)
    padding.PaddingBottom = UDim.new(0, 10)
    padding.PaddingLeft = UDim.new(0, 12)
    padding.PaddingRight = UDim.new(0, 12)
    padding.Parent = card
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 5)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = card
    local stamina = label(card, 19, "Stamina")
    stamina.LayoutOrder = 1
    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, 0, 0, 8)
    bar.BackgroundColor3 = Color3.fromRGB(62, 74, 89)
    bar.BorderSizePixel = 0
    bar.LayoutOrder = 2
    bar.ClipsDescendants = true
    bar.Parent = card
    local fill = Instance.new("Frame")
    fill.Size = UDim2.fromScale(1, 1)
    fill.BackgroundColor3 = Color3.fromRGB(68, 210, 177)
    fill.BorderSizePixel = 0
    fill.Parent = bar
    local coins = label(card, 20, "Coins: —")
    coins.LayoutOrder = 3
    local quest = label(card, 20, "Training: —")
    quest.LayoutOrder = 4
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(1, 0, 0, 28)
    button.LayoutOrder = 5
    button.Text = "Claim reward"
    button.TextColor3 = Color3.fromRGB(16, 35, 32)
    button.BackgroundColor3 = Color3.fromRGB(68, 210, 177)
    button.TextSize = 14
    button.Font = Enum.Font.GothamBold
    button.Visible = false
    button.Parent = card
    button.Activated:Connect(function() claim() end)
    return {
        gui = gui,
        setStamina = function(value, max)
            fill.Size = UDim2.fromScale(math.clamp(value / math.max(1, max), 0, 1), 1)
            stamina.Text = string.format("Stamina: %d/%d", value, max)
        end,
        setProfile = function(data)
            coins.Text = "Coins: " .. tostring(data.coins)
            local q = data.quests and data.quests.training
            if q then
                quest.Text = if q.claimed then "Training complete" else string.format("Training: %d/5 hits", q.count)
                button.Visible = q.count >= 5 and not q.claimed
            end
        end,
        destroy = function() gui:Destroy() end,
    }
end
return HUD
