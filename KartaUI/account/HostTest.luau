-- Headless event harness for the real embedded KartaUI and Account module.
-- This runs callbacks and tween targets, not a native renderer.
local signals, objects, waits, onWait, tweenCount = {}, {}, 0, nil, 0
local function signal()
    return {Connect=function(self,f) self.fn=f return {Disconnect=function() end} end,
        Once=function(self,f) self.fn=f end}
end
local function make(class)
    local obj={ClassName=class, AbsoluteSize={X=390,Y=844}, Interactable=true,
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
local function run(fn,...) return fn(...) end
local task={spawn=run,defer=run,delay=function() end,wait=function(duration)
    waits+=1
    assert(waits<30,"stalled UI")
    if not duration or duration>=1 then onWait(duration) end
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
local player={WaitForChild=function() return {} end}
local game={GetService=function(_,name)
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
-- INSERT UI
local key="kkd_"..string.rep("k",43)
signals.begin={expires_in=600,user_code="ABCDEF2345",device_code=string.rep("x",43)}
signals.poll={token=key}
signals.device={username="KonturnayaKarta",kkid=1,state="active",profile="Test",license={status="active",features={"stats"}}}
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
onWait=function(dt) if not dt then click("SignIn") end end
assert(UI.Account(host) and saved and starts==1 and opened:match("/pair#ABCDEF2345$"))
onWait=function() error("valid saved session showed login") end
assert(UI.Account(host) and starts==1)
saved,opened=nil,nil
onWait=function(dt) if not dt then click("DeviceCode") end end
assert(UI.Account(host) and not opened and starts==2)
saved=nil
local phase=0
onWait=function(dt)
    phase+=1
    if phase==1 then click("SignIn") else click(phase==2 and "Back" or "Cancel") end
end
assert(not UI.Account(host) and not saved and cancels==1)
host.request=function() error("offline") end
phase=0
onWait=function()
    phase+=1
    if phase==1 then click("SignIn") else click("Cancel") end
end
assert(not UI.Account(host) and not saved and phase==2)
assert(tweenCount>0)
signals.no_license={error="no_license"}
host.request=function(req)
    assert(req.Url:match("/device$"))
    return {StatusCode=403,Body="no_license"}
end
saved,opened="https://review.invalid|"..key,nil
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
assert(not UI.Account(host) and saved=="https://review.invalid|"..key and phase==2 and opened:match("/activate$"))
return true
