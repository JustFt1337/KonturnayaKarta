local function reference()
    local threadRegistry, v144, loop = {}
    local configSettings = {autofarm={enabled=true}}
    local t11, Humanoid, u28 = {CameraTools={}}, {Health=1}, true
    local u38, n1, built, HttpService, LocalPlayer, wait
    local errors=0
    local consoleLogger={error=function() errors+=1 end}
    local RunService={Heartbeat={Wait=function() return coroutine.yield("beat") end}}
    function threadRegistry:Add(_,fn) loop=coroutine.create(fn) end
    -- PINNED R6
    assert(coroutine.resume(loop))
    scheduler.Fallback=function(_,seed) return v144("mock",seed) end
    return scheduler,function()
        local ok,why=coroutine.resume(loop,true)
        assert(ok,why)
        return why
    end,t11.CameraTools,configSettings.autofarm,function() return errors end
end

local function engine()
    local beat, worker, camera, policy = {}, nil, {}, {enabled=true}
    function beat:Connect(fn) self.fire=fn return {Disconnect=function() self.fire=nil end} end
    local runtime=newRuntime(beat,{
        defer=function(fn)
            assert(not worker)
            worker=coroutine.create(fn)
            return worker
        end, cancel=coroutine.close,
    })
    local s=runtime.newPasses("neutral",{
        frozen=function() return camera.PlayerFrozen end,
        enabled=function() return policy.enabled end,
    })
    local function step()
        if not worker then assert(s:Request()) beat.fire() end
        local ok,why=coroutine.resume(worker)
        assert(ok,why)
        if coroutine.status(worker)=="dead" then
            worker=nil
            return "beat"
        end
        return why
    end
    return s,step,camera,policy,function() return s.diagnostics().counts.Failed end,runtime,beat
end

local function trace(factory)
    local s,step,camera,policy,errors,runtime=factory()
    local events,ctx,round={},s.context,0
    local function mark(name,c)
        assert(c==ctx)
        table.insert(events,table.concat({round,name,s.task1.name,s.task2 and s.task2.name or "-",
            s.status or "-",tostring(c.cancelled),tostring(c.cancelled2)},":"))
    end
    local seed={flag=true,nested={}}
    s:Add("menus",function(c) mark("menu",c) c.block=true end)
    s:Add("first",function(c) mark("first",c) return false end,true)
    s:Add("disabled",function(c) mark("disabled",c) end,false,"gate")
    s:Add("skip",function(c) mark("skip",c) end,false,nil,{"other","block"})
    s:Add("bad",function(c) mark("bad",c) error("test") end)
    s:Add("combococonut",function(c)
        mark("boundary",c)
        c.nested=c.nested or {}
        c.nested.seen=true
        s:Cancel("first",true,s.task2,"cancelled2")
        mark("flag",c)
        error("secondary")
    end,true,nil,{"flag"})
    s:Add("winner",function(c)
        mark("winner",c)
        if round==1 then return "farm" end
        if round==2 then
            assert(s:Fallback(seed))
            assert(c.flag and not c.block)
            mark("nested",c)
            return 0
        end
        if round==3 then
            coroutine.yield("wait")
            mark("resume",c)
            return c.cancelled
        end
        if round==4 then return "" end
        return false
    end)
    s:Add("aux",function(c)
        mark("aux",c)
        if c.nested then c.nested.seen=true end
        return "farm"
    end,true)
    s:Add("tail",function(c) mark("tail",c) end,true)
    assert(s.priority.winner==7 and s.fallback[1].priority==2)
    for i=1,7 do
        round=i
        camera.PlayerFrozen=i==5
        policy.enabled=i~=6
        if i==2 then s.tasks.gate=true end
        if i==3 then
            assert(step()=="wait")
            s:Cancel("tail",true,s.task1,"cancelled",true)
            assert(not ctx.cancelled and s.tasks.tail)
            s:Cancel("first",true,s.task1,"cancelled",false)
            assert(ctx.cancelled and not s.tasks.first)
        end
        assert(step()=="beat")
        if i==1 then assert(not ctx.block and s.status=="farm" and not s.task2) end
        if i==2 then assert(seed.nested.seen and s.status==nil) end
        assert(s.task1 and not s.task2)
    end
    assert(errors()==6)
    assert(s.task1.name=="winner" and not s.status)
    s.task1.priority=0
    s:Cancel("winner",false,s.task1,"cancelled",true)
    assert(not ctx.cancelled)
    s.task1.priority=s.priority.winner
    s:Cancel("winner",false,s.task1,"cancelled",true)
    assert(ctx.cancelled and not s.tasks.winner)
    if runtime then assert(runtime.destroy()) end
    return table.concat(events,"|")
