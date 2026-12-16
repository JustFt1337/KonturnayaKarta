// Phase 2 diagnostics lifecycle, movement/background telemetry, failure handling and
// per-account/per-session recovery using the real production diagnostics block.
// No Roblox runtime is started. File, HTTP, task and input APIs are deterministic stubs.
import {readFileSync} from "node:fs";
import {LuauState} from "luau-web";

const source = readFileSync(process.argv[2] ?? "release", "utf8").replace(/\r\n/g, "\n");
const begin = "-- BEGIN DISCONNECT DIAGNOSTICS";
const end = "-- END DISCONNECT DIAGNOSTICS";
const i = source.indexOf(begin), j = source.indexOf(end, i);
if (i < 0 || j < i) throw Error("diagnostics block not found");
const diagnostics = source.slice(i, j + end.length);
if (!source.includes('pcall(Stability.exception, "thread:"')) {
    throw Error("background thread exceptions are not routed into diagnostics");
}

const prelude = String.raw`
local key = "kk_" .. string.rep("Q", 43)
local webhook = "webhook-secret-1234567890"
local files, dirs, writeCount, writeFailure, readFailure = {}, {}, 0, nil, nil
local function isfile(path) return files[path] ~= nil end
local function isfolder(path) return dirs[path] == true end
local function makefolder(path) dirs[path] = true end
local function listfiles(dir)
	local result = {}
	local prefix = dir .. "/"
	for path in pairs(files) do
		if path:sub(1, #prefix) == prefix then
			local rest = path:sub(#prefix + 1)
			if not rest:find("/", 1, true) and not rest:find("\\", 1, true) then
				result[#result + 1] = path
			end
		end
	end
	table.sort(result)
	return result
end
local function readfile(path)
	if readFailure and path:find(readFailure, 1, true) then
		error("simulated read failure: " .. path)
	end
	local value = files[path]
	if value == nil then error("missing file: " .. tostring(path)) end
	return value
end
local function writefile(path, raw)
	if writeFailure and path:find(writeFailure, 1, true) then
		error("simulated write failure: " .. path)
	end
	assert(path:sub(1, 2) == "KK", "test sandbox path escaped: " .. path)
	files[path] = raw
	writeCount += 1
end
local function delfile(path) files[path] = nil end

local function nextValue()
	if take() ~= "table" then return take() end
	local result = {}
	while true do
		local k = take()
		if not k then return result end
		result[k] = nextValue()
	end
end
local function encodeJson(value) return jsonEncodeHost(value) end
local function jsonEncodeHost(value)
	if type(value) ~= "table" then return quote(value) end
	local list = {}
	if #value > 0 then
		for i, item in ipairs(value) do list[i] = jsonEncodeHost(item) end
		return "[" .. table.concat(list, ",") .. "]"
	end
	for k, item in pairs(value) do
		list[#list + 1] = quote(tostring(k)) .. ":" .. jsonEncodeHost(item)
	end
	table.sort(list)
	return "{" .. table.concat(list, ",") .. "}"
end
local guidCounter = 0
HttpService = {
	GenerateGUID = function()
		guidCounter += 1
		return string.format("00000000-0000-0000-0000-%012d", guidCounter)
	end,
	JSONEncode = function(self, value) return jsonEncodeHost(value) end,
	JSONDecode = function(self, raw)
		parse(raw)
		return nextValue()
	end,
}

local taskThreads, delayed = {}, {}
local function newHandle()
	return {cancelled = false}
end
task = {}
function task.spawn(fn, ...)
	local handle = newHandle()
	local co = coroutine.create(fn)
	handle.thread = co
	taskThreads[#taskThreads + 1] = handle
	local ok, err = coroutine.resume(co, ...)
	if not ok then error(err, 0) end
	return handle
end
function task.wait(seconds) coroutine.yield("task.wait", seconds) end
function task.delay(seconds, fn, ...)
	local handle = newHandle()
	handle.seconds = seconds
	handle.fn = fn
	handle.args = table.pack(...)
	delayed[#delayed + 1] = handle
	return handle
end
function task.cancel(handle)
	if type(handle) == "table" then handle.cancelled = true end
end
local function runDelayed()
	local list = delayed
	delayed = {}
	for _, handle in ipairs(list) do
		if not handle.cancelled then
			local n = handle.args and handle.args.n or 0
			local args = {}
			for i = 1, n do args[i] = handle.args[i] end
			local ok, err = pcall(handle.fn, table.unpack(args, 1, n))
			if not ok then error(err, 0) end
		end
	end
end

local heartbeatConnections = {}
local function fireHeartbeat(dt)
	for _, connection in ipairs(heartbeatConnections) do
		if not connection.disconnected then connection.fn(dt) end
	end
end
RunService = {
	Heartbeat = {
		Connect = function(_, fn)
			local connection = {fn = fn, disconnected = false}
			function connection:Disconnect() self.disconnected = true end
			heartbeatConnections[#heartbeatConnections + 1] = connection
			return connection
		end,
	},
}

local Enum = {
	UserInputType = {Gamepad1 = "Gamepad1"},
	KeyCode = {Thumbstick1 = "Thumbstick1", Thumbstick2 = "Thumbstick2"},
}
local keysPressed = {{KeyCode = {Name = "W"}}}
local touchEnabled = false
UserInputService = {
	TouchEnabled = false,
	GetKeysPressed = function() return keysPressed end,
	GetGamepadState = function() return {} end,
}

local modifierValue = 16
local gameApi = {
	Cache = function(_, path)
		if path and path[1] == "ModifierCaches" then
			return {PlayerMovespeed = {_ = modifierValue}}
		end
		return {}
	end,
}

local humanoidState = {Name = "Running"}
local humanoid = {
	WalkSpeed = 45, Health = 100, MaxHealth = 100,
	Sit = false, PlatformStand = false, Jump = false,
	MoveDirection = {X = 1, Y = 0, Z = 0},
	WalkToPoint = {X = 12, Y = 0, Z = 34},
	FloorMaterial = {Name = "Grass"},
}
function humanoid:GetState() return humanoidState end
local rootPart = {AssemblyLinearVelocity = {X = 30, Y = 0, Z = 0}}
local character = {}
function character:FindFirstChild(name)
	if name == "Humanoid" then return humanoid end
	if name == "HumanoidRootPart" then return rootPart end
	return nil
end
function character:FindFirstChildOfClass(name)
	if name == "Humanoid" then return humanoid end
	return nil
end
local localPlayer = {UserId = 4242, Name = "Tester", Character = character}
function localPlayer:GetNetworkPing() return 0.04 end

local game = {PlaceId = 3719762683, JobId = "job-phase2", PlaceVersion = 123}
local workspace = {FindFirstChild = function() return nil end}
local stats = {GetTotalMemoryUsageMb = function() return 128.5 end, DataReceiveKbps = 10, DataSendKbps = 5}
local guiService = {
	GetErrorMessage = function() return "Lost connection. Please check your internet connection and try again." end,
	GetErrorType = function() return {Name = "ConnectionError"} end,
	GetErrorDetails = function() return {code = 277} end,
}
local function getService(name)
	if name == "Stats" then return stats end
	if name == "GuiService" then return guiService end
	return {}
end
local function identifyexecutor() return "Phase2Executor" end
local function gcinfo() return 512 end

local K = {account = {key = "", telegramApiKey = "", diagnosticsEnabled = true, kkAutoSend = false}}
function K.accountGet(name, default)
	local value = K.account[name]
	if value == nil then return default end
	return value
end
function K.accountSet(name, value)
	K.account[name] = value
	return true
end

local cfg = {
	vars = {
		movement = "Walk", walkspeedenabled = true, walkspeed = 45,
		walkdynamic = false, walkspeed2 = 1.5, tweenspeed = 6,
		jumpshortcuts = false, cannon = false,
	},
	autofarm = {
		enabled = false, autodig = false, trackprecise = false,
		farmprecise = true, farmprecisemark = true, precisemarkstand = false,
		precisemin = 30, farmposenabled = false, farmposition = false,
		autoxflame = false, autoscorchingstar = true,
	},
	convert = {standInPrecise = false, standInPreciseAt = 75, convertHoney = true, convertHoneyAt = 100},
	misc = {autorejoin2 = true, anonymous = false, console = false, farmmultiplefields = false},
	rbc = {enabled = false, precise = false, autorejoin = false},
	serverhop = {enabled = false},
	autoGlitter = {enabled = false},
	autoBlender = {enabled = false},
	ant = {enabled = false},
	planters = {enabled = false},
	autoquest = {enabled = false},
	detected = {fastraretween = false},
	face = {method = "Shift Lock"},
	webhook = {url = "https://example.invalid/" .. webhook, key = webhook},
}
local state = {
	config = "Default", stop = false, disconnect = false,
	farmEpoch = 1, targetStage = nil, targetFailure = "",
	passOwner = nil, farmTrace = nil,
}
function state.walkOwned() return false end

local threads = {list = {}}
function threads:Get(id) return self.list[id] end
local connections = {list = {}}
function connections:Get(id) return self.list[id] end
local tracked = {
	precise2 = {}, precisegroup = {}, precisemark = {}, marks = {},
	tokens = {}, tokenlink = {}, bubbles = {},
	precisionStations = function() return {} end,
}
local buffs = {}
local tokenFilter = {list = {}}
local ui = {services = nil, Notify = function() end}
local currentFieldName = "Dandelion Field"

local httpCalls = {}
local httpHang = false
local httpStatus = 202
local httpBody = "{}"
local function http_request(options)
	httpCalls[#httpCalls + 1] = options
	if httpHang then task.wait(999) end
	return {StatusCode = httpStatus, Body = httpBody}
end

local function readJsonFile(path)
	return HttpService:JSONDecode(readfile(path))
end
local function findTimeline(report, kind)
	for _, event in ipairs(report.timeline or {}) do
		if event.kind == kind then return event end
	end
	return nil
end
`;

