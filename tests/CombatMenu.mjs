// Compare the release selector on a fixed matrix of bee offers. Pass a local
// ref as --compare <ref> for a direct check against another checkout's policy.
import assert from "node:assert/strict";
import {execFileSync} from "node:child_process";
import {readFileSync} from "node:fs";
import {LuauState} from "luau-web";

const source = readFileSync(new URL("../release", import.meta.url), "utf8");
const vm = await LuauState.createAsync();
async function replay(src, mode) {
    const start = src.indexOf("-- Atlas R6 menu data adapter.");
    const end = src.indexOf("frame = localPlayer.", start);
    assert.ok(start >= 0 && end > start);
    const run = vm.loadstring(`
local cfg = {rbc={combobeemode=..., combobeeprotect=10}}
local KartaUnlockerEngine = setmetatable({}, {__index=function() error("disabled combo lookup") end})
local rbc
rbc={
${src.slice(start,end)}
}
local results={}
local hive={x1={
    y1={Type="Basic",Lvl=13}, y2={Type="Cool",Lvl=11}, y3={Type="Digital",Lvl=5},
    y4={Type="Basic",Lvl=8,Traits={"Gifted"}}, y5={Type="Exhausted",Lvl=14},
    y6={Type="Basic",Lvl=18,Mutas={Movespeed=5}}, y7={Type="Basic",Lvl=7,Equips={"Hat"}},
}}
local data={Honeycomb=hive,HiveCombos={Active={{Name="Active",Slots={{1,1},{1,2},{1,7}}}}}}
local settings=cfg.rbc
settings.beepriorities={Digital=2,Basic=1,Cool=3,Exhausted=4}
settings.beepriorityrounds={Basic=6,Digital=4}
for _,preset in {"Blue","Red","White"} do
    settings.preset=preset
    for _,custom in {false,true} do
        settings.beeprioritiesenabled=custom
        for _,round in {1,4,6,25} do
            for _,selected in {false,true} do
                local run={Round=round,ActiveBees={x1={y3=selected}},ActiveUpgrades={{"Autocomplete",1}}}
                for a=1,7 do
                    for b=1,7 do
                        for c=1,7 do
                            if a==b or a==c or b==c or selected and (a==3 or b==3 or c==3) then continue end
                            run.ActiveBeeOptions={{1,a},{1,b},{1,c}}
                            local pick,reroll=rbc.BeeChoice(run,data)
                            assert(pick and pick.index>=1 and pick.index<=3 and type(reroll)=="boolean")
                            assert(not reroll or not selected and a~=3 and b~=3 and c~=3)
                            table.insert(results,tostring(pick.index)..(reroll and "R" or "K"))
                        end
                    end
                end
            end
        end
    end
end
return table.concat(results)
`, "CombatMenu", true);
    const [results] = await run(mode);
    return results;
}

try {
    const off = await replay(source,"Off");
    assert.equal(off.length / 2,7920);
    assert.ok(off === await replay(source,null), "missing mode differs from Off");
    if (process.argv[2] === "--compare") {
        const ref = process.argv[3];
        assert.match(ref,/^[0-9a-f]{7,40}$/);
        const previous = execFileSync("git",["show",ref+":release"],{encoding:"utf8",maxBuffer:16*1024*1024});
        assert.ok(off === await replay(previous,null), "Off changed selection or reroll vs "+ref);
        console.log("Compared Off against "+ref);
    }
    console.log("Combat menu: "+off.length/2+" bee selection and reroll cases passed");
} finally {
    vm.destroy();
}