end
local expected=trace(reference)
assert(trace(engine)==expected)
print("Pinned R6 trace matched",#expected)

do
    local s,_,_,_,_,r,beat=engine()
    local calls=0
    s:Add("one",function() calls+=1 end)
    local off=assert(s:Request())
    local duplicate,reason=s:Request()
    assert(not duplicate and reason=="Duplicate" and off())
    beat.fire()
    assert(calls==0 and r.snapshot().size==0)
    assert(r.destroy() and not s:Request())
end
do
    local s,step,_,_,_,r,beat=engine()
    local tail=0
    s:Add("pause",function(c) coroutine.yield("wait") assert(c.cancelled) end)
    s:Add("tail",function() tail+=1 end)
    local cancel=assert(s:Request(function() tail+=10 end))
    beat.fire()
    assert(step()=="wait" and cancel())
    for i=1,1000 do beat.fire() end
    assert(r.snapshot().workers["Pass:neutral"]=="Stopping" and not s:Request())
    assert(step()=="beat" and tail==0 and r.snapshot().size==0)
    assert(step()=="wait")
    assert(not cancel())
    local stale=beat.fire
    assert(r.destroy())
    stale()
    assert(r.snapshot().size==0 and not beat.fire and tail==0)
end

-- Vary readiness, external status gates and early exits without using game data.
local function sweep(factory)
    local s,step,camera,policy,errors,r=factory()
    local round,digest,count=0,0,0
    local function hit(i,c)
        digest=(digest*131+i+(c.x and 77 or 0)+(s.status and 101 or 0))%1000000007
        count+=1
        if (round+i)%13==0 then c.x=true end
        if (round+i)%43==0 then error("fault") end
        if (round*i)%17==2 then return "farm" end
        if (round+i)%29==0 then return true end
    end
    for i=1,36 do
        s:Add(i==1 and "menus" or i==20 and "combococonut" or tostring(i),
            function(c) return hit(i,c) end,i>18,i%3==0 and "g" or nil,i%4==0 and {"x"} or nil)
    end
    for i=1,1000 do
        round=i
        camera.PlayerFrozen=i%11==0
        policy.enabled=i%19~=0
        s.tasks.g=i%2==0
        step()
    end
    if r then r.destroy() end
    return digest,count,errors()
end
local a,b,c=sweep(reference)
local d,e,f=sweep(engine)
assert(a==d and b==e and c==f)
print("1000 passes matched",a,b,c)

do
    local s,step,_,_,_,r=engine()
    local selected,aux=0,0
    s:Add("only",function(c) aux+=1 selected=c.marker return true end,true)
    assert(step()=="beat" and aux==0) -- empty primary never triggers fallback
    local published
    assert(s:Request(function(ok) published=ok end,true,{marker=17}))
    assert(not r.newPasses("neutral"):Request())
    assert(r.snapshot().size==1)
    -- Closing before dispatch must drop both the callback and its publication.
    r.destroy()
    assert(not published and aux==0)
end
do
    local s,step,_,_,_,r,beat=engine()
    local selected,completed
    s:Add("only",function(c) selected=c.marker return true end,true)
    assert(s:Request(function(ok) completed=ok end,true,{marker=17}))
    beat.fire()
    assert(step()=="beat" and completed and selected==17)
    assert(s:Request(function() error("publish") end))
    beat.fire()
    assert(step()=="beat" and s.diagnostics().counts.Failed==1)
    assert(step()=="beat" and r.destroy())
end

local function measure(factory,label,n)
    collectgarbage("collect")
    local base=gcinfo()
    local s,step,_,_,_,r= factory()
    local probes,skips,selected=0,0,0
    local started
    local timings=table.create(4000)
    setmetatable(s.tasks,{__index=function() probes+=1 return false end})
    setmetatable(s.context,{__index=function() skips+=1 return true end})
    local function miss() error("gate failed") end
    for i=1,n do
        s:Add(tostring(i),miss,false,i%2==1 and "missing" or nil,{"skip"})
    end
    s:Add("hit",function()
        selected+=1
        timings[selected]=(os.clock()-started)*1e6
        return true
    end)
    collectgarbage("collect")
    local live=gcinfo()-base
    local peak,begin=gcinfo(),os.clock()
    for i=1,4000 do
        started=os.clock()
        step()
        peak=math.max(peak,gcinfo())
    end
    local elapsed=(os.clock()-begin)*1000
    assert(selected==4000 and probes+skips==n*4000)
    table.sort(timings)
    print(label,n,"checks",probes,skips,"us p50/p95/p99",timings[2000],timings[3800],timings[3960],
        "total ms, live/peak KiB",elapsed,live,peak-base)
    if r then r.destroy() end
end
for _,n in ipairs({0,64}) do
    measure(reference,"R6",n)
    measure(engine,"Core",n)
end
local function waiting(factory,label)
    local s,step,_,_,_,r,beat=factory()
    local hits=0
    s:Add("wait",function() hits+=1 coroutine.yield("stall") return true end)
    assert(step()=="stall")
    collectgarbage("collect")
    local base=gcinfo()
    local start=os.clock()
    for i=1,10000 do if beat then beat.fire() end end
    local ms=(os.clock()-start)*1000
    local delta=gcinfo()-base
    collectgarbage("collect")
    print(label,"wait ms, pre/post GC KiB, steps",ms,delta,gcinfo()-base,r and r.snapshot().metrics.steps-1 or 0)
    assert(hits==1 and step()=="beat")
    if r then r.destroy() end
end
waiting(reference,"R6")
waiting(engine,"Core")
