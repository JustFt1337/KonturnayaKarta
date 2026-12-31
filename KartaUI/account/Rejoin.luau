-- Persistent KK device storage. Both random shares live in private local
-- files, so a rejoin after a new Roblox launch can restore the device until
-- the grant expires or the device is revoked on the website. Neither share
-- alone is a credential; only the original HTTPS endpoint validates the pair.
return function(io, origin, scope)
    if origin~="https://getkarta.store" then return end
    if type(scope)~="string" or not scope:match("^%d+_%d+$") then return end
    for _,name in ipairs({"read","write","delete","get","set","random","time","guid"}) do
        if type(io[name])~="function" then return end
    end
    local name="KartaRejoin1_"..scope
    local function file(id)
        return "KK_rejoin_"..scope.."_"..id..".bin"
    end
    local function hex(s)
        return (s:gsub(".",function(c) return string.format("%02x",string.byte(c)) end))
    end
    local function mix(data,pad)
        local out={}
        for i=1,#data do out[i]=string.char(bit32.bxor(data:byte(i),pad:byte(i))) end
        return table.concat(out)
    end
    local function unhex(text)
        assert(#text==94 and text:match("^[0-9a-f]+$"))
        return (text:gsub("..",function(v) return string.char(tonumber(v,16)) end))
    end
    local function random()
        local value=io.random(48)
        assert(type(value)=="string")
        if #value==64 and value:match("^[%w+/]+$") and io.decode then value=io.decode(value) end
        assert(#value==48 and value:sub(1,24)~=value:sub(25))
        return value:sub(1,47)
    end
    local function parse()
        local setting=io.get(name)
        if type(setting)~="string" then return end
        local id,untilTime,share=setting:match("^([0-9a-f]+):(%d+):([0-9a-f]+)$")
        if id and #id==32 and #share==94 then return id,tonumber(untilTime),share end
    end
    local storage={temporary=false}
    function storage.clear(site)
        assert(site==origin)
        local id=parse()
        io.set(name,"")
        if id then pcall(io.delete,file(id)) end
        return not parse()
    end
    function storage.read(site)
        assert(site==origin)
        local id,expiry,first=parse()
        if not id then return end
        local ok,record=pcall(io.read,file(id))
        if ok and type(record)=="string" then
            local bound,untilTime,second=record:match("^([^|]+)|(%d+)|([0-9a-f]+)$")
            if bound==site and tonumber(untilTime)==expiry and second and #second==94 then
                local result=mix(unhex(first),unhex(second))
                if result:match("^kkd_[%w_-]+$") then return site.."|"..result end
            end
        end
        storage.clear(site)
    end
    function storage.save(value,site)
        assert(site==origin and value:sub(1,#site+1)==site.."|")
        local data=value:sub(#site+2)
        assert(#data==47 and data:match("^kkd_[%w_-]+$"))
        local pad=random()
        local id=io.guid()
        assert(#id==32 and id:match("^[0-9a-f]+$"))
        -- No local 12-hour expiry. The server's device grant owns revocation
        -- and expiry; the website can invalidate the device at any time.
        local expiry=0
        local record=site.."|"..expiry.."|"..hex(pad)
        local previous=parse()
        local ok=pcall(function()
            io.write(file(id),record)
            assert(io.read(file(id))==record)
            io.set(name,id..":"..expiry..":"..hex(mix(data,pad)))
            assert(storage.read(site)==value)
        end)
        if not ok then
            pcall(io.delete,file(id))
            if parse()==id then pcall(io.set,name,"") end
            return false
        end
        if previous and previous~=id then pcall(io.delete,file(previous)) end
        return true
    end
    return storage
end
