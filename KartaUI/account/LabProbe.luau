-- Optional test build only. One local read on button press, no network or disk.
ui.inspectFieldBadges = function()
    local cache = gameApi:Cache()
    local sets = secureCall(gameApi.Badges.GetSets)
    local result,seen = {},{}
    for _,zone in ipairs(workspace.FlowerZones:GetChildren()) do
        if #result>=64 then return {"Zone limit"} end
        local name = zone.Name
        if seen[name] or #name>64 or not name:match("^[%w '%%%-]+$") then continue end
        seen[name]=true
        local key = name:gsub(" Field",""):gsub(" Patch",""):gsub(" Forest","")
        local value = "no matching badge"
        if sets[key] then
            local ok,data=pcall(secureCall,gameApi.Badges.GetSetData,key,cache)
            value="no amount"
            if ok and data then
                local n=data.CurrentAmount
                if type(n)=="number" and n>=0 and n%1==0 and n<1e30 then
                    value=string.format("%.0f",n)..(n>=2^53 and " (binary64)" or "")
                elseif type(n)=="string" and #n<=30 and n:match("^%d+$") then
                    value=n
                end
                if not data.NextTier then value ..= " (no next tier)" end
            end
        end
        table.insert(result,name.." / "..key.." · "..value)
    end
    table.sort(result)
    return result
end
