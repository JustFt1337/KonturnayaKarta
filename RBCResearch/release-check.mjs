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
const dataEnd = source.indexOf("\n\t\tframe = localPlayer.", to);
if (dataEnd < 0) throw new Error("Missing preset tables");
const helpers = source.slice(from, dataEnd);
const handlerStart = source.indexOf("\t\tBuyDrives = function()", to);
const handlerEnd = source.indexOf("\n\t\tHandleCogmowers = function", handlerStart);
if (handlerStart < 0 || handlerEnd <= handlerStart) throw new Error("Missing drive or material handlers");
const mobEnd = source.indexOf("\n\t\tDefaultMask = function", handlerEnd);
const watchStart = source.indexOf("\twatchRbcMobs = function(enable)");
const watchEnd = source.indexOf("\n\tfindMeteor = function", watchStart);
if (mobEnd <= handlerEnd || watchStart < 0 || watchEnd <= watchStart) throw new Error("Missing RBC mob handlers");
const handlers = source.slice(handlerStart, mobEnd);
const inventoryStart = source.indexOf("inventory.Use = function(");
const inventoryEnd = source.indexOf("\nlocal function getTimer(", inventoryStart);
if (inventoryStart < 0 || inventoryEnd <= inventoryStart) throw new Error("Missing inventory use handler");
const inventoryUse = source.slice(inventoryStart, inventoryEnd);
const fieldStart = source.indexOf("setField = function(fieldName, reason)");
const fieldEnd = source.indexOf("-- END FARM FIELD", fieldStart);
const travelStart = source.indexOf("goToField = function(roundTools)");
const travelEnd = source.indexOf("-- BEGIN ROUTE ACTIONS", travelStart);
if (fieldStart < 0 || fieldEnd <= fieldStart || travelStart < 0 || travelEnd <= travelStart)
    throw new Error("Missing field selection or travel");
const fieldTravel = source.slice(fieldStart, fieldEnd) + "\n" + source.slice(travelStart, travelEnd);
const watcher = source.slice(watchStart, watchEnd);
const stepStart = source.indexOf("\tlocal function disableRBC()", handlerEnd);
const stepEnd = source.indexOf("\n\tlocal function findPartyMob(", stepStart);
if (stepStart < 0 || stepEnd <= stepStart) throw new Error("Missing RBC controller");
const controller = source.slice(stepStart, stepEnd);
const editors = readFileSync(new URL("../KartaUI/integration/Editors.luau", import.meta.url), "utf8").replace(/\r\n/g, "\n");
for (const name of ["integration/Views", "integration/Bridge", "dist/KartaUI"]) {
    const code = readFileSync(new URL("../KartaUI/" + name + ".luau", import.meta.url), "utf8").replace(/\r\n/g, "\n");
    if (!source.includes(code)) throw new Error("Stale release module: " + name);
}
if (!source.includes(editors)) throw new Error("Embedded KartaUI editors are stale");
// Protect the release against controls disappearing during KartaUI integration.
const defaults = source.match(/^\trbc = \{\n([\s\S]*?)^\t\},/m)?.[1];
const uiStart = source.indexOf("local rbcFolder = controls.rbc.AddFolder(");
const uiEnd = source.indexOf("rbcAmuletFolder.AddAmuletModal(", uiStart);
if (!defaults || uiStart < 0 || uiEnd < uiStart) throw new Error("Missing RBC settings or controls");
const uiBlock = source.slice(uiStart, uiEnd);
const prep = uiBlock.slice(uiBlock.indexOf('local prep = controls.rbc.AddFolder("Preparation"'), uiBlock.indexOf('local rbcBeePriorityFolder'));
for (const key of ["precise","precisemin","prepareshower","showerthreshold","showerround","preparescorch","scorchthreshold","scorchround"]) {
    if (!prep.includes('"rbc", "'+key+'"') || uiBlock.split('"rbc", "'+key+'"').length !== 2) throw new Error("Missing or repeated preparation control: "+key);
}
if (!prep.includes("ui.editors.starOrder") || source.includes("skipfieldmobs") || /getAggroMobs\(\)/.test(controller+handlers+helpers)) throw new Error("Stale RBC preparation or field dodge");
const keys = new Set([...defaults.matchAll(/^\t\t(\w+) = /gm)].map(m => m[1]));
const bound = new Set([...uiBlock.matchAll(/"rbc", "(\w+)"/g)].map(m => m[1]));
for (const key of bound) if (!keys.has(key)) throw new Error("Unknown RBC control: " + key);
if (!defaults.includes("whirligig = false,") || uiBlock.split('"rbc", "whirligig"').length !== 2)
    throw new Error("RBC Whirligig must be opt-in with a single control");
