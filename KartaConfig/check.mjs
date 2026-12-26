// Run with the same luau-web dependency as RBCResearch. No application startup.
import {readFileSync} from "node:fs";
import {LuauState} from "luau-web";
const source = readFileSync(process.argv[2] ?? "release","utf8").replace(/\r\n/g,"\n");
function section(start,end) {
    const i=source.indexOf(start), j=source.indexOf(end,i);
    if(i<0 || j<i) throw Error(start);
    return source.slice(i,j);
}
const settings=section("local PRECISE_METHOD_SPEED","local cache = {}");
const store=section("-- BEGIN PROFILE DATA","local function waitForLanding");
const registry=section("local S = (function()\n\tlocal function copy(t)","local Typography =");
const bridge=section("local Bridge = (function()","local Editors = (function()");

const controls=section("local patternFolder, faceFolder","ui.Mount()");
for (const name of ["Switch","Slider","Dropdown","TextBox","Modal","BeeModal","AmuletModal","Priorities"])
    console.log(name,controls.split(".Add"+name+"(").length-1);
if (/testrealm-v2|\b(?:writefile|makefolder|delfile)\s*\(/.test(source.replace(store,""))) throw Error("Unmanaged storage or stale loader");
// Pass JSON primitives across the VM boundary. JSON.parse also rejects malformed writes.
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
    const test=vm.loadstring(`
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
local files,dirs,writes = {},{},{}
local fail,truncate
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
	if p==fail then error("disk full") end
	writes[p]=(writes[p] or 0)+1
	if truncate == p then truncate=nil files[p]="{" else files[p]=s end
end
local function delfile(p) assert(p:sub(1,3)=="KK/") files[p]=nil end
local task = {defer=function(fn) fn() end,delay=function(_,fn) return {fn} end,cancel=table.clear}
local warn = function() end
local function boot(id)
	local localPlayer = {UserId=id,Name="Sample"}
	local state,cache = {},{}
	${settings}
	${store}
	K.validateRoute=function(t) return type(t[1])=="table" end
	K.start(function() end)
	K.ready=true
	return K,cfg,state,saveConfig,Profiles
end
local k,c,s,save,Profiles = boot(42)
local file="KK/configs/Preset 1.json"
assert(s.config=="Preset 1" and files[file], k.status)
for _,n in ipairs({"configs","accounts","cache","timers","backups"}) do assert(dirs["KK/"..n]) end
local function count(t)
	local n=0
	for key,v in pairs(t) do
		if type(v)=="table" and next(v) and key~="beepriorities" and key~="goldwindows" and key~="buydrives" and key~="usedrives" then n+=count(v) else n+=1 end
	end
	return n
end
print("Profile fields",count(k.default()))
local r=c.rbc
local function checkCombo(settings,mode,protect,minimum,upgrades)
	assert(settings.combobeemode==mode and settings.combobeeprotect==protect)
	assert(settings.combobeeminround==minimum and settings.combobeeupgradesonly==upgrades)
end
checkCombo(r,"Off",3,1,false)
local beforeCombos=k.parse(json({version=1,settings={rbc={cogconvert=true}}}))
checkCombo(k.snapshot(beforeCombos).rbc,"Off",3,1,false)
assert(beforeCombos.rbc.cogconvert and beforeCombos.rbc.combobeemode==nil)
for _,bad in {{combobeemode="Unknown"},{combobeeprotect=false},{combobeeprotect=11},
	{combobeeminround=0},{combobeeminround=4.5},{combobeeupgradesonly=1}} do
	assert(not pcall(k.parse,json({version=1,settings={rbc=bad}})))
	assert(not pcall(k.parse,json({rbc=bad})))
end
checkCombo(k.snapshot({rbc={combobeemode="Unknown",combobeeprotect=-1,combobeeminround=30}}).rbc,"Off",0,25,false)
r.combobeemode,r.combobeeprotect,r.combobeeminround,r.combobeeupgradesonly="Max Combos",0,25,true
assert(r.whirligig==false and k.snapshot({rbc={cogconvert=true}}).rbc.whirligig==false)
assert(not pcall(k.parse,json({rbc={whirligig="true"}})))
r.whirligig=true
r.goldwindows={}
r.cogupgrades=false
r.passcooldown=0
r.rerollupgmax=0
r.beepriorities.Basic,r.beepriorities.Bomber=2,1
r.beepriorityrounds={Basic=9}
r.upgrades={
	Refactor={true,false,23,{["Round 2"]=true}},
	Autocomplete={true,false,1,{}},
	DDoS={true,false,1,{}},
	Monetize={true,false,1,{}},
	["Multi-Core"]={true,false,1,{}},
}
r.driverules={Blue={true,0,{}, {},false,true,false}}
r.customdice=true
r.dicerules={["Loaded Dice"]={true,1,{["Round 3"]=true},{Red=true,Goo=true},true},["No Dice"]={true,1,25,{["Spider Field"]=true,Honey=true},false}}
r.driverules.Red={true,1,4,{},false,false,false}
r.showerthreshold=32
r.prepareshower=true
r.preparescorch=true
r.scorchfirst=true
r.scorchthreshold=21
r.scorchround=6
r.materials={Stinger={true,15,3,{},true,false,true},Oil={false,1,{["Round 2"]=true},{},false}}
r.usedrives={}
c.toys.materials=true
c.toys.route={{Type="Bees",Data=3},{Type="Bees",Data=1}}
c.amulet.cogpools={Gold={P1={A={false,false,0,2},B={true,false,1,1}}}}
c.amulet.moon4={P1={L={false,true,0}}}
c.webhook.key="secret-42"
c.sprouts.left=33
for _,key in ipairs({"prioritytokens","dupedtokens"}) do
	local old=k.snapshot({autofarm={[key]={Smiley=true,Focus=true}},sprouts={plant=true,enabled=false,amount=4}})
	assert(old.autofarm.farmsmiley and old.autofarm[key].Focus and not old.autofarm[key].Smiley and not old.sprouts.plant)
	old.autofarm.farmsmiley=false
	old.autofarm[key].Smiley=true
	old.sprouts.plant=true
	local new=k.snapshot(old)
	assert(not new.autofarm.farmsmiley and new.sprouts.plant)
end
assert(k.snapshot({sprouts={plant=true,enabled=true}}).sprouts.plant)
local legacyPuffs=k.snapshot({puffshrooms={enabled=true}})
assert(legacyPuffs.puffshrooms.predict==false)
assert(k.snapshot({puffshrooms={predict=true}}).puffshrooms.predict)
local migrated=k.snapshot({sprouts={rarity3={["Epic+"]=true}},serverhop={resethistory=0,hopRanks={Sprout=1}},autofarm={abilityRanks={Link=2},petalRanks={Red=1}}})
assert(migrated.sprouts.rarity3.Legendary and migrated.sprouts.rarity3.Epic and migrated.sprouts.rarity3.Supreme)
assert(migrated.serverhop.resethistory==1 and migrated.serverhop.hopRanks.Sprout==1)
assert(migrated.autofarm.abilityRanks.Link==2 and migrated.autofarm.petalRanks.Red==1)
local cards=k.snapshot({autofarm={priorityVersion=1,farmsmiley=true,prioritytokens={Smiley=true,["Black Bear Morph"]=true},dupedtokens={["Panda Bear Morph"]=true},
	abilityFolders={Smiley="Main",["Bear Morph"]="Main"},abilityRanks={Smiley=1,["Bear Morph"]=1}}})
local savedCards=k.snapshot(cards).autofarm
assert(savedCards.prioritytokens.Smiley and savedCards.prioritytokens["Bear Morph"] and savedCards.dupedtokens["Bear Morph"])
assert(not savedCards.prioritytokens["Black Bear Morph"] and savedCards.abilityFolders.Smiley=="Main")
local grouped=k.snapshot({autofarm={priorityVersion=1,prioritytokens={Focus=true,Inspire=true},
	abilityRanks={Focus=2,Inspire=2,Link=1},lootRanks={Ticket=1,Treat=1},petalRanks={Red=3,Blue=3}}})
local restored=k.snapshot(grouped).autofarm
assert(restored.abilityRanks.Focus==2 and restored.abilityRanks.Inspire==2 and restored.abilityRanks.Link==1)
assert(restored.prioritytokens.Focus and restored.prioritytokens.Inspire)
assert(restored.lootRanks.Ticket==1 and restored.lootRanks.Treat==1 and restored.petalRanks.Blue==3 and restored.petalRanks.Red==3)
local choice=k.snapshot({sprouts={sproutRanks={Rare=1,Supreme=7}},autofarm={guidingOwnOnly=true}})
assert(choice.sprouts.sproutRanks.Rare==1 and choice.sprouts.sproutRanks.Supreme==7 and choice.autofarm.guidingOwnOnly)
local lob=k.snapshot({autofarm={farmlobs=true,lobRanks={Inspire=1,Focus=2}},detected={fastlobtween=true,fastloballowed={Focus=true}}})
assert(lob.autofarm.farmlobs and lob.autofarm.lobRanks.Focus==2)
assert(lob.detected.fastlobtween and lob.detected.fastloballowed.Focus and not lob.detected.fastloballowed.Inspire)
assert(not k.snapshot({}).detected.fastlobtween and not k.snapshot({}).autofarm.farmlobs)
do
	local defaults = k.default()
	assert(defaults.ant.waitforbees==false and k.snapshot({ant={enabled=true}}).ant.waitforbees==false)
	for _,bad in {1,"false",{}} do
		local settings={ant={waitforbees=bad}}
		assert(not pcall(k.parse,json({version=1,settings=settings})))
		assert(k.snapshot(settings).ant.waitforbees==false)
	end
	assert(defaults.vars.walkspeedmethod=="Flat" and defaults.vars.tweenmethod=="Flat")
	assert(defaults.vars.walkspeedadaptivebonus==0 and defaults.vars.tweenadaptivebonus==0)
	for _,key in {"glidertweencover","smartgliderdash"} do
		assert(defaults.vars[key]==false and k.snapshot({vars={movement="Tween"}}).vars[key]==false)
		for _,bad in {1,"true",{}} do
			local settings={vars={[key]=bad}}
			assert(not pcall(k.parse,json({version=1,settings=settings})))
			assert(k.snapshot(settings).vars[key]==false)
		end
	end
	assert(defaults.detected.fastcombococonuttween==false and defaults.detected.fastcoconuttween==false)
	assert(defaults.vars.walkdynamic==nil and defaults.vars.walkspeed2==nil)
	for _,key in {"background","fastraretween","rares"} do assert(defaults.detected[key]==nil) end
	for _,pair in {{1,0},{1.128,13},{1.5,50},{1.8,50},{2,50},{2.1,0},{0.5,0},{"bad",0}} do
		local settings={vars={walkdynamic=true,walkspeed2=pair[1]},detected={background=true,fastraretween=true,rares={Ticket=true}}}
		for _,src in {k.snapshot(settings),k.parse(json(settings)),k.parse(json({version=1,settings=settings}))} do
			local v,d=src.vars,src.detected
			assert(v.walkspeedmethod=="Recommended: Adaptive" and (v.walkspeedadaptivebonus or 0)==pair[2])
			assert(v.walkdynamic==nil and v.walkspeed2==nil)
			assert(d.fastraretween==nil and d.rares==nil and d.background==nil)
		end
		assert(settings.vars.walkdynamic and settings.detected.rares.Ticket, "snapshot mutated input")
	end
	local fixed=k.snapshot({vars={walkdynamic=false,walkspeed2=1.5}})
	assert(fixed.vars.walkspeedmethod=="Flat" and fixed.vars.walkspeedadaptivebonus==0)
	local clamped=k.snapshot({vars={tweenmethod="bad",tweenadaptivebonus=99,walkspeedadaptivebonus=-1}})
	assert(clamped.vars.tweenmethod=="Flat" and clamped.vars.tweenadaptivebonus==50 and clamped.vars.walkspeedadaptivebonus==0)
	for _,prefix in {"walkspeed","tween"} do
		local method,bonus=prefix.."method",prefix.."adaptivebonus"
		for _,vars in {{[method]="Unknown"},{[bonus]=-1},{[bonus]=50.5},{[bonus]=51},{[bonus]=false}} do
			assert(not pcall(k.parse,json({version=1,settings={vars=vars}})))
		end
	end
end
local hopDefaults=k.snapshot({})
assert(hopDefaults.serverhop.enabled==false and hopDefaults.serverhop.waitforworld==true)
assert(hopDefaults.serverhop.mindelay==3 and hopDefaults.serverhop.maxfailures==5)
assert(hopDefaults.serverhop.avoidvisited==true and hopDefaults.serverhop.resethistory==50)
assert(not hopDefaults.serverhop.sprout.enabled and not hopDefaults.serverhop.vicious.enabled)
assert(not hopDefaults.serverhop.windy.enabled and not hopDefaults.serverhop.fireflies.enabled)
assert(hopDefaults.serverhop.fireflies.fieldsblacklist==false)
local hopProfile=k.snapshot({serverhop={enabled=true,waitforworld=false,mindelay=15,
	maxfailures=7,avoidvisited=false,resethistory=20,
	sprout={enabled=true},vicious={enabled=true},windy={enabled=true},
	fireflies={enabled=true,fieldsblacklist={["Dandelion Field"]=true}}}})
assert(hopProfile.serverhop.enabled and not hopProfile.serverhop.waitforworld)
assert(hopProfile.serverhop.mindelay==10 and hopProfile.serverhop.maxfailures==7)
assert(hopProfile.serverhop.resethistory==20 and hopProfile.serverhop.sprout.enabled)
assert(hopProfile.serverhop.vicious.enabled and hopProfile.serverhop.windy.enabled)
assert(hopProfile.serverhop.fireflies.enabled and hopProfile.serverhop.fireflies.fieldsblacklist["Dandelion Field"])
for _,limit in ipairs({0,1,20,21,99,100}) do
	local x=k.snapshot({autofarm={comboamount=limit},misc={sprinkleronly=true}})
	assert(x.autofarm.comboamount==(limit==100 and 0 or limit) and x.misc.sprinkleronly)
end
c.autofarm.comboamount,c.misc.sprinkleronly=99,true
c.vars.tweenmethod,c.vars.walkspeedmethod="Recommended: Adaptive","Recommended: Adaptive"
c.vars.tweenadaptivebonus,c.vars.walkspeedadaptivebonus=50,1
c.ant.waitforbees=true
c.vars.glidertweencover,c.vars.smartgliderdash=true,true
c.detected.fastcoconuttween,c.detected.fastcombococonuttween=false,true
local full=json(k.snapshot(c))
k.flush(true)
assert(not files[file]:find("secret%-42") and not files[file]:find('"left"'))
local k2,c2=boot(42)
local exportedVars=k.parse(k.export("Preset 1")).vars
assert(c2.ant.waitforbees and k.parse(k.export("Preset 1")).ant.waitforbees)
assert(c2.vars.glidertweencover and c2.vars.smartgliderdash)
assert(exportedVars.glidertweencover and exportedVars.smartgliderdash)
assert(c2.rbc.whirligig==true)
checkCombo(c2.rbc,"Max Combos",0,25,true)
checkCombo(k.parse(k.export("Preset 1")).rbc,"Max Combos",0,25,true)
assert(json(k2.snapshot(c2))==full and c2.webhook.key=="secret-42")
local snap=k.snapshot(c)
r.beepriorityrounds.Basic=3
assert(snap.rbc.beepriorityrounds.Basic==9)
local base=writes[file]
for i=1,50 do c.vars.walkspeed=i save() end
assert(writes[file]==base)
k.job[1]()
assert(writes[file]==base+1 and k.status=="Saved")
local prior=files[file]
for _,mode in ipairs({"error","truncate"}) do
	c.vars.walkspeed=55
	if mode=="error" then fail=file else truncate=file end
	assert(not pcall(k.commit) and files[file]==prior and k.status=="Save failed")
	fail=nil
end
k.flush(true)
files[file]="{"
local recovered,recoveredCfg=boot(42)
assert(recoveredCfg.vars.walkspeed==50 and files[file]==prior)
k.create("Two",{rbc={enabled=false,maxround="bad",driverules=5},toys={wealthclock=false}})
for _,bad in ipairs({"Two","two","../x","NUL","a.","a/b",""}) do assert(not pcall(k.create,bad,c)) end
k.bindAccount("Preset 1")
k.rename("Preset 1","One")
assert(s.config=="One" and not files[file])
k.switch("Two")
assert(c.vars.glidertweencover==false and c.vars.smartgliderdash==false)
assert(c.rbc==r and r.whirligig==false and r.maxround==15 and c.toys.wealthclock==false and r.upgrades==false)
checkCombo(r,"Off",3,1,false)
k.switch("One")
assert(c.vars.glidertweencover and c.vars.smartgliderdash)
assert(r.whirligig==true and c.rbc.goldwindows and next(c.rbc.goldwindows)==nil and c.rbc.beepriorityrounds.Basic==3)
checkCombo(r,"Max Combos",0,25,true)
local other,otherCfg=boot(77)
other.bindAccount("Two")
local _,_,a=boot(42)
local _,_,b=boot(77)
assert(a.config=="One" and b.config=="Two" and otherCfg.webhook.key=="")
k.bind(c.vars,"late","T",function(v) return v==true end)
assert(k.default().vars.late==false)
c.vars.late=true
k.flush(true)
local newer,loaded=boot(42)
newer.bind(loaded.vars,"late","T",function(v) return v==true end)
assert(loaded.vars.late==true)
${registry}
${bridge}
k.create("Diff check",k.current())
local diffFile="KK/configs/Diff check.json"
local priorWrites=writes[diffFile]
assert(#k.compare("Diff check",S.Registry)==0)
local original=c.misc.anonymous
c.misc.anonymous=not original
local changes,details=k.compare("Diff check",S.Registry)
assert(#changes==1 and changes[1]=="misc.anonymous" and details[changes[1]])
assert(writes[diffFile]==priorWrites and c.misc.anonymous~=original and s.config=="One")
assert(not pcall(k.parse,'{"misc":{"anonymous":true},"vars":{"walkspeed":"bad"}}'))
assert(not pcall(k.parse,json({serverhop={enabled=true,mindelay=121}})))
assert(not pcall(k.parse,json({serverhop={maxfailures=0}})))
assert(not pcall(k.parse,json({serverhop={resethistory=501}})))
assert(not pcall(k.parse,json({serverhop={enabled="yes"}})))
assert(pcall(k.parse,json({misc={anonymous=true}})),"old profile without serverhop must remain valid")
assert(k.readServerHopSession()==nil)
assert(k.writeServerHopSession({version=1,place=1,jobs={{id="job-A",at=1}},hops=1})==true)
local savedHopSession=k.readServerHopSession()
assert(savedHopSession.version==1 and savedHopSession.hops==1 and savedHopSession.jobs[1].id=="job-A")
files["KK/backups/cache_42-serverhop.1.json"]=json({version=1,place=1,jobs={{id="old-session",at=1}}})
k.clearServerHopSession()
assert(k.readServerHopSession()==nil)
assert(files["KK/backups/cache_42-serverhop.1.json"]==nil)
assert(not pcall(k.delete,"one"))
c.misc.anonymous=original
k.delete("Diff check")
local ui=Bridge({SettingsRegistry=S.Registry,AssetProvider={new=function() return {} end}},
	{config=c,store=k,save=save},{},{})
local folder=ui.AddTab("Config").AddFolder("Spec")
local toggle=folder.AddSwitch("Enabled",nil,"rbc","enabled")
local slider=folder.AddSlider("Limit",nil,4,25,"rbc","maxround")
local multi=folder.AddDropdown("Windows",{"Early","Late"},nil,nil,"rbc","goldwindows",{Multiple=true})
local duplicate=folder.AddSlider("Same limit",nil,4,25,"rbc","maxround")
slider.Set(18)
assert(duplicate.Get()==18)
toggle.Set(true)
multi.Set({Late=true})
local imageFolder=ui.AddTab("Server Hop").AddFolder("Events")
local sproutHop=imageFolder.AddSwitch("Sprout Hop",nil,c.serverhop.sprout,"enabled",{Image="serverhop/sprout",Icon="Sprout"})
assert(ui.registry.defs[sproutHop.id].image=="serverhop/sprout")
assert(ui.registry.defs[sproutHop.id].icon=="Sprout")
assert(not c.serverhop.sprout.enabled)
sproutHop.Set(true)
assert(c.serverhop.sprout.enabled)
sproutHop.Set(false)
local mainHop=imageFolder.AddSwitch("Enable Server Hop",nil,"serverhop","enabled")
mainHop.Set(true)
assert(c.serverhop.enabled)
mainHop.Set(false)
assert(not c.serverhop.enabled)
k.sync=function() for _,h in pairs(ui.bindings) do h.Sync() end end
do
	local cfg=c
	local rbcBeePriorityFolder=ui.AddTab("RBC").AddFolder("Bee Priorities")
	${section("-- BEGIN RBC COMBO BEES UI","-- END RBC COMBO BEES UI")}
	local rows=rbcBeePriorityFolder.rows
	local mode=rows[1].handle
	local function checkControls(value,protect,minimum,upgrades)
		assert(mode.Get()==value and mode.IsVisible())
		for i=2,4 do assert(rows[i].handle.IsVisible()==(value~="Off")) end
		assert(rows[2].handle.Get()==protect and rows[3].handle.Get()==minimum and rows[4].handle.Get()==upgrades)
		checkCombo(r,value,protect,minimum,upgrades)
	end
	checkControls("Max Combos",0,25,true)
	for _,value in {"Off","Tie-Breaker","Complete First","Max Combos"} do
		mode.Set(value)
		checkControls(value,0,25,true)
	end
	rows[2].handle.Set(10)
	rows[3].handle.Set(8)
	k.switch("Two")
	assert(toggle.Get()==false and slider.Get()==15 and multi.Get().Early)
	checkControls("Off",3,1,false)
	k.switch("One")
	assert(toggle.Get() and slider.Get()==18 and multi.Get().Late and not multi.Get().Early)
	checkControls("Max Combos",10,8,true)
end
local frame={GetPropertyChangedSignal=function(_,prop) return prop end}
local window={themes={Palettes={Night=true}},root={Parent=frame},gui=frame,
	SetTheme=function(w,v) w.theme=v end,listen=function(w,key,cb) w[key]=cb end}
ui.window=window
ui.appearance={"scale","motion"}
ui.registry:Register({id="scale",name="Scale",kind="S",default=100,min=75,max=108})
ui.registry:Register({id="motion",name="Motion",kind="T",default=true})
k.appearance(ui)
ui.registry:Set("scale",86)
ui.registry:Set("motion",false)
ui.registry:Pin(toggle.id,true)
window:SetTheme("Night")
window.drag=true
frame.Position={X={Scale=0.5,Offset=-20},Y={Scale=0.5,Offset=40}}
window.Position()
k.flush()
local prefs=boot(42).prefs
assert(prefs.scale==86 and prefs.motion==false and prefs.theme=="Night" and prefs.x==-20 and prefs.y==40 and prefs.pins[toggle.id])
local legacy=json({rbc={rerollbeesmax=0,materials={}},webhook={key="leak"},toys={route={{Type="Bees",Data=2,apiKey="leak"}}}})
dirs.atlas=true
files["atlas/Legacy.json"]=legacy
files["atlas/Two.json"]=legacy
files["atlas/bad.json"]="{"
local before=files["KK/configs/Two.json"]
files["atlas-Sample.json"]="Legacy.json"
files["atlascache-Sample.json"]=json({Blender=1234})
files["atlasplanters-Sample.json"]=json({swirled={Test=666}})
local migration=boot(42)
assert(migration.prompt)
local function atlasStatus(store,name)
	for _,row in ipairs(store.atlasRows()) do if row.name==name then return row.status end end
end
assert(atlasStatus(migration,"Two")=="Name taken")
assert(atlasStatus(migration,"Legacy")=="Available")
print(migration.migrate())
assert(atlasStatus(boot(42),"Legacy")=="Imported")
assert(atlasStatus(migration,"bad")=="Available")
files["atlas/Solo.json"]=json({autofarm={comboamount=100},misc={sprinkleronly=true},webhook={key="leak"}})
assert(atlasStatus(migration,"Solo")=="Available")
migration.importAtlas("Solo")
assert(not pcall(migration.importAtlas,"Solo"))
assert(not files["KK/configs/Solo.json"]:find("leak"))
local solo=HttpService:JSONDecode(migration.export("Solo")).settings
assert(solo.autofarm.comboamount==0 and solo.misc.sprinkleronly and not solo.misc.follow)
migration.rename("Solo","Renamed Atlas")
assert(atlasStatus(migration,"Solo")=="Imported")
migration.delete("Renamed Atlas")
assert(atlasStatus(migration,"Solo")=="Available")
files["atlas/Solo.json"]=nil
migration.flush()
assert(files["KK/cache/42.json"] and migration.timers.swirled.Test==666)
assert(files["atlas/Legacy.json"]==legacy and files["KK/configs/Two.json"]==before)
assert(not files["KK/configs/Legacy.json"]:find("leak"))
assert(not migration.export("One"):find("secret%-42"))
migration.switch("Legacy")
migration.dismiss()
assert(not boot(42).prompt)
migration.duplicate("Legacy","Duplicate")
migration.delete("Duplicate")
assert(not isfile("KK/configs/Duplicate.json"))
migration.switch("One","reset")
migration.switch("One","restore")
local legacyFirst=json({autofarm={enabled=true}})
files["atlas/Preset 1.json"]=legacyFirst
files["KK/configs/Preset 1.json"]=nil
files["KK/backups/configs_Preset 1.1.json"]=nil
local first,_,firstState=boot(99)
assert(firstState.config~="Preset 1")
first.migrate()
assert(files["atlas/Preset 1.json"]==legacyFirst and files["KK/configs/Preset 1.json"])
k.fields={Blue={"Pine"},Red={},White={}}
assert(k.snapshot({boosters={fieldsblacklist={Pine=true}}}).boosters.fieldsblacklistBlue.Pine)
assert(not k.snapshot({boosters={fieldsblacklist={Pine=true},fieldsblacklistBlue={}}}).boosters.fieldsblacklist)
assert(not pcall(migration.parse,'{"version":99,"settings":{}}'))
-- The last loaded profile becomes the next launch profile automatically.
local auto = boot(101)
auto.create("Auto One", auto.default())
auto.create("Auto Two", auto.default())
auto.switch("Auto Two")
assert(auto.account.profile == "Auto Two" and auto.account.autoload == true)
local autoNext, _, autoNextState = boot(101)
assert(autoNextState.config == "Auto Two", tostring(autoNextState.config))
autoNext.disableAutoload()
assert(autoNext.account.autoload == false)
autoNext.switch("Auto One")
assert(autoNext.account.profile == "Auto One" and autoNext.account.autoload == false)
local manual, _, manualState = boot(101)
assert(manualState.config == "Preset 1", tostring(manualState.config))
manual.bindAccount("Auto One")
assert(manual.account.autoload == true)
local rebound, _, reboundState = boot(101)
assert(reboundState.config == "Auto One", tostring(reboundState.config))
-- A selected profile with no valid copy falls back to another valid profile.
local broken = boot(102)
broken.create("Broken Profile", broken.default())
files["KK/configs/Broken Profile.json"] = "{"
for i=1,3 do files["KK/backups/configs_Broken Profile."..i..".json"]=nil end
files["KK/accounts/102.json"] = json({profile="Broken Profile",autoload=true})
local recovered, _, recoveredState = boot(102)
assert(recovered.recovered == true and recovered.status == "Recovered", tostring(recovered.status))
assert(recoveredState.config == "Preset 1", tostring(recoveredState.config))
assert(files["KK/configs/Broken Profile.json"] == "{")
assert(recovered.account.profile == "Preset 1")
-- With no readable profile at all a recovery profile is created instead of aborting startup.
do
	local savedFiles, savedDirs = files, dirs
	files, dirs = {}, {}
	local only = boot(103)
	only.create("Only Profile", only.default())
	files["KK/configs/Only Profile.json"] = "{"
	for i=1,3 do files["KK/backups/configs_Only Profile."..i..".json"]=nil end
	files["KK/configs/Preset 1.json"] = nil
	for i=1,3 do files["KK/backups/configs_Preset 1."..i..".json"]=nil end
	files["KK/accounts/103.json"] = json({profile="Only Profile",autoload=true})
	local fallback, _, fallbackState = boot(103)
	assert(fallback.recovered == true)
	assert(fallbackState.config == "Recovered", tostring(fallbackState.config))
	assert(files["KK/configs/Recovered.json"] and fallback.account.profile == "Recovered")
	files, dirs = savedFiles, savedDirs
end
local manager = boot(301)
local migrated=manager.snapshot({boosters={allowed={["Field Booster"]=true}}})
assert(migrated.rbc.fieldboosters["Field Booster"])
migrated.rbc.fieldboosters={}
migrated.rbc.dicerules={Glitter={true,1,3,{Red=true},false,3}}
local again=manager.snapshot(migrated)
assert(not again.rbc.fieldboosters["Field Booster"])
assert(again.rbc.dicerules.Glitter[6]==3)
manager.create("Zed",manager.default())
manager.create("Alpha",manager.default())
manager.order({"Zed","Alpha"})
manager.assign("302","Zed")
assert(manager.accounts().Zed[1]=="302")
assert(not pcall(manager.assign,"302","Alpha"))
manager.rename("Zed","Renamed")
manager.flush()
assert(boot(301).list()[1]=="Renamed")
assert(manager.accounts().Renamed[1]=="302")
manager.assign("302",nil,"Renamed")
assert(not manager.accounts().Renamed)
manager.overwrite("Alpha")
manager.delete("Renamed")
assert(manager.list()[1]=="Alpha")
for _,key in ipairs({"star3","rbc3"}) do
	local path="KK/configs/Invalid.json"
	local raw=json({amulet={[key]=123}})
	files[path]=raw
	assert(not pcall(manager.switch,"Invalid"))
	files["KK/accounts/304.json"]=json({profile="Invalid",autoload=true})
	fail="KK/backups/configs_Invalid.1.json"
	assert(not pcall(manager.delete,"Invalid"))
	assert(files[path]==raw and manager.accounts().Invalid[1]=="304")
	fail=nil
	manager.delete("Invalid")
	assert(not manager.accounts().Invalid)
	assert(not files[path] and files["KK/backups/configs_Invalid.1.json"]==raw)
end
assert(not pcall(manager.delete,manager.account.profile))
print("KartaConfig checks passed")
`,"KartaConfig",true);
    await test();
} finally {vm.destroy()}
