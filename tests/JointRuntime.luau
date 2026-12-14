-- Actual services on one signal. Each connection retains its own budget.
local live=0
local function signal()
    local s={handlers={}}
    function s:Connect(fn)
        live+=1
        self.handlers[fn]=true
        return {Disconnect=function()
            if self.handlers[fn] then live-=1 self.handlers[fn]=nil end
        end}
    end
    function s:Once(fn)
        local c
        c=self:Connect(function(...) c:Disconnect() fn(...) end)
        return c
    end
    function s:fire(...)
        for fn in pairs(self.handlers) do fn(...) end
    end
    return s
end
local beat=signal()
local time=0
local function clock() return time end
local function joint(mode)
    collectgarbage("collect")
    local initial=gcinfo()
    local samples,slots={},{}
    local draws,hits=0,0
    local services=newLocalServices(beat,function() hits+=1 end)
    local runtime
    if mode~="UI" then runtime=newRuntime(beat,{},clock) end
    if mode~="Runtime" then assert(services.start()) end
    local function draw() draws+=1 return "Completed" end
    local peak,over=initial,0
    for i=1,12000 do
        time+=1/64
        if mode~="Runtime" then
            for k=1,4 do assert(services.invalidate(i..":"..k,draw)) end
        end
        if runtime then
            for k=1,8 do local id=8*i+k slots[id]=true runtime.expire(slots,id,1/64) end
        end
        local t=os.clock()
        beat:fire(1/64)
        local dt=1000*(os.clock()-t)
        samples[i]=dt
        if dt>2 then over+=1 end
        peak=math.max(peak,gcinfo())
    end
    for i=1,200 do time+=1/64 beat:fire(1/64) end
    if mode~="Runtime" then assert(draws==48000 and hits>180) end
    if runtime then assert(runtime.snapshot().size==0 and not next(slots)) runtime.destroy() end
    assert(services.destroy() and live==0)
    table.sort(samples)
    print(mode,"ms p50 p95 p99 max >2ms peak KiB",samples[6000],samples[11400],samples[11880],samples[12000],over,peak-initial)
    samples,slots,runtime,services=nil,nil,nil,nil
    collectgarbage("collect")
    print("retained delta KiB",gcinfo()-initial)
end
for _,mode in ipairs({"UI","Runtime","Combined"}) do joint(mode) end

local pending={}
local task={
    spawn=function(fn)
        local co=coroutine.create(fn)
        assert(coroutine.resume(co))
        return co
    end,
    defer=function(fn)
        local co=coroutine.create(fn)
        table.insert(pending,co)
        return co
    end,
    cancel=coroutine.close,
}
local function flush()
    while #pending>0 do
        local co=table.remove(pending,1)
        if coroutine.status(co)~="dead" then assert(coroutine.resume(co)) end
    end
end
local ui={runtime=newRuntime(beat,task,clock),services=newLocalServices(beat,function() end)}
assert(ui.services.start())
local localPlayer={CharacterAdded=signal(),CharacterRemoving=signal()}
local farmState={}
local players={PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function() return {} end}
local game={Players=players}
local toggle
local antiLagFolder={AddSwitch=function(_,fn) toggle=fn end}
local threads,connections={list={}},{list={}}
-- MANAGERS
-- CHARACTER LIFETIME
-- VISIBILITY LIFETIME
local baseline=live
for i=1,1000 do
    local h={Name="Humanoid",Died=signal()}
    local c={ChildAdded=signal(),FindFirstChild=function() return nil end}
    localPlayer.Character=c
    localPlayer.CharacterAdded:fire(c)
    c.ChildAdded:fire(h)
    assert(live==baseline+1)
    local stale=next(h.Died.handlers)
    farmState.field=true
    h.Died:fire()
    assert(farmState.field==nil)
    localPlayer.CharacterRemoving:fire(c)
    farmState.field=true
    stale()
    assert(farmState.field and live==baseline)
    toggle(true)
    toggle(true)
    local p={CharacterAdded=signal(),Parent=players}
    players.PlayerAdded:fire(p)
    players.PlayerAdded:fire(p)
    assert(live==baseline+3)
    players.PlayerRemoving:fire(p)
    assert(live==baseline+2)
    toggle(false)
    assert(live==baseline)
    threads:Add(i,function() end)
    assert(not threads:Get(i))
