-- Bound beside the live observer, after the game's local readers are ready.
-- Do not depend on Dashboard flags, inventory:Fetch() or its display names.
sources.readSnapshot = W2.Snapshots.reader({
    gameApi = gameApi,
    secureCall = secureCall,
    planterInfo = planterInfo,
    planterTimeLeft = planterTimeLeft,
    planters = function() return tracked.planters end,
    nectar = function()
        if state.nectarGridReady() then return buffs.Nectar end
        return nil
    end,
    questData = function() return questData end,
    serverTime = function() return workspace:GetServerTimeNow() end,
    honey = function()
        local stats = localPlayer:FindFirstChild("CoreStats")
        local value = stats and stats:FindFirstChild("Honey")
        return value and value.Value
    end,
    field = function()
        local character = localPlayer.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local field = root and getFieldAt(root.Position)
        return field and field.Name
    end,
})
