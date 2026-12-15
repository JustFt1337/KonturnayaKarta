-- World Tracker overlay. No remote, movement or ownership of the underlying feed.
return function(tracked, state, clock, step, subscribe)
	local members, session = tracked.world("puffs")
	assert(session, "Puff tracker unavailable")
	local epoch, pending, connections = state.farmEpoch, {}, {}
	local closed = false
	local function close()
		if closed then return end
		closed = true
		for _,c in ipairs(connections) do c:Disconnect() end
		table.clear(connections)
		table.clear(pending)
	end
	local function length(v)
		return math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z)
	end
	local function sameXZ(a,b)
		return math.abs(a.X-b.X)<0.01 and math.abs(a.Z-b.Z)<0.01
	end
	local function refresh()
		if closed then return false end
		if epoch ~= state.farmEpoch or session.feed.snapshot().state ~= "Running" then close() return false end
		local live, slot = tracked.world("puffs")
		if slot ~= session then close() return false end
		members = live
		local now = clock()
		for i=#pending,1,-1 do
			local p = pending[i]
			if now >= p.expires then table.remove(pending,i) continue end
			for model in pairs(members) do
				if model.Parent == slot.root and model:IsA("Model") and slot.order[model]
					and slot.order[model] > p.serial and (not p.generation or model:GetAttribute("Generation") == nil
						or model:GetAttribute("Generation") == p.generation)
					and sameXZ(model:GetPivot().Position,p.point) then
					table.remove(pending,i)
					break
				end
			end
		end
		return true
	end
	local function observe(a,b)
		if not refresh() then return end
		local d = length(a-b)
		if not (d >= 0 and d < math.huge) then return end
		local source
		for model in pairs(members) do
			if model.Parent == session.root and model:IsA("Model")
				and length(model:GetPivot().Position + Vector3.new(0,5,0)-a) < 0.01 then
				if source then return end
				source = model
			end
		end
		if not source then return end
		local value = source:GetAttribute("Generation")
		local generation = type(value) == "number" and value+1 or nil
		local eta = d^0.7/6+0.2
		if eta > 30 then return end -- local retention policy, not a game constant
		local due = clock()+eta
		for _,p in ipairs(pending) do
			if p.generation == generation and sameXZ(p.point,b) then return end
		end
		if #pending >= 128 then table.remove(pending,1) end
		table.insert(pending,{point=b,due=due,expires=due+0.75,generation=generation,serial=session.serial})
	end
	connections[1] = subscribe(observe)
	connections[2] = step:Connect(refresh)
	local function choose(position,actual)
		if not refresh() then return end
		if actual and members[actual] and actual.Parent == session.root then return actual end
		local best,distance
		for _,p in ipairs(pending) do
			local d = (p.point.X-position.X)^2+(p.point.Z-position.Z)^2
			if not distance or d < distance then best,distance = p,d end
		end
		if best then return nil,best.point,best.due end
	end
	return {choose=choose,close=close, running=function() return not closed end}
end
