// Run from repo root with luau-web. Only extracted resource and loop code runs.
import { LuauState } from "luau-web";
import { readFileSync } from "node:fs";
const source = readFileSync(process.argv[2] ?? "release","utf8").replace(/\r\n/g,"\n");
function section(a,b) {
    const start=source.indexOf(a), end=source.indexOf(b,start);
    if(start<0 || end<=start) throw Error(a);
    return source.slice(start,end);
}
const vm=await LuauState.createAsync();
try {
    const code = `
local connections,threads={list={}},{list={}}
${section("-- BEGIN FARM OWNERS","-- END FARM OWNERS")}
`;
    const run=vm.loadstring(code + `
local cfg={rbc={enabled=true},beesmas={roboparty=false}}
local state={rbc={RejoinSession={round=7}}}
local rbc=state.rbc
local tracked=setmetatable({}, {__index=function(t,k) t[k]={} return t[k] end})
local mob={Name="Cogmower"}
local active=0
local function connect(_,fn)
    active+=1
    return {fn=fn, Disconnect=function() active-=1 end}
end
local workspace={ChildAdded={Connect=connect},ChildRemoved={Connect=connect},GetChildren=function() return {mob} end}
function workspace:FindFirstChild(name) return self[name] end
local watchRbcMobs
${section("watchRbcMobs = function(enable)","\n\tfindMeteor = function")}
local steps=0
local function rbcStep() steps+=1 return steps==1 end
local RunService={Heartbeat={Wait=coroutine.yield}}
${section("local function rbcAmuletCheck()", "local function findPartyMob")}
local function stop()
    cfg.rbc.enabled=false
    watchRbcMobs(false)
end
local function start()
    cfg.rbc.enabled=true
    watchRbcMobs(true)
end
local failures={}
local function check(ok,label) if not ok then table.insert(failures,label) end end
workspace.ChildRemoved.Connect=function() error("injected") end
check(not pcall(start) and active==0,"rollback")
workspace.ChildRemoved.Connect=connect
start()
start()
check(active==2 and tracked.cogs[mob],"retry and repeated start")
local function folder(child)
    return {Name="Monsters",ChildAdded={Connect=connect},ChildRemoved={Connect=connect},GetChildren=function() return {child} end}
end
local mech,mega={Name="Mechsquito (Lvl 8)"},{Name="Mega Mechsquito (Lvl 15)"}
workspace.Monsters=folder(mech)
connections:Get("rbcmobs").fn(workspace.Monsters)
check(active==4 and tracked.mech[mech] and tracked.cogs[mob],"late monsters")
local obsolete=connections:Get("rbcmonsters").fn
workspace.Monsters=folder(mega)
connections:Get("rbcmobs").fn(workspace.Monsters)
obsolete(mech)
check(active==4 and not tracked.mech[mech] and tracked.megamech[mega],"replaced monsters")
local removed=workspace.Monsters
workspace.Monsters=nil
connections:Get("rbcmobs2").fn(removed)
check(active==2 and not tracked.megamech[mega] and tracked.cogs[mob],"removed monsters")
watchRbcMobs(false)
check(state.rbc.RejoinSession.round==7,"party off")
local stale=connections:Get("rbcmobs").fn
local thread=coroutine.create(rbcAmuletCheck)
assert(coroutine.resume(thread))
stop()
stop()
check(active==0 and not next(tracked.cogs) and not next(state.rbc.RejoinSession),"stop")
start()
local old={Name="Cogmower"}
stale(old)
check(not tracked.cogs[old],"old callback")
assert(coroutine.resume(thread))
check(steps==1,"old loop")
steps=1
rbcAmuletCheck()
check(steps==2,"sync")
local saved=rbcStep
rbcStep=function() coroutine.yield() error("injected step") end
local failed=coroutine.create(rbcAmuletCheck)
assert(coroutine.resume(failed))
check(rbc.controller==failed,"RBC must retain control while its step yields")
check(not coroutine.resume(failed),"step error propagation")
check(rbc.controller==nil,"RBC owner released on error")
rbcStep=saved
rbcAmuletCheck()
check(steps==3,"recovery")
for i=1,100 do
    stop()
    start()
    assert(active==2)
end
cfg.beesmas.roboparty=true
stop()
check(active==2,"shared owner")
cfg.beesmas.roboparty=false
stop()
workspace.GetChildren=function() error("snapshot") end
check(not pcall(start) and active==0,"snapshot rollback")
workspace.GetChildren=function() return {} end
start()
steps=0
local pending=coroutine.create(rbcAmuletCheck)
assert(coroutine.resume(pending))
local late=connections:Get("rbcmobs").fn
connections:CancelAll()
state=nil
cfg=nil
tracked=nil
check(coroutine.resume(pending) and steps==1,"destroy during wait")
check(active==0 and pcall(late,mob),"destroy")
return table.concat(failures,", ")
`, "Lifecycle",true);
    const [failures]=await run();
    if(failures) throw Error(failures);
    console.log("RBC lifecycle passed");
} finally { vm.destroy() }
