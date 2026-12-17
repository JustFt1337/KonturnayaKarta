-- One observer per attached account. No disk, game remotes, or webhook state.
local function decimal(value)
    if type(value)=="number" and value>=0 and value<9007199254740992 and value%1==0 then
        if value==0 then return "0" end -- canonicalize numeric negative zero
        return string.format("%.0f",value)
    end
    if type(value)=="string" and #value<=30 and (value=="0" or value:match("^[1-9]%d*$")) then return value end
end

local registry={honey="Honey",pollen="Pollen",capacity="Capacity"}
local function observe(read,bag,t)
    local p={t=t}
    for key,name in registry do
        if key=="honey" or bag then
            local ok,value=pcall(read,name)
            if ok then p[key]=decimal(value) end
        end
    end
    return p
end

local function engine(read,guid)
    local e={pending=0,state="Off",failures=0}
    local points,queue={},{}
    local run,rev,sid,start,nextSample,flush,nextSend,seq,active,observedAt
    function e.stop(reason)
        points,queue={},{}
        e.latest,e.last,e.pending,e.failures=nil,nil,0,0
        e.enabled,e.share,e.bag,e.history=false,false,false,false
        run,rev,sid,active,observedAt=nil,nil,nil,nil,nil
        e.state=reason or "Off"
    end
    e.stop()
    -- Present cached observations only; rendering must never call the source.
    function e.readout(now)
        local function field(key,allowed)
            if not allowed then return "Off" end
            if not e.latest then return "Not sampled" end
            return e.latest[key] or "Unknown"
        end
        local age=observedAt and math.max(0,math.floor(now-observedAt))
        return field("honey",e.enabled),field("pollen",e.bag),field("capacity",e.bag),age
    end
    function e.configure(now,enabled,share,bag,history)
        e.stop()
        if not enabled then return end
        e.enabled,e.share,e.bag,e.history=true,share,bag,history and share
        start,nextSample,flush,nextSend,seq=now,now,now+60,now,0
        e.state=share and "Checking consent" or "Local"
        if share then run=guid() end
    end
    function e.finish(now,request,response,problem)
        if active~=request then return end
        active=nil
        if not response then
            if problem~="network" and problem~="rate" and problem~="server" and problem~="busy" then
                local messages={lab_off="Telemetry lab unavailable",restart="Session changed · restart",
                    rejected="Check consent and sign in again"}
                e.stop(messages[problem] or "Stopped · "..(problem or "invalid"))
                return
            end
            e.failures+=1
            nextSend=now+(problem=="rate" and 60 or math.min(60,2^math.min(6,e.failures)))+math.random()*2
            e.state="Retry · "..problem
            return
        end
        if request.op=="permissions" then
            if response.stats~=true or type(response.rev)~="number" or (e.history and not response.history)
                or (e.bag and not response.bag) then e.stop("Check website consent") return end
            rev=response.rev
        elseif request.op=="sessions" then
            if type(response.sid)~="string" or #response.sid~=32 or response.rev~=rev then e.stop("Invalid session") return end
            sid=response.sid
            -- Capture the origin here. Waiting for the next tick loses t=0
            -- and makes session net unknowable for the entire run.
            e.latest,observedAt=observe(read,e.bag,0),now
            table.insert(points,e.latest)
            start,nextSample,flush=now,now+5,now+55+math.random()*10
            e.state="Connected"
        else
            if response.ack~=request.body.seq then e.stop("Invalid acknowledgement") return end
            table.remove(queue,1)
            e.pending=#queue
            e.last=now
            e.state="Connected"
        end
        e.failures,nextSend=0,now+2
    end
    function e.tick(now)
        if not e.enabled then return end
        if active and now-active.sent>=12 then e.finish(now,active,nil,"network") end
        if now>=nextSample and (not e.share or sid) then
            local p=observe(read,e.bag,math.floor(now-start))
            e.latest,observedAt=p,now
            nextSample=now+(p.honey and 5 or 15)
            if e.share then
                if #points>0 and p.t-points[1].t>120 then e.stop("Observation gap · restart") return end
                table.insert(points,p)
            end
        end
        if not e.share then return end
        if #points>0 and (now>=flush or #points>=24) then
            if #queue>=120 then e.stop("Queue full · cleared") return end
            seq+=1
            table.insert(queue,{schema=1,rev=rev,sid=sid,seq=seq,points=points})
            points,flush={},now+55+math.random()*10
            e.pending=#queue
        end
        if active or now<nextSend then return end
        if not rev then active={op="permissions",body={schema=1}}
        elseif not sid then active={op="sessions",body={schema=1,rev=rev,run=run,bag=e.bag,history=e.history}}
        elseif queue[1] then active={op="batches",body=queue[1]}
        else return end
        active.sent=now
        return active
    end
    function e.close()
        if sid then return {schema=1,sid=sid,rev=rev} end
    end
    return e
