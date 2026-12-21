-- Exercise the production editor without a player, network or live input.
local function point(x,y) return {X=x,Y=y} end
local Vector2 = {new=point}
local UDim2 = {fromOffset=point,fromScale=point,new=function(x,a,y,b) return {X=x,Y=y,a=a,b=b} end}
local Enum = {ScaleType={Fit=1},UserInputType={Keyboard=1},KeyCode={LeftShift=1,LeftControl=2,RightControl=3}}
local Color3 = {fromHex=function(v) return v end}
local input = {InputBegan={},InputEnded={},GetFocusedTextBox=function() end,IsKeyDown=function() return false end}
local game = {GetService=function() return input end}
local function node(class,parent,props)
	local n = props or {}
	n.class,n.Parent,n.Visible,n.children = class,parent,true,{}
	if parent then table.insert(parent.children,n) end
	function n:ClearAllChildren()
		for _,v in self.children do v:Destroy() end
		table.clear(self.children)
	end
	function n:Destroy() self:ClearAllChildren() self.Parent=nil end
	function n:GetChildren() return self.children end
	function n:IsA(kind) return kind=="GuiObject" and class=="Frame" end
	function n:FindFirstChildOfClass(kind)
		for _,child in self.children do if child.class==kind then return child end end
	end
	return n
end
local gui = node("ScreenGui")
gui.AbsoluteSize,gui.ChildAdded,gui.changed=point(1280,720),{},{}
function gui:GetPropertyChangedSignal(name) assert(name=="AbsoluteSize") return self.changed end
local buttons = {}
local w = {gui=gui,Close=function() end,color=function() end}
function w:listen(event,fn) event.fire=fn end
function w:box(parent) return node("Frame",parent) end
function w:glass(parent)
	local frame=self:box(parent)
	node("UIStroke",frame)
	return frame
end
local entries={}
function w:label(parent,text,x,y,a,b,role,color,align,edit)
	local n=node("TextLabel",parent,{Text=text})
	if edit then
		n.FocusLost={Connect=function(self,fn) self.fire=fn end}
		function n:IsFocused() return false end
		table.insert(entries,n)
	end
	return n
end
function w:Slider(...) return function() end end
function w:Action(parent,text,x,y,width,fn)
	local frame=self:box(parent)
	node("TextButton",frame)
	buttons[text]=fn
	return self:label(frame,text)
end
function w:dragOn(obj,fn) obj.begin=fn end
local task = {
	delay=function(t,fn) return {seconds=t,fire=fn} end,
	cancel=function(timer) timer.cancelled=true end,
}
function w:animate(obj,props) obj.Position=props.Position end
local Hud = (function()
-- HUD SOURCE
end)()
Hud(w,node)
local writes=0
local store = {prefs={boostHudV1={["boost.smiley"]={x=0/0,y=3,scale=-8,opacity="bad"},
	["boost.hotbar"]={x=0,y=0,scale=1.5}}},queue=function(kind) assert(kind=="ui") writes+=1 end}
