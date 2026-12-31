// Live profile switching with the real KartaConfig, Bridge and module callbacks.
// No game startup: only the extracted callback bodies and a cooperative task mock run.
import {readFileSync} from "node:fs";
import {LuauState} from "luau-web";

const source = readFileSync(process.argv[2] ?? "release","utf8").replace(/\r\n/g,"\n");
function section(start,end) {
    const i=source.indexOf(start), j=source.indexOf(end,i);
    if(i<0 || j<i) throw Error(start);
    return source.slice(i,j);
}
// Return the function expression that follows a registration marker.
function callback(marker) {
    const at=source.indexOf(marker);
    if(at<0) throw Error(marker);
    const start=source.indexOf("function",at);
    if(start<0) throw Error(marker+" callback");
    let depth=0, i=start;
    while(i<source.length) {
        const c=source[i];
        if(c==="-" && source[i+1]==="-") {
            if(source.startsWith("--[[",i)) { const j=source.indexOf("]]",i+4); i=j<0?source.length:j+2; continue; }
            const j=source.indexOf("\n",i); i=j<0?source.length:j+1; continue;
        }
        if(c==="\"" || c==="'") {
            const quote=c; i++;
            while(i<source.length) {
                if(source[i]==="\\") i+=2;
                else if(source[i]===quote) { i++; break; }
                else i++;
            }
            continue;
        }
        if(c==="[" && source[i+1]==="[") {
            const j=source.indexOf("]]",i+2); i=j<0?source.length:j+2; continue;
        }
        if(/[A-Za-z_]/.test(c)) {
            let j=i+1;
            while(j<source.length && /[A-Za-z0-9_]/.test(source[j])) j++;
            const word=source.slice(i,j);
            if(word==="function" || word==="if" || word==="do") depth++;
            else if(word==="end") {
                depth--;
                if(depth===0) return source.slice(start,j);
            }
            i=j;
            continue;
        }
        i++;
    }
    throw Error("unterminated callback "+marker);
}

const settings=section("local PRECISE_METHOD_SPEED","local cache = {}");
const store=section("-- BEGIN PROFILE DATA","local function waitForLanding");
const registry=section("local S = (function()\n\tlocal function copy(t)","local Typography =");
const bridge=section("local Bridge = (function()","local Editors = (function()");
const autoSprinkler=callback('controls["Auto Sprinkler"] = Farming.AddSwitch("Auto Sprinkler", ');
const autofarm=callback('Farming.AddSwitch("Autofarm", ');
const autoDig=callback('Farming.AddSwitch("Auto Dig", ');
const localFXTracking=callback('local function syncLocalFXTracking').replace(/^function\s+\w+/,"function");

