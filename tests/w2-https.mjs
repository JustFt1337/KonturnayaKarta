// The generated release is the source under test. Only the clock, sensors,
// scheduler and HttpService host are simulated. No live service is reachable.
import { LuauState } from "luau-web";
import { readFileSync } from "node:fs";
import { request } from "node:https";
import assert from "node:assert/strict";

const [origin, cert, index, mode] = process.argv.slice(2);
assert.match(origin, /^https:\/\/127\.0\.0\.1:\d+$/);
const ca = readFileSync(cert);
const bundle = readFileSync("release", "utf8").replaceAll("\r\n", "\n");
const device = bundle.split("local Device = (function()\n")[1].split("\nend)()")[0];
const statistics = bundle.split("-- BEGIN W2 STATISTICS\n")[1].split("-- END W2 STATISTICS")[0];
const extra = bundle.split("\tlocal Extra = (function()\n")[1].split("\n\tend)()\n\tlocal shared=ReplicatedStorage")[0];
assert.ok(statistics.includes("W2.Telemetry = (function()"));
const auth = "kkd_" + index.padStart(43, "0");
const routes = new Set(["/kk/v1/device", ...["permissions","capabilities","sessions","batches","end"].map(k=>"/kk/v2/"+k)]);
const requests = [];
let status, body, lost;
async function send(url, wire, header, now) {
    const path = new URL(url).pathname;
    assert.ok(url === "https://kk.michaelswarm.site" + path && routes.has(path));
    assert.ok(header === "Bearer " + auth);
    const bytes = Buffer.byteLength(wire);
    assert.ok(bytes <= (path.endsWith("batches") ? 131072 : 16384));
    return new Promise((resolve, reject) => {
        const req = request(origin + path, { ca, method:"POST", agent:false,
            headers: { "Content-Type":"application/json", "Content-Length":bytes, Authorization:header,
                "X-Test-Time":String(Math.floor(now)) } }, res => {
            let raw = "";
            res.on("data", chunk=>raw+=chunk);
            res.on("end", ()=>{
                status = res.statusCode;
                body = JSON.parse(raw);
                requests.push([path.split("/").at(-1),status]);
                if (mode==="full" && path.endsWith("batches") && status===202 && !lost) {
                    lost=wire;
                    status=0;
                    return resolve("");
                }
                if (lost && path.endsWith("batches") && lost!==true) {
                    assert.ok(lost===wire && status===200 && body.duplicate===true);
                    lost=true;
                }
                resolve(raw);
            });
        });
        req.setTimeout(5000, ()=>req.destroy());
        req.on("error",reject);
        req.end(wire);
    });
}
function toObject(value) {
    if (!value || typeof value !== "object") return value;
    const keys = value.keys();
    const out = keys.every(k=>typeof k==="number") ? [] : Object.create(null);
    for (const key of keys) out[Array.isArray(out) ? key-1 : key] = toObject(value.get(key));
    return out;
}
const entries = path => path ? path.split("/").reduce((o,k)=>o[k],body) : body;
const state = await LuauState.createAsync({
    send, token: auth, status:()=>status, mode,
    encode: data=>JSON.stringify(toObject(data)),
    count: p=>Object.keys(entries(p)).length,
    keyAt: (p,i)=>Object.keys(entries(p))[i],
    value: p=>entries(p), nested: p=>!!entries(p) && typeof entries(p)==="object",
});
try {
    const test = readFileSync("tests/W2Host.luau","utf8");
    const run = state.loadstring("local Device = (function()\n"+device+"\nend)()\n"+
        "local Extra = (function()\n"+extra+"\nend)()\n"+
        test.replace("-- INSERT W2",()=>statistics), "W2 loopback", true);
    await run();
    if (mode==="full") assert.ok(lost===true);
    console.log(mode, requests.map(r=>r.join("/")).join(" "));
} catch (error) {
    console.error(mode, requests.map(r=>r.join("/")).join(" "));
    throw error;
} finally {
    state.destroy();
}
