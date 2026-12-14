-- CLI only. The runner wraps q.frame to measure its inclusive time.
local signal = {live=0}
function signal:Connect(fn)
    assert(self.live == 0)
    self.live, self.fire = 1, fn
    return {Disconnect=function() self.live, self.fire=0,nil end}
end
local hits, frames = 0, 280000
local function sample() hits += 1 end
local page = {ticket=1, refreshPeriod=0.5, refreshName="Overview", refreshLocal=sample}
local service = newLocalServices(signal, sample, function() return page end)
local function memory()
    collectgarbage("collect")
    return gcinfo()
end
local weak=setmetatable({}, {__mode="v"})
for i=1,1000 do
    assert(service.start())
    weak[i]=signal.fire
    signal.fire(1)
    assert(service.snapshot().live==3)
    assert(service.stop() and signal.live==0 and service.snapshot().live==0)
end
memory()
assert(not next(weak))
print("1000 cycles, no retained callbacks",gcinfo())
local dt={0.016,0.008,0.032,0.1,0.25,0.5,1.1}
local outer, overhead = table.create(frames,0),table.create(frames,0)
frameTimes=table.create(frames,0)
assert(service.start())
local base=memory()
local peak=base
for i=1,frames do
    sampleIndex=i
    local start=os.clock()
    signal.fire(dt[i%7+1])
    outer[i]=(os.clock()-start)*1000
    overhead[i]=outer[i]-frameTimes[i]
    if i%100==0 then peak=math.max(peak,gcinfo()) end
    if i%70000==0 then print("frame, post-GC KiB",i,memory()) end
end
local state=service.snapshot()
local m=state.queue.metrics
print("baseline/peak KiB",base,peak,"steps",m.steps,"max delay ms",m.maxWait*1000,"overruns",m.overruns,"timeStops",m.timeStops)
assert(state.live==3 and signal.live==1 and state.queue.size==2 and #state.queue.log.events==32)
assert(m.steps>100000 and state.queue.log.counts.Failed==0)
assert(service.destroy() and signal.live==0 and service.snapshot().live==0)
local function stats(label,a)
    table.sort(a)
    local total,over=0,0
    for _,v in ipairs(a) do total+=v if v>2 then over+=1 end end
    print(string.format("%s ms avg %.6f p50 %.6f p95 %.6f p99 %.6f max %.6f >2ms %d",
        label,total/frames,a[frames*0.5],a[frames*0.95],a[frames*0.99],a[frames],over))
end
stats("scheduler",frameTimes)
stats("full",outer)
stats("outside",overhead)
