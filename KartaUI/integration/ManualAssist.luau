local Orchestrator = require("../../KartaCore/FarmingFoundation/RedBoostOrchestrator")

-- This adviser has no execution path. It reads the existing Scorch sampler without
-- starting a report, firing an action, changing farm ownership or enabling a tracker.
local actions = {
    collectPrecise = "Подними Precision до ×10",
    collectMark = "Встань в пересечение 3 марок",
    collectRedBoost = "Собирай Red Boost",
    alignXFlame = "Совмести X-Flame со стартом",
    stayCenter = "Удерживай позицию",
    collectFlame = "Подними Flame Heat",
    collectLineup = "Собери доступные цели",
    convert = "Освободи рюкзак",
    refresh = "Перепроверь баффы и заряды",
    wait = "Ожидание",
    abort = "Пауза",
}

local reasons = {
    ["restore Precision"] = "Precision ниже порога или истёк",
    ["restore local mark coverage"] = "В позиции меньше трёх марок",
    ["build Pre-Scorch charge"] = "Подготовка до 15 зарядов Scorch",
    ["line up X-Flame with Scorch"] = "Scorch готов к синхронизации",
    ["finish Scorch charge during X-Flame"] = "Окно X-Flame открыто",
    ["await Scorch activation"] = "Жду появления звезды",
    ["grow Scorch while preserving marks"] = "Разгон звезды под марками",
    ["high-value targets are visible"] = "На поле видны цели для сбора",
    ["hold harvest position"] = "Порог достигнут, новых целей нет",
    ["prevent a full-bag stall"] = "Рюкзак заполнен на 95% и более",
    ["bag warning threshold reached"] = "Рюкзак заполнен на 80% и более",
    ["recover bag capacity"] = "Освободи рюкзак до 60%",
    ["bag recovered"] = "Место в рюкзаке восстановлено",
    ["Scorch ended"] = "Звезда закончилась",
    ["Precision is unknown"] = "Проверь плитку Precision",
    ["local mark coverage is unknown"] = "Геометрия марок недоступна",
    ["Scorch charge is unknown"] = "Не виден заряд Scorch",
    ["X-Flame state is unknown"] = "Жду данных об окне X-Flame",
    ["missing or ambiguous Scorch units"] = "Не удалось прочитать шкалу Scorch",
    ["target availability is unknown"] = "Нет полных данных по целям",
    ["bag state is unknown"] = "Нет данных о рюкзаке",
    ["server state is unknown"] = "Нет данных о задержке",
    ["low telemetry confidence"] = "Недостаточно данных с поля",
    ["farm ownership is unknown"] = "Статус RBC неизвестен",
    ["planter state is unknown"] = "Статус плантеров неизвестен",
    ["target field has a planter"] = "На этом поле есть плантер",
    ["Convert owns the farm"] = "Идёт конвертация",
    ["RBC owns the farm"] = "Активен Robo Bear Challenge",
    ["ping exceeds profile limit"] = "Пинг выше 250 мс",
    ["server is unstable"] = "Переход между серверами",
}

local function count(set)
    if not set then return nil end
    local n = 0
    for _ in pairs(set) do n += 1 end
    return n
end

local function score(star, raw, parse)
    if not star.active or type(raw) ~= "string" then return end
    local value = raw:gsub("×", "x")
    if value:match("^%s*[xX]%s*%d+%s*$") then
        local n = parse(value)
        if n and n >= 1 and n <= 250 then star.stack = n end
    elseif value:match("[kK]%s*$") or value:match("^%s*%d+[, ]?%d*%s*$") then
        local n = parse(value)
        -- Small bare numbers can be unlabelled stacks. Never infer heat from them.
        if n and n > 250 then star.score = n end
    end
end

local function rbcActive(state)
    if state.rbcTransfer then return true end
    local rbc = state.rbc
    if not rbc then return nil end
    local frame, challenge = rbc.frame, rbc.challenge
    if frame and frame.Parent and frame.Visible then return true end
    if challenge and challenge.Parent and challenge.Visible and challenge.Position.X.Scale < 0.9 then return true end
    if frame and frame.Parent and challenge and challenge.Parent then return false end
    return nil
end

local function hasPlanter(tracked, field)
    if not tracked or not tracked.planters then return nil end
    for _, entry in pairs(tracked.planters) do
        if entry.field == field and entry.percent and entry.percent.Parent then return true end
    end
    return false
end

local function draw(w, parent)
    local function row(y, height, style, color)
        local text = w:label(parent,"",14,y,318,height,style,color)
        text.TextWrapped = false
        return text
    end
    local phase = row(6,22,"Caption","Accent")
    local action = row(28,27,"SectionTitle","Text")
    local reason = row(56,22,"Description","Muted")
    w:box(parent,14,83,318,1,nil,"Muted",0.6)
    local stats = row(88,22,"Caption","Text")
    local charges = row(110,22,"Caption","Text")
    return function(title, nextAction, why, line1, line2)
        phase.Text, action.Text, reason.Text = "RED  /  "..title, nextAction, why
        stats.Text, charges.Text = line1 or "", line2 or ""
    end
