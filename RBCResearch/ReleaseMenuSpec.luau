-- Executed only with synthetic local tables, never in the game.
local readGroups = rbc.ReadTaskGroups
local count = 0
local function eq(actual, expected)
	assert(actual == expected, tostring(actual) .. " != " .. tostring(expected))
	count += 1
end
eq(rbc.RoundKey("Round 5"), 5)
eq(rbc.RoundKey(25), 25)
eq(rbc.RoundKey("unknown"), nil)
eq(rbc.RoundKey(0), nil)
eq(rbc.RoundKey(1.5), nil)
eq(rbc.RerollBudget(1, nil, nil, 0), false)
local allowed, nextCount = rbc.RerollBudget(1, nil, nil, 2)
eq(allowed, true)
eq(nextCount, 1)
eq(rbc.RerollBudget(1, 1, 2, 2), false)
eq(rbc.RerollBudget(1, 1, nil, 2), false)
eq(rbc.RerollBudget(2, 1, 2, 2), true)
eq(rbc.QuestScore({Type="Collect Pollen", Color="BLUE"}, "blue"), 2)
eq(rbc.QuestScore({Type="Collect Pollen", Zone="Rose Field"}, "blue"), -1)
eq(rbc.QuestScore({Type="Collect Goo"}, "blue"), 8)
eq(rbc.QuestScore({Type="Convert Pollen"}, "blue"), -25)
eq(rbc.QuestScore({Type="Collect Pollen", Color="White"}, "blue"), 1)
local challenge = {ActiveQuestOptions={
	{Reward=10,Tasks={{Type="Convert Pollen"}}},
	{Reward=9,Tasks={{Type="Collect Pollen",Color="BLUE"}}},
	{Reward=2,Tasks={{Type="Collect Goo"}}},
}}
cfg.rbc.highestcog=true
cfg.rbc.highestcogmax=9
cfg.rbc.cogconvert=false
local best, reroll = rbc.QuestChoice(challenge, 5)
eq(best.index, 2)
eq(not not reroll, false)
cfg.rbc.cogconvert=true
eq(rbc.QuestChoice(challenge, 5).index, 1)
cfg.rbc.highestcog=false
eq(rbc.QuestChoice(challenge, 5).index, 3)
cfg.rbc.rerollquests=true
cfg.rbc.rerollmin=10
best, reroll = rbc.QuestChoice(challenge, 9)
eq(not not reroll, false)
best, reroll = rbc.QuestChoice(challenge, 10)
eq(not not reroll, false)
eq(rbc.QuestChoice({ActiveQuestOptions={}}, 10), nil)
eq(rbc.QuestChoice({ActiveQuestOptions={{Reward=1,Tasks={}}}}, 10), nil)
eq(rbc.QuestChoice({ActiveQuestOptions={{Reward=1,Tasks={{}}}}}, 10), nil)
local tied = {Reward=3,Tasks={{Type="Collect Goo"}}}
eq(rbc.QuestChoice({ActiveQuestOptions={tied,tied}}, 10).index, 1)
local hive = {x1={y1={Type="Basic",Lvl=5,Traits={}},y2={Type="Basic",Lvl=4,Traits={"Gifted"}},y3={Type="Digital",Lvl=1,Traits={}}}}
local bees = {ActiveBeeOptions={{1,1},{1,2}}, ActiveBees={}}
best, reroll = rbc.BeeChoice(bees, {Honeycomb=hive})
eq(best.index, 2)
eq(reroll, true)
bees.ActiveBeeOptions={{1,1},{1,3}}
eq(rbc.BeeChoice(bees,{Honeycomb=hive}).index,2)
bees.ActiveBees={x1={y3=true}}
best,reroll=rbc.BeeChoice(bees,{Honeycomb=hive})
eq(reroll,false)
bees.ActiveBees=nil
best,reroll=rbc.BeeChoice(bees,{Honeycomb=hive})
eq(reroll,false)
bees.ActiveBeeOptions={{1,99}}
eq(rbc.BeeChoice(bees,{Honeycomb=hive}),nil)
cfg.rbc.cogupgrades=true
cfg.rbc.upgradesenabled=true
cfg.rbc.upgrades={Orb={true,true,3}, Skip={false,true,5}}
local up = {ActiveUpgradeOptions={{"Skip",999,false},{"Orb",4,false},{"Credit",2,false}},ActiveUpgrades={{"Orb",2}}}
local choice, canReroll, valid = rbc.UpgradeChoice(up,{Eggs={Cog=4}},5)
eq(choice.name,"Orb")
eq(choice.level,3)
eq(choice.kind,"buy")
eq(canReroll,true)
eq(valid,true)
choice,canReroll,valid=rbc.UpgradeChoice(up,{Eggs={Cog=1}},5)
eq(choice.kind,"lock")
eq(canReroll,false)
up.ActiveUpgradeOptions={{"Skip",999,false}}
choice,canReroll,valid=rbc.UpgradeChoice(up,{Eggs={Cog=1}},5)
eq(choice,nil)
eq(canReroll,true)
eq(valid,true)
up.ActiveUpgradeOptions={{"Orb",0,false}}
up.ActiveUpgrades={{"Orb",3}}
choice,canReroll,valid=rbc.UpgradeChoice(up,{Eggs={Cog=0}},5)
eq(choice,nil)
eq(canReroll,true)
up.ActiveUpgradeOptions={{"Orb",nil,false}}
choice,canReroll,valid=rbc.UpgradeChoice(up,{Eggs={Cog=0}},5)
eq(valid,false)
eq(rbc.UpgradeChoice(up,{},5),nil)
local box={TitleBar={Title={Text="Round 5"}}}
gameApi.Cache=function() return {RoboChallenges={ActiveChallenge={Round=5,RoundState="Menu"}}} end
local snapshot, data, round=rbc.MenuSnapshot(box)
eq(round,5)
eq(snapshot.Round,5)
box.TitleBar.Title.Text="Round 6"
eq(rbc.MenuSnapshot(box),nil)
gameApi.Cache=function() return {RoboChallenges={ActiveChallenge={Round=6,RoundState="Lost"}}} end
eq(rbc.MenuSnapshot(box),nil)
gameApi.Cache=function() error("synthetic failure") end
eq(rbc.MenuSnapshot(box),nil)
-- Active-round identity is independent of the menu title.
gameApi.Cache=function() return {RoboChallenges={ActiveChallenge={Round=12,RoundState="Running"}}} end
local live, _, liveRound = rbc.ChallengeSnapshot()
eq(liveRound,12)
eq(live.RoundState,"Running")
eq(rbc.MenuSnapshot(box),nil)
gameApi.Cache=function() return {RoboChallenges={ActiveChallenge={Round=nil,RoundState="Running"}}} end
eq(rbc.ChallengeSnapshot(),nil)
gameApi.Cache=nil
eq(rbc.ChallengeSnapshot(),nil)
up.ActiveUpgradeOptions={{"Orb",2}}
up.ActiveUpgrades={}
choice,canReroll,valid=rbc.UpgradeChoice(up,{Eggs={Cog=0}},5)
eq(choice.kind,"lock")
eq(canReroll,false)
eq(valid,true)
-- Structured active-round progress, independent of localized UI labels.
local function questTask(kind, amount, start, color, zone, monster)
	return {Type=kind,Amount=amount,StartValue=start,Color=color,Zone=zone,MonsterType=monster}
