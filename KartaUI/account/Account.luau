-- Built inside KartaUI. The splash uses the same Core and theme as CreateApp
-- without mounting a second workspace, settings registry or service tree.
function KartaUI.Account(host, onReady, owner)
    local player = game:GetService("Players").LocalPlayer
    local parent = player and player:WaitForChild("PlayerGui", 10)
    if not parent then return nil end
    local identity
    if player and player.UserId and player.UserId > 0 and not host.preview then
        local input = game:GetService("UserInputService")
        local kind = input.TouchEnabled and not input.KeyboardEnabled and "Touch"
            or input.KeyboardEnabled and "Desktop"
            or input.GamepadEnabled and "Gamepad" or "Roblox"
        identity = {
            roblox = tostring(player.UserId), username = player.Name,
            display = player.DisplayName, kind = kind, name = "KARTA " .. kind,
        }
    end
    local device = Device(host, game:GetService("HttpService"), identity)
    if not identity and not host.preview then
        device.canRemember, device.rememberDefault = false, false
    end
    -- A new install remains usable offline. Only verified bindings may start W2.
    local localSession = host.localFirst and not onReady and not device.saved()
    if host.offline or localSession then
        local username = identity and identity.username or "Local"
        local display = identity and identity.display or username
        local now = os.time()
        local localAccount = {
            username = username, display = display, kkid = "LOCAL",
            roblox = identity and identity.roblox or nil,
            role = "user", badges = {}, state = "active",
            profile = "Offline", profile_id = "offline",
            used = 1, avatar_label = display,
            device = "Local session", seen = now, expires = now + 315360000,
            license = {status = "active", slots = 1, ends = nil,
                features = {"stats", "diagnostics", "dashboard", "cloud_publish", "studio"}},
        }
        device.canRemember, device.rememberDefault = false, false
        device.saved = function() return "offline" end
        device.check = function() return localAccount end
        device.accept = function() return false end
        device.forget = function() return true end
        device.renew = function() return true end
        device.release = function() end
        device.logout = function() return {} end
        device.signIn = function() return nil, "Account verification is disabled" end
        device.request = function() return nil, "unauthorized" end
        device.telemetry = function() return nil, "unauthorized" end
        device.loader = function() return nil, "unauthorized", 401 end
    end
    local roleNames={owner="Owner",admin="Admin",moderator="Moderator",user="Member"}
    local function roleName(value)
        return roleNames[value] or (type(value)=="string" and #value>0
            and string.upper(string.sub(value,1,1))..string.sub(value,2) or "Member")
    end
    local function portrait(view, parent, data, size)
        local name=data.avatar_label and data.avatar_label~="" and data.avatar_label or data.username
        local first=name:sub(1,(utf8.offset(name,2) or #name+1)-1):upper()
        local initial=view:label(parent,first,0,0,size,size,"NumericValue","Text","Center")
        local src=type(data.avatar)=="string" and data.avatar:match("^rbxassetid://%d+$")
        if not src and (host.preview or identity and data.roblox==identity.roblox) and player.UserId>0 then
            src="rbxthumb://type=AvatarHeadShot&id="..tostring(player.UserId).."&w=150&h=150"
        end
        if src and view.gui then
            local image=view:box(parent,0,0,size,size,size/2,nil,nil,"ImageLabel")
            local function loaded() initial.Visible=not image.IsLoaded end
            image:GetPropertyChangedSignal("IsLoaded"):Connect(loaded)
            image.Image=src
            loaded()
        end
    end
    local style=host.style or {}
    local theme=owner and owner.theme or style.theme
    local w=Core.new(Themes,{Theme=Themes.Palettes[theme] and theme or "Amethyst"},Motion)
    local appearance=owner and owner.appearance
    if appearance then
        w.appearance.Scale=appearance.Scale
        w.appearance.ReducedMotion=appearance.ReducedMotion
        w.appearance.Performance=appearance.Performance
    else
        local zoom=style.scale
        if type(zoom)=="number" and zoom==zoom then w.appearance.Scale=math.clamp(zoom,75,108)/100 end
        w.appearance.ReducedMotion=host.reducedMotion==true or style.motion==true
        w.appearance.Performance=style.perf==true
    end
    -- Initialize the workspace before its first layout and animation. A later
    -- sign-in from Profile inherits its owner, never overwriting launch defaults.
    if not owner then
        KartaUI.LaunchTheme=w.theme
        KartaUI.LaunchAppearance={
            Scale=w.appearance.Scale, ReducedMotion=w.appearance.ReducedMotion,
            Performance=w.appearance.Performance,
        }
    end
    GlassMaterial(w, Core.make, {UseBlur=false})
    Typography(w)
    Icons(w, Core.make)
    -- Account-only type sizes, before the window scale.
    local label=w.label
    local sizes={Body=19,Description=17,Caption=16,SectionTitle=21}
    function w:label(parent,text,x,y,width,height,role,ink,...)
        if ink=="White" and parent~=self.gui then ink="Text" end
        if ink=="Muted" then ink=function(t) return t.Muted:Lerp(t.Text,.16) end end
        local l=label(self,parent,text,x,y,width,height,role,ink,...)
        if sizes[role] then l.TextSize=sizes[role] end
        if role=="Body" or role=="Description" then l.Font=Enum.Font.BuilderSansMedium end
        return l
    end
    local screen = Core.make("ScreenGui", parent, {
        Name="KartaAccount", ScreenInsets=Enum.ScreenInsets.None, ResetOnSpawn=false,
        DisplayOrder=110, ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
    })
    w.gui = screen
    local offset = UDim2.fromOffset
    -- The launch material has no transparency stops. Only this bounded layer
    -- fades away, revealing the live workspace material at its configured alpha.
    local shell=w:box(screen,0,0,864,584,nil,nil,nil,"CanvasGroup")
    shell.Name="Window"
    shell.GroupTransparency=1
    shell.AnchorPoint=Vector2.new(.5,.5)
    shell.Position=UDim2.fromScale(.5,.5)
    local scale=Core.make("UIScale",shell,{})
    local root=w:box(shell,0,0,0,0,34,"White",0)
    root.Size=UDim2.fromScale(1,1)
    local gradient=w:gradient(root,"Background","BackgroundEnd",32)
    -- Use the same inner surfaces as the workspace to avoid a flash across sign-in.
    gradient.Color=ColorSequence.new(w.colors.Surface:Lerp(w.colors.Background,.22),w.colors.Panel:Lerp(w.colors.BackgroundEnd,.25))
    w:rim(root,.62)
    Festive(w,Core.make,root)
    -- The outer contour extends beyond the normalized drawing area.
    local topFade=w:box(root,0,0,0,0,nil,nil,nil,"CanvasGroup")
    local upper=w:box(topFade,0,0,0,0)
    local lower=w:box(root,0,0,0,0,nil,nil,nil,"CanvasGroup")
    local divider=w:box(root,0,0,1,1,nil,"Muted",.58)
    local waves={}
    local function contours()
        for i=0,12 do
            local arc,wave,other={},{},{}
            for j=0,48 do
                local t=j/48
                local x=(.47+i*.043)*t
                local y=(.29+i*.082)*(1+.24*t-1.24*t*t*t)
                table.insert(arc,Path2DControlPoint.new(UDim2.fromScale(x,y)))
                local r=i/12
                local u=(.46+.54*r)*t
                local v=1-(.84-.74*r)*(1-t)*(1+2.4*t-2.25*t*t)
                -- Curve the outer lines away from the rounded bottom corners.
                v-=.15*r*(1-t)^5
                table.insert(wave,Path2DControlPoint.new(UDim2.fromScale(u,v)))
                table.insert(other,Path2DControlPoint.new(UDim2.fromScale(1-u,v)))
            end
            for _,item in {{upper,arc},{lower,wave}} do
                local path=Core.make("Path2D",item[1],{Thickness=1,Color3=w.colors.BackgroundEnd:Lerp(w.colors.Muted,item[1]==upper and .31 or .22)})
                path:SetControlPoints(item[2])
                if item[1]==lower then table.insert(waves,{path,wave,other}) end
            end
        end
    end
    contours()
    local drifts={}
    local function stopDrift()
        for layer,tween in drifts do tween:Cancel() layer.Scale=1 end
        table.clear(drifts)
    end
    local brand=w:box(root,0,0,310,116,nil,nil,nil,"CanvasGroup")
    local logo=w:label(brand,"KARTA",0,0,310,78,"Brand","White","Center")
    logo.TextSize=81
    local subtitle=w:label(brand,"Konturnaya Karta",0,69,310,28,"Body","Text","Center")
    subtitle.TextSize=21
    brand.AnchorPoint=Vector2.new(.5,.5)
    local brandScale=Core.make("UIScale",brand,{})
    local minimized,closeLogin,conceal=false,nil,nil
    local controls=w:box(root,0,9,87,42,nil,nil,nil,"CanvasGroup")
    controls.ZIndex=7
    local motion=accountAnimator(w,root,brand,subtitle,divider,controls)
    local fold
    local tile=WindowFold(w,Core.make,shell,function() fold(not minimized) end)
    if owner and owner.restoreButton then tile.launcher.Position=owner.restoreButton.Position end
    local function settle()
        motion.finish()
        if tile.running then tile:Finish() end
    end
    function fold(value)
        if value and conceal then conceal() end
        motion.finish()
        minimized=value
        w.minimized=value
        w:syncDecor()
        tile:Set(value,false,scale.Scale)
    end
    for i,icon in {"Min","Close"} do
        local x=(i-1)*45
        w:icon(controls,icon,x+12,12,18,"Text")
        local button=w:button(controls,x,0,42,42,function()
            if i==1 then fold(true) elseif closeLogin then closeLogin() end
        end,13)
        button.Name=i==1 and "Minimize" or "Cancel"
    end
    local version=w:label(root,"KK  ·  "..(host.build or "Preview"),0,0,180,22,"Caption","Muted")
    version.TextSize=14
    local content,split,shellTween
    local dx,dy,bx,by,topLimit=0,0,0,0,0
    local function place(x,y)
        if shellTween then shellTween:Cancel() shellTween=nil shell.GroupTransparency=0 end
        dx,dy=math.clamp(x,-bx,bx),math.clamp(y,topLimit,by)
        w:animate(shell,{Position=UDim2.new(.5,dx,.5,dy)},0)
    end
    local grip=w:box(root,0,0,0,30)
    grip.Name="DragRegion"
    grip.ZIndex=6
    w:dragOn(grip,function(start)
        local x,y=dx,dy
        return function(pos) place(x+pos.X-start.X,y+pos.Y-start.Y) end
    end)
    local pageScale
    -- Keep the 400px column fixed while allowing hover fills past both edges.
    local gutter=12
    -- Keep launch easing local to this window. A resize cancels both logo tweens.
    local tweenService=game:GetService("TweenService")
    local function glide(obj,props,seconds,style,direction)
        if w:duration(seconds)==0 then w:animate(obj,props,0) return end
        local info=TweenInfo.new(seconds,style or Enum.EasingStyle.Sine,direction or Enum.EasingDirection.InOut)
        local tween=tweenService:Create(obj,info,props)
        tween:Play()
        return tween
    end
    local logoMove
    local contourFade,revealDelay=.32,1.35
    local function arrangeContours(W,H,side)
        topFade.Size=offset(W*.4,H*.4)
        upper.Size=offset(W*(side and .39 or .34),H*(side and .29 or .18))
        lower.Size=offset(W*(side and .42 or .54),H*(side and .34 or .38))
        lower.Position=offset(side and 0 or W*.46,H*(side and .66 or .62))
        for _,entry in waves do entry[1]:SetControlPoints(entry[side and 2 or 3]) end
    end
    local revision,opening,viewport=0,false,screen.AbsoluteSize
    local function layout(transition)
        revision+=1
        if opening then return end
        if logoMove then logoMove:Cancel() logoMove=nil end
        local v=viewport
        local W,H,k,mobile=windowMetrics(v,{},w)
        shell.Size=offset(W,H)
        scale.Scale=k
        bx,by=math.max(0,(v.X-W*k)/2),math.max(0,(v.Y-H*k)/2)
        local inset=game:GetService("GuiService"):GetGuiInset()
        topLimit=math.min(0,inset.Y-by)
        place(dx,dy)
        version.Visible=not mobile or not split
        version.Position=offset(25,H-38)
        controls.Position=offset(W-102,9)
        controls.Visible=split==true and content.Name~="Welcome"
        grip.Size=offset(W-(controls.Visible and 104 or 0),math.min(32,H*.065))
        divider.Visible=split==true and not mobile
        divider.Size=offset(math.max(1,math.ceil(1/k)),H-100)
        divider.Position=offset(math.floor(W*.45),50)
        if transition then
            for _,layer in {topFade,lower} do glide(layer,{GroupTransparency=1},contourFade) end
        else
            arrangeContours(W,H,split)
            for _,layer in {topFade,lower} do glide(layer,{GroupTransparency=0},.35) end
        end
        topFade.Visible=not mobile
        lower.Visible=not mobile
        local s=math.min(1,(H-64)/500,(W-32)/(split and 400 or 540))
        if mobile and split then s=math.min(s,(H-192)/500) end
        local x=math.floor(W*(split and not mobile and .725 or .5)-(split and 200 or 270)*s)
        if split then x-=gutter*s end
        local y=math.floor(H/2-250*s+(mobile and split and 78 or (split and 10 or 0)))
        -- Text is rasterised at whole font sizes. Keep the same metrics from
        -- the initial trace to the side column and only translate the logo.
        local initial=y+180*s-(mobile and 12 or 0)
        local target=UDim2.fromScale(split and not mobile and .225 or .5,
            (split and (mobile and y-53 or H/2+6) or initial)/H)
        brandScale.Scale=mobile and .88 or 1
        if transition then
            local ticket=revision
            logoMove=glide(brand,{Position=target},revealDelay)
            task.delay(contourFade,function()
                if w.dead or ticket~=revision then return end
                arrangeContours(W,H,split)
                for _,layer in {topFade,lower} do glide(layer,{GroupTransparency=0},revealDelay-contourFade) end
            end)
        else
            w:animate(brand,{Position=target},0)
        end
        if content then
            pageScale.Scale=s
            w:animate(content,{Position=offset(x,y)},0)
        end
        return x,y,W,H
    end
    w:listen(screen:GetPropertyChangedSignal("AbsoluteSize"),function()
        if screen.AbsoluteSize==viewport then return end
        viewport=screen.AbsoluteSize
        w.drag=nil
        settle()
        layout()
    end)
    local skipIntro=false
    local function page(name,side)
        if conceal then conceal() conceal=nil end
        stopDrift()
        settle()
        local old=content
        local first=side and not split
        local instant=minimized or first and skipIntro
        local transition=first and not instant and w:duration("Entrance")>0
        local reverse=old and name=="Authentication" and not first
        if old then old.Interactable=false end
        split=side
        content=w:box(root,0,0,side and 400+2*gutter or 540,500,nil,nil,nil,"CanvasGroup")
        if side then
            Core.make("UIPadding",content,{PaddingLeft=UDim.new(0,gutter),PaddingRight=UDim.new(0,gutter)})
        end
        content.Name=name
        pageScale=Core.make("UIScale",content,{})
        local x,y,W,H=layout(transition)
        if old then motion.change(old,content,x,y,W,H,first,reverse,instant) end
        return content,W,H
    end
    local function center(p,s,y,h,role,color)
        return w:label(p,s,0,y,400,h,role,color,"Center")
    end
    local function action(p,id,s,x,y,width,fn,primary,h)
        h=h or 46
        local box=w:box(p,x,y,width,h,11,primary and "Accent" or "White",primary and 0 or .88)
        w:rim(box,primary and .6 or .84)
        local caption=w:label(box,s,4,0,width-8,h,primary and "SectionTitle" or "Body",primary and "Panel" or "White","Center")
        caption.TextSize=primary and 23 or 19
        local glyph=width<300 and ({Copy="copy",CopyCode="copy",Open="external-link"})[id]
        if glyph then
            local line=w:box(box,0,0,width,h)
            Core.make("UIListLayout",line,{
                FillDirection=Enum.FillDirection.Horizontal,SortOrder=Enum.SortOrder.LayoutOrder,
                HorizontalAlignment=Enum.HorizontalAlignment.Center,VerticalAlignment=Enum.VerticalAlignment.Center,
                Padding=UDim.new(0,8),
            })
            local mark=lucide(w,line,glyph,0,0,20,primary and "Panel" or "Text")
            caption.Parent=line
            caption.LayoutOrder=1
            caption.TextSize=18
            caption.TextTruncate=Enum.TextTruncate.None
            caption.Size=offset(0,h)
            caption.AutomaticSize=Enum.AutomaticSize.X
            w:listen(caption:GetPropertyChangedSignal("Text"),function()
                mark.Visible=caption.Text==s
            end)
        end
        local btn=w:button(box,0,0,width,h,fn,13)
        btn.Name=id
        return caption,btn
    end
    local function link(p,id,s,x,y,width,fn)
        if id=="Register" or id=="Recover" or id=="Activate" then
            local anchor=id=="Register" and 0 or id=="Recover" and 1 or .5
            local pad=10
            local b=w:button(p,x+anchor*width+(2*anchor-1)*pad,y,0,34,fn,9)
            b.Name=id
            b.AnchorPoint=Vector2.new(anchor,0)
            b.AutomaticSize=Enum.AutomaticSize.X
            Core.make("UIPadding",b,{PaddingLeft=UDim.new(0,pad),PaddingRight=UDim.new(0,pad)})
            local text=w:label(b,s,0,0,0,34,"Description","Accent","Center")
            text.TextTruncate=Enum.TextTruncate.None
            text.AutomaticSize=Enum.AutomaticSize.X
            return b
        end
        w:label(p,s,x,y,width,34,"Description","Text","Center")
        local b=w:button(p,x,y,width,34,fn,9)
        b.Name=id
        return b
    end
    local splash,splashW,splashH=page("Splash")
    local intro=w:duration(.62)
    if intro>0 then shell.Position=UDim2.new(.5,dx,.5,dy+18) end
    shellTween=glide(shell,{Position=UDim2.new(.5,dx,.5,dy),GroupTransparency=0},intro,Enum.EasingStyle.Cubic,Enum.EasingDirection.Out)
    local revealAt=os.clock()+w:duration(motion.launchDuration)
    if intro>0 then
        motion.launch(splash,splashW,splashH,pageScale.Scale,brandScale.Scale)
        for i,layer in {upper,lower} do
            local zoom=Core.make("UIScale",layer,{Scale=1})
            local drift=tweenService:Create(zoom,TweenInfo.new(4+i,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Scale=1.055})
            drift:Play()
            drifts[zoom]=drift
            layer.Destroying:Once(function() drift:Cancel() end)
        end
    end
    local skipSplash=w:button(splash,0,0,540,500,function()
        motion.finish()
        skipIntro=true
        revealAt=0
    end,0,true)
    skipSplash.Name="SkipIntro"
    skipSplash.ZIndex=4
    w:label(splash,"Initializing KK Account…",0,282,540,38,"SectionTitle","Text","Center").TextSize=24
    local track=w:box(splash,70,326,400,8,4,"White",.83)
    local light=w:box(track,0,0,0,8,4,"White")
    w:gradient(light,"Accent","Secondary")
    local function progress(n)
        if splash~=content then return end
        local complete=n==260
        local duration=complete and math.clamp(revealAt-os.clock()-.18,.2,1.18) or .75
        glide(light,{Size=offset(400*n/260,8)},duration)
        if complete and not skipIntro then revealAt=math.max(revealAt,os.clock()+w:duration(duration)) end
    end
    local step=w:label(splash,"Checking device…",0,345,540,34,"Body","Muted","Center")
    progress(86)
    if host.preview then
        w:label(screen,"DEMO",12,0,68,24,"Caption","White","Center").Position=UDim2.new(0,12,1,-34)
    end
    local function linkField(window, panel, x, y, width, url)
        local strip = window:box(panel, x, y, width, 38, 11, "Panel", .1)
        local ring = window:rim(strip, .88)
        local field = window:label(strip, url, 6, 0, width-12, 38, "Caption", "Muted", "Center", true)
        field.TextEditable = false
        field.TextTruncate = Enum.TextTruncate.None
        field.ClipsDescendants = true
        field.Focused:Connect(function()
            window:animate(ring, {Transparency=.35})
            field.CursorPosition = #field.Text+1
            field.SelectionStart = 1
        end)
        field.FocusLost:Connect(function() window:animate(ring, {Transparency=.88}) end)
        return field
    end

    local account, cancelled, remember, greetingEnds
    local remembered=false
    local temporary=host.vault and host.vault.temporary
    remember = device.rememberDefault
    local serial = 0
    local function cancel()
        serial += 1
        cancelled = true
    end
    if owner and owner.gui then
        w:listen(owner.gui.Destroying,cancel)
    end
    local function current(n)
        return not w.dead and not cancelled and serial == n and screen.Parent~=nil
    end
    -- Every network call has a UI deadline. Late callbacks cannot write a
    -- credential, restart the app or replace a newer login attempt.
    local function invoke(n, fn, ...)
        local args = table.pack(...)
        local reply
        local abandoned = false
        task.spawn(function()
            local result = table.pack(pcall(fn, table.unpack(args, 1, args.n)))
            if abandoned and result[1] and result[2] then
                if fn == device.begin then device.cancel(result[2].device_code)
                elseif fn == device.poll or fn == device.signIn then device.revoke(result[2]) end
                return
            end
            reply = result
        end)
        local untilTime = os.clock()+12
        while current(n) and not reply and os.clock() < untilTime do task.wait() end
        abandoned = true
        if not reply or not reply[1] then return nil, "Connection timed out" end
        return table.unpack(reply, 2, reply.n)
    end
    local function panel(p,x,y,width,height)
        local bright=p.Name~="Welcome"
        local box=w:box(p,x,y,width,height,14,bright and "White" or "Panel",bright and .92 or .66)
        return box,w:rim(box,.69)
    end
    local function fitLabel(label,maximum)
        label.TextTruncate=Enum.TextTruncate.None
        label.TextScaled=true
        label.TextWrapped=false
        Core.make("UITextSizeConstraint",label,{MinTextSize=12,MaxTextSize=maximum})
        return label
    end
    local function heading(p,title,subtitle)
        fitLabel(w:label(p,title,0,15,400,42,"Brand","White"),39)
        fitLabel(w:label(p,subtitle,0,54,400,26,"Body","Muted"),19)
    end
    local function finishIntro()
        while current(0) and os.clock()<revealAt do
            task.wait(math.min(.05,revealAt-os.clock()))
        end
    end
    local login,readyBar,readyLabel,proceed,skipLabel
    local stages={"Connecting to game…","Loading settings…","Preparing tools…","Building interface…","Workspace ready"}
    local reached=0
    local function stage(index)
        if w.dead or not readyBar or index<=reached or not stages[index] then return end
        reached=index
        readyLabel.Text=stages[index]
        w:animate(readyBar,{Size=offset(400*index/#stages,8)},"Normal")
    end
    local function verify(n, token, saved)
        progress(172)
        local data, reason, code, denied = invoke(n, device.check, token)
        if data and current(n) then progress(260) end
        finishIntro()
        if not current(n) then
            if not saved then task.spawn(device.revoke,token) end
            return
        end
        -- Brief network outages after a transfer must not turn into a manual
        -- pairing prompt. Always stop on an explicit denial or expired grant.
        if saved then
            for _,seconds in ipairs({2,4,8,15,30,60,60,60}) do
                if data or denied or not (code=="network" or code=="server" or code=="rate"
                    or code==nil and reason=="Connection timed out") then break end
                step.Text="Reconnecting · retry in "..seconds.."s"
                task.wait(seconds)
                if not current(n) then return end
                local pending=invoke(n,device.saved)
                if not current(n) then return end
                if pending~=token then return login("Sign in again") end
                data, reason, code, denied = invoke(n, device.check, token)
                if data and current(n) then
                    progress(260)
                    finishIntro()
                end
                if not current(n) then return end
            end
        end
        if not data then
            if not saved then task.spawn(device.revoke,token) end
            if denied and saved then invoke(n, device.forget) end
            if not current(n) then return end
            return login(reason, saved and not denied and token or nil, nil, code)
        end
        if not saved and not remember then invoke(n, device.forget) end
        if not current(n) then return end
        local stored = invoke(n, device.accept, token, remember and not saved)
        if not current(n) then return end
        remembered=stored and (saved or remember) or false
        local transitioning=not split and not skipIntro
        local p=page("Welcome",true)
        heading(p,saved and "Welcome back!" or "Signed in",
            remembered and "This device is remembered." or "This session won’t be saved.")
        local wipe=w:box(p,358,20,0,36)
        wipe.ClipsDescendants=true
        local check=lucide(w,wipe,"circle-check",0,0,36,"Accent")
        check.ImageTransparency=1
        local function confirm()
            if w.dead or content~=p then return end
            glide(wipe,{Size=offset(36,36)},.42)
            w:animate(check,{ImageTransparency=0},"Entrance")
        end
        local delay=w:duration(transitioning and revealDelay+.15 or .2)
        if delay>0 then task.delay(delay,confirm) else confirm() end
        local card,edge=panel(p,0,103,400,232)
        card.BackgroundTransparency=.45
        edge.Transparency=.8
        local avatar=w:box(card,20,17,54,54,27,"Accent",.78)
        portrait(w,avatar,data,54)
        local badges=table.concat(data.badges or {}," · ")
        local role=roleName(data.role)..(badges~="" and " · "..badges or "")
        w:label(card,data.username,90,16,290,30,"SectionTitle","White").TextSize=23
        w:label(card,role,90,46,290,24,"Description","Accent")
        w:box(card,20,87,360,1,nil,"Muted",.78)
        local function detail(y,key,value,color)
            w:label(card,key,20,y,126,31,"Description","Muted")
            w:label(card,value,150,y,230,31,"Body",color or "Text","Right").TextSize=18
        end
        local ends=data.license.ends
        detail(98,"KK ID",tostring(data.kkid))
        detail(129,ends and "Valid until" or "License",ends and os.date("!%Y-%m-%d",ends) or "Lifetime","Accent")
        detail(160,"Active profile",data.profile~="" and data.profile or "Unnamed")
        detail(191,"Profiles used",string.format("%s / %s",data.used,data.license.slots))
        readyLabel=w:label(p,"Preparing workspace…",0,354,400,28,"Description","Text")
        local track=w:box(p,0,390,400,8,4,"White",.83)
        readyBar=w:box(track,0,0,0,8,4,"White")
        w:gradient(readyBar,"Accent","Secondary")
        stage(1)
        local function skip()
            proceed=true
            skipLabel.Text=reached==#stages and "Opening…" or "Opening when ready…"
        end
        skipLabel=action(p,"Continue","Skip",0,422,400,skip,false,48)
        w:button(p,0,0,400,412,skip,0,true).Name="SkipWelcome"
        greetingEnds=os.clock()+w:duration((transitioning and revealDelay or 0)+1.55)
        account=data
    end
    function login(reason,retry,method,code)
        serial+=1
        local n=serial
        local issue=reason~=nil and not reason:find("storage")
        local p=page(issue and "ConnectionProblem" or "Authentication",true)
        local busy,pending=false,nil
        local status,primary,first,second,toggle,alternate
        local access={
            no_license={title="License required",text="Activate a key on the official website to continue.",
                detail="Open the website, sign in and activate your KK key. Return here and retry.",icon="link",
                route="activate",actionLabel="Open activation"},
            license_expired={title="License expired",text="Activate a new key or extend your license on the website.",
                detail="The device cannot reconnect until the license is active again.",icon="link",
                route="activate",actionLabel="Open activation"},
            license_revoked={title="License revoked",text="This license was revoked. Check your account on the website.",
                detail="Activate a valid license before reconnecting this device.",icon="eye-off",
                route="license",actionLabel="Open license"},
            feature={title="Feature unavailable",text="This license does not include the required feature.",
                detail="Check your license on the website.",icon="eye-off",route="license",
                actionLabel="Open license"},
            limit={title="No free slots",text="Select an active profile on the website.",
                detail="Another device can use the same profile without taking a second slot.",
                icon="layout-grid",route="profiles",actionLabel="Manage profiles"},
            profile={title="Profile unavailable",text="The selected profile is no longer active.",
                detail="Choose or create an active profile on the website, then reconnect this device.",
                icon="layout-grid",route="profiles",actionLabel="Manage profiles"},
            account_suspended={title="Account suspended",text="This KK Account cannot use KARTA right now.",
                detail="Check your account on the website or contact support.",icon="eye-off",
                route="account",actionLabel="Open account"},
            device_revoked={title="Device revoked",text="This device was disconnected from your KK Account.",
                detail="Sign in again to connect this device, or review devices on the website.",
                icon="wifi-off",route="devices",actionLabel="Open devices",relogin=true},
            device_expired={title="Session expired",text="This device session has expired.",
                detail="Sign in again to connect this device.",icon="wifi-off",
                route="devices",actionLabel="Open devices",relogin=true},
        }
        local function back()
            if not current(n) then return end
            if pending then task.spawn(device.cancel,pending) end
            if busy or retry then login() else cancel() end
        end
        closeLogin=function()
            if pending then task.spawn(device.cancel,pending) pending=nil end
            cancel()
        end
        local function message(s)
            if current(n) and status then status.Text=s end
        end
        local feedback
        local function help(route,copyOnly)
            local source=p
            local text,manual=device.visit(route,nil,copyOnly~=false)
            if not current(n) or p~=source then return end
            local label=status or primary
            if not label then return end
            local stamp={original=label.Text}
            if feedback and label.Text==feedback.text then stamp.original=feedback.original end
            stamp.text=manual and "Clipboard unavailable" or text=="Copied" and "Link copied" or text
            feedback=stamp
            label.Text=stamp.text
            task.delay(2,function()
                if current(n) and p==source and feedback==stamp and label.Text==stamp.text then
                    label.Text=stamp.original
                    feedback=nil
                end
            end)
        end
        local footerHeight,linkGap=44,10
        local function links(buttonY,activation)
            local y=buttonY+footerHeight+linkGap
            if activation then
                link(p,"Register","Create account",0,y,120,function() help("register") end)
                link(p,"Activate","Activate key",144,y,112,function() help("activate") end)
                link(p,"Recover","Forgot password?",256,y,144,function() help("recover") end)
            else
                link(p,"Register","Create account",0,y,128,function() help("register") end)
                link(p,"Recover","Forgot password?",258,y,142,function() help("recover") end)
            end
        end
        local function start(browser,resume)
            if busy or not current(n) then return end
            busy=true
            for _,b in {first,second,toggle,alternate} do b.Interactable=false end
            primary.Text="Connecting…"
            if retry and resume then return verify(n,retry,true) end
            local began=os.clock()
            local challenge,err,problem=invoke(n,device.begin)
            if not current(n) then
                if challenge then task.spawn(device.cancel,challenge.device_code) end
                return
            end
            if not challenge then return login(err,nil,browser,problem) end
            pending=challenge.device_code
            local pin=challenge.user_code
            local browserCode=browser and pin or nil
            local deadline=began+challenge.expires_in
            local interval=math.clamp(tonumber(challenge.interval) or 5,5,30)
            p=page(browser and "BrowserConfirmation" or "DeviceCode",true)
            local address=device.link("pair"):gsub("^https://","")
            local label
            local copyCaption,copyTicket
            local function copied()
                if not current(n) or not pending then return end
                local stamp={}
                copyTicket=stamp
                copyCaption.Text="Copied!"
                copyCaption.TextTransparency=.75
                w:animate(copyCaption,{TextTransparency=0},"Entrance")
                task.delay(1.6,function()
                    if current(n) and pending and stamp==copyTicket then
                        copyCaption.Text=browser and "Copy link" or "Copy code"
                    end
                end)
            end
            local feedbackUntil=0
            local function feedback(text)
                feedbackUntil=os.clock()+2
                message(text)
            end
            local function visit(copy)
                task.spawn(function()
                    local result,manual=device.visit("pair",browserCode,copy)
                    if not current(n) or not pending then return end
                    if copy and result=="Copied" then return copied() end
                    feedback(manual and "Clipboard unavailable" or result=="Copied" and "Link copied" or result)
                end)
            end
            if browser then
                heading(p,"Continue in browser","Match this code on the website before approving.")
            else
                heading(p,"Use device code","Enter this code on the KK website.")
            end
            local card,edge=panel(p,0,103,400,162)
            card.BackgroundColor3=w.colors.Panel
            card.BackgroundTransparency=.45
            edge.Color=w.colors.Accent
            edge.Transparency=.6
            local caption=center(card,browser and "Confirmation code" or "Device code",16,26,"SectionTitle","Accent")
            caption.TextSize=19
            local display=pin:sub(1,5).."  "..pin:sub(6)
            fitLabel(w:label(card,display,10,37,380,61,"Brand","White","Center"),43)
            w:box(card,18,106,364,1,nil,"Muted",.78)
            fitLabel(w:label(card,address,10,114,380,38,"Body","Accent","Center"),19)
            status=center(p,"",276,38,"Body","Text")
            local function tick()
                if not current(n) or not pending then return end
                local left=math.max(0,math.ceil(deadline-os.clock()))
                if os.clock()>=feedbackUntil then
                    local format=browser and "Waiting for approval   ·   %d:%02d" or "Code expires in %d:%02d"
                    status.Text=string.format(format,math.floor(left/60),left%60)
                end
                if left>0 then task.delay(1,tick) end
            end
            tick()
            local function copyValue()
                if browser then return visit(true) end
                if host.copy then
                    local ok,result=pcall(host.copy,pin)
                    if ok and result~=false then return copied() end
                end
                feedback("Clipboard unavailable")
            end
            label,second=action(p,"Open","Open website",browser and 0 or 206,326,194,function() visit(false) end,browser,48)
            copyCaption=action(p,browser and "Copy" or "CopyCode",browser and "Copy link" or "Copy code",
                browser and 206 or 0,326,194,copyValue,not browser,48)
            local backY=384
            action(p,"Back","Back",0,backY,400,back,false,footerHeight)
            links(backY)
            if browser and host.open and not host.preview then visit(false) end
            if host.preview then
                local demo=w:box(screen,0,0,146,34,10,"Panel",.1)
                host.followWindow(screen,demo)
                demo.Position=UDim2.new(1,-156,1,-37)
                link(demo,"Approve","Approve demo",0,0,146,host.approve)
                p.Destroying:Once(function() demo:Destroy() end)
            end
            repeat
                task.wait(math.min(host.preview and .25 or interval,math.max(0,deadline-os.clock())))
                if not current(n) then return end
                if os.clock()>=deadline then break end
                local token, why, problem = invoke(n, device.poll, pending)
                if not current(n) then
                    if token then task.spawn(device.revoke,token) end
                    return
                end
                if token == nil then
                    task.spawn(device.cancel,pending)
                    return login(why,nil,browser,problem)
                end
                if token then
                    pending=nil
                    second.Interactable=false
                    label.Text="Checking access…"
                    return verify(n, token, false)
                end
            until os.clock() >= deadline
            task.spawn(device.cancel,pending)
            login("Code expired · try again",nil,browser,"expired")
        end
        if issue then
            local state=access[code or ""]
            if state then
                heading(p,state.title,state.text)
                local box=panel(p,0,124,400,98)
                local icon=w:box(box,18,22,58,58,14,"White",.86)
                lucide(w,icon,state.icon,10,10,38,"Secondary")
                w:label(box,reason,90,12,298,32,"SectionTitle","White").TextSize=20
                w:label(box,state.detail,90,44,292,47,"Description","Text").TextWrapped=true
                status=center(p,"",405,18,"Caption","Muted")
                if state.relogin then
                    primary,first=action(p,"Retry","Sign in again",0,244,400,function() login() end,true,50)
                    local ignored
                    ignored,alternate=action(p,"Open",state.actionLabel,0,304,400,function() help(state.route,false) end)
                else
                    primary,first=action(p,"Open",state.actionLabel,0,244,400,function() help(state.route,false) end,true,50)
                    local ignored
                    ignored,alternate=action(p,"Retry","Retry",0,304,400,function() start(method~=false,true) end)
                end
                local ignored
                ignored,second=action(p,"DeviceCode","Use device code",0,358,400,function() start(false) end)
                return
            end
            local expired=reason:find("expired")~=nil
            heading(p,expired and "Code expired" or "Connection problem",expired and "Request a fresh code to link this device." or "We could not connect to KK Account.")
            local box=panel(p,0,124,400,98)
            local icon=w:box(box,18,22,58,58,14,"White",.86)
            lucide(w,icon,"wifi-off",10,10,38,"Secondary")
            w:label(box,reason,90,12,298,32,"SectionTitle","White").TextSize=20
            w:label(box,"Check your connection or try another sign-in method.",90,44,292,47,"Description","Text").TextWrapped=true
            primary,first=action(p,"Retry","Retry",0,244,400,function() start(method~=false,true) end,true,50)
            local ignored
            ignored,alternate=action(p,"Browser","Continue in browser",0,304,400,function() start(true) end)
            ignored,second=action(p,"DeviceCode","Use device code",0,358,400,function() start(false) end)
            return
        end
        w:label(p,"Welcome back!",0,15,364,42,"Brand","White").TextSize=39
        local function input(name,placeholder,y)
            local box=w:box(p,0,y,400,48,11,"Panel",.48)
            local edge=w:rim(box,.69)
            local field=w:label(box,"",16,0,368,48,"Body","White","Left",true)
            field.Name=name
            field.TextEditable=true
            field.ClearTextOnFocus=false
            field.PlaceholderText=placeholder
            field.PlaceholderColor3=w.colors.Muted
            edge.Color=w.colors.Accent
            field.Focused:Connect(function() w:animate(edge,{Transparency=.12},"Fast") end)
            field.FocusLost:Connect(function() w:animate(edge,{Transparency=.69},"Fast") end)
            field.ClipsDescendants=true
            return field,box,edge
        end
        local username,userBox,userEdge=input("KK username or email","Username or email",104)
        local password,box,passEdge=input("KK password","Password",162)
        password.TextTransparency=1
        password.PlaceholderText=""
        password.Size=offset(314,48)
        local mask=w:label(box,"Password",16,0,314,48,"Body","Muted")
        mask.Active=false
        mask.ZIndex=password.ZIndex+1
        local eyeFill=w:box(box,358,8,32,32,10,"Accent",1)
        local eye=lucide(w,eyeFill,"eye",5,5,22,"Text")
        local hidden=lucide(w,eyeFill,"eye-off",5,5,22,"Text")
        hidden.ImageTransparency=1
        local revealed=false
        local function reveal(value)
            revealed=value
            mask.Visible=not value
            password.TextTransparency=value and 0 or 1
            w:animate(eye,{ImageTransparency=value and 1 or 0},"Fast")
            w:animate(hidden,{ImageTransparency=value and 0 or 1},"Fast")
        end
        conceal=function() reveal(false) end
        local eyeButton=w:button(box,351,2,46,44,function()
            if not busy then reveal(not revealed) end
        end,10,true)
        eyeButton.Name="RevealPassword"
        local hovering,selected=false,false
        local function tintEye(pressed)
            local alpha=pressed and .78 or (hovering or selected) and .88 or 1
            w:animate(eyeFill,{BackgroundTransparency=alpha},"Fast")
        end
        eyeButton.MouseEnter:Connect(function() hovering=true tintEye() end)
        eyeButton.MouseLeave:Connect(function() hovering=false tintEye() end)
        eyeButton.MouseButton1Down:Connect(function() tintEye(true) end)
        eyeButton.MouseButton1Up:Connect(function() tintEye() end)
        eyeButton.SelectionGained:Connect(function() selected=true tintEye() end)
        eyeButton.SelectionLost:Connect(function() selected=false tintEye() end)
        local caps=w:label(box,"CAPS",284,0,60,48,"Caption","Secondary","Center")
        caps.Visible=false
        local inputService=game:GetService("UserInputService")
        local function showCaps(on)
            caps.Visible=on
            password.Size=offset(on and 260 or 314,48)
            mask.Size=password.Size
        end
        local lastLength=0
        password:GetPropertyChangedSignal("Text"):Connect(function()
            local count=utf8.len(password.Text) or 0
            mask.Text=count==0 and "Password" or string.rep("•",math.min(24,count))
            if count==0 then
                showCaps(false)
                reveal(false)
            elseif count==lastLength+1 and password:IsFocused() and inputService.KeyboardEnabled then
                -- Only infer from a typed Latin letter, never from a pasted password.
                local cursor=password.CursorPosition
                local pos=cursor>1 and utf8.offset(password.Text,cursor-1)
                local letter=pos and password.Text:sub(pos,pos) or ""
                if letter:match("^[a-zA-Z]$") then
                    local shift=inputService:IsKeyDown(Enum.KeyCode.LeftShift) or inputService:IsKeyDown(Enum.KeyCode.RightShift)
                    showCaps((letter==letter:upper())~=shift)
                end
            end
            lastLength=count
        end)
        password.FocusLost:Connect(function() showCaps(false) end)
        local tabbing=false
        local function focusNext()
            if tabbing or busy or content~=p or minimized then return end
            tabbing=true
            local target=username:IsFocused() and password or username
            task.defer(function()
                if current(n) and content==p and not minimized then target:CaptureFocus() end
                tabbing=false
            end)
        end
        local tab=inputService.InputBegan:Connect(function(key)
            if not current(n) or content~=p or p.Name~="Authentication" or minimized then return end
            if key.KeyCode==Enum.KeyCode.Tab and (username:IsFocused() or password:IsFocused()) then focusNext() end
            if key.KeyCode==Enum.KeyCode.CapsLock and password:IsFocused() then showCaps(not caps.Visible) end
        end)
        username.Destroying:Once(function() tab:Disconnect() end)
        local shaking={}
        local function invalid(target,stroke,y)
            local id=(target:GetAttribute("Shake") or 0)+1
            target:SetAttribute("Shake",id)
            stroke.Color=Color3.fromHex(w.theme=="Pearl" and "A32142" or "FF8087")
            w:animate(stroke,{Transparency=.12},"Fast")
            local duration=w:duration(.48)
            if duration>0 and not shaking[target] then
                local start=os.clock()
                local frames=game:GetService("RunService").RenderStepped
                shaking[target]=frames:Connect(function()
                    local t=math.clamp((os.clock()-start)/duration,0,1)
                    if t>=1 or not current(n) or content~=p or minimized then
                        shaking[target]:Disconnect()
                        shaking[target]=nil
                        if target.Parent then target.Position=offset(0,y) end
                        return
                    end
                    local x=-10*math.sin(4*math.pi*t)*(1-.8*t)
                    target.Position=offset(x,y)
                end)
            end
            task.delay(.8,function()
                if not current(n) or content~=p or target:GetAttribute("Shake")~=id then return end
                stroke.Color=w.colors.Accent
                w:animate(stroke,{Transparency=.69},"Fast")
            end)
        end
        local _,renderRemember=w:switchTrack(p,351,217,49,26)
        w:label(p,"Remember this device",0,215,336,30,"Body","White")
        status=fitLabel(w:label(p,"Sign in to your KK Account.",0,54,400,26,"Body","Muted"),19)
        toggle=w:button(p,0,214,400,32,function()
            if busy or not device.canRemember then return end
            remember=not remember
            renderRemember(remember)
        end)
        if not device.canRemember then remember=false toggle.Interactable=false end
        toggle.Name="Remember"
        renderRemember(remember,"initial")
        local function submit()
            if busy or not current(n) then return end
            local missingName=not username.Text:find("%S")
            local missingPassword=password.Text==""
            if missingName then invalid(userBox,userEdge,104) end
            if missingPassword then invalid(box,passEdge,162) end
            if missingName or missingPassword then
                return message(missingName and missingPassword and "Enter your username and password"
                    or missingName and "Enter your username or email" or "Enter your password")
            end
            busy=true
            local secret=password.Text
            password.Text=""
            message("Checking KK Account…")
            local token,why,problem=invoke(n,device.signIn,username.Text,secret)
            secret=nil
            if not current(n) then
                if token then task.spawn(device.revoke,token) end
                return
            end
            if token then return verify(n,token,false) end
            busy=false
            if problem=="invalid_credentials" then invalid(box,passEdge,162) end
            message(why or "Try again")
        end
        username.FocusLost:Connect(function(enter) if enter and not busy then password:CaptureFocus() end end)
        password.FocusLost:Connect(function(enter) if enter and not tabbing then submit() end end)
        primary,first=action(p,"SignIn","Sign in",0,263,400,submit,true,48)
        w:box(p,0,341,174,1,nil,"Muted",.73)
        w:box(p,226,341,174,1,nil,"Muted",.73)
        center(p,"or",326,30,"Caption","Muted")
        local alt
        local methodsY=370
        alt,alternate=action(p,"Browser","Browser",0,methodsY,194,function() start(true) end,false,footerHeight)
        local code
        code,second=action(p,"DeviceCode","Device code",206,methodsY,194,function() start(false) end,false,footerHeight)
        if not host.request then
            for _,b in {first,alternate,second} do b.Interactable=false end
            for _,label in {primary,alt,code} do label.TextTransparency=.5 end
            message("Connection unavailable")
        end
        links(methodsY,true)
    end
    task.defer(function()
        local token,storageError=invoke(0,device.saved)
        if storageError then device.canRemember=false remember=false end
        if not current(0) then return end
        if token then
            step.Text="Checking license and profile"
            verify(0,token,true)
        else
            progress(260)
            step.Text="Ready to sign in"
            finishIntro()
            if host.preview and host.stage then host.stage("Splash") end
            if current(0) then login(storageError) end
        end
    end)
    while not account and not cancelled and screen.Parent do task.wait() end
    if not account then
        cancel()
        w:Destroy()
        return nil
    end

    if onReady then onReady(device,account,remembered) end
    local api = {UI=KartaUI}
    local available = true
    local function deadlineFor(identity)
        return os.clock()+math.min(identity.expires, identity.license.ends or identity.expires)-identity.seen
    end
    local untilTime = deadlineFor(account)
    local generation = 0
    local closed = false
    local startStatistics, stream
    local function stopStatistics()
        if stream then
            stream:abort()
            stream=nil
        end
    end
    local function syncStatistics()
        if localSession or host.offline or host.preview or not startStatistics or not available
            or closed or not account or not table.find(account.license.features,"stats") then
            stopStatistics()
            return
        end
        if stream then return end
        local session, ticket, pid = device, generation, account.profile_id
        stream = startStatistics(session, function()
            return session == device and ticket == generation and available and not closed
                and account and account.profile_id == pid and os.clock() < untilTime
        end)
    end
    function api.bindStatistics(start)
        if startStatistics or closed then return end
        startStatistics = start
        syncStatistics()
    end
    function api.finishStatistics()
        if stream and not stream:stopped() then
            local ok = pcall(stream.finish,stream)
            if not ok then stopStatistics() end
        end
    end
    -- Licensed delivery only. The device adapter keeps the bearer private.
    function api.loader(op, data)
        if closed or not available or os.clock()>=untilTime or type(device.loader)~="function" then
            return nil,"disconnected",0
        end
        local revision=generation
        local result, reason, status = device.loader(op, data)
        if revision~=generation or closed or not available or os.clock()>=untilTime then
            return nil,"disconnected",0
        end
        return result, reason, status
    end
    -- The diagnostic build uses only the signed-in owner's current profile.
    function api.farmDirectory()
        if closed or not available or not account or account.role~="owner"
            or os.clock()>=untilTime or not account.profile_id:match("^[%w_-]+$") then return end
        local player=game:GetService("Players").LocalPlayer
        if not player or player.UserId~=1582743553 then return end
        return "KK/farm-reports/"..tostring(account.kkid).."_"..account.profile_id.."_MAIN"
    end
    function api.farmPost(dir,op,body)
        if not dir or dir~=api.farmDirectory() or (op~="incidents" and op~="diagnostic-permissions") then
            return nil,"disconnected"
        end
        local revision=generation
        local session=device
        local reply
        local worker=task.spawn(function()
            reply=table.pack(pcall(session.telemetry,op,body))
        end)
        local deadline=os.clock()+25
        while not reply and revision==generation and not closed and os.clock()<deadline do task.wait(0.1) end
        if not reply then pcall(task.cancel,worker) end
        if revision~=generation or dir~=api.farmDirectory() then return nil,"disconnected" end
        if not reply or not reply[1] then return nil,"network" end
        return reply[2],reply[3]
    end
    api.connection = table.freeze({
        request=function(module, operation)
            if closed or not available or os.clock()>=untilTime then return nil,"disconnected" end
            local revision = generation
            local session=device
            local reply
            task.spawn(function()
                reply=table.pack(pcall(session.request,module,operation))
            end)
            local deadline=os.clock()+12
            while not reply and revision==generation and not closed and os.clock()<deadline do task.wait() end
            if revision~=generation or not available or closed or os.clock()>=untilTime then return nil,"disconnected" end
            if not reply or not reply[1] then return nil,"network" end
            return reply[2],reply[3]
        end,
    })
    if host.preview then api.previewData = account end
    api.stage=stage
    function api.status(text)
        if type(text)=="string" and #text>0 and #text<=80 and readyLabel and not w.dead then
            readyLabel.Text=text
        end
    end
    function api.reveal(window)
        if w.dead then return end
        if window.dead then w:Destroy() return end
        if not onReady then
            local shutdown=window.shutdown
            function window:shutdown()
                api.finishStatistics()
                local draining, session = stream, device
                local function release()
                    closed,available=true,false
                    generation+=1
                    stopStatistics()
                    session.release()
                end
                if draining and not draining:stopped() then
                    task.spawn(function()
                        local untilAt = os.clock()+16
                        while not draining:stopped() and os.clock()<untilAt do task.wait(.1) end
                        release()
                    end)
                else release() end
                if shutdown then shutdown(self) end
            end
        end
        local frame=window.root.Parent
        frame.Visible=false
        if host.preview and host.stage then host.stage("Welcome") end
        stage(#stages)
        skipLabel.Text="Open now"
        local function finish()
            if not window.dead and window.root.Parent==frame then
                if tile.placed and window.restoreButton then window.restoreButton.Position=tile.launcher.Position end
                if minimized and not window.minimized and window.Minimize then window:Minimize(true,true) end
                frame.Visible=true
            end
            w:Destroy()
        end
        local function skip()
            return proceed or minimized or window.minimized or w.dead or window.dead or not screen.Parent
                or window.root.Parent~=frame or w:duration("Entrance")==0 or window:duration("Entrance")==0
        end
        -- Workspace services can start immediately. Only the disposable account
        -- layer animates, leaving the live window's layout and controls intact.
        local readyAt=math.max(greetingEnds,os.clock()+w:duration("Normal"))
        local function play()
            local step=game:GetService("RunService").RenderStepped
            while not skip() and os.clock()<readyAt do step:Wait() end
            -- After the host restores the saved position, an explicit drag
            -- takes precedence, including on Skip and with motion disabled.
            if (dx~=0 or dy~=0) and not window.dead and not window.minimized then frame.Position=shell.Position end
            if skip() then return end
            -- The host and the preview can mount their windows in different
            -- GUI containers. Keep the outgoing layer above its destination.
            screen.DisplayOrder=math.max(screen.DisplayOrder,window.gui.DisplayOrder+1)
            if screen.Parent~=window.gui.Parent then screen.Parent=window.gui.Parent end
            motion.finish()
            opening=true
            w.drag=nil
            grip.Active=false
            local ticket=revision
            local cover=w:button(shell,0,0,0,0,function() proceed=true end,0,true)
            cover.Name="SkipWorkspaceReveal"
            cover.Size=UDim2.fromScale(1,1)
            cover.ZIndex=10
            revealWorkspace(w,window,{
                shell=shell,root=root,content=content,bar=readyBar,divider=divider,version=version,
                brand=brand,logo=logo,subtitle=subtitle,zoom=brandScale,scale=scale.Scale,
            },function() return skip() or ticket~=revision end,step)
        end
        task.defer(function()
            local ok,reason=pcall(play)
            finish()
            if not ok and host.preview then error(reason,0) end
        end)
    end
    local attached = false
    function api.attach(ui)
        assert(not attached, "Account already attached")
        attached = true
        -- The live host exposes its Settings and Debug tabs. Keep the account
        -- summary inside Settings; device actions are diagnostics and live in
        -- Debug. The old standalone KK Account tab is intentionally gone.
        local hostControls = ui.controls
        local tab = hostControls and hostControls.config or ui.AddTab("Settings")
        local debugTab = hostControls and hostControls.debug or tab
        ui.accountConnection = api.connection
        local profile = tab.AddFolder("Profile")
        local f = debugTab.AddFolder("Connection")
        local busy, disconnected = false, false
        local function date(seconds)
            return seconds and os.date("!%Y-%m-%d %H:%M UTC", seconds) or "—"
        end
        f.Inline(function(parent, y, width)
            if disconnected then return 0 end
            local view = ui.window
            local row = view:glass(parent, 0, y, width, 87, 18, "Glass", "Panel", .04, false)
            local avatar = view:box(row, 14, 14, 58, 58, 29, "Active")
            portrait(view,avatar,account,58)
            view:label(row, account.display and account.display ~= "" and account.display or account.username, 88, 12, width-102, 32, "SectionTitle")
            view:label(row, "@" .. account.username .. "   ·   KK " .. tostring(account.kkid), 88, 44, width-102, 26, "Caption")
            row.Size=UDim2.fromOffset(width,128)
            local role=roleName(account.role)
            local marks=table.concat(account.badges or {},"  /  ")
            view:label(row,role,16,84,96,28,"NavigationLabel","Text")
            if marks~="" and width>156 then
                local badge=view:box(row,116,85,math.min(width-132,26+8*#marks),26,10,"Active")
                view:label(badge,marks,6,0,math.min(width-132,26+8*#marks)-12,26,"NavigationLabel","Text","Center")
            end
            return 140
        end)
        local labels = {}
        for _, name in {"Account", "Avatar", "License", "Profiles", "Active profile", "Device", "Expires", "Last contact"} do
            labels[name] = f.AddLabel("")
        end
        local function refresh()
            local lic = account.license
            labels.Account.Text = "Account   ·   " .. account.state
            labels.Avatar.Text = "Avatar   ·   " .. (account.avatar_label or "Initials")
            labels.License.Text = "License   ·   " .. (lic.ends and "Timed" or "Lifetime") .. "   /   " .. lic.status .. "   /   " .. (lic.ends and date(lic.ends) or "No expiry")
            labels.Profiles.Text = string.format("Profiles   ·   %d/%d used   ·   %d free", account.used, lic.slots, lic.slots-account.used)
            labels["Active profile"].Text = "Active profile   ·   " .. account.profile
            labels.Device.Text = "Connected   ·   " .. tostring(account.device)
            labels.Expires.Text = "Device expires   ·   " .. date(account.expires)
            labels["Last contact"].Text = "Last contact   ·   " .. date(account.seen)
        end
        refresh()
        local checks=0
        local renewAt=0
        local attempt = 0
        local function watch(session)
            session.onDenied=function(reason)
                if session~=device or closed or disconnected then return end
                attempt+=1
                generation+=1
                stopStatistics()
                disconnected,available,busy=true,false,false
                account=nil
                for _,label in labels do label.Text="" end
                labels.Device.Text=reason
                f.Refresh()
                profile.Refresh()
                session.forget()
            end
        end
        watch(device)
        local function run(logout, manual)
            if disconnected or closed or (busy and not logout) then return end
            busy = true
            attempt += 1
            local ticket = attempt
            local session = device
            if logout then
                stopStatistics()
                generation += 1
                available = false
                disconnected = true
            end
            labels.Device.Text = logout and "Disconnecting…" or "Checking permission…"
            local done = false
            local function finish(result, reason, code, denied, cleared)
                if done or ticket~=attempt or closed then return end
                done, busy = true, false
                if result and not logout and result.profile_id~=account.profile_id then
                    result,reason,denied=nil,"Profile changed · sign in again",true
                end
                -- Runtime entitlement denial ends this binding. Startup vault
                -- recovery still distinguishes entitlement from token validity.
                if code=="license_expired" or code=="license_revoked" or code=="no_license"
                    or code=="account_suspended" or code=="profile" then denied=true end
                available = not logout and result~=nil
                if not available then stopStatistics() end
                if logout or denied then
                    generation += 1
                    disconnected = true
                    if cleared==nil then cleared=session.forget() end
                    account = nil
                    for _,label in labels do label.Text="" end
                    labels.Device.Text = not cleared and "Clear device storage manually"
                        or logout and not result and "Revocation unconfirmed · check the website"
                        or reason or "Disconnected · sign in again"
                elseif result then
                    account = result
                    untilTime=deadlineFor(account)
                    if manual and stream and stream:stopped() then stream=nil end
                    syncStatistics()
                    if remembered and temporary and os.clock()>=renewAt and session.renew() then
                        renewAt=os.clock()+600
                    end
                    refresh()
                else
                    generation += 1
                    labels.Account.Text = "Access paused · refresh to retry"
                    labels.License.Text = reason or "Unable to verify license"
                    labels.Device.Text = "Disconnected · retrying"
                end
                f.Refresh()
                profile.Refresh()
            end
            if not logout and checks>=2 then finish(nil,"Network timeout · retry") return end
            task.delay(12, function() finish(nil,"Network timeout · retry") end)
            task.spawn(function()
                if logout then
                    local result, reason, problem, cleared = session.logout()
                    finish(result,reason,problem,false,cleared)
                else
                    checks+=1
                    local reply=table.pack(pcall(session.check))
                    checks-=1
                    if reply[1] then finish(table.unpack(reply,2,reply.n)) else finish(nil,"Network error") end
                end
            end)
        end
        local function heartbeat()
            if closed or not ui.window or ui.window.dead then return end
            run(false)
            task.delay(120,heartbeat)
        end
        task.delay(120,heartbeat)
        f.AddButton("Refresh connection", function() run(false,true) end)
        local function signIn()
            if busy or closed then return end
            if not disconnected and not localSession then
                ui.Notify("Sign out of this device before switching accounts.")
                return
            end
            busy=true
            local fresh, identity
            local workspaceFrame=ui.window.root.Parent
            local visible=workspaceFrame.Visible
            workspaceFrame.Visible=false
            local loginView=KartaUI.Account(host,function(d,a,persisted) fresh,identity,remembered=d,a,persisted end,ui.window)
            busy=false
            if not loginView then
                if not closed and not ui.window.dead then workspaceFrame.Visible=visible end
                return
            end
            if closed or ui.window.dead then
                task.spawn(fresh.logout)
                loginView.reveal(ui.window)
                return
            end
            generation+=1
            stopStatistics()
            localSession=false
            device,account=fresh,identity
            watch(device)
            untilTime=deadlineFor(account)
            disconnected,available=false,true
            syncStatistics()
            refresh()
            f.Refresh()
            profile.Refresh()
            loginView.reveal(ui.window)
        end
        f.AddButton(localSession and "Connect KK Account" or "Sign in again",signIn)
        local function visit(title,route)
            local view = ui.window
            local width = math.min(view.W-18, 412)
            local panel = view:Overlay(width, 152)
            view:label(panel, title .. " · " .. device.visit(route), 18, 8, width-36, 36, "SectionTitle")
            linkField(view, panel, 14, 49, width-28, device.link(route))
            view:Action(panel, "Done", width-107, 99, 90, function() view:Close() end, true)
        end
        for _, item in {{"Manage account", "account"}, {"Profiles", "profiles"},
            {"License", "license"}, {"Devices", "devices"}, {"Statistics", "stats"},
            {"Telegram", "telegram"}} do
            f.AddButton(item[1],function() visit(item[1],item[2]) end)
        end
        local function signOut()
            if localSession then
                signIn()
                return
            end
            ui.window:Modal({Title="Disconnect device?", Message="You can sign in again here. Other devices stay connected.",
                Confirm="Disconnect", Callback=function(ok) if ok then run(true) end end})
        end
        f.AddButton("Sign out of this device",signOut)
        profile.build=function(view,v)
            if disconnected or not account or localSession then
                view:label(v.host,localSession and "Offline · Statistics are off" or labels.Device.Text,0,0,v.width,38,"Body")
                view:Action(v.host,localSession and "Connect KK Account" or "Sign in again",0,46,math.min(v.width :: number,240),signIn,true)
                return
            end
            local a=table.clone(account)
            a.role,a.badges=roleName(account.role),account.badges or {}
            renderProfile(view,v,a,function(route)
                visit(route=="account" and "Open website" or "Open Telegram",route)
            end,signOut,remembered and "Remembered" or "Session only",available and os.clock()<untilTime)
        end
    end
    return api
end
