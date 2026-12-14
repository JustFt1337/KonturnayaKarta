local Scheduler = require("../src/Scheduler")
local function exercise(seed)
    local q = Scheduler.new(16, {maxJobs=128, maxTimers=16, maxSteps=8})
    local rng, calls, accepted, handles = seed, 0, 0, {}
    local function random(n)
        rng = rng * 16807 % 2147483647
        return rng % n
    end
    for frame=1,10000 do
        for _=1,12 do
            local id = random(200)+1
            local name = tostring(id)
            if random(5)==0 then
                if handles[id] then handles[id]() end
            else
                local key = "r"..random(32)
                local remaining = random(3)
                local fails = random(20)==0
                local h, reason = q.enqueue(name,random(10),frame+random(60),function()
                    calls += 1
                    if remaining>0 then remaining -= 1 return "Pending" end
                    if fails then error("seeded",0) end
                    return "Completed"
                end,{resources={key},delay=random(3),waitFor=if random(8)==0 then "open" else nil})
                if h then
                    if handles[id] then assert(not handles[id]()) end
                    handles[id] = h
                    accepted += 1
                else
                    assert(reason=="Full" or reason=="Duplicate")
                end
            end
        end
        if random(4)==0 then q.signal("open") end
        assert(q.frame(frame)<=8)
        if frame%100==0 then
            local s = q.snapshot()
            assert(s.size==#s.active and accepted==s.size+s.log.total)
            local live = {}
            for _,name in ipairs(s.active) do assert(not live[name]) live[name]=true end
            for _,name in pairs(s.owners) do assert(live[name] and not s.waiting[name]) end
            for name,wait in pairs(s.waiting) do
                assert(live[name])
                for _,prev in pairs(wait.behind) do assert(live[prev]) end
            end
        end
    end
    q.close()
    local s=q.snapshot()
    assert(s.size==0 and not next(s.waiting) and not next(s.owners))
    assert(s.log.total==accepted and s.metrics.steps==calls and #s.log.events==16)
    for _,h in pairs(handles) do assert(not h()) end
    print(seed, calls, accepted, s.log.counts.Timeout, s.metrics.conflicts)
    return calls
end
assert(exercise(17)+exercise(1337)+exercise(20261214)>=100000)

local q = Scheduler.new(4)
local done = false
q.enqueue("owner",-10,10001,function() return "Pending" end,{resources={"x"}})
q.enqueue("urgent",99,nil,function() done=true return "Completed" end,{resources={"x"}})
for n=1,10000 do assert(q.frame(n)==1) end
assert(not done and q.snapshot().waiting.urgent.seconds==10000)
assert(q.frame(10001)==1 and done and q.snapshot().size==0)
print("Soak: pending owner released by deadline")
