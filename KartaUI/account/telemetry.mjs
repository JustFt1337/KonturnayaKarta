import { LuauState } from "luau-web";
import { readFileSync } from "node:fs";
import assert from "node:assert/strict";
import { request } from "node:https";

const source = name => readFileSync(new URL(name + ".luau", import.meta.url), "utf8");
const mod = "local T=(function()\n"+source("Telemetry")+"\nend)()\n";
const origin = process.argv[2];
let response;
function send(url,body,authorization) {
  assert.match(origin,/^https:\/\/127\.0\.0\.1:\d+$/);
  assert.ok(url.startsWith(origin+"/kk/v2/"));
  return new Promise((resolve,reject)=>{
    const req=request(url,{method:"POST",ca:readFileSync(process.argv[3]),headers:{
      Authorization:authorization,"Content-Type":"application/json"}},r=>{
        let raw="";
        r.on("data",b=>raw+=b);
        r.on("end",()=>{response=JSON.parse(raw);resolve(r.statusCode)});
    });
    req.on("error",reject);
    req.end(body);
  });
}
const state=await LuauState.createAsync({send,field:k=>response[k]??null});
try {
  await state.loadstring(mod+`
do
    local reads=0
    local view=T.new(function(name)
        reads+=1
        if name=="Honey" then return 0 end
        if name=="Pollen" then return "123456789012345678901234567890" end
        error("no permitted value")
    end,function() return string.rep("a",32) end)
    local function expect(now,h,p,c,age)
        local old=reads
        local gotH,gotP,gotC,gotAge=view.readout(now)
        assert(h==gotH and p==gotP and c==gotC and age==gotAge)
        assert(reads==old,"UI presentation must not read sources")
    end
    expect(0,"Off","Off","Off",nil)
    view.configure(1,true,false,false,false)
    expect(1,"Not sampled","Off","Off",nil)
    view.tick(1)
    expect(4.9,"0","Off","Off",3)
    assert(reads==1)
    view.configure(5,true,true,true,false)
    expect(5,"Not sampled","Not sampled","Not sampled",nil)
    local perm=view.tick(5)
    assert(perm.op=="permissions" and reads==1)
    view.finish(5,perm,{stats=true,bag=true,rev=1})
    local session=view.tick(7)
    view.finish(7,session,{sid=string.rep("f",32),rev=1})
    expect(7,"0","123456789012345678901234567890","Unknown",0)
    expect(11.9,"0","123456789012345678901234567890","Unknown",4)
    assert(reads==4)
    view.stop()
    expect(12,"Off","Off","Off",nil)
end
local reads=0
local function read(k)
    reads+=1
    if k=="Honey" then return 0 end
    if k=="Capacity" then error("missing") end
    return 9007199254740992
end
local e=T.new(read,function() return string.rep("a",32) end)
assert(not e.tick(1) and reads==0)
e.configure(2,true,false,false,false)
e.tick(2) e.tick(3)
assert(reads==1 and e.latest.honey=="0" and not e.latest.pollen)
assert(T.observe(read,true,0).capacity==nil and T.observe(read,true,0).pollen=="9007199254740992")
assert(T.decimal(9007199254740993)=="9007199254740992")
assert(T.decimal("9007199254740993")=="9007199254740993")
assert(T.decimal(32270000000)=="32270000000" and T.decimal(1e21)=="1000000000000000000000")
assert(T.decimal(string.rep("9",30)) and not T.decimal("01") and not T.decimal(1e30))
assert(T.observe(function() return -1/math.huge end,false,0).honey=="0")
assert(T.observe(function() return -1 end,false,0).honey==nil)
e.configure(5,true,true,true,true)
local p=e.tick(5)
e.finish(5,p,{rev=1,stats=true,history=true,bag=true})
local s=e.tick(8)
e.finish(8,s,{rev=1,sid=string.rep("f",32)})
local first
for i=9,80 do first=first or e.tick(i) end
assert(first.body.points[1].t==0 and first.body.points[1].honey=="0")
assert(first.op=="batches" and first.body.seq==1 and #first.body.points>=10)
assert(not e.tick(90))
local retry=e.tick(98)
assert(retry.body==first.body)
e.finish(98,first,{ack=1})
assert(e.pending==1)
e.finish(98,retry,{ack=1})
assert(e.pending==0)
for i=99,9000 do e.tick(i) end
assert(not e.enabled and e.pending==0 and not e.latest)
e.stop()
assert(not e.tick(9999))
-- Simulate loss, replay, forced refresh, periodic baseline and session reset.
local iteration=0
local function collect()
    iteration+=1
    local stock={}
    for i=1,512 do stock["I"..i]=string.rep("9",30) end
    stock.I1=tostring(iteration)
    if iteration>=2 then stock.I2=nil end
    return {stock=stock}
end
local function size(x)
    if type(x)~="table" then return tostring(x) end
    local parts={}
    for k,v in pairs(x) do table.insert(parts,tostring(k)..size(v)) end
    return table.concat(parts)
end
local stream=T.new(read,function() return string.rep("a",32) end,collect,size)
local function connect(at,id)
    stream.configure(at,true,true,false,true)
    stream.optIn=true
    stream.finish(at,stream.tick(at),{rev=1,stats=true,history=true,inventory=true})
    stream.finish(at+2,stream.tick(at+2),{rev=1,sid=string.rep(id,32)})
end
connect(0,"b")
local retries,periodic=0,false
for now=3,500 do
    local r=stream.tick(now)
    if r then
        local n=r.body.seq
        local x=r.body.sync.stock
        if n==1 then assert(not x.base and x.put.I512 and x.checksum)
        elseif n==2 and retries==0 then
            assert(x.base and x.put.I1=="2" and not x.put.I512 and x.drop[1]=="I2")
            retries+=1
            stream.finish(now,r,nil,"network")
            continue
        elseif n==2 and retries==1 then
            assert(x.base and x.drop[1]=="I2")
            retries+=1
            stream.finish(now,r,nil,"resync")
            continue
        elseif n==2 then assert(not x.base and x.put.I512 and not x.put.I2)
        elseif not x.base then periodic=true end
        stream.finish(now,r,{ack=n})
    end
end
assert(periodic and retries==2)
connect(510,"c")
for now=513,580 do
    local r=stream.tick(now)
    if r then assert(not r.body.sync.stock.base) break end
end

`,"telemetry",true)();
  const manualFactory = "local function moduleFor(task,os)\n"+source("Telemetry")+"\nend\n";
  await state.loadstring(manualFactory+source("ManualReportsTest"),"manual diagnostics",true)();
  if (origin) {
    const device=source("Device").replace("https://kk.michaelswarm.site",origin);
    await state.loadstring(mod+`
local Device=(function()
${device}
end)()
local function encode(x)
    if type(x)=="string" then return string.format("%q",x) end
    if type(x)~="table" then return tostring(x) end
    local parts={}
    if #x>0 then
        for _,v in ipairs(x) do table.insert(parts,encode(v)) end
        return "["..table.concat(parts,",").."]"
    end
    for k,v in x do table.insert(parts,encode(k)..":"..encode(v)) end
    return "{"..table.concat(parts,",").."}"
end
local http={JSONEncode=function(_,x) return encode(x) end,JSONDecode=function()
    local t={}
    for _,k in {"rev","sid","stats","bag","history","inventory","ack","duplicate","error","diagnostics","ok"} do t[k]=field(k) end
    return t
end}
local d=Device({request=function(r)
    assert(r.Redirect==false and r.Method=="POST")
    return {StatusCode=send(r.Url,r.Body,r.Headers.Authorization),Body="result"}
end},http)
d.accept("kkd_"..string.rep("0",43),false)
local ui={}
local localPlayer={Character={FindFirstChild=function() return {Position=1} end}}
local function getFieldAt() return {Name="Clover Field"} end
local gameApi={Cache=function() return {Eggs={Ticket=0,Treat=32270000000,RoyalJelly="9007199254740993"},Totals={DBQuests=12},
    Amulets={Moon={Type="Moon Amulet"}},BlenderState={Recipe="Oil",Count=2,StartTime=15},
    PlaytimeAtLoad=20,LoadTime=100} end,Amulets=function() return "+10% Pollen" end,
    Blender=function() return {Time=5} end,
    CyclingShopTools={GetCache=function() return {{DisplayName="Kazoo",CycleCount=0,CycleLimit=1,Cost={},NextUpdate=1800000100.5,Packs={{Quality=0.5}}}} end}}
local workspace={GetServerTimeNow=function() return 100 end}
local function secureCall(fn,...) return fn(...) end
local tracked={planters={{name="Tacky",field="Clover Field",percent={Value=0.5}}}}
local planterInfo={comforting={"Clover Field"}}
local buffs={Nectar={Comforting={Size={Y={Scale=0}}}}}
${source("Overview")}
local check=ui.readOverview(true,T.decimal)
assert(check.gear.shop[1].eligible and check.gear.shop[1].nextUpdate==1800000100)
assert(check.gear.shop[1].quality==5000 and check.overview.blender.estimate==1)
assert(check.overview.planters[1].growth==50 and check.gear.amulets.Moon.mods[1]=="+10% Pollen")
assert(not ui.readOverview(false,T.decimal).gear)
local e=T.new(function(name) return name=="Honey" and 777 or 0 end,function() return string.rep("c",32) end,
    ui.readOverview,encode)
e.configure(0,true,true,true,true)
e.optIn=true
for i=0,70 do
    local req=e.tick(i)
    if req then
        local response,err=d.telemetry(req.op,req.body)
        assert(response,err)
        if req.op=="batches" then assert(d.telemetry(req.op,req.body).duplicate) end
        e.finish(i,req,response)
    end
end
assert(e.last and e.pending==0)
assert(d.telemetry("end",e.close()))
-- Lose the first positive receipt locally. Both attempts use the real
-- Device -> isolated HTTPS API, but the diagnostic is explicitly synthetic.
local manual=T.manualReports(function() return string.rep("a",32) end)
manual.on(d)
local function advance(now,req)
    local response,err=d.telemetry(req.op,req.body)
    assert(response,err)
    return manual.finish(now,req,d,false,response,err)
end
local confirm=manual.begin(100,d,false,"unknown")
local incident=advance(100,confirm)
assert(incident and d.telemetry(incident.op,incident.body).ok)
manual.finish(100,incident,d,false,nil,"network")
local retry=advance(103,manual.begin(103,d,false,nil))
assert(retry.body==incident.body and not advance(104,retry))
assert(manual.state=="Server accepted manual report")
`,"local TLS",true)();
  }
  await state.loadstring(mod+"local Journal=(function()\n"+source("Journal")+"\nend)()\n"+source("RecoveryTest"),"recovery",true)();
  console.log("Telemetry OK",origin?"including HTTPS":"offline");
} finally {state.destroy()}
