import {farmingRuntime} from "./FarmingRuntime.mjs";
// Atlas 1.2 Rewrite R6 import compatibility. No application startup.
import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {LuauState} from "luau-web";

const source = readFileSync(new URL("../release", import.meta.url), "utf8").replace(/\r\n/g, "\n");
function section(start, end) {
    const i = source.indexOf(start), j = source.indexOf(end, i);
    if (i < 0 || j < i) throw Error(start);
    return source.slice(i, j);
}
const settings = section("local PRECISE_METHOD_SPEED", "local cache = {}");
const store = section("-- BEGIN PROFILE DATA", "local function waitForLanding");
const defaults = JSON.parse(readFileSync(new URL("./fixtures/atlas-r6-default.json", import.meta.url), "utf8"));
const clone = (value) => JSON.parse(JSON.stringify(value));
const cases = {};

cases.default = clone(defaults);
cases.noAmulet = clone(defaults);
delete cases.noAmulet.amulet;
cases.disabledAmulet = clone(defaults);
for (const key of Object.keys(cases.disabledAmulet.amulet)) cases.disabledAmulet.amulet[key] = false;
cases.disabledAmulet.amulet.moonenabled = false;
cases.disabledAmulet.amulet.starenabled = false;
cases.partialAmulet = clone(defaults);
cases.partialAmulet.amulet = {
    ...cases.partialAmulet.amulet,
    ant: true,
    ant2: {Type: "Diamond", P1: {["+ Bee Attack"]: [true, true, 5]}},
    antold: false,
};
cases.fullAmulet = clone(defaults);
cases.fullAmulet.amulet = {
    ant: true, ant2: {Type: "Diamond", P1: {["+ Bee Attack"]: [true, true, 5]}}, antold: true,
    kb: true, kb2: {Type: "Gold", P1: {["+ Bee Attack"]: [true, false, 1]}}, kbold: false,
    snail: true, snail2: {Type: "Silver", P1: {["+ Bee Attack"]: [true, true, 2]}}, snailold: true,
    moon: {P1: {["+ Bee Attack"]: [true, true, 0]}},
    star: {Type: "Supreme", P1: {["+ Bee Attack"]: [true, true, 0]}, P2: {["+ Bee Attack"]: [true, false, 1]}},
    rolldouble: true,
    cog: true, cog2: {Type: "Gold", P1: {["+ Bee Attack"]: [true, false, 0, 2]}}, cogold: true,
};
cases.oldKeys = clone(defaults);
Object.assign(cases.oldKeys.autofarm, {
  xflame:true, xflametokens:23, dupedtokens:true, dupedtokens2:{Focus:true},
  smileyboosts:true, smileyboosts2:{red:[true,8],focus:[false,10]},
});
Object.assign(cases.oldKeys.detected, {
    fastcombococonut:true, fastcoconut:false, tprare:true, rares:{Ticket:true}, fastraretween:true, background:true,
});
Object.assign(cases.oldKeys.vars, {smartws:true, wsenabled:true, walkspeed2:1.324});
cases.oldKeys.rbc.minround = 9;
cases.oldKeys.rbc.quitround = true;
cases.oldKeys.rbc.disableround = true;
cases.oldKeys.rbc.rerollquestsmin = 12;
cases.oldKeys.rbc.rerollupgradesmax = 0;
cases.oldKeys.rbc.upgrades = true;
cases.oldKeys.rbc.upgrades2 = {Refactor: [true, false, 2, {["Round 8"]: true}]};
cases.oldKeys.rbc.beepriority = {Basic: [2, 5], Bomber: [1, 3]};
cases.oldKeys.rbc.materials = false;
cases.oldKeys.rbc.materials2 = false;
cases.oldKeys.rbc.buydrives = false;
cases.oldKeys.amulet.ant = true;
cases.oldKeys.amulet.ant2 = {Type: "Diamond", P1: {["+ Bee Attack"]: [true, true, 5]}};
cases.oldKeys.amulet.antold = false;
cases.mixed = clone(defaults);
cases.mixed.ant = {waitforbees:true};
Object.assign(cases.mixed.detected, {fastcombococonut:true, fastcombococonuttween:false, fastcoconut:true});
Object.assign(cases.mixed.vars, {smartws:true, walkspeed2:1.45, walkspeedmethod:"Flat", walkspeedadaptivebonus:4});
Object.assign(cases.mixed.vars, {glidertweencover:true, smartgliderdash:true});
cases.mixed.rbc.minround = 9;
cases.mixed.rbc.quitround = true;
cases.mixed.rbc.rerollupgradesmax = 4;
cases.mixed.rbc.maxround = 17;
cases.mixed.rbc.stoproundend = false;
cases.mixed.rbc.rerollupgmax = 0;
cases.mixed.rbc.beeprioritiesenabled = false;
cases.mixed.rbc.beepriorities = {Basic: 2};
cases.mixed.rbc.beepriorityrounds = {Basic: 7};
Object.assign(cases.mixed.rbc, {
    combobeemode: "Complete First", combobeeprotect: 0, combobeeminround: 25, combobeeupgradesonly: true,
});
cases.mixed.autofarm.autopopstar = false;
cases.mixed.toys.stackmethod = "Stickers";
cases.mixed.misc.bqdel2 = false;
cases.mixed.amulet.ant = true;
cases.mixed.amulet.ant2 = {Type: "Diamond", P1: {["+ Bee Attack"]: [true, true, 5]}};
cases.mixed.amulet.ant3 = "Gold";
cases.mixed.amulet.ant4 = {P1: {["+ Bee Attack"]: [true, false, 3]}};
cases.invalid = clone(defaults);
cases.invalid.ant = {waitforbees:1};
Object.assign(cases.invalid.vars, {smartws:true, tweenmethod:"Unknown", tweenadaptivebonus:51});
Object.assign(cases.invalid.vars, {glidertweencover:"true", smartgliderdash:1});
cases.invalid.rbc.passcooldown = 30;
Object.assign(cases.invalid.rbc, {
    combobeemode: "Unknown", combobeeprotect: 3.5, combobeeminround: 26, combobeeupgradesonly: "false",
});
cases.invalid.autofarm.enabled = "yes";
cases.invalid.amulet.cogtiers = false;
cases.invalid.amulet.cogpools = false;
cases.invalid.rbc.goldwindows = false;
cases.invalid.amulet.cog2 = {Type: "Gold"};
cases.unsupported = clone(defaults);
cases.unsupported.assist = {enabled: true, combococonuts: false, showers: false};
cases.unsupported.autofarm.foo = true;
cases.unsupported.rbc.materials = true;
cases.unsupported.rbc.materials2 = {["Round 1"]: {Gumdrops: [true, 1]}};
cases.unsupported.rbc.mask = true;
cases.unsupported.rbc.homepage = true;
cases.unsupported.amulet.moonenabled = true;
cases.unsupported.amulet.starenabled = true;

