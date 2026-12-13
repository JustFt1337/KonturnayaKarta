// Compile the release without running it. Execute only the isolated RBC helpers
// and item editors and handlers against synthetic local data and fake dependencies.
import { LuauState } from "luau-web";
import { readFileSync } from "node:fs";
const source = readFileSync(process.argv[2] ?? "release", "utf8").replace(/\r\n/g, "\n");
const start = "\t\t-- Atlas R6 menu data adapter. Keep live state reads separate from the UI.";
const end = "\n\t\tall = {";
if (source.split(start).length !== 2) throw new Error("Missing/duplicate helper marker");
const from = source.indexOf(start), to = source.indexOf(end, from);
if (to < from) throw new Error("Missing helper end marker");
const helpers = source.slice(from, to);
const handlerStart = source.indexOf("\t\tBuyDrives = function()", to);
const handlerEnd = source.indexOf("\n\t\tHandleCogmowers = function", handlerStart);
if (handlerStart < 0 || handlerEnd <= handlerStart) throw new Error("Missing drive or material handlers");
const handlers = source.slice(handlerStart, handlerEnd);
const stepStart = source.indexOf("\tlocal function disableRBC()", handlerEnd);
const stepEnd = source.indexOf("\n\tlocal function findPartyMob(", stepStart);
if (stepStart < 0 || stepEnd <= stepStart) throw new Error("Missing RBC controller");
const controller = source.slice(stepStart, stepEnd);
const editors = readFileSync(new URL("../KartaUI/integration/Editors.luau", import.meta.url), "utf8").replace(/\r\n/g, "\n");
if (!source.includes(editors)) throw new Error("Embedded KartaUI editors are stale");
const editorStart = editors.indexOf("local namesByKind = {");
const editorEnd = editors.indexOf("local function suffix(", editorStart);
if (editorStart < 0 || editorEnd <= editorStart) throw new Error("Missing item editor");
const itemEditor = editors.slice(editorStart, editorEnd);
const outsideFrom = source.indexOf("\ttoyUse.Outside = function(kind)");
const outsideTo = source.indexOf("\n\tpickBoostedField = function", outsideFrom);
const stackFrom = source.indexOf("\t\ttoyUse.CanDonate = function(name)");
const stackTo = source.indexOf("\n\t\tlocal function discardStickers()", stackFrom);
if (outsideFrom < 0 || outsideTo <= outsideFrom || stackFrom < 0 || stackTo <= stackFrom)
    throw new Error("Missing RBC toy helpers");
const toys = source.slice(outsideFrom, outsideTo) + "\n" + source.slice(stackFrom, stackTo);
const vm = await LuauState.createAsync();
try {
    vm.loadstring(source, "ReleaseCompileOnly", true);
    console.log("Release compiled (not executed)");
    const fixtures = readFileSync(new URL("./ReleaseMenuSpec.luau", import.meta.url), "utf8");
    const run = vm.loadstring(
        "local rbc\nlocal cfg = {rbc = {preset = 'Blue'}}\nlocal gameApi = {}\nlocal inventory, cache, tracked, buffs, logger, saveConfig, getFieldAt\nlocal Vector3, distanceTo, goTo, task, secureCall, localPlayer\nlocal toyUse, state, useToyTimed, workspace, reportStatus, availableFields, mobCooldown, monsterSpawners, ui = {}, {}\nlocal controls, RunService, handleAmuletPopup\n" + toys + "\nrbc = {\n" +
        helpers + "\n" + handlers + "\nblue={'Pine Tree Forest'}, red={'Rose Field'}, white={'Sunflower Field'}, bluebees={Basic=7, Cool=8}, cogupgrades={'Credit'}}\n" +
        controller + "\nlocal E, form = {}, nil\n" + itemEditor + "\n" + fixtures,
        "ReleaseMenuSynthetic", true);
    const [count] = await run();
    console.log(count + " release menu assertions passed");
} finally {
    vm.destroy();
}
