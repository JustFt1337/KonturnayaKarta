-- Uses the same HUD, Scorch and mock scene as BoostHelper.luau.
do
	local signals={}
	local feed=true
	local currentCamera={}
	local guiRoot=node("Folder")
	local gameAlerts=root({})
	local clock=100
	local function vector(x)
		return setmetatable({X=x},{__sub=function(a,b) return {Magnitude=math.abs(a.X-b.X)} end})
	end
	local Vector3={new=point}
	local function typeof(x)
		return type(x)=="table" and x.X and "Vector3" or type(x)
	end
	local function signalFor(k)
		if not feed and k=="ServerItemPackEvent" then return end
		if not signals[k] then signals[k]=signal() end
		return signals[k]
	end
	local function fire(k,...)
		assert(signals[k] and signals[k].fn,k)
		signals[k].fn(...)
	end
	local buffsGrid=folder({})
	local tiles={}
	function buffsGrid:GetChildren() return tiles end
	local UDim={new=point}
	local TweenInfo={new=function(...) return {...} end}
	local Enum=setmetatable({EasingStyle={Sine=1},EasingDirection={InOut=1}},{__index=Enum})
	local swing
	local game={GetService=function(_,service)
		assert(service=="TweenService")
		return {Create=function(_,obj,info,goal)
			assert(obj.Image=="rbxassetid://15482489782" and obj.Rotation==-7 and goal.Rotation==4)
			assert(info[1]==0.8 and info[4]==-1 and info[5])
			swing=obj
			return {Play=function() end,Cancel=function() end,Destroy=function() swing=nil end}
		end}
	end}
	local extras=(function()
-- EXTRAS SOURCE
	end)()
	gui.Enabled=true
	w.colors={Accent=1,Text=2}
	function w:rim(p) return node("UIStroke",p) end
	local newInstance=Instance.new
	function Instance.new(kind)
		local x=newInstance(kind)
		x.children={}
		return x
	end
	env.extras=extras testExtras=extras
	for name,expected in {Focus="28ff09",Melody="f0f0f0",Precision="8f4eb4"} do
		local fill,tint=extras.tileStyle(name)
		assert(fill==expected and tint=="141414")
	end
	assert(extras.tileStyle("Bear Morph","1837410537")=="f281ff")
	env.camera=function() return currentCamera end
	env.bearId=function() return nil end
	env.clock=function() return clock end
	env.time=function(dupe) return clock+(dupe and 0 or 100000) end
	env.position=function() return vector(0) end
	env.signal=signalFor
	env.playerGui=guiRoot
	env.alerts=function() return gameAlerts end
	env.dispatch=function(fn,...) fn(...) end
	env.grid=function() return buffsGrid end
	local function token(x,id,key)
		local item=part("C",x)
		item.Position=vector(x)
		item.FrontDecal={Texture="rbxassetid://"..id,Color3=1}
		item.GetAttribute=function() return key end
		item.Parent=true
		return item
	end
	local smile=token(20.1,"5877939956")
	local normal=token(8,"1472256444","abc")
	normal.Color=color("8DE4F3")
	local orphan=token(2,"2000457501")
	currentCamera.DupedTokens=root({smile})
	currentCamera.FindFirstChild=child
	workspace.Collectibles=root({normal,orphan})
	local function board(obj)
		for _,b in created do
			if b.Parent==guiRoot and b.Adornee==obj then return b end
		end
	end
	local function tileFor(id,text,hex)
		local t=tile(id,text)
		t.BG.Icon.ImageColor3=color(hex or "FFFFFF")
		t.BG.Bar={Visible=true,Size={Y={Scale=0.5}}}
		table.insert(tiles,t)
		return t
	end
	local mark=tileFor("8173559749","x1")
	local precision=tileFor("8172818074","x10")
	local pink=tileFor("79506050397237","x90","FF82C9")
	local red=tileFor("79506050397237","x60","F92222")
	tileFor("79506050397237","x99","0000FF")
	store.prefs.boostHelperV1={enabled=true,tokens=true,front=false,radius=80,lift=4.5,tracker=false,pink=false,limit=3}
	env.fieldIcons={["3835712489"]="Pepper Patch"}
	api.env.tokenCatalog={Honey={id="1952683491",texture="1472135114",category="resource"}}
	install(api,env)
	assert(not extras.category("Tokens","Honey"))
	assert(extras.category("Buffs","Pepper Patch")=="Fields")
	assert(extras.category("Buffs","Super Smoothie")=="Materials")
	assert(extras.category("Buffs","Blue Petal")=="Blooms")
	api.boost.start()
	api.BoostPage(w,{host=gui,width=340})
	local function step()
		tick()
		assert(not api.boost.tokensError and not api.boost.feedError and not api.boost.smileyError and not api.boost.buffsError)
	end
	fire("DupedTokenCreate",{ID=9,Pos=vector(19.9),Icon="5877939956",EndTime=108})
	fire("CollectibleEvent","SpawnMany",{{ID="abc",Icon="1472256444",SpawnTime=100098,Dur=12}})
	step()
	for _,distance in {200,201,2} do
		orphan.Position=vector(distance)
		step()
		assert((board(orphan)~=nil)==(distance<=200),"legacy radius upgrade")
	end
	assert(board(smile).AlwaysOnTop and board(smile).MaxDistance==math.huge)
	assert(state.stop and board(smile) and contains(board(smile),"8.0s"),"match across spatial cells")
	fire("DupedTokenCreate",{ID=10,Pos=vector(20.2),Icon="5877939956",EndTime=103})
	step()
	assert(board(smile) and not contains(board(smile),"8.0s") and not contains(board(smile),"3.0s"),"ambiguous timer")
	fire("DupedTokenCreate",{ID=10,Pos=vector(40),Icon="5877939956",EndTime=103})
	step()
	assert(contains(board(normal),"10.0s") and board(orphan))
	assert(board(normal).children[1].BackgroundColor3==normal.Color)
	assert(board(normal).StudsOffsetWorldSpace.Y==6)
	heartbeat.fn(0.04)
	assert(contains(board(normal),"10.0s") and contains(h.buffs.live,"30.0s"))
	heartbeat.fn(0.061)
	assert(contains(board(normal),"9.9s") and contains(h.buffs.live,"29.9s"))
	step()
	assert(contains(h.buffs.live,"30.0s") and not contains(h.buffs.live,"10/10 · +20% super-crit chance"))
	assert(contains(h.buffs.live,"Pink Petal") and contains(h.buffs.live,"Red Petal"))
	fire("ServerBuffEvent","Apply","Precision",90+100000,50,10)
	step()
	assert(contains(h.buffs.live,"40.0s"))
	-- The server clock and GUI may repeat the last reading while local time advances.
	env.clock=function() return clock+0.25 end
	step()
	assert(contains(h.buffs.live,"39.8s") and not contains(h.buffs.live,"40.0s"))
	env.clock=function() return clock end
	buttons.Buffs()
	for _,name in {"Blue Petal","Super Smoothie","Pepper Patch"} do
		assert(selectRow[name],name)
	end
	buttons["↓"]()
	assert(store.prefs.boostHelperV1.orderPrecision==2 and store.prefs.boostHelperV1["orderPrecise Mark"]==1)
	buttons["↑"]()
	for i=1,4 do buttons["Card if missing"]() end
	assert(store.prefs.boostHelperV1.missingPrecision==4)
	buttons["Card if missing"]()
	assert(store.prefs.boostHelperV1.missingPrecision==0)
	controls["Notify before expiry"](true)
	controls["Lead seconds"](1)
	assert(store.prefs.boostHelperV1.leadPrecision==50,"slider must use measured duration")
	step()
	assert(h.expiryAlert.visible and contains(h.expiryAlert.live,"Precision"))
	local expiry=h.expiryAlert.timeout
	step()
	assert(h.expiryAlert.timeout==expiry,"do not repeat")
	controls["Lead seconds"](0)
	step()
	fire("ServerBuffEvent","Apply","Precision",100049.5,51,10)
	step()
	assert(expiry.cancelled and contains(h.expiryAlert.live,"Expires in 0.5s"))
	fire("ServerBuffEvent","Apply","Precision",100100,60,10)
	step()
	assert(not h.expiryAlert.visible or contains(h.expiryAlert.live,"Refreshed"))
	controls["Notify before expiry"](false)
	fire("ServerBuffEvent","Apply","Precision",90+100000,50,10)
	controls["Movable buff cards"](true)
	step()
	local function card(name)
		for _,f in w.hudLayer.children do if f.Name=="boost.card."..name then return f end end
	end
	assert(card("Precision").Visible and contains(card("Precision"),"40.0s") and not h.buffs.visible)
	assert(not card("Focus").Visible)
	assert(contains(card("Precise Mark"),"1/3"))
	selectRow["Precise Mark"]()
	buttons["Card if missing"]()
	buttons["Card if missing"]()
	assert(store.prefs.boostHelperV1["missingPrecise Mark"]==2)
	mark.BG.Text.Text="x0"
	step()
	assert(card("Precise Mark").Visible and contains(card("Precise Mark"),"0/3") and swing and swing.Visible)
	mark.BG.Text.Text="x3"
	step()
	assert(contains(card("Precise Mark"),"3/3") and not swing)
	selectRow.Precision()
	selectRow.Focus()
	for i=1,4 do buttons["Card if missing"]() end
	step()
	assert(card("Focus").Visible and contains(card("Focus"),"None"))
	assert(w:ConfigurePositions())
	assert(card("Precision").Visible and not h.buffs.frame.Visible)
	w:FinishPositions(false)
	controls["Movable buff cards"](false)
	step()
	assert(not card("Precision").Visible and h.buffs.visible)
	selectRow["Pink Petal"]()
	controls.Enabled(false)
	precision.Visible=false
	step()
	assert(not contains(h.buffs.live,"Pink Petal") and not contains(h.buffs.live,"Precision"))
	assert(contains(h.buffs.live,"Red Petal"))
	buttons.Tokens()
	controls["Maximum icons"](1)
	step()
	assert(board(smile) and not board(normal))
	controls["Maximum icons"](3)
	step()
	assert(board(normal) and board(smile))
	fire("DupedTokenDestroy",9,true)
	fire("DupedTokenDestroy",9,true)
	fire("CollectibleEvent","Collect",{ID="abc"})
	assert(not board(normal) and not board(smile),"hide on event before next tick")
	fire("ServerItemPackEvent","GiveBatch",{{Category="Honey",Source="Smile Token",Amount=1200},
		{C="Honey",V="Smiley",A=301},{C="Pollen",S="Smile Token",A=1500},{C="Honey",S="Token Link",A=54321}})
	step()
	assert(not board(normal) and not board(smile))
	assert(contains(h.smiley.live,"2 payouts  ·  1501") and contains(h.smiley.live,"1 activated  ·  events"))
	assert(not h.smileyAlert.visible and not gameAlerts.ChildAdded.fn)
	fire("CollectibleEvent","Spawn",{ID="abc",Icon="1472256444",SpawnTime=100098,Dur=3})
	step()
	assert(board(normal) and contains(board(normal),"1.0s"))
	clock=102
	step()
	assert(not board(normal))
	local old=currentCamera.DupedTokens
	currentCamera={FindFirstChild=child,DupedTokens=root({})}
	step()
	assert(not old.ChildAdded.fn)
	feed=false
	step()
	assert(not signals.ServerItemPackEvent.fn and gameAlerts.ChildAdded.fn)
	local function message(s)
		gameAlerts.ChildAdded.fn({IsA=function() return true end,Text=s})
	end
	message("+1,001 Honey (from Smile Token)")
	message("+99 Honey (from Star Saw)")
	step()
	assert(contains(h.smiley.live,"3 payouts  ·  2502"))
	assert(w:ConfigurePositions())
	step()
	assert(not board(orphan))
	w:FinishPositions(false)
	step()
	assert(board(orphan))
	-- No spawn event for tokens that predate the listener.
	orphan.Name="Collectible_777"
	fire("CollectibleEvent","CollectMany",{{ID=777},{ID=778}})
	assert(not board(orphan))
	clock+=3
	step()
	step()
	assert(not board(orphan),"pickup animation must not resurrect the board")
	orphan.Name="Collectible_779"
	step()
	assert(board(orphan),"pooled body can be reused")
	buttons.General()
	buttons["Clear logs"]()
	feed=true
	buttons["Hive: Red"]()
	buttons["Hive: Red"]()
	buttons.Trackers()
	controls["Show Gummy logs"](true)
	step()
	local aura=tileFor("5101329457","x12")
	step()
	localPlayer.CoreStats.Honey.Value+=500000
	step()
	aura.Visible=false
	step()
	fire("ServerItemPackEvent","GiveBatch",{{C="Honey",S="Honey Token",A=480},{C="Honey",S="Conversion",A=20000}})
	for i=1,4 do step() end
	assert(contains(h.scorch.live,"Collecting"))
	clock+=11
	step()
	assert(contains(h.scorch.live,"≈+480"))
	aura.Visible=true
	step()
	step()
	aura.Visible=false
	step()
	fire("ServerItemPackEvent","GiveBatch",{{C="Honey",S="Honey Token",A=999},{C="Honey",S="Gummy Star",A=632}})
	for i=1,4 do step() end
	clock+=11
	step()
	assert(contains(h.scorch.live,"+632"))
	buttons.General()
	assert(contains(h.smiley.live,"Waiting for Smiley"))
	local shared=token(1,"1472256444")
	shared.Color=color("8DE4F3")
	env.dupes=function() return {[shared]=true} end
	step()
	assert(board(shared),"shared token overlay")
	controls["Enable Boost Helper"](false)
	assert(not board(shared),"shared token survived shutdown")
	assert(not heartbeat.fn and not gameAlerts.ChildAdded.fn and not board(orphan))
	for _,s in signals do assert(not s.fn) end
	print("Boost Extras: both token clocks, filters, Smiley attribution, fallback, buffs, editor and teardown passed")
end