for (const [key, value] of Object.entries({
    combobeemode: '"Off"', combobeeprotect: "3", combobeeminround: "1", combobeeupgradesonly: "false",
})) {
    if (!defaults.includes(key + " = " + value + ",") || uiBlock.split('"rbc", "' + key + '"').length !== 2)
        throw new Error("Missing combo bee default or unique control for " + key);
}
if (!controller.includes("rbc.BeeChoice(challenge, data)") || !helpers.includes("rbc.ScoreBee(progress,candidate,id)"))
    throw new Error("Combo scoring is disconnected from the release bee selector");
const special = new Set(["beepriorities", "beepriorityrounds", "usedrives", "buydrives", "driverules", "dicerules", "scorchfirst", "usedice", "useglitter", "dicetype", "customdice", "materials", "upgrades"]);
for (const key of keys) {
    if (!bound.has(key) && !special.has(key)) throw new Error("Unbound RBC setting: " + key);
}
for (const key of special) {
    if (!keys.has(key) || !(editors.includes(key) || uiBlock.includes(key))) throw new Error("Missing RBC editor setting: " + key);
}
if (!bound.has("preset") || !uiBlock.includes('AddDropdown("Preset", { "Blue", "Red", "White" }'))
    throw new Error("Missing RBC preset selector");
console.log(keys.size + " RBC settings checked (" + bound.size + " direct bindings)");
const views = readFileSync(new URL("../KartaUI/integration/Views.luau", import.meta.url), "utf8");
const workspaceUI = readFileSync(new URL("../KartaUI/src/Workspace.luau", import.meta.url), "utf8");
const windowFold = readFileSync(new URL("../KartaUI/src/WindowFold.luau", import.meta.url), "utf8");
const launchStart = workspaceUI.indexOf("local fold = WindowFold(w, make, root,");
const launchEnd = workspaceUI.indexOf("function w:resize()", launchStart);
if (launchStart < 0 || launchEnd <= launchStart) throw new Error("Missing workspace launcher");
const launcher = workspaceUI.slice(launchStart, launchEnd);
if (!launcher.includes("function w:Minimize") || workspaceUI.includes("spring.Scale")) throw new Error("Workspace transition regression");
const launchSpec = `local WindowFold = (function()
${windowFold}
end)()
local function mountLauncher(w, root, gui, reveal, make)
    local O = UDim2.fromOffset
    w.gui = gui
${launcher}
    return fold.launcher
end`;
const widgets = readFileSync(new URL("../KartaUI/src/Widgets.luau", import.meta.url), "utf8");
const overlay = "local function mountOverlay(w,make) local O=UDim2.fromOffset local shade,retiring\n" + widgets.slice(widgets.indexOf("function w:Overlay("),widgets.indexOf("function w:Modal(")) + "\nend\n";
const picker = "local function mountPicker(w) local S={fold=string.lower} local O=UDim2.fromOffset\n" + widgets.slice(widgets.indexOf("function w:Choose("),widgets.indexOf("function w:Jump(")) + "\nend\n";
if (uiBlock.includes("Material Round Groups") || helpers.includes("RoundGroup")) throw new Error("Stale group overrides");
const groupPage = "local V = (function()\n" + views + "\nend)()\n";
for (const color of ["blue","red","white"]) {
    if (!uiBlock.includes("state.rbc." + color + ", nil, nil,")) throw new Error("Incomplete field options: " + color);
}
for (const stale of ["Equipment Settings", "Use Homepage fields", "Advanced field equipment", "First priority round"]) {
    if (uiBlock.includes(stale)) throw new Error("Obsolete control " + stale);
}
const editorStart = editors.indexOf("local effects = {");
const ranges = editors.slice(editors.indexOf("function E.roundText("), editors.indexOf("local function form("));
const editorEnd = editors.lastIndexOf("return E");
if (editorStart < 0 || editorEnd <= editorStart) throw new Error("Missing item editor");
const priorityEnd = editors.indexOf("function E.hive(");
if (priorityEnd < 0) throw new Error("Missing priority editor");
const itemEditor = editors.slice(0, priorityEnd) + "\nlocal form\n" + ranges + editors.slice(editorStart, editorEnd);
const outsideFrom = source.indexOf("\ttoyUse.Outside = function(kind)");
const outsideTo = source.indexOf("\n\tpickBoostedField = function", outsideFrom);
const stackFrom = source.indexOf("\t\ttoyUse.CanDonate = function(name)");
const stackTo = source.indexOf("\n\t\tlocal function discardStickers()", stackFrom);
if (outsideFrom < 0 || outsideTo <= outsideFrom || stackFrom < 0 || stackTo <= stackFrom)
    throw new Error("Missing RBC toy helpers");
