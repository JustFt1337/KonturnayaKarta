// Compile the actual release without running it. Only the delimited, pure menu
// decision helpers are executed against local synthetic data.
import { LuauState } from "luau-web";
import { readFileSync } from "node:fs";
const source = readFileSync(process.argv[2] ?? "release", "utf8").replace(/\r\n/g, "\n");
const start = "\t\t-- Atlas R6 menu data adapter. Keep live state reads separate from the UI.";
const end = "\n\t\tall = {";
if (source.split(start).length !== 2) throw new Error("Missing/duplicate helper marker");
const from = source.indexOf(start), to = source.indexOf(end, from);
if (to < from) throw new Error("Missing helper end marker");
const helpers = source.slice(from, to);
const vm = await LuauState.createAsync();
try {
    vm.loadstring(source, "ReleaseCompileOnly", true);
    console.log("Release compiled (not executed)");
    const fixtures = readFileSync(new URL("./ReleaseMenuSpec.luau", import.meta.url), "utf8");
    const run = vm.loadstring(
        "local rbc\nlocal cfg = {rbc = {preset = 'Blue'}}\nlocal gameApi = {}\nrbc = {\n" +
        helpers + "\nblue={'Pine Tree Forest'}, red={'Rose Field'}, white={'Sunflower Field'}, bluebees={Basic=7, Cool=8}, cogupgrades={'Credit'}}\n" +
        fixtures,
        "ReleaseMenuSynthetic", true);
    const [count] = await run();
    console.log(count + " release menu assertions passed");
} finally {
    vm.destroy();
}
