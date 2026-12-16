-- Studio-only visual harness. No external requests, device credentials or disk I/O.
local http = game:GetService("HttpService")
local approved = false
local demo = {preview=true, approve=function() approved=true end}
function demo.request(request)
    local data
    if request.Url:match("/pair$") then
        approved=false
        data={user_code="KARTA23456",device_code=string.rep("x",43)}
    elseif request.Url:match("/pair/poll$") then
        data=approved and {token="kkd_"..string.rep("x",43)} or {pending=true}
    else
        data={username="Atlas",kkid=100000001,license={status="active",features={"stats"}},
            state="active",profile="Studio"}
    end
    return {StatusCode=200,Body=http:JSONEncode(data)}
end
local gate=UI.Account(demo)
if not gate then return end
local function summary(w,v)
    w:label(v.host,"KARTA",12,16,v.width-24,48,"Brand","Accent","Center")
    w:label(v.host,"Atlas   ·   KK 100000001",12,80,v.width-24,32,"SectionTitle","Text","Center")
    w:label(v.host,"Studio   /   Offline preview",12,122,v.width-24,26,"Description","Muted","Center")
end
local window=UI:CreateApp({Theme="Amethyst",UseBlur=false,
    Pages={{name="KK Account",icon="Settings",sections={{name="Studio",build=summary}}}}})
gate.reveal(window)