end

return function(api, env, state, tracked, player)
    local w = api.window
    local panel, display, connection, signal, listenerActor, listenerField, listenerProfile
    local enabled, destroyed, generation = false, false, 0
    local planner = Orchestrator.new()
    local epoch, elapsed, lastSample = 0, 0, nil
    local character, field, profile, lastActive, absentAt
    local nextPing, ping, nextSignal = 0, nil, 0
    local activeUntil, listeningSince
    local samples, errors, peakMs, lastIssue = 0, 0, 0, nil
    local current = "Выключено"
    local function present(title, nextAction, why, line1, line2)
        current = title.." · "..nextAction.."\n"..why
        if line1 then current ..= "\n"..line1.."\n"..line2 end
        display(title, nextAction, why, line1, line2)
    end
    local function clear()
        epoch += 1
        planner.reset(epoch)
        character, field, profile, lastActive, absentAt = nil, nil, nil, nil, nil
    end
    local function detach()
        generation += 1
        if connection then connection:Disconnect() end
        signal, connection, listeningSince, activeUntil = nil, nil, nil, nil
        listenerActor, listenerField, listenerProfile = nil, nil, nil
    end
    local function pause(message)
        if character then clear() end
        if signal then detach() end
        nextSignal, nextPing = 0, 0
        present("Idle", "Пауза", message)
    end
    local function listen(now)
        if not env.signal or not env.dispatch or now < nextSignal then return end
        nextSignal = now + 1
        local source = env.signal("PlayerAbilityEvent")
        if source == signal then return end
        detach()
        if not source then return end
        local ticket, serial, applied = generation, 0, 0
        connection = source:Connect(function(...)
            if not enabled or ticket ~= generation or w.dead then return end
            serial += 1
            local id = serial
            local actor, observed = player.Character, env.clock()
            local ok = pcall(env.dispatch, function(payload)
                if not enabled or ticket ~= generation or w.dead or player.Character ~= actor or id <= applied then return end
                local x = type(payload) == "table" and payload["X-Flame"]
                if type(x) ~= "table" or (x.Action ~= "Use" and x.Action ~= "Remove") then return end
                applied = id
                if x.Action == "Use" then activeUntil = observed + 12
                elseif x.Action == "Remove" then activeUntil = 0 end
            end, ...)
            if not ok and ticket == generation and id > applied then
                applied, activeUntil, listeningSince = id, nil, env.clock()
            end
        end)
        signal, listeningSince = source, now
        listenerActor, listenerField, listenerProfile = player.Character, field, profile
    end
    local function xActive(now)
        if activeUntil then return now < activeUntil end
        -- A newly attached listener may have missed a Use immediately before it started.
        if listeningSince and now-listeningSince >= 12 then return false end
        return nil
    end
    local function sample()
        local now = env.clock()
        local actor = player.Character
        if character and actor ~= character then clear() end
        local human = actor and actor:FindFirstChildOfClass("Humanoid")
        if not human or human.Health <= 0 then return pause("Жду появления персонажа") end
        if state.disconnect or state.serverHopActive then return pause("Переход между серверами") end
        if lastSample and (now < lastSample or now-lastSample > 1) then
            clear()
            detach()
            nextSignal, nextPing = 0, 0
        end
        lastSample = now
        local f = env.analytics.read(false)
        if not f or f.character ~= actor or not f.field then return pause("Встань на поле") end
        if f.active == nil then return pause("Не видна панель баффов") end
        if character and (profile ~= state.farmEpoch or field ~= f.field) then clear() end
        character, field, profile = actor, f.field, state.farmEpoch
        if signal and (actor ~= listenerActor or field ~= listenerField or profile ~= listenerProfile) then
            detach()
            nextSignal, nextPing = 0, 0
        end
        listen(now)
        if now >= nextPing then
            nextPing = now+1
            local ok, seconds = pcall(function() return player:GetNetworkPing() end)
            ping = if ok and type(seconds) == "number" and seconds >= 0 and seconds < math.huge then seconds*1000 else nil
        end
        -- Suppress a transient loss of the star tile, as in Scorch Analytics.
        if lastActive and not f.active then
            absentAt = absentAt or now
            if now-absentAt < 0.6 then
                present("Scorch", "Ожидание", "Проверяю окончание звезды")
                return
            end
        end
        lastActive, absentAt = f.active, nil
        local counters, geo, objects = f.counters or {}, f.geo or {}, f.objects or {}
        local bag: number? = env.percent()
        local precision = state.precisionSnapshot()
        local remaining = f.precision and precision and precision.remaining
        local star = {
            active=f.active, scorchCharge=counters.scorch, xCharge=counters.x, xflameActive=xActive(now),
        }
        score(star, f.raw, env.analytics.score)
        local marks = if geo.markKnown then geo.marks else nil
        local targets = {
            marks=marks, smileys=count(objects.Smiley), duped=count(objects.Dupe),
            precise=if state.precise or state.preciseColor then count(objects.PreciseTarget) else nil,
        }
        -- Confidence denotes coverage of these five readings, not an estimated win rate.
        local known = 0
        local measured = if star.active then star.stack or star.score else star.scorchCharge
        for _, reading in pairs({f.precision, marks, bag, ping, measured}) do
            if type(reading) == "number" then known += 1 end
        end
        local decision = planner.observe({
            now=now, epoch=epoch, field=field, characterId=tostring(epoch), pingMs=ping,
            bag={percent=bag}, star=star, targets=targets,
            buffs={precision={stack=f.precision, expiresAt=remaining and now+remaining}},
            context={convertRun=state.convertRun ~= nil, rbcActive=rbcActive(state),
                planterOnField=hasPlanter(tracked,field), serverStable=not (state.disconnect or state.serverHopActive),
                telemetryConfidence=known/5},
        })
        local value = function(n) return if n == nil then "?" else tostring(n) end
        local stack = if star.stack then "×"..star.stack elseif star.score then tostring(star.score) else "?"
        local phase = decision.phase
        local first = string.format("Precision %s  ·  Marks %s  ·  Bag %s%%",
            value(f.precision), value(marks), value(bag and math.floor(bag)))
        local second = string.format("Scorch %s  ·  X %s/25  ·  %s ms",
            if star.active then stack else value(counters.scorch).."/30", value(counters.x), value(ping and math.round(ping)))
        present(phase.."  ·  "..field, actions[decision.intent] or "Ожидание",
            reasons[decision.reason] or decision.reason, first, second)
        -- Abort ends this recommendation generation. A fresh observation must pass
        -- every guard again before the adviser resumes, even on the same field.
        if phase == "Abort" then clear() end
        return nil
    end
    local function setEnabled(value)
        if destroyed or value == enabled then return end
        if value and not panel then
            panel = w:CreateOverlay({
                Id="boost.redAssist", Title="Red Manual Assist", Width=346, Height=140,
                Layout={x=0.035,y=0.62,opacity=0.9},
                Preview=function(p)
                    draw(w,p)("ScorchGrowth · Pepper Patch","Удерживай позицию","Пример · Разгон звезды",
                        "Precision 10  ·  Marks 3  ·  Bag 46%", "Scorch ×125  ·  X 21/25  ·  55 ms")
                end,
            })
            display = draw(w,panel.live)
        end
        enabled = value
        api.boost.assistError = nil
        if enabled then
            planner = Orchestrator.new()
            samples, errors, peakMs, lastIssue = 0, 0, 0, nil
        end
        clear()
        detach()
        elapsed, lastSample, nextPing, nextSignal, ping = 0.4, nil, 0, 0, nil
        if enabled then present("Idle", "Ожидание", "Читаю данные поля") end
        if panel and not w.dead then
            panel:SetEditable(enabled)
            panel:SetVisible(enabled)
        end
    end
    local function tick(dt)
        if destroyed or not enabled or w.dead or w.editingHud then return end
        elapsed += dt
        if elapsed < 0.4 then return end
        elapsed = 0
        local started = env.clock()
        local ok, err = pcall(sample)
        if not ok then
            errors += 1
            lastIssue = tostring(err):sub(1,180)
            pcall(pause,"Данные кадра недоступны")
        end
        samples += 1
        peakMs = math.max(peakMs, (env.clock()-started)*1000)
        api.boost.assistError = if ok then nil else tostring(err)
    end
    local function report()
        local rows = {
            {if enabled then "Сейчас" else "Выключено · последний снимок", current},
            {"Наблюдения", string.format("Кадры %d · ошибки %d · пик %.2f мс", samples, errors, peakMs)},
        }
        if enabled then
            local x = xActive(env.clock())
            local status = if not signal then "Источник недоступен" elseif x == nil then "Ожидаю событие или 12 с наблюдения"
                elseif x then "Окно активно" else "Окно закрыто"
            table.insert(rows, {"X-Flame", status})
        end
        if lastIssue then table.insert(rows, {"Последняя ошибка", lastIssue}) end
        local events = planner.snapshot().events
        local lines = {}
        for i = #events, 1, -1 do
            local event = events[i]
            if event.at then
                table.insert(lines, string.format("−%.1f с · %s · %s", math.max(0,env.clock()-event.at),
                    event.phase, reasons[event.reason] or event.reason))
                if #lines == 8 then break end
            end
        end
        if #lines > 0 then table.insert(rows, {"Последние изменения", table.concat(lines,"\n")}) end
        return rows
    end
    local function destroy()
        setEnabled(false)
        destroyed = true
    end
    return {enabled=function() return enabled end, setEnabled=setEnabled, tick=tick, report=report, destroy=destroy}
end
