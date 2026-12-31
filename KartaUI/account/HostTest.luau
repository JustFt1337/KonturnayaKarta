-- Headless event harness for the real embedded KartaUI and Account module.
-- This runs callbacks and tween targets, not a native renderer.
local signals, objects, waits, onWait, tweenCount = {}, {}, 0, nil, 0
local function signal()
    return {Connect=function(self,f) self.fn=f return {Disconnect=function() end} end,
        Once=function(self,f) self.fn=f end}
end
local function make(class)
    local obj={ClassName=class, ZIndex=1, AbsoluteSize={X=390,Y=844}, AbsolutePosition={X=0,Y=0},
        Interactable=true,Enabled=true,Visible=true,
        GetAttribute=function(self,name) return self[name] end,
        SetAttribute=function(self,name,v) self[name]=v end,
        GetPropertyChangedSignal=signal, Destroy=function(self) self.Parent=nil end}
    for _,name in string.split("InputBegan Destroying MouseEnter MouseLeave MouseButton1Down MouseButton1Up SelectionGained SelectionLost Activated Focused FocusLost"," ") do
        obj[name]=signal()
    end
    table.insert(objects,obj)
    return obj
end
local function click(y)
    for i=#objects,1,-1 do
        local obj=objects[i]
        if obj.ClassName=="TextButton" and obj.Interactable and obj.Parent and
            obj.Name==y then
            return obj.Activated.fn()
        end
    end
    error("Missing control at "..y)
end
local elapsed=0
local os=setmetatable({clock=function() return elapsed end},{__index=os})
local function run(fn,...) return fn(...) end
local timers={}
local task={spawn=run,defer=run,delay=function(seconds,callback)
    if seconds==120 or seconds==12 then timers[seconds]=callback end
end,wait=function(duration)
    if duration and duration<1 then elapsed+=duration return end
    waits+=1
    assert(waits<30,"stalled UI")
    -- Skip presentation delays. Network retries begin at two seconds.
    if not duration or duration>=2 then onWait(duration) end
end}
local function pair(x,y) return {X=x,Y=y} end
local Vector2,UDim,UDim2={new=pair},{new=pair},{new=pair,fromOffset=pair,fromScale=pair}
local Path2DControlPoint={new=pair}
local Instance={new=function(class)
    local o=make(class)
    o.SetControlPoints=function() end
    return o
end}
local Enum=setmetatable({}, {__index=function() return setmetatable({},{__index=function(_,k) return k end}) end})
local function color() return {Lerp=function(self) return self end} end
local Color3={fromHex=color,new=color}
local TweenInfo, ColorSequence, NumberSequence, NumberSequenceKeypoint={new=pair},{new=pair},{new=pair},{new=pair}
local http={JSONEncode=function(_,v) return v.cancel and "cancel" or "poll" end,
    JSONDecode=function(_,v) return signals[v] end}
local player={WaitForChild=function() return {} end,UserId=1,Name="Test",DisplayName="Test"}
local frame
local beats={}
local heartbeat={Connect=function(_,callback)
    beats[callback]=true
    return {Disconnect=function() beats[callback]=nil end}
end}
local render={Connect=function(_,callback)
    frame=callback
    return {Disconnect=function() if frame==callback then frame=nil end end}
end}
local game={GetService=function(_,name)
    if name=="RunService" then return {RenderStepped=render,Heartbeat=heartbeat} end
    if name=="UserInputService" then return {InputChanged=signal(),InputEnded=signal(),InputBegan=signal()} end
    if name=="GuiService" then return {GetGuiInset=function() return pair(0,0) end} end
    if name=="Players" then return {LocalPlayer=player} end
    if name=="HttpService" then return http end
    if name=="TweenService" then return {Create=function(_,obj,_,values)
        tweenCount+=1
        return {Completed=signal(),Cancel=function() end,Play=function()
            for k,v in values do obj[k]=v end
        end}
    end} end
    return {}
end}
local readfile
-- INSERT UI
local key="kkd_"..string.rep("k",43)
signals.begin={expires_in=600,user_code="ABCDEF2345",device_code=string.rep("x",43)}
signals.poll={token=key}
signals.device={username="KonturnayaKarta",kkid=1,used=1,profile_id="pid",seen=100,expires=200,state="active",profile="Test",roblox="1",license={status="active",features={"stats"},slots=2}}
local saved,opened,starts,cancels=nil,nil,0,0
local host={open=function(url) opened=url end,
    vault={read=function() return saved end,save=function(v) saved=v end,clear=function() saved=nil end},
    request=function(req)
        local body="device"
        if req.Url:match("/pair$") then starts+=1 body="begin"
        elseif req.Body=="cancel" then cancels+=1 body="cancel"
        elseif req.Body=="poll" then body="poll"
        else assert(req.Headers.Authorization=="Bearer "..key) end
        return {StatusCode=200,Body=body}
    end}
