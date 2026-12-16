import { LuauState } from "luau-web";
import { readFileSync, mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { execFileSync } from "node:child_process";
import assert from "node:assert/strict";

const directory = mkdtempSync(join(tmpdir(), "kk-device-"));
const state = await LuauState.createAsync();
try {
    const bundle = join(directory, "phase-a");
    execFileSync("python3", ["KartaUI/account/build.py", bundle]);
    const src = readFileSync(bundle, "utf8");
    // Parse the full build, execute only the isolated device module.
    state.loadstring(src, "phase-a", true);
    assert.ok(src.indexOf("return UI.Account(") < src.indexOf("while not game:IsLoaded()"));
    assert.match(src, /kk\.attach\(ui\)\nui\.Mount\(\)\nK\.appearance\(ui\)\nkk\.reveal/);
    const device = readFileSync("KartaUI/account/Device.luau", "utf8");
    const test = state.loadstring(`
local Device = (function()
${device}
end)()
local token = "kkd_" .. string.rep("a",43)
local secret = string.rep("b",43)
local vault, copied, calls, pairs = nil, nil, 0, 0
local data = {
    begin = {user_code="ABCDEF3425", device_code=secret},
    wait = {pending=true},
    approve = {token=token},
    account = {username="tester", kkid=1, license={status="active"}},
    logout = {},
}
local http = {
    JSONDecode=function(_,v) return assert(data[v]) end,
    JSONEncode=function(_,v) assert(v.device_code == secret) return "poll" end,
}
local host = {
    copy=function(url) copied=url end,
    vault={
        read=function() return vault end,
        save=function(v) vault=v end,
        clear=function() vault=nil end,
    },
    request=function(req)
        calls += 1
        assert(req.Method == "POST" and req.Redirect == false)
        local route = assert(req.Url:match("^https://kk%.michaelswarm%.site/kk/v1/(.+)$"))
        local body
        if route == "pair" or route == "pair/poll" then
            assert(not req.Headers.Authorization)
            if route == "pair" then
                body="begin"
            else
                assert(req.Body=="poll")
                pairs += 1
                body=pairs==1 and "wait" or "approve"
            end
        else
            assert(req.Headers.Authorization=="Bearer " .. token)
            body = route=="device" and "account" or "logout"
        end
        return {StatusCode=200, Body=body}
    end,
}
local d=Device(host,http)
assert(not d.saved() and not Device({},http).canRemember)
assert(d.visit("recover")=="Copied" and copied=="https://kk.michaelswarm.site/recover")
assert(not pcall(d.visit, "https://example.org"))
local challenge=assert(d.begin())
assert(d.poll(challenge.device_code)==false)
local issued=assert(d.poll(challenge.device_code))
assert(d.check(issued).kkid==1 and vault==nil)
assert(d.accept(issued,false) and vault==nil)
assert(d.accept(issued,true) and Device(host,http).saved()==token)
assert(d.check().username=="tester")
assert(d.logout() and calls==6)
host.request=function() return {StatusCode=401} end
local result,_,denied=d.check()
assert(not result and denied)
assert(d.forget() and not d.saved())
host.request=function() error(secret) end
local value,reason=d.begin()
assert(value==nil and not reason:find(secret))
host.request=function() return {StatusCode=200, Body="unknown"} end
assert(not d.begin())
return true
`, "device-tests", true);
    assert.deepEqual(await test(), [true]);
    console.log("Phase A release compilation and device tests passed");
} finally {
    state.destroy();
    rmSync(directory, {force:true, recursive:true});
}
