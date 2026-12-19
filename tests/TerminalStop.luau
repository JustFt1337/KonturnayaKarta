-- Test both direct and UI-initiated disposal with a failing cleanup.
local threads,connections={list={}},{list={}}
local task={cancel=coroutine.close,spawn=function(co) assert(coroutine.resume(co)) end}
-- INSERT OWNERS
local moves,disconnects,reports,restores,closed=0,0,0,0,0
local function warn(s) assert(s=="KK shutdown: retro") end
local function stopMovement() moves+=1 end
local state={closeRetro=function() error("fault") end}
state.farmReports={session={},stop=function(kind)
	assert(kind=="unload" and state.stop and state.farmReports.session.terminalStop)
	reports+=1
end}
local tracked={closeSprouts=function() closed+=1 end}
local uiParts={}
local tokenFilter={list={a=true,b=true}}
local function restorefunction() restores+=1 end
local ui={}
local destroyer
local ScreenGui={Parent=true,Destroying={Connect=function(_,fn) destroyer=fn end}}
function ScreenGui:Destroy()
	self.Parent=nil
	destroyer()
end
-- INSERT STOP
	end)
end
local function worker() coroutine.yield() end
threads:Add("walkspeed",worker)
threads:Add("Autofarm",worker)
local speed=threads:Get("walkspeed")
local conn={Disconnect=function() disconnects+=1 end}
connections:Add("heartbeat",conn)
threads.retire=function() error("bad cleanup") end
state.shutdownKK()
state.shutdownKK()
assert(not ScreenGui.Parent and state.stop and threads.closed and connections.closed)
assert(not next(threads.list) and not next(connections.list))
assert(coroutine.status(speed)=="dead")
assert(disconnects==1 and moves==1 and closed==1 and reports==1 and restores==2)
threads:Add("late",function() error("must not start") end)
connections:Add("late",conn)
assert(disconnects==2 and not next(threads.list) and not next(connections.list))
print("Terminal stop: idempotence, cleanup isolation, delayed work and local flush passed")
