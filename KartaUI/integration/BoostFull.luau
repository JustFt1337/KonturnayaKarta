-- Standalone live session. No farm, profile or account adapter.
local function mountFull(player,pg,gui,storage,env)
	local function module(name,folder)
		local obj=storage:FindFirstChild(name) or (folder and folder:FindFirstChild(name))
		if not obj then return end
		local ok,value=pcall(require,obj)
		if ok then return value end
	end
	local client=storage:FindFirstChild("Client")
	local system=client and client:FindFirstChild("Systems")
	local cache=module("ClientStatCache",system)
	local shared=storage:FindFirstChild("Shared")
	local network=shared and shared:FindFirstChild("Network")
	local events=network and network:FindFirstChild("Events")
	local clientEvents
	if events and events:IsA("ModuleScript") then
		local ok,lib=pcall(require,events)
		if ok then clientEvents=lib end
	end
	local assets={}
	local function register(_,key,id) assets["item/"..key]={id=id} end
	-- ITEM ICONS
	local function fieldAt(pos)
		local zones=workspace:FindFirstChild("FlowerZones")
		if not zones or not pos then return end
		local params=RaycastParams.new()
		params.FilterType=Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances={zones}
		local hit=workspace:Raycast(pos-Vector3.new(0,35,0),Vector3.new(0,50,0),params)
		return hit and hit.Instance.Parent==zones and hit.Instance or nil
	end
	local function screen() return pg:FindFirstChild("ScreenGui") end
	local function grids()
		local hud=screen()
		local list={}
		if hud then
			for _,v in hud:GetChildren() do
				if v.Name=="TileGrid" then table.insert(list,v) end
			end
		end
		table.sort(list,function(a,b) return a.AbsolutePosition.Y<b.AbsolutePosition.Y end)
		return list[1],list[3] or list[2]
	end
	local state={}
	-- SCORCH CORE
	local analytics=state.scorchAnalytics
	local bears={["Brown Bear Morph"]="1472425802",["Panda Bear Morph"]="1472580249",
		["Polar Bear Morph"]="1472532912",["Mother Bear Morph"]="2032949183",
		["Black Bear Morph"]="1472491940",["Science Bear Morph"]="1489734171",["Gummy Bear Morph"]="1837410537"}
	function analytics.read()
		local pos=env.position()
		local field=fieldAt(pos)
		local grid,passives=grids()
		local stats=player:FindFirstChild("CoreStats")
		local honey=stats and stats:FindFirstChild("Honey")
		local p=stats and stats:FindFirstChild("Pollen")
		local cap=stats and stats:FindFirstChild("Capacity")
		local frame={t=os.clock(),character=player.Character,field=field and field.Name,
			counters=analytics.counters(passives),honey=honey and honey.Value,
			full=p and cap and cap.Value>0 and p.Value>=cap.Value,objects={},x=pos and pos.X,z=pos and pos.Z}
		if not grid or not grid.Visible or not honey then return frame end
		frame.active=false
		for _,tile in grid:GetChildren() do
			local bg=tile:FindFirstChild("BG")
			local icon=bg and bg:FindFirstChild("Icon")
			local label=bg and bg:FindFirstChild("Text")
			if icon and label and tile.Visible and bg.Visible and label.Visible and icon.Visible and icon.ImageTransparency<1
				and icon.Image:match("%d+")=="5101329167" then
				frame.active=true
				frame.raw=label.Text
				break
			end
		end
		return frame
	end
	env.analytics=analytics
	env.grid=grids
	env.precision=function()
		local grid=grids()
		if not grid or not grid.Visible then return end
		for _,tile in grid:GetChildren() do
			local bg=tile:FindFirstChild("BG")
			local icon=bg and bg:FindFirstChild("Icon")
			if icon and tile.Visible and bg.Visible and icon.Visible and icon.Image:match("%d+")=="8172818074" then
				local text=bg:FindFirstChild("Text")
				return {stacks=text and tonumber(text.Text:match("%d+")) or 1}
			end
		end
	end
	env.bearId=function(name) return bears[name] end
	env.alerts=function() local hud=screen() return hud and hud:FindFirstChild("Alerts") end
	env.fieldAt=fieldAt
	env.field=function() return fieldAt(env.position()) end
	env.charges=function() local _,passives=grids() return analytics.counters(passives) end
	env.percent=function()
		local stats=player:FindFirstChild("CoreStats")
		local pollen=stats and stats:FindFirstChild("Pollen")
		local cap=stats and stats:FindFirstChild("Capacity")
		if pollen and cap and cap.Value>0 then return 100*pollen.Value/cap.Value,cap.Value end
	end
	env.tools,env.requireTile=Tools,true
	env.screen=screen
	env.standalone=true
	env.gameBar=function() local hud=screen() return hud and hud:FindFirstChild("PlayerActivesGui") end
	env.otherStars=function()
		local grid=grids()
		local pop,gummy=false,false
		if grid then
			for _,tile in grid:GetChildren() do
				local bg=tile:FindFirstChild("BG")
				local icon=bg and bg:FindFirstChild("Icon")
				if icon and tile.Visible and bg.Visible and icon.Visible and icon.ImageTransparency<1 then
					local id=icon.Image:match("%d+")
					pop=pop or id=="5101328809"
					gummy=gummy or id=="5101329457"
				end
			end
		end
		return pop,gummy
	end
	env.manual=function()
		local c=player.Character
		local human=c and c:FindFirstChildOfClass("Humanoid")
		if gui.Parent and human and human.Health>0 then return c,env.field() end
	end
	env.inventory=function(selected)
		local data
		if cache then
			local ok,value=pcall(cache.Peek or cache.Get,cache)
			if ok then data=value end
		end
		if not data or not data.Eggs then return nil end
		local times=data.PlayerActiveTimes or {}
		local counts={}
		for _,name in selected do
			local key=name:gsub(" ","")
			local eggs=data.Eggs or {}
			counts[name]=eggs[key] or eggs[name] or 0
		end
		return counts,times,data.Settings and data.Settings.PlayerActivesBar or {},times
	end
	env.use=function(name)
		if not assets["item/"..name] or not gui.Parent then return false end
		local legacy=storage:FindFirstChild("Events")
		local command=legacy and legacy:FindFirstChild("PlayerActivesCommand")
		if command and command:IsA("RemoteEvent") then
			command:FireServer({Name=name})
			return true
		end
		-- Same arguments as PlayerActives.ClientActivate, without playing local effects.
		if clientEvents and clientEvents.ClientCall then
			clientEvents.ClientCall("PlayerActivesCommand",name,(name:gsub(" ","")))
			return true
		end
		return false
	end
	local function money(value)
		for _,suffix in {"","K","M","B","T","Qa","Qi"} do
			if math.abs(value)<1000 or suffix=="Qi" then return string.format("%.2f",value):gsub("%.?0+$","")..suffix end
			value/=1000
		end
	end
	local settings={enabled=true,tracker=true,pink=true,smile=true,buffs=true,cards=true,tokens=true,
		hotbar=true,lineup=true,overfill=true,lineAlert=true,notifications=true,
		tokenField=false,field=true,tokenFocus=true,tokenMelody=true,tokenInferno=true,
		warnPrecision=true,endingPrecision=3,["endingRed Petal"]=1,["missingPink Petal"]=2}
	local api={env={store={prefs={boostHelperV1=settings},queue=function() end},format=money}}
	Host(api,{})
	Boost(api,env)
	-- CreateApp may render its first section synchronously during resize.
	local function build(app,view)
		if not app.SetHudScale then return end
		api.window=app
		api.boost.start()
		api.BoostPage(app,view)
	end
	local pages={{name="Boost",icon="Home",sections={{name="Boost Helper",build=build}}}}
	local w=UI:CreateApp({Assets=UI.AssetProvider.new(assets),ScreenGui=gui,Theme="Amethyst",Pages=pages,UseBlur=false})
	api.window=w
	api.boost.start()
	w:Show(1,1,true)
	-- Starting folded can cancel the first section's entrance tween.
	w:Minimize(true,true)
	w.current.frame.GroupTransparency=0
	local menu=w:box(gui,0,0,193,32)
	menu.Position=UDim2.new(1,-205,0,64)
	menu.ZIndex=8
	w:Action(menu,"Boost Helper",0,0,121,function() w:Minimize(not w.minimized) end,true,32)
	w:Action(menu,"Exit",125,0,68,function() w:Destroy() end,false,32)
	return gui
end
