import { LuauState } from "luau-web";
import { readFileSync, mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { execFileSync } from "node:child_process";
import assert from "node:assert/strict";

const directory = mkdtempSync(join(tmpdir(), "kk-device-"));
const python = process.env.KK_PYTHON || "python3";
const state = await LuauState.createAsync();
try {
    const bundle = join(directory, "phase-a");
    execFileSync(python, ["KartaUI/account/build.py", bundle]);
    const src = readFileSync(bundle, "utf8");
    // Parse the full build, execute only the isolated device module.
    state.loadstring(src, "phase-a", true);
    assert.ok(src.indexOf("return UI.Account(") < src.indexOf("while not game:IsLoaded()"));
    assert.match(src, /kk\.attach\(ui\)\nui\.Mount\(\)\nK\.appearance\(ui\)\nkk\.reveal/);
    const preview=join(directory,"preview");
    execFileSync(python,["KartaUI/account/build.py",preview,"--preview"]);
    state.loadstring(readFileSync(preview,"utf8"),"preview",true);
    const model=join(directory,"KartaPreview.rbxmx");
    const place=join(directory,"KartaPreview.rbxlx");
    execFileSync(python,["KartaUI/account/build.py",model,"--preview"]);
    execFileSync(python,["KartaUI/account/build.py",place,"--preview"]);
    const modelXml=readFileSync(model,"utf8");
    const placeXml=readFileSync(place,"utf8");
    assert.match(modelXml,/ProtectedString name="Source"/);
    assert.match(modelXml,/KartaPreview/);
    assert.match(placeXml,/class="StarterPlayer"/);
    assert.match(placeXml,/class="StarterPlayerScripts"/);
    assert.match(placeXml,/KartaPreview/);
    const startupSource=readFileSync(preview,"utf8");
    assert.doesNotMatch(startupSource,/LocaleId|Atlas|[А-Яа-яЁё]/);
    assert.match(startupSource,/username="KonturnayaKarta"/);
    const harness=readFileSync("KartaUI/account/HostTest.luau","utf8");
    const ui=readFileSync(preview,"utf8").split("-- Studio-only")[0];
    const startup=state.loadstring(harness.replace("-- INSERT UI",()=>ui),"startup",true);
    assert.deepEqual(await startup(),[true]);
    const custom=join(directory,"stage");
    execFileSync(python,["KartaUI/account/build.py",custom,"--origin","https://stage.example.org","--bot","KKdemo_bot"]);
    const configured=readFileSync(custom,"utf8");
    assert.ok(configured.includes('local site = "https://stage.example.org"'));
    assert.ok(configured.includes("https://t.me/KKdemo_bot"));
    assert.ok(!src.includes("https://t.me/KKarta_app"));
    const device = readFileSync("KartaUI/account/Device.luau", "utf8");
    const test = state.loadstring(`
local Device = (function()
${device}
end)()
local token = "kkd_" .. string.rep("a",43)
local secret = string.rep("b",43)
local vault, copied, calls, pairs = nil, nil, 0, 0
local data = {
    begin = {expires_in=600,user_code="ABCDEF3425", device_code=secret},
    wait = {pending=true},
    approve = {token=token},
    account = {username="KonturnayaKarta", kkid=1, state="active",profile="KonturnayaKarta",license={status="active",features={"stats"}}},
    logout = {},
    err_no_license = {error="no_license"},
    err_license_expired = {error="license_expired"},
    err_device_revoked = {error="device_revoked"},
    err_wait = {error="wait"},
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
assert(d.rememberDefault and not Device({},http).rememberDefault)
assert(d.link("pair","ABCDEF3425")=="https://kk.michaelswarm.site/pair#ABCDEF3425")
assert(not pcall(d.link,"pair",secret))
assert(not d.saved() and not Device({},http).canRemember)
assert(d.visit("recover")=="Copied" and copied=="https://kk.michaelswarm.site/recover")
assert(not pcall(d.visit, "https://example.org"))
local challenge=assert(d.begin())
assert(d.poll(challenge.device_code)==false)
local issued=assert(d.poll(challenge.device_code))
assert(d.check(issued).kkid==1 and vault==nil)
assert(d.accept(issued,false) and vault==nil)
assert(d.accept(issued,true) and Device(host,http).saved()==token)
assert(d.check().username=="KonturnayaKarta")
assert(d.logout() and calls==6 and not vault)
assert(d.accept(issued,true))
local restarted=Device(host,http)
assert(restarted.check(restarted.saved()).profile=="KonturnayaKarta" and pairs==2)
host.request=function() return {StatusCode=403,Body="err_no_license"} end
local inactive,_,problem,revoked=restarted.check(restarted.saved())
assert(not inactive and problem=="no_license" and not revoked and restarted.saved()==token)
host.request=function() return {StatusCode=403,Body="err_license_expired"} end
local expired,_,expiredCode=restarted.check(restarted.saved())
assert(not expired and expiredCode=="license_expired" and restarted.saved()==token)
host.request=function() return {StatusCode=401,Body="err_device_revoked"} end
local result,_,deniedCode,denied=d.check()
assert(not result and deniedCode=="device_revoked" and denied)
assert(d.forget() and not d.saved())
host.request=function() return {StatusCode=429,Body="err_wait"} end
assert(d.poll(secret)==false)
host.request=function() error(secret) end
local value,reason,code=d.begin()
assert(value==nil and code=="network" and not reason:find(secret))
host.request=function() return {StatusCode=200, Body="unknown"} end
local invalid,invalidReason,invalidCode=d.begin()
assert(not invalid and invalidReason=="Invalid response · retry" and invalidCode=="invalid")
host.request=function(r)
    assert(r.Url:match("/pair/poll$"))
    return {StatusCode=200,Body="logout"}
end
assert(d.cancel(secret))
local broken=Device({vault={read=function() error(secret) end,save=function() end,clear=function() end}},http)
assert(not broken.saved() and not broken.canRemember)
return true
`, "device-tests", true);
    assert.deepEqual(await test(), [true]);
    console.log("Phase A release compilation and device tests passed");
} finally {
    state.destroy();
    rmSync(directory, {force:true, recursive:true});
}
