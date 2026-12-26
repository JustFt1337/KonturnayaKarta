-- Two generations. Only observer state crosses this interface, never the device.
return function(io,scope)
    if not io.read or not io.write or not io.delete or not scope:match("^[%w_-]+$") then return end
    local prefix="KartaTelemetry_v1_"..scope.."_"
    local generation=0
    local function sum(s)
        local a,b=1,0
        for i=1,#s do
            a=(a+s:byte(i))%65521
            b=(b+a)%65521
        end
        return b*65536+a
    end
    local function read(path)
        local raw=io.read(path)
        assert(#raw<=2359296)
        local hash,text=raw:match("^(%d+)\n(.+)$")
        assert(text and tonumber(hash)==sum(text))
        local d=io.decode(text)
        assert(d.version==1 and d.scope==scope and type(d.n)=="number")
        assert(d.time<=io.time()+60 and d.time>io.time()-46*3600)
        return d
    end
    local j={}
    function j.clear()
        for i=0,1 do pcall(io.delete,prefix..i) end
    end
    function j.load()
        generation=0
        local newest
        for i=0,1 do
            local ok,d=pcall(read,prefix..i)
            if ok and d.n>generation then newest,generation=d.state,d.n
            elseif not ok then pcall(io.delete,prefix..i) end
        end
        return newest
    end
    function j.save(state)
        local n=generation+1
        local text=io.encode({version=1,n=n,time=io.time(),scope=scope,state=state})
        assert(#text<2359270)
        local path=prefix..(n%2)
        io.write(path,tostring(sum(text)).."\n"..text)
        assert(read(path).n==n)
        generation=n
    end
    return j
end
