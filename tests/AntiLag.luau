-- Fake signals and hierarchies. Exercise the embedded UI callbacks and KartaCore scheduler.
local connections = 0
local function signal()
	local callbacks = {}
	return {
		Connect=function(self, fn)
			assert(not self.fail, "injected connection failure")
			self.last = fn
			callbacks[fn] = true
			connections += 1
			return {Disconnect=function()
				assert(callbacks[fn])
				callbacks[fn] = nil
				connections -= 1
			end}
		end,
		fire=function(_, ...)
			for fn in pairs(table.clone(callbacks)) do fn(...) end
		end,
	}
end
local function add(parent, obj)
	obj.Parent = parent
	table.insert(parent.children, obj)
	parent.ChildAdded:fire(obj)
	while parent do
		parent.DescendantAdded:fire(obj)
		parent = parent.Parent
	end
	return obj
end
local function remove(obj)
	local parent = obj.Parent
	table.remove(parent.children, table.find(parent.children, obj))
	obj.Parent = nil
	parent.ChildRemoved:fire(obj)
	while parent do
		parent.DescendantRemoving:fire(obj)
		parent = parent.Parent
	end
end
local methods = {}
function methods:GetChildren() return table.clone(self.children) end
function methods:GetDescendants()
	assert(self.Name ~= "Workspace", "unscoped traversal")
	local result = self:GetChildren()
	local i = 1
	while i <= #result do
		for _, child in ipairs(result[i].children) do table.insert(result, child) end
		i += 1
	end
	return result
end
function methods:FindFirstChild(name)
	for _, child in ipairs(self.children) do if child.Name == name then return child end end
end
function methods:IsDescendantOf(root)
	local p = self.Parent
	while p do
		if p == root then return true end
		p = p.Parent
	end
	return false
end
function methods:IsA(name)
	return name == self.ClassName or (name == "BasePart" and (self.ClassName=="MeshPart" or self.ClassName=="Part"))
		or (name=="Decal" and self.ClassName=="Texture")
end
local mt = {__index=methods}
local function node(name, parent, class)
	local n = setmetatable({Name=name, ClassName=class or "Folder", children={}, Material="Grass", CastShadow=true,
		Reflectance=0.25, LocalTransparencyModifier=0, Enabled=true, Texture="asset://123"}, mt)
	if not class or class=="Part" or class=="MeshPart" then
		if class then n.CanCollide = true end
		n.ChildAdded, n.ChildRemoved = signal(), signal()
		n.DescendantAdded, n.DescendantRemoving = signal(), signal()
	end
	if parent then add(parent,n) end
	return n
end
local workspace = node("Workspace")
local light = {Changed=signal(), FogStart=5, FogEnd=100, GlobalShadows=true, Brightness=3}
local water = node("Terrain",workspace)
water.WaterWaveSize, water.WaterWaveSpeed, water.WaterReflectance, water.WaterTransparency = 1,2,0.5,0.8
local quality = {QualityLevel=7}
local me = node("Me")
local gui = node("PlayerGui",me)
local bss = node("ScreenGui",gui,"ScreenGui")
local other = {UserId=7, CharacterAdded=signal(), CharacterRemoving=signal()}
local players = {PlayerAdded=signal(), PlayerRemoving=signal(), GetPlayers=function() return {me,other} end}
local foreign = {alive=true}
local frames, rendering, failRender = 0,true,false
local function frame()
	frames += 1
	return {Destroy=function() frames -= 1 end}
end
local function render(on)
	rendering = on
	if failRender and not on then error("injected rendering failure") end
