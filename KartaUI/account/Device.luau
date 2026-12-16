-- Only the device endpoints are reachable through this adapter. No response
-- bodies or host exceptions propagate to the release logger.
return function(host, http)
    local self = {}
    local bearer
    local site = "https://kk.michaelswarm.site"
    local routes = {pair="/pair", register="/register", recover="/recover",
        account="/account", telegram="https://t.me/KKarta_app"}
    function self.link(route)
        local url = assert(routes[route])
        return route == "telegram" and url or site .. url
    end
    function self.visit(route)
        local url = self.link(route)
        if host.open then
            local ok, opened = pcall(host.open, url)
            if ok and opened ~= false then return "Opened" end
        end
        if host.copy then
            local ok, copied = pcall(host.copy, url)
            if ok and copied ~= false then return "Copied" end
        end
        return "Select link"
    end
    local function post(path, data, token)
        if not host.request then return nil, "HTTPS unavailable in this host" end
        local headers = {["Content-Type"]="application/json"}
        if token then headers.Authorization = "Bearer " .. token end
        local ok, response = pcall(host.request, {
            Url=site .. "/kk/v1/" .. path, Method="POST", Headers=headers,
            Body=data and http:JSONEncode(data) or "{}", Redirect=false,
        })
        if not ok or type(response) ~= "table" then return nil, "Offline · try again" end
        local status = tonumber(response.StatusCode) or 0
        if status == 429 then return nil, "Too many attempts · try later" end
        if status >= 400 and status < 500 then return nil, "Access denied or expired", true end
        if status == 204 then return {} end
        if status < 200 or status > 299 or type(response.Body) ~= "string" or #response.Body > 32768 then
            return nil, "Server unavailable · retry"
        end
        local parsed, result = pcall(http.JSONDecode, http, response.Body)
        if parsed and type(result) == "table" then return result end
        return nil, "Invalid response · retry"
    end
    local vault = host.vault
    self.canRemember = vault and vault.read and vault.save and vault.clear
    local function valid(value)
        return type(value) == "string" and #value >= 24 and #value <= 512 and not value:find("[%c%s]")
    end
    function self.saved()
        if self.canRemember then
            local ok, value = pcall(vault.read)
            if ok and valid(value) then return value end
        end
    end
    function self.begin()
        local result, reason = post("pair")
        if not result then return nil, reason end
        if valid(result.device_code) and type(result.user_code) == "string"
            and #result.user_code <= 20 and result.user_code:match("^[%w%-]+$") then
            return result
        end
        return nil, "Invalid code · retry"
    end
    function self.poll(secret)
        local result, reason = post("pair/poll", {device_code=secret})
        if not result then return nil, reason end
        if result.pending == true then return false end
        if valid(result.token) then return result.token end
        return nil, "Connection refused"
    end
    function self.check(token)
        local data, reason, denied = post("device", nil, token or bearer)
        if not data then return nil, reason, denied end
        if type(data.username) ~= "string" or type(data.license) ~= "table" or not data.kkid then
            return nil, "Invalid account response"
        end
        return data
    end
    function self.accept(token, persist)
        bearer = token
        if persist and self.canRemember then
            local ok, saved = pcall(vault.save, token)
            return ok and saved ~= false
        end
        return true
    end
    function self.forget()
        bearer = nil
        if self.canRemember then
            local ok, cleared = pcall(vault.clear)
            return ok and cleared ~= false
        end
        return true
    end
    function self.logout()
        return post("device/logout", nil, bearer)
    end
    return self
end
