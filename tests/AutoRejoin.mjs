// Auto Rejoin flow: extracted production block with a deterministic virtual clock.
import {readFileSync} from "node:fs";
import {LuauState} from "luau-web";

const source = readFileSync(process.argv[2] ?? "release", "utf8").replace(/\r\n/g, "\n");
function section(start, end) {
    const i = source.indexOf(start), j = source.indexOf(end, i);
    if (i < 0 || j < i) throw Error(start);
    return source.slice(i, j + end.length);
}
const flowModule = section("-- BEGIN AUTO REJOIN FLOW", "-- END AUTO REJOIN FLOW");

const vm = await LuauState.createAsync({});
try {
    vm.loadstring(source, "CompileOnly", true);
    const test = vm.loadstring(String.raw`
${flowModule}

local function harness(behaviour, options)
	local env = {
		now = 0, timeline = {}, calls = {}, cancels = 0,
		beginCount = 0, beginMessage = nil, updates = 0,
	}
	function env.schedule(delay, fn)
		env.timeline[#env.timeline + 1] = {at = env.now + delay, fn = fn}
	end
	function env.advance(seconds)
		local target = env.now + seconds
		while true do
			local bestIndex, best
			for i, item in ipairs(env.timeline) do
				if item.at <= target and (not best or item.at < best.at) then
					bestIndex, best = i, item
				end
			end
			if not best then break end
			table.remove(env.timeline, bestIndex)
			env.now = best.at
			best.fn()
		end
		env.now = target
	end
	local game = {PlaceId = 1234, JobId = options and options.job or "job-1"}
	local player = {Name = "Tester", UserId = 1}
	local state = {disconnect = true}
	local enabled = true
	if options and options.autorejoin ~= nil then enabled = options.autorejoin end
	local cfg = {misc = {autorejoin2 = enabled}}
	if options and options.legacy then
		cfg.misc.autorejoin2 = false
		cfg.misc.autorejoin = true
	end
	local service = {}
	function service:TeleportCancel() env.cancels += 1 end
	function service:TeleportToPlaceInstance(place, job, target)
		env.calls[#env.calls + 1] = {kind = "same", place = place, job = job, player = target}
		if behaviour and behaviour.same then behaviour.same(env, place, job, target) end
	end
	function service:Teleport(place, target)
		env.calls[#env.calls + 1] = {kind = "public", place = place, player = target}
		if behaviour and behaviour.public then behaviour.public(env, place, target) end
	end
	local flow
	flow = newAutoRejoinFlow({
		state = state, service = service, player = player, game = game,
		task = {}, clock = function() return env.now end,
		after = env.schedule,
		config = function() return cfg end,
		begin = function(message) env.beginCount += 1; env.beginMessage = message end,
		update = function() env.updates += 1 end,
		event = function() end,
	})
	env.flow, env.service, env.game, env.state, env.cfg, env.player = flow, service, game, state, cfg, player
	return env
end

local function armFailure(env, at, resultName, message)
	env.schedule(at, function()
		env.flow:onTeleportInitFailed(env.player, resultName and {Name = resultName} or nil, message or "", env.game.PlaceId, nil)
	end)
end

do
	local env = harness(nil, {autorejoin = false})
	local result = env.flow:onDisconnect("You were kicked")
	assert(result.terminal and result.status == "disabled" and result.reason == "Auto Rejoin is disabled")
	assert(#env.calls == 0 and env.beginCount == 1)
	print("disabled branch reported without teleport OK")
end

do
	local env = harness(nil, {legacy = true})
	local result = env.flow:onDisconnect("Please check your internet connection and try again")
	assert(result.status == "disabled")
	assert(#env.calls == 0 and env.beginCount == 1)
	print("Atlas legacy misc.autorejoin does not enable main Auto Rejoin OK")
end

do
	local env = harness(nil, {autorejoin = true})
	env.state.rbcTransfer = {}
	local result = env.flow:onDisconnect("Please check your internet connection and try again")
	assert(result.terminal and result.status == "skipped")
	assert(result.reason == "conflict:rbc_transfer")
	assert(#env.calls == 0 and env.beginCount == 1)
	print("RBC transfer guard logged without competing teleport OK")
end

do
	local env = harness(nil, {autorejoin = true})
	env.state.serverHopTransfer = {}
	local result = env.flow:onDisconnect("Please check your internet connection and try again")
	assert(result.terminal and result.status == "skipped" and result.reason == "conflict:server_hop_transfer")
	assert(#env.calls == 0)
	print("Server Hop transfer guard logged without competing teleport OK")
end

do
	local env
	env = harness({
		same = function(h, place)
			armFailure(h, 0.1, "Failure", "route failed")
		end,
		public = function(h, place)
			h.schedule(0.2, function()
				h.flow:onTeleportState({Name = "Started"}, place, "")
			end)
		end,
	}, {autorejoin = true})
	local result = env.flow:onDisconnect("Please check your internet connection and try again")
	assert(result.status == "attempting" and result.network_likely)
	assert(#env.calls == 1 and env.calls[1].kind == "same")
	env.advance(1.1)
	assert(#env.calls == 2 and env.calls[1].kind == "same" and env.calls[2].kind == "public")
	env.advance(0.2)
	local snap = env.flow:snapshot()
	assert(snap.status == "teleport_started" and not snap.terminal)
	assert(snap.attempts[2].state == "Started")
	local confirmed = env.flow:confirm()
	assert(confirmed.terminal and confirmed.status == "confirmed")
	assert(#env.calls == 2)
	print("same JobId, public fallback and explicit confirmation OK")
end

do
	local env
	env = harness({
		public = function(h)
			armFailure(h, 0.05, "Failure", "still offline")
		end,
	}, {autorejoin = true, job = ""})
	local result = env.flow:onDisconnect("Please check your internet connection and try again")
	assert(#env.calls == 1 and env.calls[1].kind == "public")
	env.advance(0.05)
	-- 1s, 2s, 4s, 8s and 16s backoff before the sixth and final attempt.
	local expected = {1, 2, 4, 8, 16}
	for i, delay in ipairs(expected) do
		local snap = env.flow:snapshot()
		assert(snap.status == "waiting" and snap.delay_s == delay, "wrong backoff at " .. tostring(i))
		env.advance(delay)
		assert(#env.calls == i + 1, "retry did not fire at " .. tostring(i))
		env.advance(0.05)
	end
	local snap = env.flow:snapshot()
	assert(snap.terminal and snap.status == "exhausted", tostring(snap.status))
	assert(snap.attempt_count == 6 and #snap.attempts == 6)
	assert(#env.calls == 6)
	print("bounded retries with exponential backoff OK")
end

do
	local env
	env = harness({
		same = function(h) armFailure(h, 0.05, "Failure", "route gone") end,
		public = function(h) armFailure(h, 0.05, "GamePrivate", "private") end,
	}, {autorejoin = true})
	env.flow:onDisconnect("Please check your internet connection and try again")
	env.advance(1.2)
	local snap = env.flow:snapshot()
	assert(snap.terminal and snap.status == "failed" and snap.reason == "terminal:GamePrivate")
	assert(#env.calls == 2)
	print("terminal public failure stops retries OK")
end

do
	local env
	env = harness({
		public = function() end,
	}, {autorejoin = true, job = ""})
	env.flow:onDisconnect("Please check your internet connection and try again")
	env.advance(8)
	local snap = env.flow:snapshot()
	assert(not snap.terminal and snap.status == "waiting" and snap.reason == "timeout")
	env.advance(1)
	assert(#env.calls == 2)
	print("silent teleport timeout falls back to retry OK")
end

do
	local env
	env = harness({
		public = function(h)
			h.schedule(0.1, function()
				h.flow:onTeleportState({Name = "Started"}, h.game.PlaceId, "")
			end)
		end,
	}, {autorejoin = true, job = ""})
	env.flow:onDisconnect("Please check your internet connection and try again")
	env.advance(0.1)
	assert(not env.flow:snapshot().terminal)
	env.flow:onTeleportState({Name = "Failed"}, env.game.PlaceId, "")
	env.advance(1.1)
	local snap = env.flow:snapshot()
	assert(not snap.terminal and snap.status == "teleport_started")
	assert(#env.calls == 2)
	print("OnTeleport Failed after Started resumes recovery attempts OK")
end

do
	local env
	env = harness({
		public = function(h) armFailure(h, 0.05, "Failure", "no") end,
	}, {autorejoin = true, job = ""})
	env.flow:onDisconnect("You are banned from this experience")
	env.advance(0.1)
	local snap = env.flow:snapshot()
	assert(snap.terminal and snap.reason == "no")
	assert(#env.calls == 1 and snap.max_attempts == 1)
	print("non-network kick is attempted once, without unbounded retries OK")
end
`, "AutoRejoinTests");
    if (!test) throw Error("test script did not load");
    await test();
    console.log("Auto Rejoin flow tests OK");
} finally {
    vm.destroy();
}