let stream=[];
function feed(v) {
    if(v && typeof v==="object") {
        stream.push("table");
        for(const [k,x] of Object.entries(v)) {
            stream.push(Array.isArray(v)? Number(k)+1 : k);
            feed(x);
        }
        stream.push(false);
    } else stream.push(typeof v,v);
}
const vm=await LuauState.createAsync({
    parse(raw){stream=[];feed(JSON.parse(raw));},
    take(){return stream.shift()},
    quote(v){return JSON.stringify(v)}
});
try {
    vm.loadstring(source,"CompileOnly",true);
    const test=vm.loadstring(String.raw`
local HttpService = {}
local function json(v)
	if type(v) ~= "table" then return quote(v) end
	local list = {}
	if #v > 0 then
		for i,item in ipairs(v) do list[i] = json(item) end
		return "["..table.concat(list,",").."]"
	end
	for k,item in pairs(v) do table.insert(list,quote(k)..":"..json(item)) end
	table.sort(list)
	return "{"..table.concat(list,",").."}"
end
function HttpService:JSONEncode(v) return json(v) end
local function nextValue()
	if take() ~= "table" then return take() end
	local result = {}
	while true do
		local key = take()
		if not key then return result end
		result[key] = nextValue()
	end
end
function HttpService:JSONDecode(raw) parse(raw) return nextValue() end
local files,dirs = {},{}
local function isfile(p) return files[p] ~= nil end
local function isfolder(p) return dirs[p] end
local function makefolder(p) assert(p:sub(1,2)=="KK") dirs[p]=true end
local function listfiles(dir)
	local result = {}
	for p in pairs(files) do if p:sub(1,#dir+1)==dir.."/" then table.insert(result,p) end end
	return result
end
local function readfile(p) return assert(files[p],p) end
local function writefile(p,s)
	assert(p:sub(1,3)=="KK/")
	files[p]=s
end
local function delfile(p) assert(p:sub(1,3)=="KK/") files[p]=nil end
local warnings = {}
local warn = function(...)
	local parts = {}
	for i=1,select("#",...) do parts[i]=tostring(select(i,...)) end
	table.insert(warnings,table.concat(parts," "))
end
local task = {}
function task.spawn(fn, ...)
	local co = coroutine.create(fn)
	local ok, err = coroutine.resume(co, ...)
	if not ok then error(err, 0) end
	return co
end
function task.wait() return coroutine.yield(true) end
function task.cancel() end
function task.defer(fn) fn() end
function task.delay(_, fn) return coroutine.create(fn) end
local localPlayer = {UserId=42,Name="Sample"}
local state,cache = {},{}
${settings}
${store}
K.validateRoute=function(t) return type(t[1])=="table" end
K.start(function() end)
K.ready=true

local humanoid = {WalkSpeed=16}
local getHumanoid = function() return humanoid end
local collectCalls, autofarmTicks, stopMovementCalls = 0,0,0
local gameApi = {LocalCollect=function() collectCalls += 1 end}
local secureCall = function(fn) return fn() end
local stopMovement = function() stopMovementCalls += 1 end
local RunService = {Heartbeat={Wait=function() return coroutine.yield(true) end}}
local autofarmLoop = function()
	while RunService.Heartbeat:Wait() do autofarmTicks += 1 end
end
local UserSettings = function() return {GameSettings={}} end
local function signal()
	local callbacks = {}
	return {Connect=function(_,fn)
		callbacks[fn]=true
		return {Disconnect=function() callbacks[fn]=nil end}
	end}
end
local workspace = {
	Gadgets={ChildAdded=signal(),ChildRemoved=signal(),GetChildren=function() return {} end},
	Gates={FindFirstChild=function() return nil end},
	Decorations={["Diamond Mask Hall"]={GetChildren=function() return {} end},["30BeeZone"]={Pit={}}},
	RetroEvent={RetroChallengePortal={Trigger={}}},
}
local tracked = {sprinklers={}}
local threads = {list={}}
local threadAdds, threadDuplicates = {}, 0
function threads:Add(id, fn)
	if self.list[id] then threadDuplicates += 1 end
	threadAdds[id] = (threadAdds[id] or 0) + 1
	local co = task.spawn(fn)
	if co then self.list[id] = co end
end
function threads:Get(id) return self.list[id] end
function threads:Cancel(id)
	local co = self.list[id]
	if co then self.list[id] = nil end
end
local connections = {list={}}
local connectionDuplicates = 0
function connections:Add(id, connection)
	if self.list[id] then connectionDuplicates += 1 end
	self.list[id] = connection
end
function connections:Get(id) return self.list[id] end
function connections:Cancel(id)
	local connection = self.list[id]
	if connection then connection:Disconnect() end
	self.list[id] = nil
end
local function tick()
	local pending = {}
	for id, co in pairs(threads.list) do table.insert(pending,{id,co}) end
	for _, entry in ipairs(pending) do
		if threads.list[entry[1]] == entry[2] and coroutine.status(entry[2]) ~= "dead" then
			local ok, err = coroutine.resume(entry[2], true)
			if not ok then error(err, 0) end
		end
	end
end

local clientRun = function() end
local ReplicatedStorage = {LocalFX={ClientRun=clientRun}}
local require = function(x) return x end
local hooked = {}
local function isfunctionhooked(f) return hooked[f] == true end
local function hookfunction(f) hooked[f] = true return f end
local function newcclosure(f) return f end
local function restorefunction(f) hooked[f] = nil end
local tokenFilter = {list={},LocalFX=function() end}
local syncLocalFXTracking = ${localFXTracking}
cfg.autofarm.trackprecise = true
assert(syncLocalFXTracking() and isfunctionhooked(clientRun) and tokenFilter.list[clientRun] and state.precise and state.localFXTarget == clientRun)
cfg.rbc.trackmobs = true
assert(syncLocalFXTracking() and isfunctionhooked(clientRun) and state.precise)
cfg.autofarm.trackprecise = false
assert(syncLocalFXTracking() and isfunctionhooked(clientRun) and state.precise, "the other module keeps the hook")
cfg.rbc.trackmobs = false
assert(syncLocalFXTracking() and not isfunctionhooked(clientRun) and tokenFilter.list[clientRun] == nil and state.precise == nil and state.localFXTarget == nil)

local applyAutoSprinkler = ${autoSprinkler}
local Farming
local applyAutofarm = ${autofarm}
local applyAutoDig = ${autoDig}
${registry}
${bridge}
local ui = Bridge({SettingsRegistry=S.Registry,AssetProvider={new=function() return {} end}},
	{config=cfg,store=K,save=function() end},{},{})
local farm = ui.AddTab("Live").AddFolder("Farm")
Farming=farm
local move = ui.AddTab("Movement").AddFolder("Movement")
local hSprinkler = farm.AddSwitch("Auto Sprinkler", applyAutoSprinkler, "autofarm", "autosprinkler")
local hAutofarm = farm.AddSwitch("Autofarm", applyAutofarm, "autofarm", "enabled")
local hAutoDig = farm.AddSwitch("Auto Dig", applyAutoDig, "autofarm", "autodig")
local Movement, controls = move, {}
local setCannonPaths, setJumpPaths = function() end, function() end
${section("local cannonSwitch = nil","Movement.Toggle(true)")}
assert(not gliderCoverSwitch.IsVisible() and gliderDashSwitch.IsVisible(), "initial Walk visibility")
assert(not gliderCoverSwitch.Get() and not gliderDashSwitch.Get(), "gliders start disabled")
K.sync = function()
	for _, h in pairs(ui.bindings) do h.Sync() end
end

assert(K.default().detected.autoRetro==nil and K.default().detected.hideRetro==nil)
local function profile(mutator)
	local settings = K.default()
	mutator(settings)
	return settings
end
K.create("Live A", profile(function(p)
	-- Legacy keys must not reactivate removed controls.
	p.detected.autoRetro,p.detected.hideRetro = true,true
	p.detected.retroCola,p.detected.retroPizza = false,false
	p.autofarm.enabled = true
	p.autofarm.autodig = true
	p.autofarm.autosprinkler = true
	p.vars.walkspeedenabled = true
	p.vars.walkspeed = 60
	p.vars.movement = "Tween"
	p.vars.glidertweencover = true
end))
K.create("Live B", profile(function(p)
	p.autofarm.enabled = true
	p.autofarm.autodig = false
	p.autofarm.autosprinkler = false
	p.vars.walkspeedenabled = true
	p.vars.walkspeed = 90
	p.vars.movement = "Walk"
	p.vars.smartgliderdash = true
end))
K.create("Live C", profile(function(p)
	p.autofarm.enabled = false
	p.autofarm.autodig = false
	p.autofarm.autosprinkler = false
	p.vars.walkspeedenabled = false
	p.vars.walkspeed = 30
	p.vars.movement = "Walk"
end))

local function check(name, target)
	assert(cfg.autofarm.enabled == target.autofarm and cfg.autofarm.autodig == target.autodig
		and cfg.autofarm.autosprinkler == target.sprinkler and cfg.vars.walkspeedenabled == target.walk
		and cfg.vars.walkspeed == target.speed and cfg.vars.movement == target.movement, name)
	assert(hAutofarm.Get() == cfg.autofarm.enabled, name.." autofarm UI")
	assert(hAutoDig.Get() == cfg.autofarm.autodig, name.." autodig UI")
	assert(hSprinkler.Get() == cfg.autofarm.autosprinkler, name.." sprinkler UI")
	assert(walkSpeedSwitch.Get() == cfg.vars.walkspeedenabled, name.." walkspeed UI")
	assert(Movement2.Get() == cfg.vars.movement, name.." movement UI")
	assert(gliderCoverSwitch.IsVisible() == (target.movement=="Tween"), name.." cover visibility")
	assert(gliderDashSwitch.IsVisible(), name.." dash visibility")
	assert(gliderCoverSwitch.Get()==cfg.vars.glidertweencover and gliderDashSwitch.Get()==cfg.vars.smartgliderdash)
	assert((threads:Get("Autofarm") ~= nil) == target.autofarm, name.." autofarm thread")
	assert((threads:Get("autodig") ~= nil) == target.autodig, name.." autodig thread")
	assert((threads:Get("walkspeed") ~= nil) == target.walk, name.." walkspeed thread")
	assert((connections:Get("sprinklers") ~= nil) == target.sprinkler, name.." sprinkler connection")
	assert(connectionDuplicates == 0 and threadDuplicates == 0, name.." duplicate registration")
end

local A = {autofarm=true,autodig=true,sprinkler=true,walk=true,speed=60,movement="Tween"}
local B = {autofarm=true,autodig=false,sprinkler=false,walk=true,speed=90,movement="Walk"}
local C = {autofarm=false,autodig=false,sprinkler=false,walk=false,speed=30,movement="Walk"}

stopMovementCalls, collectCalls, autofarmTicks = 0,0,0
assert(pcall(K.switch,"Live A"))
check("A", A)
assert(gliderCoverSwitch.Get() and not gliderDashSwitch.Get())
gliderCoverSwitch.Set(false)
assert(not cfg.vars.glidertweencover and not cfg.vars.smartgliderdash)
gliderCoverSwitch.Set(true)
gliderDashSwitch.Set(true)
assert(cfg.vars.glidertweencover and cfg.vars.smartgliderdash)
gliderDashSwitch.Set(false)
assert(cfg.vars.glidertweencover and not cfg.vars.smartgliderdash)
assert(not cannonSwitch.IsVisible() and not jumpSwitch.IsVisible() and tweenMethod.IsVisible())
assert(walkSpeedSlider.IsVisible() and not walkBonusSlider.IsVisible())
assert(tweenSpeedSlider.IsVisible() and not tweenBonusSlider.IsVisible())
humanoid.WalkSpeed = 16
tick()
assert(humanoid.WalkSpeed == 60, "walk speed applied to humanoid")
assert(collectCalls > 0 and autofarmTicks > 0, "started background work")

local autofarmThread, walkspeedThread = threads:Get("Autofarm"), threads:Get("walkspeed")
assert(pcall(K.switch,"Live B"))
check("B", B)
assert(not gliderCoverSwitch.Get() and gliderDashSwitch.Get())
assert(threads:Get("Autofarm") ~= autofarmThread, "movement change restarts autofarm")
assert(threads:Get("walkspeed") == walkspeedThread, "unchanged walk speed thread is kept")
humanoid.WalkSpeed = 16
tick()
assert(humanoid.WalkSpeed == 90, "new walk speed applied without toggling")

local beforeAdds = threadAdds.Autofarm or 0
local beforeStops = stopMovementCalls
assert(pcall(K.switch,"Live C"))
check("C", C)
assert(threadAdds.Autofarm == beforeAdds, "stopping a profile does not start autofarm")
assert(cannonSwitch.IsVisible() and jumpSwitch.IsVisible(), "Walk shows cannon and jump")
assert(not tweenMethod.IsVisible() and not tweenSpeedSlider.IsVisible() and not tweenBonusSlider.IsVisible())

beforeAdds, beforeStops = threadAdds.Autofarm or 0, stopMovementCalls
assert(pcall(K.switch,"Live A"))
check("A again", A)
assert(threadAdds.Autofarm == beforeAdds + 1, "movement is applied before starting autofarm")
assert(stopMovementCalls == beforeStops, "no autofarm restart during a cold start")

local sameThread = threads:Get("Autofarm")
assert(pcall(K.switch,"Live A"))
assert(threads:Get("Autofarm") == sameThread, "same profile does not restart processes")

for i=1,50 do
	local name = i % 2 == 1 and "Live B" or "Live A"
	local target = name == "Live A" and A or B
	local ok, err = pcall(K.switch,name)
	assert(ok, tostring(err))
	check("cycle "..i, target)
	humanoid.WalkSpeed = 16
	tick()
	assert(humanoid.WalkSpeed == target.speed, "cycle "..i.." walk speed")
end
assert(threadDuplicates == 0 and connectionDuplicates == 0, "no duplicated threads or connections")

local viewCalls = 0
local hView = move.AddSwitch("View only", function() viewCalls += 1 end, "toys", "interrupt")
viewCalls = 0
K.create("Live F", profile(function(p)
	p.autofarm.enabled = true
	p.autofarm.autodig = true
	p.autofarm.autosprinkler = true
	p.vars.walkspeedenabled = true
	p.vars.walkspeed = 60
	p.vars.movement = "Tween"
	p.vars.tweenmethod, p.vars.walkspeedmethod = "Recommended: Adaptive", "Recommended: Adaptive"
	p.vars.tweenadaptivebonus, p.vars.walkspeedadaptivebonus = 50, 23
	p.toys.interrupt = false
end))
local currentWalk = threads:Get("walkspeed")
assert(pcall(K.switch,"Live F"))
assert(threads:Get("walkspeed") == currentWalk, "method changes preserve the active thread")
assert(tweenMethod.Get()=="Recommended: Adaptive" and tweenBonusSlider.IsVisible() and not tweenSpeedSlider.IsVisible())
assert(gliderCoverSwitch.IsVisible() and gliderDashSwitch.IsVisible())
assert(walkBonusSlider.IsVisible() and not walkSpeedSlider.IsVisible())
assert(walkBonusSlider.Get()==23 and tweenBonusSlider.Get()==50)
walkBonusSlider.Set(54)
tweenBonusSlider.Set(-1)
assert(cfg.vars.walkspeedadaptivebonus==50 and cfg.vars.tweenadaptivebonus==0)
tweenMethod.Set("Flat")
assert(tweenSpeedSlider.IsVisible() and not tweenBonusSlider.IsVisible())
assert(viewCalls == 1 and hView.Get() == false, "view-only callback runs through refresh once")
assert(pcall(K.switch,"Live A"))
assert(viewCalls == 2 and hView.Get() == true, "unchanged view-only callback still syncs")
assert(not walkBonusSlider.IsVisible() and walkSpeedSlider.IsVisible())
files["KK/configs/Legacy speed.json"] = json({version=1,settings={
	vars={walkdynamic=true,walkspeed2=1.27}, detected={background=true,fastraretween=true,rares={Ticket=true}},
}})
K.switch("Legacy speed")
assert(not gliderCoverSwitch.Get() and not gliderDashSwitch.Get())
assert(cfg.vars.walkspeedmethod=="Recommended: Adaptive" and walkBonusSlider.IsVisible() and walkBonusSlider.Get()==27)
assert(cfg.vars.walkdynamic==nil and cfg.vars.walkspeed2==nil)
assert(cfg.detected.fastraretween==nil and cfg.detected.rares==nil and cfg.detected.background==nil)
K.switch("Live A")

local manualCalls = 0
local hManual = farm.AddSwitch("Manual only", function() manualCalls += 1 end, "detected", "fastshowertween", {Apply=false,ParentSwitch=nil})
local hCombo = farm.AddSwitch("Combo", function() manualCalls += 1 end, "detected", "fastcombococonuttween", {Apply=false})
K.create("Live E", profile(function(p)
	p.autofarm.enabled = true
	p.autofarm.autodig = true
	p.autofarm.autosprinkler = true
	p.vars.walkspeedenabled = true
	p.vars.walkspeed = 60
	p.vars.movement = "Tween"
	p.detected.fastshowertween = true
	p.detected.fastcombococonuttween = true
end))
assert(pcall(K.switch,"Live E"))
assert(cfg.detected.fastshowertween == true and hManual.Get() == true)
assert(hCombo.Get() and cfg.detected.fastcombococonuttween and not cfg.detected.fastcoconuttween)
assert(manualCalls == 0, "user-only callback is not replayed on profile load")
assert(pcall(K.switch,"Live A"))

local failureCalls = 0
local hFail = farm.AddSwitch("Apply failure", function(n, _, applying)
	if applying and n then
		failureCalls += 1
		error("synthetic apply failure")
	end
end, "combat", "killvicious")
K.create("Live D", profile(function(p)
	p.autofarm.enabled = true
	p.autofarm.autodig = false
	p.autofarm.autosprinkler = true
	p.vars.walkspeedenabled = true
	p.vars.walkspeed = 60
	p.vars.movement = "Tween"
	p.combat.killvicious = true
end))
assert(not pcall(K.switch,"Live D"))
assert(failureCalls == 1)
assert(K.status == "Load failed", K.status)
check("rolled back", A)
assert(cfg.combat.killvicious == false and hFail.Get() == false, "failed setting rolled back")
assert(threads:Get("autodig") and threads:Get("Autofarm") and connections:Get("sprinklers"), "failed apply restores processes")
assert(not pcall(K.switch,"No such profile"), "missing profile rejected")
check("after invalid load", A)
assert(#warnings == 0, "unexpected warnings: "..table.concat(warnings," | "))
do
	local live,tokenPriority=false,{autofarm={},sprout={},duped={}}
	function tracked.world(name,on) assert(name=="dupes") live=on end
	local watchDupedTokens
	${section("watchDupedTokens = function(enable)", "watchStations = function(enable)")}
	local smile=farm.AddSwitch("Farm Smiley Tokens",watchDupedTokens,"autofarm","farmsmiley")
	local dupes=farm.AddSwitch("Farm Duped Tokens",watchDupedTokens,"autofarm","farmdupedtokens")
	local dupedTokenIconIds={Focus="1629649299"}
	state.tokenInfo={["1629649299"]={name="Focus",duped=true},["1629547638"]={name="Link",duped=true}}
	${section("local applyAbilities=",'farmFolder.AddDropdown("Allowed Duped Tokens"')}
	table.insert(K.refresh,projectRanks)
	local priority={Set=function(value) cfg.autofarm.prioritytokens=value projectRanks() end}
	local allowed=farm.AddDropdown("Allowed Duped Tokens",dupedTokenIconIds,true,
		${callback('farmFolder.AddDropdown("Allowed Duped Tokens",')}, "autofarm","dupedtokens",{Multiple=true})
	local function checkProjected()
		assert(live and smile.Get() and dupes.Get(),"dupe source did not start")
		assert(tokenPriority.duped["1629649299"],"Focus missing from live dupe filter")
		assert(tokenPriority.autofarm["1629649299"],"Focus missing from live priority filter")
		assert(tokenPriority.autofarm["1629547638"],"R6 always schedules Link")
	end
	K.create("R6 switches",K.parse([[{"autofarm":{"dupedtokens":true,"dupedtokens2":{"Focus":true},"priority":{"Focus":true}}}]]))
	K.switch("R6 switches")
	checkProjected()
	dupes.Set(false)
	assert(live,"Smiley still requires the source")
	smile.Set(false)
	assert(not live)
	priority.Set({})
	allowed.Set({})
	assert(not tokenPriority.autofarm["1629547638"] and not tokenPriority.duped["1629649299"])
	priority.Set({Focus=true,Link=true})
	allowed.Set({Focus=true})
	smile.Set(true)
	dupes.Set(true)
	checkProjected()
	K.switch("Live C")
	assert(not tokenPriority.autofarm["1629547638"] and not tokenPriority.duped["1629649299"])
	K.switch("R6 switches")
	checkProjected()
end
do
	local cfg=K.default()
	cfg.misc.farmmultiplefields=true
	cfg.autofarm.field2="Pepper Patch"
	cfg.autofarm.field3="None"
	cfg.autofarm.enabled=false
	local state={}
	local ui=Bridge({SettingsRegistry=S.Registry,AssetProvider={new=function() return {} end}},
		{config=cfg,save=function() end},{},{})
	local availableFields={["Dandelion Field"]=true,["Pepper Patch"]=true,["Rose Field"]=true}
	local saves=0
	local function saveConfig() saves+=1 end
	local function formatNumber(v) return tostring(v) end
	local threads={Get=function()return nil end}
	local UDim2={fromOffset=function(x,y)return {X=x,Y=y} end}
	local E={}
	${section("function E.fieldCards(", "function E.rankList(")}
	ui.editors=E
	ui.env.image=function(_,name)return name end
	local controls={farming=ui.AddTab("Farming"),toys=ui.AddTab("Toys")}
	local patternFolder,faceFolder,Puffshrooms,followFolder,Badges,ServerHop
	${section("local farming = controls.farming",'Farming.Group("Tools")')}
	assert(controls["Field Interval"].IsVisible())
	local w,buttons,labels={},{},{}
	local parent,slots={},{}
	function w:box(p,x,y,a,h)
		if p==parent then
			assert(a==h)
			table.insert(slots,{top=y,height=h})
		end
		return {}
	end
	w.glass=w.box
	function w:rim() end
	function w:gradient() end
	function w:Thumbnail() end
	function w:setTextSize(label,size) label.TextSize=size end
	function w:label(_,text) local l={Text=text} table.insert(labels,l) return l end
	function w:button(_,_,_,_,_,fn) table.insert(buttons,fn) end
	function w:Choose(list,fn) self.items=list self.pick=fn end
	local function draw(width)
		buttons,labels={},{}
		ui.window=w
		local view={}
		slots={}
		local h=Farming.rows[1].inline(parent,0,width,view)
		assert(#slots==(width>=560 and 3 or math.min(3,#farmFields()+1)))
		for _,slot in ipairs(slots) do
			assert(slot.height==slots[1].height and slot.top+slot.height<=h)
			if width>=560 then assert(slot.top==slots[1].top and h==math.min(216,math.floor((width-24)/3))+6) end
		end
		view.refreshLocal()
		return view
	end
	local view=draw(740)
	assert(#buttons==5 and labels[1].Text=="Dandelion Field")
	state.fieldFarmStats={["Dandelion Field"]={Pollen=42}}
	view.resume()
	assert(labels[2].Text=="First field")
	cfg.autofarm.enabled=true
	state.rotation={start=os.clock()-70,period=60}
	view.refreshLocal()
	assert(labels[2].Text=="Up next" and labels[5].Text:find("left"))
	cfg.autofarm.enabled=false
	buttons[5]()
	assert(#w.items==1 and w.items[1].name=="Rose Field")
	ui.window=nil
	w.pick(w.items[1])
	assert(#farmFields()==3 and cfg.autofarm.field3=="Rose Field")
	draw(740)
	ui.window=nil
	buttons[4]()
	assert(cfg.autofarm.field2=="Rose Field" and cfg.autofarm.field3=="None")
	editField(2)
	assert(not cfg.misc.farmmultiplefields and not controls["Field Interval"].IsVisible())
	draw(740)
	assert(#buttons==3)
	buttons[2]()
	ui.window=nil
	for _,item in ipairs(w.items) do if item.name=="Pepper Patch" then w.pick(item) end end
	assert(cfg.autofarm.field1=="Pepper Patch" and saves==4)
	draw(380)
	assert(#buttons==2)
	ui.window=nil
	editField(2,"Rose Field")
	assert(cfg.misc.farmmultiplefields and controls["Field Interval"].IsVisible())
	editField(3,"Rose Field")
	assert(#farmFields()==2)
	cfg.misc.farmmultiplefields=false
	K.refresh[#K.refresh]()
	assert(#farmFields()==1 and not controls["Field Interval"].IsVisible())
	table.remove(K.refresh)
	local description=""
	local gameApi={Cache=function() return {Amulets={Star={Type="Supreme Star Amulet"}}} end,Amulets=function() return description end}
	${section("local function starInfo()","local lastStars")}
	for _,pair in ipairs({{"Pop Star","Gummy Star"},{"Pop Star","Scorching Star"},{"Scorching Star","Gummy Star"},{"Star Shower","Guiding Star"}}) do
		description="Passive: "..pair[2].." / Passive: "..pair[1]
		local title,stars=starInfo()
		assert(title=="Supreme Star Amulet" and stars[1]==pair[1] and stars[2]==pair[2])
	end
	${section("local lastStars", 'passive("Pop Star")')}
	${section('passive("Pop Star")','passive("Scorching Star")')}
	state.syncFlightFeed=function() end
	local shower=${section('farmFolder.AddSwitch("Farm Showers"', 'farmFolder.AddSwitch("Farm Bubbles"')}
	${section('passive("Guiding Star")','passive("Star Saw")')}
	${section('pos.Group("Guiding Star",true)','events.Group("Sprouts", true)')}
	assert(state.hasGuidingStar and not groups["Guiding Star"].hidden and generalHeader.hidden and ownOnly.IsVisible())
	local function visible(folder)
		local n=0
		for _,row in ipairs(folder.rows) do
			if row.d and not row.hidden and row.d.name=="Follow Guiding Star" then n+=1 end
		end
		return n
	end
	assert(visible(pass)==1 and visible(pos)==0)
	description="Passive: Pop Star"
	refreshStars()
	assert(not state.hasGuidingStar and groups["Guiding Star"].hidden and not generalHeader.hidden and not ownOnly.IsVisible())
	assert(visible(pass)==0 and visible(pos)==1)
	assert(not groups["Pop Star"].hidden and not pass.hidden)
	groups["Pop Star"].collapsed=true
	state.refreshStars()
	assert(groups["Pop Star"].collapsed)
	description=""
	state.refreshStars()
	assert(pass.hidden and groups["Pop Star"].hidden)
	assert(${source.split('AddSwitch("Farm Showers"').length-1}==1,"one shared Farm Showers switch")
	for _,value in ipairs({"","Passive: Star Shower","Passive: Pop Star"}) do
		description=value
		state.refreshStars()
		assert(shower.IsVisible() and not farmFolder.hidden,"Farm Showers depends on the equipped passive")
	end
	description="Passive: Guiding Star"
	state.refreshStars()
	assert(not pass.hidden and groups["Pop Star"].hidden and visible(pass)==1 and visible(pos)==0)
	print("Farming cards, field slots and automatic passive visibility OK")
end
do
	local E,handles,saves,buttons={},{},0,{}
	local task={spawn=function()end}
	local Instance={new=function()return {}end}
	local actions,folders={},{}

	local UDim2={fromOffset=function(x,y) return {X=x,Y=y} end}
	local Vector2={new=function(x,y) return {X=x,Y=y} end}
	local w={scale={Scale=1}}
	function w:setTextSize(label,size) label.TextSize=size end
	function w:label() return {} end
	function w:box() return {Parent=true,Destroy=function()end} end
	function w:dragOn(_,fn) table.insert(handles,fn) end
	function w:button(_,_,_,_,_,fn) table.insert(buttons,fn) end
	function w:Notify() end
	function w:Tooltip()end
	function w:animate(node,props) for k,v in pairs(props)do node[k]=v end end
	function w:Overlay() return {} end
	function w:Close()end
	function w:Scroll()return {}end
	function w:Action(_,title,_,_,_,fn) actions[title]=fn end
	w.W,w.H=720,560
	function w:label(_,text,x,y,a,h,role,c,align,edit)
		local l={Text=text}
		if edit then self.input=l end
		return l
	end
	local sc={Parent=true,ScrollingEnabled=true,CanvasPosition={Y=0},AbsolutePosition={Y=0},AbsoluteSize={Y=300},AbsoluteCanvasSize={Y=800}}
	local parent={Parent=true,AbsolutePosition={X=0,Y=0},IsA=function()return false end,
		FindFirstAncestorWhichIsA=function(_,kind) assert(kind=="ScrollingFrame") return sc end}
	${section("local function saveEdit(api)","local function model(api, rows)")}
	${section("function E.rankList(","local namesByKind =")}
	local ranks,refreshes,enabled={},0,{}
	local function render()
		handles,buttons={},{}
		E.rankList({window=w,env={save=function() saves+=1 if saves==2 then error("disk") end end}},parent,0,500,
			{"A","B","C"},ranks,{},function() refreshes+=1 end,{selected=enabled,groupable=true,folders=folders})
	end
	render()
	handles[3]({X=20,Y=180})({X=20,Y=76})
	w.afterDrag()
	assert(ranks.C==1 and ranks.A==2 and ranks.B==3 and sc.ScrollingEnabled and not enabled.C)
	render()
	handles[1]({X=20,Y=76})({X=20,Y=180})
	w.afterDrag()
	assert(refreshes==2 and saves==2 and ranks.C==1 and ranks.A==2 and ranks.B==3)
	render()
	handles[2]({X=20,Y=128})({X=82,Y=76})
	w.afterDrag()
	assert(ranks.A==ranks.C and not enabled.A)
	render()
	assert(#handles==2)
	buttons[1]()
	w.input.Text="Boosts"
	actions.Save()
	assert(folders.A=="Boosts" and folders.C=="Boosts")
	render()
	buttons[3]()
	assert(enabled.A and enabled.C)
	buttons[1]()
	actions.Ungroup()
	assert(ranks.A~=ranks.C and not folders.A)
	render()
	buttons[5]()
	assert(ranks.B==1 and not enabled.B)
	render()
	handles[1]({X=20,Y=76})({X=82,Y=180})
	w.afterDrag()
	assert(ranks.B==ranks.C and enabled.B)
	render()
	buttons[3]()
	actions.Ungroup()
	render()
	w.scale.Scale=0.5
	handles[1]({X=20,Y=100})({X=20,Y=126})
	w.afterDrag()
	assert(ranks.A==2 and sc.ScrollingEnabled)
	print("Drag priority and failed save rollback OK")
end
print("Live configuration: Movement, Glider switches, Walk Speed, Auto Dig, Autofarm, rollback and 50 profile switches OK")
`,"LiveConfig",true);
    await test();
} finally {vm.destroy()}
