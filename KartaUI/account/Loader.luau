-- Licensed Stage 2 delivery over the device bearer transport.
-- The bearer never leaves the device adapter. No response body, challenge,
-- proof or key is logged or returned to callers other than the delivery.
return function(deps)
    assert(type(deps) == "table", "loader dependencies")
    local crypto = assert(deps.crypto, "loader crypto")
    local loader = assert(deps.loader, "loader transport")
    local request = deps.request
    local site = deps.site or "https://getkarta.store"
    local channel = deps.channel or "release"
    local placeId = assert(deps.placeId, "loader place")
    local robloxUserId = assert(deps.robloxUserId, "loader user")
    local executor = deps.executor or "unknown"
    local clock = deps.clock or os.clock
    local hashes, reportTimes = {}, {}
    local MAX_REPORTS = 5
    local self = {}

    local function releasePath(name)
        return if name == "release" then "/release" else "/release/" .. name
    end

    function self.executor()
        return executor
    end

    function self.channel()
        return channel
    end

    function self.placeId()
        return placeId
    end

    function self.robloxUserId()
        return robloxUserId
    end

    -- Hash the exact GET body. Line endings and UTF-8 bytes are never rewritten.
    function self.stage1Sha256(name)
        name = name or channel
        if hashes[name] then return hashes[name] end
        if type(request) ~= "function" then return nil, "transport" end
        local ok, response = pcall(request, {
            Url = site .. releasePath(name),
            Method = "GET",
            Headers = { Accept = "text/plain" },
            Redirect = false,
            Timeout = 15,
        })
        if not ok or type(response) ~= "table" then return nil, "network" end
        local status = tonumber(response.StatusCode) or 0
        if status < 200 or status > 299 then
            if status == 404 then return nil, "missing" end
            if status == 429 then return nil, "rate" end
            if status == 0 or status >= 500 then return nil, "server" end
            return nil, "invalid"
        end
        if type(response.Body) ~= "string" then return nil, "invalid" end
        local digest = crypto.sha256Hex(response.Body)
        hashes[name] = digest
        return digest
    end

    function self.challenge(name)
        name = name or channel
        local digest, reason = self.stage1Sha256(name)
        if not digest then return nil, reason end
        local result, problem, status = loader("challenge", {
            channel = name,
            placeId = placeId,
            robloxUserId = robloxUserId,
            stage1Sha256 = digest,
            executor = executor,
        })
        if type(result) ~= "table" then return nil, problem or "invalid", status end
        if type(result.cid) ~= "string" or #result.cid < 1 or #result.cid > 128 then
            return nil, "invalid", status
        end
        if type(result.nonce) ~= "string" or #result.nonce < 32 or #result.nonce > 256 then
            return nil, "invalid", status
        end
        return {
            cid = result.cid,
            nonce = result.nonce,
            stage1Sha256 = digest,
            expiresIn = result.expiresIn,
        }
    end

    -- HMAC-SHA256 with the ASCII nonce string as the key, not its hex bytes.
    function self.proof(challenge)
        local message = challenge.stage1Sha256 .. ":" .. tostring(placeId) .. ":" .. tostring(robloxUserId)
        return crypto.hmacSha256(challenge.nonce, message)
    end

    function self.payload(challenge, signals)
        local body = {
            cid = challenge.cid,
            proof = self.proof(challenge),
            placeId = placeId,
            robloxUserId = robloxUserId,
            executor = executor,
        }
        if type(signals) == "table" and #signals > 0 then
            body.signals = signals
        end
        local result, problem, status = loader("payload", body)
        if type(result) ~= "table" then return nil, problem or "invalid", status end
        return result
    end

    -- A payload timeout, network failure or 5xx always discards the challenge.
    -- The next attempt starts with a fresh challenge and a fresh proof.
    function self.deliver(signals, name)
        name = name or channel
        local last = "network"
        for attempt = 1, 3 do
            local challenge, challengeProblem = self.challenge(name)
            if challenge then
                local result, payloadProblem = self.payload(challenge, signals)
                if result then return result end
                if payloadProblem ~= "network" and payloadProblem ~= "server" then
                    return nil, payloadProblem
                end
                last = payloadProblem
            elseif challengeProblem == "network" or challengeProblem == "server" then
                last = challengeProblem
            else
                return nil, challengeProblem
            end
        end
        return nil, last
    end

    -- Background corrections: at most five reports per minute, 1..12 signals.
    function self.report(signals, name)
        name = name or channel
        if type(signals) ~= "table" or #signals < 1 or #signals > 12 then
            return nil, "invalid"
        end
        local now = clock()
        local recent = {}
        for i = 1, #reportTimes do
            if now - reportTimes[i] < 60 then recent[#recent + 1] = reportTimes[i] end
        end
        reportTimes = recent
        if #reportTimes >= MAX_REPORTS then return nil, "rate" end
        reportTimes[#reportTimes + 1] = now
        local result, problem, status = loader("report", {
            channel = name,
            executor = executor,
            signals = signals,
        })
        if type(result) ~= "table" then return nil, problem or "invalid", status end
        return result
    end

    -- Decode and decrypt exactly once. The caller clears the returned plaintext
    -- buffer immediately after compilation with buffer.fill(buffer, 0, 0).
    function self.decrypt(delivery)
        if type(delivery) ~= "table" or delivery.cipher ~= "chacha20"
            or type(delivery.payloadB64) ~= "string"
            or type(delivery.key) ~= "string" or type(delivery.nonce) ~= "string" then
            return nil, "invalid"
        end
        local cipher, key, nonce
        local ok = pcall(function()
            cipher = crypto.base64Decode(delivery.payloadB64)
            key = crypto.hexToBytes(delivery.key)
            nonce = crypto.hexToBytes(delivery.nonce)
        end)
        if not ok or not cipher or not key or not nonce then
            if cipher then buffer.fill(cipher, 0, 0) end
            if key then buffer.fill(key, 0, 0) end
            if nonce then buffer.fill(nonce, 0, 0) end
            return nil, "invalid"
        end
        if buffer.len(key) ~= 32 or buffer.len(nonce) ~= 12 then
            buffer.fill(cipher, 0, 0)
            buffer.fill(key, 0, 0)
            buffer.fill(nonce, 0, 0)
            return nil, "invalid"
        end
        local plain = crypto.chacha20Xor(cipher, key, nonce, 1)
        buffer.fill(cipher, 0, 0)
        buffer.fill(key, 0, 0)
        buffer.fill(nonce, 0, 0)
        return buffer.tostring(plain), plain
    end

    return self
end
