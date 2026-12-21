-- Standalone preview entry. Only mock data and disposable interface objects.
local pg=game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local gui=Instance.new("ScreenGui")
gui.Name="KartaBoostPreview"
gui.ScreenInsets=Enum.ScreenInsets.None
gui.DisplayOrder=50
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
local function cleanup()
	local old=pg:FindFirstChild(gui.Name)
	if old then old:Destroy() end
end
local world=Instance.new("Folder")
local function gameBar()
	local screen=pg:FindFirstChild("ScreenGui")
	return screen and screen:FindFirstChild("PlayerActivesGui")
end
local assets={}
for k,id in {Stinger=2314214749,Gumdrops=1838129169,Coconut=3012679515,Snowflake=6087969886,["Jelly Beans"]=3080740120} do assets["item/"..k]={id="rbxassetid://"..id} end
local w
local ok, info = xpcall(function()
	cleanup()
	gui.ResetOnSpawn=false
	gui.Parent=pg
	local store = {prefs={},queue=function() end}
	local api = {env={store=store},pages={{name="Home",sections={{name="Overview",build=function() end}}}},registry=UI.SettingsRegistry.new(),Mount=function() end}
	local logger = {}
	Host(api,logger)

	local t=0
	local field={Name="Pepper Patch"}
	local function getFieldAt() return field end
	local analytics={}
	function analytics.new()
		local stars={}
		for i=1,4 do stars[i]={id=i,complete=true,honeyDelta=1e12*(15+i*3.5)} end
		return {data={stars=stars}}
	end
	function analytics.read()
		return {field=field.Name,counters={x=23,scorch=27},active=t%30<10}
	end
	function analytics.step(session,frame) session.data.live=frame end
	local function new(class,name,parent)
		local obj=Instance.new(class)
		obj.Name=name obj.Parent=parent
		return obj
	end
	local plants=new("Folder","PoppablePlants",new("Folder","Happenings",world))
	local particles=new("Folder","Particles",world)
	local plant=new("Model","Bloom",plants)
	new("Part","Stem",plant)
	local pink=Color3.fromRGB(255,130,201)
	local petal=new("Part","Petal",plant)
	petal.Color=pink
	local signal={}
	function signal:Connect(fn) self.fn=fn return {Disconnect=function() self.fn=nil end} end

	local container=new("Folder","PlayerGui",world)
	local camera=new("Camera","Camera",world)
	local dupes=new("Folder","DupedTokens",camera)
	local plain=new("Folder","Collectibles",world)
	local grid=new("Frame","Grid",world)
	local tile=new("Frame","Tile",grid)
	local bg=new("Frame","BG",tile)
	local icon=new("ImageLabel","Icon",bg)
	icon.Image="rbxassetid://8172818074"
	new("TextLabel","Text",bg).Text="x10"
	new("Frame","Bar",bg).Size=UDim2.fromScale(1,0.5)
	local part=new("Part","C",dupes)
	part.Position=Vector3.new(1,0,0)
	new("Decal","FrontDecal",part).Texture="rbxassetid://5877939956"
	local remote={}
	local function getRemote(key)
		if not remote[key] then remote[key]={Connect=signal.Connect} end
		return remote[key]
	end
	store.prefs.boostHelperV1={enabled=true,cards=true,dimCards=true,tokens=true,hotbar=true,Stinger=true,StingerStar=true,Gumdrops=true,Coconut=true,CoconutBag=80,Snowflake=true,["Jelly Beans"]=true}

	for _,v in {{"8173559749","x2"},{"1442859163","x10"},{"79506050397237","x13","f92222"},{"253828517","x1"},{"1629649299","x10"}} do
		local f=tile:Clone()
		f.BG.Icon.Image="rbxassetid://"..v[1]
		f.BG.Icon.ImageColor3=Color3.fromHex(v[3] or "ffffff")
		f.BG.Text.Text=v[2]
		f.Parent=grid
	end
	for _,k in {"Field Corruption","Dark Heat","Flame Heat","Baby Love","Inspire","Bear Morph","Honey Mark","Coconut Combo","Haste"} do store.prefs.boostHelperV1["buff"..k]=false end
	api.env.format=function(v) return string.format("%.1fT",v/1e12) end
	store.prefs.boostHudV1={
		["boost.smiley"]={x=0.99,y=0.20,scale=0.70},
		["boost.scorch"]={x=0.99,y=0.76,scale=0.70},
		["boost.lineup"]={x=0.01,y=0.80,scale=0.82},
		["boost.bag"]={x=0.01,y=0.94,scale=0.82},
		["boost.buffs"]={x=0.01,y=0.62,scale=0.82},
	}
	local stock={Stinger=42,Gumdrops=565,Coconut=117,Snowflake=98,["Jelly Beans"]=15}
	local times={Stinger=85,Coconut=99,Gumdrops=99,Snowflake=97,["Jelly Beans"]=90}
	for i,key in {"Precision","Precise Mark","Red Boost","Red Petal","Pink Petal","Focus","Melody"} do
		store.prefs.boostHudV1["boost.card."..key]={x=(10+(i-1)%4*69)/1180,y=(335+math.floor((i-1)/4)*80)/552,scale=0.74}
	end
	store.prefs.boostHudV1["boost.lineup"]={x=0.01,y=0.90,scale=0.74}
	store.prefs.boostHudV1["boost.bag"]={x=0.01,y=0.996,scale=0.74}
	Boost(api,{tools=Tools,gameBar=gameBar,manual=function() return world,field end,use=function(k)
		stock[k]-=1
		times[k]=100+t
		api.PushLog("Demo  ·  "..k.."  ×"..stock[k])
		return true
	end,
	charges=function() return {x=24,scorch=29} end,
	inventory=function() return stock,times,{"Gumdrops","nil","Stinger","Coconut","Snowflake","nil","Jelly Beans"} end,
	percent=function() return 82+math.floor(t%15),100 end,
	extras=Extra,camera=function() return camera end,playerGui=container,grid=function() return grid end,
		position=function() return Vector3.zero end,time=function() return t+100 end,
		signal=getRemote,dispatch=function(fn,...) return fn(...) end,alerts=function() end,
		field=getFieldAt,fieldAt=getFieldAt,analytics=analytics,heartbeat=signal,world=world,clock=function() return t end})
	Views.extend(api)
	assert(api.pages[1].sections[4].name=="Boost Helper")
	w = UI:CreateApp({Assets=UI.AssetProvider.new(assets),ScreenGui=gui, Registry=api.registry, Theme="Amethyst", Pages=api.pages,UseBlur=false})
	api.window=w
	api.boost.start()
	w:Show(1,4)

	local function pulse()
		t+=0.25
		if signal.fn then signal.fn(0.25) end
	end
	pulse()
	local sampleIcons={}
	local function demoSlots()
		local frames={}
		local root=gameBar()
		for _,img in sampleIcons do img.Visible=false end
		if not root or not root.Visible then return end
		for _,v in root:GetChildren() do
			if v.Name=="ProtoSlot" then table.insert(frames,v) end
		end
		table.sort(frames,function(a,b) return a.AbsolutePosition.X<b.AbsolutePosition.X end)
		for i,k in {"Gumdrops","nil","Stinger","Coconut","Snowflake","nil","Jelly Beans"} do
			local f=frames[i]
			if k~="nil" and f then
				local img=sampleIcons[i]
				if not img then
					img=Instance.new("ImageLabel")
					img.Image=assets["item/"..k].id
					img.BackgroundTransparency=1
					img.Parent=gui
					img.ZIndex=0
					sampleIcons[i]=img
				end
				img.Visible=not f:FindFirstChild("ProtoTile") and not w.editingHud
				local pos=f.AbsolutePosition-gui.AbsolutePosition
				img.Position=UDim2.fromOffset(pos.X+10,pos.Y+10)
				img.Size=UDim2.fromOffset(f.AbsoluteSize.X-20,f.AbsoluteSize.Y-20)
			end
		end
	end
	local heartbeat
	gui.Destroying:Once(function()
		if heartbeat then heartbeat:Disconnect() end
		world:Destroy()
	end)
	api.PushLog("Boost Helper  ·  DEMO  ·  Simulated items only")
	api.UpdateConsole(true,false,true)
	local menu=w:box(gui,0,0,276,32)
	menu.Position=UDim2.new(1,-286,0,62)
	menu.ZIndex=8
	w:Action(menu,"Demo · Boost",0,0,112,function()
		if w.minimized then w:Minimize(false) w:Show(1,4) else w:Minimize(true) end
	end,true,32)
	w:Action(menu,"Console",116,0,80,function() logger.toggle(not logger.visible) end,false,32)
	w:Action(menu,"Exit",200,0,76,function() w:Destroy() end,false,32)
	for i=1,4 do
		remote.ServerItemPackEvent.fn("GiveBatch",{{C="Honey",S="Smile Token",A=1e12*i*2.14}})
	end
	pulse()
	local launcher=gui:FindFirstChild("RestoreKarta")
	if launcher then launcher.Position=UDim2.fromScale(0.22,0.91) end
	w:Minimize(true,true)
	local elapsed=0
	heartbeat=RunService.Heartbeat:Connect(function(dt)
		if w.dead or not gui.Parent then heartbeat:Disconnect() return end
		elapsed+=dt
		if elapsed>=0.25 then
			elapsed=0
			demoSlots()
			pulse()
		end
	end)
	return gui
end,debug.traceback)
if not ok then gui:Destroy() world:Destroy() error(info,0) end
return info
