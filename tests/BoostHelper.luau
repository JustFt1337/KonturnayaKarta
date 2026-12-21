-- Prepend the production HUD harness and analytics fixtures (tests/services.py).
local analytics=state.scorchAnalytics
local report={stars={}}
state.stop=true
state.farmReports={session=report}
api.env.format=tostring
local function signal()
	local s={}
	function s:Connect(fn)
		assert(not self.fn)
		self.fn=fn
		return {Disconnect=function() self.fn=nil end}
	end
	return s
end
local heartbeat=signal()
local controls,selectRow,testExtras={},{},nil
Enum.TextTruncate={AtEnd=1}
Enum.TextYAlignment={Top=1}
-- SEGMENTS
function w:animate(obj,props) for k,v in props do obj[k]=v end end
function w:setTextSize() end
function w:button(p,x,y,width,height,fn)
	for _,obj in p.children do
		if obj.Text and obj==p.children[#p.children] then buttons[obj.Text]=fn end if obj.Text then selectRow[obj.Text]=fn end
	end
	return node("TextButton",p)
end
function w:Scroll(parent)
	local result=node("ScrollingFrame",parent)
	result.CanvasSize={Y={Offset=0}}
	return result
end
function w:Toggle(parent,x,y,get,set)
	controls[parent.children[1].Text or parent.children[2].Text]=set
end
function w:Slider(parent,x,y,width,lo,hi,step,get,set)
	assert(get()>=lo and get()<=hi)
	local label=parent.children[1] and parent.children[1].Text
	controls[label or "Lead seconds"]=set
	return function() end
end
local offset=UDim2.fromOffset
UDim2.fromOffset=function(x,y) return {X={Offset=x},Y={Offset=y}} end
local function color(hex) return {ToHex=function() return hex end} end
Color3.fromRGB=function() return color("FF82C9") end
Enum.HighlightDepthMode={AlwaysOnTop=1,Occluded=2}
local created={}
local Instance={}
function Instance.new(kind)
	local instance={class=kind,Destroy=function(self) self.Parent=nil end}
	table.insert(created,instance)
	return instance
end
local function lights()
	local n=0
	for _,obj in created do if obj.class=="Highlight" and obj.Parent then n+=1 end end
	return n
end
local function root(list)
	local f=folder(list)
	f.ChildAdded,f.ChildRemoved=signal(),signal()
	return f
end
local leaf=part("Petal",0)
leaf.Color=color("FF82C9")
local flower={Stem=part("Stem",0),FindFirstChild=child,GetDescendants=function() return {leaf} end}
local particles=root({})
workspace.Happenings={PoppablePlants=folder({flower}),FindFirstChild=child}
workspace.Particles=particles
local here=field
local env={world=workspace,field=function() return here end,fieldAt=getFieldAt,
	clock=os.clock,heartbeat=heartbeat,analytics=analytics}
local function warn(msg) error(msg) end
local install=(function()
-- LIVE SOURCE
end)()
store.prefs.boostHelperV1={lines=500,pinkDuration="invalid"}
install(api,env)
api.boost.start()
api.BoostPage(w,{host=gui,width=720})
assert(not heartbeat.fn)
controls["Enable Boost Helper"](true)
local function tick()
	now+=0.25
	heartbeat.fn(0.25)
	assert(not api.boost.scorchError and not api.boost.pinkError)
end
local function contains(obj,text)
	if obj.Visible==false then return false end
	if obj.Text==text then return true end
	for _,child in obj.children do if contains(child,text) then return true end end
	return false
end
tick()
local h=api.boostPanels
assert(h.scorch.visible and h.scorch.height==122+22*18)
buttons.Trackers()
controls["Visible rows"](4)
assert(h.scorch.height==210 and store.prefs.boostHelperV1.lines==4)
assert(contains(h.bloomAlert.live,"Pink Bloom") and lights()==1)
for _,obj in created do
	if obj.class=="Highlight" and obj.Parent then assert(obj.Adornee==leaf) end
end
local first=h.bloomAlert.timeout
tick()
assert(first==h.bloomAlert.timeout,"duplicate bloom")
local flying=part("PetalPart",0)
flying.Color=leaf.Color
flying.Parent=particles
particles.ChildAdded.fn(flying)
buffs["Scorching Star Aura"]={Text="x120"}
tick()
assert(lights()==2 and first==h.bloomAlert.timeout and contains(h.bloomAlert.live,"Pink Bloom"))
assert(h.scorchAlert.visible and contains(h.scorchAlert.live,"Scorch #1"))
localPlayer.CoreStats.Honey.Value=1234
tick()
assert(contains(h.scorch.live,"#1   +1134"))
buffs["Scorching Star Aura"]=nil
particles.ChildRemoved.fn(flying)
for i=1,4 do tick() end
assert(contains(h.scorch.live,"+1134") and contains(h.scorch.live,"Avg 1134   Best 1134"))
assert(lights()==1 and #report.stars==0 and not analytics.session and state.stop)
buttons.General()
local auraId
local function child(self,k) return self[k] end
env.grid=function()
	return {Visible=true,GetChildren=function()
		if not auraId then return {} end
		return {{Visible=true,FindFirstChild=child,BG={Visible=true,FindFirstChild=child,
			Icon={Visible=true,Image="rbxassetid://"..auraId},Text={Text="x2"}}}}
	end}
end
for _,pair in {{"Pop","5101328809"},{"Gummy","5101329457"}} do
	buttons["Hive: Red"]()
	tick()
	assert(contains(h.scorch.live,"Waiting for "..pair[1]))
	auraId=pair[2]
	tick()
	assert(contains(h.scorchAlert.live,pair[1].." #1"))
	auraId=nil
	for i=1,4 do tick() end
end
buttons["Hive: Red"]()
tick()
assert(contains(h.scorch.live,"+1134"))
env.grid=nil
here=nil
tick()
assert(lights()==0)
here=field
buttons.General()
controls["Notifications"](false)
controls["Highlight fill (%)"](70)
tick()
assert(lights()==1 and not h.bloomAlert.visible and not h.scorchAlert.visible)
assert(w:ConfigurePositions())
tick()
assert(lights()==0 and h.scorch.preview.Visible)
w:FinishPositions(false)
workspace.Particles=root({})
tick()
assert(not particles.ChildAdded.fn and workspace.Particles.ChildAdded.fn)
buttons["Clear logs"]()
assert(not contains(h.scorch.live,"+1134"))
buttons.Trackers()
buttons.Blooms()
selectRow.Red()
controls["Track color"](true)
leaf.Color=color("F92222")
tick()
assert(lights()==1)
controls.Highlight(false)
tick()
assert(lights()==0)
leaf.Color=color("FF82C9")
controls["Bloom helper"](false)
assert(lights()==0 and not workspace.Particles.ChildAdded.fn)
buttons.General()
controls["Notifications"](true)
buttons.Tokens()
controls["Lob helper"](true)
tick()
local ball=part("Ball",0)
ball.Parent=workspace.Particles
ball.Color=leaf.Color
ball.Transparency=0
ball.FrontDecal={Texture="rbxassetid://2000457501",Color3=leaf.Color}
ball.FindFirstChild=child
workspace.Particles.ChildAdded.fn(ball)
tick()
assert(lights()==1 and contains(h.lobAlert.live,"Inspire"))
local toast=h.lobAlert.timeout
tick()
assert(toast==h.lobAlert.timeout)
controls.Enabled(false)
tick()
assert(lights()==0)
controls["Lob helper"](false)
controls["Enable Boost Helper"](false)
assert(not heartbeat.fn and not h.scorch.visible)
controls["Bloom helper"](true)
controls["Enable Boost Helper"](true)
tick()
assert(lights()==1)
w:shutdown()
assert(not heartbeat.fn and not workspace.Particles.ChildAdded.fn and lights()==0)
print("Boost Helper: manual stop, alerts, stars, report isolation, bloom and petal lifecycle, filters, cleanup passed")
