-- Uses the embedded release factories and deterministic substitutes for engine services.
local time, live, signal, pending = 0, 0, {}, {}
function signal:Connect(fn)
    assert(live == 0)
    live += 1
    self.fire = fn
    return {Disconnect=function() live -= 1 end}
end
local tasks = {
    defer=function(fn)
        local thread = coroutine.create(fn)
        table.insert(pending, thread)
        return thread
    end,
    cancel=coroutine.close,
}
local function start()
    return newRuntime(signal, tasks, function() return time end)
end
local function advance(dt)
    time += dt
    signal.fire(dt)
end
local function resume()
    local co = table.remove(pending, 1)
    assert(coroutine.resume(co))
    if coroutine.status(co) ~= "dead" then table.insert(pending,co) end
end

local r = start()
local data, pair = {a=1}, {a=2}
time += 0.75
r.expire(data, "a", 1, pair)
advance(0.5)
assert(data.a == 1, "early expiration between heartbeats")
data.a = 3
r.expire(data, "a", 2, pair)
advance(1)
assert(data.a == 3 and pair.a == 2 and r.snapshot().size == 1)
advance(1)
assert(not data.a and not pair.a)
data.b = {}
r.expire(data, "b", -1)
data.b = {}
advance(0.25)
assert(data.b)
r.expire(data, "b", 1)
r.forget(data, "b")
advance(2)
assert(data.b and r.snapshot().size == 0)
local f = {T=2, Dark=true}
data.f = f
r.expire(data,"f",2,nil,true)
r.flame(data,"f",f)
advance(1)
assert(f.T==1 and f.Size==1.4)
advance(1)
assert(data.f==f)
f.T=3
r.expire(data,"f",3)
advance(1)
assert(f.T==2)
advance(2)
advance(1)
assert(not data.f and r.snapshot().size==0)

local starts, writes, beats = 0, 0, 0
local function work(alive)
    starts += 1
    coroutine.yield()
    return alive() and 19 or -1
end
local function publish(v) assert(v==19) writes += 1 end
local cancel = assert(r.background("first","db",0,10,5,work,publish))
local duplicate, reason = r.background("first","db",0,10,5,work,publish)
assert(not duplicate and reason=="Duplicate")
local second = assert(r.background("second","db",0,10,5,work,publish))
local beat = assert(r.every("pulse",0.125,function() beats+=1 end))
local waiting = assert(r.background("waiting","db",0,10,5,work,publish))
assert(waiting() and not waiting())
advance(0.125)
assert(#pending==1 and r.snapshot().owners.db=="first")
resume()
assert(cancel() and not cancel())
advance(0.125)
assert(#pending==1 and r.snapshot().owners.db=="first" and starts==1)
resume()
advance(0.125)
advance(0.125)
assert(writes==0 and #pending==1 and r.snapshot().owners.db=="second")
resume()
advance(0.125)
resume()
advance(0.125)
assert(second() and beat() and writes==1 and starts==2 and beats==6)
local timed = assert(r.background("timeout","db",0,1,1,work,publish))
advance(0)
resume()
advance(2)
assert(r.snapshot().owners.db=="timeout")
resume()
advance(0)
assert(timed() and writes==1 and r.snapshot().log.counts.Failed==1)
local attempts=0
local retry=assert(r.background("retry","db",0,1,5,function()
    attempts+=1
    if attempts==1 then error("injected") end
    return 19
end,publish))
for i=1,2 do advance(1) resume() advance(0) end
assert(retry() and writes==2 and r.snapshot().metrics.retries==2)
local stale=signal.fire
assert(r.background("shutdown","db",0,1,5,work,publish))
advance(0)
resume()
assert(r.destroy() and r.destroy() and live==0)
assert(coroutine.status(table.remove(pending))=="dead" and r.snapshot().size==0)
for i=1,1000 do
    r=start()
    stale(1)
    assert(r.snapshot().size==0 and live==1)
    stale=signal.fire
    r.destroy()
end
assert(live==0 and #pending==0 and writes==2)
print("Runtime: leases, cancellation, retry, timeout, 1000 lifetimes OK")

r=start()
local ui={runtime=r}
local state={}
local pollen,honey={Value=1},{Value=0}
local core={Pollen=pollen,Honey=honey}
local character={HumanoidRootPart={Position="Mock"}}
local localPlayer={CoreStats=core,Character=character}
local function find(self,name) return self[name] end
core.FindFirstChild,character.FindFirstChild,localPlayer.FindFirstChild=find,find,find
local function getFieldAt(pos) return {Name=pos} end
-- INSERT FIELD SAMPLER
localPlayer.Character=nil
pollen.Value=51
advance(0.25)
localPlayer.Character=character
advance(0.25)
assert(state.fieldFarmStats.Mock.Pollen==50)
pollen.Value=0
honey.Value=100
advance(0.25)
assert(state.fieldFarmStats.Mock.Honey==100 and state.honeySourceStats.Conversion==100)
local workspace={ServerTime={Value=42}}
local formatTime, formatNumber=tostring,tostring
local uptimeLabel,serverUptimeLabel,sessionHoneyLabel,honeyPerHourLabel={},{},{},{}
local overviewPlanters,overviewNectars={},{}
local tracked={planters={"One","Two"}}
local function planterTimeLeft(p) return p end
local planter1Label,planter2Label,planter3Label={},{},{}
state.start,state.honeyatstart=os.clock()-5,25
-- INSERT Stats
-- INSERT PlanterStats
advance(1)
assert(sessionHoneyLabel.Text=="75" and serverUptimeLabel.Text=="42" and not planter1Label.Text)
advance(2)
assert(planter1Label.Text=="One" and planter2Label.Text=="Two" and planter3Label.Text=="Planter 3: 0?")
local monsterSpawners={CoconutCrab=1,TunnelBear=2,StumpSnail=3,["King Beetle Cave"]=4,["Commando Chick"]=5}
local commandoLabel,crabLabel,tunnelBearLabel,kingBeetleLabel,snailLabel={},{},{},{},{}
local function mobCooldown(n, asText, alive)
    assert(alive() and asText)
    coroutine.yield()
    return n==5 and "1m" or nil
end
-- INSERT BOSS SAMPLER
advance(5)
assert(#pending==0)
advance(1)
for i=1,6 do resume() advance(0.125) end
assert(commandoLabel.Text=="Commando Chick: 1m" and snailLabel.Text=="Stump Snail: ✅")
assert(r.destroy())
print("Runtime: actual field deltas and yielding boss reads OK")

r=start()
local slots={}
for i=1,4096 do
    slots[i]=true
    r.expire(slots,i,1)
end
advance(1)
assert(r.snapshot().size>=4032)
for i=1,500 do
    if not next(slots) then break end
    advance(0.015625)
end
assert(r.snapshot().size==0 and not next(slots))
local function heap() collectgarbage("collect") return gcinfo() end
local initial=heap()
local timings={}
for i=1,20000 do
    local startTime=os.clock()
    for k=1,8 do
        slots[k]=i
        r.expire(slots,k,0.015625)
    end
    advance(0.015625)
    timings[i]=(os.clock()-startTime)*1000
end
for i=1,100 do advance(0.015625) end
table.sort(timings)
print("Runtime 160k expirations, ms p50/p95/p99",timings[10000],timings[19000],timings[19800])
timings=nil
local final=heap()
print("Runtime post-GC KiB before/after",initial,final)
assert(not next(slots) and r.snapshot().size==0 and final-initial < 1024)
assert(r.destroy() and live==0)