async function runScenario(name, body) {
    let stream = [];
    function feed(value) {
        if (value && typeof value === "object") {
            stream.push("table");
            for (const [key, item] of Object.entries(value)) {
                stream.push(Array.isArray(value) ? Number(key) + 1 : key);
                feed(item);
            }
            stream.push(false);
        } else stream.push(typeof value, value);
    }
    const vm = await LuauState.createAsync({
        parse(raw) { stream = []; feed(JSON.parse(raw)); },
        take() { return stream.shift(); },
        quote(value) { return JSON.stringify(value); },
    });
    try {
        const test = vm.loadstring(prelude + "\n" + diagnostics + "\n" + body, name);
        await test();
        console.log(name + " OK");
    } finally {
        vm.destroy();
    }
}

await runScenario("DiagnosticsPhase2Live", String.raw`
K.account.diagnosticsEnabled = true
K.account.kkAutoSend = false
Stability.start()
assert(Stability.isEnabled())
assert(not Stability.isAutoSend())
assert(Stability._test.workerState().attached)
assert(Stability._test.workerState().heartbeat)
local paths = Stability._test.paths()
assert(paths.account_root:find("/accounts/4242", 1, true), "account scope missing")
assert(paths.account_root:find("KK/diagnostics", 1, true), "diagnostics root missing")

-- safeCopy preserves only numeric diagnostic counters, not secret-looking keys.
tracked.tokens = {a = 1, b = 2}
tracked.tokenlink = {a = 1}
tracked.dupedtokens = {a = 1, b = 2, c = 3}
local safe = Stability._test.sanitize({
	tokens = 12, tokenlink = 3, dupedtokens = 4,
	token = "secret-value", secretToken = "secret-value-2",
	nested = {tokens = 5, token = "secret-value-3"},
})
assert(safe.tokens == 12 and safe.tokenlink == 3 and safe.dupedtokens == 4)
assert(safe.token == "[REDACTED]" and safe.secretToken == "[REDACTED]")
assert(safe.nested.tokens == 5 and safe.nested.token == "[REDACTED]")
local safeStrings = Stability._test.sanitize({
	tokens = "7", tokenlink = ">=3", dupedtokens = "not-a-counter",
})
assert(safeStrings.tokens == "7" and safeStrings.tokenlink == ">=3")
assert(safeStrings.dupedtokens == "[REDACTED]")
Stability._test.addEvent("counter_event", {
	tokens = 12, tokenlink = 3, dupedtokens = 4,
	token = "hidden-token", accessToken = "hidden-access-token",
}, "info")

-- Manual movement with Farming disabled must still be collected.
cfg.autofarm.enabled = false
state.stop = false
state.walkOwned = function() return false end
threads.list["Autofarm"] = nil
threads.list["walkspeed"] = nil
keysPressed = {{KeyCode = {Name = "W"}}}
local writesBefore = writeCount
local httpBefore = #httpCalls
assert(Stability._test.collectOnce())
assert(Stability._test.collectOnce())
assert(writeCount == writesBefore, "collector wrote to disk")
assert(#httpCalls == httpBefore, "collector performed an HTTP request")

local report = Stability._test.buildReport("manual", nil)
assert(report.movement.current.source == "manual_input")
assert(report.movement.current.input.keyboard == true)
assert(report.movement.current.humanoid_walkspeed == 45)
assert(report.movement.current.physical_speed == 30)
assert(report.movement.current.character.alive == true)
assert(report.movement.current.humanoid_state == "Running")
assert(report.background.current.flags.autofarm_enabled == false)
assert(report.background.current.flags.autofarm_thread == false)
assert(report.components.tracked_tables.tokens == 2)
assert(report.components.tracked_tables.tokenlink == 1)
assert(report.components.tracked_tables.dupedtokens == 3)
local counterEvent = findTimeline(report, "counter_event")
assert(counterEvent.data.tokens == 12 and counterEvent.data.tokenlink == 3)
assert(counterEvent.data.dupedtokens == 4)
assert(counterEvent.data.token == "[REDACTED]")
assert(counterEvent.data.accessToken == "[REDACTED]")
assert(report.diagnostics.overhead.collect.count >= 2)
assert(report.diagnostics.collection.movement_samples >= 2)
assert(report.diagnostics.ring.window_s == 300)
assert(report.app.build == "2.0.0-diag.phase2")
assert(report.app.base_revision == "4cbab85")
assert(report.schema_revision == 2)
assert(report.schema == "kk.diagnostics.report/1")
assert(Stability.version().base_revision == "4cbab85")
assert(Stability.version().schema_revision == 2)

-- A movement setting change is recorded in settings history and timeline.
cfg.vars.walkspeed = 30
Stability._test.sampleSettings()
local settingsReport = Stability._test.buildReport("manual", nil)
assert(findTimeline(settingsReport, "settings") ~= nil, "settings change event missing")
local sawWalkSpeedChange = false
for _, entry in ipairs(settingsReport.movement.settings_changes or {}) do
	for _, change in ipairs(entry.changes or {}) do
		if change.field == "vars.walkspeed" and change.old == 45 and change.new == 30 then
			sawWalkSpeedChange = true
		end
	end
end
assert(sawWalkSpeedChange, "walkspeed setting change was not retained")

-- Automatic movement is distinguished from manual input.
state.walkOwned = function() return true end
assert(Stability._test.collectOnce())
local autoReport = Stability._test.buildReport("manual", nil)
assert(autoReport.movement.current.source == "automatic_walk")
assert(autoReport.movement.current.automatic_walk == true)
state.walkOwned = function() return false end

-- Stop Everything keeps diagnostics alive and is recorded with the live state.
state.stop = true
threads.list["walkspeed"] = coroutine.create(function() end)
assert(Stability._test.collectOnce())
Stability._test.sampleBackground()
local stopReport = Stability._test.buildReport("manual", nil)
assert(stopReport.movement.current.stop == true)
assert(stopReport.movement.current.source == "stop_everything")
local stopEvent = findTimeline(stopReport, "stop_everything")
assert(stopEvent and stopEvent.data.stop == true, "Stop Everything event missing")
assert(stopReport.background.current.stop == true)
assert(stopReport.background.current.flags.walkspeed_thread == true)
local sawConflict = false
for _, name in ipairs(stopReport.background.current.stop_scope_conflict_names or {}) do
	if name == "walkspeed" then sawConflict = true end
end
assert(sawConflict, "walkspeed thread was not reported while stopped")

-- Disabling Walk Speed is visible as configuration/thread state, including residual speed.
state.stop = false
cfg.vars.walkspeedenabled = false
threads.list["walkspeed"] = nil
assert(Stability._test.collectOnce())
Stability._test.sampleBackground()
local walkOffReport = Stability._test.buildReport("manual", nil)
assert(walkOffReport.movement.current.settings.walkspeedenabled == false)
assert(walkOffReport.movement.current.humanoid_walkspeed == 45)
assert(walkOffReport.background.current.flags.walkspeed_enabled == false)
assert(walkOffReport.background.current.flags.walkspeed_thread == false)

-- slow_frames counts every slow heartbeat interval, not one per sample.
state.stop = false
fireHeartbeat(0.06)
fireHeartbeat(0.2)
fireHeartbeat(0.01)
Stability._test.samplePerformance()
local perfReport = Stability._test.buildReport("manual", nil)
assert(perfReport.performance.slow_frames == 2, "slow_frames is not per frame")
assert(perfReport.performance.last_sample.slow_frames_since_last_sample == 2)

-- Exceptions from background threads are attributed and kept as critical events.
Stability.exception("thread:Auto Blender", "simulated background failure")
local exceptionReport = Stability._test.buildReport("manual", nil)
assert(exceptionReport.errors.by_source["thread:Auto Blender"] == 1)
local exceptionEvent = findTimeline(exceptionReport, "exception")
assert(exceptionEvent and exceptionEvent.data.source == "thread:Auto Blender")

-- Critical events survive a general-ring overflow.
Stability._test.addEvent("test_protected", {message = "critical-marker"}, "error")
for n = 1, 2600 do
	Stability._test.addEvent("routine", {n = n}, "info")
end
local overflow = Stability._test.buildReport("manual", nil)
assert(findTimeline(overflow, "test_protected") ~= nil, "critical event was evicted")

-- Normal shutdown must mark the client snapshot as clean.
local metaBefore = readJsonFile(paths.meta_path)
assert(metaBefore.running == true)
assert(Stability._test.flushNow())
Stability.stop()
local metaAfter = readJsonFile(paths.meta_path)
assert(metaAfter.running == false)
assert(metaAfter.capture == true)
assert(not Stability._test.workerState().attached)
assert(not Stability._test.workerState().heartbeat)
print("Phase 2 live diagnostics OK")
`);

