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
    w:gradient(root,"Background","BackgroundEnd",31)
    w:rim(root,.60)
    local lines=w:box(root,0,0,0,0)
    lines.ZIndex=0
    -- A pair of contour fans leaves the wordmark and all controls clear.
    for side=0,1 do
        for ring=1,12 do
            local points={}
            for i=0,40 do
                local t=i/40
                local x=(.23+.055*ring)*math.cos(t*math.pi/2)
                local y=(.045+.023*ring)*math.sin(t*math.pi/2)*(1+.12*math.sin(9*t+ring*.18))
                table.insert(points,Path2DControlPoint.new(UDim2.fromScale(x,side==0 and y or 1-y)))
            end
            local path=Core.make("Path2D",lines,{Thickness=1,ZIndex=0,Color3=w.colors.Background:Lerp(w.colors.Accent,.34-ring*.014)})
            path:SetControlPoints(points)
        end
    end
    local brand=w:box(root,0,0,310,116,nil,nil,nil,"CanvasGroup")
    local logo=w:label(brand,"KARTA",0,0,310,78,"Brand","White","Center")
    logo.TextSize=72
    w:label(brand,"Konturnaya Karta",0,80,310,28,"Body","Text","Center")
    brand.Visible=false
    local content,split,previous
    local function layout()
        local W,H,k,mobile=windowMetrics(screen.AbsoluteSize,{},w)
        shell.Size=offset(W,H)
        lines.Size=offset(math.floor(W*.46),H)
        lines.Visible=not mobile
        scale.Scale=k
        local x=math.floor(W/2-166)
        local y=math.floor(H/2-184)
        if split then
            brand.Position=offset(mobile and math.floor(W/2-155) or math.floor(W*.245-155),mobile and y-72 or math.floor(H/2-58))
            if mobile then y+=64 else x=math.floor(W*.733-166) end
        end
        if content then w:animate(content,{Position=offset(x,y)},0) end
        return x,y
    end
    layout()
    w:listen(screen:GetPropertyChangedSignal("AbsoluteSize"),layout)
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
        if side and not brand.Visible then
            brand.GroupTransparency=1
            brand.Visible=true

        elseif not side and brand.Visible then
            w:animate(brand,{GroupTransparency=1},"Exit")
            task.delay(w:duration("Exit"),function() if not split and not w.dead then brand.Visible=false end end)
        end
        content=w:box(root,0,0,332,368,nil,nil,nil,"CanvasGroup")
        content.Name=name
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
        return w:label(p,s,0,y,332,h,role,color,"Center")
    end
    local function action(p,id,s,x,y,width,fn,primary)
        local box=w:box(p,x,y,width,46,13,primary and "Accent" or "Panel",primary and 0 or .14)
        w:rim(box,primary and .55 or .78)
        local caption=w:label(box,s,4,0,width-8,46,primary and "SectionTitle" or "Body",primary and "Panel" or "White","Center")
        local btn=w:button(box,0,0,width,46,fn,13)
        btn.Name=id
        return caption,btn
    end
    local function link(p,id,s,x,y,width,fn)
        w:label(p,s,x,y,width,34,"Caption","Accent","Center")
        local b=w:button(p,x,y,width,34,fn,9)
        b.Name=id
        return b
    end
    local splash=page("Splash")
    local title=center(splash,"KARTA",78,88,"Brand","White")
    title.TextSize=72
    center(splash,"Konturnaya Karta",169,28,"Body","Text")
    local track=w:box(splash,36,223,260,4,2,"Panel")
    local light=w:box(track,0,0,0,4,2,"Accent")
    local function progress(n)
        if splash==content then w:animate(light,{Size=offset(n,4)},"Fast") end
    end
    local step=center(splash,"Checking this device",246,30,"Description","Text")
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
    local login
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
        local p=page("Welcome")
        local avatar = w:box(p, 138, 64, 56, 56, 28, "Active")
        if type(data.avatar) == "string" and data.avatar:match("^rbxassetid://%d+$") then
            local image = w:box(avatar,0,0,56,56,28,nil,nil,"ImageLabel")
            image.Image = data.avatar
        else
            w:label(avatar, string.upper(string.sub(data.username,1,utf8.offset(data.username,2) and utf8.offset(data.username,2)-1 or -1)),0,0,56,56,"NumericValue","Accent","Center")
        end
        local term = data.license.ends and os.date("!%Y-%m-%d", data.license.ends) or "Lifetime"
        local display=data.username
        center(p,"Welcome back,",130,32,"SectionTitle","Text")
        center(p,display,163,44,"Brand","White")
        local badges=table.concat(data.badges or {},"   ·   ")
        center(p,(data.role or "Member")..(badges~="" and "   /   "..badges or ""),214,26,"Body","Accent")
        center(p,"Active license   ·   "..term,249,28,"Description","Text")
        center(p,"Profile   /   "..data.profile,280,26,"Caption","Text")
        if not stored then center(p,"This session only",310,26,"Caption") end
        greetingEnds=os.clock()+w:duration("Exit")+w:duration("Entrance")
        account=data
    end
    function login(reason,retry)
        serial+=1
        local n=serial
        local p=page("Authentication",true)
        local busy,pending=false,nil
        local function back()
            if not current(n) then return end
            if pending then task.spawn(device.cancel,pending) end
            if busy or retry then login() else cancel() end
        end
        w:label(p,"Welcome back",0,2,332,48,"PageTitle","White")
        local status=w:label(p,reason or "Connect your KK Account to continue.",0,48,332,32,"Description",reason and "Secondary" or "Text")
        local function message(s)
            if current(n) then status.Text=s end
        end
        local primary,first,second,toggle
        local function start(browser)
            if busy or not current(n) then return end
            busy=true
            first.Interactable,second.Interactable,toggle.Interactable=false,false,false
            primary.Text="Connecting…"
            if retry and browser then return verify(n,retry,true) end
            local challenge,err=invoke(n,device.begin)
            if not current(n) then
                if challenge then task.spawn(device.cancel,challenge.device_code) end
                return
            end
            if not challenge then return login(err) end
            pending=challenge.device_code
            local pin=challenge.user_code
            local browserCode=browser and pin or nil
            p=page("Confirmation",true)
            center(p,"Confirm sign-in",0,46,"PageTitle","White").TextSize=29
            center(p,browser and "Match this code on the website." or "Enter this code on the website.",47,32,"Description","Text")
            local code=w:box(p,0,88,332,58,14,"Panel",.14)
            w:rim(code,.8)
            w:label(code,pin:sub(1,5).."   "..pin:sub(6),0,0,332,58,"Brand","Accent","Center").TextSize=27
            local field
            status=center(p,"•   Waiting for approval",260,32,"Caption","Text")
            local function visit(copy)
                task.spawn(function()
                    local result,manual=device.visit("pair",browserCode,copy)
                    if not current(n) or not pending then return end
                    if manual then
                        if not field then field=linkField(w,p,0,257,332,device.link("pair",browserCode)) end
                        status.Visible=false
                        field:CaptureFocus()
                    else message(result) end
                end)
            end
            local label
            label,second=action(p,"Open","Open website",0,160,332,function() visit(false) end,true)
            action(p,"Copy","Copy link",0,214,332,function() visit(true) end)
            if host.preview then
                link(p,"Approve","Approve demo",134,307,198,host.approve)
            end
            link(p,"Back","Back",0,307,host.preview and 118 or 332,back)
            if browser and not host.preview then visit(false) end
            local deadline = os.clock()+math.clamp(tonumber(challenge.expires_in) or 600,1,600)
            local interval = math.clamp(tonumber(challenge.interval) or 5, 5, 30)
            repeat
                task.wait(host.preview and .25 or interval)
                if not current(n) then return end
                local token, why = invoke(n, device.poll, pending)
                if not current(n) then
                    if token then task.spawn(device.revoke,token) end
                    return
                end
                if token == nil then
                    task.spawn(device.cancel,pending)
                    return login(why)
                end
                if token then
                    pending=nil
                    second.Interactable=false
                    label.Text="Checking access…"
                    return verify(n, token, false)
                end
            until os.clock() >= deadline
            login("Code expired · try again")
        end
        primary,first=action(p,"SignIn",retry and "Retry" or "Sign in",0,94,332,function() start(true) end,true)
        local alt
        alt,second=action(p,"DeviceCode","Use device code",0,151,332,function() start(false) end)
        if not host.request then
            first.Interactable,second.Interactable=false,false
            primary.TextTransparency,alt.TextTransparency=.5,.5
            message("Connection unavailable")
        end
        local rail=w:box(p,286,221,42,22,11,"Surface")
        local dot=w:box(rail,3,3,16,16,8,"Accent")
        local caption=w:label(p,"Remember this device",0,211,278,40,"Body")
        local function update()
            w:animate(dot,{Position=offset(remember and 23 or 3,3),BackgroundTransparency=remember and 0 or .55},"Fast")
        end
        toggle=w:button(p,0,210,332,42,function()
            if busy or not device.canRemember then return end
            remember=not remember
            update()
        end)
        if not device.canRemember then
            remember=false
            toggle.Interactable=false
            caption.TextTransparency=.08
            w:label(p,"Session only · No secure storage",0,247,332,23,"Caption","Text")
        end
        update()
        local function more(route)
            if busy or not current(n) then return end
            local q=page("Link",true)
            center(q,"KK Account · Website",62,42,"SectionTitle")
            status=center(q,"",108,32,"Caption")
            linkField(w,q,0,148,332,device.link(route))
            action(q,"Copy","Copy link",0,197,332,function() message(device.visit(route,nil,true)) end,true)
            link(q,"Return","Back",66,264,200,function() login(reason,retry) end)
            message(device.visit(route))
        end
        link(p,"Register","Create account",0,281,154,function() more("register") end)
        link(p,"Recover","Forgot password?",158,281,174,function() more("recover") end)
        link(p,"Cancel","Cancel",66,329,200,back)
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
        local remaining=greetingEnds-os.clock()
        if remaining>0 then task.wait(remaining) end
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
