-- Michael Swarm Studio only. Pass the owned LocalFX.OnClientEvent or a test signal.
-- Does not acquire remotes, move the player or schedule farming work.
return function(tracked, state, signal, clock, step)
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
					and slot.order[model] > p.serial and model:GetAttribute("Generation") == p.generation
					and sameXZ(model:GetPivot().Position,p.point) then
					table.remove(pending,i)
					break
				end
			end
		end
		return true
	end
	local function observe(name,data)
		if name ~= "PuffshroomSporeThrow" or type(data) ~= "table" then return end
		local a,b = data.Start,data.End
		if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then return end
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
		local generation = source and source:GetAttribute("Generation")
		if type(generation) ~= "number" then return end
		local eta = math.max(0.75,d^0.7/6+0.5)
		if eta > 30 then return end -- local retention policy, not a game constant
		local due = clock()+eta
		for _,p in ipairs(pending) do
			if p.generation == generation+1 and sameXZ(p.point,b) then return end
		end
		table.insert(pending,{point=b,due=due,expires=due+0.75,generation=generation+1,serial=session.serial})
	end
	connections[1] = signal:Connect(function(name,data)
		if not refresh() then return end
		if name == "__Batch" and type(data) == "table" then
			for _,entry in ipairs(data) do
				if type(entry) == "table" then observe(entry[1],entry[2]) end
			end
		else observe(name,data) end
	end)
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
	return {choose=choose,close=close}
end