await runScenario("DiagnosticsPhase2Disabled", String.raw`
K.account.diagnosticsEnabled = nil
K.account.kkAutoSend = nil
local initialWrites = writeCount
Stability.start()
assert(not Stability.isEnabled(), "capture must default to off")
assert(not Stability.isAutoSend(), "auto-send must default to off")
local workers = Stability._test.workerState()
assert(not workers.attached and workers.count == 0 and not workers.heartbeat)
assert(writeCount == initialWrites, "disabled capture wrote files")
assert(not Stability._test.collectOnce())
assert(Stability.beginIncident("ignored while off") == nil)
assert(Stability._test.addEvent("sample", {n = 1}) == nil)
assert(Stability._test.ringCounts().general == 0)

Stability.setEnabled(true)
assert(Stability.isEnabled())
workers = Stability._test.workerState()
assert(workers.attached and workers.count >= 3 and workers.heartbeat)
assert(writeCount > initialWrites)
assert(not Stability.isAutoSend())
assert(Stability._test.collectOnce())

local beforeDisable = writeCount
Stability.setEnabled(false)
assert(not Stability.isEnabled())
workers = Stability._test.workerState()
assert(not workers.attached and workers.count == 0 and not workers.heartbeat)
assert(writeCount > beforeDisable, "final capture snapshot was not written")
local afterDisable = writeCount
local counts = Stability._test.ringCounts()
assert(not Stability._test.collectOnce())
assert(Stability._test.addEvent("sample", {n = 2}) == nil)
Stability.log("Warning", "ignored after disable")
assert(Stability.beginIncident("ignored after disable") == nil)
assert(writeCount == afterDisable, "disabled diagnostics kept writing")
local afterCounts = Stability._test.ringCounts()
assert(afterCounts.general == counts.general and afterCounts.sequence == counts.sequence)
local meta = readJsonFile(Stability._test.paths().meta_path)
assert(meta.capture == false)
Stability.stop()
meta = readJsonFile(Stability._test.paths().meta_path)
assert(meta.running == false and meta.capture == false)
print("Phase 2 disabled diagnostics OK")
`);

