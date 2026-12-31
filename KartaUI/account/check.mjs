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
    // Check release byte parity after normalizing checkout line endings.
    const native=join(directory,"native");
    execFileSync(python,["KartaUI/account/build.py",native,"--origin","https://getkarta.store","--bot","KKarta_app"]);
    const live=readFileSync("release","utf8").replaceAll("\r\n","\n");
    assert.ok(live===readFileSync(native,"utf8"),"Regenerate native KK Account");
    const block=live.split("-- BEGIN NATIVE KK ACCOUNT")[1].split("-- END NATIVE KK ACCOUNT")[0];
    assert.ok(block.includes('local accountOrigin = "https://getkarta.store"'));
    assert.ok(block.includes('local site = "https://getkarta.store"'));
    assert.doesNotMatch(block.split("local Device = (function()")[1],/writefile|readfile|makefolder|WebSocket|_G\.(?!loading)|getgenv|print\(|warn\(|return bearer|vault\s*=\s*\{/);
    assert.ok(!live.includes("Approve demo") && !live.includes("local demo = {preview=true"));
    state.loadstring(live,"native",true);
    assert.doesNotMatch(block,/inspectFieldBadges|Telemetry[.]attach|Lab ·|readOverview|Start local statistics|Toggle Dashboard/);
    assert.equal(live.split("kk.attach(ui)").length,2);
    assert.equal(live.split("kk.reveal(ui.window)").length,2);
    assert.ok(block.includes("ResetOnSpawn=false") && block.includes("KKAccountMounted"));
    const waiting=src.slice(src.indexOf("if not game:IsLoaded()"),src.indexOf("local kk = (function()"));
    const style=src.slice(src.indexOf("local function launchStyle()"),src.indexOf("local accountOrigin ="));
    const readiness=state.loadstring(`
local now,loaded,active=0,false,true
local os={clock=function() return now end}
local task={wait=function(t) now+=t assert(now<3) end}
local loader={Enabled=true,FindFirstChild=function() return {Visible=now<1} end}
local gui={FindFirstChild=function(_,key)
    assert(loaded)
    if key=="LoadingScreenGui" and active then return loader end
    if key=="ScreenGui" then return {} end
end}
local game={IsLoaded=function() return loaded end,Loaded={Wait=function() loaded=true end},
    GetService=function() return {LocalPlayer={WaitForChild=function() return gui end},
    JSONDecode=function(_,s) assert(s=="valid") return {theme="Glacier",motion=true,scale=90} end} end}
local function waitReady()
${waiting}
end
waitReady()
assert(now>=1)
active=false now=0
waitReady()
assert(now==0)
local readfile=function(path) return path=="KK/backups/settings.1.json" and "valid" or "broken" end
${style}
local prefs=launchStyle()
assert(prefs.theme=="Glacier" and prefs.motion and prefs.scale==90)
readfile=nil
assert(launchStyle()==nil)
return true`, "readiness",true);
    assert.deepEqual(await readiness(),[true]);
    state.loadstring(src, "phase-a", true);
    const gate=src.indexOf("game.Loaded:Wait()");
    const loading=src.indexOf('gui:FindFirstChild("LoadingScreenGui")');
    assert.ok(gate>0 && gate<loading && loading<src.indexOf("return UI.Account("));
    assert.equal(src.split('"LoadingScreenGui"').length,2);
    assert.ok(src.includes("style = launchStyle()"));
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
    // Execute the actual Studio entry and its Profile callback. Compilation
    // alone misses an out-of-scope renderer, which Luau treats as a global.
    const previewHost=harness.split("-- INSERT UI")[0] + `
local script={GetAttribute=function() return nil end}
local getService=game.GetService
game.GetService=function(self,name)
    if name=="RunService" then return {IsStudio=function() return true end} end
    return getService(self,name)
end
http.JSONEncode=function(_,v) return v end
http.JSONDecode=function(_,v) return signals[v] end
local rendered=false
`;
    const exercise=startupSource.replace("local gate=UI.Account(demo)", `
local gate={previewData={username="Studio",kkid=1,used=1,license={slots=2},profile="First",
    seen=100,role="Member",badges={}},reveal=function() end}
UI.CreateApp=function(_,o)
    local view={box=function()return {}end,glass=function()return {}end,color=function()end,
        label=function()return {}end,button=function()end,appearance={},
        Action=function()end}
    o.Pages[2].sections[1].build(view,{host={},width=780,height=330})
    rendered=true
    return view
end`);
    assert.deepEqual(await state.loadstring(previewHost+exercise+"\nreturn rendered","preview-profile",true)(),[true]);
    const ui=src.split("local kk = (function()\n")[1].split("\n    return UI.Account({")[0];
    const startup=state.loadstring(harness.replace("-- INSERT UI",()=>ui),"startup",true);
    assert.deepEqual(await startup(),[true]);
    const nativeUI=live.split("local kk = (function()\n")[1].split("\n    return UI.Account({")[0];
    const nativeStartup=state.loadstring(harness.replace("-- INSERT UI",()=>nativeUI),"native-startup",true);
    assert.deepEqual(await nativeStartup(),[true]);
    const directHarness=harness.split('local pairCopy')[0]+`
local password
host.request=function(req)
    if req.Url:match("/pair$") then
        assert(password.Text=="" and req.Redirect==false)
        return {StatusCode=200,Body="poll"}
    end
    assert(req.Headers.Authorization=="Bearer "..key)
    return {StatusCode=200,Body="device"}
end
onWait=function(dt)
    if dt then return end
    for _,obj in objects do
        if obj.Name=="KK username or email" then obj.Text="test" end
        if obj.Name=="KK password" then password=obj obj.Text="dummy" end
    end
    assert(password.ClassName=="TextBox" and password.TextTransparency==1)
    click("SignIn")
end
signals.device.role="owner"
local api=UI.Account(host)
assert(api and saved and not opened)
player.UserId=2460494365
assert(not api.farmDirectory())
player.UserId=1582743553
assert(api.farmDirectory()=="KK/farm-reports/1_pid_MAIN")
signals.device.role="user"
assert(not api.farmDirectory())
return true`;
    assert.deepEqual(await state.loadstring(directHarness.replace("-- INSERT UI",()=>nativeUI),"native-login",true)(),[true]);
    const custom=join(directory,"stage");
    execFileSync(python,["KartaUI/account/build.py",custom,"--origin","https://stage.example.org","--bot","KKdemo_bot"]);
    const configured=readFileSync(custom,"utf8");
    assert.ok(configured.includes('local site = "https://stage.example.org"'));
    assert.ok(configured.includes("https://t.me/KKdemo_bot"));
    assert.ok(!configured.includes("vault = clientVault(),"));
    const customDevice=configured.split("local Device = (function()\n")[1].split("\nend)()")[0];
    const customLogin=state.loadstring(`
local Device=(function()
${customDevice}
end)()
local calls=0
local d=Device({request=function() calls+=1 end},{})
assert(not d.signIn("test","dummy") and calls==0)
return true`, "custom-origin",true);
    assert.deepEqual(await customLogin(),[true]);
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
    account = {username="KonturnayaKarta", kkid=1, used=1,profile_id="pid",seen=100,expires=200,state="active",profile="KonturnayaKarta",license={status="active",features={"stats"},slots=2}},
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
        local route = assert(req.Url:match("^https://getkarta%.store/kk/v1/(.+)$"))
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
local identity={roblox="123",username="Bee",display="Bee",kind="Desktop",name="KARTA Desktop"}
local direct=Device({request=function(req)
    assert(req.Redirect==false and req.Url=="https://getkarta.store/kk/v1/pair" and req.Body=="native")
    return {StatusCode=200,Body="approve"}
end},{JSONDecode=http.JSONDecode,JSONEncode=function(_,v)
    assert(v.mode=="device_login" and v.login=="test" and v.password=="demo" and v.approve)
    assert(v.roblox=="123" and v.username=="Bee" and v.display=="Bee" and v.kind=="Desktop" and v.name=="KARTA Desktop")
    return "native"
end},identity)
assert(direct.signIn("test","demo")==token)
data.account.roblox="123"
local hintHost={request=function(req)
    assert(req.Url:match("/kk/v1/device$") and req.Headers.Authorization=="Bearer "..token)
    return {StatusCode=200,Body="account"}
end}
local hinted=Device(hintHost,http,identity)
assert(hinted.check(token).kkid==1)
data.account.roblox="456"
local wrongProfile,_,wrongProfileCode,wrongProfileDenied=hinted.check(token)
assert(not wrongProfile and wrongProfileCode=="profile" and wrongProfileDenied)
data.account.roblox=nil
local d=Device(host,http)
assert(d.rememberDefault and not Device({},http).rememberDefault)
assert(d.link("pair","ABCDEF3425")=="https://getkarta.store/pair#ABCDEF3425")
for _,route in {"account","activate","profiles","devices","register","stats","license"} do
    assert(d.link(route)=="https://getkarta.store/"..route)
end
for _,old in {token, "https://previous.invalid|"..token, "https://getkarta.store.invalid|"..token} do
    vault=old
    assert(not d.saved() and calls==0)
end
vault=nil
assert(not pcall(d.link,"pair",secret))
assert(not d.saved() and not Device({},http).canRemember)
assert(d.visit("recover")=="Copied" and copied=="https://getkarta.store/recover")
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
for _,pair in {{410,"expired"},{503,"server"},{429,"rate"},{403,"denied"}} do
    host.request=function() return {StatusCode=pair[1],Body=""} end
    local response,_,reasonCode=d.begin()
    assert(not response and reasonCode==pair[2])
end
for _,error in {"account_suspended","limit","profile","license_revoked","feature","device_expired"} do
    data.problem={error=error}
    host.request=function() return {StatusCode=error=="device_expired" and 401 or 403,Body="problem"} end
    local response,message,kind=d.check(token)
    assert(not response and kind==error and #message>0)
end
-- Owner reports keep their original schema and error mapping.
local reports=Device(host,{JSONDecode=http.JSONDecode,JSONEncode=function(_,body)
    if body.schema==1 then return "diag" end
    assert(body.schema==2 and body.index==1 and body.count==1 and body.farm=="part")
    return "incident"
end})
reports.accept(token,false)
data.revision={error="revision"}
data.diag={diagnostics=true,rev=2}
host.request=function(req)
    assert(req.Headers.Authorization=="Bearer "..token and req.Redirect==false)
    if req.Url:match("/kk/v2/diagnostic%-permissions$") and req.Body=="diag" then
        return {StatusCode=200,Body="diag"}
    end
    assert(req.Url:match("/kk/v2/incidents$") and req.Body=="incident")
    return {StatusCode=409,Body="revision"}
end
assert(reports.telemetry("diagnostic-permissions",{schema=1}).diagnostics)
local incident,issue=reports.telemetry("incidents",{schema=2,index=1,count=1,farm="part",rev=1,id=string.rep("a",32)})
assert(not incident and issue=="restart")
assert(not reports.statistics("incidents","incident"))
-- An old server can reject this route in several ways. Access errors must
-- never silently downgrade a consented user.
local testDevice=Device(host,{JSONDecode=http.JSONDecode,JSONEncode=function(_,body)
    assert(body.schema==1)
    return "caps"
end})
testDevice.accept(token,false)
for _,status in {404,405,501,400,422,403,401,503} do
    data.unsupported={error="not supported"}
    host.request=function(req)
        assert(req.Url:match("/kk/v2/capabilities$") and req.Body=="caps")
        assert(req.Headers.Authorization=="Bearer "..token and req.Redirect==false)
        return {StatusCode=status,Body="unsupported"}
    end
    local caps,_,actual=testDevice.capabilities()
    assert(actual==status)
    if status==401 or status==403 or status==503 then assert(not caps)
    else assert(caps.legacy and #caps.schemas==1 and caps.schemas[1]==1) end
end
data.account.badges={false}
host.request=function() return {StatusCode=200,Body="account"} end
assert(not d.check(token))
local broken=Device({vault={read=function() error(secret) end,save=function() end,clear=function() end}},http)
assert(not broken.saved() and not broken.canRemember)
return true
`, "device-tests", true);
    assert.deepEqual(await test(), [true]);
    console.log("W2 native release, account lifecycle and device contracts passed");
} finally {
    state.destroy();
    rmSync(directory, {force:true, recursive:true});
}
