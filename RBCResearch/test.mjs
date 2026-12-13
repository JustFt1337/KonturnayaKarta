// Usage: node test.mjs <generated Tests.luau>
import {LuauState} from "luau-web";
import {readFileSync} from "node:fs";
const vm = await LuauState.createAsync();
try {
    const run = vm.loadstring(readFileSync(process.argv[2],"utf8"),"SyntheticSpec",true);
    if (process.argv[3]) {
        vm.loadstring(readFileSync(process.argv[3], "utf8"), "StandaloneDemo", true);
        console.log("Standalone demo compiled (not executed)");
    }
    const [count] = await run();
    console.log(count+" assertions passed");
} finally {
    vm.destroy();
}
