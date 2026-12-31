-- Fragments below come directly from release (see farming.py).
local PRECISE_METHOD_SPEED = "Recommended: Precise Speed Limit"
local PRECISE_METHOD_PACE = "Pace Precise Targets"
-- INSERT LOCAL SERVICES
local cpu = os.clock
local now, pending = 0, {}
local os = {time=function() return now end,clock=function() return now end}
local function run(co, ...)
	local ok, err = coroutine.resume(co, ...)
	assert(ok, tostring(err))
end
local task = {
	spawn=run, cancel=coroutine.close, wait=function() end,
	delay=function(_, co) table.insert(pending, co) end,
}
local function signal()
	local s = {live={}}
	function s:Connect(fn)
		self.live[fn] = true
		self.last = fn
		return {Disconnect=function() self.live[fn] = nil end}
	end
	function s:fire(...)
		for fn in pairs(table.clone(self.live)) do fn(...) end
	end
	return s
end
local function folder(name)
	local f = {Name=name, ChildAdded=signal(), ChildRemoved=signal(), list={}}
	function f:GetChildren() return table.clone(self.list) end
	function f:FindFirstChild(key) return self[key] end
	return f
end
local function point(x, field) return {X=x, Y=0, Z=0, field=field} end
local Vector3 = {new=point}
local workspace = folder("world")
local players = folder("Players")
local function getService(name) assert(name == "Players") return players end
local function getFieldAt(pos) return pos.field end
local availableFields = {}
workspace.FlowerZones = folder("zones")
for _, name in ipairs({"A","B","C","Coconut Field"}) do
	workspace.FlowerZones[name] = {Name=name, Size={X=50,Z=50}, Position=point(0)}
	availableFields[name] = true
end
local A, B, C = workspace.FlowerZones.A, workspace.FlowerZones.B, workspace.FlowerZones.C
local vectorCreate = vector.create
local currentField, currentFieldName, vector, position, setField
local state, tracked = {farmCore=farmCore}, {guiding={},combococonuts={},planters={},sprinklers={}}
local cfg = {autofarm={field1="A",fieldinterval=1}, misc={farmmultiplefields=true}, sprouts={enabled=true},
	planters={},autoquest={},beesmas={},toys={},boosters={},convert={},combat={}}
local buffs = {}
local threads, connections = {list={}}, {list={}}
local RunService = {Heartbeat={Wait=function() coroutine.yield() return 0.1 end}}
local localPlayer = {Name="me",UserId=7,CharacterRemoving=signal()}
localPlayer.FindFirstChild = workspace.FindFirstChild
local function coreStats(pollen)
	local stats = folder("CoreStats")
	stats.Pollen, stats.Capacity = {Value=pollen}, {Value=100}
	return stats
end
local function changeProfile()
-- INSERT PROFILE
end
-- INSERT FARM OWNERS
-- INSERT FARM FIELD
-- INSERT FARM PRECISION
-- INSERT FARM LINEUP
-- INSERT FARM WALK

do
	local grid = folder("Passives")
	grid.Parent = {}
	local function passive(id, value)
		local tile, bg = folder("Tile"), folder("BG")
		tile.Visible, bg.Visible, tile.BG = true,true,bg
		bg.Icon = {Image="rbxassetid://"..id,ImageTransparency=0,Visible=true}
		bg.Text = {Text=value,Visible=true}
		table.insert(grid.list,tile)
		return bg
	end
	local x = passive("2594637519","17")
	local s = passive("5101327864","24/30")
	local profile = {xflametokens=25}
	local function range(aura) return state.lineupRange(profile,grid,aura) end
	assert(not range())
	x.Text.Text = "18"
	assert(not range() and state.lineupRange({},grid)==40)
	s.Text.Text = "25/30"
	assert(range()==40)
	x.Text.Text = "x22"
	assert(range()==30)
	for _,value in ipairs({"25s","0:25","","25/40","30","0"}) do
		s.Text.Text = value
		assert(not range())
	end
	s.Text.Text,s.Icon.ImageTransparency = "25",0.7
	assert(not range())
	table.remove(grid.list)
	state.boostsgrid = {Parent={}}
	local aura = {Visible=true,IsA=function() return true end,IsDescendantOf=function(_,g) return g==state.boostsgrid end}
	assert(range(aura)==30 and not range())
	aura.Visible=false
	assert(not range(aura))
	profile = {xflametokens=0}
	assert(range()==30)
	x.Text.Text = "22s"
	assert(not range(aura))
	x.Text.Text,grid.Parent = "22",nil
	assert(not range())
	state.boostsgrid = nil
end
do
	local tracked = {precise2={},precisegroup={}}
	local threadCount, timers = 0, {}
	local threads = {Launch=function(_,i,seconds,fn)
		assert(seconds==2.5)
		timers[i] = fn
	end}
	local function add(effectData)
		-- INSERT EXPIRY
	end
	add({ID=7,FEID=1})
	add({ID=7,FEID=2,Mark=true})
	timers[1]()
	assert(tracked.precise2[7].Mark and tracked.precisegroup[7]==2)
	timers[2]()
	assert(not next(tracked.precise2) and not next(tracked.precisegroup))
end
do
	local controls, prompts = {}, 0
	local ui = {Notify=function() prompts += 1 end}
	local detectedFolder = {AddDropdown=function() end}
	function detectedFolder.AddSwitch(title, callback, section, key, options)
		assert(section=="detected" and options.Apply==false)
		local control = {title=title}
		function control.Set(on) control.on=on callback(on) end
		controls[key]=control
		return control
	end
	local function fastSwitch(title,key,tooltip)
	-- INSERT FAST SWITCHES
	local regular, combo = controls.fastcoconuttween, controls.fastcombococonuttween
	assert(regular.title=="Fast Coconut Tween" and combo.title=="Fast Combo Coconut Tween")
	regular.Set(true)
	combo.Set(true)
	assert(prompts==2 and not regular.on and not combo.on, "confirmation must be per switch")
	regular.Set(true)
	assert(regular.on and not combo.on)
	combo.Set(true)
	assert(regular.on and combo.on and prompts==2)
end
do
	local tracked = {tokens={},tokenlink={}}
	local threadCount, timers = 0, {}
	local threads = {Launch=function(_,i,seconds,fn) timers[i]=fn end}
	local events = {TokenSpawn = function(tokenData)
	-- INSERT TOKEN SPAWN
	}
	events.TokenSpawn({Icon="rbxassetid://1471849394",Rainbow=true,Dur=2})
	events.TokenSpawn({Icon="rbxassetid://1629547638",Dur=3})
	local rare,link = next(tracked.tokens),next(tracked.tokenlink)
	assert(rare.Rainbow and rare.ExpiresAt==now+2 and link.ExpiresAt==now+3)
	timers[1]()
	assert(not next(tracked.tokens) and tracked.tokenlink[link])
	timers[2]()
	assert(not next(tracked.tokenlink))
end
local launch = task.spawn
task.spawn = function() error("scheduler refused") end
assert(not pcall(threads.Add, threads, "rejected", function() end))
assert(not threads:Get("rejected"))
task.spawn = launch
threads:Add("sync", function() end)
assert(not threads:Get("sync"))
assert(not pcall(function() threads:Add("fail", function() error("boom") end) end))
assert(not threads:Get("fail"))
threads:Launch("delay", 1, function() end)
assert(threads:Get("delay"))
run(pending[1])
assert(not threads:Get("delay"))
threads:Add("same", function()
	threads:Add("same", function() coroutine.yield() end)
end)
assert(threads:Get("same"))
threads:CancelAll()
assert(not next(threads.list))
local a, b = signal(), signal()
connections:Add("key", a:Connect(function() end))
connections:Add("key", b:Connect(function() end))
assert(not next(a.live) and next(b.live))
connections:CancelAll()
assert(not next(b.live))

local bar = {Text={Text="x10"}, Percent={Size={Y={Scale=0.5}}}}
local af = cfg.autofarm
af.farmprecisemark, af.precisemin = true, 29
assert(state.canUsePreciseMark({}, af, bar))
assert(not state.canUsePreciseMark({rbc=true}, af, bar))
assert(not state.canUsePreciseMark({rbcPrep=true}, af, bar))
assert(not state.canUsePreciseMark({precisionPrep=true}, af, bar))
af.precisemin = 30
assert(not state.canUsePreciseMark({}, af, bar))
bar.Percent.Size.Y.Scale = 0.51
assert(state.canUsePreciseMark({}, af, bar))
bar.Percent.Size.Y.Scale = 1.01
assert(not state.canUsePreciseMark({}, af, bar))
bar.Percent.Size.Y.Scale = 0.3333333432674408
assert(not state.canUsePreciseMark({}, {farmprecisemark=true,precisemin=20}, bar))
bar.Percent.Size.Y.Scale = 0.34
assert(state.canUsePreciseMark({}, {farmprecisemark=true,precisemin=20}, bar))
bar.Percent.Size.Y.Scale = 1
assert(not state.canUsePreciseMark({}, {farmprecisemark=true,precisemin=60}, bar))
bar.Text.Text = "x9"
assert(not state.canUsePreciseMark({}, af, bar))

local crabReady, monsterSpawners = false, {}
local function mobCooldown() return crabReady end
local function findPlanter() return tracked.planters[1] end
local function v129(options)
	setField("C", "Quests")
	options.gooquest = cfg.autoquest.goo
end
local function pickBoostedField() setField("B","Boosters") end
local function distanceTo(pos) return pos.X end
-- INSERT FARM WORLD
workspace.Particles = folder("Particles")
local function put(root, item)
	item.Parent = root
	table.insert(root.list,item)
	root.ChildAdded:fire(item)
	return item
end
local function take(root,item)
	table.remove(root.list,table.find(root.list,item))
	item.Parent = nil
	root.ChildRemoved:fire(item)
