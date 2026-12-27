--!strict
-- SPDX-License-Identifier: MIT
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").DevKit
local Metrics = require(Shared.Core.Metrics)
local Logger = require(Shared.Core.Logger)
local Diagnostics = {}
export type Monitor = {metrics: Metrics.State, log: Logger.State, stop: () -> ()}
function Diagnostics.start(): Monitor
    local metrics: Metrics.State = {}
    local log = Logger.new(100)
    Logger.write(log, "info", "Diagnostics started")
    local elapsed = 0
    local connection = RunService.Heartbeat:Connect(function(dt)
        Metrics.record(metrics, "heartbeatMs", dt * 1000)
        elapsed += dt
        if elapsed >= 30 then
            elapsed = 0
            local mean = Metrics.mean(metrics, "heartbeatMs") or 0
            Logger.write(log, "info", string.format("30s mean heartbeat %.1f ms", mean))
            table.clear(metrics)
        end
    end)
    return {metrics = metrics, log = log, stop = function() connection:Disconnect() end}
end
return Diagnostics
