-- Fixture-only: no real account, filesystem, native network or game.
local T=moduleFor({}, {clock=function() return 0 end})
local function setup()
    local n=0
    local m=T.manualReports(function() n+=1 return string.format("%032x",n) end)
    local d={}
    assert(not m.begin(0,d,false,"disconnect") and n==0)
    m.on(d)
    return m,d
end
local function perm(m,d,now,reason)
    local r=m.begin(now,d,false,reason)
    assert(r and r.op=="diagnostic-permissions" and r.body.schema==1)
    return r
end
local function body(m,d,p,now,rev)
    local b=m.finish(now,p,d,false,{diagnostics=true,rev=rev})
    assert(b and b.op=="incidents")
    local count=0
    for _ in b.body do count+=1 end
    assert(count==4 and b.body.schema==1 and b.body.rev==rev and #b.body.id==32)
    return b
end
do
    local m,d=setup()
    m.on(d)
    local p=perm(m,d,0,"unknown")
    assert(not m.begin(0,d,false,"kick"))
    local b=body(m,d,p,1,7)
    assert(b.body.reason=="unknown")
    m.finish(2,b,d,false,nil,"network")
    assert(not m.begin(3,d,false,"kick"))
    local p2=perm(m,d,4,nil)
    local b2=body(m,d,p2,4,7)
    assert(b2.body==b.body)
    assert(not m.finish(5,b,d,false,{ok=true}) and m.current(5,b2,d,false))
    m.finish(6,b2,d,false,{ok=true})
    assert(m.state=="Server accepted manual report" and not m.begin(7,d,false,nil))
end
do
    local m,d=setup()
    local p=perm(m,d,0,"disconnect")
    local b=body(m,d,p,1,1)
    m.check(14,d,false)
    assert(not m.current(14,b,d,false))
    local retry=perm(m,d,15,nil)
    assert(not m.finish(16,retry,d,false,{diagnostics=true,rev=2}) and not m.enabled)
    m.on(d)
    assert(not m.finish(16,p,d,false,{diagnostics=true,rev=1}) and not m.begin(17,d,false,nil))
    local changed=perm(m,d,20,"unknown")
    assert(not m.finish(21,changed,{},false,{diagnostics=true,rev=1}) and not m.enabled)
end
do
    local m,d=setup()
    local p=perm(m,d,0,"kick")
    local b=body(m,d,p,0,1)
    -- A temporary access pause cannot send. An explicit retry is allowed
    -- only on the same binding and revision after access is available.
    m.check(1,nil,true)
    assert(not m.current(1,b,nil,true))
    local p2=perm(m,d,3,nil)
    local b2=body(m,d,p2,3,1)
    assert(b2.body==b.body)
    m.finish(4,b2,d,false,nil,"rate")
    assert(not m.begin(20,d,false,nil))
    local p3=perm(m,d,64,nil)
    local b3=body(m,d,p3,64,1)
    assert(b3.body==b.body)
    m.finish(65,b3,d,false,{ok=false})
    assert(not m.begin(66,d,false,nil) and m.state=="Retry limit · discard locally")
    m.discard(70)
    m.discard(76) -- outside the first confirmation window; not yet cleared
    assert(m.state=="Press Discard again within 5s")
    m.discard(77)
    assert(m.state=="Cleared locally · cannot unsend" and not m.begin(78,d,false,nil))
    local nextP=perm(m,d,80,"kick")
    local nextB=body(m,d,nextP,80,1)
    assert(nextB.body.id~=b.body.id)
    m.check(260,d,false)
    assert(not m.begin(261,d,false,nil))
end
do
    local m,d=setup()
    local p=perm(m,d,0,"unknown")
    m.discard(1) m.discard(2)
    assert(not m.finish(3,p,d,false,{diagnostics=true,rev=1}) and not m.begin(3,d,false,nil))
    for _,bad in {{diagnostics="true",rev=1},{diagnostics=true,rev=-1},{diagnostics=true,rev=0.5},
            {diagnostics=true,rev=2147483648},{diagnostics=false,rev=1}} do
        m.on(d)
        local req=perm(m,d,5,"disconnect")
        assert(not m.finish(6,req,d,false,bad) and not m.enabled)
    end
    m.on(d)
    assert(not m.begin(10,d,false,"unclean_shutdown"))
    local gen=T.manualReports(function() return "not-a-guid" end)
    gen.on(d)
    assert(not gen.finish(1,perm(gen,d,0,"unknown"),d,false,{diagnostics=true,rev=1}))
end
-- Exercise the mounted UI, including cancellation of already queued task.spawn
-- callbacks. Background timers and hidden gaming sources never provide reports.
do
    local now=0
    local jobs,timers={},{}
    local task={
        spawn=function(f) table.insert(jobs,f) end,
        delay=function(dt,f) table.insert(timers,{dt,f}) end,
    }
    local uiT=moduleFor(task,{clock=function() return now end})
    local buttons,labels,calls,accepted={},{},{},{}
    local folder={
        AddButton=function(name,cb) buttons[name]=cb end,
        AddLabel=function(t) local l={Text=t} table.insert(labels,l) return l end,
    }
    local function visible(text)
        for _,l in labels do if l.Text==text then return true end end
        return false
    end
    local nextId=0
    local localPlayer=setmetatable({},{__index=function() error("Unexpected game read") end})
    local device={telemetry=function(op,data)
        table.insert(calls,op)
        if op=="diagnostic-permissions" then return {diagnostics=true,rev=4} end
        assert(op=="incidents" and data.reason=="unknown" and data.rev==4)
        local old=accepted[data.id]
        accepted[data.id]=data
        if not old then return nil,"network" end
        assert(old==data)
        return {ok=true}
    end}
    local closed=false
    uiT.attach({AddFolder=function() return folder end},localPlayer,{
        GenerateGUID=function() nextId+=1 return string.format("%032x",nextId) end
    },function(feature)
        if closed then return nil,true end
        if feature=="diagnostics" then return device end
        return nil
    end)
    local function run() local j=table.remove(jobs,1) assert(j) j() end
    buttons["Report unknown cause"]()
    assert(#jobs==0 and #calls==0)
    buttons["Toggle manual diagnostics"]()
    assert(#jobs==0)
    buttons["Report unknown cause"]()
    run() run()
    assert(#calls==2 and visible("Receipt unknown · retry manually"))
    now=4
    buttons["Stop statistics and clear queue"]()
    buttons["Retry pending manual report"]()
    run() run()
    assert(nextId==1 and #calls==4 and visible("Server accepted manual report"))
    now=10
    buttons["Report a kick (manual)"]()
    buttons["Toggle manual diagnostics"]()
    run()
    assert(#calls==4 and #jobs==0 and visible("Manual reports off"))
    now=15
    buttons["Toggle manual diagnostics"]()
    buttons["Report a disconnect"]()
    run()
    assert(#calls==5 and #jobs==1)
    closed=true
    run()
    assert(#calls==5 and #jobs==0)
end
