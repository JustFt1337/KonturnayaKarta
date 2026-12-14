-- Neutral slot expiry. Linear control is a compact scan, not the Atlas executable.
local frames, n = 4096, 2048
local function run(indexed, spread)
    collectgarbage("collect")
    local initial=gcinfo()
    local t, probes=0,0
    local beat={}
    function beat:Connect(fn) self.fire=fn return {Disconnect=function() end} end
    local runtime=indexed and newRuntime(beat,{},function() return t end)
    local list,slots={},{}
    local start=os.clock()
    for i=1,n do
        slots[i]=true
        local due=(i-1)%spread+1
        if indexed then runtime.expire(slots,i,due)
        else table.insert(list,{due=due,key=i}) end
    end
    local build=os.clock()-start
    collectgarbage("collect")
    local heap=gcinfo()-initial
    local last=0
    start=os.clock()
    for frame=1,frames do
        t=frame
        if indexed then beat.fire()
        else
            for i=#list,1,-1 do
                probes+=1
                local job=list[i]
                if t>=job.due then
                    slots[job.key]=nil
                    list[i]=list[#list]
                    list[#list]=nil
                end
            end
        end
        if last==0 and frame>=spread and not next(slots) then last=frame end
    end
    local cost=os.clock()-start
    assert(last>0 and not next(slots))
    if runtime then assert(runtime.snapshot().size==0) runtime.destroy() end
    print(indexed and "KartaCore" or "linear",spread,build*1000,cost*1000,heap,probes,last)
end
print("method spread build_ms loop_ms live_KiB linear_checks last_frame")
for round=1,3 do
    for _,spread in ipairs({2048,1}) do
        run(round%2==1,spread)
        run(round%2~=1,spread)
    end
end
