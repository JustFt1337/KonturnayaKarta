do
	local Tools=(function()
-- TOOLS SOURCE
	end)()
	local function passive(id,value,alpha)
		local function child(self,k) return self[k] end
		return {Visible=true,FindFirstChild=child,BG={Visible=true,FindFirstChild=child,
			Icon={Image="rbxassetid://"..id,Visible=true,ImageTransparency=alpha},
			Text={Visible=true,Text=value}}}
	end
	local grid={Name="TileGrid",GetChildren=function() return {
		passive("5101327864","28",0), passive("5101169717","75s",0.75),
		passive("5101328118","",0), passive("123","15",0),
	} end}
	local live=Tools.passiveTiles({GetChildren=function() return {{Name="Other"},grid} end})
	assert(live.Scorch.count==28 and not live["X-Flame"])
	assert(live["Pop Star"].cooldown and live["Pop Star"].raw=="1:15")
	assert(not live["Gummy Star"].cooldown and not live["Gummy Star"].count)
	local fields,o={},{}
	Tools.settings(fields)
	for _,s in fields do if s[2] then o[s[1]]=s[3] end end
	o.enabled,o.notifications,o.hotbar,o.lineAlert=true,true,true,true
	o.StingerLimit=2
	local now,pct,cap=10000,80,100
	local stock,times,confirmed={Stinger=4},{},{}
	local sent,notes={},{}
	local char,field={}, {Name="Pepper Patch"}
	local manual=true
	local charge={scorch=28,x=23}
	local function stepError(fn) fn() end
	local env={
		charges=function() return charge end,
		manual=function() if manual then return char,field end end,
		clock=function() return now end,time=function() return now end,
		percent=function() return pct,cap end,
		inventory=function() return stock,times,{},confirmed end,
		use=function(k) table.insert(sent,k) times[k]=now return true end,
		analytics={read=function() return {active=false} end},
	}
	function w:Thumbnail() end
	function w:Tooltip() end
	local saves=0
	local t=Tools.new(env,o,w,h,function(k) notes[k]=(notes[k] or 0)+1 end,function() saves+=1 end)
	local function pulse(dt)
		now+=dt or 0.5
		t.tick(stepError)
	end
	t.sync()
	pulse()
	assert(not h.hotbar.surface.Visible and not contains(h.hotbar.live,"Setup") and not contains(h.hotbar.live,"STOP"))
	assert(h.lineup.visible and h.hotbar.visible and h.bag.visible and #sent==0)
	assert(notes.lineAlert==1 and contains(h.lineup.live,"28/30"))
	pct=90
	pulse()
	assert(contains(h.bag.live,"+20.0%/s   ~0.5s to full") and notes.bagAlert==1)
	cap=200
	pulse()
	assert(not contains(h.bag.live,"+20.0%/s   ~0.5s to full") and notes.bagAlert==1 and notes.lineAlert==1)
	pct=40
	charge={}
	pulse()
	assert(not h.lineup.visible)
	manual=false
	t.toggle("Stinger")
	pulse()
	assert(#sent==0)
	manual=true
	t.toggle("Stinger")
	assert(h.hotbar.surface.Visible and contains(h.hotbar.live,"STOP"))
	times.Stinger=now
	pulse()
	assert(#sent==0)
	pulse(30)
	assert(#sent==1 and sent[1]=="Stinger")
	pulse(31)
	assert(#sent==1,"local command is not confirmation")
	t.toggle("Stinger")
	pulse()
	assert(#sent==2)
	confirmed.Stinger=now
	stock.Stinger=3
	pulse(31)
	assert(#sent==3)
	stock.Stinger=2
	pulse(31)
	assert(#sent==3)
	stock.Stinger=5
	pulse()
	assert(#sent==3,"attempt limit")
	t.stop()
	t.toggle("Stinger")
	stock.Stinger=0
	pulse()
	assert(#sent==3 and not t.running("Stinger"),"empty stock")
	stock.Stinger=4
	t.toggle("Stinger")
	stock.Stinger=4
	w.editingHud=true
	pulse()
	w.editingHud=false
	pulse()
	assert(#sent==3,"editor must disarm")
	t.toggle("Stinger")
	manual=false
	pulse()
	manual=true
	pulse()
	assert(#sent==3,"leaving Stop Everything must disarm")
	o.StingerStar=true
	stock["Micro-Converter"]=4
	t.sync()
	t.toggle("Stinger")
	t.toggle("Micro-Converter")
	pulse()
	assert(#sent==3)
	pct=99
	pulse()
	assert(sent[4]=="Micro-Converter")
	field=nil
	o["Micro-ConverterField"]=true
	stock["Micro-Converter"]=3
	pulse(20)
	assert(#sent==4,"field-only item must wait")
	t.stop()
	field={Name="Rose Field"}
	-- Native slot auto-use wins even when the player disables visual sorting.
	local label={Text="  AUTO: ON  "}
	local holder={Visible=true,FindFirstChild=function() return label end}
	local tile={FindFirstChild=function(_,key) if key=="AutoButton" then return holder end end}
	local slot={Name="ProtoSlot",IsA=function() return true end,AbsoluteSize={X=68},FindFirstChild=function() return tile end}
	local gameBar={Visible=false,GetChildren=function() return {slot} end}
	env.gameBar=function() return gameBar end
	h.hotbar.frame.Parent.AbsoluteSize={X=1280,Y=720}
	env.inventory=function() return stock,times,{"Micro-Converter"},confirmed end
	t.toggle("Stinger")
	t.toggle("Micro-Converter")
	pulse()
	assert(#sent==4,"native auto must block duplicates")
	env.requireTile=true
	pulse()
	assert(#sent==4,"AUTO must win while the slot icon is loading")
	env.requireTile=nil
	label.Text="AUTO: OFF"
	w.gui.Enabled=false
	pulse()
	w.gui.Enabled=true
	pulse()
	assert(#sent==4,"hidden screen must disarm")
	t.toggle("Stinger")
	t.toggle("Micro-Converter")
	pulse()
	assert(#sent==5)
	t.stop()
	local oldLabel=w.label
	local edit,click
	function w:label(p,text,x,y,width,height,role,theme,align,input)
		local l=oldLabel(self,p,text)
		if input then
			l.Focused,l.FocusLost=signal(),signal()
			function l:ReleaseFocus() self.FocusLost.fn() end
			edit=l
		end
		return l
	end
	function w:button(p,x,y,width,height,fn)
		if x==0 then click=fn end
		return node("TextButton",p)
	end
	local position=setmetatable({X=100,Y=580},{__sub=function(a,b) return {X=a.X-b.X,Y=a.Y-b.Y} end})
	slot.AbsolutePosition,slot.AbsoluteSize.Y,slot.Visible=position,68,true
	h.hotbar.frame.Parent.AbsolutePosition={X=0,Y=0}
	gameBar.Visible=true
	local order={"Micro-Converter"}
	env.inventory=function() return stock,times,order,confirmed end
	pulse()
	assert(not edit.Visible and contains(h.hotbar.live,"Custom"))
	order[1]="Coconut"
	stock.Coconut=20
	pulse()
	assert(edit.Visible and edit.Text=="5s")
	local docked=h.hotbar.frame.Position
	w:SetHudScale(130,3)
	t.sync()
	assert(h.hotbar.frame.Position==docked,"settings must preserve the live slot anchor")
	edit.Focused.fn()
	edit.Text="7"
	pulse()
	assert(edit.Text=="7")
	edit.FocusLost.fn()
	assert(o.CoconutDelay==7 and saves==1)
	edit.Focused.fn()
	edit.Text="1"
	edit.FocusLost.fn()
	assert(o.CoconutDelay==3 and saves==2)
	edit.Focused.fn()
	edit.Text="99"
	order[1]="Stinger"
	pulse()
	assert(o.CoconutDelay==3 and o.StingerDelay==30 and not edit.Visible)
	order[1]="Coconut"
	pulse()
	click()
	pulse()
	assert(#sent==6 and sent[6]=="Coconut" and t.running("Coconut"),"inline switch should start its item")
	click()
	stock.Coconut=19
	pulse(10)
	assert(#sent==6)
	click()
	order[1]="nil"
	pulse(10)
	assert(#sent==6 and not edit.Parent.Visible,"removed slot must disarm")
	-- Only field-bound items wait. Other eligible items share one scheduler tick.
	field=nil
	order[1]="Jelly Beans"
	stock.Gumdrops,stock.Snowflake,stock["Jelly Beans"]=8,8,8
	t.toggle("Jelly Beans",true)
	t.toggle("Gumdrops")
	t.toggle("Snowflake")
	pulse()
	assert(#sent==8 and sent[7]=="Gumdrops" and sent[8]=="Snowflake")
	assert(t.running("Jelly Beans") and contains(h.hotbar.live,"Field"))
	stock.Gumdrops,stock.Snowflake=7,7
	field={Name="Rose Field"}
	pulse()
	assert(sent[9]=="Jelly Beans" and not contains(h.hotbar.live,"Field"))
	t.stop()
	o.StingerStar=false
	o.autoSaw=true
	stock.Stinger=5
	confirmed.Stinger=now
	env.otherStars=function() return true,false end
	t.toggle("Stinger")
	pulse(31)
	assert(#sent==9,"Star Saw must be equipped")
	env.screen=function() return {GetChildren=function() return {{Name="TileGrid",GetChildren=function() return {passive("5101566678","1",0)} end}} end} end
	pulse()
	assert(sent[10]=="Stinger")
	stock.Stinger=4
	pulse(9)
	assert(#sent==10)
	pulse(1)
	assert(#sent==11)
	t.stop()
	local stars=t.stars()
	assert(#stars==1 and stars[1][1]=="Saw" and stars[1][2]=="5101566678")
	local saw=passive("5101566678","2",0)
	env.screen=function() return {GetChildren=function() return {{Name="TileGrid",GetChildren=function() return {saw,passive("5101327864","2",0)} end}} end} end
	assert(#t.stars()==2)
	stock.Glue=1
	o.GlueLimit=99
	o.GlueSaw=true
	t.toggle("Glue")
	pulse()
	assert(#sent==11)
	saw.BG.Icon.ImageTransparency=0.7
	pulse()
	assert(sent[12]=="Glue")
	stock.Glue=5
	confirmed.Glue=now+1
	pulse()
	assert(not t.running("Glue"),"restocking must not extend a running budget")
	t.stop()
	local inventoryBefore,before=env.inventory,#sent
	stock.Coconut=10
	t.toggle("Coconut")
	env.inventory=function(items)
		t.stop()
		env.inventory=inventoryBefore
		t.toggle("Coconut")
		return inventoryBefore(items)
	end
	pulse(30)
	assert(#sent==before and t.running("Coconut"),"stale inventory read after restart")
	t.stop()
	field={Name="Rose Field"}
	order[1]="Coconut"
	t.toggle("Coconut")
	pulse(10)
	assert(#sent==before+1)
	t.stop()
	pulse(10)
	t.toggle("Coconut")
	pulse()
	assert(#sent==before+2,"expired confirmation from a stopped session")
	t.stop()
	w.label=oldLabel
	o.enabled=false
	t.sync()
	assert(not h.lineup.visible and not h.bag.visible and not h.hotbar.visible)
	local actions={}
	function w:button(p,x,y,width,height,fn)
		for _,obj in p.children do if obj.Text then actions[obj.Text]=fn if obj==p.children[#p.children] then buttons[obj.Text]=fn end end end
		return node("TextButton",p)
	end
	local testApi={window=w,env=api.env,BoostPanels=function() return h end}
	local testEnv={extras=testExtras,tools=Tools,world=workspace,heartbeat=signal(),clock=os.clock,charges=function() return {} end}
	store.prefs.boostHelperV1={enabled=false}
	install(testApi,testEnv)
	testApi.boost.start()
	for _,width in {340,720,960} do
		testApi.BoostPage(w,{host=gui,width=width,height=460})
		buttons.Trackers()
		buttons.Lineup()
		buttons.Overfill()
		buttons.Tokens()
		buttons.Macros()
		actions.Gumdrops()
		controls["Only in a field"](true)
		controls["Interval (s)"](120)
		actions.Stinger()
		actions["Purple Potion"]()
		controls["Interval (s)"](600)
		local rules=store.prefs.boostHelperV1
		assert(rules.GumdropsField and rules.GumdropsDelay==120 and rules.StingerDelay==30 and rules["Purple PotionDelay"]==600)
		buttons.General()
	end
	print("Boost Tools: lineup, capacity, ETA, manual arm, delayed confirmation, limits, reserve, thresholds and disarm passed")
end

-- The actual release guard and inventory adapter, without live remotes.
do
	local state={stop=true}
	local owner=false
	local threads={Get=function(_,name) assert(name=="Autofarm") return owner end}
	local human={Health=100}
	local character={FindFirstChild=function() return {Position=1} end,FindFirstChildOfClass=function() return human end}
	local localPlayer={Character=character}
	local function getFieldAt() return "Rose" end
	local cache={Materials={["Jelly Beans"]=500}}
	local data={Eggs={JellyBeans=4,["Micro-Converter"]=3},Settings={PlayerActivesBar={"Jelly Beans"}},PlayerActiveTimes={["Jelly Beans"]=490}}
	local gameApi={Cache=function() return data end,Event=function() error("unexpected dispatch") end}
	local used={}
	local inventory={Use=function(_,key) table.insert(used,key) return true end}
	local workspace={GetServerTimeNow=function() return 520 end}
	local adapter={
-- MANUAL BRIDGE
	}
	assert(adapter.manual()==character)
	for _,flag in {"disconnect","serverHopActive","convertRun"} do
		state[flag]=true
		assert(not adapter.manual() and not adapter.use("Coconut"),flag)
		state[flag]=nil
	end
	owner=true
	assert(not adapter.manual() and not adapter.use("Coconut"))
	owner=false
	human.Health=0
	assert(not adapter.manual())
	human.Health=100
	state.stop=nil
	assert(not adapter.manual() and not adapter.use("Stinger"))
	local counts,times,order,confirmed=adapter.inventory({"Micro-Converter","Jelly Beans","Coconut"})
	assert(counts["Jelly Beans"]==4 and counts["Micro-Converter"]==3 and counts.Coconut==0)
	assert(order[1]=="Jelly Beans" and times["Jelly Beans"]==500 and confirmed["Jelly Beans"]==490)
	assert(#used==0)
	state.stop=true
	state.disconnect=false
	assert(adapter.use("Coconut") and used[1]=="Coconut" and cache.Materials.Coconut==520)
	print("Boost release: manual ownership, competing activity, character health, snapshot and clock separation passed")
end