end
do
	local V = vectorCreate
	local Vector3 = {new=V}
	local function typeof(v) return type(v)=="vector" and "Vector3" or type(v) end
	-- INSERT FARM PUFF FORECAST
	-- INSERT FARM ABILITY WINDOWS
	local savedCharacter = localPlayer.Character
	local abilityCharacter = folder("AbilityCharacter")
	localPlayer.Character = abilityCharacter
	cfg.autofarm.autoxflame = true
	cfg.autofarm.farmprecise, cfg.autofarm.farmprecisemark = true, true
	now = 0
	state.farmEpoch = state.farmEpoch or 0
	state.ability = state.ability or {xflameUntil=0}
	assert(not state.xflameActive())
	state.observeLocalFX("X-Flame",{Action="Use"})
	assert(state.xflameActive())
	now = 11.99
	assert(state.xflameActive())
	now = 12
	assert(not state.xflameActive())
	now = 13
	state.observeLocalFX("__Batch",{{"OtherEffect",{["X-Flame"]={Action="Use"}}}})
	assert(state.xflameActive())
	now = 14
	state.observeLocalFX("X-Flame",{Action="Remove"})
	assert(not state.xflameActive())
	now = 15
	state.observeLocalFX("X-Flame",{Action="Use"})
	assert(state.xflameActive())
	localPlayer.Character = folder("Replacement")
	assert(not state.xflameActive())
	localPlayer.Character = abilityCharacter
	state.observeLocalFX("X-Flame",{Action="Use"})
	changeProfile()
	assert(not state.xflameActive())
	localPlayer.Character = savedCharacter
	cfg.autofarm.autoxflame, cfg.autofarm.farmprecise, cfg.autofarm.farmprecisemark = false, false, false
	buffs.Precision = {Text={Text="x10"},Percent={Size={Y={Scale=1}}}}
	assert(not state.precisionNeedsMaintain())
	buffs.Precision.Percent.Size.Y.Scale = 0.3333333432674408
	assert(not state.precisionNeedsMaintain())
	buffs.Precision.Percent.Size.Y.Scale = 0.333333313
	assert(state.precisionNeedsMaintain())
	buffs.Precision.Text.Text = "x9"
	assert(state.precisionNeedsMaintain())
	buffs.Precision = nil
	assert(state.precisionNeedsMaintain())
	cfg.puffshrooms = {enabled=true,predict=true}
	now = 0
	workspace.Happenings = folder("Happenings")
	local root = folder("Puffshrooms")
	workspace.Happenings.Puffshrooms = root
	local function spawn(x)
		local model = folder("Puffshroom")
		function model:IsA(k) return k=="Model" end
		function model:GetPivot() return {Position=V(x,2,0)} end
		return put(root,model)
	end
	local source = spawn(0)
	local existing = spawn(3)
	local function predict(actual) return state.puffForecastChoose(V(0,0,0),actual) end
	assert(select(2,predict())==nil)
	state.observeLocalFX("PuffshroomSporeThrow",{Start=V(5,7,0),End=V(1,7,0)})
	assert(select(2,predict())==nil)
	state.observeLocalFX("__Batch",{
		{"PuffshroomSporeThrow",{Start=V(0,7,0),End=V(3,7,0)}},
		{"PuffshroomSporeThrow",{Start=V(0,7,0),End=V(100,7,0)}},
		{"PuffshroomSporeThrow",{Start=V(0,7,0),End=V(3,7,0)}},
		{},
	})
	take(root,source)
	local _,near,due,expires=predict()
	assert(near.X==3 and math.abs(due-(now+3^0.7/6+0.5))<1e-5 and math.abs(expires-due-1.25)<1e-5)
	take(root,existing)
	assert(select(2,predict()).X==3)
	local actual=spawn(3)
	assert(predict(actual)==actual)
	take(root,actual)
	local _,far,last=predict()
	assert(far.X==100)
	now=last+1.25
	assert(select(2,predict())==nil)
	local retry=spawn(0)
	state.observeLocalFX("PuffshroomSporeThrow",{Start=V(0,7,0),End=V(3,7,0)})
	take(root,retry)
	assert(select(2,predict()).X==3)
	changeProfile()
	assert(state.puffForecast==nil and select(2,predict())==nil)
	local nextSource=spawn(0)
	state.observeLocalFX("PuffshroomSporeThrow",{Start=V(0,7,0),End=V(3,7,0)})
	assert(select(2,predict()).X==3)
	tracked.world("puffs",false)
	assert(select(2,predict())==nil)
	state.closePuffForecast()
	cfg.puffshrooms = nil
	print("Farming: production precision/X-Flame window and puff forecast passed")
end
-- INSERT PARTICLE EVENTS
tracked.totems,tracked.stickbugtext={},{}
tracked.showers,tracked.showerClock,tracked.meteors = {},{},{}
do
	local source = workspace.Particles
	local totem = put(source,folder("StickBugTotem"))
	local bar = put(source,folder("PollenHealthBar"))
	local disk = folder("WarningDisk")
	disk.Size,disk.BrickColor = {X=5},{Name="Royal purple"}
	put(source,disk)
	tracked.world("particles")
	assert(tracked.totems[totem] and tracked.stickbugtext[bar])
	take(source,bar)
	assert(not tracked.stickbugtext[bar])
	assert(tracked.showerClock[disk] == now)
	disk.Size.X = 14
	take(source,disk)
	assert(not tracked.showers[disk] and not tracked.showerClock[disk])
	disk.Size.X = 5
	af.farmmeteorshowers = true
	local co = coroutine.create(function() put(source,disk) end)
	run(co)
	take(source,disk)
	run(co)
	assert(not tracked.meteors[disk] and not tracked.showers[disk])
	af.farmmeteorshowers = false
	put(source,disk)
	local original = tracked.particles("bubbles")
	assert(original == tracked.particles("bubbles"))
	workspace.Particles = folder("Particles")
	local combo=folder("WarningDisk")
	combo.Size,combo.GuiAttach={X=26},folder("GuiAttach")
	put(workspace.Particles,combo)
	tracked.world("particles")
	assert(not tracked.showers[disk] and not next(source.ChildAdded.live))
	assert(not tracked.totems[totem])
	assert(tracked.combococonuts[combo] and not tracked.comboScore(combo))
	combo.GuiAttach.Gui=folder("Gui")
	assert(not tracked.comboScore(combo))
	combo.GuiAttach.Gui.TextLabel={Text="x12"}
	assert(tracked.comboScore(combo)==12)
	take(workspace.Particles,combo)
	assert(not tracked.combococonuts[combo])
end
do
	local source = workspace.Particles
	local star = put(source,folder("Guiding Star"))
	star.Position, star.IsA = point(2,B), function() return true end
	local stars = tracked.particles("stars")
	assert(stars[star] and table.isfrozen(stars))
	local stale = source.ChildAdded.last
	for name, group in pairs({DustBunnyInstance="fuzzbombs",PetalPart="petals",Triangle="triangulate",Bubble="bubbles",AreaRing="marks",Crosshair="precise"}) do
		local item = put(source,folder(name))
		assert(tracked.particles(group)[item])
		take(source,item)
		assert(not tracked.particles(group)[item])
	end
	workspace.Particles = folder("Particles")
	assert(not next(tracked.particles("stars")) and not next(source.ChildAdded.live))
	stale(star)
	assert(not next(tracked.particles("stars")))
	workspace.Camera = folder("Camera")
	workspace.Camera.DupedTokens = folder("DupedTokens")
	local token = put(workspace.Camera.DupedTokens,folder("token"))
	assert(not next(tracked.dupeViews().tokens))
	token.FrontDecal = {Texture="icon123"}
	assert(tracked.dupeViews().tokens[token].time == now)
	token.FrontDecal.Texture = "rbxassetid://5877939956"
	assert(tracked.dupeViews().smiley[token] and not tracked.dupeViews().tokens[token])
	take(workspace.Camera.DupedTokens,token)
	assert(not next(tracked.dupeViews().smiley))
	workspace.PlayerFlames = folder("PlayerFlames")
	local fire = put(workspace.PlayerFlames,folder("fire"))
	assert(tracked.fireView()[fire] == now)
	take(workspace.PlayerFlames,fire)
	assert(not tracked.fireView()[fire])
	for _, key in ipairs({"clouds","balloons","blooms"}) do
		workspace.Clouds = folder("Clouds")
		workspace.Balloons = {FieldBalloons=folder("FieldBalloons"), FindFirstChild=workspace.FindFirstChild}
		workspace.Happenings = {PoppablePlants=folder("PoppablePlants"), FindFirstChild=workspace.FindFirstChild}
		local _, slot = tracked.world(key)
		local obj = put(slot.root,folder("test"))
		assert(tracked.world(key)[obj])
		tracked.world(key,false)
		assert(not next(slot.root.ChildRemoved.live))
		assert(tracked.world(key)[obj])
		tracked.world(key,false)
	end
end
local farmState = {}
-- INSERT FARM OVERRIDES
for _, case in ipairs({{"None","None","AAAAAA"},{"B","None","ABABAB"},
	{"None","C","ACACAC"},{"B","C","ABCABC"}}) do
	af.field2, af.field3 = case[1], case[2]
	changeProfile()
	for i=1,6 do
		now = (i-1)*60
		state.chooseFarmField()
		assert(currentFieldName == case[3]:sub(i,i))
	end