end
local cfg = {antilag={stations=true, textures=true}}
local K, entries, buttons = {refresh={}}, {}, {}
local selectEffects
local antiLagFolder = {
	AddDropdown=function(title, items, _, cb, src, key, opt)
		assert(title=="Hidden Particles" and #items==7 and opt.Multiple and opt.ParentSwitch==entries.particles)
		selectEffects=function(value) cfg[src][key]=value cb(value) end
	end,
	AddLabel=function() error("unexpected live counter") end,
	AddSwitch=function(_, cb, src, k, opt)
		if k=="honeytokens" or k=="treattokens" then assert(opt.ParentSwitch==entries.tokens) end
		assert(src=="antilag")
		local api = {}
		api.Sync = function() api.value = cfg.antilag[k] end
		api.Set = function(v)
			cfg.antilag[k] = v
			api.Sync()
			cb(v)
		end
		entries[k] = api
		if cfg.antilag[k] then cb(true) end
		return api
	end,
	AddButton=function(name, fn) buttons[name]=fn end,
}
local heartbeat = signal()
local services = newLocalServices(heartbeat, function() end)
local noop = function() end
local game, localPlayer, Lighting, ScreenGui = {Players=players}, me, light, foreign
local deferred = {}
local function flushNew()
	local pending = deferred
	deferred = {}
	for _, fn in ipairs(pending) do fn() end
end
local task, Enum = {defer=function(f) table.insert(deferred, f) end}, {Material={Plastic="Plastic"},QualityLevel={Level01=1}}
local settings = function() return {Rendering=quality} end
local Instance, UDim2, Color3 = {new=frame}, {fromScale=noop}, {new=noop}
local RunService = {Set3dRenderingEnabled=function(_, v) render(v) end}
local ui, saveConfig, warn = {Notify=noop}, noop, noop
local actual, c = AntiLagController
AntiLagController = function(...)
	c = actual(...)
	return c
end
local Diagnostics = {AddButton=function(name, fn) buttons["Diagnostics/"..name]=fn end}
local state = {}
-- BIND VISUALS
-- No heartbeat is advanced in this test. All changes must be visible on return.
local function toggle(k,v) entries[k].Set(v) end
local function reset()
	table.clear(cfg.antilag)
	K.refresh[1]()

	assert(c.snapshot().saved==0 and connections==1)
end
assert(services.start())
buttons["Diagnostics/Visual Status"]()
assert(c.snapshot().waiting==2)
local stations = node("Stations",workspace)
local mark = node("Mark",stations,"Part")
local map = node("Map",workspace)
local mesh = node("Mesh",map,"MeshPart")
local decal = node("Wall",map,"Texture")
local protected = node("Toys",map)
local toy = node("Mesh",protected,"MeshPart")
local barrier = node("Barrier",map,"Part")
barrier.CollisionGroup = "BoostBallBarrier"
flushNew()

assert(mark.LocalTransparencyModifier==1 and not mesh.CastShadow and mesh.Material=="Grass" and decal.LocalTransparencyModifier==1)
assert(toy.CastShadow and barrier.CastShadow)
local late = node("Late",map,"MeshPart")
reset()
flushNew()
assert(late.CastShadow)
assert(mark.LocalTransparencyModifier==0 and mesh.Material=="Grass" and mesh.Reflectance==0.25)
do
	local decorations = node("Decorations",workspace)
	local shop = node("ClassicMinigame",decorations)
	local pizza = node("Buy Pizza",node("TycoonButtons",shop),"Part")
	local prop = node("Tent",node("Campsite",workspace),"Part")
	local tree = node("Tree",node("Grove",decorations))
	local trunk = node("Trunk",tree,"MeshPart")
	local leaf = node("Leaf",trunk,"Part")
	leaf.CanCollide = false
	local path = node("Road",node("Paths",decorations),"Part")
	local shield = node("Shield",decorations,"Part")
	shield.CollisionGroup = "BoostBallBarrier"
	toggle("textures",true)
	assert(trunk.CanCollide and not leaf.CanCollide)
	toggle("decorations",true)
	assert(not prop.CanCollide and not trunk.CanCollide and not leaf.CanCollide)
	assert(pizza.CanCollide and path.CanCollide and shield.CanCollide)
	local late = node("Wall",tree,"Part")
	local flags = node("TheGames_WideBanners")
	local flag = node("Flag",flags,"MeshPart")
	add(workspace,flags)
	flushNew()
	assert(late.LocalTransparencyModifier==1 and not late.CanCollide and not flag.CanCollide)
	remove(late)
	assert(late.CanCollide and late.LocalTransparencyModifier==0)
	toggle("decorations",false)
	assert(flag.CanCollide and prop.CanCollide and trunk.CanCollide and not leaf.CanCollide)
	assert(trunk.LocalTransparencyModifier==0 and not trunk.CastShadow)
	toggle("decorations",true)
	local stale = node("Stone",tree,"Part")
	assert(prop.LocalTransparencyModifier==1 and prop.Parent, "decoration filter did not hide the campsite")
	assert(shop.Parent==decorations and pizza.LocalTransparencyModifier==0, "decoration filter hid the Retro shop")
	reset()
	flushNew()
	assert(prop.LocalTransparencyModifier==0 and prop.CanCollide, "campsite was not restored")
	assert(stale.CanCollide and trunk.CanCollide and not leaf.CanCollide and trunk.CastShadow)
end
local bees = node("Bees",workspace)
local particles = node("Particles",workspace)
local puff = node("PuffshroomSpores",particles,"ParticleEmitter")
local emitter = node("Dust",particles,"ParticleEmitter")
local tokens = node("Collectibles",workspace)
local honey = node("Honey",tokens,"Part")
node("FrontDecal",honey,"Decal").Texture="rbxassetid://1472135114"
local plain = node("Other",tokens,"Part")
local avatar = node("OtherPlayer",workspace)
local body = node("Head",avatar,"Part")
local targets = {
	bees=node("Bee",bees,"Part"), flowers=node("F",node("Flowers",workspace),"Part"),
	balloons=node("Ball",node("FieldBalloons",node("Balloons",workspace)),"Part"),
	dupedtokens=node("D",node("DupedTokens",node("Camera",workspace)),"Part"),
	blooms=node("B",node("PoppablePlants",node("Happenings",workspace)),"Part"),
	precise=node("Crosshair",particles,"Part"), stations=mark, tokens=plain, players=body,
}
-- Exercise the visual filters and the production membership feeds on the same objects.
do
	local state, tracked = {farmCore=farmCore}, {totems={},stickbugtext={}}
	-- INSERT FARM WORLD
	local icon=node("FrontDecal",targets.dupedtokens,"Decal")
	icon.Texture="rbxassetid://5877939956"
	local ring=node("AreaRing",particles,"Part")
	local flame=node("Flame",node("PlayerFlames",workspace),"Part")
	local born=tracked.dupeViews().smiley[targets.dupedtokens]
	local fireBorn=tracked.fireView()[flame]
	assert(born and fireBorn)
	local function verify()
		assert(tracked.particles("precise")[targets.precise])
		assert(tracked.particles("marks")[ring])
		assert(tracked.dupeViews().smiley[targets.dupedtokens]==born)
		assert(tracked.fireView()[flame]==fireBorn)
	end
	verify()
	for _,on in ipairs({true,false,true,false}) do
		selectEffects({["Precise Targets"]=true})
		for _,key in ipairs({"particles","dupedtokens","stations","textures"}) do toggle(key,on) end
		flushNew()
		assert(targets.precise.LocalTransparencyModifier==(on and 1 or 0))
		assert(targets.dupedtokens.LocalTransparencyModifier==(on and 1 or 0))
		verify()
	end
	tracked.closeWorld()
	remove(ring)
	remove(flame.Parent)
	remove(icon)
	reset()
end
toggle("players",true)
other.Character=avatar
other.CharacterAdded:fire(avatar)

assert(body.LocalTransparencyModifier==1)
reset()
for k in pairs(entries) do
	toggle(k,true)

	local live = connections
	toggle(k,true)

	assert(connections==live and c.snapshot().errors==0,k)
	if targets[k] then assert(targets[k].LocalTransparencyModifier==1,k) end
	if k=="main" then
		assert(not light.GlobalShadows and water.WaterWaveSize==0 and quality.QualityLevel==1)
		light.Brightness=2
		light.Changed:fire("TimeOfDay")
		assert(light.Brightness==2)
		light.Changed:fire("Brightness")
		assert(light.Brightness==0)
	elseif k=="particles" then assert(not emitter.Enabled and puff.Enabled)
	elseif k=="bssui" then
		assert(not bss.Enabled)
		state.rewardOpen=true
		state.refreshBss()
		assert(bss.Enabled and cfg.antilag.bssui)
		state.rewardOpen=false
		state.refreshBss()
		assert(not bss.Enabled)
		state.combatRun={stickDialog=true}
		state.refreshBss()
		assert(bss.Enabled and cfg.antilag.bssui and not state.rewardOpen)
		state.combatRun=nil
		state.refreshBss()
		assert(not bss.Enabled)
	elseif k=="norender" then assert(not rendering and frames==1)
	elseif k=="textures" then assert(not mesh.CastShadow) end
	toggle(k,false)

	if targets[k] then assert(targets[k].LocalTransparencyModifier==0,k) end
	assert(light.Brightness==3 and light.GlobalShadows and quality.QualityLevel==7 and water.WaterWaveSize==1)
	assert(bss.Enabled and rendering and foreign.alive and frames==0 and emitter.Enabled)
	assert(connections==1 and c.snapshot().saved==0,k)
end
toggle("tokens",true)
toggle("honeytokens",true)

assert(honey.LocalTransparencyModifier==1 and plain.LocalTransparencyModifier==0)
local addedHoney = node("New",tokens,"Part")
node("FrontDecal",addedHoney,"Decal").Texture="rbxassetid://1472135114"
flushNew()
assert(addedHoney.LocalTransparencyModifier==1)
toggle("honeytokens",false)
assert(plain.LocalTransparencyModifier==1)
reset()
toggle("honeytokens",true)
assert(honey.LocalTransparencyModifier==0 and connections==1)
local second = node("Second",tokens,"Part")
node("FrontDecal",second,"Decal").Texture="asset://2028574353"
toggle("tokens",true)
-- 2028574353 is Treat. Honey-only mode must leave it visible.
assert(second.LocalTransparencyModifier==0 and plain.LocalTransparencyModifier==0 and honey.LocalTransparencyModifier==1)
toggle("treattokens",true)
assert(second.LocalTransparencyModifier==1 and honey.LocalTransparencyModifier==1 and plain.LocalTransparencyModifier==0)
toggle("honeytokens",false)
assert(second.LocalTransparencyModifier==1 and honey.LocalTransparencyModifier==0 and plain.LocalTransparencyModifier==0)
local newTreat = node("NewTreat",tokens,"Part")
node("FrontDecal",newTreat,"Decal").Texture="rbxassetid://2028574353"
flushNew()
assert(newTreat.LocalTransparencyModifier==1)
toggle("tokens",false)
assert(newTreat.LocalTransparencyModifier==0)
assert(second.LocalTransparencyModifier==0 and honey.LocalTransparencyModifier==0)
reset()

local effects = {
	["Precise Targets"]=targets.precise, ["Combo Coconuts"]=node("ComboCoconut",particles,"Part"),
	Coconuts=node("Coconut",particles,"Part"), Bubbles=node("Bubble",particles,"Part"),
	Showers=node("Star",particles,"MeshPart"), ["Star Saw"]=node("Star",particles,"MeshPart"),
}
effects.Showers.MeshId="rbxassetid://516032652"
effects["Star Saw"].MeshId="http://www.roblox.com/asset/?id=120647846"
local unknown=node("Star",particles,"MeshPart")
unknown.MeshId="asset://123"
local trail=node("Trail",effects.Bubbles,"Trail")
local sparkle=node("Sparkles",effects.Showers,"Sparkles")
local marker=node("StarShowerMarker",particles,"Part")
local hostile=node("WarningDisk",particles,"Part")
hostile.Size, hostile.Color={X=18},"red"
toggle("particles",true)
for name in pairs(effects) do
	selectEffects({[name]=true})
	local scans=c.snapshot().scans
	selectEffects({[name]=true})
	assert(scans==c.snapshot().scans)
	for key,obj in pairs(effects) do
		assert(obj.LocalTransparencyModifier==(key==name and 1 or 0),key)
	end
	assert(hostile.LocalTransparencyModifier==0 and unknown.LocalTransparencyModifier==0 and emitter.Enabled)
	assert(trail.Enabled==(name~="Bubbles") and sparkle.Enabled==(name~="Showers"))
	assert(marker.LocalTransparencyModifier==(name=="Showers" and 1 or 0))
end
selectEffects({["Other Effects"]=true})
assert(not emitter.Enabled and trail.Enabled)
selectEffects({})
assert(connections==1 and c.snapshot().waiting==0 and emitter.Enabled)
selectEffects({Bubbles=true})
local late=node("Bubble",particles,"Part")
selectEffects({Coconuts=true})
local friendly=node("WarningDisk",particles,"Part")
friendly.Size, friendly.Color={X=18},"50,255,50"
flushNew()
assert(late.LocalTransparencyModifier==0 and friendly.LocalTransparencyModifier==1)
selectEffects({Bubbles=true})
assert(late.LocalTransparencyModifier==1 and friendly.LocalTransparencyModifier==0)
remove(late)
assert(late.LocalTransparencyModifier==0)
reset()
for _=1,100 do
	toggle("main",true)
	toggle("main",false)
	toggle("bees",true)
	toggle("bees",false)
	toggle("bees",true)

	local bee = node("Late",bees,"Part")

	assert(bee.LocalTransparencyModifier==1)
	remove(bee)
	assert(bee.LocalTransparencyModifier==0)
	toggle("bees",false)

	light.Changed.last("Brightness")
	bees.DescendantAdded.last(bee)
	assert(light.Brightness==3 and connections==1)
end
light.Changed.fail=true
toggle("main",true)
assert(not entries.main.value and light.Brightness==3 and quality.QualityLevel==7)
light.Changed.fail=false
failRender=true
toggle("norender",true)
assert(not entries.norender.value and frames==0 and rendering)
failRender=false
bees.DescendantRemoving.fail=true
toggle("bees",true)
assert(not entries.bees.value and connections==1)
bees.DescendantRemoving.fail=false
remove(bees)
toggle("bees",true)
add(workspace, bees)

assert(targets.bees.LocalTransparencyModifier==1)
remove(bees)

assert(targets.bees.LocalTransparencyModifier==0)
add(workspace, bees)

assert(targets.bees.LocalTransparencyModifier==1)
reset()
local recommended = buttons["Enable Recommended"]
recommended()

local live = connections
recommended()
assert(connections==live and not cfg.antilag.decorations)
assert(services.restart())

assert(connections==live and not emitter.Enabled)
reset()
print("Visual controls, presets, rollback, stale callbacks, 100 cycles OK")

local batch = {}
for i=1,10000 do batch[i]=node("M",map,"MeshPart") end
-- Same synthetic tree for both passes. Original ignores MeshPart, so mix in regular parts.
for i=1,5000 do batch[i].ClassName="Part" end
do
	local world = {GetDescendants=function() return table.clone(batch) end}
	local function old(workspace)
		-- BASELINE LOOP
	end
	local start = os.clock()
	old(world)
	local elapsed = (os.clock()-start)*1000
	if batch[1].Material=="Plastic" then
		assert(batch[5001].Material=="Grass")
		print(string.format("baseline synthetic 10k single pass %.3f ms, 5000 changed",elapsed))
		for _, obj in ipairs(batch) do obj.Material="Grass" obj.Reflectance=0.25 end
	end
end
local function run()
	local before = c.snapshot()
	local t, mem = os.clock(), gcinfo()
	toggle("textures",true)

	local m = c.snapshot()
	print(string.format("10k mixed apply %.3f ms, visits %d, peak %.3f ms, resources %d, heap delta %.1f KiB, scans %d",
		(os.clock()-t)*1000,m.visited-before.visited,m.peak*1000,m.live,gcinfo()-mem,m.scans-before.scans))
	for _, obj in ipairs(batch) do assert(not obj.CastShadow and obj.Material=="Grass") end
	reset()
end
run()
for _=1,2 do
	toggle("textures",true)
	assert(not batch[#batch].CastShadow)
	toggle("textures",false)
	assert(batch[#batch].CastShadow)
end
local flowers = targets.flowers.Parent
for i=2,30673 do node("F",flowers,"MeshPart") end
do
	-- Other Effects outside Particles only needs emitters and trails.
	local visits=0
	local probe=flowers.children[1]
	function probe:IsDescendantOf(root)
		visits+=1
		return methods.IsDescendantOf(self,root)
	end
	local plume=node("Test",probe,"ParticleEmitter")
	selectEffects({["Other Effects"]=true})
	toggle("particles",true)
	local tail=node("Trail",probe,"Trail")
	flushNew()
	assert(not plume.Enabled and not tail.Enabled)
	assert(visits==0,"particle filter inspected ordinary flower geometry")
	local metrics=c.snapshot()
	assert(metrics.peakKey and metrics.peakSize and metrics.scans>0)
	toggle("particles",false)
	assert(plume.Enabled and tail.Enabled)
	remove(tail)
	remove(plume)
	probe.IsDescendantOf=nil
	reset()
end
local start = os.clock()
recommended()
local elapsed = (os.clock()-start)*1000
for _, flower in ipairs(flowers.children) do assert(flower.LocalTransparencyModifier==1) end
assert(not batch[#batch].CastShadow)
print(string.format("Recommended: 30673 flowers + 10000 parts in %.3f ms, no heartbeat",elapsed))
local scans = c.snapshot().scans
recommended()
assert(c.snapshot().scans == scans)
local fresh = node("new flower",flowers,"MeshPart")
assert(fresh.LocalTransparencyModifier==1 and c.snapshot().scans==scans)
toggle("flowers",false)
for _, flower in ipairs(flowers.children) do assert(flower.LocalTransparencyModifier==0) end
-- Profile switching: cfg is replaced, then K.refresh sync and the ordinary
-- control Sync calls are the only operations K.switch performs for Anti Lag.
do
	reset()
	local function applyProfile(values)
		table.clear(cfg.antilag)
		for k,v in pairs(values) do cfg.antilag[k]=v end
		K.refresh[1]()
		for _,h in pairs(entries) do if h.Sync then h.Sync() end end
	end
	local bright = { tokens=true, bees=true, players=true, main=true }
	local textures = { textures=true, flowers=true }
	applyProfile(bright)
	local brightConnections = connections
	assert(targets.tokens.LocalTransparencyModifier==1 and targets.bees.LocalTransparencyModifier==1,"profile tokens/bees")
	assert(body.LocalTransparencyModifier==1,"profile players")
	assert(not light.GlobalShadows and light.Brightness==0 and water.WaterWaveSize==0 and quality.QualityLevel==1,"profile main")
	assert(c.snapshot().errors==0,"profile bright errors")
	applyProfile(bright)
	assert(connections==brightConnections and c.snapshot().errors==0,"profile bright repeat")
	applyProfile(textures)
	local textureConnections = connections
	assert(targets.tokens.LocalTransparencyModifier==0 and targets.bees.LocalTransparencyModifier==0,"profile restore targets")
	assert(body.LocalTransparencyModifier==0,"profile restore players")
	assert(light.GlobalShadows and light.Brightness==3 and water.WaterWaveSize==1 and quality.QualityLevel==7,"profile restore main")
	assert(not mesh.CastShadow and targets.flowers.LocalTransparencyModifier==1,"profile textures/flowers")
	assert(c.snapshot().errors==0,"profile textures errors")
	local cheap = { bees=true }
	applyProfile(cheap)
	local cheapConnections = connections
	for i=1,50 do
		applyProfile(i%2==0 and bright or cheap)
		assert(targets.bees.LocalTransparencyModifier==1,"cycle bees "..i)
		assert((targets.tokens.LocalTransparencyModifier==1) == (i%2==0),"cycle tokens "..i)
		assert((body.LocalTransparencyModifier==1) == (i%2==0),"cycle players "..i)
		assert(connections==(i%2==0 and brightConnections or cheapConnections),"cycle connections "..i)
		assert(c.snapshot().errors==0,"cycle errors "..i)
	end
	reset()
end
toggle("norender",true)
toggle("flowers",true)
assert(services.destroy())
for _, flower in ipairs(flowers.children) do assert(flower.LocalTransparencyModifier==0) end
for _, n in ipairs(batch) do assert(n.CastShadow and n.Material=="Grass") end
assert(rendering and frames==0 and connections==0 and c.snapshot().saved==0 and light.Brightness==3)
print("Immediate apply, rollback, destroy, zero residual resources OK")

do
	local old=migrate({particles=false,precise=true})
	assert(old.particles and old.hiddenparticles["Precise Targets"] and not old.hiddenparticles["Other Effects"])
	local cosmetic=migrate({particles=true,precise=false})
	assert(cosmetic.hiddenparticles["Other Effects"] and not cosmetic.hiddenparticles["Precise Targets"])
	assert(not next(migrate({particles=true,precise=true,hiddenparticles={}}).hiddenparticles))
	local source = {enabled=false, child=true, items={A=true}}
	local api=Bridge({SettingsRegistry=Settings.Registry, AssetProvider={new=function() return {} end}}, {save=noop}, {}, Views)
	local folder=api.AddTab("Debug").AddFolder("Anti Lag")
	local main=folder.AddSwitch("Main",nil,source,"enabled")
	local child=folder.AddSwitch("Child",nil,source,"child",{ParentSwitch=main})
	local list=folder.AddDropdown("List",{"A"},nil,nil,source,"items",{Multiple=true,ParentSwitch=child})
	assert(not child.IsVisible() and not list.IsVisible())
	main.Set(true)
	assert(list.IsVisible() and folder.rows[3].depth==2)
	local after=folder.AddSwitch("After",nil,nil,nil)
	main.Set(false)
	local view={rows={},width=500,height=300}
	local animated=0
	folder.build({glass=noop,Scroll=function() return {} end,box=function(p,parent) return {Parent=parent} end,
		animate=function(_,obj,props,t)
			if t=="Normal" then animated+=1 end
			for k,value in props do obj[k]=value end
		end,
		Setting=function(_,parent,id,x,y,width)
			assert(x+width==466)
			return {Parent=parent,x=x,y=y}
		end}, view)
	assert(view.rows[main.id].x==0 and view.rows[child.id].x==24 and view.rows[list.id].x==48)
	api.window={current=view,cache={["1/1"]=view}}
	local clip=view.rows[child.id].Parent.Parent
	local tail=view.rows[after.id].Parent
	assert(clip.Size[2]==0 and not clip.Interactable and tail.Position[2]==48)
	for _=1,10 do
		main.Set(true)
		assert(clip.Size[2]==48 and clip.Interactable and tail.Position[2]==144)
		main.Set(false)
		assert(clip.Size[2]==0 and tail.Position[2]==48)
	end
	assert(animated>0)
	main.Set(true)
	child.SetVisible(false)
	main.Set(false)
	main.Set(true)
	assert(not list.IsVisible())
	child.SetVisible(true)
	assert(list.IsVisible() and list.Get().A)
	source.enabled=false
	main.Sync()
	assert(not list.IsVisible() and api.registry.defs[list.id].hidden)
	assert(not pcall(folder.AddSwitch,"Invalid",nil,nil,nil,{ParentSwitch=list}))
	print("Nested switches, multiselect, profile migration and category isolation OK")
end
