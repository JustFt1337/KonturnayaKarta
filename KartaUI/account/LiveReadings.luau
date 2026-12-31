-- Adapt existing local sources without starting the Dashboard or Boost Helper.
sources.readings = {
    core = function(bag)
        local stats = localPlayer:FindFirstChild("CoreStats")
        if not stats then return end
        local honey = stats:FindFirstChild("Honey")
        local pollen = bag and stats:FindFirstChild("Pollen")
        local capacity = bag and stats:FindFirstChild("Capacity")
        return honey and honey.Value, pollen and pollen.Value, capacity and capacity.Value
    end,
    state = function() return state end,
    field = function()
        local character = localPlayer.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local zone = root and getFieldAt(root.Position)
        return zone and zone.Name
    end,
    buffs = function()
        if state and state.nectarGridReady() then return buffs, state.boostsgrid end
        return nil, nil
    end,
    counters = function() return reporting.stats end,
    alerts = function()
        local screen = playerGui:FindFirstChild("ScreenGui")
        return screen and screen:FindFirstChild("Alerts")
    end,
}