await runScenario("DiagnosticsPhase2HungHttp", String.raw`
K.account.diagnosticsEnabled = true
K.account.telegramApiKey = key
K.account.kkAutoSend = false
Stability.start()
local reports = Stability._test.outboxFiles()
httpHang = true
local httpBefore = #httpCalls
assert(Stability.sendManualReport())
assert(#httpCalls > httpBefore, "manual send did not start an HTTP request")
assert(#Stability._test.outboxFiles() == 1, "manual report was not queued before send")
local hungCalls = #httpCalls
local writesBefore = writeCount
assert(Stability._test.sampleMovement())
assert(Stability._test.collectOnce())
assert(writeCount == writesBefore, "collection wrote while HTTP was hung")
assert(#httpCalls == hungCalls )
assert(Stability._test.flushNow())
assert(writeCount > writesBefore, "snapshot writer was blocked by hung HTTP")
assert(#httpCalls == hungCalls, "snapshot writer performed HTTP")
print("Phase 2 hung HTTP isolation OK")
`);

await runScenario("DiagnosticsPhase2BusyCancel", String.raw`
K.account.diagnosticsEnabled = true
K.account.telegramApiKey = key
K.account.kkAutoSend = false
Stability.start()
local paths = Stability._test.paths()
local report = Stability._test.buildReport("manual", nil)
report.delivery.manual = true
report.delivery.queued = true
files[paths.outbox_dir .. "/" .. Stability._test.sessionId() .. "." .. report.report_id .. ".json"]
	= HttpService:JSONEncode(report)
httpHang = true
local hung = task.spawn(function() Stability.processOutbox() end)
local busy = Stability._test.workerState()
assert(busy.outbox_busy and busy.outbox_busy_generation == busy.generation)
local httpBefore = #httpCalls
Stability.setEnabled(false)
assert(not Stability._test.workerState().outbox_busy, "stopCaptureWorkers left outboxBusy set")
Stability.setEnabled(true)
httpHang = false
local callsAfterEnable = #httpCalls
Stability.processOutbox()
assert(#httpCalls == callsAfterEnable + 1,
	"stale outboxBusy blocked the sender after diagnostics was re-enabled")
assert(#Stability._test.outboxFiles() == 0, "queued report was not sent after re-enable")
print("Phase 2 outboxBusy cancellation recovery OK")
`);