const toys = source.slice(outsideFrom, outsideTo) + "\n" + source.slice(stackFrom, stackTo);
const cog = source.slice(source.indexOf("local function cogStats("),source.indexOf("local kinds = {[\"Ant Amulet\"]"));
const upgradeNames = uiBlock.match(/AddModal\("Configure Upgrades", (\{[\s\S]*?\}), 135, "RBC Upgrades"\)/)?.[1];
if (!upgradeNames || (upgradeNames.match(/"/g) || []).length < 120) throw new Error("Upgrade list incomplete");
const stubs = `local Vector2={new=function(x,y) return {X=x,Y=y} end}
local UDim2={}
local offsetMeta={__add=function(a,b) return UDim2.fromOffset(a.x+b.x,a.y+b.y) end}
function UDim2.fromOffset(x,y) return setmetatable({x=x,y=y},offsetMeta) end
local Color3={fromHex=function(x) return x end}
local upgradeNames=${upgradeNames}
`;
const timing = source.slice(source.indexOf("-- BEGIN FLIGHT TIMING"), source.indexOf("-- END FLIGHT TIMING"));
const vm = await LuauState.createAsync();
try {
    vm.loadstring(source, "ReleaseCompileOnly", true);
    console.log("Release compiled (not executed)");
    const fixtures = readFileSync(new URL("./ReleaseMenuSpec.luau", import.meta.url), "utf8")
        .replace("-- INSERT FIELD TRAVEL", () => fieldTravel)
        .replace("-- INSERT INVENTORY USE", () => inventoryUse)
        .replace("-- INSERT WORKSPACE LAUNCHER", () => launchSpec);
    const run = vm.loadstring(
        "local rbc, KartaUnlockerEngine\nlocal cfg = {rbc = {preset = 'Blue'}}\nlocal gameApi = {}\nlocal inventory, cache, tracked, buffs, logger, saveConfig, getFieldAt\nlocal position,vector,getHumanoid,TweenService,TweenInfo,Enum,CFrame\nlocal getRootPart, Vector3, distanceTo, goTo, task, secureCall, localPlayer\nlocal toyUse, state, useToyTimed, workspace, reportStatus, availableFields, mobCooldown, monsterSpawners, ui = {}, {}\nlocal controls, RunService, handleAmuletPopup\nlocal connections, watchRbcMobs, currentField, setField, goToField, farmStep, convertHoney\nlocal tokenPriority={autofarm={}}\n" + watcher + "\n" + toys + "\nrbc = {\n" +
        helpers + "\n" + handlers + "\n}\n" +
        timing + "\n" + controller + "\n" + cog + "\n" + stubs + overlay + picker + groupPage + itemEditor + "\nreturn (function()\n" + fixtures + "\nend)()",
        "ReleaseMenuSynthetic", true);
    const [count] = await run();
    console.log(count + " release menu assertions passed");
} finally {
    vm.destroy();
}
