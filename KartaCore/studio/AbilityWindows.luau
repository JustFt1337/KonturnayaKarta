-- Isolated policy reference only. The executable integration is the
-- FARM ABILITY WINDOWS block in release; tests/farming.py executes that block.
-- Clock is local monotonic, precision age uses server time.
-- The 12s interval is an R6 scheduling preference, not the spire lifetime.
return function(state, signal, clock, serverTime)
	local epoch, untilTime, closed = state.farmEpoch
	local connection
	local function close()
		if closed then return end
		closed, untilTime = true, nil
		connection:Disconnect()
	end
	local function current()
		if epoch ~= state.farmEpoch then close() end
		return not closed
	end
	connection=signal:Connect(function(payload)
		if not current() or type(payload)~="table" then return end
		local x=payload["X-Flame"]
		if type(x)~="table" then return end
		if x.Action=="Use" then untilTime=clock()+12
		elseif x.Action=="Remove" then untilTime=nil end
	end)
	-- Bound selectors own field, reachability, avoid and cancellation checks.
	local function selectTarget(opts, snapshot, precise, cluster)
		if not current() or opts.cancelled or opts.rbc or opts.rbcPrep or opts.loot then return end
		local age=type(snapshot.start)=="number" and serverTime()-snapshot.start
		local stacks=snapshot.stacks
		local maintain=opts.precise and (not stacks or stacks<10 or (age and age>40))
		if untilTime and clock()>=untilTime then untilTime=nil end
		local active=untilTime and snapshot.aura and (opts.score==0 or
			(type(snapshot.score)=="number" and opts.score and snapshot.score<=opts.score))
		if maintain then
			local kind,item=precise()
			if kind then return kind,item end
		end
		if active and current() and not opts.cancelled then return cluster(15) end
	end
	return {selectTarget=selectTarget,close=close}
end