await runScenario("DiagnosticsPhase2PermanentReject", String.raw`
K.account.diagnosticsEnabled = true
K.account.telegramApiKey = key
K.account.kkAutoSend = false
Stability.start()
local paths = Stability._test.paths()
httpStatus = 400
httpBody = '{"ok":false,"error":"invalid_report"}'
assert(Stability.sendManualReport())
local rejected = listfiles(paths.rejected_dir)
assert(#rejected == 1, "permanent HTTP error did not create a local rejected report")
assert(#Stability._test.outboxFiles() == 0, "permanently rejected report stayed in outbox")
local rejectedReport = HttpService:JSONDecode(readfile(rejected[1]))
assert(rejectedReport.rejection.http_status == 400)
assert(rejectedReport.rejection.reason == "invalid_report")
assert(rejectedReport.delivery.permanent_error.reason == "invalid_report")

-- A failed rejected write keeps the evidence in outbox with a durable marker.
writeFailure = "/rejected/"
assert(Stability.sendManualReport())
assert(#Stability._test.outboxFiles() == 1)
assert(#listfiles(paths.rejected_dir) == 1)
local outboxName = Stability._test.outboxFiles()[1]
local marked = HttpService:JSONDecode(readfile(paths.outbox_dir .. "/" .. outboxName))
assert(marked.delivery.permanent_error.reason == "invalid_report")
local httpBefore = #httpCalls
writeFailure = nil
Stability.setKey(key)
Stability.processOutbox()
assert(#httpCalls == httpBefore, "a permanently rejected report was uploaded again")
assert(#Stability._test.outboxFiles() == 0)
assert(#listfiles(paths.rejected_dir) == 2)
print("Phase 2 permanent rejection retention OK")
`);

await runScenario("DiagnosticsPhase2KeyRotation", String.raw`
K.account.diagnosticsEnabled = true
K.account.telegramApiKey = key
K.account.kkAutoSend = false
Stability.start()
local paths = Stability._test.paths()
httpStatus = 401
httpBody = '{"ok":false,"error":"unauthorized"}'
assert(Stability.sendManualReport())
assert(#Stability._test.outboxFiles() == 1, "401 deleted the queued report")
local outboxName = Stability._test.outboxFiles()[1]
local queued = HttpService:JSONDecode(readfile(paths.outbox_dir .. "/" .. outboxName))
assert(queued.report_id ~= nil)
httpStatus = 200
httpBody = '{"ok":true}'
local newKey = "kk_" .. string.rep("Z", 43)
Stability.setKey(newKey)
local httpBefore = #httpCalls
Stability.processOutbox()
assert(#httpCalls == httpBefore + 1, "report was not retried with the new API key")
assert(httpCalls[#httpCalls].Headers.Authorization == "Bearer " .. newKey)
assert(#Stability._test.outboxFiles() == 0, "report was not removed after successful retry")
print("Phase 2 key rotation retry OK")
`);

await runScenario("DiagnosticsPhase2FileFailures", String.raw`
K.account.diagnosticsEnabled = true
Stability.start()

-- A failed pending write remains in memory and is retried by the writer path.
writeFailure = "/pending/"
local first = Stability.beginIncident("Lost connection. (Error Code: 277)")
assert(first ~= nil)
assert(#Stability._test.pendingFiles() == 0, "pending write unexpectedly succeeded")
writeFailure = nil
Stability._test.retryIncidents()
assert(#Stability._test.pendingFiles() > 0, "pending report was lost after write failure")

-- A failed outbox write must keep the pending file and allow a later retry.
writeFailure = "/outbox/"
Stability.updateIncident({
	status = "failed", reason = "confirmed_failure", terminal = true,
	attempts = {{number = 1, route = "same_job", outcome = "failed"}},
	history = {{status = "failed"}},
})
assert(first.delivery.queued == false)
assert(first.delivery.last_error == "outbox_write_failed")
assert(#Stability._test.pendingFiles() > 0, "pending report lost after failed outbox write")
assert(#Stability._test.outboxFiles() == 0, "outbox write should have failed")
Stability._test.retryIncidents()
Stability._test.retryIncidents()
assert(#Stability._test.pendingFiles() > 0, "pending report lost after repeated outbox failures")
writeFailure = nil
Stability._test.retryIncidents()
assert(#Stability._test.pendingFiles() == 0, "pending report was not moved after retry")
assert(#Stability._test.outboxFiles() == 1, "failed outbox report was not queued")

-- A transient read failure must not delete an outbox report.
K.account.telegramApiKey = key
K.account.kkAutoSend = true
local paths = Stability._test.paths()
local queuedName = Stability._test.outboxFiles()[1]
local queuedPath = paths.outbox_dir .. "/" .. queuedName
local httpBefore = #httpCalls
readFailure = "/outbox/"
Stability.processOutbox()
assert(files[queuedPath] ~= nil, "unreadable outbox report was deleted")
assert(#httpCalls == httpBefore, "unreadable report was uploaded")
readFailure = nil
Stability.processOutbox()
assert(files[queuedPath] == nil, "report was not sent after read recovered")
assert(#httpCalls == httpBefore + 1)
print("Phase 2 file failure recovery OK")
`);

