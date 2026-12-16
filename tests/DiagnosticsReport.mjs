// Diagnostics report contract and secret redaction, using the real production block
// with small deterministic host stubs. No Roblox runtime is started.
import {readFileSync} from "node:fs";
import {LuauState} from "luau-web";

const source = readFileSync(process.argv[2] ?? "release", "utf8").replace(/\r\n/g, "\n");
const begin = "-- BEGIN DISCONNECT DIAGNOSTICS";
const end = "-- END DISCONNECT DIAGNOSTICS";
const i = source.indexOf(begin), j = source.indexOf(end, i);
if (i < 0 || j < i) throw Error("diagnostics block not found");
const diagnostics = source.slice(i, j + end.length);

if (!source.includes('ui.AddTab("Integrations", nil, true)')) {
    throw Error("Integrations tab is missing");
}
if (source.includes('ui.AddTab("Dashboard", nil, true)')) {
    throw Error("Dashboard is still a top-level tab");
}
if (!source.includes('telegramFolder = webhook.AddFolder("Telegram")')
    || !source.includes('dashboardFolder = webhook.AddFolder("Dashboard")')) {
    throw Error("Dashboard and Telegram sub-tabs are missing");
}
if (!source.includes('telegramFolder.AddTextBox("API Key"')
    || !source.includes('telegramFolder.AddButton("Check Connection"')
    || !source.includes('telegramFolder.AddButton("Send Diagnostic Report Now"')
    || !source.includes('telegramFolder.AddButton("Unlink API Key"')) {
    throw Error("Telegram integration controls are incomplete");
}
const exportBlock = source.slice(source.indexOf("function K.export(name)"), source.indexOf("function K.atlasRows()"));
if (!exportBlock.includes("data.settings.telegramApiKey = nil")
    || !exportBlock.includes("data.settings.webhook = nil")) {
    throw Error("Export does not explicitly exclude credential fields");
}

const vm = await LuauState.createAsync({});
try {
    const test = vm.loadstring(String.raw`
local key = "kk_" .. string.rep("Q", 43)
local webhook = "webhook-secret-1234567890"
HttpService = {
	GenerateGUID = function() return "12345678-1234-1234-1234-123456789abc" end,
}
function identifyexecutor() return "TestExecutor" end
function gcinfo() return 512 end
local player = {
	UserId = 4242, Name = "Tester",
	CoreStats = {Pollen = {Value = 25}, Capacity = {Value = 100}},
}
function player:GetNetworkPing() return 0.04 end
local localPlayer = player
local game = {PlaceId = 3719762683, JobId = "job-aaaaaaaa", PlaceVersion = 123}
local workspace = {FindFirstChild = function() return nil end}
local function getService(name)
	if name == "Stats" then
		return {
			GetTotalMemoryUsageMb = function() return 128.5 end,
			DataReceiveKbps = 10, DataSendKbps = 5,
		}
	end
	return {}
end
local K = {
	account = {key = "", telegramApiKey = key},
}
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
	webhook = {url = "https://example.invalid/" .. webhook},
	autofarm = {enabled = true, farmprecise = true, precisemin = 30},
	convert = {standInPrecise = false, standInPreciseAt = 75},
	misc = {autorejoin2 = true, console = false},
	rbc = {enabled = false, precise = false, autorejoin = false},
	serverhop = {enabled = false},
	vars = {movement = "Walk", walkspeed = 45},
}
local state = {
	targetStage = "Precision", targetFailure = "", config = "Default",
	farmEpoch = 7, passOwner = nil, disconnect = false,
}
local buffs = {}
local tracked = {
	precise2 = {}, precisegroup = {}, precisemark = {}, marks = {},
	tokens = {}, tokenlink = {}, bubbles = {},
	precisionStations = function() return {} end,
}
local threads = {list = {}}
local connections = {list = {}}
local tokenFilter = {list = {}}
currentFieldName = "Dandelion Field"
local ui = {services = nil}

${diagnostics}

local report = Stability._test.buildReport("disconnect", {message = "Lost connection. Please check your internet connection and try again. (Error Code: 277)"})
assert(report.schema == "kk.diagnostics.report/1")
assert(report.schema_revision == 2)
assert(report.report_id:match("^[%w_%-]+$"))
assert(report.app.name == "Konturnaya Karta")
assert(report.app.build == Stability.version().build)
assert(report.session.user_id == "4242")
assert(report.session.job_id == "job-aaaaaaaa")
assert(report.incident.error_code == "277")
assert(report.incident.message:find("internet connection", 1, true))
assert(report.summary.active_pass == nil)
assert(report.timeline and #report.timeline == 0)
assert(report.components.precision.present == false)
assert(report.components.tracked_total == 0)
assert(report.performance.memory.lua_heap_kb == 512)
assert(report.performance.memory.total_memory_mb == 128.5)
assert(report.performance.network.ping_ms == 40)
assert(report.timing.farm_trace.active == false)
assert(report.configuration.misc.autorejoin2 == true)
assert(report.configuration.autofarm.precisemin == 30)
assert(report.delivery.key_saved == true)
assert(report.movement ~= nil)
assert(report.background ~= nil and report.background.current ~= nil)
assert(report.diagnostics ~= nil and report.diagnostics.ring.window_s == 300)
assert(report.hypotheses ~= nil)
assert(report.hypotheses.unestablished_server_cause.observable == false)
assert(report.hypotheses.note:find("not conclusions", 1, true))

local function contains(value, needle)
	if type(value) == "string" then return value:find(needle, 1, true) ~= nil end
	if type(value) ~= "table" then return false end
	for k, v in pairs(value) do
		if contains(k, needle) or contains(v, needle) then return true end
	end
	return false
end
assert(not contains(report, key), "personal API key leaked into report")
assert(not contains(report, webhook), "webhook leaked into report")
assert(not contains(report, "Bearer "), "bearer token leaked into report")

local redacted = Stability._test.redact("Authorization: Bearer " .. key .. " api_key=" .. key .. " token=abc123")
assert(not redacted:find(key, 1, true))
assert(not redacted:find("abc123", 1, true))
assert(Stability._test.validKey(key))
assert(not Stability._test.validKey("not-a-key"))
assert(Stability._test.getKey() == key)
assert(Stability._test.reportErrorCode("Error Code: 277") == "277")
assert(Stability._test.reportErrorCode("plain message") == nil)

K.account.telegramApiKey = "   " .. key .. "   "
assert(Stability._test.getKey() == key)
print("Diagnostics report schema, redaction and metadata OK")
`, "DiagnosticsReport");
    await test();
    console.log("Diagnostics report tests OK");
} finally {
    vm.destroy();
}