end
now = 301
changeProfile()
state.chooseFarmField()
assert(currentFieldName == "A")
af.field1, af.field2, af.field3 = "None", nil, "None"
assert(not pcall(state.chooseFarmField))
af.field1 = "A"
cfg.misc.follow = "P"
players.P = folder("P")
players.P.Character = folder("model")
players.P.Character.Parent = workspace
players.P.Character.HumanoidRootPart = {Position=point(3,B)}
state.chooseFarmField()
assert(currentField == B and state.fieldReason == "Follow")
cfg.misc.sprinkleronly,af.autosprinkler=true,true
assert(state.chooseFarmField().sprinklerVisit=="B" and state.validSprinklerVisit("B"))
players.P.Character.HumanoidRootPart.Position = point(2,A)
assert(not state.validSprinklerVisit("B"))
players.P.Character.HumanoidRootPart.Position = point(3,B)
farmState.field = "B"
assert(state.chooseFarmField().skipSprinklers and currentField==A)
farmState.field = nil
assert(state.chooseFarmField().sprinklerVisit=="B")
af.autosprinkler=false
assert(not state.chooseFarmField().sprinklerVisit and currentField==A)
cfg.misc.sprinkleronly=false
cfg.misc.followfieldblacklist = {B=true}
state.chooseFarmField()
assert(currentField == A)
cfg.misc.followfieldblacklist = nil
players.P.Character.HumanoidRootPart = nil
state.chooseFarmField()
assert(currentField == A)
players.P = nil
cfg.misc.follow = "Other"
state.chooseFarmField()
assert(currentField == A and state.fieldReason == "Follow unavailable")
cfg.autoquest.enabled = true
state.chooseFarmField()
assert(currentField == C)
cfg.misc.follow, cfg.autoquest.enabled = "None", false
af.farmbadges = true
state.badge = {field="B", time=now}
state.chooseFarmField()
assert(currentField == B and state.fieldReason == "Badges")
tracked.planters = {{field="C",percent={Value=0.2}}}
cfg.planters = {enabled=true,method="Nectar",nectar={farmfield=true}}
state.chooseFarmField()
assert(currentField == C and state.fieldReason == "Planters")
af.farmbadges = false
cfg.autoquest.enabled, cfg.beesmas.gummybeacon, tracked.gummybeacon = true, true, "B"
af.autoguidingstar, tracked.guiding.A = true, 1
state.chooseFarmField()
assert(currentField == A and state.fieldReason == "Guiding Star")
do
	local owner=7
	function C:GetAttribute(key)
		if key=="GuidingStarActive" then return true end
		if key=="GuidingStarOwnerUserId" then return owner end
	end
	state.hasGuidingStar=true
	state.chooseFarmField()
	assert(currentField==C and state.fieldReason=="Guiding Star")
	owner=8
	state.chooseFarmField()
	assert(currentField==A)
	af.guidingOwnOnly=true
	state.chooseFarmField()
	assert(currentField==B and state.fieldReason~="Guiding Star")
	owner=7
	af.guidingfieldblacklist={C=true}
	state.chooseFarmField()
	assert(currentField==B)
	C.GetAttribute=nil
	state.hasGuidingStar=false
	state.chooseFarmField()
	assert(currentField==A)
	af.guidingOwnOnly=false
end
af.guidingfieldblacklist = {A=true}
state.chooseFarmField()
assert(currentField == B and tracked.guiding.A == 1)
af.guidingfieldblacklist = nil
cfg.toys.farmwinds = true
state.chooseFarmField()
assert(state.fieldReason == "Boosters")
af.farmcombococonuts, af.combofield = true, true
do
	local incomplete=folder("WarningDisk")
	incomplete.GuiAttach=folder("GuiAttach")
	tracked.combococonuts[incomplete]=true
	assert(not state.chooseFarmField().combo)
	tracked.combococonuts[incomplete]=nil
end
state.combofield = "C"
tracked.combococonuts[{Name=true,Points=1,End=now+2.4}] = true
assert(state.chooseFarmField().combo and currentField == C and state.fieldReason == "CocoCombo")
state.passOwner, state.passEpoch = coroutine.running(), state.farmEpoch
changeProfile()
assert(not pcall(setField,"B","stale") and currentField == C)
state.passOwner = nil
print("Farming: field precedence, rotation, profile, precision and registration passed")

-- INSERT SPROUT ADAPTER
local toggle = -- INSERT TOGGLE
local function enable(value)
	cfg.sprouts.enabled = value
	toggle(value)
end
enable(true)
assert(not tracked.sproutSession())
local root = folder("Sprouts")
workspace.Sprouts = root
local colors = {"Sage green","Light grey metallic","Medium blue","Alder","Deep orange","Toothpaste","Lime green"}
local labels = {"Basic","Rare","Moon","Gummy","Epic","Legendary","Supreme"}
local function sprout(i, field)
	return {Name="Sprout",Parent=root,BrickColor={Name=colors[i]},Position=point(i,field)}
end
local x, y = sprout(1,B), sprout(2,C)
root.list = {x,y,{Name="noise"}}
workspace.ChildAdded:fire(root)
local first = tracked.sproutSession()
enable(true)
assert(first == tracked.sproutSession() and first.snapshot().count == 2)
do
	local s=cfg.sprouts
	s.plant,s.plantonly,s.amount,s.left=true,true,2,2
	enable(false)
	assert(first == tracked.sproutSession() and tracked.canPlant(12) and not tracked.chooseSprout())
	s.plantday=true
	assert(not tracked.canPlant(5) and tracked.canPlant(6) and not tracked.canPlant(19))
	s.plantnight=true
	assert(not tracked.canPlant(12) and not tracked.canPlant(20))
	s.plantday=false
	assert(tracked.canPlant(19))
	x.Position.field=A
	assert(not tracked.canPlant(19))
	x.Position.field=B
	s.left=0
	assert(not tracked.canPlant(19))
	enable(true)
	assert(not tracked.chooseSprout())
	s.plant,s.plantonly,s.plantnight=false,false,false
end
for i=1,#colors do
	for j=1,#colors do
		x.BrickColor.Name, y.BrickColor.Name = colors[i], colors[j]
		local target, name = tracked.chooseSprout()
		assert(name == labels[math.max(i,j)] and target == (i >= j and x or y))
		if i == j then assert(tracked.chooseSprout(y) == y) end
	end
end
do
	local old=cfg.serverhop
	x.BrickColor.Name=colors[2]
	cfg.sprouts.sproutRanks={Rare=1,Supreme=2}
	for _,hopping in {false,true} do
		cfg.sprouts.enabled=not hopping
		cfg.serverhop={enabled=hopping,sprout={enabled=hopping}}
		local winner,rarity=tracked.chooseSprout(y)
		assert(winner==x and rarity=="Rare")
		cfg.sprouts.rarity3={Rare=true}
		assert(tracked.chooseSprout()==y)
		cfg.sprouts.rarity3=nil
	end
	cfg.serverhop=old
	cfg.sprouts.enabled=true
	cfg.sprouts.sproutRanks={}
	assert(tracked.chooseSprout()==y)
	x.BrickColor.Name=colors[7]
end
cfg.sprouts.rarity3 = {Supreme=true}
assert(not tracked.chooseSprout() and first.snapshot().count == 2)
x.Position.field = A
assert(not tracked.chooseSprout(), "rarity exclusions also apply to the home field")
x.Position.field, cfg.sprouts.rarity3 = B, nil
cfg.sprouts.fieldsblacklist = {B=true}
assert(tracked.chooseSprout() == y)
cfg.sprouts.fieldsblacklist = nil
assert(tracked.chooseSprout() == x)
x.Position.field = workspace.FlowerZones["Coconut Field"]
assert(tracked.chooseSprout() == y)
x.Position.field = B
local old = root.ChildAdded.last
enable(false)
assert(not next(root.ChildAdded.live) and not next(workspace.ChildRemoved.live))
root.list = {x}
enable(true)
old(y)
assert(not tracked.sproutMembers()[y] and first.snapshot().stale == 1)
local original = tracked.sproutMembers()
root.ChildAdded:fire(x)
assert(original == tracked.sproutMembers())
assert(tracked.sproutSession().snapshot().count == 1)
tracked.skipSprout(x)
assert(not tracked.chooseSprout() and tracked.sproutMembers()[x])
x.Parent = nil
root.ChildRemoved:fire(x)
assert(not next(tracked.sproutMembers()) and original[x])
x.Parent = root
root.ChildAdded:fire(x)
assert(tracked.chooseSprout() == x)

local reporting, logger = {stats={["Total Sprouts"]=0}}, {log=function() end}
local findSprout = tracked.chooseSprout
local calls = 0
local function farmStep() calls += 1 end
local function goToField() end
local function reportStatus() end
-- INSERT LOOP
local function interrupt(action)
	local co = coroutine.create(farmSprouts)
	run(co)
	assert(coroutine.status(co) == "suspended")
	action()
	local ok, why = coroutine.resume(co)
	assert(not ok and why == "return" and calls == 0, tostring(why))
end
interrupt(changeProfile)
interrupt(function() cfg.sprouts.fieldsblacklist = {B=true} end)
cfg.sprouts.fieldsblacklist = nil
interrupt(function() enable(false) enable(true) end)
workspace.Sprouts = nil
workspace.ChildRemoved:fire(root)
assert(not tracked.sproutSession() and not next(root.ChildRemoved.live))
assert(tracked.closeSprouts() and not next(workspace.ChildAdded.live))
print("Farming: 49 rarity pairs, filters, stale sources and real Sprouts interruption passed")

local character = folder("Character")
localPlayer.Character = character
local human = {Parent=character, Health=100, WalkSpeed=16, Died=signal(), MoveToFinished=signal()}
function human:MoveTo(target) self.target = target end
local body = {Parent=character,Position=point(0,A)}
character.Humanoid, character.HumanoidRootPart = human, body
local function start(x, radius)
	body.Position = point(0,A)
	local co = coroutine.create(function() walkTo(point(x), 2, radius) end)
	run(co)
	assert(coroutine.status(co) == "suspended")
	return co
end
local function aborted(co)
	local ok, why = coroutine.resume(co)
	assert(not ok and why == "return")
end
local function clean()
	assert(not next(human.Died.live) and not next(human.MoveToFinished.live) and not next(localPlayer.CharacterRemoving.live))
end
local oldWalk = start(20,0)
local stale = human.MoveToFinished.last
local nextWalk = start(40,0)
stale(true)
human.MoveToFinished:fire(true)
aborted(oldWalk)
run(nextWalk)
assert(coroutine.status(nextWalk) == "suspended" and human.target.X == 40)
body.Position = point(40,A)
human.MoveToFinished:fire(true)
run(nextWalk)
assert(coroutine.status(nextWalk) == "dead")
clean()
local exact = start(20,0)
body.Position = point(20,A)
human.MoveToFinished:fire(true)
body.Position = point(14,A)
run(exact)
assert(coroutine.status(exact) == "suspended")
state.cancelWalk()
aborted(exact)
clean()
local timeout = start(10)
now += 2
aborted(timeout)
clean()
for _, cancel in ipairs({state.cancelWalk, changeProfile, function() human.Died:fire() end,
	function() localPlayer.CharacterRemoving:fire(character) end}) do
	local co = start(18)
	cancel()
	clean()
	aborted(co)
