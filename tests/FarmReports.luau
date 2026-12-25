-- Production report with a simulated filesystem, transport loss and a restart.
local now=0
local os={clock=function() return now end,time=function() return 1800000000+math.floor(now) end}
local docs,fs,received,workers={},{},{},{}
local function json(v)
	if type(v)=="string" then return string.format("%q",v) end
	if type(v)~="table" then return tostring(v) end
	local a={}
	if #v>0 then
		for i,item in ipairs(v) do a[i]=json(item) end
		return "["..table.concat(a,",").."]"
	end
	for k,item in pairs(v) do table.insert(a,json(k)..":"..json(item)) end
	table.sort(a)
	return "{"..table.concat(a,",").."}"
end
local HttpService={serial=0}
function HttpService:GenerateGUID() self.serial+=1 return string.format("%032x",self.serial) end
function HttpService:JSONEncode(data)
	local raw=json(data)
	docs[raw]=data
	for _,k in ipairs({"stars","rows","events","preciseTrace","targetList","crosshairColors","preciseLog"}) do raw=raw:gsub('"'..k..'":{}','"'..k..'":[]') end
	docs[raw]=data
	return raw
end
function HttpService:JSONDecode(raw) return assert(docs[raw]) end
local function readfile(path) return assert(fs[path]) end
local function writefile(path,raw) fs[path]=raw end
local function isfile(path) return fs[path]~=nil end
local function delfile(path) fs[path]=nil end
local function isfolder() return true end
local function makefolder() end
local function listfiles()
	local list={}
	for path in pairs(fs) do table.insert(list,path) end
	return list
end
local K={}
local function verified(file,raw)
	writefile(file,raw)
	assert(readfile(file)==raw)
end
-- INSERT FILES
assert(not pcall(K.writeFarmReport,"KK/settings.json","bad"))
assert(not pcall(K.removeFarmReport,"KK/farm-reports/sample/../settings.json"))
local RunService={Heartbeat={Connect=function() return true end}}
local connections={Add=function() end}
local threads={}
function threads:Add(name,fn) workers[name]=coroutine.wrap(fn) workers[name]() end
function threads:Cancel(name) workers[name]=nil end
local task={wait=coroutine.yield,spawn=function(fn) coroutine.wrap(fn)() end}
local dir="KK/farm-reports/sample"
local enabled,online=false,false
local kk={farmDirectory=function() return dir end}
function kk.farmPost(folder,op,d)
	assert(folder==dir)
	if not online then return nil,"network" end
	if op=="diagnostic-permissions" then return {diagnostics=enabled,rev=1} end
	assert(op=="incidents" and d.schema==2 and #d.farm<=9000 and d.rev==1)
	received[d.id]=(received[d.id] or "")..d.farm
	return {id=d.id,delivered=d.index==d.count}
end
local root={AssemblyLinearVelocity={X=3,Z=4}}
local hum={WalkSpeed=40,MoveDirection={Magnitude=1},GetState=function() return {Value=8} end}
local localPlayer={Character={FindFirstChild=function() return root end,FindFirstChildOfClass=function() return hum end},
	CoreStats={Honey={Value=10},Pollen={Value=80},Capacity={Value=100}},GetNetworkPing=function() return 0.1 end}
local cfg={vars={walkspeedenabled=true,walkspeed=45,walkspeedmethod="Recommended: Adaptive",walkspeedadaptivebonus=25},
	autofarm={enabled=true,farmprecise=true},convert={}}
local state={precisionSnapshot=function() return {stacks=10,remaining=30} end}
-- INSERT ANALYTICS
local tracked={precise2={sample={Part={},Position={X=1,Y=2,Z=3},Mark=true,Group="sample",SeenAt=now}},precisegroup={sample="sample"}}
-- INSERT REPORTS
local R,A=state.farmReports,state.scorchAnalytics
function A.read()
	return {character=true,t=now,field="Pepper Patch",active=now%60>=30,counters={scorchRaw="25/30",scorch=25,xRaw="hidden"},
		raw="6.5K",honey=now*100,precision=10,x=0,z=0,objects={Smiley={},Crosshair={},Flame={}}}
end
local function tick()
	workers["Scorch Analytics"]()
	workers["KK baseline"]()
end
R.start()
R.sendOne(dir)
assert(R.status=="network" and R.pending==1 and R.sent==0)
online=true
now=61
R.sendOne(dir)
assert(R.status=="Enable profile diagnostics" and next(received)==nil)
now=122
enabled=true
R.sendOne(dir)
assert(R.sent==1 and not next(fs))
for i=1,182 do
	now+=1
	R.frame(1/60)
	R.action("Precise2Purple",{})
	R.action("Token")
	tick()
end
local row=R.session.rows[#R.session.rows]
assert(row[7]==1 and row[8]==45 and row[9]==1.25, "adaptive bonus must keep the diagnostic multiplier format")
local function drain()
	local co=coroutine.create(function() R.sendOne(dir) end)
	while coroutine.status(co)~="dead" do assert(coroutine.resume(co)) end
end
drain()
assert(R.sent==2)
online=false
R.stop("disconnect","Lost connection (Error Code: 277) private untrusted text")
assert(R.pending==1 and not R.session)
now+=62
online=true
drain()
assert(R.sent==3 and not next(fs))
local kinds={}
for _,raw in pairs(received) do
    assert(raw:find('"source":"MAIN"'))
	assert(not raw:find("private untrusted"))
	local kind=raw:match('"kind":"(%w+)"')
	kinds[kind]=true
	if kind=="disconnect" then
		assert(raw:find('"disconnectCode":277') and raw:find('"priorRows":%[%['))
		assert(raw:find('"build":7') and raw:find('"precise":{') and raw:find('"preciseTrace":%[%[') and raw:find('"targetList":%[%['))
		assert(raw:find('"localFXFeed":') and raw:find('"abilityFeed":') and raw:find('"xflameUses":'))
		assert(raw:find('"preciseSpeedBonus":') and raw:find('"preciseRefresh":') and raw:find('"preciseLog":'))
	end
	if kind=="interval" then assert(raw:find('"xTrace":%[%[%[') and raw:find(",-2,25%]")) assert(#raw>9000 and raw:find('"peak":6500')) end
	-- OUTPUT PACKETS
end
assert(kinds.start and kinds.interval and kinds.disconnect)
R.start()
now+=17
tick()
local prior=R.session.key
R.session=nil -- previous process gone
now+=80
workers["KK report delivery"]()
assert(fs[dir.."/"..prior..".json"] or received[prior])
print("Farm reports: disk queue, consent, chunking, continuity, recovery and disconnect passed")
