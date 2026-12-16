-- Built inside KartaUI. The splash uses the same Core and theme as CreateApp
-- without mounting a second workspace, settings registry or service tree.
function KartaUI.Account(host)
    local player = game:GetService("Players").LocalPlayer
    local parent = player and player:WaitForChild("PlayerGui", 10)
    if not parent then return nil end
    local device = Device(host, game:GetService("HttpService"))
    local w = Core.new(Themes, {Theme="Amethyst"}, Motion)
    w.appearance.ReducedMotion = host.reducedMotion == true
    GlassMaterial(w, Core.make, {UseBlur=false})
    Typography(w)
    Icons(w, Core.make)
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
    shell.AnchorPoint=Vector2.new(.5,.5)
    shell.Position=UDim2.fromScale(.5,.5)
    local scale=Core.make("UIScale",shell,{})
    local root=w:box(shell,0,0,0,0,34,"White",0)
    root.Size=UDim2.fromScale(1,1)
    local gradient=w:gradient(root,"Background","BackgroundEnd",32)
    gradient.Color=ColorSequence.new(w.colors.Background:Lerp(w.colors.Panel,.36),w.colors.BackgroundEnd)
    w:rim(root,.62)
    local upper=w:box(root,0,0,0,0)
    local lower=w:box(root,0,0,0,0)
    local divider=w:box(root,0,0,1,1,nil,"Muted",.73)
    local waves={}
    local function contours()
        for i=0,12 do
            local arc,wave,other={},{},{}
            for j=0,48 do
                local t=j/48
                local x=(.47+i*.043)*t
                local y=(.29+i*.055)*(1+.23*t-1.23*t*t*t)
                table.insert(arc,Path2DControlPoint.new(UDim2.fromScale(x,y)))
                local r=i/12
                local u=(.46+.54*r)*t
                local v=1-(.9-.76*r)*(1-t)*(1+2.7*t-1.9*t*t)
                table.insert(wave,Path2DControlPoint.new(UDim2.fromScale(u,v)))
                table.insert(other,Path2DControlPoint.new(UDim2.fromScale(1-u,v)))
            end
            for _,item in {{upper,arc},{lower,wave}} do
                local path=Core.make("Path2D",item[1],{Thickness=1,Color3=w.colors.Background:Lerp(w.colors.Muted,.31)})
                path:SetControlPoints(item[2])
                if item[1]==lower then table.insert(waves,{path,wave,other}) end
            end
        end
    end
    contours()
    local brand=w:box(root,0,0,310,116,nil,nil,nil,"CanvasGroup")
    local logo=w:label(brand,"KARTA",0,0,310,78,"Brand","White","Center")
    logo.TextSize=82
    w:label(brand,"Konturnaya Karta",0,78,310,28,"SectionTitle","Muted","Center")
    brand.Visible=false
    local content,split,previous
    local dx,dy,bx,by,topLimit=0,0,0,0,0
    local function place(x,y)
        dx,dy=math.clamp(x,-bx,bx),math.clamp(y,topLimit,by)
        shell.Position=UDim2.new(.5,dx,.5,dy)
    end
    local grip=w:box(root,0,0,0,30)
    grip.Name="DragRegion"
    grip.ZIndex=6
    w:dragOn(grip,function(start)
        local x,y=dx,dy
        return function(pos) place(x+pos.X-start.X,y+pos.Y-start.Y) end
    end)
    local pageScale
    local function layout()
        local v=screen.AbsoluteSize
        local W,H,k,mobile=windowMetrics(v,{},w)
        shell.Size=offset(W,H)
        scale.Scale=k
        bx,by=math.max(0,(v.X-W*k)/2),math.max(0,(v.Y-H*k)/2)
        local inset=game:GetService("GuiService"):GetGuiInset()
        topLimit=math.min(0,inset.Y-by)
        place(dx,dy)
        grip.Size=offset(W,math.min(40,H*.075))
        divider.Visible=split==true and not mobile
        divider.Size=offset(1,H-88)
        divider.Position=offset(math.floor(W*.45),44)
        upper.Size=offset(W*(split and .39 or .34),H*(split and .30 or .24))
        lower.Size=offset(W*(split and .42 or .54),H*(split and .29 or .38))
        lower.Position=offset(split and 0 or W*.46,H*(split and .71 or .62))
        upper.Visible=not mobile
        lower.Visible=not mobile
        local s=math.min(1,(H-64)/500,(W-32)/(split and 400 or 540))
        if mobile and split then s=math.min(s,(H-162)/500) end
        local x=math.floor(W*(split and not mobile and .725 or .5)-(split and 200 or 270)*s)
        local y=math.floor(H/2-250*s+(mobile and split and 52 or 0))
        brand.Position=offset(math.floor(W*(mobile and .5 or .231)-155),mobile and y-116 or H/2-68)
        if content then
            pageScale.Scale=s
            w:animate(content,{Position=offset(x,y)},0)
        end
        return x,y
    end
    layout()
    w:listen(screen:GetPropertyChangedSignal("AbsoluteSize"),function() w.drag=nil layout() end)
    local function page(name,side)
        local exit=content and w:duration("Exit") or 0
        if previous then previous:Destroy() previous=nil end
        if content then
            local old=content
            previous=old
            old.Interactable=false
            w:animate(old,{GroupTransparency=1},"Exit")
            task.delay(w:duration("Exit"),function()
                if previous==old then previous=nil old:Destroy() end
            end)
        end
        split=side
        for _,entry in waves do entry[1]:SetControlPoints(entry[side and 2 or 3]) end
        if side and not brand.Visible then
            brand.GroupTransparency=1
            brand.Visible=true

        elseif not side and brand.Visible then
            w:animate(brand,{GroupTransparency=1},"Exit")
            task.delay(w:duration("Exit"),function() if not split and not w.dead then brand.Visible=false end end)
        end
        content=w:box(root,0,0,side and 400 or 540,500,nil,nil,nil,"CanvasGroup")
        content.Name=name
        pageScale=Core.make("UIScale",content,{})
        local x,y=layout()
        content.Position=offset(x,y+7)
        content.GroupTransparency=1
        local pageView=content
        pageView.Interactable=false
        local function enter()
            if w.dead or content~=pageView then return end
            if previous then previous:Destroy() previous=nil end
            if not side then brand.Visible=false end
            if side then w:animate(brand,{GroupTransparency=0},"Entrance") end
            local left,top=layout()
            pageView.Position=offset(left,top+7)
            pageView.Interactable=true
            w:animate(pageView,{GroupTransparency=0,Position=offset(left,top)},"Entrance")
        end
        if exit>0 then task.delay(exit,enter) else enter() end
        return pageView
    end
    local function center(p,s,y,h,role,color)
        return w:label(p,s,0,y,400,h,role,color,"Center")
    end
    local function action(p,id,s,x,y,width,fn,primary,h)
        h=h or 46
        local box=w:box(p,x,y,width,h,11,primary and "Accent" or "White",primary and 0 or .91)
        w:rim(box,primary and .6 or .84)
        local caption=w:label(box,s,4,0,width-8,h,primary and "SectionTitle" or "Body",primary and "Panel" or "White","Center")
        caption.TextSize=primary and 21 or 18
        local btn=w:button(box,0,0,width,h,fn,13)
        btn.Name=id
        return caption,btn
    end
    local function link(p,id,s,x,y,width,fn)
        w:label(p,s,x,y,width,34,"Description","Text","Center")
        local b=w:button(p,x,y,width,34,fn,9)
        b.Name=id
        return b
    end
    local splash=page("Splash")
    local title=w:label(splash,"KARTA",0,115,300,92,"Brand","White","Center")
    title.TextSize=94
    w:label(splash,"Konturnaya Karta",0,204,300,34,"SectionTitle","Muted","Center").TextSize=23
    w:label(splash,"Initializing KK Account…",6,273,520,38,"SectionTitle","White").TextSize=23
    local track=w:box(splash,6,323,526,14,7,"White",.83)
    local light=w:box(track,0,0,0,14,7,"Accent")
    local function progress(n)
        if splash==content then w:animate(light,{Size=offset(526*n/260,14)},"Fast") end
    end
    local step=w:label(splash,"Checking device…",6,349,530,34,"Body","Muted")
    progress(86)
    if host.preview then
        w:label(root,"DEMO",22,14,68,24,"Caption","Text","Center")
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
    remember = device.rememberDefault
    local serial = 0
    local function cancel()
        serial += 1
        cancelled = true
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
                elseif fn == device.poll then device.revoke(result[2]) end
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
        local box=w:box(p,x,y,width,height,14,"Panel",.49)
        w:rim(box,.69)
        return box
    end
    local function heading(p,title,subtitle)
        w:label(p,title,0,10,400,46,"Brand","White").TextSize=39
        w:label(p,subtitle,0,58,400,28,"Body","Muted").TextSize=18
    end
    local function stroke(parent,x,y,a,b,color)
        local line=w:box(parent,(x+a)/2,(y+b)/2,math.sqrt((x-a)^2+(y-b)^2),2,1,color)
        line.AnchorPoint=Vector2.new(.5,.5)
        line.Rotation=math.deg(math.atan2(b-y,a-x))
    end
    local function outline(parent,x,y,width,height,r,angle)
        local box=w:box(parent,x,y,width,height,r)
        box.Rotation=angle or 0
        w:rim(box,.15)
        return box
    end
    local login,readyBar,proceed
    local function verify(n, token, saved)
        progress(172)
        local data, reason, denied = invoke(n, device.check, token)
        if not current(n) then
            if not saved then task.spawn(device.revoke,token) end
            return
        end
        if not data then
            if not saved then task.spawn(device.revoke,token) end
            if denied and saved then invoke(n, device.forget) end
            if not current(n) then return end
            return login(reason, saved and not denied and token or nil)
        end
        if not saved and not remember then invoke(n, device.forget) end
        if not current(n) then return end
        local stored = invoke(n, device.accept, token, remember and not saved)
        if not current(n) then return end
        progress(260)
        local p=page("Welcome",true)
        local title=w:label(p,"Welcome, "..data.username,0,8,400,46,"Brand","White")
        title.TextSize=math.min(34,math.floor(818/(10+utf8.len(data.username))))
        w:label(p,saved and "Your device is connected." or "Your device has been approved.",0,54,400,28,"Body","Muted")
        local identity=panel(p,0,100,400,86)
        local avatar=w:box(identity,18,15,56,56,28,"Active")
        if type(data.avatar) == "string" and data.avatar:match("^rbxassetid://%d+$") then
            local image = w:box(avatar,0,0,56,56,28,nil,nil,"ImageLabel")
            image.Image = data.avatar
        else
            w:label(avatar, string.upper(string.sub(data.username,1,utf8.offset(data.username,2) and utf8.offset(data.username,2)-1 or -1)),0,0,56,56,"NumericValue","Accent","Center")
        end
        local term = data.license.ends and os.date("!%Y-%m-%d", data.license.ends) or "Lifetime"
        w:label(identity,data.username,88,7,300,25,"SectionTitle","White")
        w:label(identity,"@"..data.username,88,32,300,22,"Caption","Text")
        w:label(identity,"KK ID "..tostring(data.kkid),88,54,153,22,"Caption","Text")
        local badges=table.concat(data.badges or {}," · ")
        w:label(identity,(data.role or "Member")..(badges~="" and " · "..badges or ""),240,54,146,22,"Caption","Accent","Right")
        local lic=panel(p,0,199,400,99)
        w:label(lic,"License active",22,7,354,22,"Caption","Text")
        w:label(lic,term,22,29,354,36,"Brand","Accent")
        w:label(lic,string.format("Profiles   %s / %s    ·    %s",data.used or "—",data.license.slots or "—",data.profile),22,66,354,25,"Body","Text")
        w:label(p,"Preparing workspace…",0,314,400,28,"Body","Text")
        local track=w:box(p,0,352,400,10,5,"White",.76)
        readyBar=w:box(track,0,0,0,10,5,"Accent")
        w:animate(readyBar,{Size=offset(174,10)},"Normal")
        local _,go=action(p,"Continue","Continue",0,389,400,function() proceed=true end,true)
        center(p,stored and (saved or remember) and "This device is remembered." or "This session is not saved on this device.",448,30,"Caption","Muted")
        greetingEnds=os.clock()+w:duration("Exit")+w:duration("Entrance")
        account=data
    end
    function login(reason,retry,method)
        serial+=1
        local n=serial
        local issue=reason~=nil and not reason:find("storage")
        local p=page(issue and "ConnectionProblem" or "Authentication",true)
        local busy,pending=false,nil
        local status,primary,first,second,toggle,alternate
        local function back()
            if not current(n) then return end
            if pending then task.spawn(device.cancel,pending) end
            if busy or retry then login() else cancel() end
        end
        local function message(s)
            if current(n) and status then status.Text=s end
        end
        local function help(route)
            local text,manual=device.visit(route,nil,true)
            if not current(n) then return end
            if manual then
                local linkBox=linkField(w,p,0,441,400,device.link(route))
                linkBox:CaptureFocus()
                linkBox.FocusLost:Connect(function() linkBox.Parent:Destroy() end)
            else message(text) end
        end
        local function links(y)
            link(p,"Register","Create account",0,y,128,function() help("register") end)
            link(p,"Recover","Forgot password?",258,y,142,function() help("recover") end)
        end
        local function start(browser,resume)
            if busy or not current(n) then return end
            busy=true
            for _,b in {first,second,toggle,alternate} do b.Interactable=false end
            primary.Text="Connecting…"
            if retry and resume then return verify(n,retry,true) end
            local began=os.clock()
            local challenge,err=invoke(n,device.begin)
            if not current(n) then
                if challenge then task.spawn(device.cancel,challenge.device_code) end
                return
            end
            if not challenge then return login(err,nil,browser) end
            pending=challenge.device_code
            local pin=challenge.user_code
            local browserCode=browser and pin or nil
            local deadline=began+challenge.expires_in
            local interval=math.clamp(tonumber(challenge.interval) or 5,5,30)
            p=page(browser and "BrowserConfirmation" or "DeviceCode",true)
            local address=device.link("pair"):gsub("^https://","")
            local field,label
            local function selectValue(value)
                if field then field.Parent:Destroy() end
                field=linkField(w,p,0,browser and 397 or 284,400,value)
                if not browser then status.Visible=false end
                field:CaptureFocus()
                local box=field
                box.FocusLost:Connect(function()
                    if field==box then field=nil box.Parent:Destroy() status.Visible=true end
                end)
            end
            local function visit(copy)
                task.spawn(function()
                    local result,manual=device.visit("pair",browserCode,copy)
                    if not current(n) or not pending then return end
                    if manual then selectValue(device.link("pair",browserCode)) else message(result) end
                end)
            end
            if browser then
                heading(p,"Continue in browser","Approve this device on the website to continue.")
                local box=panel(p,0,100,400,104)
                w:box(box,24,26,52,52,14,"White",.86)
                outline(box,39,48,13,22,7,45)
                outline(box,49,35,13,22,7,45)
                stroke(box,44,58,57,45,"White")
                w:box(box,92,17,1,70,nil,"Muted",.6)
                w:label(box,address,107,13,282,30,"SectionTitle","White").TextSize=21
                local pill=w:box(box,106,52,248,34,17,"White",.89)
                status=w:label(pill,"Waiting for approval",34,0,211,34,"Caption","Text")
                local spinner=w:box(pill,10,8,18,18)
                for j=1,10 do
                    local t=j*math.pi/5
                    w:box(spinner,8+7*math.cos(t),8+7*math.sin(t),3,3,2,"Accent",j*.08)
                end
                if not host.reducedMotion then
                    local function turn()
                        if not current(n) or not pending then return end
                        spinner.Rotation=0
                        w:animate(spinner,{Rotation=360},1.1)
                        task.delay(1.1,turn)
                    end
                    turn()
                end
                center(p,"Match this code on the website   ·   "..pin,211,32,"Description","Text")
                label,second=action(p,"Open","Open website",0,256,400,function() visit(false) end,true)
                local copy=action(p,"Copy","Copy link",0,312,400,function() visit(true) end)
                outline(copy.Parent,137,14,12,14,3)
                outline(copy.Parent,141,18,12,14,3)
                link(p,"Back","Back",100,366,200,back)
                links(437)
                if not host.preview then visit(false) end
            else
                heading(p,"Use device code","Enter the code on the website to link this device.")
                local box=panel(p,0,106,400,108)
                box.BackgroundColor3=w.colors.Active
                box.BackgroundTransparency=.24
                w:label(box,pin:sub(1,5).." "..pin:sub(6),6,0,388,108,"Brand","White","Center").TextSize=56
                local site=panel(p,0,229,400,43)
                center(site,address,0,43,"SectionTitle","White")
                status=center(p,"",282,32,"Body","Text")
                local function tick()
                    if not current(n) or not pending then return end
                    local left=math.max(0,math.ceil(deadline-os.clock()))
                    status.Text=string.format("This code expires in %d:%02d.",math.floor(left/60),left%60)
                    if left>0 then task.delay(1,tick) end
                end
                tick()
                action(p,"CopyCode","Copy code",0,329,194,function()
                    if host.copy then
                        local ok,result=pcall(host.copy,pin)
                        if ok and result~=false then message("Code copied") return end
                    end
                    selectValue(pin)
                end,true,52)
                label,second=action(p,"Open","Open website",206,329,194,function() visit(false) end,false,52)
                action(p,"Back","Back",0,403,400,back)
            end
            if host.preview then link(p,"Approve","Approve demo",123,browser and 397 or 454,154,host.approve) end
            repeat
                task.wait(math.min(host.preview and .25 or interval,math.max(0,deadline-os.clock())))
                if not current(n) then return end
                if os.clock()>=deadline then break end
                local token, why = invoke(n, device.poll, pending)
                if not current(n) then
                    if token then task.spawn(device.revoke,token) end
                    return
                end
                if token == nil then
                    task.spawn(device.cancel,pending)
                    return login(why,nil,browser)
                end
                if token then
                    pending=nil
                    second.Interactable=false
                    label.Text="Checking access…"
                    return verify(n, token, false)
                end
            until os.clock() >= deadline
            task.spawn(device.cancel,pending)
            login("Code expired · try again",nil,browser)
        end
        if issue then
            local expired=reason:find("expired")~=nil
            heading(p,expired and "Code expired" or "Connection problem",expired and "Request a fresh code to link this device." or "We could not connect to KK Account.")
            local box=panel(p,0,110,400,102)
            local icon=w:box(box,18,22,58,58,14,"White",.86)
            for radius=9,25,8 do
                local points={}
                for j=-8,8 do
                    local t=j*.095
                    table.insert(points,Path2DControlPoint.new(offset(29+radius*math.sin(t),43-radius*math.cos(t))))
                end
                Core.make("Path2D",icon,{Thickness=2,Color3=w.colors.Secondary}):SetControlPoints(points)
            end
            stroke(icon,14,47,45,11,"Secondary")
            w:label(box,reason,90,12,298,32,"SectionTitle","White").TextSize=17
            w:label(box,"Check your connection or try another sign-in method.",90,44,292,47,"Description","Text").TextWrapped=true
            primary,first=action(p,"Retry","Retry",0,237,400,function() start(method~=false,true) end,true,50)
            local ignored
            ignored,alternate=action(p,"Browser","Continue in browser",0,299,400,function() start(true) end)
            ignored,second=action(p,"DeviceCode","Use device code",0,355,400,function() start(false) end)
            link(p,"Cancel","Cancel",100,431,200,back)
            return
        end
        heading(p,"Welcome back","Sign in to your KK Account.")
        -- Never mount an editable credential field in the game client.
        local function protectedField(name,y)
            local box=w:box(p,0,y,400,40,11,"White",.91)
            w:rim(box,.56)
            w:label(box,name,16,0,336,40,"Body","Muted")
            if name=="Password" then
                outline(box,363,12,19,15,8,0)
                outline(box,370,17,5,5,3,0)
                stroke(box,362,29,382,10,"Muted")
            end
            local b=w:button(box,0,0,400,40,function() start(true) end,11)
            b.Name=name.."OnWebsite"
        end
        protectedField("Username",95)
        protectedField("Password",145)
        local rail=w:box(p,355,201,45,22,11,"White",.85)
        local dot=w:box(rail,3,3,16,16,8,"Accent")
        w:label(p,"Remember this device",0,194,336,30,"Body","White")
        status=w:label(p,device.canRemember and "Sign in securely on the website." or "Session only · Password entered on website.",0,221,400,22,"Caption","Muted")
        local function update()
            w:animate(dot,{Position=offset(remember and 26 or 3,3),BackgroundTransparency=remember and 0 or .38},"Fast")
        end
        toggle=w:button(p,0,194,400,48,function()
            if busy or not device.canRemember then return end
            remember=not remember
            update()
        end)
        if not device.canRemember then remember=false toggle.Interactable=false end
        update()
        primary,first=action(p,"SignIn","Sign in",0,257,400,function() start(true) end,true,44)
        local alt
        alt,alternate=action(p,"Browser","Continue in browser",0,312,400,function() start(true) end,false,39)
        local code
        code,second=action(p,"DeviceCode","Use device code",0,361,400,function() start(false) end,false,39)
        if not host.request then
            for _,b in {first,alternate,second} do b.Interactable=false end
            for _,label in {primary,alt,code} do label.TextTransparency=.5 end
            message("Connection unavailable")
        end
        links(410)
        link(p,"Cancel","Cancel",100,451,200,back)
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
            if w:duration("Entrance")>0 then task.wait(w:duration("Entrance")) end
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

    local api = {UI=KartaUI}
    if host.preview then api.previewData = account end
    function api.reveal(window)
        if w.dead then return end
        window.root.Parent.Visible=false
        if host.preview and host.stage then host.stage("Welcome") end
        w:animate(readyBar,{Size=offset(400,10)},"Expressive")
        while not proceed and not w.dead and os.clock()<greetingEnds do task.wait() end
        if not w.dead then
            w:animate(content,{GroupTransparency=1},"Exit")
            if w:duration("Exit")>0 then task.wait(w:duration("Exit")) end
        end
        if window.dead then w:Destroy() return end
        local duration=window:duration("Entrance")
        local frame=window.root
        if duration>0 and not host.reducedMotion then
            -- Fade only the workspace controls. Keep the glass, contours and scale fixed.
            local controls=frame:GetChildren()
            local group=window:box(frame,0,0,window.W,window.H,nil,nil,nil,"CanvasGroup")
            group.Size=UDim2.fromScale(1,1)
            group.GroupTransparency=1
            for _,node in controls do
                if node:IsA("GuiObject") and node.ZIndex>0 then node.Parent=group end
            end
            window:animate(group,{GroupTransparency=0},"Entrance")
            task.delay(duration,function()
                if window.dead or not group.Parent then return end
                for _,node in group:GetChildren() do node.Parent=frame end
                group:Destroy()
            end)
        end
        frame.Parent.Position=shell.Position
        w.drag=nil
        grip.Active=false
        frame.Parent.Visible=true
        if not w.dead then
            w:animate(shell,{GroupTransparency=1},"Entrance")
            task.delay(w:duration("Entrance"),function() if not w.dead then w:Destroy() end end)
        end
    end
    function api.attach(ui)
        local tab = ui.AddTab("KK Account")
        local f = tab.AddFolder("Connection")
        local busy, disconnected = false, false
        local function date(seconds)
            return seconds and os.date("!%Y-%m-%d %H:%M UTC", seconds) or "—"
        end
        f.Inline(function(parent, y, width)
            local view = ui.window
            local row = view:glass(parent, 0, y, width, 87, 18, "Glass", "Panel", .04, false)
            local avatar = view:box(row, 14, 14, 58, 58, 29, "Active")
            if type(account.avatar) == "string" and account.avatar:match("^rbxassetid://%d+$") then
                local image = view:box(avatar, 0, 0, 58, 58, 29, nil, nil, "ImageLabel")
                image.Image = account.avatar
            else
                view:label(avatar, account.username:sub(1,(utf8.offset(account.username,2) or #account.username+1)-1):upper(), 0, 0, 58, 58, "NumericValue", "Accent", "Center")
            end
            view:label(row, account.display and account.display ~= "" and account.display or account.username, 88, 12, width-102, 32, "SectionTitle")
            view:label(row, "@" .. account.username .. "   ·   KK " .. tostring(account.kkid), 88, 44, width-102, 26, "Caption")
            row.Size=UDim2.fromOffset(width,128)
            local role=account.role or "—"
            local marks=table.concat(account.badges or {},"  /  ")
            view:label(row,role,16,84,96,28,"NavigationLabel","Text")
            if marks~="" and width>156 then
                local badge=view:box(row,116,85,math.min(width-132,26+8*#marks),26,10,"Active")
                view:label(badge,marks,6,0,math.min(width-132,26+8*#marks)-12,26,"NavigationLabel","White","Center")
            end
            return 140
        end)
        local labels = {}
        for _, name in {"Account", "License", "Profiles", "Device", "Expires", "Last contact"} do
            labels[name] = f.AddLabel("")
        end
        local function refresh()
            local lic = account.license
            labels.Account.Text = "Account   ·   " .. account.state
            labels.License.Text = "License   ·   " .. lic.status .. "   /   " .. (lic.ends and date(lic.ends) or "Lifetime")
            labels.Profiles.Text = string.format("Profiles   ·   %s/%s   /   %s", account.used, lic.slots, account.profile)
            labels.Device.Text = "Connected   ·   " .. tostring(account.device)
            labels.Expires.Text = "Device expires   ·   " .. date(account.expires)
            labels["Last contact"].Text = "Last contact   ·   " .. date(account.seen)
        end
        refresh()
        local function run(logout)
            if busy or disconnected then return end
            busy = true
            labels.Device.Text = logout and "Disconnecting…" or "Checking permission…"
            local done = false
            local function finish(result, reason, denied, cleared)
                if done then return end
                done, busy = true, false
                if logout or denied then
                    disconnected = true
                    if cleared==nil then cleared=device.forget() end
                    labels.Device.Text = not cleared and "Clear device storage manually"
                        or logout and not result and "Revocation unconfirmed · check the website"
                        or "Disconnected · restart to sign in"
                elseif result then
                    account = result
                    refresh()
                    f.Refresh()
                else
                    labels.Device.Text = reason or "Offline · retry"
                end
            end
            task.delay(12, function() finish(nil, "Network timeout · retry") end)
            task.spawn(function() finish((logout and device.logout or device.check)()) end)
        end
        f.AddButton("Refresh connection", function() run(false) end)
        for _, item in {{"Manage account", "account"}, {"Telegram", "telegram"}} do
            f.AddButton(item[1], function()
                local view = ui.window
                local width = math.min(view.W-18, 412)
                local panel = view:Overlay(width, 152)
                view:label(panel, item[1] .. " · " .. device.visit(item[2]), 18, 8, width-36, 36, "SectionTitle")
                linkField(view, panel, 14, 49, width-28, device.link(item[2]))
                view:Action(panel, "Done", width-107, 99, 90, function() view:Close() end, true)
            end)
        end
        f.AddButton("Sign out of this device", function()
            ui.window:Modal({Title="Disconnect device?", Message="Sign in again on next launch. Other devices stay connected.",
                Confirm="Disconnect", Callback=function(ok) if ok then run(true) end end})
        end)
    end
    return api
end

