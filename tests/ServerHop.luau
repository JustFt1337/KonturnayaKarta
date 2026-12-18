-- Server Hop controller, history and selection rules. The production core is
-- inserted by tests/serverhop.py; all devices and the clock are mocked.
-- INSERT CORE

local function deepCopy(value)
	if type(value) ~= "table" then return value end
	local out = {}
	for key, item in pairs(value) do out[key] = deepCopy(item) end
	return out
end

local function makeClient(options)
	options = options or {}
	local disk = options.disk or {}
	local currentJob = options.currentJob or "job-A"
	local settings = options.settings or {
		enabled = true,
		waitforworld = false,
		mindelay = 0,
		maxfailures = 2,
		avoidvisited = true,
		resethistory = 0,
		sprout = { enabled = true },
		vicious = { enabled = true },
		windy = { enabled = true },
		fireflies = { enabled = true },
	}
	local counters = {
		suspend = 0,
		resume = 0,
		watchers = 0,
		scan = {},
		farm = {},
		hop = {},
		actions = {},
		fetch = 0,
		loaded = 0,
		saved = 0,
		cleared = 0,
	}
	local now = 0
	local env = {
		settings = settings,
		disk = disk,
		counters = counters,
		scanResults = options.scanResults or {},
		candidates = options.candidates or {},
		hopResults = options.hopResults or {},
		fetchError = options.fetchError,
		ready = options.ready ~= false,
		blocked = options.blocked == true,
		waitLimit = options.waitLimit,
		onFarm = options.onFarm,
	}
	function env.getConfig() return settings end
	function env.clock() return now end
	function env.now() return now end
	function env.wait(seconds)
		now += seconds
		if env.waitLimit and now >= env.waitLimit then env.client.active = false end
		return true
	end
	function env.random(size)
		return options.random and options.random(size) or 1
	end
	function env.currentJobId() return currentJob end
	function env.setJob(id) currentJob = id end
	function env.placeId() return options.place or 1 end
	function env.fetchServers()
		counters.fetch += 1
		return env.candidates, env.fetchError
	end
	function env.loadSession()
		counters.loaded += 1
		return disk.data and deepCopy(disk.data) or nil
	end
	function env.saveSession(data)
		counters.saved += 1
		disk.data = deepCopy(data)
	end
	function env.clearSession()
		counters.cleared += 1
		disk.data = nil
	end
	function env.worldReady() return env.ready end
	function env.isBlocked() return env.blocked end
	function env.blockedReason() return "Blocked by test" end
	function env.scanEvent(id)
		table.insert(counters.scan, id)
		return env.scanResults[id]
	end
	function env.farmEvent(id, detail)
		table.insert(counters.farm, id)
		if env.onFarm then env.onFarm(id, detail, env.client) end
		env.wait(0.1)
		return true
	end
	function env.hop(target, why)
		table.insert(counters.hop, target or false)
		local result = table.remove(env.hopResults, 1)
		if type(result) == "function" then return result(target, why) end
		return result or { status = "failed", error = "mock failure" }
	end
	function env.setAction(action)
		table.insert(counters.actions, action == nil and "<nil>" or action)
		env.currentAction = action
	end
	function env.suspendNormal() counters.suspend += 1 end
	function env.resumeNormal() counters.resume += 1 end
	function env.refreshWatchers() counters.watchers += 1 end
	function env.onUpdate(client) env.lastDiagnostics = client:diagnostics() end
	function env.onAutoDisable(reason) counters.autoDisabled = reason end
	function env.log() end
	function env.notify() end
	local client = createServerHop(env)
	env.client = client
	return client, env
end

