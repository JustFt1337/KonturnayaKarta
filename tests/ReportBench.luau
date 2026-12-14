-- One cycle every 16 simulated frames. Identical five-stage local transport.
local function heap() collectgarbage("collect") return gcinfo() end
local function run(kind)
    local time,beat,pending,hits=0,{},nil,0
    function beat:Connect(fn) self.fire=fn return {Disconnect=function() self.fire=nil end} end
    local tasks={defer=function(fn) pending=coroutine.create(fn) return pending end}
    local cost={}
    local function work()
        hits+=1
        for i=1,5 do coroutine.yield() end
        return true
    end
    local base=heap()
    local r=newRuntime(beat,tasks,function() return time end)
    local due=0
    if kind=="report" then r.report("bench",true,10,work)
    elseif kind=="poll" then r.background("bench","send",0,10,100,work,function() end)
    else
        pending=coroutine.create(function()
            while true do work() coroutine.yield("sleep") end
        end)
    end
    local peak,steady=base,0
    local start=os.clock()
    for i=1,32000 do
        time=i
        local t=os.clock()
        beat.fire()
        if pending and time>=due then
            local ok,v=coroutine.resume(pending)
            assert(ok)
            if v=="sleep" then due=time+10
            elseif coroutine.status(pending)=="dead" then pending=nil end
        end
        cost[i]=(os.clock()-t)*1e6
        peak=math.max(peak,gcinfo())
        if i==16000 then steady=heap()-base end
    end
    local total=os.clock()-start
    local steps=r.snapshot().metrics.steps
    r.destroy()
    if pending then coroutine.close(pending) pending=nil end
    table.sort(cost)
    print(kind,"cycles, steps, total ms, us/frame p50/95/99, peak/steady KiB",hits,steps,total*1000,cost[16000],cost[30400],cost[31680],peak-base,steady)
    cost,r=nil,nil
    print("post-GC delta",heap()-base)
end
for _,kind in ipairs({"loop","poll","report"}) do run(kind) end
local time,beat=0,{}
function beat:Connect(fn) self.fire=fn return {Disconnect=function() self.fire=nil end} end
local r=newRuntime(beat,{},function() return time end)
local function heap() collectgarbage("collect") return gcinfo() end
local base=heap()
local slots,frames={},{}
local lag, samples={},{}
local function observe(frame)
    for k,i in pairs(samples) do
        if not slots[k] then
            table.insert(lag,(frame-i)*1000/60)
            samples[k]=nil
        end
    end
end
local peak=base
for i=1,600 do
    local start=os.clock()
    for j=1,96 do local k=i*100+j slots[k]=true r.expire(slots,k,0) end
    time+=1/60
    beat.fire()
    samples[i*100+48]=i
    observe(i)
    frames[i]=(os.clock()-start)*1000
    peak=math.max(peak,gcinfo())
    if i%200==0 then print(i,heap()-base,r.snapshot().size) end
end
table.sort(frames)
print("peak delta, ms",peak-base,frames[300],frames[570],frames[594])
local n=0
while next(slots) and n<4000 do n+=1 time+=1/60 beat.fire() observe(600+n) end
table.sort(lag)
print("expiry lag ms",#lag,lag[300],lag[570],lag[594])
print("drain",n,r.snapshot().size,heap()-base)
r.destroy()
r,slots,frames,lag,samples=nil,nil,nil,nil,nil
print("after",heap()-base)