end

local function attach(tab,player,http,access)
    local f=tab.AddFolder("Telemetry")
    local function guid() return (http:GenerateGUID(false):lower():gsub("-","")) end
    local e=engine(function(name) return player.CoreStats[name].Value end,guid)
    local status,settings,latest=f.AddLabel(""),f.AddLabel(""),f.AddLabel("")
    local pollen,capacity,sampled=f.AddLabel(""),f.AddLabel(""),f.AddLabel("")
    local diagnosticsStatus=f.AddLabel("")
    local diagnostics=false
    local report=f.AddLabel("Manual reports only")
    local inflight=0
    local function hint(text) report.Text=text end
    local function show()
        status.Text=e.state.." · "..e.pending.." queued · sent "..(e.last and math.floor(os.clock()-e.last).."s ago" or "—")
        settings.Text="Statistics "..(e.enabled and "on" or "off").." · Dashboard "..(e.share and "on" or "off").." · History "..(e.history and "on" or "off")
        local h,p,c,age=e.readout(os.clock())
        latest.Text="Honey: "..h
        pollen.Text="Pollen: "..p
        capacity.Text="Capacity: "..c
        sampled.Text=age and "Last sample attempt: "..age.."s ago" or "No sample yet"
        diagnosticsStatus.Text="Manual diagnostics: "..(diagnostics and "on" or "off")
    end
    local function send(device,op,body,callback)
        if inflight>=2 then return end
        inflight+=1
        task.spawn(function()
            local ok,data,problem=pcall(device.telemetry,op,body)
            inflight-=1
            if callback then
                if ok then callback(data,problem) else callback(nil,"network") end
            end
        end)
    end
    local ticket=0
    local function stop(reason)
        ticket+=1
        e.stop(reason)
        diagnostics=false
        report.Text="Manual reports only"
        show()
    end
    local function cycle()
        local device,closed,paused=access()
        if closed then stop() return end
        if not device and not paused and e.enabled then e.stop("Access unavailable")
        elseif not device and not paused and not access("diagnostics") and diagnostics then stop("Disconnected")
        elseif device and e.enabled then
            local req=e.tick(os.clock())
            if req then
                send(device,req.op,req.body,function(data,problem)
                    if access()==device then e.finish(os.clock(),req,data,problem) end
                end)
            end
        end
        show()
        if paused then status.Text="Access paused · "..e.pending.." queued" end
        task.delay(1,cycle)
    end
    local function change(enabled,share,bag,history)
        local device=access()
        hint("Manual reports only")
        local ending=e.close()
        if device and ending then send(device,"end",ending) end
        if enabled and device then e.configure(os.clock(),true,share,bag,history)
        elseif enabled then e.stop("Statistics access unavailable")
        else e.stop() end
        show()
    end
    f.AddButton("Start local statistics",function() change(true,false,false,false) end)
    f.AddButton("Toggle backpack and pollen",function()
        if e.enabled then change(true,e.share,not e.bag,e.history) else hint("Start local statistics first") end
    end)
    f.AddButton("Toggle Dashboard upload",function()
        if e.enabled then change(true,not e.share,e.bag,false) else hint("Start local statistics first") end
    end)
    f.AddButton("Toggle history for uploads",function()
        if e.share then change(true,true,e.bag,not e.history) else hint("Enable Dashboard upload first") end
    end)
    f.AddButton("Stop statistics and clear queue",function() change(false) end)
    -- Separate opt-in for a single manual, fixed-schema report. No log capture.
    f.AddButton("Toggle manual diagnostics",function()
        ticket+=1
        local allowed=access("diagnostics")~=nil
        diagnostics=not diagnostics and allowed
        hint(allowed and "Manual reports only" or "Diagnostics unavailable")
        show()
    end)
    f.AddButton("Report a disconnect",function()
        local device=access("diagnostics")
        if not device or not diagnostics then hint("Enable manual diagnostics first") return end
        report.Text="Checking permission…"
        ticket+=1
        local id=ticket
        task.delay(12,function()
            if ticket==id and diagnostics then report.Text="Delivery unconfirmed" ticket+=1 end
        end)
        send(device,"diagnostic-permissions",{schema=1},function(p)
            if diagnostics and ticket==id and access("diagnostics")==device and p and p.diagnostics then
                send(device,"incidents",{schema=1,rev=p.rev,id=guid(),reason="disconnect"},function(result)
                    if diagnostics and ticket==id then
                        ticket+=1
                        report.Text=result and result.ok and "Report sent" or "Delivery unconfirmed"
                    end
                end)
            elseif diagnostics and ticket==id then
                ticket+=1
                report.Text="Check diagnostic consent"
            end
        end)
    end)
    show()
    task.delay(1,cycle)
    return stop
end
return {attach=attach,new=engine,observe=observe}
