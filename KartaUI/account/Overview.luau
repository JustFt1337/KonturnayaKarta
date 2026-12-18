-- BEGIN W24 OBSERVER
-- Called by Telemetry only at flush, after both opt-ins. No remotes or listeners.
ui.readOverview = function(includeGear)
    local state, out, gear = {}, {}, {}
    local function label(s)
        if type(s)=="string" and #s<=64 and s:match("^[%w][%w .'()&%-]*$") then return s end
    end
    local function count(n)
        if type(n)=="number" and n>=0 and n<2147483648 and n%1==0 then return n end
    end
    local cache = gameApi:Cache()
    local nectars = {"Comforting","Motivating","Satisfying","Refreshing","Invigorating"}
    pcall(function()
        local root = localPlayer.Character:FindFirstChild("HumanoidRootPart")
        local field = root and getFieldAt(root.Position)
        state.field = field and label(field.Name)
    end)
    pcall(function()
        local values = {}
        for _, name in ipairs(nectars) do
            local bar = buffs.Nectar[name]
            local scale = bar and bar.Size.Y.Scale
            if scale and scale>=0 and scale<=1 then values[name]=math.floor(scale*86400) end
        end
        if next(values) then state.nectar=values end
    end)
    pcall(function()
        local pots = {}
        for _, p in ipairs(tracked.planters) do
            if #pots>=3 then return end
            if label(p.name) and label(p.field) then
                local growth = p.percent and p.percent.Value
                local row = {name=p.name,field=p.field}
                if growth and growth>=0 and growth<=1 then row.growth=math.floor(100*growth) end
                for _,name in ipairs(nectars) do
                    if table.find(planterInfo[name:lower()] or {},p.field) then
                        if row.nectar then row.nectar=nil break end
                        row.nectar=name
                    end
                end
                table.insert(pots,row)
            end
        end
        if #pots>0 then state.planters=pots end
    end)
    pcall(function()
        local items,n={},0
        for key,value in pairs(cache.Eggs) do
            if type(key)=="string" and #key<=48 and key:match("^[%w_%-]+$") and count(value) then
                n+=1
                if n>256 then return end
                items[key]=value
            end
        end
        if n>0 then out.stock=items end
    end)
    if includeGear then
    pcall(function()
        local values,n={},0
        for pool,value in pairs(cache.Totals.QuestPoolCounts or {}) do
            if label(pool) and count(value) then
                n+=1
                if n>47 then return end
                values[pool]=value
            end
        end
        if count(cache.Totals.DBQuests) then values["Dapper Bear"]=cache.Totals.DBQuests end
        if next(values) then gear.quests=values end
    end)
    pcall(function()
        local medals={}
        for slot,a in pairs(cache.Amulets) do
            local key=slot:gsub(" Amulet$","")
            if table.find({"King Beetle","Moon","Ant","Shell","Stick Bug","Cog","Star"},key) and label(a.Type) then
                local mods={}
                local ok,description=pcall(secureCall,gameApi.Amulets,a)
                if ok and type(description)=="string" then
                    for line in description:gmatch("[^\r\n]+") do
                        if #mods<16 and #line<=100 and not line:find("%c") then table.insert(mods,line) end
                    end
                end
                medals[key]={name=a.Type,mods=#mods>0 and mods or nil}
            end
        end
        if next(medals) then gear.amulets=medals end
    end)
    end
    pcall(function()
        local b=cache.BlenderState
        if not b or not label(b.Recipe) or not count(b.Count) or b.Count<1 then return end
        local row={name=b.Recipe,count=b.Count}
        state.blender=row
        row.start=count(math.floor(b.StartTime))
        local seconds=secureCall(gameApi.Blender,b.Recipe).Time
        local elapsed=cache.PlaytimeAtLoad+(cache.OfflineProgressTime or 0)
            +(workspace:GetServerTimeNow()-cache.LoadTime)-b.StartTime
        if seconds>0 and elapsed>=0 then
            row.estimate=count(math.min(b.Count,math.floor(elapsed/seconds)))
            row.remaining=count(math.max(0,math.ceil(b.Count*seconds-elapsed)))
        end
    end)
    if includeGear then
    pcall(function()
        local shop={}
        for _,s in pairs(secureCall(gameApi.CyclingShopTools.GetCache)) do
            if #shop>=16 then return end
            if label(s.DisplayName) then
                local row={name=s.DisplayName,nextUpdate=count(s.NextUpdate)}
                local q=s.Packs and s.Packs[1] and s.Packs[1].Quality
                if type(q)=="number" and q>=0 and q<=1 then row.quality=math.round(q*10000) end
                local amounts={}
                for _,req in ipairs(s.Requirements or {}) do
                    if #amounts<8 and count(req.Amount) then table.insert(amounts,req.Amount) end
                end
                if #amounts>0 then row.requirements=amounts end
                table.insert(shop,row)
            end
        end
        table.sort(shop,function(a,b) return a.name<b.name end)
        if #shop>0 then gear.shop=shop end
    end)
    end
    if next(gear) then out.gear=gear end
    if next(state) then out.overview=state end
    return out
end
-- END W24 OBSERVER