await runScenario("DiagnosticsPhase2Recovery", String.raw`
local now = os.time()
local accountBase = "KK/diagnostics/accounts/4242"
local cleanId = string.rep("1", 32)
local crashId = string.rep("2", 32)
local activeId = string.rep("3", 32)
local pendingId = string.rep("a", 32)

local function metaFor(client, running, savedOffset)
	return {
		version = 2, user_id = "4242", client_id = client,
		build = "2.0.0-diag.phase2", base_revision = "4cbab85",
		started_at_utc = "2026-01-01T00:00:00Z", started_epoch = now - 120,
		saved_at_utc = "2026-01-01T00:01:00Z", saved_epoch = now - (savedOffset or 0),
		running = running, capture = true,
		place_id = "3719762683", job_id = "old-job",
	}
end
local function seedClient(client, running, savedOffset, events, movementHistory, settingsHistory)
	files[accountBase .. "/clients/" .. client .. ".json"] = HttpService:JSONEncode(metaFor(client, running, savedOffset))
	local ring = {
		version = 2, client_id = client, session_id = client,
		build = "2.0.0-diag.phase2", base_revision = "4cbab85",
		started_epoch = now - 120, started_at_utc = "2026-01-01T00:00:00Z",
		saved_epoch = now - (savedOffset or 0), saved_at_utc = "2026-01-01T00:01:00Z",
		running = running, capture = true, place_id = "3719762683",
		job_id = "old-job", user_id = "4242",
		events = events,
		movement = {
			current = {stop = false, source = "idle"},
			history = movementHistory or {},
		},
		background = {
			current = {stop = false, thread_names = {}, connections = {}, flags = {}},
			history = {}, settings_history = settingsHistory or {},
		},
		performance = {}, errors = {total = 0, warnings = 0, by_source = {}},
		configuration = {profile = "Default"},
		diagnostics = {build = "2.0.0-diag.phase2", schema_revision = 2},
	}
	files[accountBase .. "/ring/" .. client .. "-slot-0.json"] = HttpService:JSONEncode(ring)
	return ring
end

local cleanRing = seedClient(cleanId, false, 15, {
	{seq = 1, t_s = 2, at_utc = "2026-01-01T00:00:02Z", at_epoch = now - 50,
		kind = "clean_marker", level = "info", data = {marker = "clean"}},
	{seq = 2, t_s = 4, at_utc = "2026-01-01T00:00:04Z", at_epoch = now - 45,
		kind = "stop_everything", level = "info", critical = true, data = {stop = true}},
}, {
	{wall = now - 30, t = 90, humanoid_walkspeed = 16, physical_speed = 4,
		horizontal_speed = 4, source = "idle", stop = false},
}, {
	{wall = now - 25, t = 95, changes = {{field = "vars.walkspeed", old = 45, new = 30}}},
})
local crashRing = seedClient(crashId, true, 5, {
	{seq = 1, t_s = 3, at_utc = "2026-01-01T00:00:03Z", at_epoch = now - 40,
		kind = "crash_marker", level = "warn", data = {message = "last sample"}},
}, {
	{wall = now - 35, t = 85, humanoid_walkspeed = 45, physical_speed = 12,
		horizontal_speed = 10, source = "automatic_walk", stop = false},
}, {})
local activeRing = seedClient(activeId, true, 10, {
	{seq = 1, t_s = 1, at_utc = "2026-01-01T00:00:01Z", at_epoch = now - 10,
		kind = "active_marker", level = "info", data = {}},
}, {}, {})

local crashFingerprintA = Stability._test.crashReportFromSnapshot(crashId, crashRing)
local crashFingerprintB = Stability._test.crashReportFromSnapshot(crashId, crashRing)
assert(crashFingerprintA and crashFingerprintB)
assert(crashFingerprintA.report_id == "crash-" .. crashId)
assert(crashFingerprintA.report_id == crashFingerprintB.report_id)
assert(HttpService:JSONEncode(crashFingerprintA) == HttpService:JSONEncode(crashFingerprintB),
	"duplicate recovery can produce different crash report content")
assert(crashFingerprintA.movement ~= nil and crashFingerprintA.hypotheses ~= nil)

local foreignId = string.rep("4", 32)
local foreignAccount = "KK/diagnostics/accounts/9999"
files[foreignAccount .. "/clients/" .. foreignId .. ".json"] = HttpService:JSONEncode({
	version = 2, user_id = "9999", client_id = foreignId,
	saved_epoch = now, started_epoch = now - 60, running = false, capture = true,
})
local foreignPending = foreignAccount .. "/pending/" .. foreignId .. "." .. string.rep("b", 32) .. ".1.json"
files[foreignPending] = "{\"schema\":\"kk.diagnostics.report/1\",\"report_id\":\"" .. string.rep("b", 32) .. "\",\"session\":{\"user_id\":\"9999\"}}"

local pendingReport = {
	schema = "kk.diagnostics.report/1", schema_revision = 2,
	report_id = pendingId, kind = "manual",
	generated_at_utc = "2026-01-01T00:00:10Z", generated_epoch = now,
	app = {name = "Konturnaya Karta", build = "2.0.0-diag.phase2", place_id = "3719762683"},
	session = {id = cleanId, user_id = "4242", build = "2.0.0-diag.phase2", job_id = "old-job"},
	summary = {kind = "manual", recovery_status = "starting"},
	recovery = {status = "starting", revision = 1, attempts = {}, history = {}},
	delivery = {queued = false, manual = false, key_saved = false, auto_send = false, outbox_attempts = 0},
	timeline = {}, components = {}, configuration = {}, performance = {},
}
local cleanPendingPath = accountBase .. "/pending/" .. cleanId .. "." .. pendingId .. ".1.json"
files[cleanPendingPath] = HttpService:JSONEncode(pendingReport)

K.account.diagnosticsEnabled = true
K.account.kkAutoSend = false
writeFailure = "/outbox/"
Stability.start()
assert(Stability.isEnabled())
local paths = Stability._test.paths()
assert(paths.account_root:find("/accounts/4242", 1, true))

local restored = Stability._test.buildReport("manual", nil)
assert(findTimeline(restored, "clean_marker") ~= nil, "clean ring history was not restored")
assert(restored.diagnostics.ring.restored_from ~= nil, "restore source was not recorded")
assert(restored.diagnostics.ring.restored_from.client_id == cleanId)
assert(#restored.movement.history >= 1, "movement history was not restored")
assert(files[accountBase .. "/ring/" .. cleanId .. "-slot-0.json"] == nil, "restored clean ring was not retired")
assert(files[cleanPendingPath] ~= nil, "pending report was lost on failed outbox")
assert(#Stability._test.outboxFiles() == 0, "outbox write should have failed")

writeFailure = nil
assert(Stability._test.adoptPending(cleanId))
assert(files[cleanPendingPath] == nil, "pending report remained after successful adoption")
assert(#Stability._test.outboxFiles() == 1, "adopted pending report was not queued")

-- The active parallel client keeps updating its lease. It must not be touched.
local activeMetaPath = accountBase .. "/clients/" .. activeId .. ".json"
local activeMeta = readJsonFile(activeMetaPath)
activeMeta.saved_epoch += 100
files[activeMetaPath] = HttpService:JSONEncode(activeMeta)
runDelayed()

assert(files[activeMetaPath] ~= nil, "active parallel client metadata was removed")
assert(files[accountBase .. "/ring/" .. activeId .. "-slot-0.json"] ~= nil, "active parallel client ring was removed")
assert(files[accountBase .. "/clients/" .. crashId .. ".json"] == nil, "crashed client metadata was not retired")

local foundPending = false
local foundCrash = false
for _, name in ipairs(Stability._test.outboxFiles()) do
	local report = readJsonFile(paths.outbox_dir .. "/" .. name)
	if report.session and report.session.id == cleanId and report.report_id == pendingId then
		assert(report.recovery.status == "interrupted")
		foundPending = true
	elseif report.session and report.session.id == crashId then
		assert(report.kind == "unclean_shutdown")
		assert(report.movement ~= nil and report.background ~= nil and report.hypotheses ~= nil)
		assert(findTimeline(report, "crash_marker") ~= nil)
		foundCrash = true
	end
end
assert(foundPending, "interrupted pending report was not queued")
assert(foundCrash, "unclean shutdown report was not queued")
assert(files[foreignPending] ~= nil, "another Roblox account's pending report was touched")
for _, name in ipairs(Stability._test.outboxFiles()) do
	local report = readJsonFile(paths.outbox_dir .. "/" .. name)
	assert(not (report.session and report.session.user_id == "9999"), "another account's report was adopted")
end
print("Phase 2 recovery and client isolation OK")
`);

