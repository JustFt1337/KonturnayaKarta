local signal = {live = 0}
function signal:Connect(fn)
	if self.fail then error("connect failed") end
	assert(self.live == 0, "duplicate driver")
	self.live += 1
	self.fire = fn
	return {Disconnect = function()
		self.live -= 1
		assert(self.live == 0)
	end}
end

local hits, restartReason = 0, nil
local service
service = newLocalServices(signal, function(fps)
	hits += 1
	if hits == 1 then
		local restarted, reason = service.restart()
		restartReason = not restarted and reason
		assert(fps == 4)
		error("sample failed")
	elseif hits == 3 then
		assert(service.stop())
		assert(service.snapshot().state == "Stopping")
		assert(not service.start())
	end
end)
signal.fail = true
local ok, reason = service.start()
assert(not ok and reason == "InitFailed")
assert(service.snapshot().live == 0 and service.snapshot().queue.closed)
signal.fail = false
assert(service.start() and not service.start())
assert(service.snapshot().live == 2 and signal.live == 1)
for _ = 1,4 do signal.fire(0.25) end
assert(restartReason == "Busy" and service.snapshot().queue.log.counts.Failed == 1)
signal.fire(1)
assert(hits == 1 and service.snapshot().queue.metrics.retries == 1)
signal.fire(1)
assert(service.snapshot().queue.log.counts.Completed == 1)
local stale = signal.fire
signal.fire(1)
local stopped = service.snapshot()
assert(stopped.state == "Idle" and stopped.live == 0 and signal.live == 0)
assert(stopped.queue.closed and stopped.queue.log.counts.Cancelled == 1)
assert(service.start())
stale(1)
assert(hits == 3 and service.snapshot().queue.log.total == 0)
signal.fire(1)
assert(hits == 4)
for _ = 1, 25 do
	local old = signal.fire
	assert(service.stop() and service.stop() and service.start())
	old(1)
	assert(signal.live == 1 and hits == 4)
end
assert(service.destroy() and service.destroy() and not service.start())
signal.fire(1)
assert(hits == 4 and signal.live == 0 and service.snapshot().live == 0)
print("Local services: lifecycle, failure isolation, stale callbacks and restart OK")