end
threads:Add(1,function() coroutine.yield() end)
assert(coroutine.resume(threads:Get(1)) and not threads:Get(1))
do
    local lost, missed = 0, 0
    local previous
    for i=1,1000 do
        threads:Add("once",function()
            if threads:Get("once")~=coroutine.running() then missed=missed+1 end
        end)
        assert(not threads:Get("once"))
        threads:Add("repeat",function() coroutine.yield() end)
        if previous and coroutine.status(previous)~="dead" then lost=lost+1 end
        previous=threads:Get("repeat")
    end
    assert(lost==0 and missed==0 and threads:Cancel("repeat"))
    assert(coroutine.status(previous)=="dead" and not threads:Get("repeat"))
    threads:Add("nested",function()
        local ran=false
        threads:Add("nested",function() ran=true end)
        assert(not ran and threads:Get("nested")==coroutine.running())
        coroutine.yield()
        error("injected worker failure")
    end)
    local ok,err=coroutine.resume(threads:Get("nested"))
    assert(not ok and string.find(tostring(err),"injected worker failure") and not threads:Get("nested"))
    local cancel=task.cancel
    threads:Add("busy",function() coroutine.yield() end)
    local owner=threads:Get("busy")
    task.cancel=function() error("injected cancel failure") end
    threads:Add("busy",function() error("duplicate") end)
    assert(threads:Get("busy")==owner)
    task.cancel=cancel
    assert(threads:Cancel("busy"))
end
local fetches=0
local state={}
local function getUrl() return "mock" end
function game:HttpGet()
    fetches+=1
    if fetches==1 then error("injected") end
    return {}
end
local HttpService={JSONDecode=function(_,v) return v end}
local Instance={new=function()
    local event={waiters={}}
    function event:Wait() table.insert(self.waiters,coroutine.running()) coroutine.yield() end
    return {Event=event,Fire=function()
        for _,co in ipairs(event.waiters) do assert(coroutine.resume(co)) end
        table.clear(event.waiters)
    end,Destroy=function() end}
end}
-- CATALOG
assert(ui.runtime.own("catalog",closeCatalog))
for i=1,100 do prepareAmulets() end
assert(#pending==1)
flush()
assert(fetches==1 and not state.amulets)
local delivered=0
for i=1,12 do task.spawn(function() if amulets() then delivered+=1 end end) end
flush()
assert(delivered==12 and fetches==2)
state.amulets=nil
task.spawn(function() if amulets() then delivered+=1 end end)
local ScreenGui={Destroying=signal()}
ScreenGui.Destroying:Once(ui.runtime.destroy)
local tokenFilter={list={a=true}}
local function restorefunction() error("cleanup fault") end
local uiParts={{Destroy=function() error("bad part") end}}
local function stopMovement() error("missing character") end
local _G={}
localPlayer.Character=nil
local monsterSpawners,inventory,gameApi,buffs,tracked,cfg,toyUse,pathNodes,pathLinks,cannonLinks,jumpLinks,handlers,logger,mobileToggleButton
-- APPLICATION SHUTDOWN
toggle(true)
connections:Add("x",beat:Connect(function() end))
connections:Add("x",beat:Connect(function() end))
local runtime=ui.runtime
threads:Add("active",function() coroutine.yield() end)
local active=threads:Get("active")
ScreenGui.Destroying:fire()
assert(coroutine.status(active)=="dead")
threads:Add("late",function() error("late named start") end)
threads:Add(2,function() error("late numbered start") end)
flush()
connections:Add("late",beat:Connect(function() end))
assert(live==0 and not state and not ui and delivered==12 and fetches==2)
assert(not next(connections.list) and not next(threads.list) and runtime.snapshot().size==0)
print("Joint shutdown, catalog, connections and numbered threads OK")