local api = {window=w,env={store=store}}
-- BOOST SOURCE
local main,console,launcher = w:box(gui),w:box(gui),w:box(gui)
launcher.Visible=false
local panels = api.BoostPanels()
assert(api.BoostPanels()==panels and #w.hudLayer.children==13)
local s,hot=panels.smiley,panels.hotbar
assert(s.zoom.Scale==0.55*1.16 and s.y==math.round(s.dy) and s.x==math.round(s.dx*0.975))
assert(hot.zoom.Scale==1 and hot.x==math.round(hot.dx*0.5))
local before=s.x
s:SetVisible(true)
assert(s.frame.Visible and s.live.Visible and not s.preview.Visible)
assert(w:ConfigurePositions() and not w:ConfigurePositions())
assert(not main.Visible and not console.Visible and not launcher.Visible)
local added=w:box(gui)
gui.ChildAdded.fire(added)
assert(not added.Visible and not hot.handle.Visible)
for _,h in panels do assert(h.frame.Visible==(h.anchor==nil) and h.preview.Visible and not h.live.Visible) end
local origin=point(0,0)
s.handle.begin(origin)(point(-5000,-5000))
assert(s.x==0 and s.y==0)
buttons.Cancel()
assert(s.x==before and s.frame.Visible and not hot.frame.Visible)
assert(writes==0 and added.Visible and console.Visible and main.Visible and not launcher.Visible)
console.Visible=false
assert(w:ConfigurePositions())
buttons["Reset all"]()
	assert(s.y==panels.lineup.y and s.x==panels.scorch.x)
	assert(panels.lineup.x+panels.lineup.width*panels.lineup.zoom.Scale<s.x)
	assert(s.y+s.height*s.zoom.Scale<panels.scorch.y)
	assert(panels.bag.y>panels.lineup.y+panels.lineup.height*panels.lineup.zoom.Scale)
buttons["Snap on"]()
s.handle.begin(origin)(point(12000,12000))
assert(s.x==math.round(s.dx) and s.y==math.round(s.dy))
s.handle.begin(origin)(point(45-s.x,84-s.y))
assert(s.x==45 and s.y==84)
local resize=s.grip.begin(origin)
-- A one-pixel change across the diagonal must not switch resize axes.
resize(point(40,-39))
local previous=s.zoom.Scale
resize(point(40,-40))
assert(math.abs(s.zoom.Scale-previous)<0.005,"resize jumped at diagonal")
assert(s.x==45 and s.y==84)
resize(point(9000,9000))
assert(s.x==45 and s.y==84 and s.zoom.Scale<=1.8*1.16+0.001)
resize(origin)
assert(math.abs(s.zoom.Scale-1.16)<0.001)
resize(point(s.width*0.5,s.height*0.5))
assert(math.abs(s.zoom.Scale-1.66)<0.001 and s.x==45 and s.y==84)
buttons.Fill()
entries[2].Text="74%"
entries[2].FocusLost.fire()
assert(math.abs(s.surface.BackgroundTransparency-0.26)<1e-6)
buttons.Lock()
assert(s.handle.begin(origin)==nil)
buttons.Size()
buttons["+"]()
assert(math.abs(s.zoom.Scale-1.66)<0.001)
buttons.Save()
local data=store.prefs.boostHudV1
assert(writes==1 and data["boost.smiley"].locked and not console.Visible)
w:LoadOverlayLayout(data,w.onHudSave)
assert(w:ConfigurePositions())
buttons.Next()
assert(s.outline.Enabled)
buttons.Lock()
input.InputBegan.fire({UserInputType=1,KeyCode={Name="Right"}},false)
assert(s.x==46)
input.InputBegan.fire({UserInputType=1,KeyCode={Name="Escape"}},true)
assert(s.x==45 and writes==1 and not console.Visible)
local count=#w.hudLayer.children
for _,v in {point(390,844),point(844,390),point(320,180),point(1280,720)} do
	gui.AbsoluteSize=v
	gui.changed.fire()
	assert(w:ConfigurePositions())
	for _,h in panels do
		assert(h.x>=0 and h.y>=0 and h.x+h.width*h.zoom.Scale<=v.X+0.5 and h.y+h.height*h.zoom.Scale<=v.Y+0.5)
	end
	w:FinishPositions(false)
	assert(#w.hudLayer.children==count and not w.editingHud)
end
assert(s.x==45 and s.y==84 and writes==1)
local a=w:CreateOverlay({Id="boost.card.Test",Card=1,Width=82,Height=98,Visible=true})
local b=w:CreateOverlay({Id="boost.card.Second",Card=2,Width=82,Height=98,Visible=true})
for _,case in {{1280,720,0.85},{1600,900,0.95},{1920,1080,1},{2560,1440,1.25},{3840,2160,1.5}} do
	gui.AbsoluteSize=point(case[1],case[2])
	w:SetHudScale(0,4)
	assert(math.abs(a.zoom.Scale-case[3])<0.001 and hot.zoom.Scale==1)
	assert(b.x-a.x==math.round(90*case[3]))
end
gui.AbsoluteSize=point(1280,720)
w:SetHudScale(100,4)
assert(w:ConfigurePositions())
local ax,bx,ay=a.x,b.x,a.y
local size=a.grip.begin(origin)
size(point(a.width*0.2,a.height*0.2))
assert(math.abs(a.zoom.Scale-1.2)<0.001 and b.zoom.Scale==1 and b.x==bx and b.y==ay)
buttons.Reset()
assert(a.zoom.Scale==1 and a.x==ax and b.x==bx)
local ctrl
function input:IsKeyDown(key) return key==ctrl end
a.handle.begin(origin)(point(30,0))
assert(a.x==ax+30 and b.x==bx and b.y==ay,"moving one card reflowed its neighbour")
buttons.Cancel()
assert(a.x==ax and b.x==bx)
assert(w:ConfigurePositions())
a.handle.begin(origin)
ctrl=Enum.KeyCode.LeftControl
b.handle.begin(origin)(point(1,1))
assert(a.x==ax and b.x==bx)
ctrl=nil
assert(a.outline.Enabled and b.outline.Enabled)
local drag=a.handle.begin(origin)
drag(point(100,-10))
assert(a.x==ax+100 and b.x==bx+100 and a.y==ay-10 and b.y==ay-10)
drag(point(9000,9000))
assert(b.x==math.round(b.dx) and b.x-a.x==90 and b.y==a.y)
drag(point(100,-10))
w.afterDrag()
local resize=b.grip.begin(origin)
resize(point(b.width*0.2,b.height*0.2))
assert(math.abs(b.zoom.Scale-1.2)<0.001 and a.zoom.Scale==1 and b.x-a.x==90)
resize(origin)
input.InputBegan.fire({UserInputType=1,KeyCode={Name="Right"}},false)
assert(a.x==ax+101 and b.x==bx+101)
ctrl=Enum.KeyCode.RightControl
b.handle.begin(origin)
ctrl=nil
assert(not b.outline.Enabled and a.outline.Enabled)
a.handle.begin(origin)(point(99,0))
assert(a.x==ax+200 and b.x==bx+101)
buttons.Fill()
entries[2].Text="84%"
entries[2].FocusLost.fire()
buttons.Save()
local saved=store.prefs.boostHudV1
assert(saved[a.id].free and saved[a.id].opacity==0.84 and saved[b.id].free)
w:LoadOverlayLayout(saved,w.onHudSave)
assert(a.x==ax+200 and b.x==bx+101)
assert(w:ConfigurePositions())
a.handle.begin(origin)
ctrl=Enum.KeyCode.LeftControl
panels.bag.handle.begin(origin)
ctrl=nil
local bag=panels.bag
local x,y=bag.x,bag.y
bag.handle.begin(origin)(point(-20,10))
assert(a.x==ax+180 and bag.x==x-20 and bag.y==y+10)
buttons.Solo()
assert(bag.outline.Enabled and not a.outline.Enabled)
buttons.Cancel()
assert(a.x==ax+200 and bag.x==x)
local first,second=panels.bloomAlert,panels.bagAlert
first:ShowFor(1)
second:ShowFor(2)
assert(second.frame.Position.Y==math.round((720-72*1.24)*0.41+78*1.24))
first.timeout.fire()
assert(second.frame.Position.Y==first.frame.Position.Y)
second.timeout.fire()
w:LoadOverlayLayout({["boost.bloomAlert"]={y=1,scale=1.25,opacity=0.4}},w.onHudSave)
first:ShowFor(1)
second:ShowFor(2)
assert(second.frame.Position.Y<first.frame.Position.Y and second.zoom.Scale==1.25*1.24)
assert(second.surface.BackgroundTransparency==0.6)
first.timeout.fire()
second.timeout.fire()
local notice=panels.smileyAlert
assert(notice.alert and not notice.frame.Visible)
notice:ShowFor(2)
local old=notice.timeout
notice:ShowFor(5)
assert(old.cancelled and notice.timeout.seconds==5 and notice.frame.Visible)
assert(w:ConfigurePositions())
notice.timeout.fire()
assert(not notice.frame.Visible and not notice.visible and panels.bloomAlert.frame.Visible)
w:FinishPositions(false)
assert(not notice.frame.Visible)
notice:ShowFor(1)
local last=notice.timeout
w:shutdown()
assert(last.cancelled)
print("HUD: previews, visibility, drag, resize, opacity, save, cancel, lock, bounds and reload passed")
