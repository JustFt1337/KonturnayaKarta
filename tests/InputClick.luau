-- A real GUI click must reach the game's own event thread, never its callback
-- directly from a Karta worker.
local function vec(x,y)
	local value={X=x,Y=y}
	local meta={}
	function meta.__add(a,b) return vec(a.X+b.X,a.Y+b.Y) end
	function meta.__div(a,b) return vec(a.X/b,a.Y/b) end
	return setmetatable(value,meta)
end
local function getService(name)
	assert(name=="GuiService")
	return {GetGuiInset=function() return vec(0,36) end}
end
local events={}
local atlas={Enabled=true}
local hiddenDuringClick=false
local VirtualInputManager={}
function VirtualInputManager:SendMouseButtonEvent(x,y,button,down,gameObject,dt)
	events[#events+1]={x=x,y=y,button=button,down=down,gameObject=gameObject,dt=dt}
	if down then hiddenDuringClick=atlas.Enabled==false end
end
local game={}
local RunService={Heartbeat={Wait=function() end}}
local hits={}
local localPlayer={PlayerGui={GetGuiObjectsAtPosition=function(_,x,y) return hits end}}
local input={}
local _G={atlas=atlas}
-- INSERT CLICK
local function makeButton()
	local button={Visible=true,Active=true,Interactable=true,
		AbsolutePosition=vec(100,100),AbsoluteSize=vec(40,20)}
	function button:IsDescendantOf() return false end
	return button
end
local button=makeButton()
hits={button}
assert(input:clickButton(button),"visible topmost button must be clicked")
assert(#events==2,"exactly a mouse press and release")
assert(events[1].x==120 and events[1].y==146 and events[1].button==0 and events[1].down==true
	and events[1].gameObject==game and events[1].dt==1,"mouse-down at the inset-corrected center")
assert(events[2].x==120 and events[2].y==146 and events[2].button==0 and events[2].down==false,
	"mouse-up at the inset-corrected center")
assert(not hiddenDuringClick,"Karta UI must remain visible during clicks")
assert(atlas.Enabled,"Karta UI must still be visible after a click")
events={}
local blocker={Active=true,IsDescendantOf=function() return false end}
hits={blocker,button}
assert(not input:clickButton(button),"an active overlapping control must block the click")
assert(#events==0,"blocked clicks must not be sent")
events={}
button.Active=false
hits={button}
assert(not input:clickButton(button),"disabled buttons must not be clicked")
assert(#events==0,"disabled buttons must not receive input")
print("Input: real clicks use hit-tested mouse input, respect blockers and never fire callbacks")
