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
    local screen = Core.make("ScreenGui", parent, {
        Name="KartaAccount", ResetOnSpawn=false, DisplayOrder=110,
        ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
    })
    w.gui = screen
    local offset = UDim2.fromOffset
    local canvas = w:box(screen, 0, 0, 420, 208, nil, nil, nil, "CanvasGroup")
    canvas.AnchorPoint = Vector2.new(.5, .5)
    canvas.Position = UDim2.fromScale(.5, .5)
    canvas.GroupTransparency = 1
    local scale = Core.make("UIScale", canvas, {})
    local function fit()
        local size = screen.AbsoluteSize
        scale.Scale = math.max(.1, math.min(1, (size.X-24)/420, (size.Y-24)/482))
    end
    fit()
    w:listen(screen:GetPropertyChangedSignal("AbsoluteSize"), fit)
    local card = w:glass(canvas, 0, 0, 420, 208, 30, "Glass", "Panel", .01, false)
    card.Size = UDim2.fromScale(1, 1)
    local function center(p, text, y, h, style, color)
        return w:label(p, text, 20, y, 380, h, style, color, "Center")
    end
    local brand = center(card, "KARTA", 29, 48, "Brand")
    brand.TextSize = 38
    local track = w:box(card, 158, 88, 104, 3, 2, "Surface")
    local light = w:box(track, 0, 0, 5, 3, 2, "Accent")
    local function progress(n)
        w:animate(light, {Size=offset(n, 3)}, "Expressive")
    end
    progress(24)
    w:animate(canvas, {GroupTransparency=0}, "Entrance")
    local content
    local function page(height)
        if content then
            local old = content
            old.Interactable = false
            w:animate(old, {GroupTransparency=1}, "Exit")
            task.delay(w:duration("Exit"), function() old:Destroy() end)
        end
        w:animate(canvas, {Size=offset(420, height)}, "Expressive")
        content = w:box(card, 0, 8, 420, height, nil, nil, nil, "CanvasGroup")
        content.GroupTransparency = 1
        w:animate(content, {GroupTransparency=0, Position=offset(0,0)}, "Entrance")
        return content
    end
    local function action(p, text, x, y, width, fn, primary)
        local bg = w:box(p, x, y, width, 42, 13, primary and "Active" or "Surface", primary and .02 or .65)
        if primary then w:rim(bg, .72) end
        local caption = w:label(bg, text, 3, 0, width-6, 42, "Body", primary and "Accent" or "Text", "Center")
        local button = w:button(bg, 0, 0, width, 42, fn, 13)
        return caption, button
    end
    local function linkField(window, panel, x, y, width, url)
        local strip = window:box(panel, x, y, width, 38, 11, "Panel", .1)
        local ring = window:rim(strip, .88)
        local field = window:label(strip, url, 6, 0, width-12, 38, "Caption", "Muted", "Center", true)
        field.TextEditable = false
        field.Focused:Connect(function()
            window:animate(ring, {Transparency=.35})
            field.CursorPosition = #field.Text+1
            field.SelectionStart = 1
        end)
        field.FocusLost:Connect(function() window:animate(ring, {Transparency=.88}) end)
        return field
    end

    local account, cancelled, remember
    local serial = 0
    local function cancel()
        serial += 1
        cancelled = true
    end
    local function current(n)
        return not w.dead and not cancelled and serial == n
    end
    -- Every network call has a UI deadline. Late callbacks cannot write a
    -- credential, restart the app or replace a newer login attempt.
    local function invoke(n, fn, ...)
        local args = table.pack(...)
        local reply
        task.spawn(function() reply = table.pack(pcall(fn, table.unpack(args, 1, args.n))) end)
        local untilTime = os.clock()+12
        while current(n) and not reply and os.clock() < untilTime do task.wait() end
        if not reply or not reply[1] then return nil, "Connection timed out" end
        return table.unpack(reply, 2, reply.n)
    end
    local login
    local function verify(n, token, saved)
        progress(81)
        local data, reason, denied = invoke(n, device.check, token)
        if not current(n) then return end
        if not data then
            if denied and saved then invoke(n, device.forget) end
            if not current(n) then return end
            return login(reason, saved and not denied and token or nil)
        end
        if not saved and not remember then invoke(n, device.forget) end
        if not current(n) then return end
        local stored = invoke(n, device.accept, token, remember and not saved)
        if not current(n) then return end
        progress(104)
        local p = page(215)
        center(p, "Welcome back, " .. (data.display and data.display ~= "" and data.display or data.username), 108, 36, "SectionTitle")
        local state = center(p, stored and "Connected  ·  Loading settings" or "Connected  ·  Memory only", 148, 32, "Description")
        task.delay(30, function()
            if w.dead then return end
            state.Text = "Startup delayed  ·  Dismiss"
            w:button(p, 40, 145, 340, 42, function() w:Destroy() end)
        end)
        task.delay(90, function() if not w.dead then w:Destroy() end end)
        account = data
    end
    function login(reason, retry)
        serial += 1
        local n = serial
        local p = page(482)
        progress(42)
        center(p, "Connect your KK Account", 106, 34, "SectionTitle")
        local status = center(p, reason, 141, 27, "Caption")
        local code = center(p, "—", 170, 40, "NumericValue", "Accent")
        local field = linkField(w, p, 26, 217, 368, device.link("pair"))
        local function visit(route)
            field.Text = device.link(route)
            status.Text = device.visit(route) .. "  ·  " .. field.Text:gsub("https://", "")
        end
        local busy = false
        local toggle, rememberButton
        toggle, rememberButton = action(p, "○  Remember this device", 26, 262, 368, function()
            remember = not remember
            toggle.Text = (remember and "●  " or "○  ") .. "Remember this device"
        end)
        if not device.canRemember then
            toggle.Text = "Memory only  ·  No secure storage"
            toggle.TextTransparency = .35
            rememberButton.Interactable = false
        elseif remember then
            toggle.Text = "●  Remember this device"
        end
        local label, button
        local function start()
            if busy or not current(n) then return end
            busy = true
            button.Interactable = false
            label.Text = "Connecting…"
            w:animate(label, {TextTransparency=.38})
            if retry then return verify(n, retry, true) end
            local challenge, errorText = invoke(n, device.begin)
            if not current(n) then return end
            if not challenge then return login(errorText) end
            progress(64)
            code.Text = challenge.user_code
            status.Text = "Compare this code in your browser"
            field.Text = device.link("pair")
            label.Text = "Awaiting confirmation…"
            local deadline = os.clock()+600
            local interval = math.clamp(tonumber(challenge.interval) or 5, 5, 30)
            repeat
                task.wait(interval)
                if not current(n) then return end
                local token, why = invoke(n, device.poll, challenge.device_code)
                if not current(n) then return end
                if token == nil then return login(why) end
                if token then return verify(n, token, false) end
            until os.clock() >= deadline
            login("Code expired · try again")
        end
        label, button = action(p, retry and "Retry connection" or "Sign in  ·  Get code", 26, 312, 368, start, true)
        action(p, "Continue in browser", 26, 362, 213, function() visit("pair") end)
        action(p, "Telegram", 247, 362, 147, function() visit("telegram") end)
        for i, item in {{"Create KK Account","register"}, {"Forgot password?","recover"}} do
            local x = 20+(i-1)*190
            w:label(p, item[1], x, 410, 190, 32, "Caption", "Accent", "Center")
            w:button(p, x, 410, 190, 32, function() visit(item[2]) end)
        end
        center(p, "Cancel", 443, 30, "Caption")
        w:button(p, 140, 443, 140, 30, function()
            if busy or retry then login("Choose a new connection") else cancel() end
        end)
    end
    local splash = page(208)
    center(splash, "Checking this device", 110, 30, "Description")
    center(splash, "Cancel", 150, 32, "Caption")
    w:button(splash, 140, 150, 140, 32, cancel)
    task.defer(function()
        local token = invoke(0, device.saved)
        if not current(0) then return end
        if token then verify(0, token, true) else login("Sign in on the official site to continue") end
    end)
    while not account and not cancelled and screen.Parent do task.wait() end
    if not account then
        cancel()
        w:Destroy()
        return nil
    end

    local api = {UI=KartaUI}
    function api.reveal(window)
        if w.dead then return end
        window:Minimize(true, true)
        window.root.Parent.Visible = false
        w:animate(canvas, {GroupTransparency=1}, "Exit")
        task.delay(w:duration("Exit"), function()
            w:Destroy()
            if not window.dead then
                window.root.Parent.Visible = true
                window:Minimize(false)
            end
        end)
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
                view:label(avatar, account.username:sub(1,1):upper(), 0, 0, 58, 58, "NumericValue", "Accent", "Center")
            end
            view:label(row, account.display and account.display ~= "" and account.display or account.username, 88, 12, width-102, 32, "SectionTitle")
            view:label(row, "@" .. account.username .. "   ·   KK " .. tostring(account.kkid), 88, 44, width-102, 26, "Caption")
            return 98
        end)
        local labels = {}
        for _, name in {"Account", "Badges", "License", "Profiles", "Device", "Expires", "Last contact"} do
            labels[name] = f.AddLabel("")
        end
        local function refresh()
            local lic = account.license
            labels.Account.Text = "Account   ·   " .. tostring(account.state)
            labels.Badges.Text = "Badges   ·   " .. (#(account.badges or {}) > 0 and table.concat(account.badges, "   /   ") or "—")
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
            local function finish(result, reason, denied)
                if done then return end
                done, busy = true, false
                if logout or denied then
                    disconnected = true
                    local cleared = device.forget()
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
