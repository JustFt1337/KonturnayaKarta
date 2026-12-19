-- Production sampler with a deterministic clock and mock Roblox instances.
local tracked={precise2={{Position={X=1,Y=0,Z=0}}},marks={}}
local state, buffs, threads = {}, {}, {}
local function child(self, key) return self[key] end
local function folder(children)
	return {FindFirstChild=child, GetChildren=function() return children end, Parent=true, Visible=true}
end
local function tile(id, raw)
	return {Visible=true,FindFirstChild=child,BG={Visible=true,FindFirstChild=child,
		Icon={Image=id,Visible=true,ImageTransparency=0},Text={Visible=true,Text=raw}}}
end
local function part(name,x)
	return {Name=name, Size={X=12,Z=12}, Position={X=x,Y=0,Z=0},IsA=function(_,kind) return kind=="BasePart" end,FindFirstChild=child}
end
local field={Name="Pepper",Size=setmetatable({},{__mul=function() return {X=30,Z=30} end}),
	CFrame={PointToObjectSpace=function(_,p) return p end}}
local function getFieldAt() return field end
local workspace=folder({})
local localPlayer={Character={FindFirstChild=child,HumanoidRootPart=part("Root",0)},
	CoreStats={Honey={Value=100},Pollen={Value=90},Capacity={Value=100}}}
local now=0
local os={clock=function() return now end}
local task={wait=coroutine.yield}
function threads:Add(_,fn) self.run=coroutine.wrap(fn) self.run() end
function threads:Cancel() self.run=nil end
state.boostsgrid=folder({})
function state.liveScorchingAura(a) return a end
function state.precisionSnapshot() return {stacks=10} end
-- INSERT ANALYTICS
local A=state.scorchAnalytics
for _,raw in ipairs({"6.5K","x6,5k","6500","6,500","6 500"," 6500 "}) do assert(A.score(raw)==6500,raw) end
for _,raw in ipairs({"","23/30","6.5","x5s","-1","bad","2,,300"}) do assert(A.score(raw)==nil,raw) end
assert(A.score("10K")==10000 and A.score("0")==0)
local x,sc=tile("2594637519","22/25"),tile("5101327864","23/30")
state.passivesgrid=folder({x,sc})
local c=A.counters(state.passivesgrid)
assert(c.x==22 and c.scorch==23)
assert(A.counters(folder({x,x})).x==nil)
for _,raw in ipairs({"25/30","26","?","-1"}) do
	assert(A.counters(folder({tile("2594637519",raw)})).x==nil)
end
x.Visible=false
assert(A.counters(state.passivesgrid).x==nil)
x.Visible=true
local smile=part("Token",5)
smile.FrontDecal={Texture="rbxassetid://5877939956"}
local flames={part("Existing",2),part("Outside",42)}
workspace.PlayerFlames=folder(flames)
workspace.Particles=folder({part("AreaRing",1),part("Crosshair",3)})
local dupes={}
workspace.CurrentCamera=folder({})
workspace.CurrentCamera.DupedTokens=folder(dupes)
workspace.Stations=folder({{FindFirstChild=child,Base=part("Base",0),
	Sign={FindFirstChild=child,FrontDecal={Texture="8173559749"}}}})
local function tick(t,raw)
	now=t
	buffs["Scorching Star Aura"]=raw and {Text=raw}
	threads.run()
	assert(A.saved.errors==0)
end
A.start()
local first=A.session
A.start()
assert(A.session==first)
sc.BG.Text.Text="22/30"
tick(0.05)
sc.BG.Text.Text="23/30"
tick(0.1)
first.xAt=0.1
x.BG.Text.Text="0/25"
tick(0.25,"0")
dupes[1]=smile
flames[1]=nil
localPlayer.CoreStats.Pollen.Value=100
buffs.Bear=true
tick(0.5,"6.5K")
dupes[1]=nil
localPlayer.CoreStats.Honey.Value=350
localPlayer.Character.HumanoidRootPart.Position.X=4
tick(0.75,"?")
tick(1,"10,000")
assert(A.export().current.peak==10000)
tick(1.25) tick(1.75) tick(2)
local r=A.saved.stars[1]
assert(r.complete and r.peak==10000 and r.honeyDelta==250 and r.preCounters.scorch==23)
assert(#r.chargeHistory==3 and r.chargeHistory[2].counters.scorch==22)
assert(r.xOffset==-0.15 and r.to6000==0.25 and r.to10000==0.75 and r.legacyMismatch==2 and r.unknownScore==1)
assert(r.xResetOffset==0 and r.objects.PreciseTarget.seen==1)
assert(r.markSeconds[2]==0.75 and r.ringSeconds==0.75)
assert(#r.bins==1 and r.bins[1][3]==250 and r.bins[1][5]==1 and r.bins[1][13]==3)
assert(r.bins[1][15]==1 and r.bins[1][20]==3 and not r.stackPeak)
flames[1]=part("Boundary",15)
flames[2]=part("Outside radius",15.1)
local geo=A.read().geo
assert(geo.near6==0 and geo.near11==1 and geo.near12==2)
assert(r.distance==4 and r.fullSeconds==0.5 and r.bearSeconds==0.5 and r.precision10Seconds==r.seconds)
assert(r.objects.Flame.seen==1 and r.objects.Flame.measured==0)
assert(r.objects.Smiley.meanAge==0.25 and r.objects.Smiley.measured==1 and r.objects.Smiley.totalAge==0.25)
assert(r.objects.PreciseMark.seen==1 and r.objects.AreaRing.seen==1 and r.objects.Crosshair.seen==1)
tick(2.25,"100") tick(2.5) tick(2.75,"200")
assert(A.session.open.gaps==1 and #A.saved.stars==1)
tick(4,"300")
assert(A.saved.stars[2].reason=="gap" and A.session.open.partialStart)
field.Name="Rose"
tick(4.25,"400")
assert(A.saved.stars[3].reason=="context changed")
A.stop()
assert(not threads.run and not A.session and #A.report()==5 and not A.saved.stars[4].complete)
A.start()
assert(A.session.open.partialStart and #A.saved.stars==0)
A.stop()
local probe=A.new()
local function frame(t,raw,charge)
	A.step(probe,{t=t,character=true,field="Pepper",active=raw~=nil,raw=raw,
		honey=100,x=0,z=0,objects={},counters={x=charge}})
end
frame(0,nil,1)
frame(0.25,"x150",24)
local star=probe.open
assert(star.studioHeatMin==5984 and star.studioHeatMax==6024 and not star.toX151)
frame(0.50,"x151",1)
assert(star.toX151==0.25 and star.xResetOffset==0.25 and not star.xOffset)
assert(star.xDrops[1][2]==24 and star.xDrops[1][3]==1)
frame(0.75,"x250",2)
assert(star.studioHeatMin==10000 and not star.studioHeatMax and star.toX250==0.5)
assert(not star.to6000 and not star.to10000)
local s=A.new()
for i=1,102 do
	local function sample(t,on)
		A.step(s,{t=t,character=true,field="Pepper",active=on,honey=100,x=0,z=0,objects={},counters={}})
	end
	sample(i*3,false) sample(i*3+0.25,true) sample(i*3+0.5,true) sample(i*3+1,false) sample(i*3+2,false)
end
assert(#s.data.stars==100 and s.data.stars[1].id==3)
print("Scorch analytics: counters, timing, objects, partial stars, export and retention passed")