await runScenario("DiagnosticsPhase2Lease", String.raw`
local now = os.time()
local accountBase = "KK/diagnostics/accounts/4242"
local disabledId = string.rep("5", 32)
local activeId = string.rep("6", 32)
local function metaFor(client, running, capture, savedOffset)
	return {
		version = 2, user_id = "4242", client_id = client,
		build = "2.0.0-diag.phase2", base_revision = "4cbab85",
		started_at_utc = "2026-01-01T00:00:00Z", started_epoch = now - 120,
		saved_at_utc = "2026-01-01T00:01:00Z", saved_epoch = now - savedOffset,
		running = running, capture = capture, place_id = "3719762683", job_id = "old",
	}
end
local disabledReport = Stability._test.buildReport("manual", nil)
disabledReport.delivery.manual = true
disabledReport.delivery.queued = true
local activeReport = Stability._test.buildReport("manual", nil)
activeReport.delivery.manual = true
activeReport.delivery.queued = true
files[accountBase .. "/clients/" .. disabledId .. ".json"] = HttpService:JSONEncode(metaFor(disabledId, false, false, 10))
local disabledOutbox = accountBase .. "/outbox/" .. disabledId .. "." .. disabledReport.report_id .. ".json"
files[disabledOutbox] = HttpService:JSONEncode(disabledReport)
files[accountBase .. "/clients/" .. activeId .. ".json"] = HttpService:JSONEncode(metaFor(activeId, true, true, 5))
local activeOutbox = accountBase .. "/outbox/" .. activeId .. "." .. activeReport.report_id .. ".json"
files[activeOutbox] = HttpService:JSONEncode(activeReport)

K.account.diagnosticsEnabled = true
K.account.kkAutoSend = false
Stability.start()
local paths = Stability._test.paths()
local outs = Stability._test.outboxFiles()
assert(#outs == 1, "clean disabled-session report was not adopted")
local adopted = readJsonFile(paths.outbox_dir .. "/" .. outs[1])
assert(adopted.report_id == disabledReport.report_id)
assert(files[disabledOutbox] == nil, "disabled client outbox source was not retired")
assert(files[accountBase .. "/clients/" .. disabledId .. ".json"] == nil,
	"disabled client metadata was not retired")
assert(files[activeOutbox] ~= nil, "active parallel client outbox was touched")
assert(files[accountBase .. "/clients/" .. activeId .. ".json"] ~= nil)

local activeMetaPath = accountBase .. "/clients/" .. activeId .. ".json"
local activeMeta = readJsonFile(activeMetaPath)
activeMeta.saved_epoch += 100
files[activeMetaPath] = HttpService:JSONEncode(activeMeta)
runDelayed()
assert(files[activeOutbox] ~= nil, "active parallel client outbox was adopted after probe")
assert(files[activeMetaPath] ~= nil, "active parallel client lease was removed")

local currentMeta = readJsonFile(paths.meta_path)
assert(currentMeta.running == true and currentMeta.capture == true)
Stability.setEnabled(false)
currentMeta = readJsonFile(paths.meta_path)
assert(currentMeta.running == false and currentMeta.capture == false,
	"disable did not close the diagnostic lease")
assert(not Stability._test.workerState().attached)
Stability.setEnabled(true)
currentMeta = readJsonFile(paths.meta_path)
assert(currentMeta.running == true and currentMeta.capture == true,
	"re-enable did not reopen the diagnostic lease")
assert(Stability._test.workerState().attached)
print("Phase 2 lease, disabled recovery and parallel-client isolation OK")
`);

