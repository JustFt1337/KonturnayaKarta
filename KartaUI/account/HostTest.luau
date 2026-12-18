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
local timers={}
local task={spawn=run,defer=run,delay=function(seconds,callback)
    if seconds==120 or seconds==12 then timers[seconds]=callback end
end,wait=function(duration)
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
local player={Name="Test",DisplayName="Demo",UserId=123,WaitForChild=function() return {} end}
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
signals.device={roblox="123",username="KonturnayaKarta",kkid=1,used=1,profile_id="pid",seen=100,expires=200,state="active",profile="Test",license={status="active",features={"stats"},slots=2}}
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
local online=host.request
local attempts=0
host.request=function(req)
    attempts+=1
    if attempts==1 then error("temporary outage") end
    return online(req)
end
onWait=function(dt) assert(dt==1,"valid saved session showed login") end
assert(UI.Account(host) and starts==1 and attempts==2)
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
-- Exercise the mounted controller in Session Only mode. No game code runs.
waits=0
host.vault=nil
local transport=host.request
onWait=function(dt) if not dt then click("SignIn") end end
local api=assert(UI.Account(host))
onWait=function(dt) if not dt then click("Continue") end end
local buttons, labels={},{}
local folder={Inline=function() end,Refresh=function() end,
    AddButton=function(name,fn) buttons[name]=fn end,
    AddLabel=function() local label={} table.insert(labels,label) return label end}
local window={root={Parent={}},duration=function() return 0 end,
    Modal=function(_,dialog) dialog.Callback(true) end}
local ui={window=window,AddTab=function(name)
    assert(name=="KK Account")
    return {AddFolder=function() return folder end}
end}
api.attach(ui)
assert(not pcall(api.attach,ui))
api.reveal(window)
-- Exercise the same Profile builder as the live bridge, including reflow.
local actions,strings={},{}
local view={box=function() return {} end,glass=function() return {} end,
    Scroll=function() return {} end,color=function() end,button=function() end,
    label=function(_,_,text) strings[text]=true return {} end,
    Action=function(_,_,text,_,_,_,callback) actions[text]=callback end}
for _,width in {390,780} do
    folder.build(view,{host={},width=width,height=300})
    assert(strings["KK ID 1"] and strings["Lifetime"] and strings["Sign out"])
    assert(actions[width<520 and "Website" or "Open website"] and actions[width<520 and "Telegram" or "Open Telegram"])
end
-- Simulate ImageLabel events without making any Roblox asset requests.
local image, fallback, changed
local portraitView=table.clone(view)
portraitView.box=function(_,parent,x,y,width,height,radius,color,alpha,class)
    if class~="ImageLabel" or width~=52 then return {} end
    changed=signal()
    image={Parent=parent,IsLoaded=false,GetPropertyChangedSignal=function(_,prop)
        assert(prop=="IsLoaded")
        return changed
    end}
    return image
end
portraitView.label=function(_,parent,text)
    local label={Parent=parent}
    if text=="B" then fallback=label end
    return label
end
for _,id in {"123456","654321"} do
    signals.device=table.clone(signals.device)
    signals.device.avatar_label="Baby Bee"
    signals.device.avatar_asset=id
    buttons["Refresh connection"]()
    folder.build(portraitView,{host={},width=780,height=300})
    assert(image.Image=="rbxassetid://"..id and image.ScaleType=="Fit",tostring(image.Image).." "..tostring(image.ScaleType).." "..id)
    assert(fallback.Visible and image.ImageTransparency==1)
    image.IsLoaded=true
    changed.fn()
    assert(not fallback.Visible and image.ImageTransparency==0)
    image.IsLoaded=false
    changed.fn()
    assert(fallback.Visible and image.ImageTransparency==1)
    image.Parent=nil
    changed.fn()
end
signals.device.avatar_asset=nil
buttons["Refresh connection"]()
local request=ui.accountConnection.request
assert(request("Statistics","access").profile_id=="pid")
assert(not request("Studio","access") and not request("Collections","access"))
assert(not request("Statistics","https://invalid.example"))
assert(labels[4].Text:find("1 free") and not saved)
host.request=function(req)
    if req.Method=="GET" then
        assert(req.Url=="https://review.invalid/kk/stats/preferences" and req.Body==nil)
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
onWait=function(dt) if not dt then phaseLogin+=1 click(phaseLogin==1 and "SignIn" or "Continue") end end
buttons["Sign in again"]()
assert(request("Statistics","access").profile_id=="other" and not saved)
host.request=function() return {StatusCode=401,Body="missing"} end
timers[120]()
assert(not request("Statistics","access"))
host.request=transport
local phaseLogin=0
onWait=function(dt) if not dt then phaseLogin+=1 click(phaseLogin==1 and "SignIn" or "Continue") end end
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
    if phase==1 then click("SignIn") else click("Cancel") end
end
assert(not UI.Account(host) and not saved and phase==2)
assert(tweenCount>0)
signals.no_license={error="no_license"}
host.request=function(req)
    assert(req.Url:match("/device$"))
    return {StatusCode=403,Body="no_license"}
end
saved,opened="https://review.invalid|roblox:123|"..key,nil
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
assert(not UI.Account(host) and saved=="https://review.invalid|roblox:123|"..key and phase==2 and opened:match("/activate$"))
return true
