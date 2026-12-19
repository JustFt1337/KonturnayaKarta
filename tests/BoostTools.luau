do
	local Tools=(function()
-- TOOLS SOURCE
	end)()
	local fields,o={},{}
	Tools.settings(fields)
	for _,s in fields do if s[2] then o[s[1]]=s[3] end end
	o.enabled,o.notifications,o.hotbar,o.lineAlert=true,true,true,true
	o.Stinger,o.StingerKeep,o.StingerLimit=true,2,2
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
	local t=Tools.new(env,o,w,h,function(k) notes[k]=(notes[k] or 0)+1 end)
	local function pulse(dt)
		now+=dt or 0.5
		t.tick(stepError)
	end
	t.sync()
	pulse()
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
	assert(contains(h.lineup.live,"Waiting for counters"))
	manual=false
	t.start()
	pulse()
	assert(#sent==0)
	manual=true
	t.start()
	times.Stinger=now
	pulse()
	assert(#sent==0)
	pulse(30)
	assert(#sent==1 and sent[1]=="Stinger")
	pulse(31)
	assert(#sent==1,"local command is not confirmation")
	t.start()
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
	t.start()
	stock.Stinger=2
	pulse()
	assert(#sent==3,"reserve")
	stock.Stinger=4
	w.editingHud=true
	pulse()
	w.editingHud=false
	pulse()
	assert(#sent==3,"editor must disarm")
	t.start()
	manual=false
	pulse()
	manual=true
	pulse()
	assert(#sent==3,"leaving Stop Everything must disarm")
	o.StingerStar=true
	o["Micro-Converter"]=true
	stock["Micro-Converter"]=4
	t.sync()
	t.start()
	pulse()
	assert(#sent==3)
	pct=99
	pulse()
	assert(sent[4]=="Micro-Converter")
	field={Name="Rose Field"}
	stock["Micro-Converter"]=3
	pulse(20)
	assert(#sent==4,"field change must disarm")
	o.enabled=false
	t.sync()
	assert(not h.lineup.visible and not h.bag.visible and not h.hotbar.visible)
	local toggle,slider,display
	function w:Toggle(p,_,_,get,set)
		if p.children[2].Text=="Include in macro" then toggle=set end
		return function() end
	end
	function w:Slider(p,_,_,_,_,_,_,get,set)
		if p.children[2].Text=="Interval (s)" then slider=set display=get end
		return function() end
	end
	t.page(node("Frame"),0,320,function(k,v) o[k]=v end)
	buttons[">"]()
	toggle(true)
	slider(1)
	assert(o.Gumdrops and o.GumdropsDelay==120 and display()==1)
	buttons["<"]()
	assert(o.StingerDelay==30 and display()<1)
	buttons["<"]()
	slider(0)
	assert(o["Purple PotionDelay"]==600)
	print("Boost Tools: lineup, capacity, ETA, manual arm, delayed confirmation, limits, reserve, thresholds and disarm passed")
end
