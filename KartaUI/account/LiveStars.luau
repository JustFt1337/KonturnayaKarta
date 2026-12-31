-- Runs in the Boost Helper installation scope. The existing aura registry
-- and effects signal fan-out can be observed independently of the visible HUD.
sources.stars = {
    score = state.scorchAnalytics.score,
    read = function(bag)
        local grid = state.boostsgrid
        local character = localPlayer.Character
        if not character or not grid or not grid.Parent or not grid.Visible then return end
        local root = character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local field = getFieldAt(root.Position)
        local stats = localPlayer:FindFirstChild("CoreStats")
        local honey = stats and stats:FindFirstChild("Honey")
        local frame = {
            character=character, field=field and field.Name, active={},
            honey=honey and honey.Value,
        }
        local scorch = state.liveScorchingAura(buffs["Scorching Star Aura"])
        if scorch then frame.active.scorchingstar = scorch.Text end
        for key, name in {popstar="Pop Star Aura", gummystar="Gummy Star Aura"} do
            if buffs[name] then
                local label = state.liveScorchingAura(buffs.Graph[key])
                frame.active[key] = label and label.Text or true
            end
        end
        if bag and stats then
            local pollen, capacity = stats:FindFirstChild("Pollen"), stats:FindFirstChild("Capacity")
            if pollen then
                frame.pollen = pollen.Value
                if capacity and capacity.Value > 0 then frame.full = pollen.Value >= capacity.Value end
            end
        end
        return frame
    end,
    listen = function(credit)
        local event = events and events:FindFirstChild("ServerItemPackEvent")
        if not event and network then
            local sharedEvents = network:FindFirstChild("Events")
            event = sharedEvents and sharedEvents:FindFirstChild("ServerItemPackEvent")
        end
        local receive, alert = Extra.honeyReceivers(nil, credit, function() return false end)
        if event and (event:IsA("RemoteEvent") or event:IsA("UnreliableRemoteEvent")) then
            local signal = state.effects.signal(event.OnClientEvent)
            if signal then
                return signal:Connect(function(...) pcall(dispatch, receive, ...) end)
            end
        end
        -- Alerts are only a fallback. Never count an event and its toast twice.
        local screen = playerGui:FindFirstChild("ScreenGui")
        local alerts = screen and screen:FindFirstChild("Alerts")
        if alerts then return alerts.ChildAdded:Connect(function(label) pcall(alert, label) end) end
        return nil
    end,
}