await runScenario("DiagnosticsPhase2Trim", String.raw`
local limit = 12000
local big = string.rep("x", 200)
local timeline = {
	{seq = 1, kind = "incident", level = "error", critical = true,
		data = {marker = "critical-early"}},
}
for i = 2, 100 do
	timeline[#timeline + 1] = {
		seq = i, kind = "noise", level = "info", data = {text = big},
	}
end
timeline[#timeline + 1] = {
	seq = 200, kind = "exception", level = "error", critical = true,
	data = {marker = "critical-late"},
}
local report = {
	schema = "kk.diagnostics.report/1", report_id = string.rep("t", 32),
	summary = {}, timeline = timeline,
	movement = {history = {}}, background = {history = {}, settings_history = {}},
	components = {big = string.rep("y", 5000)},
}
assert(#HttpService:JSONEncode(report) > limit)
local raw = Stability._test.trimForDisk(report, limit)
assert(#raw <= limit, "trimmed report is still over the limit")
local trimmed = HttpService:JSONDecode(raw)
local early, late = false, false
for _, event in ipairs(trimmed.timeline) do
	if event.kind == "incident" and event.data.marker == "critical-early" then early = true end
	if event.kind == "exception" and event.data.marker == "critical-late" then late = true end
end
assert(early and late, "critical event was dropped by trimForDisk")
assert(#trimmed.timeline < 100)

-- Even an oversized critical event keeps its envelope when its data must be compacted.
local oversized = {
	schema = "kk.diagnostics.report/1", report_id = string.rep("u", 32),
	summary = {}, timeline = {
		{seq = 1, kind = "exception", level = "error", critical = true,
			data = {text = string.rep("z", 30000)}},
	},
}
local compactedRaw = Stability._test.trimForDisk(oversized, 5000)
assert(#compactedRaw <= 5000)
local compacted = HttpService:JSONDecode(compactedRaw)
assert(#compacted.timeline == 1 and compacted.timeline[1].kind == "exception")
assert(compacted.timeline[1].data.trimmed == true)
print("Phase 2 report trimming preserves critical events OK")
`);

await runScenario("DiagnosticsPhase2Load", String.raw`
K.account.diagnosticsEnabled = true
K.account.kkAutoSend = false
Stability.start()
for _ = 1, 10 do Stability._test.collectOnce() end

local collectStart = os.clock()
for _ = 1, 1200 do Stability._test.collectOnce() end
local collectSeconds = os.clock() - collectStart

local buildStart = os.clock()
local report = Stability._test.buildReport("manual", nil)
local buildSeconds = os.clock() - buildStart
local encodeStart = os.clock()
local encoded = HttpService:JSONEncode(report)
local encodeSeconds = os.clock() - encodeStart
local flushStart = os.clock()
assert(Stability._test.flushNow())
local flushSeconds = os.clock() - flushStart

for i = 1, 2400 do Stability._test.addEvent("load", {n = i}, "info") end
local heavyBuildStart = os.clock()
local heavy = Stability._test.buildReport("manual", nil)
local heavyBuildSeconds = os.clock() - heavyBuildStart
local heavyEncodeStart = os.clock()
local heavyEncoded = HttpService:JSONEncode(heavy)
local heavyEncodeSeconds = os.clock() - heavyEncodeStart

assert(report.diagnostics.overhead.collect.count >= 1210)
assert(#encoded > 0 and #heavyEncoded > #encoded)
print(string.format(
	"LOAD 1200_collect_ms=%.2f per_collect_ms=%.3f build_ms=%.2f encode_ms=%.2f flush_ms=%.2f report_bytes=%d heavy_build_ms=%.2f heavy_encode_ms=%.2f heavy_report_bytes=%d",
	collectSeconds * 1000, collectSeconds * 1000 / 1200,
	buildSeconds * 1000, encodeSeconds * 1000, flushSeconds * 1000, #encoded,
	heavyBuildSeconds * 1000, heavyEncodeSeconds * 1000, #heavyEncoded))
`);
