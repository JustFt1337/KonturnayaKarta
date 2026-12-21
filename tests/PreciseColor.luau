-- Runs the production colour-based Precise world tracker (see trackprecise.py).
local now = 0
local os = {clock=function() return now end,time=function() return now end}
local parts = {}
local tracked = {precise2={},precisegroup={},particles=function() return parts end}
local cfg = {autofarm={trackprecise=true}}
local state = {preciseColor=true}
local runService = {Heartbeat={Connect=function(_,callback)
	local connection = {callback=callback,disconnected=false}
	function connection:Disconnect() self.disconnected=true end
	return connection
end}}
local RunService = runService
local connections = {list={}}
function connections:Get(id) return self.list[id] end
function connections:Add(id,connection) self.list[id]=connection end
function connections:Cancel(id)
	local connection = self.list[id]
	self.list[id] = nil
	if connection then connection:Disconnect() end
end
local function rgb(r,g,b) return {R=r/255,G=g/255,B=b/255} end
local IDLE,MARK,TOUCHED,PURPLE,GREY = rgb(144,119,87),rgb(119,85,255),rgb(17,134,19),rgb(90,61,255),rgb(100,99,92)
local function part(name,color,size,parent)
	return {Name=name or "Crosshair",Color=color,Size={X=size or 5},Parent=parent or true,Position={X=0,Y=0,Z=0}}
end

-- INSERT COLOR

local function reset()
	state.syncPreciseColor()
	cfg.autofarm.trackprecise = false
	state.syncPreciseColor()
	cfg.autofarm.trackprecise = true
	state.syncPreciseColor()
	table.clear(parts)
	now = 0
end

local function tick(partList)
	table.clear(parts)
	for _, item in ipairs(partList or {}) do parts[item] = true end
	now += 0.1
	state.updatePreciseWorld()
end

-- Colours create the same record shape the existing Track Precise selector uses.
reset()
local idle,mark,touched,purple,grey,small = part(nil,IDLE),part(nil,MARK),part(nil,TOUCHED),part(nil,PURPLE),part(nil,GREY),part(nil,IDLE,0.5)
tick({idle,mark,touched,purple,grey,small})
assert(tracked.precise2[idle] and not tracked.precise2[idle].Mark and not tracked.precise2[idle].Touched)
assert(tracked.precise2[mark] and tracked.precise2[mark].Mark and not tracked.precise2[mark].Touched)
assert(tracked.precise2[touched] and tracked.precise2[touched].Touched)
assert(tracked.precise2[purple] and not tracked.precise2[purple].Touched and tracked.precise2[purple].Purple)
assert(not tracked.precise2[grey] and not tracked.precise2[small])
assert(tracked.precise2[idle].ID == idle and tracked.precise2[idle].Key == idle)
assert(tracked.precisegroup[idle] ~= nil)

-- Three targets share a group; a fourth starts the next one.
reset()
local a,b,c,d = part(nil,IDLE),part(nil,IDLE),part(nil,IDLE),part(nil,IDLE)
tick({a,b,c})
assert(tracked.precisegroup[a] == tracked.precisegroup[b] and tracked.precisegroup[b] == tracked.precisegroup[c])
tick({a,b,c,d})
assert(tracked.precisegroup[d] ~= tracked.precisegroup[a])

-- A new target after the group window starts a new group too.
reset()
local e,f,g = part(nil,IDLE),part(nil,IDLE),part(nil,IDLE)
tick({e})
tick({e,f})
now += 2
state.updatePreciseWorld()
tick({e,f,g})
assert(tracked.precisegroup[g] ~= tracked.precisegroup[e])

-- Colour transitions are sticky for mark/touched and disappear with the part.
reset()
local t = part(nil,IDLE)
tick({t})
assert(not tracked.precise2[t].Touched and not tracked.precise2[t].Purple)
t.Color = MARK
tick({t})
assert(tracked.precise2[t].Mark and not tracked.precise2[t].Touched)
t.Color = TOUCHED
tick({t})
assert(tracked.precise2[t].Mark and tracked.precise2[t].Touched)
t.Color = PURPLE
tick({t})
assert(tracked.precise2[t].Purple and tracked.precise2[t].Touched)
t.Size.X = 0.5
tick({t})
assert(tracked.precise2[t] and tracked.precise2[t].Gone and tracked.precisegroup[t])
now += 2.6
state.updatePreciseWorld()
assert(not tracked.precise2[t] and not tracked.precisegroup[t])

-- The wrapper starts/stops without a LocalFX hook and clears only its records.
reset()
manual = {Name=true,ID=99,Key=99,Position={X=0,Y=0,Z=0}}
tracked.precise2[99] = manual
assert(state.preciseColor and connections:Get("preciseColor"))
assert(connections:Get("preciseColor").callback ~= nil)
cfg.autofarm.trackprecise = false
state.syncPreciseColor()
assert(not state.preciseColor and not connections:Get("preciseColor"))
assert(tracked.precise2[99] == manual)
tracked.precise2[99] = nil

print("Colour-based Track Precise tracker passed")
