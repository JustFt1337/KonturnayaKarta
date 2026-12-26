-- Run the real console with lightweight controls. No Roblox game or network access.
local function vector(x,y) return {X=x,Y=y} end
local Vector2 = {new=vector,zero=vector(0,0)}
local UDim2 = {fromOffset=vector,new=function(a,x,b,y) return {X=x,Y=y,scaleX=a,scaleY=b} end}
local UDim = {new=vector}
local Color3 = {fromRGB=function(r,g,b) return {r,g,b} end}
local Enum = {ScaleType={Fit=1},SortOrder={LayoutOrder=1},AutomaticSize={Y=1},
	TextTruncate={None=1},TextYAlignment={Top=1}}
local function node(parent)
	local n = {Parent=parent, Visible=true, AbsoluteSize=vector(1000,700), AbsoluteContentSize=vector(0,0),
		CanvasPosition=vector(0,0), signals={}, attributes={}}
	function n:GetPropertyChangedSignal(k)
		if not self.signals[k] then
			self.signals[k] = {Connect=function(s, cb) s.fire=cb end}
		end
		return self.signals[k]
	end
	function n:Destroy() self.Parent=nil end
	function n:GetAttribute(k) return self.attributes[k] end
	function n:SetAttribute(k,v) self.attributes[k]=v end
	return n
end
local Instance = {new=function() return node() end}
local w = {gui=node(),colors={Text="normal"},buttons={},drags={}}
function w:glass(p) return node(p) end
function w:ResizeIcon() end
function w:box(p) return node(p) end
function w:label(p,text)
	local l = node(p)
	l.Text = text
	return l
end
function w:button(p,x,y,a,h,cb)
	table.insert(self.buttons,cb)
	return node(p)
end
function w:Scroll(p) return node(p) end
function w:listen(s,cb) s:Connect(cb) end
function w:dragOn(_,fn) table.insert(self.drags,fn) end
local RunService = {Heartbeat = node():GetPropertyChangedSignal("heartbeat")}
local logger, dashboard = {}, {}
local state = {dashboardLogs = {push = function(level, text) table.insert(dashboard, {level, text}) end}}
local Bridge = (function()
-- BRIDGE SOURCE
end)()
local mock = {new=function() return {} end}
local api = Bridge({SettingsRegistry=mock,AssetProvider=mock}, {log=function(message) logger.log(message) end})
local ui = api
-- LOGGER SOURCE
-- CONSOLE SOURCE

api.PushLog("before mount")
logger.toggle(true)
api.window = w
api.BindConsole(w)
local tick = RunService.Heartbeat.fire
logger.toggle(true)
assert(not panel and #logs==1)
tick()
assert(panel.Size.X==410 and panel.Size.Y==410 and #rows==1)
local resize = w.drags[2](vector(0,0))
resize(vector(110,45))
assert(width==520 and height==455)
resize(vector(-1000,-1000))
assert(width==286 and height==210)
w.drags[1](vector(0,0))(vector(9999,9999))
assert(x+width<=1000 and y+height<=700)
w.gui.AbsoluteSize = vector(260,198)
w.gui.signals.AbsoluteSize.fire()
assert(x>=0 and y>=0 and width<=260 and height<=198)
w.gui.AbsoluteSize = vector(1000,700)
w.buttons[3]()
assert(width==410 and height==410)
api.ObserveActivity(1,"Rose Field")
api.UpdateConsole(false,true,true)
api.UpdateConsole(false,true,true)
tick()
assert(#logs==2 and activity.Text=="Farming · Rose Field")
api.ObserveActivity(1,"Blue Flower Field","RBC · Round 5")
api.UpdateConsole(false,true,true)
tick()
assert(activity.Text=="RBC · Round 5 · Blue Flower Field")
assert(describe(false,true,true,seen+46)=="Autofarm enabled")
api.ObserveActivity(2)
api.UpdateConsole(false,true,true)
tick()
assert(activity.Text=="Converting honey")
local oldCount=#logs
for i=5,1,-1 do
	api.ObserveActivity(2,nil,"Leaving hive in "..i.."s")
	api.UpdateConsole(false,true,true)
	tick()
	assert(#logs==oldCount and activity.Text=="Leaving hive in "..i.."s")
end
api.UpdateConsole(true,true,true)
tick()
assert(activity.Text=="Paused")
api.UpdateConsole(false,true,false)
tick()
assert(activity.Text=="Waiting for character")
api.UpdateConsole(false,false,true)
tick()
assert(activity.Text=="Idle")

-- A worker has no access to the console Frame. Even a swallowed read fails
-- this test. Only the listener created by the UI owner may render the batch.
local owner, denied = coroutine.running(), 0
local function checkOwner()
	if coroutine.running() ~= owner then
		denied += 1
		error("The current thread cannot access 'Instance' (lacking capability Plugin)")
	end
end
local function restricted(obj)
	return setmetatable({}, {
		__index=function(_, key) checkOwner() return obj[key] end,
		__newindex=function(_, key, value) checkOwner() obj[key]=value end,
	})
end
panel, activity = restricted(panel), restricted(activity)
local label = api.AddTab("Info").AddFolder("Timers").AddLabel("before")
local target = restricted({Parent=true})
label.targets[target] = function() target.Text = label.Text end
function w:Notify(title, detail)
	checkOwner()
	self.toast = {title, detail}
end
local before = #rows
local worker = coroutine.create(function()
	api.ObserveActivity(3,nil,"Fighting mobs")
	logger.log("Killing", "Scorpion")
	logger.warn("test")
	api.UpdateConsole(false,true,true)
	api.Notify("Combat","Scorpion")
	label.Text = "during"
	label.Text = "after"
	logger.size()
	logger.toggle(true)
end)
assert(coroutine.resume(worker))
assert(coroutine.status(worker)=="dead" and denied==0 and #logs==before+4)
assert(#dashboard==3 and dashboard[1][2]=="Killing Scorpion")
assert(#rows==before and activity.Text=="Idle" and not w.toast and not target.Text)
tick()
assert(#rows==#logs and activity.Text=="Fighting mobs")
assert(rows[before+1].Text:find("Killing Scorpion",1,true) and rows[before+2].TextColor3[2]==209)
assert(w.toast[1]=="Combat" and w.toast[2]=="Scorpion" and target.Text=="after")
tick()
assert(#rows==before+4 and denied==0)

for i=1,240 do api.PushLog(tostring(i)) end
tick()
assert(#logs==120 and #rows==120 and rows[1].Text=="121")
scroll.AbsoluteSize=vector(300,200)
layout.AbsoluteContentSize=vector(300,900)
scroll.CanvasPosition=vector(0,600)
scroll.signals.CanvasPosition.fire()
assert(not following)
reflow()
assert(scroll.CanvasPosition.Y==600)
w.buttons[1]()
assert(following and scroll.CanvasPosition.Y==700)
logger.toggle(false)
api.PushLog("hidden",nil,"Error")
tick()
assert(rows[120].Text=="240")
logger.toggle(true)
tick()
assert(rows[120].Text=="hidden" and rows[120].TextColor3[1]==255)
local first=rows[1]
api.PushLog(string.rep("wrapped ",100))
tick()
assert(rows[120]==first and first.TextWrapped and first.AutomaticSize==Enum.AutomaticSize.Y)
assert(first.TextColor3=="normal" and #w.drags==2)
w.buttons[2]()
tick()
assert(#logs==0 and #rows==0)
w.dead, api.closed = true, true
api.PushLog("late")
assert(#logs==0)
print("Console worker isolation, UI heartbeat, notifications, labels, resize, buffering and follow OK")
