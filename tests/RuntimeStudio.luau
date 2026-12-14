-- Run only in an empty Studio Play session. No application bootstrap or network.
local function checkThreads()
    local threads={list={}}
    -- INSERT THREAD MANAGER
    local hb=game:GetService("RunService").Heartbeat
    local started,finished,late=0,0,0
    local function waitFrame()
        started+=1
        hb:Wait()
        finished+=1
    end
    for i=1,100 do threads:Add("same",waitFrame) end
    hb:Wait()
    hb:Wait()
    assert(started==100 and finished==1 and not threads:Get("same"))
    threads:Add("stop",waitFrame)
    threads:Add(1,waitFrame)
    threads:CancelAll()
    threads:Add("late",function() late+=1 end)
    hb:Wait()
    hb:Wait()
    assert(started==102 and finished==1 and late==0 and not next(threads.list))
    return {started=started,finished=finished,late=late}
end
local function smoke()
local hb=game:GetService("RunService").Heartbeat
local count, launches, writes, frames=0,0,0,0
local r=newRuntime(hb,task)
local stop=assert(r.background("test","mock",0,10,5,function(alive)
    launches+=1
    for i=1,5 do hb:Wait() end
    return 17
end,function(v) assert(v==17) writes+=1 end))
local sample=assert(r.every("sample",0.001,function() count+=1 end))
local bucket={a=true}
r.expire(bucket,"a",0.04)
for i=1,12 do hb:Wait() frames+=1 end
local slow=assert(r.background("slow","mock",0,10,5,function(alive)
    for i=1,4 do hb:Wait() end
    return 42
end,function(v) writes+=10 end))
hb:Wait() hb:Wait()
slow()
for i=1,7 do hb:Wait() end
local s=r.snapshot()
r.destroy()
local before=count
hb:Wait() hb:Wait()
return {frames=frames, samples=count, starts=launches,writes=writes,expired=bucket.a==nil,stale=count-before,remaining=r.snapshot().size,overruns=s.metrics.overruns}
end
local function compare()
local hb=game:GetService("RunService").Heartbeat
local function run(modern)
    local r=modern and newRuntime(hb,task)
    local list,bucket,due,lag={},{},{},{}
    local cost=0
    for wave=1,20 do
        hb:Wait()
        local start=os.clock()
        for i=1,20 do
            local k=20*(wave-1)+i
            bucket[k]=true
            due[k]=os.clock()+0.08
            if modern then
                r.expire(bucket,k,0.08)
            else
                list[k]=task.delay(0.08,function() bucket[k]=nil end)
            end
        end
        cost+=os.clock()-start
        for k,t in pairs(due) do
            if not bucket[k] then table.insert(lag,1000*(os.clock()-t)) due[k]=nil end
        end
    end
    for i=1,30 do
        hb:Wait()
        for k,t in pairs(due) do
            if not bucket[k] then table.insert(lag,1000*(os.clock()-t)) due[k]=nil end
        end
        if not next(due) then break end
    end
    table.sort(lag)
    local s=r and r.snapshot()
    if r then r.destroy() end
    return {modern=modern,total=#lag,retained=s and s.size or #list,admissionMs=1000*cost,
        p50=lag[200],p95=lag[380],min=lag[1],max=lag[400],overruns=s and s.metrics.overruns}
end
return {run(false),run(true),run(true),run(false)}
end
local result=smoke()
assert(result.starts==1 and result.writes==1 and result.samples>0)
assert(result.remaining==0 and result.stale==0 and result.expired)
return {threads=checkThreads(),smoke=result,comparison=compare()}
