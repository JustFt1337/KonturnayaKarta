-- In-memory host, interrupted writes, new VM, replay and consent change.
local files,objects={},{}
local now=1000
local function copy(t)
    if type(t)~="table" then return t end
    local out={}
    for k,v in pairs(t) do out[k]=copy(v) end
    return out
end
local io={
    time=function() return now end,
    write=function(k,v) files[k]=v end,
    read=function(k) return files[k] end,
    delete=function(k) files[k]=nil end,
    encode=function(s) table.insert(objects,copy(s)) return tostring(#objects) end,
    decode=function(v) return copy(objects[tonumber(v)]) end,
}
local function journal() return Journal(io,"owner_1") end
local j=journal()
j.save("one")
j.save("two")
files.KartaTelemetry_v1_owner_1_0="truncated"
assert(journal().load()=="one")
assert(not Journal(io,"owner_2").load())
now+=46*3600
assert(not journal().load())
local function client()
    return T.new(function() return "12345678901234567890123" end,
        function() return string.rep("a",32) end,nil,function() return "{}" end,journal(),io.time)
end
local id=string.rep("b",32)
local function connect(e)
    local req=e.tick(0)
    assert(req.op=="permissions")
    e.finish(0,req,{rev=1,stats=true,history=true})
    req=e.tick(3)
    assert(req.op=="sessions")
    e.finish(3,req,{rev=1,sid=id})
end
local e=client()
e.configure(0,true,true,false,true)
connect(e)
local pending
for i=4,70 do pending=e.tick(i) if pending then break end end
assert(pending and pending.body.seq==1)
now+=185
e=client()
e.resume(0)
connect(e)
local replay=e.tick(4)
assert(replay and replay.body.seq==1 and replay.body.points[1].honey=="12345678901234567890123")
e.finish(4,replay,{ack=1,duplicate=true})
local d=journal().load()
assert(d.seq>=1 and (not d.queue[1] or d.queue[1].body.seq>1))
-- Re-enter the same UI after a renewed device grant without reloading the VM.
e.stop()
e.resume(0)
assert(e.enabled)
connect(e)
assert(e.close().sid==id)
local replacement=client()
replacement.resume(0)
replacement.finish(0,replacement.tick(0),{rev=2,stats=false})
assert(not replacement.enabled and not journal().load())
print("Journal recovery, TTL, scope, lost ACK and revocation OK")