end
local active={ActiveQuest={Tasks={
	questTask("Collect Pollen",100,20,"BLUE","Pine Tree Forest"),
	questTask("Collect Goo",50,10,"White","Sunflower Field"),
	questTask("Convert Pollen",100,10),
	questTask("Defeat Monsters",3,0,nil,nil,"Cogmower"),
	questTask("Defeat Monsters",2,0,nil,nil,"Mechsquito"),
	questTask("Defeat Monsters",1,0,nil,nil,"Mega Mechsquito"),
	questTask("Make Honey",1000,0),
}}}
local values={["Collect Pollen"]=70,["Collect Goo"]=5,["Convert Pollen"]=100,["Defeat Monsters"]=1,["Make Honey"]=1200}
local function stat(t,d) return d[t.Type] end
local groups=rbc.TaskGroups(active,values,stat)
eq(groups.remaining,5)
eq(#groups.pollen,1)
eq(groups.pollen[1].remaining,50)
eq(groups.pollen[1].Pollen,"Blue")
eq(groups.pollen[1].Field,"Pine Tree Forest")
eq(groups.goo[1].remaining,50)
eq(groups.convert[1].remaining,10)
eq(groups.cogs[1].remaining,2)
eq(groups.mech[1].remaining,1)
eq(#groups.mega,0)
eq(rbc.TaskTarget(groups,"Blue").Field,"Pine Tree Forest")
eq(rbc.TaskTarget(groups,"White").Field,"Sunflower Field")
eq(rbc.TaskTarget(groups,"Invalid"),nil)
eq(active.ActiveQuest.Tasks[1].Color,"BLUE")
values["Collect Pollen"]=120
groups=rbc.TaskGroups(active,values,stat)
eq(#groups.pollen,0)
eq(rbc.TaskTarget(groups,"Blue").Field,"Sunflower Field")
eq(rbc.TaskGroups({},values,stat),nil)
eq(rbc.TaskGroups({ActiveQuest={Tasks={}}},values,stat),nil)
eq(rbc.TaskGroups(active,{},stat),nil)
eq(rbc.TaskGroups(active,values,function() error("missing") end),nil)
eq(rbc.TaskGroups({ActiveQuest={Tasks={questTask("Collect Pollen",0,0)}}},values,stat),nil)
eq(rbc.TaskGroups({ActiveQuest={Tasks={questTask("Collect Pollen",10,nil)}}},values,stat),nil)
eq(rbc.TaskGroups({ActiveQuest={Tasks={questTask("Collect Pollen",1000,0,"unknown")}}},values,stat),nil)
eq(rbc.TaskGroups({ActiveQuest={Tasks={questTask("Unknown",10,0)}}},{Unknown=1},stat),nil)
eq(rbc.TaskTarget({pollen={},goo={}},"Blue").Pollen,"Blue")
local sparse = {[1]=questTask("Make Honey",1,0),[3]=questTask("Collect Pollen",200,0)}
eq(rbc.TaskGroups({ActiveQuest={Tasks=sparse}},values,stat),nil)
local completed=rbc.TaskGroups({ActiveQuest={Tasks={questTask("Make Honey",1,0)}}},values,stat)
eq(completed.remaining,0)
-- Legacy Homepage options and owned levels never override the selected field.
local settings = {
	homepage=true, homepagemin=2, preset="Blue",
	bestbluefield="Stump Field", bestwhitefield="Coconut Field", bestredfield="Rose Field",
}
local upgrades = {{"Other",5},{"Homepage",2}}
local function blocked(name) return name=="StumpSnail" or name=="CoconutCrab" end
local blue = {Pollen="Blue"}
local white = {Pollen="White"}
eq(rbc.ResolveField(blue,upgrades,settings,blocked),"Pine Tree Forest")
eq(rbc.ResolveField(white,upgrades,settings,blocked),"Spider Field")
eq(rbc.ResolveField({Pollen="Red"},upgrades,settings,blocked),"Rose Field")
eq(rbc.ResolveField({Field="Stump Field",Pollen="Blue"},upgrades,settings,blocked),"Stump Field")
eq(rbc.ResolveField(blue,{{"Homepage",1}},settings,blocked),"Pine Tree Forest")
eq(rbc.ResolveField(white,nil,settings,blocked),"Spider Field")
eq(rbc.ResolveField(blue,{{"Homepage","2"}},settings,function() return false end),"Stump Field")
eq(rbc.ResolveField(white,{{"Homepage",math.huge}},settings,function() return false end),"Coconut Field")
settings.homepage=false
eq(rbc.ResolveField({Pollen="Red"},upgrades,settings,blocked),"Rose Field")
eq(rbc.TaskTarget(groups,"bluebees"),nil)
-- All colors have several choices even before the hive finishes loading.
for _,color in ipairs({"blue","red","white"}) do
	assert(#rbc[color] >= 5)
	for _,field in ipairs(rbc[color]) do
		eq(rbc.ResolveField({Pollen=color:sub(1,1):upper()..color:sub(2)},upgrades,
			{["best"..color.."field"]=field},function() return false end),field)
	end
end
availableFields={["Blue Flower Field"]=true}
eq(rbc.ResolveField(blue,nil,settings,blocked),"Blue Flower Field")
eq(settings.bestbluefield,"Stump Field")
availableFields=nil
-- A saw can be the only hazard on a field.
local hazard = { saw = 15 }
eq(rbc.FieldOptions({},nil).avoid,nil)
eq(rbc.FieldOptions(hazard,nil).avoid,hazard)
eq(rbc.FieldOptions(hazard,nil).range,nil)
eq(rbc.FieldOptions(hazard,"mob").range,50)
eq(rbc.FieldOptions(hazard,"mob").origin,"mob")

local pine = {Field="Pine Tree Forest", Pollen="Blue"}
local sunflower = {Field="Sunflower Field", Pollen="White"}
local flags, mobs = rbc.MaterialFlags(groups,sunflower,"Blue")
eq(flags.Goo,true)
eq(flags.Honey,nil)
eq(flags["White Pollen"],nil)
eq(mobs["Quest Cogmowers"],true)
eq(mobs["Quest Mechsquitoes"],true)
eq(mobs["Quest Mega Mechsquitoes"],nil)
eq(next((rbc.MaterialFlags(groups,pine,"Blue"))),nil)
local context = { round=5, quests=flags, mobs=mobs }
local rule = {true,2,{},{}}
local due = rbc.MaterialDue
eq(due("Oil",rule,context,nil,1000),true)
eq(due("Oil",rule,context,880,1000),false)
eq(due("Oil",rule,context,879,1000),true)
eq(due("Snowflake",rule,context,997,1000),true)
eq(due("Snowflake",rule,context,998,1000),false)
rule[3]["Round 5"]=true
eq(due("Oil",rule,context,nil,1000),false)
rule[3]={}
rule[4].Goo=true
eq(due("Oil",rule,context,nil,1000),false)
eq(due("Oil",{true,0},context,nil,1000),false)
eq(due("Oil",{true,2,"broken"},context,nil,1000),false)
eq(due("Stinger",rule,context,971,1000),false)
eq(due("Stinger",rule,context,970,1000),true)
rule[5]=true
eq(due("Stinger",rule,context,989,1000),false)
context.starSaw=true
eq(due("Stinger",rule,context,989,1000),true)
eq(due("Stinger",rule,context,990,1000),false)
rule[4]["Quest Cogmowers"]=true
eq(due("Stinger",rule,context,nil,1000),true)
rule[4]["Quest Mechsquitoes"]=true
eq(due("Stinger",rule,context,nil,1000),false)
context.gumdrops=true
eq(due("Gumdrops",nil,context,998.001,1000),false)
eq(due("Gumdrops",nil,context,998,1000),true)
eq(due("Gumdrops",{true,1},context,998,1000),true)
context.gumdrops=false
eq(due("Gumdrops",{true,1},context,998.001,1000),false)
eq(due("Gumdrops",{true,1},context,998,1000),true)
eq(due("Gumdrops",{true,2},context,998,1000),true)
eq(due("Gumdrops",{true,4},context,997,1000),false)
context.gumdrops=true
eq(due("Gumdrops",nil,context,997,1000),true)
context.round=26
eq(due("Gumdrops",nil,context,nil,1000),false)

-- Run the actual handler with a fake cache, inventory and field.
local used, saves = {}, 0
cache, buffs, tracked = {Materials={}}, {}, {}
inventory = {Use=function(_,name) used[name]=(used[name] or 0)+1 return true end}
logger = {log=function() end}
saveConfig = function() saves+=1 end
getFieldAt = function(pos) return {Name=pos} end
cfg.rbc = {enabled=true, preset="Blue", goomethod="Gumdrops", materialsenabled=true,
	materials={Gumdrops={true,1},Oil={true,2},Stinger={true,15,{},{},true}}}
local testRound = {Round=5,RoundState="Running",ActiveQuest={Tasks={questTask("Collect Goo",10,0,"White","Sunflower Field")}}}
local stats = {RoboChallenges={ActiveChallenge=testRound},PlayerActiveTimes={Oil=os.time()}}
gameApi.Cache=function() return stats end
rbc.challenge={Visible=true}
rbc.ReadTaskGroups=function(live) return rbc.TaskGroups(live,{},function() return 0 end) end
rbc.UseMaterials(4,sunflower)
rbc.UseMaterials(5,pine)
eq(saves,0)
rbc.UseMaterials(5,sunflower)
eq(used.Gumdrops,1)
eq(used.Oil,nil)
eq(saves,1)
stats.PlayerActiveTimes.Oil=nil
local turret = {FindFirstChild=function() return {Position="Sunflower Field"} end}
tracked.cogturrets={[turret]=true}
rbc.UseMaterials(5,sunflower)
eq(used.Stinger,1)
eq(used.Oil,1)
eq(used.Gumdrops,1)
eq(saves,3)
cache.Materials={}
rbc.challenge.Visible=false
rbc.UseMaterials(5,sunflower)
eq(saves,3)
rbc.challenge.Visible=true
cfg.rbc.materials=false
rbc.UseMaterials(5,sunflower)
eq(saves,4)
eq(used.Gumdrops,2)
cfg.rbc.goomethod="Passive"
cache.Materials={}
rbc.UseMaterials(5,sunflower)
eq(saves,4)
cfg.rbc.materials={Stinger={true,15,{},{}}}
rbc.UseMaterials(5,nil,"goldcogs")
eq(used.Stinger,2)
eq(saves,5)
local function installInventoryUse()
	-- INSERT INVENTORY USE
end
-- Exercise real pending-task parsing and item dispatch. A cached negative
-- quantity from a bulk purchase check cannot veto fresh Eggs.Gumdrops.
do
	local oldCfg, oldCache, oldInventory, oldSave = cfg.rbc, cache, inventory, saveConfig
	local oldRead, oldTypes, oldSecure, oldWorld = rbc.ReadTaskGroups, rbc.taskTypes, secureCall, workspace
	local oldStats, oldEvent, oldEscape = gameApi.Cache, gameApi.Event, rbc.Escape
	local now, sent, writes = 100.25, 0, 0
	workspace={GetServerTimeNow=function() return now end}
	inventory={time={Gumdrops=os.clock()}}
	installInventoryUse()
	cfg.rbc={enabled=true,preset="Blue",goomethod="Gumdrops",materialsenabled=false}
	cache={Materials={Gumdrops={time=98.25}}}
	saveConfig=function() writes+=1 end
	local goo=questTask("Collect Goo",20,5)
	local live={Round=6,RoundState="Running",ActiveQuest={Tasks={goo}}}
	local data={RoboChallenges={ActiveChallenge=live},Eggs={Gumdrops=0},PlayerActiveTimes={},
		["Collect Goo"]=5,["Collect Pollen"]=0,["Defeat Monsters"]=0}
	gameApi.Cache=function() return data end
	gameApi.Event=function(_,event,payload)
		eq(event,"PlayerActivesCommand")
		eq(payload.Name,"Gumdrops")
		sent+=1
	end
	rbc.ReadTaskGroups=readGroups
	rbc.taskTypes={["Collect Goo"]={GetStat=stat},["Collect Pollen"]={GetStat=stat},["Defeat Monsters"]={GetStat=stat}}
	secureCall=function(fn,...) return fn(...) end
	local target=rbc.TaskTarget(rbc.ReadTaskGroups(live,data),"Blue")
	target.Field=pine.Field
	rbc.UseMaterials(6,target)
	eq(sent,0)
	eq(writes,0)
	data.Eggs.Gumdrops=3
	rbc.UseMaterials(6,target)
	rbc.UseMaterials(6,target)
	eq(sent,1)
	eq(cache.Materials.Gumdrops,100.25)
	now=102.249
	rbc.UseMaterials(6,target)
	eq(sent,1)
	now=102.25
	data.PlayerActiveTimes.Gumdrops=101
	rbc.UseMaterials(6,target)
	eq(sent,1)
	now=103
	-- A mixed combat and Goo quest still needs the actual combat field.
	table.insert(live.ActiveQuest.Tasks,questTask("Defeat Monsters",3,0,nil,nil,"Cogmower"))
	goo.Zone="Sunflower Field"
	rbc.UseMaterials(6,{Field=pine.Field},"cogs")
	eq(sent,1)
	rbc.UseMaterials(6,{Field=sunflower.Field},"cogs")
	eq(sent,2)
	now=105
	goo.Zone,goo.Color=nil,"BLUE"
	rbc.UseMaterials(6,{Field=sunflower.Field},"goldcogs")
	eq(sent,2)
	rbc.UseMaterials(6,{Field=pine.Field},"goldcogs")
	eq(sent,3)
	now=107
	table.insert(live.ActiveQuest.Tasks,questTask("Collect Pollen",200,0,"Red","Cactus Field"))
	goo.Zone="Cactus Field"
	cfg.rbc.materialsenabled=true
	cfg.rbc.materials={Gumdrops={true,30,20},Oil={true,1}}
	local cactus={Field=goo.Zone,Pollen="Red"}
	rbc.Escape=function() return true end
	eq(rbc.EscapeOnField(6,cactus,function() return false end),true)
	eq(sent,3)
	eq(rbc.EscapeOnField(6,cactus,function() return true end),true)
	eq(sent,4)
	now=109
	cfg.rbc.materials.Oil=nil
	rbc.UseMaterials(6,cactus)
	eq(sent,5)
	now=111
	data["Collect Goo"]=25
	rbc.UseMaterials(6,cactus)
	data["Collect Goo"]=5
	cfg.rbc.goomethod="Passive"
	rbc.UseMaterials(6,cactus)
	cfg.rbc.goomethod="Gumdrops"
	cfg.rbc.enabled=false
	rbc.UseMaterials(6,cactus)
	cfg.rbc.enabled=true
	live.RoundState="Complete"
	rbc.UseMaterials(6,cactus)
	eq(sent,5)
	eq(writes,5)
	cfg.rbc,cache,inventory,saveConfig=oldCfg,oldCache,oldInventory,oldSave
	rbc.ReadTaskGroups,rbc.taskTypes,secureCall,workspace=oldRead,oldTypes,oldSecure,oldWorld
	gameApi.Cache,gameApi.Event,rbc.Escape=oldStats,oldEvent,oldEscape
end
do
	local auraRule={true,2,{}, {},false,true,false,true}
	local active={Materials={}}
	local ctx={round=5,quests={Goo=true},buffs=active}
	local function check(expected)
		eq(due("Blue Extract",auraRule,ctx,879,1000),expected)
	end
	check(false)
	active["Scorching Star Aura"]=true
	check(false)
	auraRule[7]=true
	check(true)
	active["Scorching Star Aura"]=nil
	active["Pop Star Aura"]=true
	check(true)
	eq(due("Blue Extract",auraRule,ctx,880,1000),false)
	active.Materials.BlueExtract=true
	check(false)
	active.Materials.BlueExtract=nil
	active["Pop Star Aura"]=nil
	active["Gummy Star Aura"]=true
	check(true)
	local previous=secureCall
	secureCall=function(fn,name) return fn(name) end
	local effect="Cloud Boost+"
	gameApi.BuffInfo=function(name) return effect==name and 123 end
	eq(due("Cloud Vial",auraRule,ctx,nil,1000),false)
	effect="Cloud Boost"
	eq(due("Cloud Vial",auraRule,ctx,nil,1000),false)
	effect="Blue Extract"
	eq(due("Cloud Vial",auraRule,ctx,nil,1000),true)
	check(false)
	gameApi.BuffInfo=function() error("unavailable") end
	check(false)
	gameApi.BuffInfo=nil
	secureCall=previous
	ctx.mobs={Cogturrets=true}
	local sawOnly={true,15,{},{},true,false}
	eq(due("Stinger",sawOnly,ctx,nil,1000),false)
	ctx.starSaw=true
	eq(due("Stinger",sawOnly,ctx,989,1000),true)

	local settings=cfg.rbc
	settings.materialgroups={legacy={rounds={["Round 5"]=true},materials={Oil={true,1}},driverules={["White Drive"]={false}}}}
	settings.materials=false
	eq(rbc.HasMaterials(settings),false)
	settings.usedrives={White=true}
	eq(rbc.DriveRule(settings,"White",5)[1],true)
	eq(due("Oil",{true,2,6},ctx,nil,1000),false)
	eq(due("Oil",{true,2,5},ctx,nil,1000),true)
	eq(due("Oil",{true,2,26},ctx,nil,1000),false)
	eq(due("Blue Extract",{true,2,5},ctx,nil,1000),true)
	active.Materials.SuperSmoothie=true
	eq(due("Blue Extract",{true,2,5},ctx,nil,1000),false)
	active.Materials.SuperSmoothie=nil
	buffs=active
	settings.materials={["Super Smoothie"]={true,20,5},["Blue Extract"]={true,1,5},["Red Extract"]={true,1,5}}
	rbc.UseMaterials(5,sunflower)
	eq(used["Super Smoothie"],1)
	eq(used["Blue Extract"],nil)
	eq(used["Red Extract"],nil)
	eq(used.Oil,1)
	settings.materialgroups=nil
end
-- One-dimensional vector stand-in for short and uneven projectile paths.
local mt = {}
local function point(x) return setmetatable({x=x,Magnitude=math.abs(x)},mt) end
mt.__sub=function(a,b) return point(a.x-b.x) end
mt.__add=function(a,b) return point(a.x+b.x) end
mt.__mul=function(a,k) return point(a.x*k) end
local from, to = point(0), point(5)
local path={[from]=20}
rbc.Avoid(path,from,to,10)
eq(path[from],20)
eq(path[to],15)
rbc.Avoid(path,from,from,10)
eq(path[from],20)
path={}
rbc.Avoid(path,from,point(23),10)
local xs={}
for pos in pairs(path) do table.insert(xs,pos.x) end
table.sort(xs)
eq(#xs,4)
for i=2,#xs do eq(xs[i]-xs[i-1]<=10,true) end
-- R6 buys ordinary drives first, preferring the smallest stack.
local stock={Cog=100,BlueDrive=4,RedDrive=1,WhiteDrive=2}
local shopData={Eggs=stock,RoboChallenges={HighestRound=15}}
local selected={Blue=true,Red=true,White=true,Glitched=true}
eq(rbc.DrivePurchase(shopData,selected),"Red")
eq(rbc.DrivePurchase(shopData,{Red=false,White=true}),"White")
eq(rbc.DrivePurchase(shopData,false),nil)
eq(rbc.DrivePurchase(shopData,{Glitched=true}),nil)
stock.Cog=101
eq(rbc.DrivePurchase(shopData,{Glitched=true}),"Glitched")
shopData.RoboChallenges.HighestRound=14
eq(rbc.DrivePurchase(shopData,{Glitched=true}),nil)
eq(rbc.DrivePurchase(shopData,selected),"Red")
shopData.RoboChallenges.HighestRound=15
stock.RedDrive,stock.WhiteDrive=5,5
eq(rbc.DrivePurchase(shopData,selected),"Blue")
stock.BlueDrive=5
eq(rbc.DrivePurchase(shopData,selected),"Glitched")
stock.GlitchedDrive=5
eq(rbc.DrivePurchase(shopData,selected),nil)
stock.Cog,stock.RedDrive=49,nil
eq(rbc.DrivePurchase(shopData,selected),nil)
stock.Cog=50
eq(rbc.DrivePurchase(shopData,selected),"Red")
stock.RedDrive=-1
eq(rbc.DrivePurchase(shopData,selected),nil)
eq(rbc.DrivePurchase({},selected),nil)
eq(rbc.HasDigital({ActiveBees={x1={y3=false}}},hive),false)
eq(rbc.HasDigital({ActiveBees={x1={y3=true}}},hive),true)
eq(rbc.HasDigital({ActiveBees={x1={y4=true}}},hive),nil)

local driveSettings={usedrives={Red=true,Blue=false},driverules=false}
local redRule=rbc.DriveRule(driveSettings,"Red")
eq(redRule[1],true)
eq(redRule[7],false)
eq(rbc.DriveRule(driveSettings,"Blue"),nil)
local questFlags={Goo=true}
local eligible=rbc.DriveAllowed
eq(eligible(redRule,5,1,nil,questFlags),false)
eq(eligible(redRule,5,1,true,questFlags),true)
eq(eligible(redRule,5,0,true,questFlags),false)
eq(eligible(redRule,5,6,true,questFlags),false)
redRule[2]=3
eq(eligible(redRule,5,3,true,questFlags),false)
eq(eligible(redRule,5,4,true,questFlags),true)
redRule[4].Goo=true
eq(eligible(redRule,5,4,true,questFlags),false)
eq(eligible(redRule,5,5,true,questFlags),true)
redRule[3]["Round 5"]=true
eq(eligible(redRule,5,5,true,questFlags),false)
redRule[5]=false
eq(eligible(redRule,6,4,false,{Honey=true}),true)
eq(eligible(redRule,6,5,false,questFlags),false)
driveSettings.driverules={["Red Drive"]={false,0,{},{},true,true,false}}
eq(rbc.DriveRule(driveSettings,"Red")[1],false)
local activeFlags=rbc.DriveFlags(groups,"Blue")
eq(activeFlags.Goo,true)
eq(activeFlags["Convert Pollen"],true)
eq(activeFlags["Quest Cogmowers"],true)
eq(activeFlags["Quest Mega Mechsquitoes"],nil)

-- Exercise both integrated handlers without Roblox or network access.
local orders={}
rbc.frame={Visible=false}
rbc.challenge={Visible=false,Position={X={Scale=0}}}
cfg.rbc={enabled=true,buydrives={Blue=true,Red=true},usedrives={Blue=true},preset="Blue"}
Vector3={new=function() return {} end}
task={wait=function() end}
distanceTo=function() return 0 end
inventory.time={}
gameApi.Cache=function() return shopData end
gameApi.CanBuy=function() return true end
gameApi.CacheUpdate=function() return shopData end
secureCall=function(fn,...) return fn(...) end
gameApi.ItemPackages={GetCost=function(item,data)
	assert(item.Category=="Bundle" and item.Amount==1 and data==shopData)
	return {Category="Eggs",Type="Cog",Amount=50}
end}
gameApi.Event=function(_,_,_,item)
	local color=string.match(item.Type,"Robo Bear (%a+) Drive")
	table.insert(orders,color)
	local key=color.."Drive"
	stock[key]=(stock[key] or 0)+1
	stock.Cog-=50
	return true
end
stock.BlueDrive,stock.RedDrive,stock.Cog=1,0,150
rbc.BuyDrives()
eq(#orders,0)
eq(stock.Cog,150)
cfg.rbc.autobuydrives=true
eq(rbc.BuyDrives(),"confirmed")
eq(table.concat(orders,","),"Red,Blue,Red")
eq(stock.Cog,0)
stock.Cog=200
gameApi.Event=function() table.insert(orders,"unchanged") return true end
eq(rbc.BuyDrives(),"pending")
eq(rbc.BuyDrives(),"pending")
eq(#orders,4)
-- Only the later stock and Cog debit confirm the pending order.
stock.BlueDrive+=1
stock.Cog-=50
gameApi.Event=function() table.insert(orders,"rejected") return false end
eq(rbc.BuyDrives(),"rejected")
eq(#orders,5)
distanceTo=function() return 20 end
goTo=function() cfg.rbc.enabled=false end
rbc.BuyDrives()
eq(#orders,5)
cfg.rbc.enabled=true
rbc.challenge.Visible=true
rbc.BuyDrives()
eq(#orders,5)

local hp={Health=100}
localPlayer={CoreStats={Pollen={Value=0}},Character={FindFirstChildOfClass=function() return hp end}}
local running={Round=5,RoundState="Running",ActiveBees={x1={y3=true}},ActiveQuest=active.ActiveQuest}
gameApi.Event=function(_,event,item)
	assert(event=="PlayerActivesCommand")
	return inventory:Use(item.Name)
end
local liveData={Eggs={BlueDrive=3},Honeycomb=hive,RoboChallenges={ActiveChallenge=running}}
gameApi.Cache=function() return liveData end
local buff=false
secureCall=function(fn,name) return fn(name) end
gameApi.BuffTile=function() return buff end
local function step() return rbc.DriveStep(5,running,liveData,groups) end
eq(step(),true)
eq(used["Blue Drive"],1)
step()
eq(used["Blue Drive"],1)
buff=true
liveData.Eggs.BlueDrive=2
step()
eq(hp.Health,100)
cfg.rbc.driverules={["Blue Drive"]={true,1,{},{},true,true,true}}
rbc.driveState=nil
liveData.Eggs.BlueDrive=3
buff=false
eq(step(),true)
buff=true
step()
eq(hp.Health,100)
liveData.Eggs.BlueDrive=2
gameApi.Cache=function() return {RoboChallenges={ActiveChallenge={Round=6}}} end
step()
eq(hp.Health,100)
gameApi.Cache=function() return liveData end
-- Repeating a Digital drive may be deferred, but cannot discard a quest bag.
localPlayer.CoreStats.Pollen.Value=20
do
	local gear = rbc.GearRequest
	local calls = 0
	rbc.GearRequest = function(_,kind)
		calls += 1
		if kind == "mask" then return "Gummy Mask" end
	end
	eq(rbc.EquipmentStep(5,groups,function() return true end),false)
	eq(calls,1)
	rbc.GearRequest = function(_,kind) if kind=="tool" then return "Gummyballer" end end
	eq(rbc.EquipmentStep(5,groups,function() return true end),false)
	rbc.GearRequest = gear
end
step()
eq(hp.Health,100)
localPlayer.CoreStats.Pollen.Value=0
eq(step(),true)
eq(hp.Health,0)
hp.Health=100
step()
eq(hp.Health,100)
buff=false
eq(step(),true)
liveData.Eggs.BlueDrive=1
buff=true
step()
eq(hp.Health,100)
eq(used["Blue Drive"],3)
-- Drive editor coverage lives in the shared catalog tests below.
-- End-of-round limits and controller transitions.
local limits={enabled=true,disableroundend=true,stoproundend=true,maxround=15}
local liveRound={Round=15,RoundState="Running",FinishedRound=14}
cfg.rbc=limits
gameApi.Cache=function() return {RoboChallenges={ActiveChallenge=liveRound},Honeycomb={x1={y1={Type="Precise"}}}} end
eq(rbc.RoundAction(limits,liveRound,15),"play")
eq(rbc.RoundAction(limits,liveRound,16),"disable")
eq(rbc.BetweenRoundsAction(),"wait")
eq(rbc.MenuSnapshot({TitleBar={Title={Text="Round 15"}}}),nil)
liveRound.RoundState="Menu"
eq(rbc.RunningSnapshot(15),nil)
eq(rbc.BetweenRoundsAction(),"play")
liveRound.FinishedRound=15
eq(rbc.BetweenRoundsAction(),"disable")
eq(rbc.RoundAction(limits,liveRound,15),"disable")
limits.disableroundend=false
eq(rbc.RoundAction(limits,liveRound,16),"play")
liveRound.RoundState="Running"
liveRound.Round=16
eq(rbc.RoundAction(limits,liveRound,16),"quit")
limits.maxround=0
eq(rbc.RoundAction(limits,liveRound,16),"wait")
limits.maxround=15
local sentEvents={}
gameApi.Event=function(_,event) table.insert(sentEvents,event) end
rbc.starttime=os.clock()
task.wait=function() liveRound.Round=17 end
eq(rbc.QuitRound(16),false)
eq(#sentEvents,0)
task.wait=function() end
liveRound.Round=16
eq(rbc.QuitRound(16),true)
eq(rbc.QuitRound(16),false)
eq(#sentEvents,1)
eq(sentEvents[1],"RoboBearRoundEnd")
rbc.rerollbeesround,rbc.rerollupground=1,1
rbc.ResetChallenge()
eq(rbc.rerollbeesround,nil)
eq(rbc.rerollupground,nil)
eq(rbc.quitRound,nil)
eq(rbc.driveState,nil)
local gold={goldcogmowers=true,goldwindows={Early=true}}
eq(rbc.GoldAllowed(gold,5),false)
eq(rbc.GoldAllowed(gold,3),true)
eq(rbc.GoldAllowed(gold,14),false)
gold.goldwindows.Middle=true
eq(rbc.GoldAllowed(gold,"Round 14"),true)
eq(rbc.GoldAllowed(gold,15),false)
eq(rbc.GoldAllowed(gold,22),false)
gold.goldwindows.Late=true
eq(rbc.GoldAllowed(gold,22),true)
eq(rbc.GoldAllowed(gold,25),false)
eq(rbc.GoldAllowed(gold,6),true)
eq(rbc.GoldAllowed(gold,20),false)
gold.goldcogmowers=false
eq(rbc.GoldAllowed(gold,1),false)
local priorities={}
local token="11804999942"
eq(rbc.WithGoldPriority(priorities,function() return priorities[token] end),true)
eq(priorities[token],nil)
priorities[token]=false
eq(pcall(rbc.WithGoldPriority,priorities,function() error("cancel") end),false)
eq(priorities[token],false)

-- Real controller with a fake menu. Bound the heartbeat so a stalled test fails.
local ticks=0
RunService={Heartbeat={Wait=function()
	ticks+=1
	assert(ticks<25,"stuck in round transition")
	return true
end}}
local popup={Visible=false}
state.isRbcReward=function(item) return not item.foreign end
local function childOf(gui, name) return gui[name] end
localPlayer.PlayerGui={FindFirstChild=childOf,ScreenGui={RewardsPopUp=popup,FindFirstChild=childOf}}
popup.Parent=localPlayer.PlayerGui.ScreenGui
controls={["Auto RBC"]={Set=function(on) limits.enabled=on end}}
local menu={TitleBar={Title={Text="Round 16"}},EndScreen={Visible=false,InfoLbl={Text="localized"}},
	StartRoundButton={Visible=true},QuestSelectScreen={Visible=false},BeeSelectScreen={Visible=false},
	UpgradeSelectScreen={Visible=false}}
rbc.frame={Visible=true,MainFrame={Box=menu}}
rbc.challenge.Visible=false
limits.disableroundend=true
liveRound.RoundState="Menu"
rbcAmuletCheck()
eq(limits.enabled,false)
eq(#sentEvents,1)
limits.enabled=true
liveRound.FinishedRound=14
liveRound.Round=15
menu.TitleBar.Title.Text="Round 15"
gameApi.Event=function(_,event)
	table.insert(sentEvents,event)
	rbc.frame.Visible=false
	rbc.challenge.Visible=true
end
do
	local oldTask,oldSecure,oldClose,oldBuff=task,secureCall,gameApi.RoboBearGuiClose,gameApi.BuffInfo
	limits.precise,limits.precisemin=true,15
	task={wait=function() end}
	secureCall=function(f,...) return f(...) end
	gameApi.BuffInfo=function() return os.time(),9 end
	gameApi.RoboBearGuiClose=function() error("must not close selection to farm Precision") end
	eq(rbcStep(),true)
	eq(#sentEvents,2)
	limits.precise,limits.precisemin=nil,nil
	task,secureCall,gameApi.RoboBearGuiClose,gameApi.BuffInfo=oldTask,oldSecure,oldClose,oldBuff
end
eq(sentEvents[2],"RoboBearRoundStart")
liveRound.RoundState="Complete"
liveRound.FinishedRound=15
eq(rbc.CompletedRounds("localized"),15)
liveRound.RoundState="Lost"
liveRound.FinishedRound=0
eq(rbc.CompletedRounds("Rounds Completed: 25"),0)
liveRound.FinishedRound=nil
eq(rbc.CompletedRounds("localized"),nil)
eq(rbc.CompletedRounds("Rounds Completed: 9"),9)
eq(rbc.CompletedRounds("Rounds Completed: 99"),nil)
eq(rbc.CompletedRounds("localized",{PendingSummary={RoundsCompleted=12}}),12)
liveRound.FinishedRound=15
rbc.frame.Visible=true
rbc.challenge.Visible=false
menu.EndScreen.Visible=true
menu.StartRoundButton.Visible=false
local handled, closed=0,0
handleAmuletPopup=function() handled+=1 popup.Visible=false end
secureCall=function(f) f() end
gameApi.RoboBearGuiClose=function() closed+=1 rbc.frame.Visible=false end
gameApi.Event=function(_,name,...)
	eq(select("#",...),0)
	table.insert(sentEvents,name)
	popup.Visible=true
end
-- Lost, no StartRoundButton. A FireServer-style nil reply still closes the prompt.
rbcAmuletCheck()
eq(sentEvents[3],"RoboBearClaimRewards")
eq(#sentEvents,3)
eq(handled,1)
eq(closed,1)
eq(limits.enabled,false)
do
	limits.enabled=true
	limits.disableroundend=false
	local oldCache,oldEvent=gameApi.Cache,gameApi.Event
	local data={RoboChallenges={}, Eggs={RoboPass=2}}
	gameApi.Cache=function() return data end
	rbc.rewardReceipt=nil
	-- Reconnect with the end screen and an already delivered amulet.
	rbc.frame.Visible,popup.Visible=true,true
	rbcAmuletCheck()
	eq(#sentEvents,3)
	eq(closed,2)
	eq(handled,2)
	eq(popup.Visible,false)
	-- A popup can outlive the controller and even the challenge itself.
	popup.Visible=true
	rbcAmuletCheck()
	eq(handled,3)
	eq(#sentEvents,3)
	-- Cache-only recovery, no RoboBearPrompt. Do not travel or buy a new pass.
	data.RoboChallenges.ActiveChallenge={RoundState="Lost",FinishedRound=6,PendingRewards={}}
	eq(rbc.EntryStatus(),"rewards")
	-- An unrelated offer must never stand in for the pending challenge receipt.
	popup.foreign,popup.Visible=true,true
	rbcAmuletCheck()
	eq(rbc.rewardReceipt,nil)
	eq(#sentEvents,3)
	eq(handled,4)
	popup.foreign=false
	gameApi.Event=function(_,name)
		table.insert(sentEvents,name)
	end
	rbcAmuletCheck()
	eq(sentEvents[4],"RoboBearClaimRewards")
	rbcAmuletCheck()
	eq(#sentEvents,4)
	popup.Visible=true
	rbcAmuletCheck()
	eq(handled,5)
	rbcAmuletCheck()
	eq(#sentEvents,4)
	data.RoboChallenges.ActiveChallenge={RoundState="Claiming"}
	eq(rbc.EntryStatus(),"wait")
	eq(rbc.RewardsDue({RoundState="Running"}),false)
	eq(rbc.RewardsDue({RoundState="Complete"}),false)
	eq(rbc.RewardsDue({PendingSummary={RoundsCompleted=8}}),true)
	-- No amulet after an early defeat. Cache removal confirms the claim.
	rbc.rewardReceipt=nil
	rbc.frame.Visible=true
	data.RoboChallenges.ActiveChallenge={RoundState="Lost",FinishedRound=2}
	gameApi.Event=function(_,name)
		table.insert(sentEvents,name)
		data.RoboChallenges.ActiveChallenge=nil
	end
	rbcAmuletCheck()
	eq(sentEvents[5],"RoboBearClaimRewards")
	eq(closed,3)
	rbc.rewardReceipt.sent-=3
	rbcAmuletCheck()
	eq(rbc.rewardReceipt,nil)
	eq(#sentEvents,5)
	-- Stop or a changed profile during the cache read cancels dispatch.
	rbc.frame.Visible=true
	gameApi.Cache=function() state.stop=true return data end
	rbcStep()
	eq(#sentEvents,5)
	state.stop=nil
	rbc.frame.Visible=false
	-- A restored running round with off-screen HUD and no quest yet must
	-- dispatch the shower before waiting for the first task group.
	local previousChallenge,previousWatch,previousTake = rbc.challenge,watchRbcMobs,rbc.TakeShower
	local count = 0
	rbc.challenge={Visible=true,Position={X={Scale=1.25}}}
	watchRbcMobs=function() end
	gameApi.Cache=function() return data end
	data.RoboChallenges.ActiveChallenge={RoundState="Running",Round=6}
	rbc.TakeShower=function()
		count+=1
		rbc.challenge.Visible=false
		return true
	end
	eq(rbcStep(),true)
	eq(count,1)
	eq(#sentEvents,5)
	rbc.challenge,watchRbcMobs,rbc.TakeShower=previousChallenge,previousWatch,previousTake
	-- No acknowledgement. Bound retries, then accept the late reward without
	-- another claim or a repeated warning.
	local oldUI, attempts, warnings = ui, 0, 0
	ui={Notify=function() warnings+=1 end}
	data.RoboChallenges.ActiveChallenge={RoundState="Lost",FinishedRound=8}
	gameApi.Event=function(_,name)
		eq(name,"RoboBearClaimRewards")
		attempts+=1
	end
	for i=1,5 do
		rbcStep()
		rbcStep()
		eq(attempts,math.min(i,3))
		rbc.rewardReceipt.sent-=10
	end
	eq(warnings,1)
	eq(rbc.rewardReceipt.stalled,true)
	popup.Visible=true
	rbcStep()
	eq(handled,6)
	eq(rbc.rewardReceipt.delivered,true)
	data.RoboChallenges.ActiveChallenge=nil
	rbcStep()
	eq(rbc.rewardReceipt,nil)
	eq(attempts,3)
	ui=oldUI
	gameApi.Cache,gameApi.Event=oldCache,oldEvent
end
-- RBC toy settings and the real stacker handler, with fake travel and payments.
do
	local round={RoundState="Running",Round=20}
	gameApi.Cache=function() return {RoboChallenges={ActiveChallenge=round}} end
	cfg.rbc={enabled=true,boosters=true,boostersround=20,stacker=true,stackerround=20}
	cfg.toys={enabled=true,stickerstacker=true,stackmethod="Tickets"}
	cfg.boosters={enabled2=true,min=2,wanted=3,allowed={["Blue Field Booster"]=true}}
	cfg.autofarm={field1="Bamboo Field"}
	state.bees,state.bluehq,state.redhq,state.rbc=35,true,true,rbc
	rbc.challenge.Visible=true
	rbc.frame.Visible=false
	eq(rbc.ToyEnabled("stacker",19),false)
	eq(rbc.ToyEnabled("stacker",20),true)
	eq(rbc.ToyEnabled("boosters",19),false)
	eq(rbc.ToyEnabled("boosters",20),true)
	cfg.toys.enabled=false
	eq(rbc.ToyEnabled("stacker",20),false)
	eq(rbc.ToyEnabled("boosters",20),false)
	cfg.toys.enabled=true
	cfg.boosters.enabled2=false
	eq(rbc.ToyEnabled("boosters",20),false)
	cfg.boosters.enabled2=true
	eq(toyUse.Outside("stacker"),false)
	rbc.challenge.Visible=false
	eq(toyUse.Outside("stacker"),true)
	cfg.rbc.stackerrbc,cfg.rbc.boostersrbc=true,true
	eq(toyUse.Outside("stacker"),false)
	eq(toyUse.Outside("boosters"),false)
	cfg.rbc.boosters=false
	eq(toyUse.Outside("boosters"),true)
	cfg.rbc.boosters=true
	rbc.challenge.Visible=true
	eq(toyUse.CanDonate("Aries Star Sign"),false)
	eq(toyUse.CanDonate("Brown Cub Skin"),false)
	eq(toyUse.CanDonate("Red Hive Skin"),false)
	eq(toyUse.CanDonate("Small Dandelion"),true)
	local mods={{Start=100,Dur=50},{Start=90,Dur=70}}
	gameApi.ModsBySource=function(_,source)
		assert(source=="Sticker Stack")
		return mods
	end
	secureCall=function(fn,...) return fn(...) end
	eq(toyUse.StackRemaining(110),50)
	eq(toyUse.StackRemaining(170),0)
	workspace={Toys={["Sticker Stack"]={Platform={Position="stack"}}}}
	availableFields={["Pine Tree Forest"]=true,["Bamboo Field"]=true,["Stump Field"]=true,["Mountain Top Field"]=true}
	toyUse.time={}
	local payments,trips={},0
	gameApi.Event=function(_,event,payment)
		assert(event=="StickerStackActivate")
		table.insert(payments,payment)
		mods={{Start=os.time(),Dur=300}}
	end
	reportStatus=function() end
	inventory.Has=function(_,items) return items.Ticket==25 end
	goTo=function() trips+=1 round.Round=21 end
	rbc.StackerStep(20)
	eq(trips,0)
	rbc.challenge.Visible=false
	round.RoundState="Menu"
	gameApi.Cache=function(_,path)
		if path then return round end
		return {RoboChallenges={ActiveChallenge=round}}
	end
	mods={{Start=os.time(),Dur=300}}
	rbc.StackerStep(20)
	eq(trips,0)
	mods={}
	toyUse.nextStackCheck=nil
	eq(rbc.StackerStep(20),true)
	eq(trips,1)
	eq(#payments,0)
	round.Round=20
	toyUse.nextStackCheck=nil
	goTo=function() trips+=1 end
	eq(rbc.StackerStep(20),true)
	eq(payments[1],"Tickets")
	rbc.StackerStep(20)
	eq(trips,2)
	toyUse.nextStackCheck=nil
	toyUse.time={}
	mods={}
	cfg.toys.stackmethod="Stickers"
	cfg.toys.stackselect={["Blue Hive Skin"]=true,["Small Dandelion"]=true}
	local skin={GetTypeName=function() return "Blue Hive Skin" end}
	local sticker={GetTypeName=function() return "Small Dandelion" end}
	gameApi.StickerStack={GetDonatableStickerFiles=function() return {skin,sticker} end}
	eq(rbc.StackerStep(20),true)
	eq(payments[2],sticker)
	mods={}
	toyUse.time={}
	toyUse.nextStackCheck=nil
	goTo=function() cfg.toys.stackselect["Small Dandelion"]=nil end
	rbc.StackerStep(20)
	eq(#payments,2)

	rbc.challenge.Visible=true
	round.RoundState="Running"
	-- Candidate filtering and R6 tie-breaking, including fallback to Homepage.
	local function tile(text) return {Text={Text=text}} end
	buffs.Fields={["Bamboo Field"]=tile("x2"),["Pine Tree Forest"]=tile("x2"),
		["Stump Field"]=tile("x4"),["Mountain Top Field"]=tile("x4"),["Rose Field"]=tile("x4")}
	monsterSpawners={StumpSnail="snail"}
	mobCooldown=function() return false end
	tracked.mondo=true
	local attempts,activations=0,0
	toyUse.Do=function(_,name,probe,valid)
		assert(name=="Blue Field Booster")
		if probe then attempts+=1 return true end
		if valid() then activations+=1 end
	end
	local colorTarget={Pollen="Blue"}
	local forced={Field="Pine Tree Forest",Pollen="Blue"}
	eq(rbc.BoosterStep(forced,20),nil)
	eq(rbc.BoosterStep(colorTarget,19),nil)
	cfg.rbc.homepage,cfg.rbc.homepagemin=true,2
	eq(rbc.BoosterStep(forced,20,{{"Homepage",2}}),nil)
	eq(attempts,0)
	cfg.rbc.fieldboosters={}
eq(rbc.BoosterStep(colorTarget,20),"Bamboo Field")
eq(attempts,0)
cfg.rbc.fieldboosters={["Blue Field Booster"]=true}
local chosen,travelled=rbc.BoosterStep(colorTarget,20,{{"Homepage",2}})
	eq(travelled,true)
	eq(activations,1)
	eq(rbc.BoosterStep(colorTarget,20),"Bamboo Field")
	eq(attempts,1)
	cfg.autofarm.field1="Sunflower Field"
	eq(rbc.BoosterStep(colorTarget,20),"Pine Tree Forest")
	cfg.boosters.fieldsblacklist={["Pine Tree Forest"]=true}
	eq(rbc.BoosterStep(colorTarget,20),"Bamboo Field")
	buffs.Fields["Bamboo Field"]=tile("x1")
	eq(rbc.BoosterStep(colorTarget,20),nil)
	tracked.mondo=false
	rbc.boosterChecks=nil
	eq(rbc.BoosterStep(colorTarget,20),"Mountain Top Field")
	eq(attempts,1)
	eq(rbc.ResolveField(forced,nil,cfg.rbc,nil,"Bamboo Field"),"Pine Tree Forest")
	eq(rbc.ResolveField(colorTarget,{{"Homepage",2}},cfg.rbc,nil,"Bamboo Field"),"Bamboo Field")
	eq(rbc.ResolveField(colorTarget,nil,cfg.rbc,nil,"Bamboo Field"),"Bamboo Field")
	eq(rbc.BoosterName("Red",{["Red Field Booster"]=true},state),"Red Field Booster")
	eq(rbc.BoosterName("White",{["Field Booster"]=true},state),"Field Booster")
	eq(rbc.BoosterName("White",{["Field Booster"]=true},{bees=24}),nil)
	eq(rbc.BoosterName("Blue",false,state),nil)
	-- No real client. Check the same inventory path invoked after travelling.
	local field = "Bamboo Field"
	local owned = {["Loaded Dice"]=1,["Field Dice"]=2,Glitter=1}
	local allowed = "Loaded Dice"
	local history, budget = {}, {dice=0}
	local function pick(combo)
		return rbc.BoostItem(field,combo,3,allowed,true,owned,history,budget,2000,900)
	end
	eq(pick(3),nil)
	eq(pick(4),nil)
	eq(pick(2),"Glitter")
	eq(pick(0),"Loaded Dice")
	history.loaded=1900
	eq(pick(0),"Glitter")
	allowed="Smooth Dice"
	eq(pick(0),"Glitter")
	owned[allowed]=1
	eq(pick(0),allowed)
	allowed="Field Dice"
	eq(pick(0),"Field Dice")
	history.dice1field={time=1800,field=field}
	eq(pick(0),"Glitter")
	history.glitter={time=1101,field="Pine Tree Forest"}
	eq(pick(0),nil)
	history.glitter.time=1100
	eq(pick(0),"Glitter")
	history.usedice=1996
	eq(pick(2),nil)
	history.usedice=1995
	eq(pick(2),"Glitter")
	budget.glitter=true
	budget.dice=250
	eq(pick(2),nil)
	history.dice1field=nil
	eq(pick(2),"Field Dice")
	allowed=nil
	eq(pick(2),nil)
	allowed="Loaded Dice"
	local originalInventory,originalCache,originalField=inventory,cache,getFieldAt
	local requests={}
	inventory={Fetch=function() return owned end,Use=function(_,name) table.insert(requests,name) return true end}
	local originalPlayer=localPlayer
	localPlayer={Character={FindFirstChild=function() return {Position=field} end}}
	getFieldAt=function(pos) return {Name=pos} end
	cache={Materials={}}
	cfg.rbc.preset="Blue"
	cfg.boosters.allowed=allowed
	cfg.boosters.fieldsblacklist={}
	round.Round=20
	round.ActiveQuest={Tasks={questTask("Collect Pollen",100,0,"Blue",field)}}
	rbc.boostBudget=nil
	local function attempt()
		if rbc.boostBudget then rbc.boostBudget.nextCheck=nil end
		return rbc.BoostInventory(20,field)
	end
	eq(attempt(),nil)
	cfg.rbc.usedice,cfg.rbc.dicetype=true,allowed
	cfg.rbc.useglitter=true
	cfg.boosters.fieldsblacklist[field]=true
	eq(attempt(),nil)
	cfg.boosters.fieldsblacklist={}
	local character=localPlayer.Character
	localPlayer.Character=nil
	eq(attempt(),nil)
	localPlayer.Character={FindFirstChild=function() return {Position="Pine Tree Forest"} end}
	eq(attempt(),nil)
	localPlayer.Character=character
	round.Round=21
	eq(attempt(),nil)
	round.Round=20
	round.ActiveQuest.Tasks[1].Zone="Blue Flower Field"
	eq(attempt(),nil)
	round.ActiveQuest.Tasks[1].Zone=field
	round.ActiveQuest.Tasks[1].Type="Convert Pollen"
	eq(attempt(),nil)
	round.ActiveQuest.Tasks[1].Type="Collect Pollen"
	eq(#requests,0)
	cfg.rbc.customdice=true
	cfg.rbc.dicerules={["No Dice"]={true,1,1,{}},["Loaded Dice"]={true,1,1,{}}}
	cfg.rbc.useglitter=false
	eq(attempt(),nil)
	eq(#requests,0)
	cfg.rbc.customdice=false
	cfg.rbc.useglitter=true
	eq(attempt(),"Loaded Dice")
	eq(rbc.boostBudget.dice,1)
	eq(attempt(),nil)
	cache.Materials.usedice=nil
	rbc.boostBudget.last=nil
	buffs.Fields[field]=tile("x2")
	eq(attempt(),"Glitter")
	eq(cache.Materials.glitter.field,field)
	eq(#requests,2)
	rbc.boostBudget.last=nil
	cache.Materials={}
	eq(attempt(),"Loaded Dice")
	cache.Materials={}
	round.Round=21
	owned["Loaded Dice"]=0
	cfg.rbc.useglitter=false
	eq(rbc.BoostInventory(21,field),nil)
	cfg.rbc.dicetype="Smooth Dice"
	cfg.rbc.usedice=false
	rbc.boostBudget.nextCheck=nil
	eq(rbc.BoostInventory(21,field),nil)
	cfg.rbc.usedice=true
	eq(rbc.BoostInventory(21,field),"Smooth Dice")
	eq(#requests,4)
	localPlayer=originalPlayer
	inventory,cache,getFieldAt=originalInventory,originalCache,originalField
end
do
	local data={Eggs={Ticket=50,Cog=100},RoboChallenges={},Honeycomb={x1={y1={Type="Basic"}}}}
	gameApi.Cache=function() return data end
	cfg.rbc={enabled=true,buypass=true,passcooldown=10,precise=true,precisemin=5}
	state.bees=30
	rbc.frame.Visible=false
	rbc.challenge.Visible=false
	eq(rbc.EntryStatus(),"buy")
	data.Eggs.Ticket=49
	eq(rbc.EntryStatus(),"skip")
	data.Eggs.Ticket=50
	state.bees=29
	eq(rbc.EntryStatus(),"skip")
	state.bees=30
	data.RoboChallenges.ActiveChallenge={RoundState="Menu"}
	eq(rbc.EntryStatus(),"resume")
	data.RoboChallenges.ActiveChallenge.RoundState="Running"
	eq(rbc.EntryStatus(),"wait")
	data.RoboChallenges.ActiveChallenge=nil
	data.Eggs.RoboPass=1
	eq(rbc.EntryStatus(),"start")
	data.Eggs.RoboPass=nil
	local attempts,waited=0,0
	toyUse.Do=function(_,name,_,ready)
		assert(name=="Robo Pass Dispenser" and ready())
		attempts+=1
		return true
	end
	task.wait=function()
		waited+=1
		if waited==3 then data.Eggs.RoboPass=1 end
		assert(waited<=3)
	end
	eq(rbc.BuyPass(),true)
	eq(attempts,1)
	eq(waited,3)
	data.Eggs.RoboPass=0
	eq(rbc.EntryStatus(),"skip")
	rbc.pass=nil
	task.wait=function() cfg.rbc.enabled=false end
	eq(rbc.BuyPass(),false)
	eq(rbc.pass,nil)
	cfg.rbc.enabled=true
	eq(rbc.BuyPass(),false)
	eq(attempts,2)
	gameApi.BuffInfo=function() return os.time()-10,10 end
	eq(rbc.HasPrecise(),false)
	eq(rbc.NeedsPrecision(5),false)
	data.Honeycomb.x2={y3={Type="Precise",Traits={"Gifted"}}}
	eq(rbc.HasPrecise(),true)
	eq(rbc.NeedsPrecision(5),false)
	local nextRound, selecting=rbc.PreparationRound({Round=4,FinishedRound=4,RoundState="Menu"})
	eq(nextRound,5)
	eq(selecting,false)
	nextRound,selecting=rbc.PreparationRound({Round=5,FinishedRound=4,RoundState="Menu"})
	eq(nextRound,5)
	eq(selecting,true)
	eq(rbc.PreparationRound(nil),1)
	eq(rbc.PreparationRound({Round=4,RoundState="Running"}),nil)
	gameApi.BuffInfo=function() return os.time()-40,10 end
	eq(rbc.NeedsPrecision(5),true)
	eq(rbc.NeedsPrecision(4),false)
	eq(rbc.NeedsPrecision(nil),false)
	cfg.rbc.precisemin=1
	eq(rbc.NeedsPrecision(nil),true)
	gameApi.BuffInfo=function() return os.time(),9 end
	eq(rbc.NeedsPrecision(5),true)
	gameApi.BuffInfo=nil
	buffs.Precision={Text={Text="x10"},Percent={Size={Y={Scale=0.6}}}}
	eq(rbc.NeedsPrecision(5),false)
	buffs.Precision.Percent.Size.Y.Scale=0.4
	eq(rbc.NeedsPrecision(5),true)
end
-- The real game sends option indices, with {x,y} records in the same order.
-- These shapes include HC301 (Battle Momentum) and HC302 (Jugglers).
do
	local oldSettings, oldEngine, oldPlayer = cfg.rbc, KartaUnlockerEngine, localPlayer
	local profile={preset="Blue",combobeemode="Off",combobeeprotect=0,combobeeminround=1}
	cfg.rbc=profile
	local function bee(name,lvl) return {Type=name,Lvl=lvl or 8} end
	local hive={
		x1={y1=bee("Hasty"), y2=bee("Ninja"), y3=bee("Lion")},
		x2={y1=bee("Bomber"), y2=bee("Puppy"), y3=bee("Bomber")},
		x3={y1=bee("Basic"), y2=bee("Digital"), y3=bee("Lion",20)},
		x4={y1=bee("Commander"), y2=bee("Demo"), y3=bee("Riley")},
	}
	local battle={{1,1},{1,2},{1,3}}
	local jugglers={{2,1},{2,2},{2,3}}
	local active={{Name="HC301",X=1,Y=1},{Name="HC302",X=2,Y=1}}
	local data={Honeycomb=hive,HiveCombos={Active=active}}
	local run={Round=5,ActiveBeeOptions={{3,1},{2,3},{1,3}},ActiveBees={x1={y1=true,y2=true},x2={y1=true}}}
	local function pick() return rbc.BeeChoice(run,data) end
	local function expect(index,seek,c,a,p)
		local card,roll=pick()
		eq(card.index,index)
		eq(roll,seek)
		eq(card.completes,c)
		eq(card.advances,a)
		eq(card.participates,p)
	end
	local reads=0
	local names={HC301=battle,HC302=jugglers}
	KartaUnlockerEngine={HiveCombos={
		GetSlots=function(name,x,y)
			reads+=1
			local cells=names[name]
			if cells and cells[1][1]==x and cells[1][2]==y then return cells end
		end,
		Get=function(name)
			if name=="HC302" then return {Slots={{1,1,"Bomber"},{1,2,"Puppy"},{1,3,"Bomber"}}} end
		end,
	}}
	expect(1,true)
	eq(reads,0)
	profile.combobeemode="Tie-Breaker"
	expect(1,true,0,0,0)
	profile.combobeemode="Complete First"
	expect(3,false,1,0,0)
	profile.combobeemode="Max Combos"
	expect(3,false,1,0,0)
	-- A higher-level duplicate is not interchangeable with the missing slot.
	run.ActiveBeeOptions={{3,3},{1,3},{3,1}}
	profile.combobeemode="Tie-Breaker"
	expect(3,true,0,0,0)
	run.ActiveBeeOptions={{3,3},{1,3}}
	expect(2,true,1,0,0)
	run.ActiveBees.x1.y3=true
	run.ActiveBeeOptions={{3,3},{3,1}}
	profile.combobeemode="Max Combos"
	expect(2,true,0,0,0)
	run.ActiveBees.x1.y3=false
	-- An optimistic client-side update may briefly leave an already chosen card.
	run.ActiveBeeOptions={{1,1},{1,3}}
	eq(pick(),nil)
	-- A second active slot can arrive before its hive cell. The partial grid
	-- must not route a stale card through the disabled-mode selector.
	run.ActiveBees.x2.y8=true
	eq(pick(),nil)
	run.ActiveBees.x2.y8=nil
	hive.x2.y8=bee("Empty")
	run.ActiveBeeOptions={{2,8},{1,3}}
	eq(pick(),nil)
	run.ActiveBees.x2.y8=true
	run.ActiveBeeOptions={{3,1},{3,3}}
	eq(pick(),nil)
	run.ActiveBees.x2.y8,hive.x2.y8=nil,nil
	run.ActiveBeeOptions={{3,1},{2,3},{1,3}}
	run.ActiveBees={[1]={[1]=true,[2]=true},["2"]={["1"]=true}}
	expect(3,false,1,0,0)
	run.ActiveBees={x1={y1=true},x2={}}
	expect(3,false,0,1,0)
	profile.combobeemode="Complete First"
	expect(1,true,0,0,0)
	profile.combobeemode="Max Combos"
	run.ActiveBees={}
	expect(2,true,0,0,1)
	run.ActiveBeeOptions={{3,2},{2,3},{1,3}}
	expect(2,false,0,0,1) -- Digital itself is on screen
	run.ActiveBeeOptions={{3,1},{2,3},{1,3}}
	run.ActiveBees={x1={y1=true,y2=true},x2={y1=true,y2=true},x4={y1=true,y2=true}}
	-- Synthetic overlap stresses multiple completions. A repeated record
	-- for the same active placement must not be counted twice.
	table.insert(active,{Name="HC301",Slots=battle})
	table.insert(active,{Name="Extra",Slots={{4,1},{4,2},{1,3}}})
	expect(3,false,2,0,0)
	profile.combobeemode="Complete First"
	expect(3,false,2,0,0)
	table.remove(active)
	expect(2,false,1,0,0)
	table.remove(active)
	run.ActiveBees.x2.y2=nil

	profile.beeprioritiesenabled=true
	profile.beepriorities={Basic=3,Bomber=6,Lion=7,Digital=1}
	profile.beepriorityrounds={Basic=5}
	for _,mode in ipairs({"Complete First","Max Combos"}) do
		profile.combobeemode=mode
		profile.combobeeprotect=3
		expect(1,false,0,0,0) -- do not spend a reroll even with a protected winner
		profile.combobeeprotect=2
		expect(3,false,1,0,0)
		profile.combobeeprotect=3
		run.Round=4
		expect(3,false,1,0,0)
		run.Round=5
	end
	profile.beeprioritiesenabled=false
	profile.combobeeprotect=10
	expect(3,false,1,0,0)
	profile.beeprioritiesenabled=true
	profile.combobeeprotect=0
	profile.combobeemode="Tie-Breaker"
	profile.beepriorityrounds={Basic=6,Bomber=6,Lion=6}
	expect(3,true,1,0,0)
	profile.beepriorityrounds={}
	profile.beepriorities.Lion=3
	expect(3,true,1,0,0)
	profile.beepriorities.Lion=7
	expect(1,true,0,0,0)
	profile.combobeemode="Complete First"
	profile.combobeeminround=6
	expect(1,true)
	run.Round="Round 6"
	expect(3,false,1,0,0)
	profile.combobeeupgradesonly=true
	run.ActiveUpgradeOptions={{"Multi-Core",0,true}}
	run.ActiveUpgrades={{"DDoS",2},{"Monetize",0},{"Autocomplete",false}}
	expect(1,true)
	for _,name in ipairs({"Multi-Core","Monetize","Autocomplete"}) do
		run.ActiveUpgrades={{name,1}}
		expect(3,false,1,0,0)
	end
	run.ActiveUpgrades={}
	expect(1,true)
	profile.combobeeupgradesonly=false

	-- The optional fourth card uses the same slot lookup and original index.
	run.ActiveBeeOptions={{3,1},{2,3},{3,3},{1,3}}
	expect(4,false,1,0,0)
	run.ActiveBeeOptions={{3,1},{2,3},{1,3}}
	data.HiveCombos={Active={},Locked=active}
	expect(1,true,0,0,0)
	data.HiveCombos=nil
	localPlayer={FindFirstChild=function(_,key)
		eq(key,"Honeycomb")
		return {Value={GetAttribute=function(_,attr) eq(attr,"HiveCombos") return "shown" end}}
	end}
	KartaUnlockerEngine.HiveCombos.DecodeShown=function(text)
		eq(text,"shown")
		return 7,{{Slots=battle}},{{Slots=jugglers}}
	end
	expect(3,false,1,0,0)
	KartaUnlockerEngine.HiveCombos.DecodeShown=function() error("unknown format") end
	expect(1,true,0,0,0)
	-- If GetSlots is missing, use the same anchored placement as the editor.
	KartaUnlockerEngine.HiveCombos.GetSlots=nil
	KartaUnlockerEngine.Core={comboByName={HC301={def={Placements={{X=1,Y=1,Slots=battle}}}}}}
	data.HiveCombos={Active={{Name="HC301",X=1,Y=1}}}
	expect(3,false,1,0,0)
	data.HiveCombos.Active[1].Y=2
	expect(1,true,0,0,0)
	-- Invalid coordinates cannot fall back to a different copy by bee type.
	local def=KartaUnlockerEngine.Core.comboByName.HC301.def
	def.Slots={{1,1,"Hasty"},{1,2,"Ninja"},{1,3,"Lion"}}
	data.HiveCombos.Active={{Name="HC301",X=0,Y=1}}
	expect(1,true,0,0,0)
	data.HiveCombos.Active={{Name="HC301",X=1,Y=1}}
	table.insert(def.Placements,1,false)
	expect(3,false,1,0,0)
	-- A known anchor without a usable placement must not credit a matching
	-- bee type elsewhere. Name-only records still support type counting.
	def.Placements=nil
	expect(1,true,0,0,0)
	-- Anonymous copies can refer to the same placement in a different order.
	data.HiveCombos.Active={{Slots=battle},{Slots={{1,3},{1,1},{1,2}}}}
	expect(3,false,1,0,0)
	-- Two distinct placements of one combination can both need the same card.
	data.HiveCombos.Active={{Name="A",Slots=battle},{Name="A",Slots={{2,1},{1,2},{1,3}}}}
	expect(3,false,2,0,0)
	data.HiveCombos.Active={{Slots={{1,1},{1,1},{1,3}}},{Slots={{4,10},{1,2},{1,3}}}}
	expect(1,true,0,0,0)
	-- A four-bee combo has a weaker early step and a strong penultimate step.
	data.HiveCombos.Active={{Slots={{1,1},{1,2},{2,2},{1,3}}}}
	run.ActiveBees={x1={y1=true}}
	profile.combobeemode="Max Combos"
	expect(3,true,0,0,1)
	run.ActiveBees.x1.y2=true
	expect(3,false,0,1,0)
	run.ActiveBees.x2={y2=true}
	expect(3,false,1,0,0)

	-- No valid slot layout. Type counts consume just one of the two Bombers.
	data.HiveCombos={Active={"HC302"}}
	run.ActiveBeeOptions={{3,1},{Type="Bomber"},{Type="Lion",Lvl=8}}
	run.ActiveBees={x2={y1=true}}
	profile.combobeemode="Max Combos"
	expect(2,false,0,1,0)
	run.ActiveBees.x2.y2=true
	expect(2,false,1,0,0)
	run.ActiveBees.x2.y3=true
	expect(1,false,0,0,0)
	run.ActiveBees.x2.y3=false
	data.HiveCombos={Active={{Name="HC302",Slots=jugglers}}}
	expect(2,false,1,0,0)
	local fingerprint=rbc.MenuOffer(run,"Bee")
	eq(type(fingerprint),"string")
	run.ActiveBeeOptions[2].Type="Hasty"
	eq(rbc.MenuOffer(run,"Bee")==fingerprint,false)
	profile.combobeemode="Off"
	eq(rbc.MenuOffer(run,"Bee"),nil)
	eq(pick(),nil)
	cfg.rbc,KartaUnlockerEngine,localPlayer=oldSettings,oldEngine,oldPlayer
end
-- Verify the actual preset tables, editor and menu controller together.
do
	local profile={enabled=true,preset="Blue",beepriorities={Basic=1,Cool=2},rerollbees=true,rerollbeesmax=2}
	cfg.rbc=profile
	local cells={x1={y1={Type="Basic",Lvl=5},y2={Type="Cool",Lvl=10},y3={Type="Digital",Lvl=1}}}
	local data={Honeycomb=cells,RoboChallenges={},Eggs={Cog=5}}
	local offer={Round=5,RoundState="Menu",ActiveBeeOptions={{1,1},{1,2}},ActiveBees={}}
	data.RoboChallenges.ActiveChallenge=offer
	local picked,seek=rbc.BeeChoice(offer,data)
	eq(picked.index,1)
	eq(seek,true)
	offer.ActiveBeeOptions={{1,1},{1,3}}
	picked,seek=rbc.BeeChoice(offer,data)
	eq(picked.index,2)
	eq(seek,false)
	offer.ActiveBeeOptions={{1,1},{1,2}}
	offer.ActiveBees={x1={y3=true}}
	picked,seek=rbc.BeeChoice(offer,data)
	eq(seek,false)
	offer.ActiveBees={}
	cells.x1.y3=nil
	picked,seek=rbc.BeeChoice(offer,data)
	eq(seek,false)
	cells.x1.y3={Type="Digital",Lvl=1}
	cells.x1.y1.Type="Vicious"
	cells.x1.y2.Type="Tabby"
	profile.preset="Red"
	eq(rbc.BeeChoice(offer,data).index,1)
	profile.preset="White"
	eq(rbc.BeeChoice(offer,data).index,2)
	profile.preset="Blue"
	eq(rbc.BeeChoice(offer,data).index,2)
	cells.x1.y1.Type="Basic"
	cells.x1.y2.Type="Cool"
	profile.beeprioritiesenabled=true
	local types={"Basic","Cool","Digital","Bear"}
	local hiveRows={{name="Cool"},{name="Basic"},{name="Cool"},{empty=true,name="Bear"}}
	eq(table.concat(E.beeOrder(types,hiveRows,profile.beepriorities),","),"Basic,Cool")
	profile.beepriorityrounds={Basic=6}
	eq(rbc.BeeChoice(offer,data).index,2)
	offer.Round=6
	eq(rbc.BeeChoice(offer,data).index,1)
	profile.beepriorities.Basic=3
	eq(rbc.BeeChoice(offer,data).index,2)
	eq(table.concat(E.beeOrder(types,hiveRows,profile.beepriorities),","),"Cool,Basic")
	cells.x1.y1.Type="Cool"
	cells.x1.y1.Mutas={Movespeed=2}
	cells.x1.y2.Mutas={AbilityRate=1.05}
	eq(rbc.BeeChoice(offer,data).index,1)
	cells.x1.y2.Mutas={Movespeed=6}
	eq(rbc.BeeChoice(offer,data).index,2)
	cells.x1.y1.Equips={"Hat"}
	eq(rbc.BeeChoice(offer,data).index,1)
	cells.x1.y2.Traits={"Gifted"}
	eq(rbc.BeeChoice(offer,data).index,2)
	cells.x1.y1={Type="Basic",Lvl=5}
	cells.x1.y2={Type="Cool",Lvl=10}
	offer.ActiveBeeOptions={[1]={1,1},[3]={1,3}}
	eq(rbc.BeeChoice(offer,data),nil)
	eq(rbc.ValidList({[1]=true,[2]=true,[4]=true,[6]=true}),false)
	eq(rbc.ValidList({}),false)
	eq(rbc.ValidList({},true),true)
	eq(rbc.QuestChoice({ActiveQuestOptions={[1]=tied,[3]=tied}},6),nil)
	eq(rbc.QuestChoice({ActiveQuestOptions={{Reward=1,Tasks={[1]={Type="Make Honey"},[3]={Type="Convert Pollen"}}}}},6),nil)
	local _,_,validUp=rbc.UpgradeChoice({ActiveUpgrades={},ActiveUpgradeOptions={[1]="None",[3]="None"}},{Eggs={Cog=3}},6)
	eq(validUp,false)
	profile.rerollquests,profile.rerollmin=true,6
	local convert={Tasks={{Type="Convert Pollen"}},Reward=20}
	local good={Tasks={{Type="Collect Pollen",Color="Blue"}},Reward=5}
	local wrong={Tasks={{Type="Collect Pollen",Color="Red"}},Reward=8}
	local quests={ActiveQuestOptions={convert,good}}
	local q,roll=rbc.QuestChoice(quests,6)
	eq(q.index,2)
	eq(roll,false)
	quests.ActiveQuestOptions={convert,wrong}
	q,roll=rbc.QuestChoice(quests,6)
	eq(roll,true)
	profile.highestcog,profile.highestcogmax,profile.cogconvert=true,6,true
	q,roll=rbc.QuestChoice(quests,6)
	eq(q.index,1)
	eq(roll,false)

	-- An actual menu reroll yields Digital. Do not spend a second reroll.
	profile.beeprioritiesenabled=false
	rbc.ResetChallenge()
	popup.Visible=false
	menu.EndScreen.Visible=false
	menu.StartRoundButton.Visible=false
	menu.BeeSelectScreen.Visible=true
	menu.TitleBar.Title.Text="Round 6"
	menu.RerollButton={Visible=true,BackgroundTransparency=0,Text1={Text="2"}}
	rbc.frame={Visible=true,MainFrame={Box=menu,ActiveBeesTxt={Text="1"}}}
	rbc.challenge.Visible=false
	offer.ActiveBeeOptions={{1,1},{1,2}}
	gameApi.Cache=function() return data end
	local events={}
	gameApi.Event=function(_,name,index)
		table.insert(events,name)
		if name=="RoboBearReroll" then
			data.Eggs.Cog-=5
			offer.ActiveBeeOptions={{1,1},{1,3}}
			menu.RerollButton.Text1.Text="1"
		else
			eq(index,2)
			menu.BeeSelectScreen.Visible=false
			rbc.frame.Visible=false
			rbc.challenge.Visible=true
		end
	end
	ticks=0
	eq(rbcStep(),true)
	eq(table.concat(events,","),"RoboBearReroll,RoboBearBeeSelect")
	eq(rbc.rerollbees,1)

	-- Real controller with an affordable reroll and an unselected Digital.
	-- The winner is index 2 even though Basic has a higher preset rank.
	cells.x2={y1={Type="Bear",Lvl=6},y2={Type="Music",Lvl=6}}
	data.HiveCombos={Active={{Name="Active",Slots={{2,1},{2,2},{1,2}}}}}
	for _,mode in ipairs({"Complete First","Max Combos"}) do
		profile.combobeemode=mode
		offer.ActiveBees={x2={y1=true,y2=mode=="Complete First"}}
		offer.ActiveBeeOptions={{1,1},{1,2}}
		data.Eggs.Cog=100
		rbc.ResetChallenge()
		rbc.RoboBearReroll,rbc.RoboBearBeeSelect=nil,nil
		rbc.frame.Visible,rbc.challenge.Visible,menu.BeeSelectScreen.Visible=true,false,true
		events,ticks={},0
		eq(rbcStep(),true)
		eq(table.concat(events,","),"RoboBearBeeSelect")
		eq(rbc.rerollbees,nil)
		eq(rbc.menuCharge,nil)
		eq(data.Eggs.Cog,100)
	end
	profile.combobeemode="Off"
end
do
	eq(E.firstRound({["Round 1"]=true,["Round 2"]=true}),3)
	eq(E.firstRound(20),20)
	local function compare(previous,candidate,preset,x,y)
		local rules={P1={["+% Blue Pollen"]={true,false,0.01,x},["+% Pollen"]={true,false,0.01,y}}}
		return cogBetter(previous,candidate,rules,{{Select=1}},preset,E.cogRank)
	end
	eq(compare("+10% Pollen","+15% Blue Pollen","Blue"),false)
	eq(compare("+10% Pollen","+18% Blue Pollen","Blue"),true)
	eq(compare("+15% Blue Pollen","+10% Pollen","Blue"),true)
	eq(compare("+15% Blue Pollen","+10% Pollen","Blue",1,2),false)
	eq(compare("+10% Pollen","+15% Blue Pollen","Blue",1,2),true)
	eq(compare("+10% Pollen\n+5% Bee Attack","+25% Blue Pollen","Blue"),false)
	eq(compare("+10% Pollen\n+5% Bee Attack","+25% Blue Pollen\n+4% Bee Attack","Blue"),false)
	eq(E.cogRank("Red","+% Mark Pollen"),nil)
	assert(E.cogRank("Red","+% Flame Pollen")<E.cogRank("Red","+% Bee Gather Pollen"))
	assert(E.cogRank("Red","+% Bee Gather Pollen")<E.cogRank("Red","+% Event Bee Pollen"))
	assert(E.cogRank("Red","+% Bee Attack")<E.cogRank("Red","+ Red Bee Attack"))
	assert(E.cogRank("Blue","+% Bee Attack")<E.cogRank("Blue","+ Blue Bee Attack"))
end
do
	local rules={P1={["+% Pollen"]={true,true,0.05}}}
	local function better(old,new)
		return cogBetter(old,new,rules,{{Select=1}})
	end
	eq(better("+10% Pollen","+11% Pollen"),true)
	eq(better("+11% Pollen","+10% Pollen"),false)
	eq(better("+10% Pollen","+10% Pollen"),false)
	eq(better("+8% Pollen\n+1 Bee Attack","+9% Pollen"),false)
	eq(better("+8% Pollen\n+1 Bee Attack","+9% Pollen\n+1 Bee Attack"),true)
	eq(better("unknown","+10% Pollen"),false)
	eq(better("+1% Pollen","+4% Pollen"),false)
	eq(better("+5% Pollen","+5% Pollen\n+1 Bee Attack"),true)
	local profile={preset="Blue",demonrounds={["Round 5"]=true,["Round 10"]=true}}
	local tasks={cogs={},mech={},mega={}}
	eq(rbc.CombatMask(profile,10,tasks),"Diamond Mask")
	tasks.cogs={1}
	eq(rbc.CombatMask(profile,10,tasks),"Demon Mask")
	tasks.cogs,tasks.mech={},{1}
	eq(rbc.CombatMask(profile,5,tasks),"Demon Mask")
	eq(rbc.CombatMask(profile,15,tasks),nil)
	profile.preset="Red"
	eq(rbc.CombatMask(profile,10,tasks),nil)
end
do
	-- Simulate physical drags at 75% UI scale. Exercise the live card callbacks.
	local drags, buttons, saved, failed = {}, {}, 0, false
	local gripCount = 0
	local names={"Bear","Cool","Basic","Digital"}
	local config={preset="Blue",beepriorities={Basic=1,Bear=2,Cool=3,Digital=4}}
	local w={scale={Scale=0.75},label=function() return {} end,box=function(_,p,_,_,width,height) return {Parent=p,width=width,height=height} end,
		Thumbnail=function() end,RowHover=function() end,Tooltip=function() end,Notify=function() end,
		GripIcon=function(_,card,x,y,size)
			assert(card.Parent and x>=0 and y>=0 and x+size<=card.width and y+size<=card.height)
			gripCount+=1
		end,
		cancel=function(_,card) assert(card.Parent) end,
		animate=function(_,card,props) card.Position=props.Position end,
		dragOn=function(_,_,start) table.insert(drags,start) end,
		button=function(_,_,_,_,_,_,fn) table.insert(buttons,fn) return {} end}
	local sc={AbsolutePosition={Y=0},AbsoluteSize={Y=300},CanvasPosition={Y=0}}
	local api={window=w,env={config={rbc=config},image=function() end,
		hive=function() return {{name="Basic"},{name="Cool"},{name="Cool"},{name="Digital"}} end,
		save=function() if failed then error("storage") end saved+=1 end}}
	-- A 430 px panel uses the compact Blue header and 74 px cards with 5 px gaps.
	local header,pitch=92,79
	eq(E.beeList(api,sc,0,430,names,config.beepriorities),header+3*pitch)
	eq(gripCount,3)
	eq(#drags,3)
	eq(saved,0)
	local first=(header+37)*w.scale.Scale
	local third=first+2*pitch*w.scale.Scale
	local move=drags[3]({Y=third})
	move({Y=first})
	w.afterDrag()
	eq(saved,1)
	eq(config.beepriorities.Digital,1)
	eq(config.beepriorities.Cool,3)
	eq(config.beepriorities.Basic,2)
	eq(config.beepriorities.Bear,4)
	eq(sc.ScrollingEnabled,true)
	failed=true
	drags[3]({Y=first})({Y=third})
	w.afterDrag()
	eq(config.beepriorities.Digital,1)
	buttons[6]()
	eq(config.beepriorityrounds.Digital,nil)
	failed=false
	for _=1,8 do buttons[6]() end
	eq(config.beepriorityrounds.Digital,9)
	eq(config.beepriorityrounds.Basic,nil)
	for _=1,30 do buttons[6]() end
	eq(config.beepriorityrounds.Digital,25)
	buttons[5]()
	eq(config.beepriorityrounds.Digital,24)
	eq(E.beeList(api,sc,0,720,names,config.beepriorities),212)
	eq(gripCount,6)
	eq(#drags,6)
	for _,text in ipairs({"1-25","1-5, 10, 15-25","None","5, 10, 15, 20"}) do
		eq(E.roundText(E.parseRounds(text)),text)
	end
	for _,text in ipairs({"","1,","0","26","10-4","2.5","1-26","a"}) do
		eq(E.parseRounds(text),nil)
	end
	local list
	for _,preset in ipairs({"Red","Blue","White"}) do
		config.preset=preset
		list=E.upgradeRows(api,upgradeNames)
		eq(#list,#upgradeNames)
		for _,row in ipairs(list) do
			eq(type(row.tip),"string")
			if preset=="White" then eq(row.grade,nil) end
		end
		if preset~="White" then eq(list[1].grade,"S") end
	end
	for _,name in ipairs({"Autocomplete","DDoS","Monetize","Multi-Core"}) do
		assert(table.find(upgradeNames,name), "missing live RBC upgrade in UI: "..name)
		local rows=E.upgradeRows(api,{name})
		eq(#rows,1)
		eq(rows[1].id,name)
		assert(rows[1].tip and rows[1].tip~="", "missing live RBC description: "..name)
	end
	local savedPreset=config.preset
	for _,preset in ipairs({"Red","Blue"}) do
		config.preset=preset
		for _,name in ipairs({"Autocomplete","DDoS","Monetize","Multi-Core"}) do
			assert(E.upgradeRows(api,{name})[1].grade, "missing guide grade: "..preset.." "..name)
		end
	end
	config.preset=savedPreset
	api.env.incomeUpgrades=function() return rbc.cogupgrades end
	config.upgrades={Credit={false,true,2,{}}}
	for _,enabled in ipairs({true,false}) do
		config.cogupgrades=enabled
		list=E.upgradeRows(api,upgradeNames)
		local count=0
		for _,row in ipairs(list) do
			if row.managed then
				count+=1
				eq(enabled,true)
				assert(table.find(rbc.cogupgrades,row.id))
			end
		end
		eq(count,enabled and 6 or 0)
		eq(config.upgrades.Credit[1],false)
	end
	local rule={true,1,{}, {},true}
	local ctx={round=6,quests={Honey=true},buffs={Materials={SuperSmoothie=true}}}
	eq(rbc.MaterialDue("Super Smoothie",rule,ctx,0,600),false)
	ctx.buffs.Materials={}
	eq(rbc.MaterialDue("Super Smoothie",rule,ctx,0,600),true)
end
do
	local amulet={cogpools={},cogtiers={}}
	local data={}
	local tiers={"Bronze","Silver","Gold","Diamond","Supreme"}
	for _,tier in ipairs(tiers) do
		data[tier.." Cog Amulet"]={{Select=1,Pool={{Desc="+5% Pollen",Value={0.01,0.12},Resolution=0.01}}}}
	end
	local actions,toggles={},{}
	local w={setTextSize=function(_,label,size) label.TextSize=size end,box=function() return {} end,RowHover=function() end,label=function() return {} end,
		button=function(_,_,_,_,_,_,fn) table.insert(actions,fn) end,
		Toggle=function(_,_,_,_,get,set) table.insert(toggles,set) end}
	local api={window=w,env={config={rbc={preset="Blue"},amulet=amulet},save=function() end,amulets=function() return data end}}
	for i,tier in ipairs(tiers) do E.cogHeader(api,{},430,tier,i) end
	eq(#toggles,5)
	toggles[4](true)
	eq(amulet.cogtiers.Diamond,true)
	eq(amulet.cogtiers.Bronze,nil)
	local slider
	w.Slider=function(_,_,_,_,size,_,_,_,get,set) assert(size>0) slider=set end
	w.Tooltip=function() end
	for _,tier in ipairs({"Diamond","Supreme"}) do
		E.cogStats(api,{},0,tier=="Diamond" and 288 or 720,tier)
		toggles[#toggles](true)
		slider(tier=="Diamond" and 0.06 or 0.09)
		w.afterDrag()
	end
	-- A cold mount yields between batches and stops if navigation destroys the host.
	local pools=data["Supreme Cog Amulet"]
	for n=2,10 do pools[n]=pools[1] end
	local previousTask=task
	local batches,largest,last=0,0,#toggles
	task={wait=function()
		batches+=1
		largest=math.max(largest,#toggles-last)
		last=#toggles
	end}
	local host={Parent=true,IsA=true}
	eq(E.cogStats(api,host,0,720,"Supreme"),590)
	assert(batches>=3 and largest<=3 and #toggles-last<=3)
	task.wait=function() host.Parent=nil end
	eq(E.cogStats(api,host,0,720,"Supreme"),0)
	task=previousTask
	eq(amulet.cogpools.Diamond.P1["+% Pollen"][3],0.06)
	eq(amulet.cogpools.Supreme.P1["+% Pollen"][3],0.09)
	eq(cogBetter("+6% Pollen","+8% Pollen",amulet.cogpools.Diamond,data["Diamond Cog Amulet"]),true)
	eq(cogBetter("+6% Pollen","+8% Pollen",amulet.cogpools.Supreme,data["Supreme Cog Amulet"]),false)
end
do
	-- The section headers and children survive toggles and search navigation.
	local callbacks, sc = {}, {}
	local view = {width=640,height=330,rows={}}
	local menu = {rows={{group="A"},{d={id="a"}},{group="B",collapsed=true},{d={id="b"}}}}
	local w = {
		RowHover=function() end,scale={Scale=1}, glass=function() return {} end, Scroll=function() return sc end,
		box=function(_,parent) return {Parent=parent} end, label=function() return {} end,
		button=function(_,parent,x,y,width,height,click) table.insert(callbacks,click) end,
		Setting=function(_,parent,id,x,y) return {Parent=parent,Position={Y={Offset=y}}} end,
		animate=function(_,node,props,t) for k,v in pairs(props) do node[k]=v end end,
	}
	V.page({registry={}},w,view,menu)
	local first,second=view.rows.a,view.rows.b
	eq(first.Parent.Parent.Size.y,48)
	eq(second.Parent.Parent.Size.y,0)
	eq(second.Parent.Parent.Interactable,false)
	local height=sc.CanvasSize.y
	callbacks[1]()
	eq(first.Parent.Parent.Size.y,0)
	eq(sc.CanvasSize.y,height-48)
	callbacks[2]()
	eq(second.Parent.Parent.Interactable,true)
	eq(sc.CanvasSize.y,height)
	callbacks[2]()
	view.reveal("b")
	eq(second.Parent.Parent.Size.y,48)
	eq(view.rows.b,second)
	eq(#callbacks,2)
	local loads=0
	local group={group="Gold",collapsed=true,content=function() loads+=1 return 219 end}
	V.page({registry={}},w,{width=640,height=330,rows={}},{rows={group}})
	eq(loads,0)
	callbacks[3]()
	eq(loads,1)
	eq(sc.CanvasSize.y,275)
	callbacks[3]()
	eq(sc.CanvasSize.y,56)
	callbacks[3]()
	eq(loads,1)
end
do
	-- Only the margins can dismiss a catalog. A drag ending outside must not dismiss it.
	for _,size in ipairs({{864,584},{804,444},{346,590}}) do
		local buttons,dialogScale={}
		local w={W=size[1],H=size[2],root={GetChildren=function() return {} end},
			box=function() return {} end,glass=function() return {} end,
			animate=function(_,node,props) for key,value in props do node[key]=value end end,
			Close=function(self) self.popup=nil end}
		mountOverlay(w,function(class,_,props)
			if class=="UIScale" then
				eq(props.Name,"DialogScale")
				dialogScale=props
				return props
			end
			eq(class,"TextButton")
			table.insert(buttons,props)
			props.Activated={Connect=function(_,fn) props.click=fn end}
			return props
		end)
		local dialog=w:Overlay(w.W-28,w.H-28)
		eq(dialog.Position.x,w.W/2)
		eq(dialog.Position.y,w.H/2)
		eq(dialogScale.Scale,1)
		eq(#buttons,4)
		local area=0
		for _,b in buttons do
			local x,y,a,h=b.Position.x,b.Position.y,b.Size.x,b.Size.y
			assert(x+a<=14 or y+h<=14 or x>=w.W-14 or y>=w.H-14)
			area+=a*h
		end
		eq(area,w.W*w.H-(w.W-28)*(w.H-28))
		w.drag={}
		buttons[1].click()
		assert(w.popup)
		w.drag=nil
		buttons[1].click()
		eq(w.popup,nil)
	end
end
do
	-- Drive the actual overlay callbacks with fake controls at all three window sizes.
	for _,size in ipairs({{864,584},{804,444},{346,590}}) do
		local narrow = size[1] < 650
		local profile={preset="Blue",cogupgrades=true,upgrades=false,upgradesenabled=true}
		local rows,actions,inputs,scrolls,toggles={},{},{},{},{}
		local search,closed,fail,notice,current
		local function signal()
			return {Connect=function(self,callback) self.fire=callback end}
		end
		local switches,lastLabel={},nil
		local w={W=size[1],H=size[2],assets={manifest={}}}
		function w:DragWindow(handle) assert(handle.Parent) end
		function w:Overlay() return {} end
		function w:Close() closed=true end
		function w:Notify(text) notice=text end
		function w:Scroll(parent)
			local sc={Parent=parent,ClearAllChildren=function() inputs={} current=nil end}
			table.insert(scrolls,sc)
			return sc
		end
		function w:box(parent,x,y,a,h)
			assert(a>0 and h>0)
			return {Parent=parent,ClearAllChildren=function() current=nil end}
		end
		local headerCard,headerAction
		function w:glass(parent,x,y,a,h)
			headerCard=self:box(parent,x,y,a,h)
			return headerCard
		end
		function w:animate(node,props) for key,value in props do node[key]=value end end
		function w:setTextSize(label,size) label.TextSize=size end
		function w:icon() end
		function w:GripIcon(grip,x,y,size)
			assert(grip.Parent and x>=0 and y>=0 and x+size<=32 and y+size<=50)
		end
		function w:RowHover() end
		function w:label(parent,text,x,y,a,h,role,_,align,edit)
			lastLabel=text
			assert(a>0 and h>0)
			if parent.Parent == scrolls[1] and role=="Body" then rows[text]=parent end
			if parent==headerCard and role=="SectionTitle" and rows[text] then current=text end
			if parent==headerCard and role=="Description" then headerAction=text end
			local l={Text=text,FocusLost=signal(),changed=signal(),GetPropertyChangedSignal=function(self) return self.changed end}
			if edit then
				if not search then search=l else table.insert(inputs,l) end
			end
			return l
		end
		function w:Action(parent,title,x,y,a,fn) actions[title]=fn end
		function w:button(parent,x,y,a,h,fn) parent.click=fn end
		function w:Toggle(parent,x,y,get,set)
			switches[lastLabel]=set
			local t={value=get(),set=set}
			toggles[parent]=t
			return function(value) t.value=value end
		end
		local api={window=w,env={config={rbc=profile},incomeUpgrades=function() return rbc.cogupgrades end,
			save=function() if fail then error("disk") end end}}
		do
			local names={"Alpha","Beta"}
			local store={
				list=function() return names end,accounts=function() return {} end,
				order=function(nextOrder) names=nextOrder end,
				default=function() return {} end,
				create=function(name) table.insert(names,name) end,
				rename=function(old,new) names[table.find(names,old)]=new end,
			}
			local grips={}
			local hoverCount,clearSearch=0,nil
			local oldHover,oldButton=w.RowHover,w.button
			function w:RowHover(card) hoverCount+=1 end
			function w:button(parent,x,y,a,h,fn,radius,quiet)
				if h==50 then eq(quiet,true) end
				if h==38 and a==38 then clearSearch=fn end
				oldButton(self,parent,x,y,a,h,fn)
			end
			w.scale={Scale=1}
			function w:dragOn(grip,start) table.insert(grips,start) end
			E.profiles(api,store,{config="Alpha"},{record=function() end})
			eq(#scrolls,2)
			eq(scrolls[1].CanvasSize.y,108)
			eq(hoverCount,2)
			scrolls[1].CanvasPosition={Y=0}
			scrolls[1].AbsolutePosition={Y=0}
			grips[1]({Y=25})({Y=79})
			w.afterDrag()
			eq(names[1],"Beta")
			search.Text="alpha"
			search.changed.fire()
			eq(scrolls[1].CanvasSize.y,54)
			clearSearch()
			eq(search.Text,"")
			actions["+ New / JSON"]()
			inputs[1].Text="Delta"
			actions.Defaults()
			eq(names[3],"Delta")
			inputs[1].Text="Delta 2"
			actions.Rename()
			eq(names[3],"Delta 2")
			search,rows,scrolls,inputs=nil,{},{},{}
			store.account={profile="Alpha"}
			store.status="Saved"
			local home={config="Alpha"}
			E.profileHome(api,store,home,{UserId=42,DisplayName="Test",Name="Sample"},{},{},0,size[1]-64)
			home.config="Delta 2"
			store.updateHome()
			local sample={{name="Fresh",status="Available"},{name="Existing",target="Existing",status="Name taken"}}
			function store.atlasRows() return sample end
			function store.importAtlas(name)
				eq(name,"Fresh")
				sample[1]={name=name,target=name,status="Imported"}
				return "Imported"
			end
			E.atlas(api,store)
			eq(scrolls[1].CanvasSize.y,136)
			actions.Import()
			eq(sample[1].status,"Imported")
			search.Text="exist"
			search.changed.fire()
			eq(scrolls[1].CanvasSize.y,68)
			w.RowHover,w.button=oldHover,oldButton
			search,rows,scrolls,inputs=nil,{},{},{}
		end
		E.items(api,"RBC Upgrades",upgradeNames)
		eq(#scrolls,2)
		eq(scrolls[1].CanvasSize.y,#upgradeNames*47)
		eq(scrolls[2].Parent.Visible,not narrow)
		local function filter(text) search.Text=text search.changed.fire() end
		filter("  HoMeP  ")
		eq(current,"Homepage")
		eq(rows.Homepage.Visible,true)
		eq(rows.Credit.Visible,false)
		rows.Homepage.click()
		eq(scrolls[2].Parent.Visible,true)
		toggles[rows.Homepage].set(true)
		eq(profile.upgrades.Homepage[1],true)
		toggles[scrolls[2]].set(true)
		eq(profile.upgrades.Homepage[2],true)
		inputs[1].Text="6"
		inputs[1].FocusLost.fire()
		actions["+"]()
		eq(profile.upgrades.Homepage[3],7)
		inputs[2].Text="1-3, 10"
		inputs[2].FocusLost.fire()
		eq(E.roundText(profile.upgrades.Homepage[4]),"1-3, 10")
		inputs[2].Text="26"
		inputs[2].FocusLost.fire()
		eq(inputs[2].Text,"1-3, 10")
		actions["All"]()
		eq(E.roundText(profile.upgrades.Homepage[4]),"1-25")
		fail=true
		actions["−"]()
		eq(profile.upgrades.Homepage[3],7)
		assert(notice:find("Save failed"))
		if narrow then
			actions["‹  Back"]()
			eq(search.Text,"  HoMeP  ")
			eq(scrolls[1].Parent.Visible,true)
		end
		filter("zzz-no-result")
		eq(current,nil)
		filter("")
		eq(rows.Credit.Visible,true)
		eq(toggles[rows.Credit],nil)
		scrolls[1].CanvasPosition={Y=120}
		rows.Credit.click()
		eq(current,"Credit")
		eq(#inputs,0)
		eq(scrolls[1].CanvasPosition.Y,120)
		if narrow then actions["‹  Back"]() end
		actions["‹  Back"]()
		eq(closed,true)
		search,closed,fail=nil,false,false
		scrolls,rows={},{}
		local sliders={}
		function w:Thumbnail() end
		api.env.image=function() end
		function w:Slider(_,_,_,_,lo,hi,step,get,set)
			table.insert(sliders,{get=get,set=set,hi=hi})
			return function() end
		end
		E.items(api,"RBC Materials",{"Blue Extract","Super Smoothie","Stinger"})
		eq(#scrolls,2)
		eq(sliders[1].hi,25)
		sliders[1].set(5)
		w.afterDrag()
		eq(closed,false)
		toggles[rows["Blue Extract"]].set(true)
		eq(profile.materials["Blue Extract"][3],5)
		filter("smooth")
		eq(rows["Blue Extract"].Visible,false)
		eq(current,"Super Smoothie")
		sliders[3].set(20)
		w.afterDrag()
		toggles[rows["Super Smoothie"]].set(true)
		eq(profile.materials["Super Smoothie"][3],20)
		eq(profile.materials["Super Smoothie"][2],20)
		eq(profile.materials["Blue Extract"][3],5)
		filter("Stinger")
		eq(sliders[5].hi,25)
		eq(#sliders,6)
		eq(sliders[6].hi,120)
		fail=true
		sliders[5].set(9)
		w.afterDrag()
		eq(profile.materials.Stinger,nil)
		fail=false
		search,rows,scrolls,sliders=nil,{},{},{}
		profile.usedrives={White=true}
		E.items(api,"RBC Drives",{"White Drive"})
		eq(current,"White Drive")
		eq(toggles[rows[current]].value,true)
		eq(sliders[2].hi,4)
		sliders[2].set(2)
		w.afterDrag()
		inputs[1].Text="1-7, 9-25"
		inputs[1].FocusLost.fire()
		switches.Goo(false)
		switches["Buy with cogs"](true)
		eq(profile.buydrives.White,true)
		local whiteRule=rbc.DriveRule(profile,"White")
		eq(whiteRule[7],false)
		eq(rbc.DriveAllowed(whiteRule,7,2,true,{Honey=true}),false)
		eq(rbc.DriveAllowed(whiteRule,7,3,true,{Honey=true}),true)
		eq(rbc.DriveAllowed(whiteRule,7,3,true,{Goo=true}),false)
		eq(rbc.DriveAllowed(whiteRule,8,3,true,{Honey=true}),false)
		sliders[1].set(9)
		w.afterDrag()
		eq(profile.driverules[current][3],9)
		eq(rbc.DriveAllowed(profile.driverules[current],8,3,true,{Honey=true}),false)
		eq(rbc.DriveAllowed(profile.driverules[current],9,3,true,{Honey=true}),true)
		search,rows,scrolls,sliders=nil,{},{},{}
		profile.customdice,profile.usedice=false,false
		E.items(api,"RBC Dice",{"Field Dice","Smooth Dice","Loaded Dice","Glitter"})
		switches["Use Dice"](true)
		switches["Use custom dice rules"](true)
		eq(profile.customdice,true)
		eq(profile.usedice,true)
		toggles[rows["Field Dice"]].set(true)
		switches.Red(false)
		inputs[1].Text="4, 8-10"
		inputs[1].FocusLost.fire()
		eq(rbc.DiceChoice(profile,8,{Pollen="Red"}),nil)
		eq(rbc.DiceChoice(profile,8,{Pollen="Blue"}),"Field Dice")
		eq(rbc.DiceChoice(profile,7,{Pollen="Blue"}),nil)
		rows.Glitter.click()
		eq(current,"Glitter")
		eq(headerAction,"Use Glitter")
		-- Compact editors mirror the list toggle in the header. Wide editors use the list.
		if narrow then switches["Use Glitter"](true) else toggles[rows.Glitter].set(true) end
		switches.Red(false)
		eq(profile.useglitter,true)
		eq(rbc.DiceChoice(profile,7,{Pollen="Blue"},nil,nil,true),"Glitter")
		eq(rbc.DiceChoice(profile,7,{Pollen="Red"},nil,nil,true),nil)
		eq(rbc.DiceChoice(profile,7,{Pollen="Blue"}),nil)
		rows["No Dice"].click()
		eq(current,"No Dice")
		eq(headerAction,"Block all dice")
		actions["No fields"]()
		switches["Mushroom Field"](true)
		if narrow then switches["Block all dice"](true) else toggles[rows["No Dice"]].set(true) end
		inputs[1].Text="25"
		inputs[1].FocusLost.fire()
		local deny=profile.dicerules["No Dice"]
		eq(deny[4]["Spider Field"],true)
		eq(deny[4]["Mushroom Field"],nil)
		eq(rbc.RoundEnabled(deny[3],24),false)
		eq(rbc.RoundEnabled(deny[3],25),true)
		profile.dicerules["Loaded Dice"]={true,1,1,{}}
		eq(rbc.DiceChoice(profile,25,{Field="Mushroom Field"}),nil)
		eq(rbc.DiceChoice(profile,25,{Field="Spider Field"}),"Loaded Dice")
		actions["All fields"]()
		eq(rbc.DiceChoice(profile,25,{Field="Spider Field"}),nil)
		switches["Require 2+ fields of this color"](true)
		eq(rbc.DiceChoice(profile,25,{Field="Spider Field"}),"Loaded Dice")
	end
end
do
	local card={Visible=true,FindFirstChild=function() return {Text="[Homepage] LVL 2",Visible=true} end,
		GetDescendants=function() return {{Name="TextDesc",ContentText="First line\nSecond line",Visible=true,IsA=function() return true end}} end}
	local screen={Visible=false,FindFirstChild=function() return {GetChildren=function() return {card} end} end}
	local cache={}
	E.captureUpgrade(screen,cache)
	eq(cache.Homepage,nil)
	screen.Visible=true
	E.captureUpgrade(screen,cache)
	local rows=E.upgradeRows({env={config={rbc={preset="Red"}},upgradeText=cache}},{"Homepage","Demarcate"})
	eq(cache.Homepage,"First line\nSecond line")
	for _,row in ipairs(rows) do
		eq(row.original,row.id=="Homepage")
		if row.original then eq(row.tip,cache.Homepage) end
	end
end
do
	-- Exercise the shared animation on a manually advanced render clock.
	local render,frame={},nil
	function render:Connect(callback)
		assert(not frame,"Duplicate fold animation")
		frame=callback
		return {Disconnect=function() if frame==callback then frame=nil end end}
	end
	local game={GetService=function(_,service)
		assert(service=="RunService")
		return {RenderStepped=render}
	end}
	local function advance(seconds)
		for _=1,math.round(seconds*60) do
			if not frame then break end
			frame(1/60)
		end
	end
	local UDim2={}
	function UDim2.new(x,ox,y,oy)
		return {X={Scale=x,Offset=ox},Y={Scale=y,Offset=oy}}
	end
	function UDim2.fromScale(x,y) return UDim2.new(x,0,y,0) end
	function UDim2.fromOffset(x,y) return UDim2.new(0,x,0,y) end
	local UDim={new=function(scale,offset) return {Scale=scale,Offset=offset} end}
	local data={new=function(value) return value end}
	local NumberSequence,NumberSequenceKeypoint,Path2DControlPoint=data,data,data
	local paths=0
	local function make(class,parent,props)
		local node=props or {}
		node.ClassName=class
		node.Parent=parent
		function node:Destroy() self.Parent=nil end
		if class=="Path2D" then
			function node:SetControlPoints(points)
				assert(#points>1)
				paths+=1
			end
		end
		return node
	end
	-- INSERT WORKSPACE LAUNCHER
	local restore,beginDrag,plate
	local reduced=false
	local w={W=640,H=520,scale={Scale=1}}
	function w:box(parent,x,y,a,h,_,_,_,class)
		return make(class or "Frame",parent,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(a,h),Visible=true})
	end
	function w:gradient(parent) return make("UIGradient",parent) end
	function w:rim(parent) return make("UIStroke",parent) end
	function w:color() end
	function w:cancel() end
	function w:animate(node,props,duration)
		assert(duration==0)
		for key,value in props do node[key]=value end
	end
	function w:icon() end
	function w:button(parent,x,y,a,h,fn)
		restore,plate=fn,parent
		local hit=self:box(parent,x,y,a,h)
		for _,key in {"MouseEnter","MouseLeave","MouseButton1Down","MouseButton1Up"} do
			hit[key]={Connect=function(self,callback) self.fire=callback end}
		end
		return hit
	end
	function w:Close() end
	function w:dragOn(hit,fn) assert(hit) beginDrag=fn end
	function w:duration() return reduced and 0 or .28 end
	local size=setmetatable({X=800,Y=600},{__sub=function(a,b)
		return setmetatable({X=a.X-b.X,Y=a.Y-b.Y},{__div=function(v,n) return Vector2.new(v.X/n,v.Y/n) end})
	end})
	local gui={AbsoluteSize=size,AbsolutePosition=Vector2.new(0,0),Enabled=true,Destroying={Once=function(self,callback) self.fire=callback end}}
	local origin,full=UDim2.new(.5,10,.5,5),UDim2.fromScale(1,1)
	local reveal=make("Frame",gui,{Position=origin,Size=full,Visible=true,ClipsDescendants=false})
	local center=UDim2.fromScale(.5,.5)
	local root=make("Frame",reveal,{Position=center,AbsolutePosition=Vector2.new(90,45),
		AbsoluteSize=Vector2.new(640,520),Visible=true,Interactable=true})
	local icon=mountLauncher(w,root,gui,reveal,make)
	icon.AbsolutePosition=Vector2.new(12,274)
	local function stable()
		eq(reveal.Position,origin)
		eq(reveal.Size,full)
		eq(reveal.ClipsDescendants,false)
		eq(root.Position,center)
		eq(w.scale.Scale,1)
	end
	local function settled(minimized)
		eq(frame,nil)
		eq(w.minimized,minimized)
		eq(root.Visible,not minimized)
		eq(root.Interactable,not minimized)
		eq(icon.Visible,minimized and not w.editingHud)
		stable()
	end
	eq(icon.Visible,false)
	eq(icon.Size.X.Offset,52)
	eq(icon.Size.Y.Offset,52)
	eq(paths,0)
	w:Minimize(true)
	assert(frame)
	eq(root.Interactable,false)
	eq(root.Visible,true)
	eq(icon.Visible,true)
	advance(.10)
	stable()
	local geometry=paths
	assert(geometry>0)
	advance(.25)
	eq(root.Visible,false)
	local width=plate.Size.X.Scale*52+plate.Size.X.Offset
	assert(width>52 and width<root.AbsoluteSize.X)
	advance(.40)
	settled(true)
	local move=beginDrag({X=38,Y=300})
	move({X=1000,Y=-100})
	local placed=icon.Position
	eq(placed.X.Scale*800+placed.X.Offset,770)
	eq(placed.Y.Scale*600+placed.Y.Offset,30)
	eq(placed.X.Scale*360+placed.X.Offset,330)
	icon.AbsolutePosition=Vector2.new(744,4)
	restore()
	settled(true)
	beginDrag({X=770,Y=30})({X=772,Y=33})
	eq(icon.Position,placed)
	restore()
	assert(frame)
	eq(root.Interactable,false)
	eq(icon.Visible,true)
	advance(.75)
	settled(false)

	-- Reversals and instant completion must leave the original window untouched.
	w:Minimize(true)
	advance(.35)
	local flight,position=frame,plate.Position
	w:Minimize(false)
	eq(frame,flight)
	eq(plate.Position.X.Scale,position.X.Scale)
	eq(plate.Position.Y.Scale,position.Y.Scale)
	advance(.4)
	settled(false)
	w:Minimize(true,true)
	settled(true)
	w:Minimize(false)
	advance(.2)
	w:Minimize(true)
	advance(.25)
	settled(true)
	eq(icon.Position,placed)
	w:Minimize(false,true)
	w:Minimize(true)
	local late=assert(frame)
	w:Minimize(false,true)
	settled(false)
	w:Minimize(true)
	local active=assert(frame)
	late(.75)
	eq(frame,active)
	eq(root.Visible,true)
	w:FinishFold()
	settled(true)
	w:Minimize(false)
	advance(.1)
	reduced=true
	advance(.05)
	settled(false)
	w:Minimize(true)
	settled(true)
	w:Minimize(false)
	settled(false)
	reduced=false
	w.editingHud=true
	w:Minimize(true)
	settled(false)
	w.editingHud=false
	gui.Enabled=false
	reveal.Visible=false
	w:Minimize(true)
	settled(true)
	w:Minimize(false)
	settled(false)
	eq(reveal.Visible,false)
	reveal.Visible=true
	gui.Enabled=true
	eq(paths,geometry)

	w:DragWindow({})
	local drag=beginDrag({X=5,Y=8})
	drag({X=25,Y=15})
	eq(reveal.Position.X.Offset,30)
	eq(reveal.Position.Y.Offset,12)
	drag({X=-500,Y=500})
	eq(reveal.Position.X.Offset,-80)
	eq(reveal.Position.Y.Offset,40)
	w:Minimize(true)
	assert(frame)
	gui.Destroying.fire()
	eq(frame,nil)
end
do
	local clicks,done,search,scroll={},nil,nil,{}
	function scroll:ClearAllChildren() clicks={} end
	local outline={}
	local w={W=800,H=440,box=function() return {} end,icon=function() end,
		rim=function() return outline end,
		animate=function(_,node,props) for key,value in props do node[key]=value end end,
		Scroll=function() return scroll end,Close=function(self) self.popup=nil end,
		Action=function(_,_,name,_,_,_,fn) if name=="Done" then done=fn end end,
		button=function(_,_,_,_,_,_,fn) table.insert(clicks,fn) end}
	function w:Overlay() self.popup={} return {Parent=self.popup} end
	function w:label(_,text,_,_,width,_,_,_,_,edit)
		if not edit then return {Text=text,TextSize=16,Size={X={Offset=width}}} end
		local function signal()
			local callbacks={}
			return {Connect=function(_,fn) table.insert(callbacks,fn) end,
				fire=function(...) for _,fn in ipairs(callbacks) do fn(...) end end}
		end
		search={Text=text,Focused=signal(),FocusLost=signal(),CaptureFocus=function(self) self.Focused.fire() end,
			GetPropertyChangedSignal=function(self) return {Connect=function(_,fn) self.changed=fn end} end}
		return search
	end
	mountPicker(w)
	local list,selected={},{}
	for i=1,25 do list[i]={name="Round "..i} end
	w:Choose(list,function(_,i) selected[i]=true return list end,"Rounds",true,false,nil,true)
	eq(outline.Transparency,0.47)
	search.FocusLost.fire(false)
	eq(outline.Transparency,0.88)
	search.Text="round 2"
	search.changed()
	scroll.CanvasPosition=98
	clicks[1]()
	clicks[2]()
	eq(selected[2],true)
	eq(selected[20],true)
	eq(scroll.CanvasPosition,98)
	eq(#clicks,7)
	assert(w.popup)
	done()
	eq(w.popup,nil)
	w:Choose({"Smooth Dice"},function() selected.dice=true end,"Dice",true)
	clicks[1]()
	eq(w.popup,nil)
	eq(selected.dice,true)
end
do
	local amulet={cogpools={}}
	local drags,toggles={},{}
	local labels={}
	local fail=false
	local w={setTextSize=function(_,label,size) label.TextSize=size end,scale={Scale=0.8},label=function(_,_,text) table.insert(labels,text) return {} end,box=function(_,parent) return {Parent=parent} end,
		Tooltip=function() end,Notify=function() end,RowHover=function() end,
		GripIcon=function(_,card,x,y,size) assert(card.Parent and x>=0 and y>=0 and x+size<=50 and y+size<=48) end,
		dragOn=function(_,_,fn) table.insert(drags,fn) end,
		Toggle=function(_,_,_,_,_,set) table.insert(toggles,set) end}
	local entries={}
	for _,name in ipairs({"Event Bee Pollen","Flame Pollen","Bee Gather Pollen"}) do
		table.insert(entries,{Desc="+10% "..name,Value={0.1,0.1}})
	end
	local api={env={config={amulet=amulet,rbc={preset="Red"}},save=function() if fail then error("write") end end,
		amulets=function() return {["Diamond Cog Amulet"]={{Select=1,Pool=entries}}} end},window=w}
	local scroll={ScrollingEnabled=true,Parent=true}
	E.cogStats(api,{FindFirstAncestorWhichIsA=function() return scroll end},0,720,"Diamond")
	eq(labels[2],"Flame Pollen")
	eq(labels[3],"Red · 1st pick")
	assert(table.find(labels,"Red · 2nd pick") and table.find(labels,"Red · 3rd pick"))
	eq(#drags,3)
	toggles[1](true)
	toggles[3](true)
	drags[3]({Y=100})({Y=5})
	w.afterDrag()
	local rules=amulet.cogpools.Diamond.P1
	eq(rules["+% Event Bee Pollen"][4],1)
	table.clear(labels)
	entries={{Desc="+15% Bee Attack",Value={0.15,0.15}},
		{Type="BeeAttack",Desc="+1 Bee Attack",RandomizedParams=true,Params={Color={"Blue","Red"}},Value={1,1}}}
	E.cogStats(api,{},0,288,"Diamond")
	eq(labels[2],"Bee Attack (%)")
	eq(labels[3],"Red · 1st pick")
	-- The grip is a graphic now, so each row contributes four labels.
	eq(labels[6],"Red Bee Attack")
	eq(labels[7],"Red · 2nd pick")
	eq(E.cogRank("Red","+ Bee Attack"),nil)
	eq(rules["+% Flame Pollen"][4],2)
	eq(rules["+% Bee Gather Pollen"][4],3)
	eq(scroll.ScrollingEnabled,true)
	eq(cogBetter("+15% Flame Pollen","+10% Event Bee Pollen",amulet.cogpools.Diamond,{{Select=1}},"Red",E.cogRank),true)
	fail=true
	drags[3]({Y=5})({Y=100})
	w.afterDrag()
	eq(amulet.cogpools.Diamond.P1["+% Event Bee Pollen"][4],1)
end

-- Exercise the actual watcher, dispatcher and combat loop without a live client.
local function combatScenario(round, mode, species)
	local monster = species or "Cogmower"
	local group = if monster=="Mechsquito" then "mech" elseif monster=="Mega Mechsquito" then "mega" else "cogs"
	local key = if group=="mega" then "megamech" else group
	local pollen = questTask("Collect Pollen",100,20,"Blue")
	local cog = questTask("Defeat Monsters",3,5,nil,species and "Spider Field",monster)
	local live = {Round=round,RoundState="Running",ActiveQuest={Tasks={pollen,cog}}}
	local data = {RoboChallenges={ActiveChallenge=live},["Collect Pollen"]=119,["Defeat Monsters"]=6}
	local before = rbc.TaskGroups(live,data,stat)
	eq(before.remaining,2)
	eq(before.pollen[1].remaining,1)
	eq(before[group][1].remaining,2)
	cfg = {rbc={enabled=true,preset="Blue"},beesmas={roboparty=false},toys={},convert={},combat={},autofarm={},face={}}
	rbc.frame={Visible=false}
	rbc.challenge={Visible=true,Position={X={Scale=0}}}
	local screen={FindFirstChild=childOf}
	screen.RewardsPopUp={Visible=false,Parent=screen}
	localPlayer={PlayerGui={ScreenGui=screen,FindFirstChild=childOf}}
	gameApi.Cache=function() return data end
	secureCall=function(fn,...) return fn(...) end
	rbc.taskTypes={["Collect Pollen"]={GetStat=stat},["Defeat Monsters"]={GetStat=stat}}
	rbc.ReadTaskGroups=readGroups
	local warnings,conversions,fields=0,0,0
	logger={log=function() end,warn=function() warnings+=1 end}
	if mode=="convert" then
		localPlayer.CoreStats={Pollen={Value=100}}
		table.insert(live.ActiveQuest.Tasks,questTask("Convert Pollen",100,0))
		data["Convert Pollen"]=0
		rbc.taskTypes["Convert Pollen"]={GetStat=stat}
		rbc.challenge.Position.X.Scale=1.25
		cfg.rbc.cogconvert=false
		convertHoney=function(force,expected)
			eq(force,true)
			eq(expected,round)
			conversions+=1
			data=table.clone(data)
			data["Convert Pollen"]=100
			data["Defeat Monsters"]=8
		end
	end
	pollen.Zone="Spider Field"
	tracked={cogs={},goldcogs={},cogsaws={},cogturrets={},mech={},megamech={},partycog={},partymech={},partycogturret={},partymegamech={}}
	local field={Name="Spider Field"}
	local body={Position={X=12,Y=0,Z=0},Parent=true}
	local part=species and "HumanoidRootPart" or "Body"
	local mob={Name=monster..(species and " (Lvl 12)" or ""),Parent=true,
		FindFirstChild=function(_,name) if name==part then return body end end}
	availableFields={[field.Name]=true}
	getFieldAt=function() return field end
	distanceTo=function() return 1 end
	connections={Get=function(self,k) return self[k] end,Add=function(self,k,c) self[k]=c end}
	local function connect(_,fn) return fn end
	workspace={ChildAdded={Connect=connect},ChildRemoved={Connect=connect},
		GetChildren=function() return if mode=="late" or mode=="mixed" then {} else {mob} end}
	function workspace:FindFirstChild(name) return self[name] end
	local listener="rbcmobs"
	if species then
		listener="rbcmonsters"
		cfg.rbc.trackmobs=mode=="active"
		cfg.autofarm.autosprinkler=mode=="active" -- no center detours while fighting
		workspace.Monsters={ChildAdded=workspace.ChildAdded,ChildRemoved=workspace.ChildRemoved,GetChildren=workspace.GetChildren}
		workspace.GetChildren=function() return {{Name="Party "..monster}} end
	end
	local steps,targets,tick=0,0,0
	setField=function(name,reason) eq(name,field.Name) eq(reason,"RBC") currentField=field end
	reportStatus=function() end
	goToField=function()
		if mode=="travel" then cfg.rbc.enabled=false end
	end
	farmStep=function(options)
		if not options.origin then
			fields+=1
			data["Collect Pollen"]=120
			return
		end
		eq(options.origin,body.Position)
		eq(options.mob,body)
		eq(options.range,22)
		steps+=1
		data["Defeat Monsters"]=8
	end
	local target=rbc.TaskTarget
	rbc.TaskTarget=function(...) targets+=1 return target(...) end
	task={wait=function() end}
	RunService={Heartbeat={Wait=function()
		tick+=1
		assert(tick<9,"stalled combat loop")
		if tick==1 then
			-- Replace the initial snapshot before dispatch, keeping the round number.
			data=table.clone(data)
			if mode~="mixed" then data["Collect Pollen"]=120 end
			if mode=="done" then data["Defeat Monsters"]=8 end
			if mode=="missing" then data["Defeat Monsters"]=nil end
			if mode=="invalid" then data["Defeat Monsters"]=0/0 end
		elseif tick==2 then
			if mode=="mixed" then connections[listener](mob) end
			if mode=="missing" or mode=="invalid" then data["Defeat Monsters"]=6 end
			if mode=="change" then live.Round+=1 end
			if mode=="disable" then cfg.rbc.enabled=false end
			if mode=="restart" then
				cfg.rbc.enabled=false
				cfg.beesmas={roboparty=true}
				watchRbcMobs(false)
				cfg.rbc.enabled=true
				watchRbcMobs(true)
			end
			if mode=="stale" then data["Defeat Monsters"]=8 end
			if mode=="menu" then rbc.frame.Visible=true end
		end
		if tick==3 and mode=="late" then connections[listener](mob) end
		if tick==6 then return false end
		return true
	end}}
	local ok,result=pcall(rbcStep)
	rbc.TaskTarget=target
	eq(targets,if mode=="mixed" then 1 else 0)
	eq(fields,targets)
	eq(conversions,if mode=="convert" then 1 else 0)
	eq(warnings,if mode=="late" then 1 else 0)
	if mode=="change" or mode=="disable" or mode=="restart" or mode=="travel" then
		eq(ok,false)
		eq(result,"return")
	else
		assert(ok,tostring(result))
		eq(result,true)
	end
	local fight=mode=="mixed" or mode=="active" or mode=="late" or mode=="missing" or mode=="invalid"
	eq(steps,if fight then 1 else 0)
	eq(tracked[key][mob],true)
	mob.Name="retired"
	connections[listener.."2"](mob)
	eq(tracked[key][mob],nil)
end
for _,round in ipairs({7,10,20}) do
	for _,mode in ipairs({"active","done","missing","invalid","stale","change","disable","restart","late","mixed","convert","travel","menu"}) do
		combatScenario(round,mode)
	end
	for _,species in ipairs({"Cogmower","Mechsquito","Mega Mechsquito"}) do
		for _,mode in ipairs({"active","mixed","stale","late"}) do combatScenario(round,mode,species) end
	end
end
-- Drive the actual round controller, zone binding, landing and goToField.
-- Re-enter the same round as if the controller yielded to another worker.
do
	local savedState,savedV,savedRoot,savedPosition,savedSize=state,Vector3,getRootPart,position,vector
	local oldSet,oldGo,oldStep,oldTracked=setField,goToField,farmStep,tracked
	local oldCache,oldInventory,oldSave,oldEvent=cache,inventory,saveConfig,gameApi.Event
	local oldFields,oldWorld,oldPlayer,oldConnections=availableFields,workspace,localPlayer,connections
	local oldCfg,oldLogger,oldGetField,oldDistance=cfg,logger,getFieldAt,distanceTo
	local oldUI,oldInfo,oldGet,oldTypes=rbc.frame,rbc.challenge,gameApi.Cache,rbc.taskTypes
	local oldRun,oldStatus,oldField=RunService,reportStatus,currentField
	local currentFieldName, flights, root, landingX
	local UserInputService={}
	local mt={__add=function(a,b) return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end}
	Vector3={new=function(x,y,z) return setmetatable({X=x,Y=y or 0,Z=z},mt) end}
	local function tweenTo(destination,_,_,approach)
		eq(approach,rbc.Landing)
		eq(destination.X,landingX)
		eq(destination.Y,9)
		root.Position=destination
		flights+=1
	end
	-- INSERT FIELD TRAVEL
	for _,round in ipairs({10,20,3}) do
		local gold=round==3
		for _,change in ipairs({"zone","part"}) do
			local name=gold and "Golden Cogmower" or "Cogmower"
			local kind=gold and "goldcogs" or "cogs"
			local objective=gold and questTask("Collect Pollen",100,0,"Blue")
				or questTask("Defeat Monsters",10,0,nil,nil,"Cogmower")
			local live={Round=round,RoundState="Running",ActiveQuest={Tasks={objective}}}
			local data={RoboChallenges={ActiveChallenge=live},[objective.Type]=0}
			local gumdrops,seconds=0,100
			-- Keep the zone case a pure mob objective on R10. For the Body
			-- replacement case the field must reach the live materials handler.
			if change=="part" then
				table.insert(live.ActiveQuest.Tasks,questTask("Collect Goo",20,0,nil,"Sunflower Field"))
				data["Collect Goo"]=0
				data.Eggs={Gumdrops=5}
			end
			inventory,cache,saveConfig={time={Gumdrops=os.clock()}},{Materials={}},function() end
			installInventoryUse()
			gameApi.Event=function(_,event,payload)
				eq(event,"PlayerActivesCommand")
				eq(payload.Name,"Gumdrops")
				eq(root.Position.X,100)
				gumdrops+=1
			end
			local field={Name="Sunflower Field",Size=Vector3.new(90,1,80),Position=Vector3.new(100,0,0)}
			local body={Parent=true,Position=Vector3.new(115,0,0)}
			local mob={Name=name,Parent=true,FindFirstChild=childOf,Body=body}
			local function connect(_,fn) return fn end
			workspace={ChildAdded={Connect=connect},ChildRemoved={Connect=connect},FindFirstChild=childOf,
				GetChildren=function() return {mob} end, FlowerZones={FindFirstChild=childOf,[field.Name]=field}}
			workspace.GetServerTimeNow=function() return seconds end
			connections={Get=childOf,Add=function(self,k,c) self[k]=c end,Cancel=function(self,k) self[k]=nil end}
			local screen={FindFirstChild=childOf}
			screen.RewardsPopUp={Visible=false,Parent=screen}
			localPlayer={PlayerGui={ScreenGui=screen,FindFirstChild=childOf}}
			cfg={rbc={enabled=true,preset="Blue",goldcogmowers=gold,goldwindows={Early=true},goomethod="Gumdrops"},
				vars={movement="Tween"},beesmas={},toys={},convert={},combat={},autofarm={},face={}}
			state={rbc=rbc,rbcEpoch=3,farmEpoch=2,checkFarmPass=function() end,takeFastShowers=savedState.takeFastShowers} -- no hive or Honeycomb yet
			rbc.ResetChallenge()
			rbc.frame,rbc.challenge={Visible=false},{Visible=true,Position={X={Scale=1.2}}}
			rbc.ReadTaskGroups=readGroups
			rbc.taskTypes={[objective.Type]={GetStat=stat},["Collect Goo"]={GetStat=stat}}
			gameApi.Cache=function() return data end
			tracked={cogs={},goldcogs={},cogsaws={},cogturrets={},mech={},megamech={},
				partycog={},partymech={},partycogturret={},partymegamech={}}
			availableFields={[field.Name]=true}
			root={Position=Vector3.new(-200,0,0)}
			getRootPart=function() return root end
			getFieldAt=function(p) return p.X>50 and field or nil end
			distanceTo=function(p) return math.abs(p.X-root.Position.X) end
			flights,landingX=0,100
			local logs,steps,tick=0,0,0
			logger={log=function(label,k,_,zone)
				if label=="RBC: Hunting" then
					eq(k,kind)
					eq(zone,field.Name)
					logs+=1
				end
			end,warn=error}
			reportStatus=function() end
			currentFieldName,currentField=field.Name,change=="zone" and {Name=field.Name} or field
			position,vector=field.Position,field.Size
			farmStep=function(options)
				eq(getFieldAt(root.Position),field)
				eq(options.mob,body)
				eq(tokenPriority.autofarm["11804999942"],gold or nil)
				steps+=1
			end
			RunService={Heartbeat={Wait=function()
				tick+=1
				if tick==2 and change=="part" then
					body.Parent=nil
					body={Parent=true,Position=body.Position}
					mob.Body=body
				end
				return tick<=2
			end}}
			for i=1,20 do
				tick=0
				seconds=100+(i-1)/4
				eq(rbcStep(),true)
				eq(tokenPriority.autofarm["11804999942"],nil)
			end
			assert(flights==1 and steps==20 and logs==1, name.." "..change..": flights="..flights.." steps="..steps.." logs="..logs)
			eq(gumdrops,change=="part" and 3 or 0)
			-- At a border a closer mob in a different field cannot steal a live
			-- target, or force travel while another quest mob is still here.
			local adjacent,rival
			if not gold and change=="zone" then
				adjacent={Name="Dandelion Field",Size=field.Size,Position=Vector3.new(190,0,0)}
				availableFields[adjacent.Name]=true
				workspace.FlowerZones[adjacent.Name]=adjacent
				local original=field
				getFieldAt=function(p) return p.X>=145 and adjacent or p.X>50 and original or nil end
				root.Position=Vector3.new(142,0,0)
				rival={Name=name,Parent=true,FindFirstChild=childOf,Body={Parent=true,Position=Vector3.new(147,0,0)}}
				tracked[kind][rival]=true
				tick=0
				eq(rbcStep(),true)
				eq(logs,1)
				eq(flights,1)
			end
			-- A different live model in the same field is a real target change.
			tracked[kind][mob]=nil
			mob=table.clone(mob)
			tracked[kind][mob]=true
			tick=0
			eq(rbcStep(),true)
			eq(logs,2)
			eq(flights,1)
			if adjacent then
				-- Once the field really is empty, the lock must allow travel.
				tracked[kind][mob]=nil
				field,body,landingX,tick=adjacent,rival.Body,adjacent.Position.X,0
				eq(rbcStep(),true)
				eq(logs,3)
				eq(flights,2)
			end
		end
	end
	state,Vector3,getRootPart,position,vector=savedState,savedV,savedRoot,savedPosition,savedSize
	setField,goToField,farmStep,tracked=oldSet,oldGo,oldStep,oldTracked
	cache,inventory,saveConfig,gameApi.Event=oldCache,oldInventory,oldSave,oldEvent
	availableFields,workspace,localPlayer,connections=oldFields,oldWorld,oldPlayer,oldConnections
	cfg,logger,getFieldAt,distanceTo=oldCfg,oldLogger,oldGetField,oldDistance
	rbc.frame,rbc.challenge,gameApi.Cache,rbc.taskTypes=oldUI,oldInfo,oldGet,oldTypes
	RunService,reportStatus,currentField=oldRun,oldStatus,oldField
	rbc.ResetChallenge()
end

do
	local tasks={pollen={{Pollen="Blue"},{Field="Rose Field"},{Field="Spider Field"}},goo={{Pollen="Blue"}}}
	local target=rbc.TaskTarget(tasks,"Blue")
	eq(target.Field,"Spider Field")
	local boosts={["Rose Field"]={Text={Text="x1"}}}
	local budget={}
	eq(rbc.AnyQuestBoost(tasks,target.Field,boosts,budget),true)
	eq(budget.savedField,"Rose Field")
	eq(rbc.TaskTarget(tasks,"Blue").Field,target.Field)
	table.remove(tasks.pollen,3)
	eq(rbc.TaskTarget(tasks,"Blue").Field,"Rose Field")
	eq(rbc.AnyQuestBoost(tasks,"Rose Field",boosts),false)
	eq(rbc.AnyQuestBoost(tasks,"Rose Field",boosts,budget),true)
	local rules={usedice=true,customdice=true,preset="Blue",dicerules={
		["Loaded Dice"]={true,1,7,{Red=true}},
		["Field Dice"]={true,2,E.parseRounds("2-4, 8"),{White=true}},
	}}
	eq(rbc.DiceChoice(rules,3,{Pollen="Blue"}),"Field Dice")
	eq(rbc.DiceChoice(rules,8,{Field="Rose Field"}),"Field Dice")
	eq(rbc.DiceChoice(rules,8,{Pollen="White"}),"Loaded Dice")
	eq(rbc.DiceChoice(rules,8,{Pollen="Blue"}),"Loaded Dice")
	eq(rbc.DiceChoice(rules,5,{Pollen="Blue"}),nil)
	eq(rbc.DiceChoice(rules,8,{Pollen="Red"}),"Field Dice")
	do
		local s={usedice=true,customdice=true,preset="Red",bestredfield="Mushroom Field",dicerules={
			["No Dice"]={true,1,25,{["Rose Field"]=true,White=true,Blue=true}},
			["Smooth Dice"]={true,2,1,{}},
			["Loaded Dice"]={true,1,25,{Red=true,Blue=true,Mixed=true},true},
		}}
		local function check(tasks,n,done)
			local groups=rbc.TaskGroups({ActiveQuest={Tasks=tasks}},{},function(entry) return done==entry and 10 or 0 end)
			local target=rbc.TaskTarget(groups,s.preset)
			local field=rbc.ResolveField(target,nil,s)
			return rbc.DiceChoice(s,n or 25,target,field,tasks)
		end
		local mushroom=questTask("Collect Pollen",10,0,nil,"Mushroom Field")
		local honey=questTask("Make Honey",10,0)
		local goo=questTask("Collect Goo",10,0)
		local a=questTask("Collect Pollen",10,0,nil,"Spider Field")
		local b=questTask("Collect Goo",10,0,nil,"Pumpkin Patch")
		eq(check({mushroom}),nil)
		eq(check({mushroom},24),"Smooth Dice")
		eq(check({honey}),nil)
		eq(check({goo}),nil)
		eq(check({honey,goo}),nil)
		s.bestredfield="Rose Field"
		eq(check({honey,goo}),"Smooth Dice")
		s.bestredfield="Mushroom Field"
		eq(check({goo,a,b}),"Loaded Dice")
		eq(check({goo,a,b},25,a),"Loaded Dice")
		eq(check({a,a}),"Smooth Dice")
		eq(check({a}),"Smooth Dice")
		s.dicerules["No Dice"][4].Honey=true
		eq(check({honey}),"Smooth Dice")
		eq(check({honey,goo}),nil)
		eq(check({honey,mushroom}),nil)
		s.dicerules["No Dice"][4]["No named field"]=true
		eq(check({goo}),"Smooth Dice")
		s.dicerules["Loaded Dice"][4]["Multiple fields"]=true
		eq(check({a,b}),"Smooth Dice")
	end
	local timer={true,35,3,{},false,false,true}
	local ctx={round=3,mobs={}}
	eq(rbc.MaterialDue("Stinger",timer,ctx,10,44),false)
	eq(rbc.MaterialDue("Stinger",timer,ctx,10,45),true)
	ctx.round=2
	eq(rbc.MaterialDue("Stinger",timer,ctx,nil,45),false)
	local function point(x,z) return {X=x,Z=z} end
	local saw={Start=point(0,0),End=point(40,0)}
	local entities={cogsaws={[saw]=true}}
	local function blocked(pos) return rbc.ShowerBlocked(pos,rbc.Hazards(entities),0,0.02) end
	eq(blocked(point(20,1)),true)
	eq(blocked(point(50,0)),false)
	local approaching={{point(0,0),20,0,2,vx=40,vz=0}}
	eq(rbc.ShowerBlocked(point(12,0),approaching,0.05,0.02),false)
	eq(rbc.ShowerBlocked(point(12,0),approaching,0.05,0.25),true)
	eq(blocked(point(30,10)),false)
	entities.cogturrets={[{FindFirstChild=function() return {Position=point(30,10)} end}]=true}
	eq(blocked(point(30,10)),true)
	do
		local body={Position=point(-14,0),AssemblyLinearVelocity=point(32,0)}
		local lanes=rbc.Hazards({cogs={[{FindFirstChild=function() return body end}]=true}})
		local center,size=point(0,0),point(60,40)
		eq(rbc.Clearance(center,lanes)<0,true)
		local original=Vector3
		Vector3={new=function(x,y,z) return point(x,z) end}
		function center:Lerp(p,t) return point(p.X*t,p.Z*t) end
		-- Ordinary mobs share the RBC sweep and escape planner, including airborne dashes.
		local mobRoot={Position={X=-24,Y=14,Z=0},AssemblyLinearVelocity={X=40,Y=18,Z=0}}
		local mob={Name="Mantis (Lvl 8)",Parent=true,HumanoidRootPart=mobRoot,Humanoid={Health=10}}
		function mob:FindFirstChild(name) return self[name] end
		local function scan() return rbc.Hazards({mobs={[mob]=true}}) end
		local jump=scan()
		eq(#jump,1)
		eq(rbc.Clearance(center,jump)<0,true)
		eq(rbc.SafePoint(center,center,size,jump,true)~=center,true)
		local path=rbc.FieldAvoid(nil,jump,0)
		eq(next(path)~=nil,true)
		eq(rbc.FieldAvoid(nil,{},0),nil)
		rbc.Motion[mobRoot]=nil -- independent grounded sample
		mobRoot.AssemblyLinearVelocity.Y=0
		eq(rbc.Clearance(center,scan())>0,true)
		mobRoot.AssemblyLinearVelocity={X=0,Y=0,Z=0}
		rbc.Motion[mobRoot]={x=-28,y=12,z=0,time=os.clock()-0.1,epoch=state.rbcEpoch,farm=state.farmEpoch}
		eq(rbc.Clearance(center,scan())<0,true)
		for _,species in ipairs({"Ladybug","Rhino Beetle","Spider","Mantis","Scorpion","Werewolf"}) do
			mob.Name=species
			eq(#scan(),1)
		end
		mob.Humanoid.Health=0
		eq(#scan(),0)
		mob.Humanoid.Health=10
		mob.Parent=nil
		eq(#scan(),0)
		mob.Parent=true
		mob.Name="King Beetle"
		eq(#scan(),0)
		mob.Name="Ladybug"
		mob.HumanoidRootPart=nil
		eq(#scan(),0)
		eq(rbc.SafePoint(center,center,size,{},false),center)
		local landing=rbc.SafePoint(center,center,size,lanes,false)
		local arrival=math.sqrt(landing.X^2+landing.Z^2)/400
		eq(rbc.Clearance(landing,lanes,arrival)>=8,true)
		eq(rbc.Refuge(landing,lanes,arrival),true)
		eq(math.abs(landing.X)<=30 and math.abs(landing.Z)<=20,true)
		local escape=rbc.SafePoint(center,center,size,lanes,true)
		eq(rbc.Clearance(escape,lanes)>0,true)
		local crowd={}
		for i=1,25 do table.insert(crowd,{point(i%5*5-10,math.floor((i-1)/5)*5-10),0,0,6}) end
		local edge=rbc.SafePoint(center,center,size,crowd,false)
		eq(rbc.Clearance(edge,crowd)>rbc.Clearance(center,crowd),true)
		Vector3=original
	end
	local savedCfg,savedTracked,savedField,player=cfg,tracked,getFieldAt,localPlayer
	cfg={detected={fastshowertween=true},autofarm={farmshowers=true}}
	local field={}
	getFieldAt=function() return field end
	local char={FindFirstChild=function(self,key) return self[key] end}
	localPlayer={Character=char}
	local root={Parent=char,Position=setmetatable(point(40,25),{__sub=function() return {Magnitude=3} end})}
	char.HumanoidRootPart,char.Humanoid=root,{Parent=char,Health=100}
	state.rbc=rbc
	local function first()
		local head=state.fastShowerQueue(root,field)[1]
		return head and head.star
	end
	local star={Position=point(20,1),Name=true,Start=1}
	local safe={Position=point(40,20),Name=true,Start=2}
	tracked={showers={[star]=true,[safe]=true},cogsaws=entities.cogsaws,
		cooling=function() return false end, showerClock={[star]=os.clock()-0.15,[safe]=os.clock()-0.1}}
	eq(first(),safe)
	tracked.showers[safe]=nil
	eq(first(),nil)
	tracked.cogsaws={}
	rbc.hazardFrame=nil
	eq(first(),star)
	tracked.showers[safe]=true
	tracked.showerClock={[safe]=os.clock()-0.21,[star]=os.clock()-0.1}
	eq(first(),safe)
	tracked.showerClock[safe]=os.clock()-2.1
	eq(first(),star)
	do
		local owned=false
		state.walkOwned=function() return owned end
		state.checkFarmPass=function() end
		state.beginMotion=function(character,human,part)
			assert(not owned and character==char and human==char.Humanoid and part==root)
			owned=true
			local cleanup
			return {scope={add=function(_,fn) cleanup=fn return true end},
				current=function() return owned end,close=function() cleanup() owned=false end}
		end
		local oldRun,oldFrame,oldChallenge,oldDist=RunService,rbc.frame,rbc.challenge,distanceTo
		cfg.rbc={enabled=true}
		rbc.frame={Visible=false}
		rbc.challenge={Visible=true,Position={X={Scale=0}}}
		local order={}
		local disk={Name="WarningDisk",Parent=true,Position=point(20,1)}
		tracked.showers[disk]=1
		tracked.showerClock[disk]=os.clock()-0.08
		eq(rbc.SameDrop(star,disk,tracked.showerClock),true)
		eq(rbc.SameDrop(safe,disk,tracked.showerClock),false)
		Enum={EasingStyle={Linear=true}}
		TweenInfo={new=function() end}
		CFrame={new=function(p) return p end}
		distanceTo=function() return 20 end
		TweenService={Create=function(_,_,_,goal)
			return {Play=function() table.insert(order,goal.CFrame) end,Cancel=function() end}
		end}
		tracked.showerClock[safe]=os.clock()-0.05
		RunService={Heartbeat={Wait=function()
			assert(#order<3)
			tracked.showers[#order==1 and disk or safe]=nil
			return true
		end}}
		eq(rbc.TakeShower(),true)
		eq(order[1],star.Position)
		eq(order[2],safe.Position)
		eq(#order,2)
		eq(owned,false)
		RunService,rbc.frame,rbc.challenge,distanceTo=oldRun,oldFrame,oldChallenge,oldDist
	end
	cfg.detected.fastshowertween=false
	tracked.showerClock[star]=os.clock()
	eq(rbc.TakeShower(),false)
	cfg,tracked,getFieldAt,localPlayer=savedCfg,savedTracked,savedField,player
	local function find(t,k) return t[k] end
	local bg={FindFirstChild=find,Icon={Image="rbxassetid://5101364168",ImageTransparency=0.75},Text={Text="18s"}}
	local grid={GetChildren=function() return {{FindFirstChild=find,BG=bg}} end}
	eq(rbc.ShowerProgress(grid),"cooldown")
	bg.Icon.ImageTransparency=0
	bg.Text.Text="30"
	eq(rbc.ShowerProgress(grid),30)
	bg.Text.Text="invalid"
	eq(rbc.ShowerProgress(grid),nil)
	local oldCfg,oldState,oldTask,oldRun,oldCache = cfg,state,task,RunService,gameApi.Cache
	local oldFields,oldStatus,oldSet,oldGo,oldFarm = availableFields,reportStatus,setField,goToField,farmStep
	local oldPrepare,oldEntry = rbc.CanPrepare,rbc.EntryStatus
	cfg={rbc={enabled=true,prepareshower=true,showerthreshold=30,showerround=4,preset="Blue",bestbluefield="Bamboo Field"},convert={}}
	state={passivesgrid=grid}
	gameApi.Cache=function() return {Round=3,FinishedRound=3,RoundState="Menu"} end
	rbc.EntryStatus=function() return "resume" end
	rbc.CanPrepare=function() return cfg.rbc.enabled end
	availableFields={["Bamboo Field"]=true}
	local waits,steps=0,0
	bg.Text.Text="18s"
	task={wait=function() waits+=1 bg.Text.Text="29" end}
	setField=function(name) eq(name,"Bamboo Field") end
	reportStatus,goToField=function() end,function() end
	RunService={Heartbeat={Wait=function() return true end}}
	farmStep=function(o) assert(o.showerPrep) steps+=1 bg.Text.Text="30" end
	rbc.PrepareShower("resume")
	eq(waits,1)
	eq(steps,1)
	rbc.PrepareShower("resume")
	eq(steps,1)
	local scorch={FindFirstChild=find,Icon={Image="rbxassetid://5101327864",ImageTransparency=0},Text={Text="24/30"}}
	grid.GetChildren=function() return {{FindFirstChild=find,BG=bg},{FindFirstChild=find,BG=scorch}} end
	local s=cfg.rbc
	s.preparescorch,s.scorchround,s.scorchthreshold=true,4,25
	eq(rbc.ChoosePassive(s,3,grid),nil)
	eq(rbc.ChoosePassive(s,4,grid),nil)
	scorch.Text.Text="2s"
	eq(rbc.PreparationReady(4),false)
	scorch.Text.Text="24"
	s.scorchfirst=true
	s.scorchround=5
	eq(rbc.PreparationReady(4),true)
	eq(rbc.PreparationReady(5),false)
	s.scorchround=4
	eq(rbc.ChoosePassive(s,4,grid),"scorch")
	eq(rbc.PrepToken("scorch","2499540966"),false)
	eq(rbc.PrepToken("shower","2499540966"),true)
	eq(rbc.PrepToken("scorch","1442863423"),true)
	scorch.Text.Text="2s"
	eq(rbc.ChoosePassive(s,4,grid),"cooldown")
	bg.Text.Text="12s"
	eq(rbc.ChoosePassive(s,4,grid),"cooldown")
	scorch.Text.Text="24"
	bg.Text.Text="15"
	farmStep=function(o)
		steps+=1
		eq(steps,2)
		eq(o.showerPrep,"scorch")
		scorch.Text.Text="25"
	end
	eq(rbc.PrepareShower("resume"),true)
	eq(steps,2)
	eq(rbc.PrepareShower("resume"),true)
	eq(steps,2)
	eq(bg.Text.Text,"15")
	eq(rbc.PreparationReady(4),true)
	bg.Text.Text="2s"
	eq(rbc.PreparationReady(4),false)
	bg.Text.Text="invalid"
	eq(rbc.ChoosePassive(s,4,grid),"unavailable")
	eq(rbc.PreparationReady(4),false)
	s.preparescorch=false
	do
		local original=rbc.NeedsPrecision
		local refresh,visits,collected=false,0,0
		bg.Text.Text="28"
		rbc.NeedsPrecision=function(round) eq(round,4) return refresh end
		goToField=function() visits+=1 end
		farmStep=function(o)
			eq(o.showerPrep,"shower")
			assert(not refresh and collected<2)
			collected+=1
			refresh=collected==1
			bg.Text.Text=tostring(28+collected)
		end
		rbc.PrepareShower("resume",function() refresh=false return true end)
		eq(visits,2)
		eq(collected,2)
		rbc.NeedsPrecision=original
	end
	bg.Text.Text="28"
	goToField=function() cfg.rbc.enabled=false end
	eq(rbc.PrepareShower("resume"),false)
	eq(steps,2)
	cfg,state,task,RunService,gameApi.Cache=oldCfg,oldState,oldTask,oldRun,oldCache
	availableFields,reportStatus,setField,goToField,farmStep=oldFields,oldStatus,oldSet,oldGo,oldFarm
	rbc.CanPrepare,rbc.EntryStatus=oldPrepare,oldEntry
	bg.Icon.Image="rbxassetid://2594637519"
	eq(rbc.ShowerProgress(grid),nil)
	for _,v in ipairs({"+1 Cog","×1.4 Attack","x2 Pollen"}) do assert(E.effectText(v):find("#72DFAF")) end
	for _,v in ipairs({"−1 Cog","-5% Speed","×0.8 Pollen","x0 Instant"}) do assert(E.effectText(v):find("#FF8896")) end
	eq(E.effectText("<tag>"),"&lt;tag&gt;")
end
do
	local session, settings = {}, {enabled=true,autorejoin=true,rejointimer=true,rejoinminutes=30,rejoinrounds={["Round 5"]=true}}
	local due=rbc.RejoinDue
	eq(due(session,settings,100,nil,5,true),nil)
	eq(due(session,settings,1899,nil,5,true),nil)
	eq(due(session,settings,1900,6,5,false),nil)
	eq(due(session,settings,1901,nil,6,true),"Timer")
	settings.rejointimer=false
	eq(due(session,settings,2000,nil,6,true),nil)
	eq(due(session,settings,2001,5,4,false),nil)
	eq(due(session,settings,2002,nil,5,false),nil)
	eq(due(session,settings,2003,nil,5,true),"Round 5")
	eq(due({},settings,2004,nil,5,true),nil)
	settings.autorejoin=false
	eq(due(session,settings,2005,nil,5,true),nil)
	eq(session.pending,nil)
	settings.autorejoin=true
	settings.enabled=false
	eq(due(session,settings,2006,nil,5,true),nil)
end
do
	local oldRunning, oldChallenge, oldFrame = rbc.RunningSnapshot, rbc.challenge, rbc.frame
	local oldEnabled = cfg.rbc.enabled
	local oldAutofarm, oldAutoquest = cfg.autofarm, cfg.autoquest
	cfg.autofarm = {enabled=true}
	cfg.autoquest = {enabled=true}
	-- Live Michael Swarm can run the challenge while RBChallengeInfo is still
	-- off-screen (Position.X.Scale=1.25). The cache, not the popup position,
	-- must select the active-round branch.
	rbc.RunningSnapshot=function() return {RoundState="Running",Round=2} end
	rbc.challenge={Visible=true,Position={X={Scale=1.25},Y={Scale=-0.75}}}
	rbc.frame={Visible=false}
	for _,autofarm in ipairs({true,false}) do
		for _,autoquest in ipairs({true,false}) do
			cfg.rbc.enabled=true
			cfg.autofarm.enabled=autofarm
			cfg.autoquest.enabled=autoquest
			eq(rbc.RoundActive(),true)
			eq(rbc.RoundActive(true),true)
			eq(rbc.CanPrepare(),false)
		end
	end
	rbc.frame.Visible=true
	eq(rbc.RoundActive(true),false)
	rbc.frame.Visible=false
	state.rewardOpen=true
	eq(rbc.RoundActive(true),false)
	state.rewardOpen=nil
	cfg.rbc.enabled=false
	eq(rbc.RoundActive(),true)
	eq(rbc.CanPrepare(),false)
	cfg.rbc.enabled=true
	-- No live round and hidden UI: preparation is allowed.
	rbc.RunningSnapshot=function() return nil end
	rbc.challenge={Visible=false,Position={X={Scale=1.25},Y={Scale=-0.75}}}
	eq(rbc.RoundActive(),false)
	eq(rbc.CanPrepare(),true)
	-- Older clients can still signal the active round through the UI.
	rbc.challenge={Visible=true,Position={X={Scale=0.5},Y={Scale=-0.75}}}
	eq(rbc.RoundActive(),true)
	eq(rbc.CanPrepare(),false)
	eq(rbc.RoundActive(true),false)
	rbc.challenge=nil
	eq(rbc.RoundActive(),false)
	rbc.RunningSnapshot,rbc.challenge,rbc.frame=oldRunning,oldChallenge,oldFrame
	cfg.rbc.enabled=oldEnabled
	cfg.autofarm=oldAutofarm
	cfg.autoquest=oldAutoquest
end
return count
