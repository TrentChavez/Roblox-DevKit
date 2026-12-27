--!strict
-- SPDX-License-Identifier: MIT
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("DevKit")
local Profile = require(Shared.Core.Profile)
local Config = require(Shared.Config)
local ProfileStore = {}
ProfileStore.__index = ProfileStore

type Session = {data: Profile.Data, busy: boolean, closing: boolean, leaseUntil: number, owner: string}
export type Store = typeof(setmetatable({} :: {
    records: {[Player]: Session}, loading: {[Player]: boolean}, backend: GlobalDataStore?, running: boolean,
}, ProfileStore))
local LEASE = 180
local AUTOSAVE = 45

function ProfileStore.new(persist: boolean?): Store
    -- Studio defaults to isolated in-memory storage even if the experience has API access.
    local enabled = if persist == nil then not RunService:IsStudio() else persist
    local backend = if enabled then DataStoreService:GetDataStore("RobloxDevKit_v1") else nil
    local self: Store = setmetatable({records = {}, loading = {}, backend = backend, running = true}, ProfileStore)
    task.spawn(function()
        while self.running do
            task.wait(AUTOSAVE)
            if not self.running then break end
            for player in pairs(self.records) do
                task.spawn(function()
                    local ok = self:save(player, false)
                    if not ok then warn("[DevKit] autosave failed; retry next interval") end
                end)
            end
        end
    end)
    return self
end

function ProfileStore.load(self: Store, player: Player): boolean
    if self.records[player] then return true end
    if self.loading[player] or not self.running then return false end
    self.loading[player] = true
    local owner = game.JobId .. ":" .. HttpService:GenerateGUID(false)
    local backend = self.backend
    local data: Profile.Data? = nil
    local leaseUntil = math.huge
    if backend then
        for attempt = 1, 3 do
            if not self.running or not player.Parent then break end
            local ok, envelope = pcall(function()
                return backend:UpdateAsync(tostring(player.UserId), function(previous)
                    return Profile.acquire(previous, owner, os.time(), LEASE, Config.inventory, Config.quests)
                end)
            end)
            if ok and type(envelope) == "table" and envelope.owner == owner then
                data = Profile.normalize(envelope.data, Config.inventory, Config.quests)
                leaseUntil = envelope.leaseUntil
                break
            end
            if attempt < 3 then task.wait(attempt) end
        end
    else data = Profile.new() end
    self.loading[player] = nil
    if not data then return false end
    self.records[player] = {data = data, busy = false, closing = false, leaseUntil = leaseUntil, owner = owner}
    if not self.running or not player.Parent then
        self:release(player)
        return false
    end
    return true
end

function ProfileStore.get(self: Store, player: Player): Profile.Data?
    local session = self.records[player]
    if session and not session.closing and session.leaseUntil > os.time() then return session.data end
    return nil
end

function ProfileStore.save(self: Store, player: Player, release: boolean): boolean
    local session = self.records[player]
    if not session or session.busy or (session.closing and not release) then return false end
    local backend = self.backend
    if not backend then return true end
    session.busy = true
    local snapshot = Profile.normalize(session.data, Config.inventory, Config.quests)
    local ok, envelope = pcall(function()
        return backend:UpdateAsync(tostring(player.UserId), function(previous)
            return Profile.save(previous, session.owner, os.time(), LEASE, snapshot, release)
        end)
    end)
    session.busy = false
    if ok and type(envelope) == "table" and (envelope.owner == session.owner or (release and envelope.owner == "")) then
        session.leaseUntil = envelope.leaseUntil
        return true
    end
    return false
end

function ProfileStore.release(self: Store, player: Player): boolean
    local session = self.records[player]
    if not session then return true end
    if session.closing then return false end
    session.closing = true
    local deadline = os.clock() + 8
    while session.busy and os.clock() < deadline do task.wait(0.1) end
    local success = false
    for attempt = 1, 3 do
        if self:save(player, true) then success = true; break end
        if os.clock() >= deadline then break end
        if attempt < 3 then task.wait(1) end
    end
    self.records[player] = nil
    if not success then warn("[DevKit] final save failed; last successful snapshot preserved") end
    return success
end

function ProfileStore.shutdown(self: Store)
    self.running = false
    for player in pairs(self.records) do task.spawn(function() self:release(player) end) end
    local deadline = os.clock() + 20
    while (next(self.records) ~= nil or next(self.loading) ~= nil) and os.clock() < deadline do task.wait(0.1) end
end
return ProfileStore
