-- Studio-only visual harness. No external requests or persistent credentials.
if not game:GetService("RunService"):IsStudio() then return end
local http = game:GetService("HttpService")
local player = game:GetService("Players").LocalPlayer
local approved = false
local demo = {preview=true, build="Studio preview", approve=function() approved=true end}
-- Simulate both preferences in memory. Replay always starts signed out.
demo.vault={read=function() end,save=function() return true end,clear=function() end}
demo.copy=function() return true end
demo.demoSignIn=function() return "kkd_"..string.rep("x",43) end
local mode = script:GetAttribute("Scenario") or "active"
local now = os.time()
local failures = {
    expired={code="license_expired",status=403},
    license_expired={code="license_expired",status=403},
    license_revoked={code="license_revoked",status=403},
    no_license={code="no_license",status=403},
    feature={code="feature",status=403},
    profile={code="profile",status=403},
    account_suspended={code="account_suspended",status=403},
    revoked={code="device_revoked",status=401},
    device_revoked={code="device_revoked",status=401},
    device_expired={code="device_expired",status=401},
}
function demo.request(request)
    local data
    if (script:GetAttribute("Scenario") or mode)=="offline" then error("offline") end
    if request.Url:match("/pair$") then
        approved=false
        data={expires_in=script:GetAttribute("CodeLifetime") or 600,user_code="KARTA23456",device_code=string.rep("x",43)}
    elseif request.Url:match("/pair/poll$") then
        data=approved and {token="kkd_"..string.rep("x",43)} or {pending=true}
    elseif failures[mode] then
        local failure=failures[mode]
        return {StatusCode=failure.status,Body=http:JSONEncode({error=failure.code})}
    else
        data={username="KonturnayaKarta",kkid=100000001,license={status="active",features={"stats"},slots=3},
            state="active",profile="Studio",profile_id="preview",role="Member",badges={"Beta Tester"},used=1,seen=now,expires=now+86400}
    end
    return {StatusCode=200,Body=http:JSONEncode(data)}
end
demo.style={theme=script:GetAttribute("Theme"),perf=script:GetAttribute("Performance")}
demo.reducedMotion=script:GetAttribute("ReducedMotion")==true
function demo.stage(name)
    if script:GetAttribute("Inspect")==true then
        script:SetAttribute("Stage",name)
        repeat task.wait() until script:GetAttribute("Stage")~=name
    end
end
function demo.followWindow(screen,panel)
    local tile=screen:FindFirstChild("RestoreKarta")
    local function sync() panel.Visible=not tile.Visible end
    local conn=tile:GetPropertyChangedSignal("Visible"):Connect(sync)
    panel.Destroying:Once(function() conn:Disconnect() end)
    sync()
end
local function launch()
approved=false
function demo.controls(w,screen,restart,submit,action)
    local bar=w:box(screen,0,0,160,88,14,"Panel",.05)
    demo.followWindow(screen,bar)
    bar.Position=UDim2.new(1,-174,0,66)
    action(bar,"Replay","Replay intro",6,6,148,function()
        -- Retire the old CanvasGroups before allocating the next intro.
        screen.Enabled=false
        restart()
        task.defer(function()
            game:GetService("RunService").RenderStepped:Wait()
            launch()
        end)
    end,false,34)
    action(bar,"Demo","Demo sign-in",6,46,148,submit,true,36)
    return bar
end
local gate=UI.Account(demo)
if not gate then return end
local a=gate.previewData
if gate.stage then
    for i=2,4 do
        if not demo.reducedMotion then task.wait(.68) end
        gate.stage(i)
    end
end
local function summary(w,v)
    local function show(url)
        local panel=w:Overlay(math.min(w.W-32,380),142)
        local size=math.min(w.W-32,380)
        w:label(panel,"Link  ·  Preview",16,8,size-32,32,"SectionTitle")
        local field=w:label(panel,url,16,42,size-32,32,"Caption","Accent","Center",true)
        field.TextEditable=false
        field.Focused:Connect(function() field.CursorPosition=#url+1 field.SelectionStart=1 end)
        w:Action(panel,"Done",size-116,88,100,function() w:Close() end,true)
    end
    renderProfile(w,v,a,function(route) show(Device(demo,http).link(route)) end,function()
        w:Modal({Title="Leave preview?",Message="Demo data will be discarded.",
            Cancel="Cancel",Confirm="Sign out",Callback=function(ok) if ok then w:Destroy() end end})
    end,"Session only",true)
end
local function replay(w)
    w:Destroy()
    task.defer(launch)
end
local function home(w,v)
    local box=w:glass(v.host,0,0,v.width,v.height,18,"Glass","Panel",.05,false)
    w:icon(box,"Map",22,20,28,"Accent")
    w:label(box,"Konturnaya Karta",64,17,v.width-88,36,"SectionTitle")
    w:label(box,"Profile".."   /   "..a.profile,22,72,v.width-44,32,"NumericValue")
    w:label(box,"@"..a.username.."    ·    "..a.role.."    ·    Lifetime",22,110,v.width-44,32,"Body","Accent")
    w:Action(box,"Replay startup",20,v.height-66,math.min(240,v.width-40),function() replay(w) end,true)
end
local function settings(w,v)
    local panel=w:glass(v.host,0,0,v.width,v.height,18,"Glass","Panel",.05,false)
    w:label(panel,w.theme,18,16,v.width-36,34,"SectionTitle")
    w:Action(panel,"Reduced motion".."    ·    "..(demo.reducedMotion and "On" or "Off"),18,62,v.width-36,function()
        demo.reducedMotion=not demo.reducedMotion
        replay(w)
    end)
end
local assets=UI.AssetProvider.new({["button/Restore"]={id="rbxassetid://125707477959809"}})
local window=UI:CreateApp({Theme=UI.LaunchTheme,Appearance=UI.LaunchAppearance,UseBlur=false,SearchHint="Search settings…",
    Assets=assets,Cleanup=function() assets:Destroy() end,
    Pages={
        {name="Home",icon="Home",sections={{name="Studio",build=home}}},
        {name="KK Account",icon="Map",sections={{name="Profile",build=summary}}},
        {name="Settings",icon="Settings",sections={{name="Interface",build=settings}}},
    }})
gate.reveal(window)
end
launch()
