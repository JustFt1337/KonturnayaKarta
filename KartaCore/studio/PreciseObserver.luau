-- Server-side Studio diagnostics for an owned Target Practice simulation.
-- No discovery, networking or movement. One handle per authoritative cast.
local Observer = {}
local function valid(id)
	return (type(id)=="number" and id==id and math.abs(id)<math.huge)
		or (type(id)=="string" and #id>0 and #id<=96)
end

function Observer.new(clock, capacity)
	clock=clock or os.clock
	capacity=capacity or 256
	assert(capacity>=1 and capacity<=4096 and capacity%1==0)
	local active, owners, log, counts = {}, {}, {}, {}
	local serial, cursor, total, stopped = 0, 0, 0, false
	local function record(kind, cast, slot)
		counts[kind]=(counts[kind] or 0)+1
		total+=1
		cursor=cursor%capacity+1
		log[cursor]=table.freeze({
			seq=total, at=clock(), kind=kind, cast=cast and cast.seq,
			bee=cast and cast.bee, slot=slot, target=slot and cast.ids[slot],
			touched=cast and cast.n,
		})
	end
	local function reject(reason, cast, slot)
		record(reason,cast,slot)
		return nil,reason
	end
	local api={}
	function api.begin(bee, targets)
		if stopped then return reject("stopped") end
		if not valid(bee) then return reject("missingBee") end
		if type(targets)~="table" then return reject("invalidGroup") end
		local slots, ids, used={},{},{}
		for i,item in pairs(targets) do
			if i~=1 and i~=2 and i~=3 then return reject("extraSlot") end
			if type(item)~="table" or not valid(item.id) then return reject("missingId") end
			if owners[item] then return reject("alreadyOwned") end
			if used[item.id] then return reject("duplicateId") end
			used[item.id]=true
			slots[item]=i
			ids[i]=item.id
		end
		if not (ids[1] and ids[2] and ids[3]) then return reject("partialGroup") end
		if serial-(counts.closed or 0)>=capacity then return reject("capacity") end
		serial+=1
		local handle=table.freeze({})
		local cast={seq=serial,bee=bee,ids=ids,slots=slots,seen={},n=0,start=clock()}
		active[handle]=cast
		record("opened",cast)
		for i=1,3 do
			owners[targets[i]]=handle
			record("registered",cast,i)
		end
		return handle
	end
	function api.touch(handle,item)
		local cast=active[handle]
		if not cast then return reject("lateOrForeign") end
		local slot=cast.slots[item]
		if not slot then return reject("unexpectedId",cast) end
		if item.id~=cast.ids[slot] then return reject("changedId",cast,slot) end
		if cast.seen[slot] then return reject("duplicateTouch",cast,slot) end
		cast.seen[slot]=true
		cast.n+=1
		record("touch",cast,slot)
		if cast.n==3 then record("allTouched",cast) end
		return slot
	end
	-- Read only the original server objects, even if a caller reorders its list.
	function api.sample(handle)
		local cast=active[handle]
		if not cast then return reject("lateOrForeign") end
		for item,slot in pairs(cast.slots) do
			if item.activated==true and not cast.seen[slot] then api.touch(handle,item) end
		end
		return cast.n
	end
	function api.finish(handle,cancelled)
		local cast=active[handle]
		if not cast then return reject("lateOrForeign") end
		api.sample(handle)
		for item in pairs(cast.slots) do owners[item]=nil end
		active[handle]=nil
		record(cancelled and "cancelled" or cast.n==3 and "complete" or "incomplete",cast)
		for i=1,3 do
			if not cast.seen[i] then record("unobserved",cast,i) end
		end
		record("closed",cast)
		return cast.n,clock()-cast.start
	end
	function api.stop()
		if stopped then return end
		stopped=true
		for handle in pairs(active) do api.finish(handle,true) end
		record("stop")
	end
	function api.diagnostics()
		local events={}
		for i=math.max(1,total-capacity+1),total do
			table.insert(events,log[(i-1)%capacity+1])
		end
		return {events=events,counts=table.clone(counts),removed=total-#events,
			active=serial-(counts.closed or 0),stopped=stopped}
	end
	return table.freeze(api)
end
return table.freeze(Observer)