do
	local client, env = makeClient()
	assert(client:start())
	assert(client.active and env.counters.suspend == 1 and env.counters.watchers == 1)
	assert(env.disk.data and #env.disk.data.jobs == 1 and env.disk.data.jobs[1].id == "job-A")
	env.scanResults = {
		sprout = { field = "Dandelion Field" },
		vicious = { field = "Rose Field" },
	}
	local scan = client:scan()
	assert(scan.any and scan.events.sprout and scan.events.vicious)
	local id, detail, reason = client:chooseEvent(scan)
	assert(id == "vicious" and detail.field == "Rose Field")
	assert(string.find(reason, "priority chose Vicious Bee", 1, true))
	env.settings.hopRanks={Sprout=1,["Vicious Bee"]=2}
	assert(client:chooseEvent(scan)=="sprout")
	env.settings.hopRanks={}
	assert(client:chooseEvent(scan)=="vicious")
	env.settings.sprout.enabled = false
	env.settings.vicious.enabled = false
	env.settings.windy.enabled = true
	env.settings.fireflies.enabled = false
	env.scanResults = { windy = { field = "Coconut Field" } }
	local second = client:scan()
	assert(second.any and second.events.windy and not second.events.sprout)
	assert(env.counters.scan[#env.counters.scan] == "windy")
	env.settings.windy.enabled = false
	assert(not client:scan().any)
	client:stop("Disabled")
	assert(not client.active and env.counters.resume == 1 and env.counters.cleared == 1)
	assert(env.disk.data == nil and env.counters.actions[#env.counters.actions] == "<nil>")
	assert(client.state == "Stopped")
	print("Server Hop enable, disable, selected-event union and priority OK")
end

do
	local disk = { data = {
		version = 1, place = 1,
		jobs = { { id = "job-A", at = 1 }, { id = "job-B", at = 2 } },
		hops = 2, hopsSinceReset = 0, failures = 0, pending = false,
		eventsFound = 0, lastEvent = "", lastHopAt = 0, updatedAt = 2,
	} }
	local client, env = makeClient({ disk = disk, currentJob = "job-B" })
	assert(client:start())
	local target, why, skipped = client:chooseServer({
		{ id = "job-A" }, { id = "job-B" }, { id = "job-C" }, { id = "job-D" },
	}, "job-B")
	assert(target == "job-C" and why == "new server")
	assert(string.find(skipped, "1 visited", 1, true) and string.find(skipped, "1 current", 1, true))
	client.session.jobs = {
		{ id = "job-A", at = 1 }, { id = "job-B", at = 2 },
		{ id = "job-C", at = 3 }, { id = "job-D", at = 4 },
	}
	target, why = client:chooseServer({
		{ id = "job-A" }, { id = "job-B" }, { id = "job-C" }, { id = "job-D" },
	}, "job-B")
	assert(target == "job-A" and string.find(why, "reusing the oldest", 1, true))
	env.settings.avoidvisited = false
	target, why = client:chooseServer({ { id = "job-A" } }, "job-B")
	assert(target == "job-A" and string.find(why, "avoidance is disabled", 1, true))
	print("Server Hop visited history and JobId avoidance OK")
end

do
	local settings = {
		enabled = true, waitforworld = false, mindelay = 0, maxfailures = 3,
		avoidvisited = true, resethistory = 2,
		sprout = { enabled = true }, vicious = { enabled = true },
		windy = { enabled = true }, fireflies = { enabled = true },
	}
	local disk = {}
	local first, firstEnv = makeClient({ disk = disk, currentJob = "job-A", settings = settings })
	assert(first:start())
	firstEnv.candidates = { { id = "job-B" } }
	firstEnv.hopResults = { { status = "started" } }
	assert(first:hop() == "started")
	assert(disk.data.pending and disk.data.pending.target == "job-B")
	local second, secondEnv = makeClient({ disk = disk, currentJob = "job-B", settings = settings })
	assert(second:start())
	assert(disk.data.hops == 1 and disk.data.hopsSinceReset == 1 and disk.data.failures == 0)
	assert(#disk.data.jobs == 2 and disk.data.jobs[2].id == "job-B")
	secondEnv.candidates = { { id = "job-C" } }
	secondEnv.hopResults = { { status = "started" } }
	assert(second:hop() == "started")
	local third, _ = makeClient({ disk = disk, currentJob = "job-C", settings = settings })
	assert(third:start())
	assert(disk.data.hops == 2 and disk.data.hopsSinceReset == 0)
	assert(#disk.data.jobs == 1 and disk.data.jobs[1].id == "job-C")
	print("Server Hop history persistence and reset after N hops OK")
end

do
	local client, env = makeClient()
	env.settings.maxfailures = 2
	assert(client:start())
	env.candidates = { { id = "job-B" } }
	env.hopResults = {
		{ status = "failed", error = "No route" },
		{ status = "failed", error = "No route" },
	}
	assert(client:hop() == "failed" and client.active and client.session.failures == 1)
	assert(client:hop() == "failed" and not client.active and client.failureStop)
	assert(env.counters.autoDisabled and string.find(env.counters.autoDisabled,
		"Maximum consecutive hop failures", 1, true))
	assert(env.counters.resume == 1 and env.counters.cleared == 1)
	print("Server Hop repeated failures and automatic stop OK")
end

do
	local client, env = makeClient({ waitLimit = 1.5 })
	for _, id in ipairs({ "sprout", "vicious", "windy", "fireflies" }) do
		env.settings[id].enabled = false
	end
	assert(client:start())
	client:run()
	assert(env.counters.fetch == 0 and #env.counters.hop == 0 and client.state == "Waiting")
	print("Server Hop with no selected event does not hop OK")
end

do
	local client, env = makeClient({ waitLimit = 1.5, blocked = true })
	assert(client:start())
	client:run()
	assert(env.counters.fetch == 0 and #env.counters.hop == 0 and client.state == "Paused")
	print("Server Hop respects external stop lock OK")
end

do
	local client, env = makeClient({ waitLimit = 100 })
	env.settings.maxfailures = 1
	env.candidates = { { id = "job-B" } }
	env.hopResults = { { status = "started" } }
	assert(client:start())
	client:run()
	assert(env.counters.fetch == 1 and env.counters.hop[1] == "job-B")
	assert(env.counters.autoDisabled and string.find(env.counters.autoDisabled,
		"server did not change", 1, true))
	assert(not client.active)
	print("Server Hop recovers if a started teleport never leaves the server OK")
end

do
	local settings = {
		enabled = true, waitforworld = false, mindelay = 0, maxfailures = 1,
		avoidvisited = true, resethistory = 0,
		sprout = { enabled = true }, vicious = { enabled = true },
		windy = { enabled = true }, fireflies = { enabled = true },
	}
	local disk = { data = {
		version = 1, place = 1, jobs = { { id = "job-A", at = 1 } },
		hops = 0, hopsSinceReset = 0, failures = 0, eventsFound = 0,
		lastEvent = "", lastHopAt = 0, updatedAt = 1,
		pending = { fromJob = "job-A", target = "job-B", at = 1 },
	} }
	local client, env = makeClient({ disk = disk, currentJob = "job-A", settings = settings })
	assert(client:start())
	assert(client.session.failures == 1 and client.active)
	client:run()
	assert(not client.active and env.counters.autoDisabled)
	print("Server Hop same-server return counts as a hop failure OK")
end

do
	local client, env = makeClient({ waitLimit = 30 })
	env.settings.maxfailures = 1
	env.candidates = { { id = "job-B" } }
	env.hopResults = { { status = "failed", error = "No route" } }
	env.scanResults = { sprout = { field = "Dandelion Field" } }
	local stock={Turpentine=1,Glue=3}
	env.inventory=function() return table.clone(stock) end
	env.onFarm = function(id)
		stock.Turpentine,stock.Glue,stock.Oil=2,1,3
		env.scanResults[id] = nil
	end
	assert(client:start())
	client:run()
	assert(#env.counters.farm == 1 and env.counters.farm[1] == "sprout")
	assert(env.counters.fetch == 1 and env.counters.hop[1] == "job-B")
	assert(env.counters.autoDisabled and not client.active)
	assert(client.session.eventsFound == 1 and client.session.lastEvent == "sprout")
	assert(client.lastCompleted == "sprout")
	assert(client.session.loot.Turpentine==1 and client.session.loot.Oil==3 and not client.session.loot.Glue)
	local sawSprout = false
	for _, action in ipairs(env.counters.actions) do
		if action == "sprout" then sawSprout = true end
	end
	assert(sawSprout)
	assert(env.counters.actions[#env.counters.actions] == "<nil>")
	print("Server Hop event handoff, rescan and no-event hop OK")
end

do
	local client, env = makeClient()
	assert(client:start())
	client.session.jobs = {
		{ id = "job-A", at = 1 }, { id = "job-B", at = 2 }, { id = "job-C", at = 3 },
	}
	client.session.hopsSinceReset = 7
	client:resetSession()
	assert(#client.session.jobs == 1 and client.session.jobs[1].id == "job-A")
	assert(client.session.hopsSinceReset == 0 and env.disk.data.jobs[1].id == "job-A")
	print("Server Hop manual history reset OK")
end
