local function clientVault()
    local ok,store=pcall(function()
        local players=game:GetService("Players")
        local deadline=os.clock()+12
        while (not players.LocalPlayer or players.LocalPlayer.UserId<=0 or game.GameId<=0)
            and os.clock()<deadline do task.wait(0.1) end
        local player=players.LocalPlayer
        if not player or player.UserId<=0 or game.GameId<=0 then return end
        local http=game:GetService("HttpService")
        local crypto=crypt
        if not crypto or type(crypto.generatebytes)~="function" then return end
        local scope=tostring(game.GameId).."_"..tostring(player.UserId)
        local io={
            read=readfile, write=writefile, delete=delfile, time=os.time,
            random=crypto.generatebytes,
            decode=crypto.base64decode or (crypto.base64 and crypto.base64.decode) or base64_decode,
            -- Both shares are private files now. The transient TeleportService
            -- setting was what limited rejoin to the current Roblox process.
            get=function(k)
                local ok,value=pcall(readfile,k)
                return ok and value or nil
            end,
            set=function(k,v)
                if v=="" then pcall(delfile,k) return end
                local ok=pcall(writefile,k,v)
                if not ok then error("device storage write failed") end
            end,
            guid=function() return (http:GenerateGUID(false):lower():gsub("-","")) end,
        }
        local vault=makeRejoinVault(io,accountOrigin,scope)
        if not vault then return end
        local test="KartaProbe1_"..scope
        io.set(test,"ok")
        local ready=io.get(test)=="ok"
        io.set(test,"")
        if ready then return vault end
    end)
    if ok then return store end
end