local pairCopy
-- Exercise real account pages and the same launch preferences consumed by
-- Bridge. Colors in this harness have identity, but do not render pixels.
do
    local themes
    UI.InstallAccount(function(_,_,registered) themes=registered end)
    local function run(theme,method,still,perf)
        local first=#objects+1
        local function find(name)
            for i=#objects,first,-1 do
                local obj=objects[i]
                if obj.Name==name or obj.Text==name then return obj end
            end
        end
        waits,saved=0,nil
        signals.prefs={theme=theme,scale=89,motion=still,perf=perf}
        readfile=function(file) assert(file=="KK/settings.json") return "prefs" end
        local login=table.clone(host)
        login.style=assert(launchStyle())
        local palette=themes.Palettes[theme]
        local decorated=theme=="Festive" and not perf
        onWait=function(delay)
            if delay then
                local page=assert(find(method=="Browser" and "BrowserConfirmation" or "DeviceCode"))
                assert(page.ClassName=="CanvasGroup")
                assert(find((accountOrigin:gsub("^https://","")).."/pair"))
                return
            end
            assert(find("Splash") and find("Authentication"))
            assert(find("KARTA").TextColor3==palette.Text)
            assert(find("KK username or email").TextColor3==palette.Text)
            assert(find("Sign in").TextColor3==palette.Panel)
            local layer=find("Festive")
            assert((layer~=nil)==decorated)
            if layer then assert(layer.ClipsDescendants and not layer.Interactable and layer.ZIndex==0) end
            assert((next(beats)~=nil)==(decorated and not still))
            if next(beats) then
                local beat=next(beats)
                local count=#objects
                for _=1,120 do elapsed+=1/60 beat(1/60) end
                assert(#objects==count)
                click("Minimize")
                assert(not next(beats) and not layer.Visible)
                click("Restore")
                assert(next(beats) and layer.Visible)
            end
            click(method)
        end
        local account=assert(UI.Account(login))
        assert(find("Welcome") and UI.LaunchTheme==theme)
        local settings=UI.LaunchAppearance
        assert(settings.Scale==.89 and settings.Performance==perf and settings.ReducedMotion==still)
        click("Continue")
        local window={root={Parent={}},duration=function() return 0 end}
        account.reveal(window)
        assert(window.root.Parent.Visible and not next(beats))
    end
    for _,theme in themes.Names do
        run(theme,"Browser",false,false)
        run(theme,"DeviceCode",true,false)
    end
    run("Festive","Browser",false,true)
    run("Festive","DeviceCode",true,true)
    readfile,waits,saved,starts,opened=nil,0,nil,0,nil
end
host.copy=function(value) pairCopy=value end
onWait=function(dt)
    if not dt then click("Browser") else
        click("Copy")
        local count=#objects
        host.copy=nil
        click("Copy")
        assert(#objects==count,"missing clipboard must not create a link field")
    end
end
assert(UI.Account(host) and saved and starts==1 and opened==accountOrigin.."/pair#ABCDEF2345")
assert(pairCopy==opened)
host.copy=function(value) pairCopy=value end
onWait=function() error("valid saved session showed login") end
do
    local returning=assert(UI.Account(host))
    assert(starts==1)
    local frame={Visible=false,Position="restored"}
    local app={root={Parent=frame},duration=function() return .28 end}
    click("Continue")
    assert(not frame.Visible,"Skip cannot bypass workspace setup")
    returning.stage(4)
    local count=#objects
    returning.reveal(app)
    assert(frame.Visible and frame.Position=="restored" and #objects==count,"Skip must keep the mounted workspace intact")
end
saved,opened=nil,nil
onWait=function(dt)
    if not dt then click("DeviceCode") else
        click("CopyCode")
        local count=#objects
        host.copy=function() return false end
        click("CopyCode")
        assert(#objects==count,"failed clipboard must not create a code field")
    end
end
assert(UI.Account(host) and not opened and starts==2)
assert(pairCopy=="ABCDEF2345")
host.copy=nil
saved=nil
local phase=0
local firstPageObject=#objects+1
local function latestPage(name)
    for i=#objects,firstPageObject,-1 do
        local object=objects[i]
        if object.ClassName=="CanvasGroup" and object.Name==name and object.Parent then return object end
    end
end
local function advance(dt)
    elapsed+=dt
    assert(frame,"Expected a running transition")(dt)
end
onWait=function(dt)
    phase+=1
    if phase==1 then
        local form=assert(latestPage("Authentication"))
        assert(not form.Interactable)
        advance(1)
        assert(not form.Interactable)
        advance(.8)
        assert(not frame and form.Interactable and not latestPage("Splash"))
        click("Browser")
    elseif phase==2 then
        local browser=assert(latestPage("BrowserConfirmation"))
        advance(.19)
        assert(not browser.Interactable and not latestPage("Authentication").Interactable)
        click("Minimize")
        advance(.71)
        assert(not frame and browser.Interactable and not latestPage("Authentication"))
        click("Restore")
        advance(.71)
        click("Back")
    else
        advance(.45)
        assert(not frame and latestPage("Authentication").Interactable and not latestPage("BrowserConfirmation"))
        click("Cancel")
    end
end
assert(not UI.Account(host) and not saved and cancels==1)
-- Only the production origin may open the persistent rejoin vault.
if accountOrigin=="https://getkarta.store" then
    local site=accountOrigin
    local settings,files={},{}
    local clock,serial=100,0
    local io={
        read=function(k) return files[k] end,
        write=function(k,v) files[k]=v end,
        delete=function(k) files[k]=nil end,
        set=function(k,v) settings[k]=v end,
        get=function(k) return settings[k] end,
        time=function() return clock end,
        guid=function() serial+=1 return string.format("%032x",serial) end,
        random=function(n)
            local bytes={}
            for i=1,n do bytes[i]=string.char((i*37+serial)%256) end
            return table.concat(bytes)
        end,
    }
    local function fresh() return makeRejoinVault(io,site,"11_22") end
    for _,other in {"https://review.invalid", "https://getkarta.store.example.org",
                    "http://getkarta.store", site.."/", site..":443"} do
        assert(not makeRejoinVault(io,other,"11_22"))
        assert(not pcall(fresh().read,other))
        assert(not pcall(fresh().save,other.."|"..key,site))
    end
    local original=host.request
    local savedVault=host.vault
    local before=starts
    host.vault=fresh()
    waits=0
    onWait=function(dt) if not dt then click("Browser") end end
    assert(UI.Account(host) and starts==before+1)
    assert(fresh().read(site)==site.."|"..key)
    for _,v in pairs(files) do assert(not v:find(key,1,true)) end
    for _,v in pairs(settings) do assert(not v:find(key,1,true)) end
    assert(not makeRejoinVault(io,site,"11_23").read(site))
    local attempts=0
    host.vault=fresh()
    host.request=function(req)
        assert(req.Url:match("/device$"))
        attempts+=1
        if attempts==1 then error("temporary network outage") end
        return original(req)
    end
    waits=0
    onWait=function(dt) assert(dt==2,"rejoin requested a manual click") end
    assert(UI.Account(host) and attempts==2 and starts==before+1)
    host.request=function(req)
        assert(req.Url:match("/device$"))
        return {StatusCode=401,Body="revoked"}
    end
    waits=0
    onWait=function(dt) assert(not dt) click("Cancel") end
    assert(not UI.Account(host) and not fresh().read(site) and not next(files))
    assert(fresh().save(site.."|"..key,site))
    for i=1,40 do
        clock+=3600
        assert(fresh().read(site)==site.."|"..key)
        assert(fresh().save(site.."|"..key,site))
    end
    assert(fresh().temporary==false)
    clock+=43200
    assert(fresh().read(site)==site.."|"..key)
    assert(fresh().save(site.."|"..key,site))
    assert(fresh().clear(site) and not fresh().read(site))
    assert(fresh().save(site.."|"..key,site))
    table.clear(settings)
    assert(not fresh().read(site))
    io.write=function() error("disk unavailable") end
    assert(not fresh().save(site.."|"..key,site))
    io.random=nil
    assert(not fresh())
    host.request,host.vault,starts,waits=original,savedVault,before,0
end
-- The release starts locally until the user actually pairs. A saved grant is
-- checked again at launch. Neither a visible profile nor an owner role is required.
do
    waits = 0
    local network = host.request
    local noAccount = table.clone(host)
    noAccount.localFirst = true
    noAccount.vault = nil
    noAccount.request = function() error("local boot attempted network") end
    onWait = function(dt) if not dt then click("Continue") end end
    local api = assert(UI.Account(noAccount))
    local bound, cleared, authorized = 0, 0, nil
    api.bindStatistics(function(session, valid)
        assert(valid() and session.statistics)
        bound += 1
        authorized = valid
        return {abort=function() cleared += 1 end, stopped=function() return false end}
    end)
    assert(bound == 0)
    local callbacks = {}
    local folder = {Inline=function() end, Refresh=function() end,
        AddLabel=function() return {} end,
        AddButton=function(name, fn) callbacks[name] = fn end}
    local tab = {AddFolder=function() return folder end}
    local window = {root={Parent={Visible=true}}, duration=function() return 0 end,
        Modal=function(_,dialog) dialog.Callback(true) end}
    api.attach({window=window,controls={config=tab,debug=tab}})
    api.reveal(window)
    noAccount.request = network
    local stage = 0
    onWait = function(dt)
        if not dt then
            stage += 1
            click(stage == 1 and "Browser" or "Continue")
        end
    end
    callbacks["Connect KK Account"]()
    assert(bound == 1 and authorized())
    window.root.Parent.Visible = false
    timers[120]()
    assert(bound == 1 and authorized() and cleared == 0)
    callbacks["Sign out of this device"]()
    assert(not authorized() and cleared == 1)
    window:shutdown()
    local savedHost = table.clone(host)
    savedHost.localFirst = true
    savedHost.vault = {read=function() return accountOrigin.."|"..key end,
        save=function() return true end,clear=function() end}
    onWait = function(dt) if not dt then click("Continue") end end
    local restored = assert(UI.Account(savedHost))
    restored.bindStatistics(function(_, valid)
        assert(valid())
        bound += 1
    end)
    assert(bound == 2)
end
-- Exercise the mounted controller in Session Only mode. No game code runs.
waits=0
host.vault=nil
local transport=host.request
onWait=function(dt) if not dt then click("Browser") end end
local api=assert(UI.Account(host))
onWait=function(dt) if not dt then click("Continue") end end
local buttons, labels={},{}
local folder={Inline=function() end,Refresh=function() end,
    AddButton=function(name,fn) buttons[name]=fn end,
    AddLabel=function() local label={} table.insert(labels,label) return label end}
local window={root={Parent={}},duration=function() return 0 end,
    Modal=function(_,dialog) dialog.Callback(true) end}
local folderTitles={}
local function tab()
    return {AddFolder=function(name)
        folderTitles[#folderTitles+1]=name
        return folder
    end}
end
local ui={window=window,controls={config=tab(),debug=tab()}}
api.attach(ui)
assert(table.concat(folderTitles,", ")=="Profile, Connection")
assert(not pcall(api.attach,ui))
local beforeReveal=#objects
api.reveal(window)
assert(window.root.Parent.Visible and #objects==beforeReveal,"Reduced motion must open without creating transition layers")
-- Exercise the same Profile builder as the live bridge, including reflow.
local actions,strings={},{}
local view={box=function() return {} end,glass=function() return {} end,
    Scroll=function() return {} end,color=function() end,button=function() end,
    label=function(_,_,text) strings[text]=true return {} end,
    Action=function(_,_,text,_,_,_,callback) actions[text]=callback end}
for _,width in {390,780} do
    folder.build(view,{host={},width=width,height=300})
    assert(strings["KK ID 1"] and strings["Lifetime"] and strings["Sign out"])
    assert(actions["Open website"] and actions["Open Telegram"])
end
local request=ui.accountConnection.request
assert(request("Statistics","access").profile_id=="pid")
assert(not request("Studio","access") and not request("Collections","access"))
assert(not request("Statistics","https://invalid.example"))
assert(labels[4].Text:find("1 free") and not saved)
host.request=function(req)
    if req.Method=="GET" then
        assert(req.Url==accountOrigin.."/kk/stats/preferences" and req.Body==nil)
        assert(req.Headers.Authorization=="Bearer "..key and req.Redirect==false)
        signals.prefs={upload=false}
        return {StatusCode=200,Body="prefs"}
    end
    return transport(req)
end
assert(request("Statistics","preferences").upload==false)
host.request=function() error("offline") end
timers[120]()
assert(not request("Statistics","access") and labels[1].Text:find("paused"))
host.request=transport
buttons["Refresh connection"]()
assert(request("Statistics","access"))
buttons["Sign out of this device"]()
assert(not request("Statistics","access") and labels[1].Text=="")
folder.build(view,{host={},width=780,height=300})
assert(actions["Sign in again"])
window.root.Parent.Visible=true
onWait=function(dt)
    if not dt then
        assert(not window.root.Parent.Visible)
        click("Cancel")
    end
end
buttons["Sign in again"]()
assert(window.root.Parent.Visible and not request("Statistics","access"))
signals.device.profile_id="other"
local phaseLogin=0
onWait=function(dt) if not dt then phaseLogin+=1 click(phaseLogin==1 and "Browser" or "Continue") end end
buttons["Sign in again"]()
assert(request("Statistics","access").profile_id=="other" and not saved)
host.request=function() return {StatusCode=401,Body="missing"} end
timers[120]()
assert(not request("Statistics","access"))
host.request=transport
local phaseLogin=0
onWait=function(dt) if not dt then phaseLogin+=1 click(phaseLogin==1 and "Browser" or "Continue") end end
buttons["Sign in again"]()
assert(request("Statistics","access"))
signals.denial={error="license_revoked"}
host.request=function() return {StatusCode=503,Body="denial"} end
timers[120]()
assert(labels[1].Text:find("paused"))
host.request=transport
buttons["Refresh connection"]()
assert(request("Statistics","access"))
host.request=function() return {StatusCode=403,Body="denial"} end
timers[120]()
assert(labels[1].Text=="" and not request("Statistics","access"))
window:shutdown()
assert(not request("Statistics","access"))
waits=0
host.vault={read=function() return saved end,save=function(v) saved=v end,clear=function() saved=nil end}
host.request=function() error("offline") end
phase=0
onWait=function()
    phase+=1
    if phase==1 then click("Browser") else click("Cancel") end
end
assert(not UI.Account(host) and not saved and phase==2)
assert(tweenCount>0)
signals.no_license={error="no_license"}
host.request=function(req)
    assert(req.Url:match("/device$"))
    return {StatusCode=403,Body="no_license"}
end
saved,opened=accountOrigin.."|"..key,nil
phase=0
onWait=function()
    phase+=1
    if phase==1 then
        click("Open")
    elseif phase==2 then
        assert(opened and opened:match("/activate$"))
        click("Cancel")
    end
end
assert(not UI.Account(host) and saved==accountOrigin.."|"..key and phase==2 and opened==accountOrigin.."/activate")
saved,opened,waits=nil,nil,0
local copied
host.copy=function(url) copied=url end
onWait=function()
    local window,launcher,user,pass
    for _,obj in objects do
        if obj.Name=="Window" then window=obj end
        if obj.Name=="RestoreKarta" then launcher=obj end
        if obj.Name=="KK username or email" then user=obj end
        if obj.Name=="KK password" then pass=obj end
    end
    click("SignIn")
    assert(user.Parent.Shake==1 and pass.Parent.Shake==1)
    user.Text="draft"
    click("SignIn")
    assert(user.Parent.Shake==1 and pass.Parent.Shake==2)
    click("RevealPassword")
    assert(pass.TextTransparency==0)
    click("Minimize")
    assert(pass.TextTransparency==1)
    advance(.17)
    assert(not window.Interactable and window.Visible)
    advance(.54)
    assert(launcher.Visible and not window.Visible)
    click("Restore")
    advance(.71)
    assert(window.Interactable and not frame)
    assert(window.Visible and not launcher.Visible and user.Text=="draft")
    for id,route in {Register="register",Activate="activate",Recover="recover"} do
        local count=#objects
        click(id)
        assert(not opened and copied==accountOrigin.."/"..route and #objects==count)
    end
    click("Cancel")
end
assert(not UI.Account(host))
return true
