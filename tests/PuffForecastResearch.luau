-- Research fixture only. No link to the scheduler, events or World Trackers.
-- R6 review 41320-41395, 39922-39929, 51298-51332.
local pending = {}
local function throw(source, origin, destination, now)
	if not source or source.X ~= origin.X or source.Z ~= origin.Z then return end
	local dx,dy,dz = destination.X-origin.X,destination.Y-origin.Y,destination.Z-origin.Z
	local eta = (dx*dx+dy*dy+dz*dz)^0.35/6+0.2
	pending[destination] = now + eta
	return pending[destination]
end
local function choose(now, actual, cancelled)
	if cancelled then return end
	local best, distance
	for point, deadline in pairs(pending) do
		if deadline <= now then
			pending[point] = nil
		else
			local d = point.X^2+point.Z^2 -- player at origin
			if not distance or d < distance then best,distance = point,d end
		end
	end
	return actual or best
end
local V = vector.create
local start, near, far = V(0,0,0),V(3,4,0),V(100,0,0)
assert(not throw(nil,start,near,0))
assert(not throw(start,V(0.01,0,0),near,0))
local first = throw(start,V(0,7,0),near,0)
assert(math.abs(first-(18^0.35/6+0.2))<1e-6)
local last = throw(start,start,far,0)
assert(math.abs(last-(100^0.7/6+0.2))<1e-6)
local replaced = throw(start,V(0,7,0),V(3,4,0),0.1)
assert(choose(first)==near and choose(replaced)==far)
local actual = V(150,0,0)
assert(choose(replaced,actual)==actual and not choose(replaced,nil,true))
assert(not choose(last) and not next(pending))
-- Exercise owner cleanup separately from reference expiry.
throw(start,start,near,10)
table.clear(pending)
assert(not choose(10))
print("Puff forecast research fixture passed")
