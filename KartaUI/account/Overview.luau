-- BEGIN W24 OBSERVER
-- Reuse account activity events, independent of webhook settings.
local previousActivity=ui.ObserveActivity
local observedPhase,phaseAt
ui.ObserveActivity=function(kind,...)
    observedPhase=({[1]="gather",[2]="convert",[3]="other"})[kind]
    phaseAt=os.clock()
    if previousActivity then return previousActivity(kind,...) end
end
ui.readActivity=function()
    local phase=phaseAt and os.clock()-phaseAt<=45 and observedPhase or nil
    local levels={}
    for _,key in {"haste","focus","redboost","blueboost","whiteboost","inspire","bombcombo","balloonaura",
        "melody","bear","babylove","jbshare","guiding","honeymark","pollenmark","festivemark"} do
        local tile=buffs.Graph and buffs.Graph[key]
        if tile and tile.Parent then
            local text=tile.Text
            local level=tonumber(text:match("^x?(%d+)$")) or (text=="" and 1)
            if level and level<=10000 then levels[key]=level end
        end
    end
    return phase,next(levels) and levels or nil
end
ui.transferKind=function()
    if state.serverHopTransfer or state.serverHopActive then return "server_hop" end
    if state.disconnect then return nil end
    return "teleport"
end
if state then state.markTelemetry=function(kind)
    if ui.markTelemetry then ui.markTelemetry(kind) end
end end
ui.readOverview = function(includeGear,decimal)
    local warning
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
            if type(key)=="string" and #key<=48 and key:match("^[%w_%-]+$") then
                local amount=decimal(value)
                if amount then
                    n+=1
                    if n>512 then warning="Stock item limit" return end
                    items[key]=amount
                else warning="Stock quantity unavailable" end
            end
        end
        if n>0 or next(cache.Eggs)==nil then out.stock=items end
    end)
    if includeGear then
    pcall(function()
        local values,n={},0
        for pool,value in pairs(cache.Totals.QuestPoolCounts or {}) do
            if label(pool) and count(value) then
                n+=1
                if n>47 then warning="Quest pool limit" return end
                values[pool]=value
            end
        end
        if count(cache.Totals.DBQuests) then values["Dapper Bear"]=cache.Totals.DBQuests end
        -- A completed fixed-chain entry is evidence only for that named quest.
        -- Never count an active task or fold repeatable pools into a chain.
        if questData and cache.Quests and type(cache.Quests.Completed)=="table" then
            local completed={}
            for _,name in ipairs(cache.Quests.Completed) do completed[name]=true end
            for _,npc in ipairs({"Black Bear","Mother Bear","Panda Bear","Science Bear","Dapper Bear","Spirit Bear"}) do
                local chain=questData[(npc:lower():gsub(" ",""))]
                if not values[npc] and type(chain)=="table" then
                    local total=0
                    for _,name in ipairs(chain) do if completed[name] then total+=1 end end
                    if total>0 and n<47 then values[npc]=total n+=1 end
                end
            end
        end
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
                        if #mods<16 and #line<=100 and not line:find("%c") then table.insert(mods,line) else warning="Amulet line limit" end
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
            if #shop>=16 then warning="Shop offer limit" return end
            if label(s.DisplayName) then
                local row={name=s.DisplayName}
                if type(s.NextUpdate)=="number" then row.nextUpdate=count(math.floor(s.NextUpdate)) end
                -- Mirror the existing read-only eligibility checks. No purchase event.
                local ok,eligible=pcall(function()
                    if not count(s.CycleCount) or not count(s.CycleLimit) then return nil end
                    if s.CycleCount>=s.CycleLimit then return false end
                    if type(s.Cost)~="table" or #s.Cost>12 then return nil end
                    for _,cost in ipairs(s.Cost) do
                        if cost.Category=="Honey" then
                            local balance=localPlayer.CoreStats.Honey.Value
                            if balance>=9007199254740992 or cost.Amount>=9007199254740992 then return nil end
                            if balance<cost.Amount then return false end
                        else
                            local has=secureCall(gameApi.ItemPackages.PlayerHas,cost,cache)
                            if has==false then return false elseif has~=true then return nil end
                        end
                    end
                    if s.Requirements and #s.Requirements>8 then return nil end
                    for _,req in ipairs(s.Requirements or {}) do
                        local meets=secureCall(gameApi.StatReqs,cache,req)
                        if meets~=true then
                            if meets==false then return false end
                            return nil
                        end
                    end
                    return true
                end)
                if ok and type(eligible)=="boolean" then row.eligible=eligible end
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
    return out,warning
end
-- END W24 OBSERVER
