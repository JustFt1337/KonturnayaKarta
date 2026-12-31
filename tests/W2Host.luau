-- Loaded by w2-https.mjs with the exact Device and observer modules from release.
local function decode(p)
    local result = {}
    for i = 0, count(p)-1 do
        local key = keyAt(p, i)
        local path = if p == "" then key else p.."/"..key
        local k = if tonumber(key) then tonumber(key)+1 else key
        result[k] = if nested(path) then decode(path) else value(path)
    end
    return result
end
local now, reads, runs = 0, 0, 0
local host = {request=function(r)
    assert(r.Redirect == false and r.Method == "POST")
    local raw = send(r.Url, r.Body, r.Headers.Authorization, now)
    return {StatusCode=status(), Body=raw}
end}
local http = {JSONEncode=function(_, data) return encode(data) end, JSONDecode=function() return decode("") end}
local device = Device(host, http)
assert(device.check(token))
assert(device.accept(token, false))
local function label(s) return {Text=s, Parent=true, Visible=true} end
local function child(self, k) return self[k] end
local function tile(id, n, tint)
    return {Visible=true, FindFirstChild=child, BG={Visible=true, FindFirstChild=child, Text=label(n),
        Icon={Visible=true, Image="rbxassetid://"..id, ImageTransparency=0, ImageColor3={ToHex=function() return tint end}},
        Bar={Visible=true, Size={Y={Scale=0.5}}}}}
end
local tiles = {tile("3877732821","x9"), tile("79506050397237","x3","ff82c9")}
local inventory = {Eggs={Ticket=50,Oil=8},
    Amulets={Star={Type="Supreme Star Amulet", Description="+20% Pollen\nPassive: Pop Star"}}}
local function field() return "Bamboo Field" end
local function signal()
    local s = {}
    function s:Connect(fn)
        assert(not self.callback)
        self.callback = fn
        return {Disconnect=function() self.callback = nil end}
    end
    return s
end

local gameApi = {
    Cache=function() return inventory end,
    Amulets=function(a) return a.Description end,
}
local function secureCall(fn, ...) return fn(...) end
local function getFieldAt() return {Name=field()} end
local planterInfo = {comforting={field()}}
local function planterTimeLeft() return 0.94,"remaining","Goal",476 end
local tracked = {planters={{name="Tacky Planter", field=field(), percent={Value=0.75}}}}
local reporting = {stats={}}
local state = {
    nectarGridReady=function() return true end,
    liveScorchingAura=function(tag) return tag end,
    scorchAnalytics={score=function(s) return tonumber(s:match("^x(%d+)$")) end},
    boostsgrid={Parent=true,Visible=true,GetChildren=function() return tiles end},
    effects={signal=function(s) return s end},
    farmPass={task="Field"},
}
local buffs = {
    Nectar={Comforting={Size={Y={Scale=.5}}}},
    Graph={haste=label("x4"),clock=label("x7"),popstar=label("x77"),gummystar=label("x5")},
}
local core = {Honey={},Pollen={},Capacity={Value=120},FindFirstChild=child}
local bagRead = false
function core:FindFirstChild(name)
    if name == "Pollen" or name == "Capacity" then bagRead=true end
    return self[name]
end
local localPlayer = {
    Character={HumanoidRootPart={Position={}},FindFirstChild=child}, OnTeleport=signal(),
    GetNetworkPing=function() return .044 end,
    FindFirstChild=function(_,name)
        reads+=1
        assert(name=="CoreStats")
        return core
    end,
}
local playerGui = {FindFirstChild=child}
local incoming = signal()
local events = {FindFirstChild=child,ServerItemPackEvent={IsA=function() return true end, OnClientEvent=incoming}}
local function dispatch(fn, ...) return fn(...) end
local function getService(name)
    if name=="HttpService" then
        return {GenerateGUID=function() runs+=1 return string.format("%032x",runs) end}
    end
    if name=="GuiService" then return {ErrorMessageChanged=signal()} end
    if name=="Players" then return {PlayerRemoving=signal()} end
end
local game = {GetService=function(_,name) return getService(name) end, FindFirstChildOfClass=function() end}
local os = {clock=function() return now end}
local runner, agent
local task = {
    spawn=function(fn) fn() end, defer=function(fn) runner=fn end,
    wait=function(dt)
        now += dt
        assert(now < 110, "W2 did not terminate")
        core.Honey.Value = 80000+math.floor(now*10)
        core.Pollen.Value = if now>=11 and now<=14 then 121 else 81
        inventory.Eggs.Oil = now < 30 and 8 or 5
        reporting.stats["Total Bug Kills"] = 4+math.floor(now/10)
        state.farmPass.task = now<9 and "Field" or "Quests"
        buffs["Pop Star Aura"] = now>=4 and now<=13
        buffs["Gummy Star Aura"] = now>=16 and now<=22
        buffs["Scorching Star Aura"] = if now>=33 and now<=39 then label("x16") else nil
        if now==24 and incoming.callback then
            incoming.callback("Give",{Category="Honey",Amount=202,Source="Gummy Star"})
        end
        if state.w2Frame then for _ = 1, 15 do state.w2Frame(1/60) end end
        if now==86 then agent:finish() end
    end,
}
local kk = {bindStatistics=function(start) agent=start(device, function() return true end) end}
-- INSERT W2
runner()
assert(agent:stopped() and not state.w2Frame and not incoming.callback and not localPlayer.OnTeleport.callback)
if mode=="disabled" then assert(reads==0 and runs==0) else assert(reads>0) end
if mode=="restricted" or mode=="live" then assert(not bagRead) end
if mode=="scope" then assert(now < 30) end
