-- World Tracker overlay. No remote, movement or ownership of the underlying feed.
-- A source adapter validates its own payload and calls observe(Start, End).
return function(tracked, state, clock, subscribe)
	local members, session = tracked.world("puffs")
	assert(session, "Puff tracker unavailable")
	local epoch, pending, connection = state.farmEpoch, {}, nil
	local closed = false
	local function close()
		if closed then return end
		closed = true
		if connection then connection:Disconnect() connection = nil end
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
			if now >= p.expires then
				table.remove(pending,i)
				continue
			end
			for model in pairs(members) do
				if model.Parent == slot.root and model:IsA("Model") and slot.order[model]
					and slot.order[model] > p.serial and sameXZ(model:GetPivot().Position,p.point) then
					table.remove(pending,i)
					break
				end
			end
		end
		return true
	end
	local function observe(a,b,confirmed)
		if not refresh() then return end
		local d = length(a-b)
		if not (d >= 0 and d < math.huge) then return end
		local source
		for model in pairs(members) do
			if model.Parent == session.root and model:IsA("Model")
				and length(model:GetPivot().Position + Vector3.new(0,5,0)-a) < 0.01 then
				if source then break end
				source = model
			end
		end
		-- A replicated launch may arrive after removal of its parent model.
		if not source and not confirmed then return end
		for _,p in ipairs(pending) do
			if sameXZ(p.start,a) and sameXZ(p.point,b) then return end
		end
		-- Client animation ends 0.3s earlier than the actual spawn.
		local eta = math.max(0.75,d^0.7/6+0.5)
		if eta > 30 then return end -- local retention policy, not a game constant
		local due = clock()+eta
		if #pending >= 128 then table.remove(pending,1) end
		table.insert(pending,{start=a,point=b,due=due,expires=due+1.25,serial=session.serial})
	end
	connection = subscribe(observe)
	local function choose(position,actual,priority)
		if not refresh() then return end
		if actual and members[actual] and actual.Parent == session.root then return actual end
		local best,distance,rank
		for _,p in ipairs(pending) do
			local d = (p.point.X-position.X)^2+(p.point.Z-position.Z)^2
			local tier = 1
			if priority then tier=priority(p.point) end
			if tier and (not best or tier<rank or tier==rank and d<distance) then
				best,distance,rank=p,d,tier
			end
		end
		if best then return nil,best.point,best.due,best.expires end
	end
	return {choose=choose,close=close, running=function() return not closed end}
end
