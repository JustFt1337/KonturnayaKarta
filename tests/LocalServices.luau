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

local hits = 0
local service
service = newLocalServices(signal, function(fps)
	hits += 1
	if hits == 1 then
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
assert(service.snapshot().queue.log.counts.Failed == 1)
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
local pages = newLocalServices(signal, function() samples += 1 end, function() return current end)
assert(pages.start())
signal.fire(0.5)
assert(renders == 1)
signal.fire(0.5)
assert(samples == 1 and renders == 1 and pages.snapshot().queue.active[1] == "Overview")
page.ticket += 2
signal.fire(0.1)
assert(renders == 1 and pages.snapshot().queue.log.counts.Cancelled == 1)
signal.fire(0.4)
assert(renders == 2)
signal.fire(0.5)
signal.fire(0.55)
assert(renders == 2 and pages.snapshot().queue.log.counts.Timeout == 1)
current = {refreshName = "FieldStats", refreshPeriod = 1, ticket = 1,
	refreshLocal = function() error("bad stats") end}
signal.fire(0.5)
signal.fire(0.5)
assert(pages.snapshot().queue.log.counts.Failed == 1)
current.refreshLocal = function() renders += 1 end
signal.fire(0.5)
signal.fire(0.5)
assert(renders == 3)
current.disposed = true
signal.fire(1)
assert(renders == 3)
current = page
signal.fire(1)
assert(#pages.snapshot().queue.active == 1)
local old = signal.fire
assert(pages.stop() and #pages.snapshot().queue.active == 0)
assert(pages.start())
old(1)
assert(renders == 3)
signal.fire(0.5)
assert(renders == 4 and pages.destroy() and signal.live == 0)
print("Local services: priority, expiry, ticket change, disposal and recovery OK")
