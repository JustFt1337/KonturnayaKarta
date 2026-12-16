-- Built inside KartaUI. The splash uses the same Core and theme as CreateApp
-- without mounting a second workspace, settings registry or service tree.
function KartaUI.Account(host)
    local player = game:GetService("Players").LocalPlayer
    local parent = player and player:WaitForChild("PlayerGui", 10)
    if not parent then return nil end
    local ru = string.lower(host.lang or player.LocaleId or "en"):sub(1,2)=="ru"
    local function tr(a,b) return ru and a or b end
    local device = Device(host, game:GetService("HttpService"),tr)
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
    local backdrop = w:box(screen, 0, 0, 0, 0, nil, "Panel", 1)
    backdrop.Size = UDim2.fromScale(1,1)
    w:animate(backdrop, {BackgroundTransparency=.06}, "Entrance")
    local canvas = w:box(screen, 0, 0, 420, 208, nil, nil, nil, "CanvasGroup")
    canvas.AnchorPoint = Vector2.new(.5, .5)
    canvas.Position = UDim2.fromScale(.5, .5)
    canvas.GroupTransparency = 1
    local scale = Core.make("UIScale", canvas, {})
    local function fit()
        local size = screen.AbsoluteSize
        scale.Scale = math.max(.1, math.min(1, (size.X-24)/420, (size.Y-24)/500))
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
    local track = w:box(card, 106, 88, 208, 3, 2, "Surface")
    local light = w:box(track, 0, 0, 5, 3, 2, "Accent")
    local function progress(n)
        w:animate(light, {Size=offset(n*2, 3)}, "Expressive")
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
        return not w.dead and not cancelled and serial == n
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
        if not reply or not reply[1] then return nil, tr("Сервер не ответил вовремя","Connection timed out") end
        return table.unpack(reply, 2, reply.n)
    end
    local login
    local function verify(n, token, saved)
        progress(81)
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
        progress(104)
        local p = page(300)
        local avatar = w:box(p, 182, 108, 56, 56, 28, "Active")
        if type(data.avatar) == "string" and data.avatar:match("^rbxassetid://%d+$") then
            local image = w:box(avatar,0,0,56,56,28,nil,nil,"ImageLabel")
            image.Image = data.avatar
        else
            w:label(avatar, string.upper(string.sub(data.username,1,utf8.offset(data.username,2) and utf8.offset(data.username,2)-1 or -1)),0,0,56,56,"NumericValue","Accent","Center")
        end
        local term = data.license.ends and os.date("!%Y-%m-%d", data.license.ends) or "Lifetime"
        center(p, term.."    /    "..data.profile, 211, 26, "Body", "Accent")
        center(p, tr("С возвращением, ","Welcome back, ") .. (data.display and data.display ~= "" and data.display or data.username), 170, 36, "SectionTitle")
        local state = center(p, (stored and (saved or remember)) and tr("Подключено  ·  Загружаем настройки","Connected  ·  Loading settings") or tr("Подключено  ·  Без сохранения","Connected  ·  Memory only"), 243, 32, "Description")
        task.delay(30, function()
            if w.dead then return end
            state.Text = tr("Загрузка затянулась  ·  Скрыть","Startup delayed  ·  Dismiss")
            w:button(p, 40, 240, 340, 42, function() w:Destroy() end)
        end)
        task.delay(90, function() if not w.dead then w:Destroy() end end)
        greetingEnds = os.clock()+w:duration("Entrance")
        account = data
    end
    function login(reason, retry)
        serial += 1
        local n = serial
        local p = page(500)
        progress(42)
        center(p, tr("Вход в KK Account","Sign in to KK Account"), 107, 30, "SectionTitle")
        local status = center(p, reason, 141, 26, "Caption", retry and "Secondary" or "Muted")
        if not host.request then status.Text=tr("Тестовый сервер не настроен","Test backend not configured") end
        local code = center(p, host.preview and tr("ДЕМО  ·  БЕЗ СЕТИ","OFFLINE PREVIEW") or tr("Официальный сайт","Official website"), 169, 34, "NavigationLabel", "Accent")
        local field = linkField(w, p, 26, 211, 368, device.link("pair"))
        local route, comparison = "pair", nil
        local function message(text)
            if not current(n) then return end
            status.Text = text
            status.TextTransparency = .6
            w:animate(status,{TextTransparency=0},"Fast")
        end
        local function visit(path, userCode, copyOnly)
            route, comparison = path, userCode
            field.Text = device.link(path,userCode)
            task.spawn(function() message(device.visit(path,userCode,copyOnly)) end)
        end
        local busy = false
        local toggle, rememberButton
        local function memory()
            if not device.canRemember then
                return tr("Нет защищённого хранилища · без сохранения","No secure storage · this session only")
            end
            return (remember and "●  " or "○  ") .. tr("Запомнить устройство","Remember this device")
        end
        toggle, rememberButton = action(p, memory(), 26, 258, 368, function()
            if busy then return end
            remember = not remember
            toggle.Text = memory()
            w:animate(toggle,{TextTransparency=remember and 0 or .23},"Fast")
        end)
        toggle.TextSize = 15
        if not device.canRemember then
            remember = false
            toggle.TextTransparency = .25
            rememberButton.Interactable = false
        end
        local label, button, alternate, second, pending
        local function abandon()
            if pending then task.spawn(device.cancel,pending) end
            if busy or retry then login(tr("Выберите способ входа","Choose how to sign in")) else cancel() end
        end
        local browserCode
        local function start(browser)
            if busy or not current(n) then return end
            busy = true
            button.Interactable, second.Interactable, rememberButton.Interactable = false, false, false
            label.Text = tr("Подключаемся…","Connecting…")
            w:animate(label,{TextTransparency=.38})
            if retry and browser then return verify(n, retry, true) end
            local challenge, errorText = invoke(n, device.begin)
            if not current(n) then
                if challenge then task.spawn(device.cancel,challenge.device_code) end
                return
            end
            if not challenge then return login(errorText) end
            pending = challenge.device_code
            progress(64)
            local pin = challenge.user_code
            code.Text = pin:sub(1,5).."   "..pin:sub(6)
            code.TextSize = 25
            label.Text = tr("Ожидаем подтверждения…","Waiting for approval…")
            alternate.Text = host.preview and tr("Демо · подтвердить","Preview · approve") or tr("Открыть сайт","Open website")
            second.Interactable = true
            message(tr("Сверьте код на сайте","Match the code on the website"))
            browserCode=browser and pin or nil
            route,comparison="pair",browserCode
            field.Text=device.link(route,comparison)
            if browser and not host.preview then visit("pair",pin) end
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
                    label.Text=tr("Проверяем права…","Checking access…")
                    return verify(n, token, false)
                end
            until os.clock() >= deadline
            login(tr("Код устарел. Повторите вход","Code expired · try again"))
        end
        label, button = action(p, retry and tr("Повторить подключение","Retry connection") or tr("Войти через сайт","Sign in"), 26, 309, 368, function() start(true) end, true)
        alternate, second = action(p, tr("Код устройства","Device Code"), 26, 360, 240, function()
            if pending then
                if host.preview then host.approve() else visit("pair",browserCode) end
            else start(false) end
        end)
        if not host.request then
            button.Interactable, second.Interactable = false, false
            label.TextTransparency, alternate.TextTransparency = .4, .4
        end
        action(p, tr("Копировать","Copy link"), 275, 360, 119, function() visit(route,comparison,true) end).TextSize=15
        for i, item in {{tr("Регистрация","Create account"),"register"}, {tr("Забыли пароль?","Forgot password?"),"recover"}, {"Telegram","telegram"}} do
            local x = 16+(i-1)*132
            w:label(p, item[1], x, 413, 132, 32, "Caption", "Accent", "Center")
            w:button(p, x, 413, 132, 32, function() visit(item[2]) end)
        end
        center(p, tr("Отмена","Cancel"), 452, 30, "Caption")
        w:button(p, 140, 452, 140, 30, abandon)
    end
    local splash = page(208)
    local step = center(splash, tr("Проверяем устройство","Checking this device"), 110, 30, "Description")
    center(splash, tr("Отмена","Cancel"), 150, 32, "Caption")
    w:button(splash, 140, 150, 140, 32, cancel)
    task.defer(function()
        local token,storageError = invoke(0, device.saved)
        if storageError then device.canRemember=false remember=false end
        if not current(0) then return end
        if token then
            step.Text = tr("Проверяем лицензию и профиль","Checking license and profile")
            verify(0, token, true) else login(storageError or tr("Пароль вводится только на сайте","Enter your password only on the website")) end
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
        window:Minimize(true, true)
        window.root.Parent.Visible = false
        -- If the main window mounted during the entrance tween, finish it first.
        -- Slow initialization has no additional delay.
        local remaining = greetingEnds-os.clock()
        if remaining > 0 then task.wait(remaining) end
        if w.dead then
            if not window.dead then window.root.Parent.Visible=true window:Minimize(false) end
            return
        end
        w:animate(backdrop, {BackgroundTransparency=1}, "Exit")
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
        local f = tab.AddFolder(tr("Подключение","Connection"))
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
        for _, name in {"Account", "Role", "Badges", "License", "Profiles", "Device", "Expires", "Last contact"} do
            labels[name] = f.AddLabel("")
        end
        local function refresh()
            local lic = account.license
            labels.Account.Text = tr("Аккаунт   ·   ","Account   ·   ") .. tr("активен",account.state)
            labels.Role.Text = tr("Роль   ·   ","Role   ·   ") .. (account.role or "—")
            labels.Badges.Text = tr("Значки   ·   ","Badges   ·   ") .. (#(account.badges or {}) > 0 and table.concat(account.badges, "   /   ") or "—")
            labels.License.Text = tr("Лицензия   ·   ","License   ·   ") .. tr("активна",lic.status) .. "   /   " .. (lic.ends and date(lic.ends) or tr("Бессрочно","Lifetime"))
            labels.Profiles.Text = string.format(tr("Профили   ·   %s/%s   /   %s","Profiles   ·   %s/%s   /   %s"), account.used, lic.slots, account.profile)
            labels.Device.Text = tr("Подключено   ·   ","Connected   ·   ") .. tostring(account.device)
            labels.Expires.Text = tr("Сессия до   ·   ","Device expires   ·   ") .. date(account.expires)
            labels["Last contact"].Text = tr("Последняя связь   ·   ","Last contact   ·   ") .. date(account.seen)
        end
        refresh()
        local function run(logout)
            if busy or disconnected then return end
            busy = true
            labels.Device.Text = logout and tr("Отключаемся…","Disconnecting…") or tr("Проверяем права…","Checking permission…")
            local done = false
            local function finish(result, reason, denied, cleared)
                if done then return end
                done, busy = true, false
                if logout or denied then
                    disconnected = true
                    if cleared==nil then cleared=device.forget() end
                    labels.Device.Text = not cleared and tr("Очистите хранилище вручную","Clear device storage manually")
                        or logout and not result and tr("Отзыв не подтверждён · проверьте на сайте","Revocation unconfirmed · check the website")
                        or tr("Отключено · для входа перезапустите клиент","Disconnected · restart to sign in")
                elseif result then
                    account = result
                    refresh()
                    f.Refresh()
                else
                    labels.Device.Text = reason or tr("Нет сети · повторить","Offline · retry")
                end
            end
            task.delay(12, function() finish(nil, tr("Истекло время ожидания","Network timeout · retry")) end)
            task.spawn(function() finish((logout and device.logout or device.check)()) end)
        end
        f.AddButton(tr("Проверить подключение","Refresh connection"), function() run(false) end)
        for _, item in {{tr("Управление аккаунтом","Manage account"), "account"}, {"Telegram", "telegram"}} do
            f.AddButton(item[1], function()
                local view = ui.window
                local width = math.min(view.W-18, 412)
                local panel = view:Overlay(width, 152)
                view:label(panel, item[1] .. " · " .. device.visit(item[2]), 18, 8, width-36, 36, "SectionTitle")
                linkField(view, panel, 14, 49, width-28, device.link(item[2]))
                view:Action(panel, tr("Готово","Done"), width-107, 99, 90, function() view:Close() end, true)
            end)
        end
        f.AddButton(tr("Выйти на этом устройстве","Sign out of this device"), function()
            ui.window:Modal({Title=tr("Отключить устройство?","Disconnect device?"), Message=tr("При следующем запуске потребуется вход. Остальные устройства останутся подключёнными.","Sign in again on next launch. Other devices stay connected."),
                Confirm=tr("Отключить","Disconnect"), Callback=function(ok) if ok then run(true) end end})
        end)
    end
    return api
end
