// Runs the built Stage 1 loader modules in Luau against a real local KKartaBot.
// Usage: node tests/loader_e2e_host.mjs origin cert token place user executor
//        stage1Final mode [staleStage1] [resultJson]
import { LuauState } from "luau-web";
import { readFileSync, writeFileSync } from "node:fs";
import { request as httpsRequest } from "node:https";
import assert from "node:assert/strict";

const [origin, certPath, token, place, user, executor, stage1Path, mode,
    stalePath, resultPath] = process.argv.slice(2);
assert.ok(origin && certPath && token && place && user && executor && stage1Path && mode,
    "missing E2E arguments");
const ca = readFileSync(certPath);
const stage1 = readFileSync(stage1Path, "utf8");
const staleStage1 = stalePath ? readFileSync(stalePath, "utf8") : null;
const originUrl = new URL(origin);
const stale = mode === "update";
let challengeRequests = 0;
let payloadRequests = 0;
let reportRequests = 0;
let failPayloadOnce = mode === "retry";
let responseId = 0;
const responses = new Map();

function extractModule(source, name) {
    const marker = `local ${name} = (function()\n`;
    const start = source.indexOf(marker);
    assert.ok(start >= 0, `missing ${name}`);
    const end = source.indexOf("\nend)()\n", start);
    assert.ok(end > start, `unterminated ${name}`);
    return source.slice(start, end + "\nend)()".length);
}

function extractDevice(source) {
    const marker = "local Device = (function()\n";
    const start = source.indexOf(marker);
    assert.ok(start >= 0, "missing Device");
    const end = source.indexOf("\nend)()", start);
    assert.ok(end > start, "unterminated Device");
    return source.slice(start, end + "\nend)()".length);
}

const modules = [
    extractModule(stage1, "_KKCrypto"),
    extractModule(stage1, "_KKAutoTamper"),
    extractModule(stage1, "_KKLoaderModule"),
    extractModule(stage1, "_KKLoaderFlow"),
    extractDevice(stage1),
].join("\n\n");

// The same JSON bridge used by tests/w2-https.mjs.
function toObject(value) {
    if (!value || typeof value !== "object") return value;
    const keys = value.keys();
    const out = keys.every(key => typeof key === "number") ? [] : Object.create(null);
    for (const key of keys) out[Array.isArray(out) ? key - 1 : key] = toObject(value.get(key));
    return out;
}
function httpSend(url, method, authorization, contentType, accept, body) {
    return new Promise((resolve, reject) => {
        const parsed = new URL(url);
        if (parsed.origin !== "https://getkarta.store") {
            reject(new Error("unexpected origin"));
            return;
        }
        if (method === "GET" && parsed.pathname === "/release" && stale && staleStage1 !== null) {
            const id = ++responseId;
            responses.set(id, staleStage1);
            resolve(`200:${staleStage1.length}:${id}`);
            return;
        }
        const headers = {};
        if (method === "POST") headers["Content-Type"] = contentType || "application/json";
        if (authorization) headers.Authorization = authorization;
        if (accept) headers.Accept = accept;
        const wire = body === undefined || body === null ? null : Buffer.from(body, "utf8");
        if (wire) headers["Content-Length"] = wire.length;
        const req = httpsRequest(originUrl.origin + parsed.pathname, {
            ca, method, headers, agent: false,
        }, res => {
            let raw = "";
            res.setEncoding("utf8");
            res.on("data", chunk => { raw += chunk; });
            res.on("end", () => {
                const path = parsed.pathname;
                if (path.endsWith("/loader/challenge")) challengeRequests += 1;
                if (path.endsWith("/loader/payload")) payloadRequests += 1;
                if (path.endsWith("/loader/report")) reportRequests += 1;
                if (path.endsWith("/loader/payload") && failPayloadOnce) {
                    // The server consumed the first payload. Drop the response
                    // so the client must open a fresh challenge.
                    failPayloadOnce = false;
                    resolve("0:0:0");
                    return;
                }
                const id = ++responseId;
                responses.set(id, raw);
                resolve(`${res.statusCode}:${raw.length}:${id}`);
            });
        });
        req.setTimeout(15000, () => req.destroy(new Error("timeout")));
        req.on("error", reject);
        if (wire) req.write(wire);
        req.end();
    });
}

let state;
const host = {
    send: async (url, method, authorization, contentType, accept, body) =>
        httpSend(url, method, authorization, contentType, accept, body),
    take: (id, offset, size) => {
        const raw = responses.get(Number(id)) || "";
        return raw.slice(offset, offset + size);
    },
    encode: data => JSON.stringify(toObject(data)),
    getToken: () => token,
    getMode: () => mode,
    getPlace: () => Number(place),
    getUser: () => Number(user),
    getExecutor: () => executor,
    identifyexecutor: () => "KartaE2E",
};
// LuauState rejects an empty source while a real executor's loadstring("")
// returns a function. Compile a harmless empty chunk for the anti-tamper scan.
host.loadstring = source => state.loadstring(source === "" ? "return nil" : source,
    "karta-e2e", false);
state = await LuauState.createAsync(host);
const scenario = readFileSync(new URL("./loader_e2e_scenario.luau", import.meta.url), "utf8");
// The extracted modules retain Luraph v15 attribute calls; mirror the SDK shims.
const attributes = `local __attribute = function() end
LPH_ATTRIBUTES = __attribute
ENCRYPT = __attribute
VM = __attribute
NONE = __attribute
PRESET = __attribute
FAST = __attribute
ERROR_HANDLING = __attribute
OPTIMIZE = __attribute
TRANSFORM = __attribute
`;
// Shadow os.clock for this deterministic harness only.
const source = "local os = { clock = function() return 0 end }\n" + attributes + modules + "\n" + scenario;
const run = state.loadstring(source, "karta-e2e-harness", true);
let result;
try {
    const returned = await run();
    result = Array.isArray(returned) ? returned[0] : returned;
    assert.equal(typeof result, "string", "scenario did not return a result");
    const lines = result.split("\n");
    assert.equal(lines[0], "ok=true", result);
    const expected = {
        full: [1, 1, 0], retry: [2, 2, 0], tamper_http: [1, 1, 0],
        timer: [1, 1, 1], update: [1, 0, 0], tamper_loadstring: [1, 1, 0],
        replay: [1, 2, 0],
    }[mode];
    assert.ok(expected, `unknown mode ${mode}`);
    assert.deepEqual([challengeRequests, payloadRequests, reportRequests], expected,
        "unexpected loader request sequence");
    if (resultPath) {
        const parsed = {};
        for (const line of lines.slice(1)) {
            const index = line.indexOf("=");
            if (index > 0) parsed[line.slice(0, index)] = line.slice(index + 1);
        }
        parsed.mode = mode;
        parsed.challengeRequests = challengeRequests;
        parsed.payloadRequests = payloadRequests;
        parsed.reportRequests = reportRequests;
        writeFileSync(resultPath, JSON.stringify(parsed));
    }
    console.log(`${mode} ok`);
} catch (error) {
    console.error(`${mode} failed:`, error && error.stack ? error.stack : error);
    process.exitCode = 1;
} finally {
    try { state.destroy(); } catch { /* wasm teardown after a failed chunk */ }
}
