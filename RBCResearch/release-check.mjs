// Compile the release without running it. Execute only the isolated RBC helpers
// and material handler against synthetic local data and fake dependencies.
import { LuauState } from "luau-web";
import { readFileSync } from "node:fs";
const source = readFileSync(process.argv[2] ?? "release", "utf8").replace(/\r\n/g, "\n");
const start = "\t\t-- Atlas R6 menu data adapter. Keep live state reads separate from the UI.";
const end = "\n\t\tall = {";
if (source.split(start).length !== 2) throw new Error("Missing/duplicate helper marker");
const from = source.indexOf(start), to = source.indexOf(end, from);
if (to < from) throw new Error("Missing helper end marker");
const helpers = source.slice(from, to);
const materialStart = source.indexOf("\t\tUseMaterials = function(round, target, cogType)", to);
const materialEnd = source.indexOf("\n\t\tHandleCogmowers = function", materialStart);
if (materialStart < 0 || materialEnd <= materialStart) throw new Error("Missing material handler");
const materials = source.slice(materialStart, materialEnd);
const editors = readFileSync(new URL("../KartaUI/integration/Editors.luau", import.meta.url), "utf8").replace(/\r\n/g, "\n");
if (!source.includes(editors)) throw new Error("Embedded KartaUI editors are stale");
const vm = await LuauState.createAsync();
try {
    vm.loadstring(source, "ReleaseCompileOnly", true);
    console.log("Release compiled (not executed)");
    const fixtures = readFileSync(new URL("./ReleaseMenuSpec.luau", import.meta.url), "utf8");
    const run = vm.loadstring(
        "local rbc\nlocal cfg = {rbc = {preset = 'Blue'}}\nlocal gameApi = {}\nlocal inventory, cache, tracked, buffs, logger, saveConfig, getFieldAt\nrbc = {\n" +
        helpers + "\n" + materials + "\nblue={'Pine Tree Forest'}, red={'Rose Field'}, white={'Sunflower Field'}, bluebees={Basic=7, Cool=8}, cogupgrades={'Credit'}}\n" +
        fixtures,
        "ReleaseMenuSynthetic", true);
    const [count] = await run();
    console.log(count + " release menu assertions passed");
} finally {
    vm.destroy();
}
