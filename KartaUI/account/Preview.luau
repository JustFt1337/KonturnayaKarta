-- Studio-only visual harness. No external requests or persistent credentials.
if not game:GetService("RunService"):IsStudio() then return end
local http = game:GetService("HttpService")
local player = game:GetService("Players").LocalPlayer
local approved = false
local demo = {preview=true, approve=function() approved=true end}
local mode = script:GetAttribute("Scenario") or "active"
local now = os.time()
function demo.request(request)
    local data
    if (script:GetAttribute("Scenario") or mode)=="offline" then error("offline") end
    if request.Url:match("/pair$") then
        approved=false
        data={user_code="KARTA23456",device_code=string.rep("x",43)}
    elseif request.Url:match("/pair/poll$") then
        data=approved and {token="kkd_"..string.rep("x",43)} or {pending=true}
    elseif mode=="revoked" then
        return {StatusCode=401,Body="{}"}
    else
        data={username="KonturnayaKarta",kkid=100000001,license={status=mode=="expired" and "expired" or "active",features={"stats"},slots=3},
            state="active",profile="Studio",role="Member",badges={"Pilot"},used=1,seen=now,expires=now+86400}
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
    local monogram=w:box(identity,16,16,52,52,26,"Active")
    w:label(monogram,a.username:sub(1,1),0,0,52,52,"NumericValue","Accent","Center")
    w:label(identity,a.username,80,14,left-94,30,"SectionTitle")
    w:label(identity,"KK ID  "..a.kkid,80,44,left-94,22,"Caption")
    w:label(identity,a.role,16,76,94,24,"NavigationLabel","Text")
    local badge=w:box(identity,101,75,76,26,10,"Active")
    w:label(badge,table.concat(a.badges,"  ·  "),4,0,68,26,"NavigationLabel","White","Center")
    w:label(identity,"@"..a.username,16,106,left-32,24,"Caption")
    local access=w:glass(host,narrow and 0 or left+12,narrow and 158 or 0,right,146,18,"Glass","Panel",.05,false)
    w:label(access,"Active license",16,12,right-32,24,"Caption")
    w:label(access,"Lifetime",16,38,right-32,34,"NumericValue","Accent")
    w:label(access,"Profiles".."   "..a.used.." / "..a.license.slots.."    ·    "..a.profile,16,81,right-32,24,"Body")
    local line=w:box(access,16,119,right-32,4,2,"Surface")
    w:box(line,0,0,math.round((right-32)*a.used/a.license.slots),4,2,"Accent")
    local y=narrow and 316 or 158
    local session=w:glass(host,0,y,width,68,16,"Surface","Panel",.1,false)
    w:label(session,"Device  ·  This session only",14,7,width-28,26,"Body")
    w:label(session,"Demo response".."   "..os.date("!%H:%M UTC",a.seen),14,34,width-28,22,"Caption")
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
    w:Action(host,"Website",0,y+80,col,function() show("https://kk.michaelswarm.site/account") end)
    w:Action(host,"Telegram",col+8,y+80,col,function() show("https://t.me/KKarta_app") end)
    w:Action(host,"Sign out",2*col+16,y+80,col,function()
        w:Modal({Title="Leave preview?",Message="Demo data will be discarded.",
            Cancel="Cancel",Confirm="Sign out",Callback=function(ok) if ok then w:Destroy() end end})
    end,true)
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
local window=UI:CreateApp({Theme="Amethyst",UseBlur=false,SearchHint="Find a setting…",
    Pages={
        {name="Home",icon="Home",sections={{name="Studio",build=home}}},
        {name="KK Account",icon="Map",sections={{name="Profile",build=summary}}},
        {name="Settings",icon="Settings",sections={{name="Interface",build=settings}}},
    }})
window.appearance.ReducedMotion=demo.reducedMotion
gate.reveal(window)
end
launch()