let stream = [];
function feed(v) {
    if (v && typeof v === "object") {
        stream.push("table");
        for (const [k, x] of Object.entries(v)) {
            stream.push(Array.isArray(v) ? Number(k) + 1 : k);
            feed(x);
        }
        stream.push(false);
    } else stream.push(typeof v, v);
}
const vm = await LuauState.createAsync({
    parse(raw) { stream = []; feed(JSON.parse(raw)); },
    take() { return stream.shift(); },
    quote(v) { return JSON.stringify(v); },
});
try {
    vm.loadstring(source, "CompileOnly", true);
    const test = vm.loadstring(`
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
	writes[p]=(writes[p] or 0)+1
	files[p]=s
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
	return K,cfg,state,saveConfig
end
local migration, mc = boot(42)
local cases = HttpService:JSONDecode([==[${JSON.stringify(cases)}]==])
local function has(list,field)
	for _,entry in ipairs(list) do if entry.field==field then return entry.reason end end
end
local function parseCase(name)
	migration.lastImport=nil
	local ok,result=pcall(migration.parse,HttpService:JSONEncode(cases[name]))
	assert(ok, name..": "..tostring(result))
	assert(migration.lastImport, name..": missing report")
	assert(#migration.lastImport.errors==0, name..": critical errors")
	return result,migration.lastImport,migration.snapshot(result)
end
local function assertAllFalse(amulet,label)
	for _,key in ipairs({"ant","kb","snail","sb","rbc"}) do assert(amulet[key]==false,label.." activated amulet."..key) end
	for _,key in ipairs({"ant2","kb2","snail2","sb2","rbc2"}) do assert(amulet[key]==false,label.." activated amulet."..key) end
	for _,key in ipairs({"ant4","kb4","snail4","sb4","moon4","rbc4","star4"}) do assert(amulet[key]==false,label.." activated amulet."..key) end
	assert(amulet.moon3==false and amulet.star3==false,label.." activated amulet tier")
	assert(next(amulet.cogtiers)==nil and next(amulet.cogpools)==nil,label.." activated Cog Amulet")
end

-- Fully standard Atlas 1.2 R6 profile.
local raw,report,snap=parseCase("default")
assert(#report.defaults==1 and report.defaults[1].field=="rbc.buydrives")
assert(has(report.unsupported,"rbc.goldcogmax"))
assert(has(report.unsupported,"hive.buyeggs") and has(report.unsupported,"hive.buyrj"))
assert(#report.unsupported<=5)
assert(raw.rbc.maxround==14 and not raw.rbc.stoproundend and not raw.rbc.disableroundend)
assert(snap.autofarm.autopopstar and snap.autofarm.autogummystar and snap.autofarm.autoscorchingstar)
assert(not snap.autofarm.autosprinkler and snap.autofarm.farmpetals and snap.autofarm.ignorehoneytokens)
assert(snap.autofarm.autoguidingstar==false)
assert(raw.autoquest.claim2==false and raw.autoquest.blooms==false)
assert(raw.convert.convertHoney and raw.convert.convertHoneyAt==100)
assert(raw.toys.stackmethod=="Tickets" and raw.toys.stickerstacker==false)
assert(raw.combat.killAphid and raw.combat.giftedvicious==false)
assert(raw.hive.amount==50 and raw.hive.mutas3==false)
assert(raw.antilag.stations==false and raw.antilag.marks==nil)
assert(raw.planters.nectar.comfortingmin2==16 and raw.planters.rewards.smoothie==false)
assert(raw.sprouts.rarity3==false and raw.puffshrooms.blacklistedfields==false)
assert(snap.vars.walkspeedmethod=="Flat" and snap.vars.walkspeedadaptivebonus==0)
assert(snap.ant.waitforbees==false)
assert(snap.vars.glidertweencover==false and snap.vars.smartgliderdash==false)
assert(snap.vars.walkdynamic==nil and snap.vars.walkspeed2==nil and snap.vars.smartws==nil)
assert(not snap.detected.fastcoconuttween and not snap.detected.fastcombococonuttween)
assert(snap.rbc.whirligig==false)
local function comboDefaults(r)
    assert(r.combobeemode=="Off" and r.combobeeprotect==3 and r.combobeeminround==1 and r.combobeeupgradesonly==false)
end
comboDefaults(snap.rbc)
assert(snap.rbc.buydrives and next(snap.rbc.buydrives)==nil)
assertAllFalse(snap.amulet,"default")

-- Missing section and explicitly disabled amulets stay inactive.
local nraw,nreport,nsnap=parseCase("noAmulet")
assertAllFalse(nsnap.amulet,"noAmulet")
assert(#nreport.errors==0)
local draw,dreport,dsnap=parseCase("disabledAmulet")
assertAllFalse(dsnap.amulet,"disabledAmulet")
assert(not pcall(migration.parse,json({misc={anonymous=true},vars={walkspeed="bad"}})))

-- Partial amulet configuration transfers without enabling unrelated amulets.
local praw,preport,psnap=parseCase("partialAmulet")
assert(psnap.amulet.ant==true and psnap.amulet.ant2==false and psnap.amulet.ant3=="Diamond")
assert(psnap.amulet.ant4 and psnap.amulet.ant4.P1["+ Bee Attack"][1]==true)
assert(psnap.amulet.kb==false and psnap.amulet.snail==false and psnap.amulet.rbc==false)
assert(psnap.amulet.moon4==false and psnap.amulet.star4==false)

-- Fully configured Atlas amulets map to Karta's tier/pool model.
local fraw,freport,fsnap=parseCase("fullAmulet")
assert(fsnap.amulet.ant and fsnap.amulet.ant2 and fsnap.amulet.ant3=="Diamond")
assert(fsnap.amulet.ant4.P1["+ Bee Attack"][1]==true)
assert(fsnap.amulet.kb and not fsnap.amulet.kb2 and fsnap.amulet.kb3=="Gold")
assert(fsnap.amulet.snail and fsnap.amulet.snail2 and fsnap.amulet.snail3=="Silver")
assert(fsnap.amulet.moon4 and fsnap.amulet.moon4.P1["+ Bee Attack"][1]==true)
assert(fsnap.amulet.star3=="Supreme" and fsnap.amulet.star4.P2["+ Bee Attack"][1]==true)
assert(fsnap.amulet.rbc and fsnap.amulet.rbc2 and fsnap.amulet.cogtiers.Gold==true)
assert(fsnap.amulet.cogpools.Gold.P1["+ Bee Attack"][1]==true)
assert(fsnap.misc.rolldouble==true)
assert(fsnap.amulet.moonenabled==nil and fsnap.amulet.starenabled==nil)

-- Legacy Atlas RBC key names and rule tables.
local oraw,oreport,osnap=parseCase("oldKeys")
assert(osnap.vars.walkspeedenabled and osnap.vars.walkspeedmethod=="Recommended: Adaptive" and osnap.vars.walkspeedadaptivebonus==32)
assert(osnap.detected.fastcombococonuttween and not osnap.detected.fastcoconuttween)
assert(not has(oreport.unsupported,"detected.fastcombococonut"))
for _,key in {"tprare","fastraretween","rares","background"} do
	assert(oraw.detected[key]==nil and not has(oreport.unsupported,"detected."..key) and not has(oreport.defaults,"detected."..key))
end
assert(osnap.rbc.maxround==8 and osnap.rbc.stoproundend and osnap.rbc.disableroundend)
assert(osnap.rbc.rerollmin==12 and osnap.rbc.rerollupgmax==0)
assert(osnap.rbc.upgradesenabled and osnap.rbc.upgrades.Refactor[1]==true)
assert(osnap.rbc.upgrades.Refactor[4]["Round 8"]==true)
assert(osnap.rbc.beeprioritiesenabled and osnap.rbc.beepriorities.Bomber==1 and osnap.rbc.beepriorityrounds.Bomber==3)
assert(not osnap.rbc.materials and not osnap.rbc.materialsenabled)
assert(osnap.rbc.buydrives and next(osnap.rbc.buydrives)==nil)

-- Mixed Atlas/Karta data keeps the current Karta fields authoritative.
local mraw,mreport,msnap=parseCase("mixed")
assert(msnap.vars.walkspeedmethod=="Flat" and msnap.vars.walkspeedadaptivebonus==4)
assert(msnap.ant.waitforbees==true)
assert(msnap.vars.glidertweencover and msnap.vars.smartgliderdash)
assert(msnap.detected.fastcoconuttween and not msnap.detected.fastcombococonuttween)
assert(msnap.rbc.maxround==17 and not msnap.rbc.stoproundend)
assert(msnap.rbc.rerollupgmax==0 and msnap.rbc.beeprioritiesenabled==false)
assert(msnap.rbc.beepriorityrounds.Basic==7)
assert(msnap.rbc.combobeemode=="Complete First" and msnap.rbc.combobeeprotect==0)
assert(msnap.rbc.combobeeminround==25 and msnap.rbc.combobeeupgradesonly==true)
assert(msnap.autofarm.autopopstar==false and msnap.toys.stackmethod=="Stickers")
assert(msnap.misc.bqdel2==false)
assert(msnap.amulet.ant3=="Gold")
assert(msnap.amulet.ant4.P1["+ Bee Attack"][1]==true and msnap.amulet.ant4.P1["+ Bee Attack"][3]==3)

-- Individual invalid values are replaced safely and never lose other sections.
local iraw,ireport,isnap=parseCase("invalid")
assert(isnap.vars.walkspeedmethod=="Recommended: Adaptive" and isnap.vars.walkspeedadaptivebonus==0, "R6 maximum is not a multiplier")
assert(isnap.vars.tweenmethod=="Flat" and isnap.vars.tweenadaptivebonus==0)
assert(has(ireport.defaults,"vars.tweenmethod") and has(ireport.defaults,"vars.tweenadaptivebonus"))
for _,key in {"glidertweencover","smartgliderdash"} do
	assert(isnap.vars[key]==false and has(ireport.defaults,"vars."..key))
end
assert(isnap.ant.waitforbees==false and has(ireport.defaults,"ant.waitforbees"))
assert(isnap.rbc.passcooldown==0)
assert(has(ireport.defaults,"rbc.passcooldown"))
comboDefaults(isnap.rbc)
for _,key in {"combobeemode","combobeeprotect","combobeeminround","combobeeupgradesonly"} do
    assert(has(ireport.defaults,"rbc."..key) and not table.find(ireport.imported,"rbc."..key))
end
assert(isnap.autofarm.enabled==false)
assert(has(ireport.defaults,"autofarm.enabled"))
assert(next(isnap.amulet.cogtiers)==nil and next(isnap.amulet.cogpools)==nil)
assert(has(ireport.defaults,"amulet.cogtiers") and has(ireport.defaults,"amulet.cogpools"))
assert(isnap.rbc.goldwindows and next(isnap.rbc.goldwindows)==nil)
assert(has(ireport.defaults,"rbc.goldwindows"))
assert(next(isnap.amulet.cogpools)==nil)
assert(has(ireport.defaults,"amulet.cog2"))

-- Unsupported Atlas features are reported by field name without activating them.
local uraw,ureport,usnap=parseCase("unsupported")
assert(has(ureport.unsupported,"assist.enabled"))
assert(has(ureport.unsupported,"autofarm.foo"))
assert(has(ureport.unsupported,"rbc.materials"))
assert(has(ureport.unsupported,"rbc.materials2"))
assert(usnap.rbc.mask and usnap.rbc.homepage)
assert(not has(ureport.unsupported,"rbc.mask") and not has(ureport.unsupported,"rbc.homepage"))
assert(has(ureport.unsupported,"amulet.moonenabled"))
assert(has(ureport.unsupported,"amulet.starenabled"))
assert(usnap.assist==nil and usnap.autofarm.foo==nil)
assert(not usnap.rbc.materialsenabled and not usnap.rbc.materials)
assert(usnap.amulet.moon4==false and usnap.amulet.star4==false)

-- Import -> export -> import round trip preserves the complete profile.
parseCase("fullAmulet")
migration.create("AtlasRoundtrip",fraw)
local exported=migration.export("AtlasRoundtrip")
local exportedReport=migration.parse(exported)
assert(migration.lastImport==nil)
assert(HttpService:JSONEncode(migration.snapshot(exportedReport))==HttpService:JSONEncode(fsnap))
migration.create("AtlasRoundtrip2",exportedReport)
assert(HttpService:JSONEncode(migration.snapshot(migration.parse(migration.export("AtlasRoundtrip2"))))==HttpService:JSONEncode(fsnap))

-- The file-based Atlas import path uses the same migration and leaves Karta profiles alone.
local kartaBefore=files["KK/configs/Preset 1.json"]
assert(kartaBefore)
files["KK/configs/BadAtlasProfile.json"]=json({amulet={star3=123}})
assert(not pcall(migration.switch,"BadAtlasProfile"))
assert(files["KK/configs/BadAtlasProfile.json"]==json({amulet={star3=123}}))
local native=migration.default()
native.ant.waitforbees=true
native.amulet.ant=true
native.amulet.ant3="Diamond"
native.amulet.ant4={P1={["+ Bee Attack"]={true,true,5}}}
native.amulet.cogtiers=false
native.amulet.cogpools=false
native.rbc.buydrives=false
files["KK/configs/KartaNative.json"]=json({version=1,settings=native})
assert(pcall(migration.switch,"KartaNative"))
assert(mc.amulet.ant and mc.amulet.ant3=="Diamond" and mc.amulet.ant4.P1["+ Bee Attack"][1]==true)
assert(mc.ant.waitforbees)
assert(next(mc.amulet.cogtiers)==nil and next(mc.amulet.cogpools)==nil)
assert(next(mc.rbc.buydrives)==nil)
assert(pcall(migration.switch,"Preset 1"))
files["atlas/R6Legacy.json"]=HttpService:JSONEncode(cases.oldKeys)
dirs.atlas=true
migration.atlasRows()
local imported=migration.importAtlas("R6Legacy")
assert(type(imported)=="string" and imported:find("^Imported R6Legacy"),imported)
assert(files["KK/configs/R6Legacy.json"] and files["KK/configs/R6Legacy.json"]:find('"version":1'))
assert(migration.lastImport and #migration.lastImport.errors==0)
assert(files["KK/configs/Preset 1.json"]==kartaBefore)
local r6=migration.parse(migration.export("R6Legacy")).rbc
comboDefaults(r6)
assert(r6.maxround==8 and r6.stoproundend and r6.upgradesenabled and r6.beepriorities.Bomber==1)
migration.switch("R6Legacy")
assert(mc.detected.fastcombococonuttween and not mc.detected.fastcoconuttween)
assert(mc.vars.walkspeedmethod=="Recommended: Adaptive" and mc.vars.walkspeedadaptivebonus==32)
assert(mc.ant.waitforbees==false)
assert(mc.vars.glidertweencover==false and mc.vars.smartgliderdash==false)
local af=mc.autofarm
assert(af.autoxflame and af.xflametokens==23,"lost Scorching threshold")
assert(af.farmdupedtokens and af.dupedtokens.Focus,"lost allowed tokens")
assert(af.farmsmiley and af.smileyboosts and af.smileyredboost==8 and af.smileyfocus==0,"lost Smiley")
assert(not has(report.unsupported,"autofarm.xflametokens"))
assert(snap.autofarm.xflametokens==25 and snap.autofarm.farmsmiley)
local function importedFarm(input)
 return migration.snapshot(migration.parse(HttpService:JSONEncode({autofarm=input}))).autofarm
end
assert(snap.autofarm.prioritytokens.Link)
assert(importedFarm({dupedtokens=true,smileytime=6}).smileytime==6)
assert(not importedFarm({prioritytokens={Focus=true}}).prioritytokens.Link)
local list=importedFarm({priority={"Focus"}}).prioritytokens
assert(list.Focus and list.Link)
local off=importedFarm({dupedtokens=false,dupedtokens2={Focus=true},xflame=true,xflametokens=0})
assert(not off.farmsmiley and not off.farmdupedtokens and off.dupedtokens.Focus and off.xflametokens==0)
local nativeFarm=importedFarm({farmdupedtokens=true,farmsmiley=false,dupedtokens={Focus=true},xflametokens=12})
assert(nativeFarm.dupedtokens.Focus and not nativeFarm.farmsmiley and nativeFarm.xflametokens==12)
${farmingRuntime(section)}
print("Atlas import checks passed")
`);
    await test();
} finally {
    vm.destroy();
}
console.log("AtlasImport checks passed");
