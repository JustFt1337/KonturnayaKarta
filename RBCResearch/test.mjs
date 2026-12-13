// Usage: node test.mjs <generated Tests.luau>
import {LuauState} from "luau-web";
import {readFileSync} from "node:fs";
const vm = await LuauState.createAsync();
try {
    const run = vm.loadstring(readFileSync(process.argv[2],"utf8"),"SyntheticSpec",true);
    const [count] = await run();
    console.log(count+" assertions passed");
} finally {
    vm.destroy();
}
