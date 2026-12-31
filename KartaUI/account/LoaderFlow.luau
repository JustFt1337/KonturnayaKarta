-- Stage 1 orchestration: anti-tamper, delivery, decrypt, compile, Stage 2.
-- The flow never prints and never returns key material. Level 1 stops Stage 2;
-- levels 2 and 3 are reported only.
return function(deps)
    assert(type(deps) == "table", "loader flow dependencies")
    local crypto = assert(deps.crypto, "loader flow crypto")
    local loaderModule = assert(deps.loaderModule, "loader flow loader")
    local autoTamper = assert(deps.autoTamper, "loader flow anti-tamper")
    local environment = assert(deps.environment, "loader flow environment")
    local scan = assert(deps.scan, "loader flow scan")
    local kk = assert(deps.kk, "loader flow account API")
    local game = assert(deps.game, "loader flow game")
    local compile = assert(deps.compile, "loader flow compile")
    local channel = deps.channel or "release"
    local taskLib = deps.task
    local self = {}
    local licenseNotice = "Proprietary commercial software (Karta / getkarta.store). Protected by license DRM. Unauthorized deobfuscation, reverse engineering, or bypassing license checks is prohibited. Session watermark: "

    local function show(text)
        if type(kk.status) == "function" then pcall(kk.status, text) end
    end

    local function fail(text)
        show(text)
        pcall(function() if _G then _G.loading = false end end)
    end

    local function readEnvironment()
        if type(environment.getgenv) == "function" then
            local ok, current = pcall(environment.getgenv)
            if ok and type(current) == "table" then
                return {
                    loadstring = current.loadstring,
                    islclosure = current.islclosure,
                    debug = current.debug,
                    pcall = current.pcall,
                    rawget = current.rawget,
                    http_request = current.http_request,
                    request = current.request,
                    load = current.load,
                    getgenv = environment.getgenv,
                    identifyexecutor = current.identifyexecutor,
                }
            end
        end
        return environment
    end

    function self.run()
        local players = game:GetService("Players")
        local player = players and players.LocalPlayer
        if not player then
            fail("Session expired · try again")
            return "session_expired"
        end
        local loader = loaderModule({
            crypto = crypto,
            loader = function(operation, data) return kk.loader(operation, data) end,
            request = deps.request,
            channel = channel,
            placeId = game.PlaceId,
            robloxUserId = player.UserId,
            executor = scan.executor,
        })

        if scan.blocked then
            -- Send the blocking signal so the server records the alert and
            -- answers session_expired. Never compile or start Stage 2 here.
            pcall(loader.deliver, scan.signals)
            fail("Session expired · try again")
            return "blocked"
        end

        local delivery, reason = loader.deliver(scan.signals)
        if not delivery then
            if reason == "update_required" then
                fail("Loader updated · please re-run script")
            elseif reason == "session_expired" then
                fail("Session expired · try again")
            else
                fail("Connection problem · try again")
            end
            return reason or "failed"
        end

        local source, plain = loader.decrypt(delivery)
        if not source then
            fail("Connection problem · try again")
            return "decrypt"
        end
        local compiled, chunk = pcall(compile, source)
        buffer.fill(plain, 0, 0)
        source = nil
        if not compiled or type(chunk) ~= "function" then
            fail("Connection problem · try again")
            return "compile"
        end

        local serverData = delivery.serverData
        local funcKey = delivery.funcKey
        local watermarkId = delivery.watermarkId
        delivery.payloadB64, delivery.key, delivery.nonce = nil, nil, nil
        if type(serverData) ~= "table" or type(funcKey) ~= "string"
            or #funcKey ~= 64 or not funcKey:match("^[0-9a-fA-F]+$")
            or type(watermarkId) ~= "string" or #watermarkId < 1 or #watermarkId > 64 then
            fail("Connection problem · try again")
            return "delivery"
        end

        local licenseText = licenseNotice .. watermarkId
        local function licenseValid()
            return type(licenseText) == "string"
                and #licenseText > #licenseNotice
                and licenseText:sub(1, #licenseNotice) == licenseNotice
                and licenseNotice:sub(1, 31) == "Proprietary commercial software"
        end
        if not licenseValid() then
            fail("Connection problem · try again")
            return "license"
        end

        local reported = {}
        for _, signal in ipairs(scan.signals) do reported[signal.code] = true end
        local function tick()
            if type(taskLib) ~= "table" or type(taskLib.delay) ~= "function" then return end
            taskLib.delay(180, function()
                if not licenseValid() then return end
                local ok, latest = pcall(autoTamper.detect, readEnvironment())
                if ok and type(latest) == "table" then
                    local fresh = {}
                    for _, signal in ipairs(latest.signals) do
                        if signal.level == 2 and not reported[signal.code] then
                            fresh[#fresh + 1] = signal
                        end
                    end
                    if #fresh >= 1 and #fresh <= 12 then
                        local called, sent = pcall(loader.report, fresh)
                        if called and type(sent) == "table" then
                            for _, signal in ipairs(fresh) do reported[signal.code] = true end
                        end
                    end
                end
                tick()
            end)
        end
        tick()
        chunk(kk, serverData, funcKey, watermarkId)
        return "started"
    end

    return self
end
