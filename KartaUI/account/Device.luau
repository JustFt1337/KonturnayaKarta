-- Native sign-in uses the fixed KK origin. Never log request bodies or host errors.
return function(host, http, identity)
    local self = {}
    local bearer
    local site = "https://getkarta.store"
    local routes = {pair="/pair", register="/register", recover="/recover",
        account="/account", license="/license", activate="/activate",
        profiles="/profiles", devices="/devices", stats="/stats",
        telegram="https://t.me/KKarta_app"}
    local messages = {
        transport="HTTPS unavailable in this host",
        network="Connection problem · try again",
        server="Server unavailable · retry",
        invalid="Invalid response · retry",
        rate="Too many attempts · try later",
        wait="Too many attempts · try later",
        expired="Code expired or cancelled",
        denied="Access denied · check your account",
        no_license="No active license · activate one on the website",
        license_expired="License expired · activate a new key",
        license_revoked="License revoked · check your account",
        feature="This feature is not in your license",
        limit="No free slots · choose an existing profile",
        profile="Profile inactive · choose one on the website",
        account_suspended="Account suspended · contact support",
        device_revoked="Device revoked · sign in again",
        device_expired="Session expired · sign in again",
        device="Session expired or revoked · sign in again",
        unauthorized="Sign in required",
        invalid_credentials="Check KK login and password",
        select_profile="Use browser to create or choose a profile",
    }
    local function codeOK(code)
        return type(code) == "string" and #code == 10 and code:match("^[A-Z2-7]+$") ~= nil
    end
    local function errorCode(value)
        if type(value) == "string" and #value <= 32
            and value:match("^[a-z0-9_]+$") ~= nil then
            return value
        end
        return nil
    end
    local function explain(code, status)
        if code and messages[code] then return messages[code] end
        if status == 429 then return messages.rate end
        if status == 401 then return messages.device end
        if status == 403 then return messages.denied end
        if status == 410 then return messages.expired end
        return messages.server
    end
    function self.link(route, code)
        local url = assert(routes[route])
        if route=="telegram" and site=="https://review.invalid" then return site.."/telegram" end
        if code then
            assert(route == "pair" and codeOK(code))
            url ..= "#" .. code
        end
        return route == "telegram" and url or site .. url
    end
    function self.visit(route, code, copyOnly)
        local url = self.link(route, code)
        if host.open and not copyOnly then
            local ok, opened = pcall(host.open, url)
            if ok and opened ~= false then return "Opened in browser" end
        end
        if host.copy then
            local ok, copied = pcall(host.copy, url)
            if ok and copied ~= false then return "Copied" end
        end
        return "Select link to copy", true
    end
    local function post(path, data, token, live, wire)
        local preferences = path == "stats/preferences"
        if not host.request then return nil, messages.transport, "transport", false end
        local headers = {["Content-Type"]="application/json"}
        if token then headers.Authorization = "Bearer " .. token end
        local ok, response = pcall(host.request, {
            Url=site .. (live and "/kk/v2/" or preferences and "/kk/" or "/kk/v1/") .. path, Method=preferences and "GET" or "POST", Headers=headers,
            Body=wire or (not preferences and (data and http:JSONEncode(data) or "{}") or nil), Redirect=false,
            Timeout=wire and 12 or nil,
        })
        if not ok or type(response) ~= "table" then
            return nil, messages.network, "network", false
        end
        local status = tonumber(response.StatusCode) or 0
        local body
        if type(response.Body) == "string" and #response.Body > 0
            and #response.Body <= 32768 then
            local parsed, result = pcall(http.JSONDecode, http, response.Body)
            if parsed and type(result) == "table" then body = result end
        end
        if path=="capabilities" and (status==400 or status==422 or status==200) and body
            and (body.error=="not supported" or body.error=="not_supported" or body.error=="unsupported") then
            return nil, messages.server, "not_supported", false, status
        end
        if status == 409 and path=="pair" then return nil,messages.select_profile,"select_profile" end
        if status == 204 then return {},nil,nil,false,status end
        if status == 401 then
            local code = errorCode(body and body.error) or "device"
            return nil, explain(code, status), code, true, status
        end
        if status < 200 or status > 299 then
            local code = (status==403 or status==429 or status==410) and errorCode(body and body.error)
                or (status == 429 and "rate"
                    or status == 410 and "expired"
                    or status == 403 and "denied"
                    or "server")
            if live and status>=400 and status<500 and status~=429 then
                if status==404 then code="lab_off"
                elseif status==412 and body and body.error=="resync" then code="resync"
                elseif status==409 then code="restart"
                elseif status~=403 or not messages[code] then code="rejected" end
            end
            return nil, explain(code, status), code, false, status, errorCode(body and body.error)
        end
        if type(body) == "table" then return body,nil,nil,false,status end
        return nil, messages.invalid, "invalid", false, status
    end
    local vault = host.vault
    self.canRemember = type(vault)=="table" and type(vault.read)=="function"
        and type(vault.save)=="function" and type(vault.clear)=="function"
    self.rememberDefault = self.canRemember
    local function valid(value)
        return type(value)=="string" and #value==47 and value:match("^kkd_[%w_-]+$")~=nil
    end
    function self.saved()
        if self.canRemember then
            local ok, value = pcall(vault.read, site)
            if not ok then
                self.canRemember, self.rememberDefault = false, false
                return nil, "Secure storage unavailable"
            end
            if type(value)=="string" and value:sub(1,#site+1)==site.."|" then
                local token=value:sub(#site+2)
                if valid(token) then return token end
            end
            -- Unbound legacy records belong to the previous origin. Require fresh pairing.
        end
        return nil
    end
    function self.signIn(login,password)
        if site~="https://getkarta.store" then return nil,messages.transport end
        local request={mode="device_login",login=login,password=password,approve=true}
        if identity then
            for _,key in ipairs({"roblox","username","display","kind","name"}) do
                if identity[key]~=nil then request[key]=identity[key] end
            end
        end
        local result,why,code=post("pair",request)
        if not result then return nil,why,code end
        if valid(result.token) then return result.token end
        if result.device_code then self.cancel(result.device_code) end
        return nil,"Use browser · server update required"
    end
    function self.begin()
        -- The Roblox account is only a profile-selection hint. The browser still
        -- confirms the comparison code and chooses or creates the matching profile.
        local result, message, code = post("pair", identity)
        if not result then return nil, message, code end
        if type(result.device_code)=="string" and #result.device_code==43 and codeOK(result.user_code)
            and type(result.expires_in)=="number" and result.expires_in>0 and result.expires_in<=600 then return result end
        return nil, "Invalid code · retry", "invalid"
    end
    function self.cancel(secret)
        return post("pair/poll", {device_code=secret,cancel=true})
    end
    function self.poll(secret)
        local result, message, code = post("pair/poll", {device_code=secret})
        if not result then
            -- A poll just before the five-second server window is still pending.
            if code == "wait" then return false end
            return nil, message, code
        end
        if result.pending == true then return false end
        if valid(result.token) then return result.token end
        return nil, "Connection refused", "invalid"
    end
    function self.check(token)
        local data, message, code, denied = post("device", nil, token or bearer)
        if not data then return nil, message, code, denied end
        if type(data.username)~="string" or type(data.license)~="table" or not data.kkid
            or data.state~="active" or data.license.status~="active" or type(data.profile)~="string"
            or type(data.license.features)~="table" then
            return nil, "Check access in your account", "invalid", false
        end
        if identity and data.roblox~=identity.roblox then
            return nil, "Roblox profile changed", "profile", true
        end
        local function unsigned(x)
            return type(x)=="number" and x>=0 and x%1==0 and x<253402300800
        end
        local function strings(values)
            if type(values)~="table" then return false end
            for i,v in values do
                if not unsigned(i) or i<1 or i>#values or type(v)~="string" then return false end
            end
            return true
        end
        local lic=data.license
        if (data.avatar_label~=nil and type(data.avatar_label)~="string")
            or (data.display~=nil and type(data.display)~="string")
            or data.username=="" or type(data.profile_id)~="string" or data.profile_id==""
            or not unsigned(data.used) or not unsigned(lic.slots) or lic.slots<1 or data.used<1 or data.used>lic.slots
            or not unsigned(data.seen) or not unsigned(data.expires) or data.expires<=data.seen
            or (lic.ends~=nil and (not unsigned(lic.ends) or lic.ends<=data.seen))
            or not strings(lic.features) or (data.badges~=nil and not strings(data.badges)) then
            return nil, "Check access in your account", "invalid", false
        end
        return data
    end
    -- Only named operations may select a URL. Never return the bearer to a caller.
    local features = {Statistics="stats", Diagnostics="diagnostics", Dashboard="dashboard",
        CloudConfigs="cloud_publish", Studio="studio"}
    function self.request(module, operation)
        -- Collections has no dedicated entitlement in W1. Never infer one.
        if module=="Collections" then return nil,"unsupported" end
        local feature=features[module]
        if not feature then return nil,"unsupported" end
        local grant=bearer
        if not grant then return nil,"unauthorized" end
        local data,message,code,denied=self.check(grant)
        if grant~=bearer then return nil,"disconnected" end
        if not data then
            if self.onDenied and (denied or code=="account_suspended" or code=="license_expired"
                or code=="license_revoked" or code=="no_license" or code=="profile") then
                self.onDenied(message)
            end
            return nil,code
        end
        if not table.find(data.license.features,feature) then return nil,"feature" end
        if operation=="access" then return {profile_id=data.profile_id,expires=data.expires} end
        if module=="Statistics" and operation=="preferences" then
            local prefs,_,problem=post("stats/preferences",nil,grant)
            if grant~=bearer then return nil,"disconnected" end
            return prefs,problem
        end
        return nil,"unsupported"
    end
    local liveRoutes={permissions=true,sessions=true,batches=true,["end"]=true,
        ["diagnostic-permissions"]=true,incidents=true}
    function self.telemetry(op,body)
        local grant=bearer
        if not grant or not liveRoutes[op] then return nil,"unauthorized" end
        local result,_,code,denied=post(op,body,grant,true)
        if grant~=bearer then return nil,"disconnected" end
        if denied or code=="account_suspended" or code=="license_expired" or code=="license_revoked"
            or code=="no_license" or code=="profile" then
            if self.onDenied then self.onDenied(messages[code] or messages.device) end
            return nil,"unauthorized"
        end
        return result,code
    end
    -- W2 statistics has a private transport. Diagnostics retains the original
    -- code mapping above. An uncertain retry reuses the already encoded bytes.
    local statistics={permissions=true,capabilities=true,sessions=true,batches=true,["end"]=true}
    function self.encode(data)
        return http:JSONEncode(data)
    end
    function self.statistics(op, wire)
        local grant=bearer
        if not grant or not statistics[op] then return nil,"unauthorized",401 end
        local result,message,code,denied,status,reason=post(op,nil,grant,true,wire)
        if grant~=bearer then return nil,"disconnected",401 end
        if denied or code=="account_suspended" or code=="license_expired" or code=="license_revoked"
            or code=="no_license" or code=="profile" or reason=="device_revoked" then
            if self.onDenied then self.onDenied(message or messages.device) end
            return nil,"unauthorized",status
        end
        return result,reason or code,status or 0
    end
    function self.capabilities()
        local result,code,status=self.statistics("capabilities",self.encode({schema=1}))
        if status==404 or status==405 or status==501 or
            code=="not_supported" then
            return {schemas={1},legacy=true},nil,status
        end
        return result,code,status
    end
    function self.accept(token, persist)
        assert(valid(token))
        bearer = token
        if persist and self.canRemember then
            local ok, saved = pcall(vault.save, site.."|"..token, site)
            return ok and saved ~= false
        end
        return true
    end
    function self.renew()
        if bearer and self.canRemember and vault.temporary then
            local ok,saved=pcall(vault.save,site.."|"..bearer,site)
            return ok and saved~=false
        end
        return true
    end
    function self.release()
        bearer = nil
    end
    function self.forget()
        bearer = nil
        if self.canRemember then
            local ok, cleared = pcall(vault.clear, site)
            return ok and cleared ~= false
        end
        return true
    end
    function self.revoke(token)
        return post("device/logout", nil, token)
    end
    function self.logout()
        local token = bearer
        local cleared = self.forget()
        local result, message, code = self.revoke(token)
        return result, message, code, cleared
    end
    -- Loader traffic uses the same device grant. The bearer never leaves this
    -- adapter, and every operation selects one fixed server route by name.
    local loaderRoutes = {challenge="loader/challenge", payload="loader/payload", report="loader/report"}
    function self.loader(op, data)
        local grant = bearer
        local route = loaderRoutes[op]
        if not grant then return nil, "unauthorized", 401 end
        if not route then return nil, "unsupported", 0 end
        if not host.request then return nil, messages.transport, 0 end
        local headers = {["Content-Type"]="application/json", Authorization="Bearer " .. grant}
        local ok, response = pcall(host.request, {
            Url = site .. "/kk/v1/" .. route, Method = "POST", Headers = headers,
            Body = http:JSONEncode(data or {}), Redirect = false, Timeout = 15,
        })
        if not ok or type(response) ~= "table" then return nil, messages.network, 0 end
        local status = tonumber(response.StatusCode) or 0
        local body
        if type(response.Body) == "string" and #response.Body > 0
            and #response.Body <= 16 * 1024 * 1024 then
            local parsed, result = pcall(http.JSONDecode, http, response.Body)
            if parsed and type(result) == "table" then body = result end
        end
        if grant ~= bearer then return nil, "disconnected", status end
        if status >= 200 and status <= 299 then
            if type(body) == "table" then return body, nil, status end
            return nil, messages.invalid, status
        end
        local reason = type(body) == "table" and body.error or nil
        if status == 409 and reason == "update_required" then return nil, "update_required", status end
        if status == 403 then
            if reason == "session_expired" then return nil, "session_expired", status end
            return nil, "denied", status
        end
        if status == 401 then return nil, "unauthorized", status end
        if status == 404 then return nil, "missing", status end
        if status == 429 then return nil, "rate", status end
        if status == 0 or status >= 500 then return nil, "server", status end
        return nil, "invalid", status
    end
    return self
end
