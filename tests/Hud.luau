-- Exercise the production editor without a player, network or live input.
local function point(x,y) return {X=x,Y=y} end
local Vector2 = {new=point}
local UDim2 = {fromOffset=point,fromScale=point,new=function(x,a,y,b) return {X=x,Y=y,a=a,b=b} end}
local Enum = {ScaleType={Fit=1},UserInputType={Keyboard=1},KeyCode={LeftShift=1}}
local Color3 = {fromHex=function(v) return v end}
local input = {InputBegan={},InputEnded={},GetFocusedTextBox=function() end,IsKeyDown=function() return false end}
local game = {GetService=function() return input end}
local function node(class,parent,props)
	local n = props or {}
	n.class,n.Parent,n.Visible,n.children = class,parent,true,{}
	if parent then table.insert(parent.children,n) end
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
function w:label(parent,text) return node("TextLabel",parent,{Text=text}) end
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
assert(api.BoostPanels()==panels and #w.hudLayer.children==11)
local s,hot=panels.smiley,panels.hotbar
assert(s.zoom.Scale==0.55 and s.y==math.round(s.dy) and s.x==math.round(s.dx*0.975))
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
buttons["Snap on"]()
s.handle.begin(origin)(point(12000,12000))
assert(s.x==s.dx and s.y==s.dy)
s.handle.begin(origin)(point(45-s.x,84-s.y))
assert(s.x==45 and s.y==84)
s.grip.begin(origin)(point(105,0))
assert(s.zoom.Scale==1.5 and s.x==45 and s.y==84)
buttons["Fill −"]()
assert(math.abs(s.surface.BackgroundTransparency-0.26)<1e-6)
buttons.Lock()
assert(s.handle.begin(origin)==nil)
buttons["Size +"]()
assert(s.zoom.Scale==1.5)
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
local first,second=panels.bloomAlert,panels.bagAlert
first:ShowFor(1)
second:ShowFor(2)
assert(second.frame.Position.Y==first.frame.Position.Y+78)
first.timeout.fire()
assert(second.frame.Position.Y==first.frame.Position.Y)
second.timeout.fire()
w:LoadOverlayLayout({["boost.bloomAlert"]={y=1,scale=1.25,opacity=0.4}},w.onHudSave)
first:ShowFor(1)
second:ShowFor(2)
assert(second.frame.Position.Y<first.frame.Position.Y and second.zoom.Scale==1.25)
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
