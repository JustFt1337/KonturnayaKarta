local tickTime,signal,pending,notices=0,{},{},0
function signal:Connect(fn)
    self.fire=fn
    return {Disconnect=function() self.fire=nil end}
end
local driver={defer=function(fn)
    local co=coroutine.create(fn)
    table.insert(pending,co)
    return co
end,cancel=coroutine.close}
local function step(dt)
    tickTime+=dt
    signal.fire()
    local co=table.remove(pending,1)
    if co then
        local ok,err=coroutine.resume(co)
        assert(ok,err)
        if coroutine.status(co)~="dead" then table.insert(pending,co) end
    end
end
local function start() return newRuntime(signal,driver,function() return tickTime end) end
local r=start()
local ui={runtime=r}
local cfg={webhook={dashboard=true,key="test"}}
local state={honeyatstart=10}
local localPlayer={Name="Mock",UserId=42,CoreStats={Honey={Value=100},Pollen={Value=3},Capacity={Value=10}}}
local inventory={start={A=1},Fetch=function() return {A=3} end}
local buffs={Graph={},Nectar={}}
local tracked={planters={}}
local gameApi={}
local function secureCall() return nil end
local function deepCopy(t)
    if type(t)~="table" then return t end
    local out={}
    for k,v in pairs(t) do out[k]=deepCopy(v) end
    return out
end
local calls,mode={},nil
local HttpService={JSONEncode=function(_,v) return v end}
local function http_request(req)
    table.insert(calls,req)
    if mode=="hang" then coroutine.yield() end
    if mode=="throw" then error("synthetic transport error") end
    if mode=="switch" then cfg.webhook.key="replacement" end
    if mode=="missing" and req.Method=="GET" then return {StatusCode=404} end
    if mode=="denied" then return {StatusCode=403} end
    return {Success=true,StatusCode=204}
end
local threads,threadCount={list={}},0
local task={spawn=function(fn)
    local co=coroutine.create(fn)
    assert(coroutine.resume(co))
    return co
end}
-- INSERT REPORT CODE
for i=1,1000 do reporting.logs({{content="mock"}}) end
assert(next(threads.list)==nil and #calls==1000 and calls[1].Body.logs[1].content=="mock")
mode="hang"
reporting.logs({})
reporting.logs({})
assert(threads.list[1001] and threads.list[1002])
assert(coroutine.resume(threads.list[1002]) and threads.list[1001])
assert(coroutine.resume(threads.list[1001]) and next(threads.list)==nil)
mode="throw"
reporting.logs({})
assert(next(threads.list)==nil)
local beforeClose=#calls
threads:CancelAll()
local saved=cfg
cfg=nil
reporting.logs({})
cfg=saved
assert(#calls==beforeClose and not next(threads.list))
table.clear(calls)
mode=nil
reporting.macroPayload=function() return {honey=100} end
reporting.hivePayload=function() return {slots={}} end
reporting.stickerPayload=function() return {stickers={}} end
local function enable(on) return r.report("dashboard",on,240,reporting.SendDashboard) end
assert(enable(true) and not enable(true))
mode="hang"
step(0)
assert(#calls==1 and r.snapshot().workers.dashboard=="Running")
local before=r.snapshot().metrics.steps
for i=1,1000 do tickTime+=1 signal.fire() end
assert(r.snapshot().metrics.steps==before)
for i=1,100 do enable(false) enable(true) end
assert(r.snapshot().workers.dashboard=="Stopping" and r.snapshot().size==0)
step(0)
assert(#calls==1)
mode="missing"
step(0)
assert(#calls==7 and calls[3].Body.roblox_account_name=="Mock")
for i,path in ipairs({"macro-stats","inventory","hive-state","sticker-index"}) do
    local req=calls[i+3]
    assert(req.Method=="POST" and req.Url=="https://api.gumtune.net/"..path)
    assert(req.Headers["X-API-Key"]=="test" and req.Headers["Content-Type"]=="application/json")
end
assert(calls[5].Body.changes.A==2 and calls[5].Body.roblox_account_id=="42")
step(239)
assert(#calls==7)
for _,failure in ipairs({"throw","denied","throw","throw","throw","switch"}) do
    mode=failure
    local n=#calls
    step(240)
    assert(#calls==n+1)
end
mode=nil
step(240)
assert(#calls==18 and calls[18].Headers["X-API-Key"]=="replacement")
enable(false)
assert(r.snapshot().size==0)
reporting:GraphStart(true)
local graph=reporting.graph
reporting:GraphStart(true)
assert(reporting.graph==graph)
step(0)
assert(graph.backpack_values["0"]==30 or graph.backpack_values["1"]==30)
reporting.hourstart=os.time()-3601
reporting.start=reporting.hourstart
step(1)
assert(#calls==19 and calls[19].Url=="https://api.gumtune.net/graph")
assert(calls[19].Body.roblox_account_id=="42" and calls[19].Body.honey_12h["180"]==100)
assert(reporting.graph~=graph)
step(1)
assert(#calls==19)
reporting:GraphStart(false)
mode="hang"
enable(true)
step(0)
local stale=signal.fire
r.destroy()
stale()
assert(r.snapshot().size==0 and next(r.snapshot().workers)==nil and coroutine.status(table.remove(pending))=="dead")
print("Reports: transport, cancellation, rapid restart, recovery and hourly rotation OK")

r=start()
local slots={}
for i=1,5000 do slots[i]=1 r.expire(slots,i,1) end
assert(r.snapshot().expirations==5000 and r.snapshot().size<4200)
for i=4097,5000 do
    if i%2==0 then r.forget(slots,i) slots[i]=nil
    else slots[i]=2 r.expire(slots,i,2) end
end
for i=1,300 do step(i==1 and 1 or 0) end
assert(r.snapshot().expirations==452)
for i=4097,5000,2 do assert(slots[i]==2) end
for i=1,300 do step(0.01) end
assert(not next(slots) and r.snapshot().size==0)
for i=1,6000 do slots[i]=true r.expire(slots,i,99) end
r.destroy()
assert(r.snapshot().expirations==0 and r.snapshot().size==0)
print("Overload: grouped cancellation, renewal and destruction OK")