local renders, samples = 0, 0
local page = {refreshName = "Overview", refreshPeriod = 0.5, ticket = 1}
local current = page
function page.refreshLocal() renders += 1 end
local pages = newLocalServices(signal, function() samples += 1 end, function() return current end, function() return 0 end)
assert(pages.start())
signal.fire(0.5)
signal.fire(0.5)
assert(renders == 2 and samples == 1 and pages.snapshot().live == 3)
page.ticket += 2
signal.fire(0.1)
local changed = pages.snapshot().queue.log
assert(renders == 2 and changed.events[#changed.events].detail == "View changed")
signal.fire(0.4)
assert(renders == 3)
current = {refreshName = "FieldStats", refreshPeriod = 1, ticket = 1,
	refreshLocal = function() error("bad stats") end}
signal.fire(0.5)
signal.fire(0.5)
assert(pages.snapshot().queue.log.counts.Failed == 1)
current.refreshLocal = function() renders += 1 end
signal.fire(4)
assert(renders == 4) -- no catch-up burst
current.disposed = true
signal.fire(1)
assert(renders == 4 and pages.snapshot().live == 2 and pages.snapshot().queue.size == 1)
current = page
signal.fire(0.5)
assert(pages.snapshot().queue.size == 2)
local old = signal.fire
assert(pages.stop() and #pages.snapshot().queue.active == 0)
assert(pages.start())
old(1)
assert(renders == 5)
signal.fire(0.5)
assert(renders == 6 and pages.destroy() and signal.live == 0)
print("Local services: periodic cadence, ticket change, disposal and recovery OK")

-- Exercise the release binding and actual Debug actions with synthetic signals.
local ui = {window = {current = nil}}
local actions, title, detail = {}
function ui.Notify(a, b) title, detail = a, b end
local debugFolder = {AddButton = function(label, fn) actions[label] = fn end}
bindBINDING(ui, {Heartbeat = signal}, {GetNetworkPing = function() return 0.042 end})
bindDEBUG(ui, nil, nil, ui, debugFolder)
assert(ui.services.start())
signal.fire(1)
assert(ui.status:find("42 ms", 1, true))
ui.window.current = {refreshName = "Overview", refreshPeriod = 0.5, ticket = 2,
	refreshLocal = function() error("synthetic", 0) end}
signal.fire(0.5)
local sections
ui.ShowScheduler = function(rows) sections = rows end
actions["Scheduler Report"]()
assert(#sections==4 and sections[1][2]:find("Running #1") and sections[1][2]:find("1 failed"))
assert(sections[2][2]:find("Peak 2") and sections[2][2]:find("max wait"))
assert(sections[3][2]:find("restored"))
assert(sections[4][2]:find("Overview") and sections[4][2]:find("synthetic"))
local late = signal.fire
actions["Restart Local Services"]()
assert(signal.live == 1 and ui.services.snapshot().run == 2)
late(1)
assert(ui.services.snapshot().queue.log.total == 0)
ui.window.dead = true
signal.fire(0.5)
assert(ui.services.snapshot().queue.log.total == 0)
assert(ui.services.destroy())
assert(not ui.services.restart() and signal.live == 0)
print("Local services: release binding, status, issue and restart actions OK")

-- Two owners competing for one synthetic signal. The loser must only unwind its own scope.
local owners = Registry.new()
local exclusive = {}
function exclusive:Connect(fn)
	local lease = assert(owners.add("Heartbeat", function() end))
	self.fire = fn
	return {Disconnect = function() assert(lease.cancel()) end}
end
local first = newLocalServices(exclusive, function() end)
local second = newLocalServices(exclusive, function() end)
assert(first.start())
local acquired, failure, _, message = second.start()
assert(not acquired and failure == "InitFailed" and string.find(message, "Duplicate"))
assert(owners.snapshot().live == 1 and second.snapshot().live == 0)
exclusive.fire(1)
assert(first.snapshot().queue.log.total == 1 and second.snapshot().queue.closed)
local oldDriver = exclusive.fire
assert(first.destroy() and second.start())
oldDriver(1)
assert(second.snapshot().queue.log.total == 0)
assert(second.destroy() and owners.snapshot().live == 0)
print("Local services: exclusive heartbeat conflict and handoff OK")

local slowFrames, slowDraws = 0, 0
local slowView = {ticket = 1, refreshPeriod = 0.5, refreshName = "Overview",
	refreshLocal = function() slowDraws += 1 end}
local slow = newLocalServices(signal, function() slowFrames += 1 end, function() return slowView end)
assert(slow.start())
for _ = 1, 5 do signal.fire(1) end
assert(slowFrames == 5 and slowDraws == 5, "status starved visible page")
assert(slow.destroy() and signal.live == 0)
print("Local services: no starvation at one frame per second OK")

local sampleCount, paintCount = 0, 0
local varied = {ticket = 1, refreshPeriod = 0.5, refreshName = "Overview",
	refreshLocal = function() paintCount += 1 end}
local unstable = newLocalServices(signal, function() sampleCount += 1 end, function() return varied end, function() return 0 end)
assert(unstable.start())
for _ = 1, 50 do
	for _, dt in {0.125, 0.125, 0.25, 0.5, 2.5} do signal.fire(dt) end
end
assert(sampleCount == 100 and paintCount == 150)
assert(unstable.snapshot().queue.size == 2 and unstable.destroy())
print("Local services: irregular frame cadence OK")

local host = {pages = {{sections = {}}}, window = {tab = 1, current = {tab = 1, section = 1}}}
local updates, failures, shows = {}, {}, 0
local a, b = {tab=1, section=1}, {tab=2, section=1}
local dirty = bridgeDirty(host, function(reason) table.insert(failures, reason) end)
host.services = newLocalServices(signal, function() end, nil, function() return 0 end, host.retryDirty)
function host.window:Invalidate(tab, section)
	table.insert(updates, tab .. "/" .. section)
	if #updates == 1 then dirty(a) dirty(a) end
end
function host.window:Show(tab, section, reset)
	assert(tab == 1 and section == 1 and reset)
	shows += 1
end
assert(host.services.start())
for _ = 1,1000 do dirty(a) end
dirty(b)
assert(#updates == 0 and host.services.snapshot().queue.size == 3)
signal.fire(0.01)
assert(table.concat(updates, ",") == "1/1,2/1")
signal.fire(0.01)
assert(#updates == 3 and host.services.snapshot().queue.metrics.coalesced == 1001)
dirty(a)
a.navDirty = true
dirty(a)
signal.fire(0.01)
assert(shows == 1 and not a.navDirty)
dirty(b)
local staleFrame = signal.fire
assert(host.services.restart())
staleFrame(1)
signal.fire(0.01)
assert(#updates == 3)
local sections = host.pages[1].sections
for i = 1,270 do
    sections[i] = {tab=3, section=i}
    dirty(sections[i])
end
dirty(sections[270])
local snapshot = host.services.snapshot().queue
assert(snapshot.size == 256 and snapshot.metrics.rejected == 16 and #failures == 0)
assert(sections[270].retryLayout)
signal.fire(0.01)
assert(#updates == 11 and host.services.snapshot().queue.metrics.stepStops == 1)
for _=1,36 do signal.fire(0.01) end
assert(#updates==273 and host.services.snapshot().recovered==15)
local unique = {}
for i=4,#updates do assert(not unique[updates[i]]) unique[updates[i]]=true end
for i=1,270 do assert(unique["3/"..i] and not sections[i].retryLayout) end
for i=1,270 do dirty(sections[i]) end
assert(host.services.restart())
signal.fire(0.1)
assert(#updates==273 and host.services.snapshot().recovered==0)
assert(host.services.destroy() and host.services.snapshot().queue.size == 0)
print("Bridge.dirty: coalescing, trailing update, restart, overload and budget OK")

local attempts = 0
local recovering = newLocalServices(signal, function()
    attempts += 1
    if attempts <= 3 then error("status error", 0) end
end, nil, function() return 0 end)
assert(recovering.start())
for _=1,20 do signal.fire(1) end
assert(attempts==3 and recovering.snapshot().queue.metrics.lastExhausted=="UIStatus")
assert(recovering.restart())
signal.fire(1)
assert(attempts==4 and recovering.snapshot().queue.log.counts.Completed==1 and recovering.destroy())
print("Local services: stopped repeated failures and recovered on restart")
