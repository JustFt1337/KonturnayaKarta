-- Exercise collectToken, Smart Wait and the actual motion owner together.
local now, pending = 0, {}
local os = {clock=function() return now end}
local task = {delay=function(dt,fn) table.insert(pending,{now+dt,fn}) end}
local Enum = {HumanoidStateType={Jumping="Jumping",Running="Running"}}
local Vector3 = {new=function(x,y,z) return {X=x,Y=y,Z=z} end}
local currentField, currentFieldName, HUB_FIELD_NAME = {}, "Sunflower", "Hub"
local position, vector = Vector3.new(0,0,0), Vector3.new(20,0,20)
local function getFieldAt() return currentField end
local signal = {Connect=function() return {Disconnect=function() end} end}
local char = {FindFirstChild=function(self,name) return self[name] end}
local localPlayer = {Character=char,CharacterRemoving=signal}
local root = {Parent=char}
local human = {Parent=char,Health=100,WalkSpeed=20,Died=signal}
char.HumanoidRootPart,char.Humanoid = root,human
local function getRootPart() return root end
local function getHumanoid() return human end
local function distanceTo(p) return math.abs(root.Position.X-p.X) end
local goal, direction, moves, jumps
function human:MoveTo(p) goal,direction = p.X,nil end
function human:Move(v) goal,direction = nil,v.X moves += 1 end
function human:GetState() return "Running" end
function human:ChangeState(s) assert(s=="Jumping") jumps += 1 end

local threads, RunService = {}, {Heartbeat={}}
local cfg = {autofarm={tokenhold=0.3}}
local tracked = {tokenCollected={},deferTarget=function(t) t.deferred=true end}
local state = {farmEpoch=1,tokenCollectHook=true,checkFarmPass=function() end,
	rbc={TakeShower=function() return false end,Escape=function() return false end}}
-- INSERT REGISTRY
state.farmCore = {Registry=Registry}
-- INSERT FARM WALK
-- INSERT LIVENESS
-- INSERT PICKUP

local farmStep
local function collectTarget() end
local function randomFieldPosition(_,_,_,accept)
	local target=Vector3.new(-8,0,0)
	if accept(target) then return target end
end
-- INSERT FARM STEP

local enterJump = tryHighTokenJump
local attempts
tryHighTokenJump = function(...)
	attempts += 1
	return enterJump(...)
end

local function run(opts, steer, x, height, outcome)
	now, pending, moves, jumps, attempts, goal, direction = 0, {}, 0, 0, 0, nil, nil
	human.Jump = false
	cfg.autofarm.steerto = steer
	root.Position = Vector3.new(0,0,0)
	root.AssemblyLinearVelocity = Vector3.new(20,3,0)
	local token = {Parent=true,Position=Vector3.new(x,height,0),Transparency=0,LocalTransparencyModifier=1,
		FrontDecal={Transparency=0},FindFirstChild=function(self,name) return self[name] end}
	local entry = {Body=token}
	local waitStarted
	local smartWait = waitForToken
	waitForToken = function(...)
		assert(distanceTo(token.Position)<=1.5, "Smart Wait started too early")
		waitStarted = now
		return smartWait(...)
	end
	state.rbc.RoundActive = function(strict)
		assert(strict, "a lingering challenge panel cannot keep a pickup alive")
		return not (outcome=="endRound" and now>=0.1 or outcome=="endHold" and waitStarted)
	end
	state.tokenAnimatorMap = function() return opts.toyLoot and {} or {entry} end
	function RunService.Heartbeat:Wait()
		now += 0.05
		assert(now<6 and state.walkOwned(), "stuck or unowned token movement")
		for i=#pending,1,-1 do
			if now >= pending[i][1] then table.remove(pending,i)[2]() end
		end
		if waitStarted and outcome=="event" then
			assert(goal==x and root.AssemblyLinearVelocity.X~=0, "braked before pickup")
		end
		local dx = direction or math.clamp(goal-root.Position.X,-1,1)
		if outcome~="stuck" then root.Position = Vector3.new(root.Position.X+dx,0,0) end
		if outcome=="early" and now>=0.1 then token.Parent=nil end
		if outcome=="fade" and now>=0.1 then token.Transparency=0.699999988079071 end
		if outcome=="decal" and waitStarted then token.FrontDecal.Transparency=0.5 end
		if outcome=="animator" and waitStarted then entry.Transparency=0.7 end
		if outcome=="event" and waitStarted and now-waitStarted>=0.14 then
			assert(distanceTo(token.Position)==0, "left the token off center")
			tracked.tokenCollected[token]=true
		end
		if outcome=="jump" and jumps>0 then token.Parent=nil end
		return true
	end
	assert(collectToken(token,opts) and not state.walkOwned())
	waitForToken = smartWait
	assert((moves>0)==steer, "wrong movement path")
	if outcome=="jump" then
		assert(waitStarted and attempts==1 and jumps>0 and human.Jump and not token.deferred)
	else
		assert(attempts==0 and jumps==0 and not human.Jump, "non-toy jump")
	end
	if outcome=="event" or outcome=="decal" or outcome=="animator" then
		assert(waitStarted and now-waitStarted<0.2 and not token.deferred, "missed confirmation")
	elseif outcome=="early" or outcome=="fade" or outcome=="stuck" then
		assert(not waitStarted and (not not token.deferred)==(outcome=="stuck"))
	elseif outcome=="endRound" or outcome=="endHold" then
		assert((not not waitStarted)==(outcome=="endHold") and not token.deferred)
		assert(goal==root.Position.X and now<=0.4, "kept walking or waiting after round end")
	elseif outcome=="timeout" then
		assert(waitStarted and now-waitStarted>=0.29 and now-waitStarted<0.36 and token.deferred)
	end
end

for _,steer in ipairs({false,true}) do
	run({},steer,8,0,"fade")
	run({},steer,8,0,"decal")
	run({},steer,8,0,"animator")
	run({},steer,8,0,"event")
	assert(#pending>0, "missing deferred AntiGlide")
	farmStep({})
	assert(goal==-8 and not state.walkOwned(), "no idle handoff")
	now+=0.1
	for _,entry in ipairs(pending) do
		assert(entry[1]<=now)
		entry[2]()
	end
	assert(goal==-8 and root.AssemblyLinearVelocity.X~=0, "stale AntiGlide stopped the next field walk")
end
run({},true,11,0,"event") -- steering clamps to 9.5, MoveTo finishes the approach
run({rbc=true},false,8,0,"event")
run({rbc=true},false,8,0,"endRound")
run({rbc=true},false,8,0,"endHold")
run({},false,8,0,"early")
run({},false,8,0,"stuck")
for _,opts in ipairs({{}, {loot=true}, {rbc=true}, {rbcPrep=true}, {rbc=true,toyLoot=true}}) do
	run(opts,false,8,3,"timeout")
end
run({loot=true,toyLoot=true},false,8,1,"timeout")
run({loot=true,toyLoot=true},false,8,3,"jump")
print("Token pickup: MoveTo, SteerTo, field edge, AntiGlide, RBC, pickup timing and toy-only jumps passed")
