-- Device and gameplay have independent lifetimes. Start only after the account
-- and all local readers are ready, without waiting for any tab or HUD.
sources.clock = os.clock
sources.spawn = task.spawn
sources.cancel = task.cancel
sources.guid = function() return game:GetService("HttpService"):GenerateGUID(false) end
sources.ping = function() return localPlayer:GetNetworkPing() end
sources.frames = function(callback)
    -- Reuse the release's existing Heartbeat instead of installing another poller.
    local owner = state
    owner.w2Frame = callback
    return function()
        if owner.w2Frame == callback then owner.w2Frame = nil end
    end
end
sources.watch = function(emit)
    local links = {}
    local function on(signal, callback)
        if signal then table.insert(links, signal:Connect(callback)) end
    end
    local function close()
        for _, connection in links do connection:Disconnect() end
        table.clear(links)
    end
    on(localPlayer.OnTeleport, function(value)
        if value == Enum.TeleportState.InProgress then
            emit(state.serverHopTransfer and "server_hop" or "teleport")
        end
    end)
    on(game:GetService("Players").PlayerRemoving, function(player)
        if player == localPlayer then emit("manual_stop") end
    end)
    -- This is the same confirmed disconnect signal observed by the rejoin
    -- code. Never forward the error text or infer a reconnect after an HTTP retry.
    local gui = getService("GuiService")
    on(gui.ErrorMessageChanged, function(message)
        if type(message) == "string" and message:find("%S") then emit("disconnect") end
    end)
    -- Some hosts expose a fresh connection in the same process. A relaunch
    -- instead negotiates a new session and cannot confirm the prior connection.
    pcall(function()
        local client = game:FindFirstChildOfClass("NetworkClient")
        if client then on(client.ConnectionAccepted, function() emit("reconnect") end) end
    end)
    return close
end

kk.bindStatistics(function(device, authorized)
    local session = W2.Telemetry.new(W2, sources, device, authorized)
    task.defer(function()
        while not session:stopped() do
            session:step()
            task.wait(.25)
        end
    end)
    return session
end)
