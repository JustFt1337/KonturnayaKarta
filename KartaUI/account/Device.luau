-- The browser receives a comparison code only. No account password, cookies or
-- exchange secrets cross this adapter. Host exceptions never reach the logger.
return function(host, http, tr)
    tr = tr or function(_, en) return en end
    local self = {}
    local bearer
    local site = "https://kk.michaelswarm.site"
    local routes = {pair="/pair", register="/register", recover="/recover",
        account="/account", telegram="https://t.me/KKarta_app"}
    local function codeOK(code)
        return type(code) == "string" and #code == 10 and code:match("^[A-Z2-7]+$") ~= nil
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
            if ok and opened ~= false then return tr("Открыто в браузере","Opened in browser") end
        end
        if host.copy then
            local ok, copied = pcall(host.copy, url)
            if ok and copied ~= false then return tr("Ссылка скопирована","Copied") end
        end
        return tr("Выделите ссылку для копирования","Select link to copy")
    end
    local function post(path, data, token)
        if not host.request then return nil, tr("HTTPS недоступен","HTTPS unavailable in this host") end
        local headers = {["Content-Type"]="application/json"}
        if token then headers.Authorization = "Bearer " .. token end
        local ok, response = pcall(host.request, {
            Url=site .. "/kk/v1/" .. path, Method="POST", Headers=headers,
            Body=data and http:JSONEncode(data) or "{}", Redirect=false,
        })
        if not ok or type(response) ~= "table" then return nil, tr("Нет связи. Повторите попытку","Offline · try again") end
        local status = tonumber(response.StatusCode) or 0
        if status == 429 then return nil, tr("Слишком часто. Повторите позже","Too many attempts · try later") end
        if status == 410 then return nil, tr("Код истёк или запрос отменён","Code expired or cancelled") end
        if status == 401 then return nil, tr("Сессия истекла или отозвана","Session expired or revoked"), true end
        if status == 403 then return nil, tr("Проверьте лицензию и профиль","Check your license and profile") end
        if status == 204 then return {} end
        if status < 200 or status > 299 or type(response.Body) ~= "string" or #response.Body > 32768 then
            return nil, tr("Сервис недоступен. Повторите позже","Server unavailable · retry")
        end
        local parsed, result = pcall(http.JSONDecode, http, response.Body)
        if parsed and type(result) == "table" then return result end
        return nil, tr("Ошибка ответа сервера","Invalid response · retry")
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
                return nil, tr("Хранилище недоступно","Secure storage unavailable")
            end
            if type(value)=="string" and value:sub(1,#site+1)==site.."|" then
                local token=value:sub(#site+2)
                if valid(token) then return token end
            end
            -- Legacy A5 vault records were issued only for this exact origin.
            if site=="https://kk.michaelswarm.site" and valid(value) then return value end
        end
    end
    function self.begin()
        local result, reason = post("pair")
        if not result then return nil, reason end
        if type(result.device_code)=="string" and #result.device_code==43 and codeOK(result.user_code) then return result end
        return nil, tr("Неверный код","Invalid code · retry")
    end
    function self.cancel(secret)
        return post("pair/poll", {device_code=secret,cancel=true})
    end
    function self.poll(secret)
        local result, reason = post("pair/poll", {device_code=secret})
        if not result then return nil, reason end
        if result.pending == true then return false end
        if valid(result.token) then return result.token end
        return nil, tr("Запрос отклонён","Connection refused")
    end
    function self.check(token)
        local data, reason, denied = post("device", nil, token or bearer)
        if not data then return nil, reason, denied end
        if type(data.username)~="string" or type(data.license)~="table" or not data.kkid
            or data.state~="active" or data.license.status~="active" or type(data.profile)~="string"
            or type(data.license.features)~="table" then
            return nil, tr("Проверьте доступ в кабинете","Check access in your account")
        end
        return data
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
        local result,reason = self.revoke(token)
        return result,reason,nil,cleared
    end
    return self
end