end
threads:Add("walk", function() walkTo(point(30),true) end)
threads:Cancel("walk")
clean()
local partial = start(10,5)
body.Position = point(6,A)
run(partial)
assert(coroutine.status(partial) == "dead")
clean()
print("Farming: timeout, death, despawn, owner replacement and late movement passed")

workspace.Gadgets = folder("Gadgets")
local placed = 0
local gameApi = {Event=function() placed += 1 end}
local function getRootPart() return body end
local function disableJumpRequests() end
-- INSERT FARM SPRINKLERS
currentField = A
local device = folder("Basic")
device.Parent, device.Base = workspace.Gadgets, {Position=point(6,A)}
tracked.sprinklers[device] = true
farmState:Place({point(6,A)}, "Basic")
assert(placed == 1)
device.Owner = {Value="someone else",IsA=function() return true end}
farmState:Place({point(6,A)}, "Basic")
assert(placed == 1, "pending sprinkler must not be sent twice")
pending[#pending]() -- placement timed out without our device
farmState:Place({point(6,A)}, "Basic")
assert(placed == 2)
device.Owner.Value = localPlayer.UserId
farmState:Place({point(6,A), point(7,A)}, "Basic")
assert(placed == 3)
local wait = task.wait
task.wait = state.cancelWalk
device.Owner = nil
assert(not pcall(farmState.Place, farmState, {point(6,A)}, "Basic"))
assert(placed == 3)
task.wait = function(duration) if duration == 0.8 then state.cancelWalk() end end
assert(not pcall(farmState.Place,farmState,{point(6,A),point(7,A)},"Basic"))
assert(placed == 4)
task.wait = function() localPlayer.Character = folder("replacement") end
assert(not pcall(farmState.Place,farmState,{point(6,A)},"Basic"))
localPlayer.Character = character
assert(placed == 4)
task.wait = wait
print("Farming: occupied slots, identity and partial sprinkler layout passed")

do
	local rbc, oldSettings, blocked = state.rbc, cfg.rbc, state.segmentBlocked
	local unsafe, round = false, 4
	cfg.rbc = {enabled=true}
	state.rbc = {RunningSnapshot=function(n) return n == round end, RoundActive=function() return true end,
		RoundOptions=function() return {} end,
		FieldAvoid=function() end, FieldLanes=function() end, Escape=function() return false end}
	state.segmentBlocked = function() return unsafe end
	local function place() return farmState:Place({point(6,currentField)}, "Saturator", nil, round) end
	local function gadget(owner)
		local model = folder("Saturator")
		model.Parent, model.Base = workspace.Gadgets, {Position=point(6,A)}
		function model:GetAttribute(key) return key == "Owner" and owner or nil end
		return model
	end
	-- Initial cache miss, attribute ownership, removal, and a delayed anonymous replica.
	local own = gadget(tostring(localPlayer.UserId))
	workspace.Gadgets.list = {own}
	assert(place() and placed == 4 and farmState:sprinklerBusy(now,round) == "A")
	farmState.field = "A"
	farmState:sprinklerRemoved(gadget(99))
	assert(farmState.field == "A")
	own.Parent = nil
	farmState:sprinklerRemoved(own)
	assert(not farmState.field)
	local stranger, old = gadget(99), gadget()
	workspace.Gadgets.list = {stranger,old}
	unsafe = true
	assert(not place() and placed == 4)
	unsafe = false
	assert(not place() and placed == 5 and farmState:sprinklerBusy(now,round) == "A")
	local finish = pending[#pending]
	for _=1,20 do assert(not place() and placed == 5) end
	now += 3
	assert(not place() and placed == 5, "replication can take longer than two seconds")
	local fresh = gadget()
	workspace.Gadgets.list = {stranger,old,fresh}
	finish()
	assert(farmState.field == "A" and farmState.sprinklerLayout.slots[1].device == fresh)
	now += 31
	assert(place() and placed == 5)
	farmState:sprinklerRemoved(fresh)
	fresh.Parent = nil
	assert(not place() and placed == 6)
	local late = pending[#pending]
	workspace.Gadgets.list = {gadget(99)}
	late()
	assert(not farmState.field, "a newly replicated foreign device is not our receipt")
	now += 5
	-- A late anonymous response after a field change must still match its original slot.
	local other = gadget(localPlayer.Name)
	other.Base.Position = point(6,B)
	workspace.Gadgets.list = {other}
	currentField, body.Position = B, point(6,B)
	assert(place() and placed == 6)
	currentField, body.Position = A, point(6,A)
	local receipt = gadget()
	workspace.Gadgets.list = {other,receipt}
	assert(place() and placed == 6)
	farmState:sprinklerRemoved(receipt)
	receipt.Parent = nil
	assert(not place() and placed == 7)
	pending[#pending]()
	now += 6
	assert(not place() and placed == 8)
	pending[#pending]()
	now += 31
	assert(farmState:sprinklerBusy(now,round) == "A" and not place() and placed == 8)
	round += 1
	assert(not farmState:sprinklerBusy(now,round) and not place() and placed == 9)
	state.rbc, cfg.rbc, state.segmentBlocked = rbc, oldSettings, blocked
	farmState.field, farmState.sprinklerLayout = nil, nil
	print("Farming: RBC sprinkler replication, cooldown, ownership, removal and unsafe approach passed")
end

do
	local logger = {log=function() end}
	table.clear(buffs)
	local function getFieldAt(pos) return type(pos)=="table" and (pos.field or A) or A end
	local steps, loot = 0, 0
	local function farmStep() steps += 1 end
	local function farmFor(options) options.checkPuff() loot += 1 end
	local function reportStatus() end
	local walkTo = function() end
	-- INSERT PUFF DECISION
	-- INSERT PUFF RUN
	local root = folder("Puffshrooms")
	workspace.Happenings.Puffshrooms = root
	local opts = {enabled=true, min=1,max=20,mintime=30,rarity="Common"}
	cfg.puffshrooms, cfg.face = opts, {}
	local x = put(root,folder("x"))
	assert(not findPuffshroom() and tracked.world("puffs")[x])
	local function fill(item, field, title)
		local gui = folder("Gui")
		local top = folder("Puffball Top")
		item["Puffball Top"] = top
		item["Puffball Stem"] = {Position=point(6,field)}
		top.Attachment = folder("Attachment")
		top.Attachment.Gui = gui
		gui.NameRow = folder("NameRow")
		gui.NameRow.TextLabel = {Text=title}
		local row = folder("BarRow")
		row.Bar = folder("Bar")
		row.Bar.NumberLabel = {Text="0:30"}
		gui.list = {row}
		return row.Bar.NumberLabel, gui.NameRow.TextLabel
	end
	local stump={Name="Stump Field"}
	availableFields[stump.Name]=true
	fill(x,stump,"Lvl 3 Puffshroom")
	assert(not findPuffshroom())
	crabReady=true
	assert(findPuffshroom()==x)
	crabReady=false
	availableFields[stump.Name]=nil
	local timer, title = fill(x,A,"Lvl 3 Puffshroom")
	assert(findPuffshroom() == x)
	timer.Text = "29s"
	assert(not findPuffshroom() and findPuffshroom(nil,x) == x)
	timer.Text = "1:03"
	local y = put(root,folder("y"))
	fill(y,B,"Lvl 7 Puffshroom")
	assert(findPuffshroom() == x)
	opts.highlvlpriority = true
	assert(findPuffshroom() == y)
	opts.priorityfields = {A=true}
	assert(findPuffshroom() == x)
	take(root,x)
	put(root,x)
	assert(findPuffshroom() == x)
	opts.priorityfields = {B=true}
	assert(findPuffshroom() == y)
	opts.priorityfields = {A=true}
	local ranks = {"Common","Rare","Epic","Legendary","Mythic"}
	for i, r in ipairs(ranks) do
		title.Text = "Lvl 3 "..r.." Puffshroom"
		for j, threshold in ipairs(ranks) do
			opts.rarity = threshold
			assert((findPuffshroom() == x) == (i >= j))
		end
	end
	opts.blacklistedfields = {A=true}
	assert(not findPuffshroom() and tracked.world("puffs")[x])
	opts.blacklistedfields = nil
	opts.enabled, cfg.autoquest.enabled, cfg.autoquest.puffshrooms = false,true,true
	assert(not findPuffshroom() and findPuffshroom("A") == x)
	opts.enabled, af.autosprinkler = true,false
	body.Position = point(6,A)
	local function stopDuringWait(fn)
		local co = coroutine.create(farmPuffshroom)
		run(co)
		assert(coroutine.status(co) == "suspended")
		fn()
		aborted(co)
		assert(steps == 0)
	end
	stopDuringWait(changeProfile)
	stopDuringWait(function() af.enabled = false end)
	af.enabled = true
	stopDuringWait(function() opts.enabled = false end)
	opts.enabled = true
	stopDuringWait(function() opts.max=2 end)
	opts.max=20
	stopDuringWait(function() take(root,x) end)
	assert(loot == 1)
	-- The next model can arrive after the loot pass and before its labels.
	-- No forecast is needed to keep the scheduler off the base field.
	assert(state.hasPuffChain() and not state.hasPuffChain("A"))
	local waiting=coroutine.create(farmPuffshroom)
	aborted(waiting)
	local nextPuff = put(root,folder("delayed"))
	aborted(coroutine.create(farmPuffshroom))
	fill(nextPuff,A,"Lvl 4 Mythic Puffshroom")
	assert(findPuffshroom()==nextPuff)
	stopDuringWait(function() take(root,nextPuff) end)
	assert(loot==2 and state.hasPuffChain())
	now+=7
	assert(not state.hasPuffChain())
	local idle=coroutine.create(farmPuffshroom)
	run(idle)
	assert(coroutine.status(idle)=="dead","expired Puff chain blocked normal farming")
	put(root,x)
	stopDuringWait(function() workspace.Happenings.Puffshrooms = folder("replacement") end)
	assert(not next(root.ChildAdded.live) and loot == 2 and not state.hasPuffChain())
	print("Puffshrooms: retained chain across a missing model and late labels, expiry, replacement passed")
	do
		state.closePuffForecast()
		local predictionRoot = folder("Puffshrooms")
		workspace.Happenings.Puffshrooms = predictionRoot
		tracked.world("puffs")
		local source = folder("Puffshroom")
		function source:IsA(k) return k=="Model" end
		function source:GetPivot() return {Position=vectorCreate(0,2,0)} end
		put(predictionRoot,source)
		opts.predict = true
		state.farmEpoch = state.farmEpoch or 0
		state.blockedFarmEvent = function() return false end
		-- The server can remove the model before the launch reaches the client.
		take(predictionRoot,source)
		state.sporeField=function(p) return p.X<2 and B or A end
		opts.blacklistedfields={B=true}
		state.observeLocalFX("__Batch",{
			{"PuffshroomSporeThrow",{Start=vectorCreate(0,7,0),End=vectorCreate(1,7,0)}},
			{"PuffshroomSporeThrow",{Start=vectorCreate(0,7,0),End=vectorCreate(3,7,0)}}})
		assert(pendingSpore().X==3)
		opts.blacklistedfields=nil
		opts.priorityfields={A=true}
		assert(pendingSpore().X==3)
		opts.priorityfields=nil
		opts.blacklistedfields={B=true}
		local co = coroutine.create(farmPuffshroom)
		run(co)
		assert(coroutine.status(co)=="suspended")
		now += 30
		run(co)
		assert(coroutine.status(co)=="dead")
		state.closePuffForecast()
		state.sporeField=nil
		opts.blacklistedfields=nil
		opts.predict = false
	end
do
	local tokenPriority = {autofarm={},sprout={},duped={}}
	local buffNames = {}
	table.clear(buffs)
	state.tokenInfo={["123"]={name="Focus"},["234"]={name="Treat",category="resource"},
		["1629547638"]={name="Link",duped=true},["1629649299"]={name="Focus",duped=true}}
	local abilities = -- INSERT PRIORITY
	local loot = -- INSERT LOOT PRIORITY
	local function priority(n) abilities(n) loot(n) end
	local reads = 0
	local geometry
	local function getFieldAt(pos)
		reads += 1
		if geometry then
			for i,field in ipairs(geometry) do
				if pos.Z >= (i-1)*10 and pos.Z < i*10 then return field end
			end
			return nil
		end
		return pos.field
	end
	local function isPathClear() return false end
	tracked.tokens,tracked.tokenlink,tracked.tokenCollected = {},{},{}
	local touchedMarks = {}
	-- INSERT PRECISE HOLD
	do
		local item = folder("Crosshair")
		item.Position = point(2,A)
		put(workspace.Particles,item)
		af.precisemarkstand = true
		holdPrecise(item,{rbc=true})
		local co = coroutine.create(holdPrecise)
		run(co,item,{})
		changeProfile()
		aborted(co)
		co = coroutine.create(holdPrecise)
		run(co,item,{})
		buffs["Scorching Star Aura"] = true
		run(co)
		assert(coroutine.status(co) == "dead")
		buffs["Scorching Star Aura"] = nil
		co = coroutine.create(holdPrecise)
		run(co,item,{})
		now += 4
		run(co)
		assert(coroutine.status(co) == "dead")
		take(workspace.Particles,item)
	end
	local questTasks = {}
	-- INSERT FARM OVERLAP
	do
		local function vector(x)
			return setmetatable(point(x,A),{__sub=function(a,b) return {magnitude=math.abs(a.X-b.X)} end})
		end
		local source = folder("FieldBalloons")
		workspace.Balloons.FieldBalloons = source
		local function balloon(x,owner)
			local item = folder("balloon")
			item.BalloonBody,item.PlayerName = {Position=vector(x)},{Value=owner}
			put(source,item)
		end
		balloon(24,"me")
		balloon(2,"me")
		balloon(26,"other")
		af.farmballoons2,currentField = true,A
		questTasks:refresh()
		assert(questTasks:check(vector(2)) and not questTasks:check(vector(24)))
		currentField = B
		assert(questTasks:check(vector(24)))
		currentField = A
		af.farmmarks,af.farmballoons2 = true,false
		local mark = folder("AreaRing")
		mark.Position,mark.Size = vector(3),{X=20}
		put(workspace.Particles,mark)
		questTasks:refresh()
		assert(questTasks.itemtype == "marks" and not questTasks:check(vector(24)))
		take(workspace.Particles,mark)
		questTasks:refresh()
		assert(questTasks:check(vector(24)))
		af.farmmarks = false
	end
	-- INSERT TOKEN SOURCE
	-- INSERT PREVIOUS INDEX
	local previousIndex = tracked.fieldTokens
	-- INSERT TOKEN INDEX
	-- INSERT FARM ENGINE
	local function getHumanoid() return human end
	-- INSERT FARM SPECIAL
	local pickTarget = function(opts)
	-- INSERT PICK
	af.farmmarks,af.farmballoons2 = false,false
	currentField = A
	local root = folder("Collectibles")
	workspace.Collectibles = root
	do
		-- Exercise real selection and movement as petals fan out from a popped bloom.
		local tweenTarget
		local TweenInfo = {new=function(duration) return duration end}
		local CFrame = {new=function(p) return p end}
		local Enum = {EasingStyle={Linear=1},EasingDirection={Out=1}}
		local TweenService = {Create=function(_,rootPart,duration,goal)
			assert(rootPart==body and duration==goal.CFrame.X/400)
			return {Play=function() tweenTarget=goal.CFrame end, Cancel=function() tweenTarget=nil end}
		end}
		local collectObject = function(
		-- INSERT COLLECT
		local function dispatchTarget(
		-- INSERT DISPATCH
		local before,prior=now,human.target
		local priorName=currentFieldName
		currentFieldName="A"
		af.farmblooms,af.farmpetals=true,true
		local src=workspace.Particles
		local function petal(x,field)
			local part=folder("PetalPart")
			part.Position=point(x,field)
			return put(src,part)
		end
		local close,far,other=petal(0,A),petal(4,A),petal(3,B)
		local opts={blooms=true}
		assert(select(2,pickTarget(opts))==far,"stem petal blocked a reachable neighbor")
		local co=coroutine.create(dispatchTarget)
		human.target=nil
		run(co,opts)
		assert(human.target==far.Position,"no movement within six studs")
		far.Position=point(12,A)
		now+=0.12
		run(co)
		assert(human.target==far.Position,"did not follow moving petal")
		far.Position=point(1,A)
		run(co)
		assert(coroutine.status(co)=="dead")
		close.Position=point(9,A)
		assert(select(2,pickTarget(opts))==close)
		co=coroutine.create(dispatchTarget)
		run(co,opts)
		take(src,close)
		run(co)
		assert(coroutine.status(co)=="dead")
		far.Position=point(6,A)
		assert(select(2,pickTarget(opts))==far,"moving part was suppressed after passing near player")
		co=coroutine.create(dispatchTarget)
		run(co,opts)
		assert(human.target==far.Position)
		far.Position=point(8,B)
		now+=0.12
		run(co)
		assert(coroutine.status(co)=="dead" and human.target.X==6)
		far.Position=point(8,A)
		co=coroutine.create(dispatchTarget)
		run(co,opts)
		local owner,epoch=state.passOwner,state.passEpoch
		state.passOwner,state.passEpoch=co,-1
		far.Position=point(11,A)
		now+=0.12
		aborted(co)
		assert(human.target==body.Position and not state.walkOwned(), "stale petal chase must halt")
		state.passOwner,state.passEpoch=owner,epoch
		co=coroutine.create(dispatchTarget)
		run(co,opts)
		now+=3.1
		run(co)
		assert(coroutine.status(co)=="dead" and tracked.cooling(far))
		take(src,far)
		take(src,other)
		local part=petal(4,A)
		local goal=vectorCreate(12,0,0)
		local hint={ZoneName="A",GoalPos=goal,Duration=1}
		state.observeLocalFX("__Batch",{{"PluckedPetal",hint},{"PluckedPetal",{ZoneName="B",GoalPos=vectorCreate(3,0,0),Duration=1}}})
		assert(select(2,pickTarget(opts))==state.petalGoals[goal])
		local expire=pending[#pending]
		local farther=vectorCreate(16,0,0)
		af.petalRanks={Red=1}
		state.observeLocalFX("PluckedPetal",{ZoneName="A",Color="Red",GoalPos=farther,Duration=1})
		assert(select(2,pickTarget(opts))==state.petalGoals[farther])
		af.equalPetals=true
		assert(select(2,pickTarget(opts))==state.petalGoals[goal])
		state.petalGoals[farther]=nil
		af.petalRanks,af.equalPetals=nil,nil
		state.observeLocalFX("PluckedPetal",hint)
		expire()
		assert(state.petalGoals[goal] and select(2,pickTarget(opts)).Position==goal)
		co=coroutine.create(dispatchTarget)
		run(co,opts)
		assert(human.target==goal)
		now+=1.1
		run(co)
		assert(coroutine.status(co)=="dead" and select(2,pickTarget(opts))==part)
		state.observeLocalFX("PluckedPetal",{ZoneName="A",GoalPos=goal,Duration=0})
		assert(not next(state.petalGoals))
		co=coroutine.create(dispatchTarget)
		run(co,opts)
		now+=0.51
		run(co)
		assert(coroutine.status(co)=="dead" and tracked.cooling(part))
		take(src,part)
		-- Each fast switch controls both reachability and motion for its own disk.
		local previousDetected=cfg.detected
		tracked.coconuts,tracked.combococonuts={},{}
		af.farmcoconuts,af.farmcombococonuts,af.comboamount=true,true,0
		for _,combo in {false,true} do
			local disks = combo and tracked.combococonuts or tracked.coconuts
			local target = {Name=true,Position=point(40,A)}
			for _,flags in {{false,false},{true,false},{false,true},{true,true}} do
				cfg.detected = {fastcoconuttween=flags[1],fastcombococonuttween=flags[2]}
				local fast = flags[combo and 2 or 1]
				disks[target],target.End=true,now+0.2
				assert((select(2,pickTarget({}))==target)==fast, "wrong coconut forecast speed")
				if not fast then target.End=now+(40-(combo and 10 or 2))/human.WalkSpeed+0.1 end
				human.target=nil
				local collect=coroutine.create(dispatchTarget)
				run(collect,{})
				if fast then assert(tweenTarget==target.Position and not human.target)
				else assert(human.target==target.Position and not tweenTarget) end
				disks[target]=nil
				run(collect)
				assert(coroutine.status(collect)=="dead" and not tweenTarget and not state.walkOwned())
			end
		end
		af.farmcoconuts,af.farmcombococonuts=false,false
		cfg.detected=previousDetected
		currentFieldName=priorName
		now,human.target=before,prior
		af.farmblooms,af.farmpetals=nil,nil
	end
	local function make(x,field,icon,transparency)
		local item = folder("C")
		item.IsA = function() return true end
		item.Position = point(x,field)
		item.Transparency = transparency or 0
		if icon then item.FrontDecal = {Texture="rbxassetid://"..icon,Transparency=0} end
		return put(root,item)
	end
	local a = make(9,A,123)
	local b = make(4,A,234)
	local c = make(1,B,123)
		do
		local route
		local previous = function(opts)
		-- INSERT LEGACY
		af.farmprecisemark,af.farmcombococonuts = false,false
		tracked.combococonuts,tracked.precise,tracked.blooms = {},{},{}
		tracked.leaves,tracked.bubbles,tracked.clouds = {},{},{}
		local plants = folder("PoppablePlants")
		workspace.Happenings.PoppablePlants = plants
		local bloom = folder("plant")
		bloom.Stem = {Position=setmetatable(point(1,A),{__sub=function(a,b) return {magnitude=math.abs(a.X-b.X)} end})}
		local function same(opts,expected)
			route = nil
			local oldOpts,newOpts = table.clone(opts), table.clone(opts)
			newOpts.stepOwned = true
			local kind,item = previous(oldOpts)
			local actual,target = pickTarget(newOpts)
			assert(route == expected,"route "..tostring(route).." expected "..tostring(expected))
			assert(kind == actual and item == target,"target mismatch "..tostring(expected).." "..tostring(kind).." "..tostring(actual))
			assert(oldOpts.origin == newOpts.origin and oldOpts.range == newOpts.range)
		end
		tracked.syncTokens()
		local link = make(7,A,1629547638)
		for path=1,12 do
			local opts = {loot=path<=3,combo=path==2 or path==3,blooms=path>3 and path%3~=1}
			af.farmcombococonuts = path>=7
			af.comboamount = 2
			tracked.comboamount = (path==2 or path>=7 and path<=9) and {time=now,amount=2} or nil
			if path>3 and path%3==0 then put(plants,bloom) tracked.blooms[bloom]=true end
			for _, rule in ipairs({{}, {Link=true},{Treat=true,Focus=true}}) do
				priority(rule)
				same(opts,path)
			end
			opts.ignoreprio = true
			same(opts,path)
			opts.ignorefield = true
			-- A bloom inside a field is excluded in the outside-only route.
			same(opts,bloom.Parent and path-1 or path)
			if bloom.Parent then take(plants,bloom) tracked.blooms[bloom]=nil end
		end
		take(root,link)
		af.farmcombococonuts = false
		priority({})
		state.rbc = {PriorityToken=function() return a end, HazardSnapshot=function() return {} end,
			TargetBlocked=function() return false end, ShowerBlocked=function() return false end, SameDrop=function() return false end}
		same({rbc=true},nil)
		state.rbc.PriorityToken = function() end
		same({showerPrep=true},nil)
		same({rbc=true},4)
		af.farmbubbles = true
		local bubble = folder("Bubble")
		bubble.Position = point(7,A)
		put(workspace.Particles,bubble)
		tracked.bubbles[bubble]=true
		same({},4)
		take(workspace.Particles,bubble)
		tracked.bubbles[bubble]=nil
		af.farmbubbles = false
		tracked.precise,tracked.showers,tracked.showerClock = {},{},{}
		cfg.detected = {fastshowertween=false}
		af.farmprecise, af.farmshowers = true,true
		local mark = folder("Crosshair")
		mark.Position,mark.BrickColor = point(2,A),{Name="Red"}
		put(workspace.Particles,mark)
		tracked.precise[mark] = true
		local disk = folder("WarningDisk")
		disk.Position,disk.Parent,disk.Transparency = point(3,A),workspace.Particles,0.2
		tracked.showers[disk],tracked.showerClock[disk] = now,now
		same({},nil)
		assert(pickTarget({}) == "Shower")
		same({nowait=true},nil)
		assert(pickTarget({nowait=true}) == "Precise")
		cfg.detected.fastshowertween = true
		local beforeShower = body.Position
		body.Position = setmetatable(point(0,A), {__sub=function(a,b) return {Magnitude=math.abs(a.X-b.X)} end})
		local fx={Name=true,Start=1700000000,Position=point(4,A)}
		tracked.showers[fx],tracked.showerClock[fx]=true,now-1
		assert(select(2,pickTarget({}))==fx)
		tracked.showerClock[fx]=now-2
		assert(select(2,pickTarget({}))==disk)
		tracked.clearDisk(fx)
		assert(not tracked.showerClock[fx])
		same({rbc=true},nil)
		assert(pickTarget({rbc=true}) == "Precise")
		cfg.detected.fastshowertween = false
		body.Position = beforeShower
		human.WalkSpeed=0
		-- Inside the pickup disk we can wait without walking. Outside
		-- it a stationary player still cannot make the approach.
		assert(select(2,pickTarget({}))==disk)
		disk.Position=point(body.Position.X+10,A)
		assert(pickTarget({})=="Precise")
		human.WalkSpeed=16
		tracked.showerClock[disk]=now-1.72
		assert(pickTarget({})=="Precise")
		disk.Position=point(body.Position.X+7,A)
		assert(select(2,pickTarget({}))==disk)
		tracked.showerClock[disk]=now
		now += 2
		assert(pickTarget({}) == "Precise")
		take(workspace.Particles,mark)
		tracked.precise[mark]=nil
		do
			state.precise,af.trackprecise = true,false
			af.farmprecisemark,af.preciserefresh = true,60
			bar.Text.Text, buffs.Precision = "x10",bar
			local function target(id, purple)
				return {Name=true,ID=id,Mark=purple,Position=point(id,A)}
			end
			tracked.precise2 = {target(1,true),target(2,false),target(3,true)}
			tracked.precisegroup = {11,11,22}
			assert(pickTarget({}) ~= "Precise2Purple")
			tracked.precisegroup[3] = 11
			assert(pickTarget({}) ~= "Precise2Purple", "RBC observer alone must not select event targets")
			af.trackprecise = true
			tracked.precise2[3].Mark = false
			assert(pickTarget({}) == "Precise2Purple")
			localPlayer.CoreStats = coreStats(75)
			cfg.convert.standInPrecise,cfg.convert.standInPreciseAt = true,75
			assert(pickTarget({}) == "Precise2Convert")
			assert(pickTarget({precisionPrep=true,nowait=true}) == "Precise2")
			tracked.showerClock[disk] = now
			assert(pickTarget({}) == "Shower")
			tracked.showerClock[disk] = now-2
			cfg.convert.standInPrecise,localPlayer.CoreStats = false,nil
			tracked.precise2[2].Touched = true
			assert(pickTarget({}) == "Precise2All")
			tracked.precise2[2],tracked.precise2[3] = nil,nil
			assert(pickTarget({precisionPrep=true,nowait=true}) == "Precise2")
			buffs.Precision = nil
			assert(pickTarget({}) == "Precise2")
			af.autoxflame = true
			state.ability = state.ability or {xflameUntil=0}
			state.observeLocalFX("X-Flame",{Action="Use"})
			buffs.Precision = {Text={Text="x10"},Percent={Size={Y={Scale=0.333333313}}}}
			assert(pickTarget({}) == "Precise2")
			state.clearAbilityWindows()
			af.autoxflame, buffs.Precision = false, nil
			state.precise,af.farmprecisemark,af.trackprecise = nil,false,false
			tracked.precise2,tracked.precisegroup = {},{}
			af.preciserefresh = nil
		end
		do
			local oldPrecise, oldMark, oldRefresh = af.farmprecise, af.farmprecisemark, af.preciserefresh
			local oldPrecision, oldStats = buffs.Precision, localPlayer.CoreStats
			local oldStand, oldStandAt = cfg.convert.standInPrecise, cfg.convert.standInPreciseAt
			af.farmprecise, af.farmprecisemark, af.preciserefresh = true, true, 30
			buffs.Precision = {Text={Text="x10"},Percent={Size={Y={Scale=1}}}}
			assert(state.preciseRefreshSkip({}))
			assert(not state.preciseRefreshSkip({precisionPrep=true}))
			af.preciserefresh = 60
			assert(not state.preciseRefreshSkip({}))
			af.preciserefresh, cfg.convert.standInPrecise, cfg.convert.standInPreciseAt = 30, true, 75
			localPlayer.CoreStats = coreStats(75)
			assert(not state.preciseRefreshSkip({}))
			localPlayer.CoreStats = coreStats(74)
			assert(state.preciseRefreshSkip({}))
			buffs.Precision.Percent.Size.Y.Scale = 0.4
			assert(not state.preciseRefreshSkip({}))
			buffs.Precision.Percent.Size.Y.Scale = 1
			af.farmprecise, af.farmprecisemark, af.preciserefresh = oldPrecise, oldMark, oldRefresh
			buffs.Precision, localPlayer.CoreStats = oldPrecision, oldStats
			cfg.convert.standInPrecise, cfg.convert.standInPreciseAt = oldStand, oldStandAt
		end
		do
			local oldPrecise, oldMark, oldTrack = af.farmprecise, af.farmprecisemark, af.trackprecise
			local oldRefresh, oldMin = af.preciserefresh, af.precisemin
			local oldPrecision, oldState, oldRecords, oldGroups, oldLock = buffs.Precision, state.precise, tracked.precise2, tracked.precisegroup, state.preciseGroupLock
			local oldStand = cfg.convert.standInPrecise
			local function target(id, mark)
				return {Name=true,ID=id,Mark=mark,Position=point(id,A)}
			end
			af.farmprecise, af.farmprecisemark, af.trackprecise = true, true, true
			af.preciserefresh, af.precisemin = 30, 30
			state.precise = true
			cfg.convert.standInPrecise = false
			buffs.Precision = {Text={Text="x10"},Percent={Size={Y={Scale=1}}}}
			tracked.precise2 = {target(1,true),target(2,true),target(3,true)}
			tracked.precisegroup = {11,11,11}
			state.preciseGroupLock = nil
			assert(pickTarget({nowait=true}) == "Precise2Purple")
			tracked.precise2[1].Mark, tracked.precise2[2].Mark, tracked.precise2[3].Mark = false, false, false
			local kind = pickTarget({nowait=true})
			assert(kind ~= "Precise2" and kind ~= "Precise")
			af.farmprecise, af.farmprecisemark, af.trackprecise = oldPrecise, oldMark, oldTrack
			af.preciserefresh, af.precisemin = oldRefresh, oldMin
			buffs.Precision, state.precise, tracked.precise2, tracked.precisegroup, state.preciseGroupLock = oldPrecision, oldState, oldRecords, oldGroups, oldLock
			cfg.convert.standInPrecise = oldStand
		end
		do
			local oldPrecise, oldMark, oldTrack = af.farmprecise, af.farmprecisemark, af.trackprecise
			local oldGroup, oldRefresh = af.precisegroup, af.preciserefresh
			local oldState, oldRecords, oldGroups, oldLock = state.precise, tracked.precise2, tracked.precisegroup, state.preciseGroupLock
			local function record(id, group)
				return {Name=true,ID=id,Group=group,Position=point(id,A)}
			end
			af.farmprecise, af.farmprecisemark, af.trackprecise = true, false, true
			af.precisegroup, af.preciserefresh = true, 60
			state.precise = true
			tracked.precise2 = {record(1,11),record(2,22)}
			tracked.precisegroup = {11,22}
			state.preciseGroupLock = {Group=11,At=now,Epoch=state.farmEpoch}
			local kind, item = pickTarget({nowait=true})
			assert(kind=="Precise2" and item.Group==11)
			state.preciseGroupLock = {Group=22,At=now,Epoch=state.farmEpoch}
			kind, item = pickTarget({nowait=true})
			assert(kind=="Precise2" and item.Group==22)
			af.farmprecise, af.farmprecisemark, af.trackprecise = oldPrecise, oldMark, oldTrack
			af.precisegroup, af.preciserefresh = oldGroup, oldRefresh
			state.precise, tracked.precise2, tracked.precisegroup, state.preciseGroupLock = oldState, oldRecords, oldGroups, oldLock
		end
		do
			local oldVars, oldBonus = cfg.vars, cfg.vars and cfg.vars.precisespeedbonus
			local oldChase = state.preciseChase
			local oldCache = gameApi.Cache
			local oldEnabled, oldMethod = cfg.autofarm.preciselimitenabled, cfg.autofarm.precisemethod
			local mark = folder("Crosshair")
			mark.Color, mark.Size = {R=144/255,G=119/255,B=87/255}, {X=2}
			put(workspace.Particles,mark)
			gameApi.Cache = function() return {PlayerMovespeed={_=33}} end
			cfg.vars = {precisespeedbonus=0}
			state.preciseChase = nil
			assert(state.preciseSpeedCap()==nil, "a visible target must not slow unrelated farming")
			state.preciseChase = {at=now}
			local cap = state.preciseSpeedCap()
			assert(cap and math.abs(cap-33)<0.01)
			cfg.vars.precisespeedbonus = 10
			assert(math.abs(state.preciseSpeedCap()-36.3)<0.01)
			cfg.vars.precisespeedbonus = 100
			assert(state.preciseSpeedCap()==nil)
			cfg.vars.precisespeedbonus = 0
			cfg.autofarm.preciselimitenabled = false
			assert(state.preciseSpeedCap()==nil)
			cfg.autofarm.preciselimitenabled = true
			cfg.autofarm.precisemethod = PRECISE_METHOD_PACE
			assert(state.preciseSpeedCap()==nil)
			cfg.autofarm.precisemethod = PRECISE_METHOD_SPEED
			cfg.vars = oldVars
			state.preciseChase = oldChase
			gameApi.Cache = oldCache
			cfg.autofarm.preciselimitenabled, cfg.autofarm.precisemethod = oldEnabled, oldMethod
			take(workspace.Particles,mark)
		end
		do
			local oldReports = state.farmReports
			local oldBody = body.Position
			body.Position = point(0,A)
			local session = {preciseLog={}}
			state.farmReports = {session=session}
			local target = {Position=point(10,A)}
			local chase = state.startPreciseChase("Precise",target)
			now += 2
			state.notePreciseChaseSpeed(40)
			state.finishPreciseChase(chase)
			assert(session.preciseChases==1 and #session.preciseLog==1)
			assert(session.preciseLog[1].distance==10 and session.preciseLog[1].seconds==2)
			assert(session.preciseLog[1].implied==5 and session.preciseLog[1].velocity==40)
			state.farmReports = oldReports
			body.Position = oldBody
		end
		af.farmprecise,af.farmshowers = false,false
		local combo = {Name=true,Points=5,Position=point(5,A),End=now+2.4}
		tracked.combococonuts[combo]=true
		af.farmcombococonuts,af.comboamount=true,0
		same({},nil)
		same({loot=true,combo=true},nil)
		assert(pickTarget({})=="Combo Coconut")
		for _,limit in ipairs({1,20,21,99}) do
			af.comboamount,combo.Points,tracked.comboamount=limit,limit,nil
			assert(pickTarget({})=="Combo Coconut")
			assert(not tracked.comboamount, "selection alone must not confirm combo")
			tracked.comboamount = {time=now,amount=limit,epoch=state.farmEpoch,character=localPlayer.Character}
			assert(pickTarget({})~="Combo Coconut")
			tracked.comboamount.time=now-30.1
			assert(pickTarget({})=="Combo Coconut")
		end
		af.comboamount,tracked.comboamount=0,nil
		tracked.combococonuts[combo]=nil
		af.farmcombococonuts=false
		do
			setField("A","test")
			af.autoxflame, af.farmprecise, af.farmprecisemark = true, false, false
			af.scorchingscore = 0
			state.farmEpoch = state.farmEpoch or 0
			state.ability = {xflameUntil=0}
			state.boostsgrid = {Parent={}}
			local aura = {Visible=true,Text="25",IsA=function() return true end,
				IsDescendantOf=function(_,g) return g==state.boostsgrid end}
			buffs["Scorching Star Aura"] = aura
			tracked.flames = {
				[point(1,A)]={Position=point(1,A),Size=2},
				[point(2,A)]={Position=point(2,A),Size=2},
				[point(3,A)]={Position=point(3,A),Size=2},
			}
			state.observeLocalFX("X-Flame",{Action="Use"})
			local savedRbc = state.rbc
			state.rbc = {PriorityToken=function() end}
			assert(select(1,pickTarget({rbc=true})) ~= "X-Flame")
			assert(select(1,pickTarget({loot=true})) ~= "X-Flame")
			state.rbc = savedRbc
			local kind,target = pickTarget({})
			assert(kind == "X-Flame" and target and target.Position)
			state.observeLocalFX("X-Flame",{Action="Remove"})
			assert(not state.xflameActive() and select(1,pickTarget({})) ~= "X-Flame")
			state.observeLocalFX("X-Flame",{Action="Use"})
			now += 12
			assert(not state.xflameActive() and select(1,pickTarget({})) ~= "X-Flame")
			af.autoxflame = false
			state.boostsgrid, buffs["Scorching Star Aura"], tracked.flames = nil, nil, {}
		end
		print("Differential: 12 routes x 5 cases + RBC, preparation and Bubble passed")
	end
	local late = make(2,A)
	local function expect(want,mode,options)
		local kind,item = pickTarget(options or {loot=true})
		assert(item == want and (not want or kind == "Token") and state.targetStage == mode, tostring(state.targetStage))
	end
	priority(nil)
	expect(b,"Fallback")
	do
		local ghost = 0.699999988079071
		local rare = make(1,A,123,ghost)
		assert(not tracked.tokens[rare] and not tracked.fieldTokens(A,false)[rare])
		expect(b,"Fallback")
		rare.Transparency = 0
		expect(rare,"Fallback") -- became visible after ChildAdded
		local record = {Body=rare}
		local scans = 0
		state.tokenAnimatorMap = function()
			scans += 1
			return {[61]=record,unrelated={Body=c,Transparency=ghost}}
		end
		for _, hidden in ipairs({0,1}) do
			rare.LocalTransparencyModifier,rare.FrontDecal.LocalTransparencyModifier = hidden,hidden
			scans = 0
			expect(rare,"Fallback")
			assert(scans==1,"one animator lookup per selection, regardless of token count")
			rare.Transparency = ghost
			assert(not tracked.fieldTokens(A,false)[rare],"unchanged Position left a ghost in the index")
			expect(b,"Fallback")
			rare.Transparency,rare.FrontDecal.Transparency = 0,0.5
			expect(b,"Fallback")
			rare.FrontDecal.Transparency,record.Transparency = 0,ghost
			expect(b,"Fallback") -- live b has no animator entry
			record.Transparency = 0.499
			expect(rare,"Fallback")
			tracked.tokenCollected[rare] = true
			expect(b,"Fallback")
			tracked.tokenCollected[rare] = nil
		end
		state.tokenAnimatorMap = function() error("map unavailable") end
		expect(rare,"Fallback")
		state.tokenAnimatorMap = nil
		take(root,rare)
	end
	af.abilityRanks,af.lootRanks={Focus=1},{Treat=2}
	expect(a,"Fallback")
	priority({Treat=true})
	expect(b,"Priority")
	af.abilityRanks,af.lootRanks=nil,nil
	priority({Treat=true})
	expect(b,"Priority")
	priority({Focus=true})
	expect(a,"Priority")
	priority({Focus=true,Treat=true})
	af.abilityRanks,af.lootRanks={Focus=1},{Treat=2}
	expect(a,"Priority")
	af.lootRanks.Treat=1
	expect(b,"Priority")
	af.abilityRanks,af.lootRanks=nil,nil
	priority({Focus=true})
	local normal, chosen = state.commonTarget({})
	assert(normal == "Token" and chosen == a and state.targetStage == "Priority")
	state.rbc = {PriorityToken=function() return b end}
	local rbcMode,rbcTarget = pickTarget({rbc=true})
	assert(rbcMode == "Token" and rbcTarget == b)
	af.farmcombococonuts = false
	local basic,primary = pickTarget({})
	assert(basic == "Token" and primary == a)
	currentField = B
	expect(c,"Priority")
	currentField = A
	c.Position = point(1,A)
	expect(c,"Priority")
	take(root,c)
	late.FrontDecal = {Texture="rbxassetid://1629547638",Transparency=0}
	priority({Link=true})
	expect(late,"Link")
	priority({})
	expect(b,"Fallback")
	late.FrontDecal.Texture = "rbxassetid://234"
	expect(late,"Fallback")
	tracked.deferTarget(late)
	assert(tracked.tokens[late])
	expect(b,"Fallback")
	now += 2
	expect(late,"Fallback")
	late.Position = point(2,nil)
	expect(late,"Fallback",{loot=true,ignorefield=true})
	local stale = root.ChildAdded.last
	root = folder("Collectibles")
	workspace.Collectibles = root
	do
		-- Initial snapshot: reject an already claimed treasure and a link
		-- visible in the world whose animator entry is already faded.
		local treasure = make(1,A,1952796032,0.699999988079071)
		local link = make(2,A,1629547638)
		local record = {Body=link,Transparency=0.7}
		state.tokenAnimatorMap=function() return {[61]=record} end
		tracked.syncTokens()
		assert(not tracked.tokens[treasure] and not tracked.tokenlink[link])
		expect(nil,"Idle")
		record.Transparency=0
		assert(tracked.fieldTokens(A,false)[link] and tracked.tokenlink[link])
		record.Transparency=0.5
		assert(not tracked.fieldTokens(A,false)[link])
		take(root,treasure)
		take(root,link)
		state.tokenAnimatorMap=nil
	end
	expect(nil,"Idle")
	stale(a)
	assert(not tracked.tokens[a])
	local fuzz = folder("fuzz")
	fuzz.Plane = {Position=point(12,A)}
	tracked.fuzzbombs = {[fuzz]=true}
	af.farmclouds,af.farmfuzzbombs = true,true
	workspace.Clouds = folder("Clouds")
	put(workspace.Clouds,{Name="malformed"})
	local kind,obj = state.commonTarget({})
	assert(kind == "Fuzz" and obj == fuzz.Plane and state.targetFailure:find("Cloud"))
	af.farmclouds,af.farmfuzzbombs = false,false
	do
		local source = workspace.Camera.DupedTokens
		local smile = put(source,folder("smile"))
		smile.FrontDecal = {Texture="icon5877939956"}
		local function pos(field)
			return setmetatable(point(4,field), {__sub=function(a) return a end})
		end
		smile.Position = pos(B)
		af.farmsmiley = true
		af.smileytime = 4
		assert(not state.dupeTarget({}))
		now += 5
		assert(not state.dupeTarget({}))
		smile.Position = pos(A)
		assert(state.dupeTarget({}) == "Duped Smiley")
		local prev=tracked.fieldTokens
		local normal={Name=true,Icon="rbxassetid://123"}
		tracked.fieldTokens=function()return {[normal]={position=point(3,A)}} end
		state.tokenInfo["5877939956"]={name="Smiley"}
		af.abilityRanks={Smiley=1,Focus=2}
		priority({Smiley=true,Focus=true})
		assert(pickTarget({})=="Duped Smiley")
		priority({Focus=true})
		assert(pickTarget({})=="Token")
		state.tokenInfo["5877939956"]=nil
		af.abilityRanks=nil
		tracked.fieldTokens=prev
		af.farmsmiley = false
		priority({Smiley=true})
		assert(not state.dupeTarget({}))
		local dupedTokenIconIds = {Focus="1629649299"}
		local allowedDupes = -- INSERT DUPED FILTER
		local near,far=put(source,folder("near")),put(source,folder("far"))
		near.FrontDecal={Texture="rbxassetid://1629649299"}
		far.FrontDecal={Texture="rbxassetid://1629547638"}
		near.Position,far.Position=pos(A),pos(A)
		far.Position.X=8
		allowedDupes({Focus=true,Link=true})
		priority({Link=true})
		assert(not state.dupeTarget({},true))
		now+=2.1
		assert(select(2,state.dupeTarget({},true))==far)
		allowedDupes({Focus=true})
		assert(select(2,state.dupeTarget({},true))==near)
		-- An ordinary Lob no longer masks an allowed starred duplicate.
		local lob={name="Inspire"}
		workspace.GetServerTimeNow=function() return now end
		state.lobs={live={lob},select=function() return lob end}
		af.farmlobs,af.farmdupedtokens=true,true
		af.abilityRanks={Focus=2,Inspire=1}
		priority({Focus=true})
		assert(select(2,pickTarget({}))==near)
		lob.starRank=1
		assert(select(2,pickTarget({}))==lob)
		lob.starRank=3
		assert(select(2,pickTarget({}))==near)
		lob.starRank=2
		assert(select(2,pickTarget({}))==lob)
		lob.starRank=nil
		allowedDupes({Link=true})
		assert(select(2,pickTarget({}))==lob)
		state.lobs,workspace.GetServerTimeNow,af.abilityRanks=nil,nil,nil
		af.farmlobs,af.farmdupedtokens=false,false
		priority({Link=true})
		take(source,near)
		take(source,far)
		allowedDupes({Smiley=true})
		assert(not state.dupeTarget({}))
		allowedDupes(nil)
		assert(not state.dupeTarget({}))
		af.farmsmiley = true
		af.smileyboosts,af.smileylove,af.smileymorph = true,true,true
		assert(not state.dupeTarget({}))
		buffs.BabyLove,buffs.Bear,buffs.Graph = true,true,{focus={Text="x3"}}
		af.smileyfocus = 4
		assert(not state.dupeTarget({}))
		af.smileyfocus, af.smileyduped, af.smileymarks = 3,1,1
		assert(not state.dupeTarget({}))
		workspace.Stations = folder("Stations")
		local station = put(workspace.Stations,folder("station"))
		assert(not next(tracked.precisionStations()))
		station.Sign = folder("Sign")
		station.Sign.FrontDecal = {Texture="icon8173559749"}
		station.Base = {Position=point(4,A)}
		assert(state.dupeTarget({}) == "Duped Smiley")
		take(workspace.Stations,station)
		assert(not state.dupeTarget({}))
		take(source,smile)
		assert(not state.dupeTarget({}) and not state.targetFailure:find("Smiley"))
	end
	local fields = {A,B,C}
	for i=4,12 do fields[i] = {Name=tostring(i)} end
	local samples = {}
	for i=1,1200 do
		local item = make(i,fields[(i-1)%12+1],123)
		item.Position.Z = ((i-1)%12)*10+1
		samples[i] = item
	end
	local function trial(indexed)
		changeProfile()
		reads = 0
		local total, start = 0, cpu()
		for pass=1,120 do
			local field = fields[(pass-1)%12+1]
			local nearest = math.huge
			local list = indexed and tracked.fieldTokens(field,false) or tracked.tokens
			for item in pairs(list) do
				if indexed or getFieldAt(item.Position) == field then nearest = math.min(nearest,item.Position.X) end
			end
			total += nearest
		end
		return total,reads,(cpu()-start)*1000
	end
	local old,count,ms = trial(false)
	local new,indexed,elapsed = trial(true)
	assert(old == 780 and new == old and count == 144000 and indexed == 1200)
	print(string.format("Farming: benchmark full=%d/%.3fms indexed=%d/%.3fms checksum=%d",count,ms,indexed,elapsed,new))
	geometry = fields
	old,count,ms = trial(false)
	new,indexed,elapsed = trial(true)
	assert(old == new and new == 780)
	print(string.format("Farming: geometry full=%d/%.3fms indexed=%d/%.3fms checksum=%d",count,ms,indexed,elapsed,new))
	for i=1,120 do
		if i%2 == 0 then take(root,samples[i])
		else samples[i].Position = {X=i,Y=0,Z=11} end
	end
	reads = 0
	local bucket = tracked.fieldTokens(B,false)
	assert(reads == 60 and bucket[samples[1]] and not bucket[samples[2]])
	print("Farming: 60 moved, 60 removed, 60 field resolutions")
	-- Fixed mock clock inside a run. Include first fill, then move a fixed fraction per pass.
	for _, n in ipairs({120,1200,4800}) do
		root = folder("Collectibles")
		workspace.Collectibles = root
		local data = {}
		for i=1,n do
			local item = make(i,A,123)
			item.Position.Z = i%12*10+1
			data[i] = item
		end
		tracked.syncTokens()
		local function count(signal)
			local n = 0
			for _ in pairs(signal.live) do n += 1 end
			return n
		end
		assert(count(root.ChildAdded)==1 and count(root.ChildRemoved)==1)
		for _, percent in ipairs({0,10,100}) do
			local moved = n*percent/100
			local function measure(indexed)
				changeProfile()
				reads = 0
				local checksum, duration = 0,0
				local heap = gcinfo()
				for pass=1,24 do
					for i=1,moved do data[i].Position = {X=i,Y=0,Z=(i+pass)%12*10+1} end
					local field = fields[pass%12+1]
					local before = cpu()
					local set = indexed and indexed(field,false) or tracked.tokens
					for item in pairs(set) do
						if indexed or getFieldAt(item.Position)==field then checksum += item.Position.X end
					end
					duration += cpu()-before
				end
				return checksum,reads,duration*1000,gcinfo()-heap
			end
			local a,full,base = measure(false)
			local prior,oldCalls,oldMs = measure(previousIndex)
			local b,calls,ms,heap = measure(tracked.fieldTokens)
			assert(prior==b and oldCalls==calls)
			assert(a==b and full==24*n and calls==n+23*moved)
			print(string.format("Farming: n=%d move=%d%% full=%.2f before=%.2f index=%.2f calls=%d heapDelta=%.1fKB",n,percent,base,oldMs,ms,calls,heap))
		end
	end
	connections:CancelAll()
end
	tracked.closeWorld()
	assert(not next(workspace.Particles.ChildRemoved.live))
	print("Farming: live world feeds, puff ordering, rebind, loot and cancellation passed")
end
