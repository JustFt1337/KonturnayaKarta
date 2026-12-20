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
local api,logger = {},{}
-- CONSOLE SOURCE

api.PushLog("before mount")
logger.toggle(true)
api.window = w
logger.toggle(true)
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
assert(#logs==2 and activity.Text=="Farming · Rose Field")
api.ObserveActivity(1,"Blue Flower Field","RBC · Round 5")
api.UpdateConsole(false,true,true)
assert(activity.Text=="RBC · Round 5 · Blue Flower Field")
assert(describe(false,true,true,seen+46)=="Autofarm enabled")
api.ObserveActivity(2)
api.UpdateConsole(false,true,true)
assert(activity.Text=="Converting honey")
local oldCount=#logs
for i=5,1,-1 do
	api.ObserveActivity(2,nil,"Leaving hive in "..i.."s")
	api.UpdateConsole(false,true,true)
	assert(#logs==oldCount and activity.Text=="Leaving hive in "..i.."s")
end
api.UpdateConsole(true,true,true)
assert(activity.Text=="Paused")
api.UpdateConsole(false,true,false)
assert(activity.Text=="Waiting for character")
api.UpdateConsole(false,false,true)
assert(activity.Text=="Idle")
for i=1,240 do api.PushLog(tostring(i)) end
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
assert(rows[120].Text=="240")
logger.toggle(true)
assert(rows[120].Text=="hidden" and rows[120].TextColor3[1]==255)
local first=rows[1]
api.PushLog(string.rep("wrapped ",100))
assert(rows[120]==first and first.TextWrapped and first.AutomaticSize==Enum.AutomaticSize.Y)
assert(first.TextColor3=="normal" and #w.drags==2)
w.buttons[2]()
assert(#logs==0 and #rows==0)
w.dead=true
api.PushLog("late")
assert(#logs==0)
print("Console resize, viewport, wrap, buffering, severity, activity, deduplication and follow OK")
