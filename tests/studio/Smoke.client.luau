--!strict
-- SPDX-License-Identifier: MIT
local RunService = game:GetService("RunService")
assert(RunService:IsStudio(), "Studio smoke test only")
local remotes = game:GetService("ReplicatedStorage"):WaitForChild("DevKitRemotes")
local request = remotes:WaitForChild("Request") :: RemoteEvent
local response = remotes:WaitForChild("Response") :: RemoteEvent
local ran = false
local acks = 0
response.OnClientEvent:Connect(function(topic, data)
    if topic == "ack" then
        assert(data.n == 1 or data.n == 2)
        acks += 1
    elseif topic == "test" and not ran then
        ran = true
        request:FireServer("validate", {n = 1})
        request:FireServer("validate", {n = 2})
        request:FireServer("validate", {n = 3}) -- valid but limiter exhausted
        request:FireServer("nonexistent", {})
        request:FireServer("ready", {}, "extra")
        task.wait(1)
        assert(acks == 2, "expected exactly two acknowledgements")
        print("[DevKit] Studio client smoke PASS")
    end
end)
for _ = 1, 5 do
    if ran then break end
    request:FireServer("ready", {})
    task.wait(0.5)
end
assert(ran, "test handshake failed")
