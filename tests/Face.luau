local now, threadCount, toggles, living = 0,0,0,0
local os = {clock=function() return now end}
local function vec(x,y,z) return {X=x,Y=y,Z=z} end
local Vector3 = {new=vec}
local function position(x) return vec(x,0,0) end
local mt = {}
mt.__mul = function(a,b) return setmetatable({Position=a.Position,yaw=a.yaw or b.yaw},mt) end
local function frame(p,t) return setmetatable({Position=p,target=t},mt) end
local CFrame={new=frame,lookAt=frame,Angles=function(_,y) return {yaw=y} end}
local original = frame(position(1))
local workspace = {CurrentCamera={CFrame=original}}
local Enum = {MouseBehavior={LockCenter="locked"},KeyCode={LeftShift="shift"}}
local UserInputService = {}
local VirtualInputManager = {SendKeyEvent=function(_,down)
	if down then
		toggles+=1
		UserInputService.MouseBehavior=not UserInputService.MouseBehavior and "locked" or nil
	end
end}
local latest
local Instance = {new=function(name)
	assert(name=="BodyGyro")
	living+=1
	latest={Destroy=function(self) assert(self.Parent) self.Parent=nil living-=1 end}
	return latest
end}
local function model(t) t.FindFirstChild=function(self,name) return self[name] end return t end
local function character() return model({Humanoid={Health=10},HumanoidRootPart={Position=position(0)}}) end
local localPlayer={Name="me",Character=character()}
local currentField={Position=position(9)}
local function getFieldAt(p) if p.X<50 then return currentField end end
local state, buffs, f = {farmEpoch=1},{},{center=true,method="BodyGyro"}
local cfg={autofarm={enabled=true},face=f}
local bubbles,world={},{balloons={},blooms={}}
local tracked={flames={},world=function(k) return world[k] end,particles=function() return bubbles end}
tracked.fireView=function() return tracked.flames end
local jobs={Autofarm=true}
local function resume(co) local ok,msg=coroutine.resume(co) assert(ok,msg) end
local threads={
	Get=function(_,id) return jobs[id] end,
	Add=function(_,id,fn) jobs[id]=coroutine.create(fn) resume(jobs[id]) end,
	Cancel=function(_,id) if jobs[id] then state.retireFace(jobs[id]) jobs[id]=nil end end,
}
local RunService={Heartbeat={Wait=function() coroutine.yield() return true end}}
local task={wait=coroutine.yield}
local logger={warn=function(_,err) error(err) end}
local setFacing
-- INSERT LIVE FLAME
-- INSERT RELEASE
local function flame(p,t,dark)
	local effectData={P=p,T=t,D=dark}
	-- INSERT FLAME
end
local function step() resume(jobs.face) end
setFacing() step()
assert(living==1 and latest.CFrame.target.X==9)
local first=latest
localPlayer.Character=character() step()
assert(not first.Parent and living==1 and latest.Parent==localPlayer.Character.HumanoidRootPart)
state.convertRun={} step() assert(living==0)
state.convertRun=nil step() assert(living==1)
f.method="Shift Lock" setFacing() assert(living==0)
step() step() assert(toggles==1 and workspace.CurrentCamera.CFrame.target.X==9)
f.center=false setFacing()
assert(not jobs.face and toggles==2 and workspace.CurrentCamera.CFrame==original)
UserInputService.MouseBehavior="locked"
f.shiftlock=true f.sldirection="North" setFacing() step()
assert(workspace.CurrentCamera.CFrame.yaw==math.pi/2)
f.sldirection="West" step() assert(workspace.CurrentCamera.CFrame.yaw==math.pi)
local changed=frame(position(4))
workspace.CurrentCamera.CFrame=changed
f.shiftlock=false setFacing()
assert(workspace.CurrentCamera.CFrame==changed and toggles==2)
UserInputService.MouseBehavior=nil
f.method="BodyGyro" f.gballoons=true setFacing()
local function addBalloon(x,name,color)
	world.balloons[model({PlayerName={Value=name},BalloonBody={Transparency=1,BrickColor={Name=color},Position=position(x)}})]=true
end
addBalloon(5.5,"me","Gold") addBalloon(12,"other","Gold") addBalloon(11,"me","White")
step() assert(living==0)
buffs["Tidal Surge"]=true step() assert(latest.CFrame.target.X==5.5)
f.balloons=true step() assert(latest.CFrame.target.X==11)
f.gbubbles=true bubbles[1]={Name=true,Gold=true,Position=position(17)}
step() assert(latest.CFrame.target.X==17)
f.blooms=true
for _,x in {7,8,55} do world.blooms[model({Stem={Position=position(x),Transparency=1}})]=true end
step() assert(latest.CFrame.target.X==7)
f.fires=true f.refresh=true
local point=position(14)
flame(point,10) step() assert(state.stopdig)
now=1 flame(point,2) resume(jobs[1]) step()
assert(not state.stopdig and latest.CFrame.target.X==14 and tracked.flames[point])
now=3 resume(jobs[2]) assert(not tracked.flames[point])
flame(point,5,true) step() assert(latest.CFrame.target.X==7)
flame(point,6) step() assert(state.stopdig)
state.stopface=true step() assert(not state.stopdig and living==0)
state.stopface=false step()
local q=coroutine.create(function() state.faceQuest(position(13)) end)
resume(q) step() assert(living==1 and latest.CFrame.target.X==13)
state.retireFace(q) assert(living==0)
step() state.farmEpoch+=1 first=latest step() assert(not first.Parent and living==1)
localPlayer.Character.Humanoid.Health=0 step() assert(living==0 and not state.stopdig)
localPlayer.Character=character() step() assert(living==1)
threads:Cancel("face") assert(living==0 and not state.stopdig)
setFacing() step() assert(living==1)
cfg.autofarm.enabled=false step() assert(living==0)
print("Face integrated ownership, tracker selection and refresh passed")
cfg.autofarm.enabled=true
f.shiftlock=true
local previous=toggles
step() assert(living==1 and previous==toggles)
state.stop=true step() assert(living==0 and not state.stopdig)
