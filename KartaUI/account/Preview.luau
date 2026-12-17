-- Studio-only visual harness. No external requests or persistent credentials.
if not game:GetService("RunService"):IsStudio() then return end
local http = game:GetService("HttpService")
local player = game:GetService("Players").LocalPlayer
local approved = false
local demo = {preview=true, approve=function() approved=true end}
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
demo.reducedMotion=script:GetAttribute("ReducedMotion")==true
function demo.stage(name)
    if script:GetAttribute("Inspect")==true then
        script:SetAttribute("Stage",name)
        repeat task.wait() until script:GetAttribute("Stage")~=name
    end
end
local function launch()
approved=false
local gate=UI.Account(demo)
if not gate then return end
local a=gate.previewData
local function summary(w,v)
    local narrow=v.width<520
    local h=narrow and 438 or 280
    local host=v.host
    local width=v.width
    if v.height<h then
        host=w:Scroll(host,0,0,width,v.height,h)
        width-=8
    end
    local left=narrow and width or math.floor(width*.46)
    local right=narrow and width or width-left-12
    local identity=w:glass(host,0,0,left,146,18,"Glass","Panel",.05,false)
    local monogram=w:box(identity,16,16,52,52,26,"Accent",.44)
    w:label(monogram,a.username:sub(1,1),0,0,52,52,"NumericValue","White","Center")
    w:label(identity,a.username,80,14,left-94,30,"SectionTitle").TextSize=21
    w:label(identity,"@"..a.username,80,40,left-94,21,"Caption","Text")
    w:label(identity,"KK ID "..a.kkid,80,61,left-94,21,"Caption")
    w:label(identity,a.role.."   ·   "..table.concat(a.badges,"  ·  "),16,84,left-32,26,"SectionTitle","Accent")
    w:label(identity,"Connected device  ·  Session only",16,112,left-32,23,"Caption","Text")
    local access=w:glass(host,narrow and 0 or left+12,narrow and 158 or 0,right,146,18,"Glass","Panel",.05,false)
    w:label(access,"License active",16,12,right-32,24,"Caption")
    w:label(access,"Lifetime",16,38,right-32,34,"Brand","Accent")
    w:label(access,"Profiles".."   "..a.used.." / "..a.license.slots.."    ·    "..a.profile,16,81,right-32,24,"Body")
    local line=w:box(access,16,119,right-32,4,2,"Surface")
    w:box(line,0,0,math.round((right-32)*a.used/a.license.slots),4,2,"Accent")
    local y=narrow and 316 or 158
    local session=w:glass(host,0,y,width,60,16,"Surface","Panel",.1,false)
    w:label(session,"Current device  ·  Session only",14,7,width-28,26,"Body")
    w:label(session,"Last sync".."   "..os.date("!%H:%M UTC",a.seen),14,30,width-28,22,"Caption")
    local function show(url)
        local panel=w:Overlay(math.min(w.W-32,380),142)
        local size=math.min(w.W-32,380)
        w:label(panel,"Link  ·  Preview",16,8,size-32,32,"SectionTitle")
        local field=w:label(panel,url,16,42,size-32,32,"Caption","Accent","Center",true)
        field.TextEditable=false
        field.Focused:Connect(function() field.CursorPosition=#url+1 field.SelectionStart=1 end)
        w:Action(panel,"Done",size-116,88,100,function() w:Close() end,true)
    end
    local col=math.floor((width-16)/3)
    w:Action(host,"Open website",0,y+72,col,function() show("https://kk.michaelswarm.site/account") end)
    w:Action(host,"Open Telegram",col+8,y+72,col,function() show("https://t.me/KKarta_app") end)
    local logout=w:box(host,2*col+16,y+72,col,38,12,"Accent")
    lucide(w,logout,"log-out",col/2-55,10,18,"Panel")
    w:label(logout,"Sign out",12,0,col,38,"SectionTitle","Panel","Center")
    w:button(logout,0,0,col,38,function()
        w:Modal({Title="Leave preview?",Message="Demo data will be discarded.",
            Cancel="Cancel",Confirm="Sign out",Callback=function(ok) if ok then w:Destroy() end end})
    end,12)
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
    w:label(panel,"Amethyst",18,16,v.width-36,34,"SectionTitle")
    w:Action(panel,"Reduced motion".."    ·    "..(demo.reducedMotion and "On" or "Off"),18,62,v.width-36,function()
        demo.reducedMotion=not demo.reducedMotion
        replay(w)
    end)
end
local window=UI:CreateApp({Theme="Amethyst",UseBlur=false,SearchHint="Search settings…",
    Pages={
        {name="Home",icon="Home",sections={{name="Studio",build=home}}},
        {name="KK Account",icon="Map",sections={{name="Profile",build=summary}}},
        {name="Settings",icon="Settings",sections={{name="Interface",build=settings}}},
    }})
window.appearance.ReducedMotion=demo.reducedMotion
gate.reveal(window)
end
launch()
