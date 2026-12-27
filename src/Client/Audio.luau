--!strict
-- SPDX-License-Identifier: MIT
-- No sound assets are included. Supply your own licensed, experience-authorized Sound IDs.
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local Audio = {}
local active = 0
function Audio.play(soundId: string, parent: BasePart?, volume: number?)
    if not string.match(soundId, "^rbxassetid://%d+$") or active >= 12 then return end
    active += 1
    local sound = Instance.new("Sound")
    sound.SoundId = soundId
    sound.Volume = math.clamp(volume or 0.5, 0, 1)
    sound.RollOffMaxDistance = 60
    sound.Parent = parent or SoundService
    sound:Play()
    Debris:AddItem(sound, 15)
    task.delay(15, function() active = math.max(0, active - 1) end)
end
return Audio
