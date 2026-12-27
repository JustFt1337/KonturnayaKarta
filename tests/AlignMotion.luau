-- Run production alignMotion under a minimal fake Roblox API.
local function newSignal()
	local listeners = {}
	local signal = {}
	function signal:Connect(fn)
		listeners[fn] = true
		return {Disconnect=function() listeners[fn]=nil end}
	end
	function signal:fire(...)
		local snapshot = {}
		for fn in pairs(listeners) do snapshot[#snapshot+1] = fn end
		for _, fn in ipairs(snapshot) do fn(...) end
	end
	function signal:clear() listeners = {} end
	return signal
end

local PreSimulation = newSignal()
local RunService = {PreSimulation=PreSimulation}
local Vector3 = {new=function(x,y,z) return {X=x,Y=y,Z=z} end}
local states = {Running="Running",Freefall="Freefall",Jumping="Jumping",Physics="Physics",Landed="Landed"}
local Enum = {
	HumanoidStateType=states,
	PositionAlignmentMode={OneAttachment="OneAttachment"},
	OrientationAlignmentMode={OneAttachment="OneAttachment"},
	Material={Air="Air"},
}
local instances = {}
local Instance = {new=function(className)
	local item = {ClassName=className}
	function item:Destroy()
		item.Destroyed, item.Parent = true, nil
	end
	instances[#instances+1] = item
	return item
end}
local state = {}
local localPlayer = {}

-- INSERT ALIGN

local function setup(mode, cover, options)
	options = options or {}
	instances = {}
	PreSimulation:clear()
	local changes = {}
	local parts = options.parts or {}
	local character = {GetDescendants=function() return parts end}
	local humanoid = {Parent=character, Health=100, FloorMaterial=Enum.Material.Air}
	function humanoid:GetState() return mode end
	function humanoid:ChangeState(nextMode)
		changes[#changes+1] = nextMode
		mode = nextMode
	end
	local root = {
		Position=Vector3.new(options.x or 0, options.y or 0, options.z or 0),
		CFrame={},
		RootAttachment={Name="RootAttachment"},
	}
	local request = {
		character=character,
		humanoid=humanoid,
		root=root,
		tween=options.tween ~= false,
		gliderCover=cover,
		current=function() return true end,
	}
	local scope = {}
	request.scope = {
		add=function(key, cleanup, kind)
			scope[#scope+1] = {key=key, cleanup=cleanup, kind=kind}
			return true
		end,
	}
	local watches = {}
	request.watch = function(key, signal, callback)
		watches[#watches+1] = {key=key, connection=signal:Connect(callback)}
	end
	localPlayer.Character = character
	return request, scope, watches, changes, root, humanoid, parts
end

local function scopeHas(scope, key)
	for _, entry in ipairs(scope) do
		if entry.key == key then return true end
	end
	return false
end

local function makePart(character)
	return {Parent=character, CanCollide=true, IsA=function(_, className) return className=="BasePart" end}
end

-- Covering a Freefall/airborne tween must stay out of Physics.
do
	local request, scope, watches, changes, root = setup(states.Freefall, true)
	local target = Vector3.new(20, 5, 0)
	state.alignMotion(request, target, 20, 80, false)
	assert(#changes == 0 and #watches == 0, "cover hover changed state")
	assert(scopeHas(scope, "position") and scopeHas(scope, "orientation"), "cover alignment missing")
	assert(not scopeHas(scope, "physics"), "cover must not own Physics")
	local position, orientation = instances[1], instances[2]
	assert(position.ClassName == "AlignPosition" and position.Position == target, "cover target changed")
	assert(orientation.ClassName == "AlignOrientation", "cover orientation missing")
end

-- A ground start is lifted until Roblox reports Freefall, without Physics.
do
	local request, scope, watches, changes, root, humanoid = setup(states.Running, true, {y=0})
	local target = Vector3.new(20, 25, 0)
	state.alignMotion(request, target, 20, 80, false)
	local position = instances[1]
	assert(position.Position.Y == 4 and position.Position ~= target, "ground cover needs an initial lift")
	assert(#changes == 0 and not scopeHas(scope, "physics"), "ground cover must not set Physics")
	assert(#watches == 1 and watches[1].key == "gliderLift", "ground cover lift watcher missing")
	PreSimulation:fire()
	assert(humanoid:GetState() == states.Running and position.Position ~= target, "lift fired before leaving the floor")
	root.Position = Vector3.new(0, 1, 0)
	PreSimulation:fire()
	assert(humanoid:GetState() == states.Freefall and #changes == 1 and changes[1] == states.Freefall,
		"ground cover must reach Freefall")
	assert(position.Position == target, "lift target was not handed to the final position")
	PreSimulation:fire()
	assert(#changes == 1, "repeated Freefall transitions")
end

-- No cover keeps the legacy Physics path.
do
	local request, scope, watches, changes, root = setup(states.Running, false)
	local target = Vector3.new(20, 25, 0)
	state.alignMotion(request, target, 20, 80, false)
	assert(#changes == 1 and changes[1] == states.Physics, "non-cover tween lost Physics")
	assert(scopeHas(scope, "physics") and #watches == 0, "non-cover cleanup changed")
	assert(instances[1].Position == target, "non-cover target changed")
end

-- Cover still disables collisions through the noclip watcher.
do
	local request, scope, watches, changes, root, humanoid, character = setup(states.Freefall, true)
	local part = makePart(character)
	request.character.GetDescendants = function() return {part} end
	state.alignMotion(request, Vector3.new(20, 5, 0), 20, 80, true)
	assert(#changes == 0 and not scopeHas(scope, "physics"), "noclip cover changed state")
	PreSimulation:fire()
	assert(part.CanCollide == false, "cover noclip watcher did not disable collision")
end

print("AlignMotion: cover keeps Freefall, ground lift reaches Freefall, legacy Physics and noclip preserved passed")
