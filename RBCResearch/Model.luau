-- One owner, explicit logical ticks. Operation handles are unique by identity even across restarts.
local Policy = require(script.Parent.Policy)
local Model = {}
local phases = { Menu = true, Running = true, Complete = true, Lost = true }
function Model.new()
	local self = {}
	local state = { round = 0, revision = 0, phase = "Idle", now = 0, used = 0 }
	local log, pending, serial, dead = {}, nil, 0, false
	local function record(outcome, reason)
		serial += 1
		if #log == 32 then
			table.remove(log, 1)
		end
		table.insert(
			log,
			table.freeze({
				id = tostring(serial),
				name = outcome,
				reason = reason,
				round = state.round,
				tick = state.now,
				revision = state.revision,
			})
		)
		return outcome
	end
	local function finish(outcome, reason)
		pending = nil
		state.last = outcome
		return record(outcome, reason)
	end
	function self:Read()
		local result = table.clone(state)
		result.pending = pending ~= nil
		result.dead = dead
		return result
	end
	function self:Events()
		return table.clone(log)
	end
	function self:Update(event)
		if dead then
			return "Closed"
		end
		if event == nil then
			return record("Missing", "snapshot")
		end
		if type(event) ~= "table" then
			return record("Invalid", "snapshot")
		end
		if event.revision == nil or event.round == nil or event.phase == nil then
			return record("Missing", "snapshot")
		end
		local round = Policy.round(event.round)
		local context = event.contextRevision
		if not round or not Policy.integer(event.revision, 1) or type(event.phase) ~= "string" or not phases[event.phase] then
			return record("Invalid", "snapshot")
		end
		if context ~= nil and not Policy.integer(context, 1) then
			return record("Invalid", "contextRevision")
		end
		if event.revision == state.revision then
			return record(
				if state.round == round and state.phase == event.phase and state.contextRevision == context then "Duplicate" else "Conflict",
				"revision"
			)
		end
		if event.revision < state.revision or round < state.round then
			return record("Stale", "revision")
		end
		if state.phase == "Complete" or state.phase == "Lost" then
			return record("Rejected", "terminal")
		end
		local sameRound = round == state.round
		local samePhase = event.phase == state.phase
		if sameRound and state.phase == "Running" and event.phase == "Menu" then
			return record("Rejected", "phaseRegression")
		end
		if sameRound and samePhase and context ~= nil and state.contextRevision ~= nil and context < state.contextRevision then
			return record("Stale", "contextRevision")
		end
		-- A publication is harmless only when the producer explicitly supplies
		-- an unchanged semantic revision within the same round and phase.
		local unchanged = sameRound and samePhase and context ~= nil and context == state.contextRevision
		if not sameRound then
			state.used = 0
		end
		if not unchanged then
			state.last = nil
		end
		state.round = round
		state.phase = event.phase
		state.revision = event.revision
		state.contextRevision = context
		if pending and not unchanged then
			return finish("Changed", "snapshot")
		end
		return record("Updated", event.phase)
	end
	function self:Begin(duration, limit)
		if dead then
			return "Closed"
		end
		if pending then
			return record("Busy", "operation")
		end
		if state.phase ~= "Menu" then
			return record("Rejected", "phase")
		end
		local available = Policy.remaining(limit, state.used)
		if available == nil or not Policy.integer(duration, 1) or not Policy.integer(state.now + duration, 1) then
			return record("Invalid", "bounds")
		end
		if available == 0 then
			return record("Rejected", "limit")
		end
		local token = table.freeze({ revision = state.revision, deadline = state.now + duration })
		pending = token
		state.used += 1
		return record("Pending", "started"), token
	end
	function self:Advance(tick)
		if dead then
			return "Closed"
		end
		if not Policy.integer(tick, state.now) then
			return record("Invalid", "clock")
		end
		state.now = tick
		if pending and tick >= pending.deadline then
			return finish("Timeout", "deadline")
		end
		return if pending then "Pending" else "Idle"
	end
	function self:Resolve(token, confirmation)
		if dead then
			return "Closed"
		end
		if not pending or token ~= pending then
			return record("Stale", "response")
		end
		if confirmation == nil then
			return record("Missing", "confirmation")
		end
		if type(confirmation) ~= "boolean" then
			return record("Invalid", "confirmation")
		end
		return finish(if confirmation then "Success" else "Rejected", "confirmation")
	end
	function self:Cancel(token)
		if dead then
			return "Closed"
		end
		if not pending or token ~= pending then
			return record("Stale", "cancel")
		end
		return finish("Cancelled", "cancel")
	end
	function self:Destroy()
		if dead then
			return
		end
		dead = true
		pending = nil
		table.clear(log)
	end
	return self
end
return table.freeze(Model)
