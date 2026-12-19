-- One observer per attached account. Optional profile journal, no game remotes, or webhook state.
local function decimal(value)
    if type(value)=="number" and value>=0 and value<1e30 and value%1==0 then
        if value==0 then return "0" end -- canonicalize numeric negative zero
        -- Preserve the observed integer, including an already rounded binary64.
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

-- Only the queue head may depend on the last acknowledged state.
local function checksum(items)
    local names={}
    for key in pairs(items) do table.insert(names,key) end
    table.sort(names)
    local a,b=1,0
    for _,key in ipairs(names) do
        local line=key..":"..items[key].."\n"
        for i=1,#line do
            a=(a+string.byte(line,i))%65521
            b=(b+a)%65521
        end
    end
    return b*65536+a
end

local function frame(values,bases,encode)
    local sync={}
    for kind,current in pairs(values) do
        local items=current.items
        local full={put=next(items) and items or nil}
        if kind=="stock" then full.checksum=checksum(items) end
        local old=bases[kind]
        sync[kind]=full
        if old and not current.full then
            local put,drop={},{}
            for key,v in pairs(items) do
                local prev=old.items[key]
                if prev~=v and (type(v)~="table" or prev==nil or encode(prev)~=encode(v)) then
                    put[key]=v
                end
            end
            for key in pairs(old.items) do
                if items[key]==nil then table.insert(drop,key) end
            end
            local patch={base=old.t,put=next(put) and put or nil,
                drop=next(drop) and drop or nil,checksum=full.checksum}
            if (kind=="stock" and #drop<=1) or #encode(patch)<#encode(full) then sync[kind]=patch end
        end
    end
    return sync
end

local function engine(read,guid,collect,encode,journal,wall)
    local e={pending=0,state="Off",failures=0}
    local points,queue={},{}
    local run,rev,sid,start,nextSample,flush,nextSend,seq,active,observedAt
    local bases
    local last,checked,sizes,bytes
    local saved
    local epoch,nextWrite,resuming,marker,latestT,recheck
    local function persist(now)
        if not (journal and sid and e.history) then return end
        local ok=pcall(journal.save,{run=run,sid=sid,rev=rev,epoch=epoch,seq=seq,latestT=latestT,
            bag=e.bag,native=e.optIn,points=points,queue=queue,sizes=sizes,bytes=bytes})
        if not ok then e.warning="History cache unavailable" end
        nextWrite=now+15
    end
    function e.erase()
        saved=nil
        if journal then journal.clear() end
    end
    function e.resume(now)
        if not journal then return end
        saved=journal.load()
        if saved then
            e.configure(now,true,true,saved.bag,true)
            e.optIn=saved.native
        end
    end
    function e.mark(kind,now)
        if not (sid and e.history and kind) then return end
        local t=math.floor(now-start)
        if #points==0 or (t>points[#points].t and t-points[1].t<=120 and #points<24) then
            table.insert(points,observe(read,e.bag,t))
        end
        if points[#points].t~=t then return end
        latestT=t
        points[#points].event=kind
        flush,nextSample=now,math.max(nextSample,now+1)
        persist(now)
    end
    function e.stop(reason)
        resuming,marker,epoch,nextWrite=nil,nil,nil,nil
        bases={}
        recheck,e.rechecking=nil,nil
        e.native,last,checked=false,{},{}
        sizes,bytes,e.warning={},0,nil
        e.optIn=false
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
        if not response and problem=="resync" and request.op=="batches" and not queue[1].retried then
            local head=queue[1]
            head.retried=true
            head.body=table.clone(head.body)
            head.body.sync=frame(head.values,{},encode)
            persist(now)
            nextSend=now+2
            e.state="Refreshing baseline"
            return
        end
        if not response then
            if journal and sid and (problem=="rejected" or problem=="restart") then
                if request.op=="batches" and not e.rechecking then
                    e.rechecking=true
                    recheck=now
                    return
                end
            end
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
                or (e.bag and not response.bag) then e.erase() e.stop("Check website consent") return end
            if rev and rev~=response.rev then e.erase() e.stop("Consent changed") return end
            recheck=now+300
            e.native=e.history and e.optIn and response.inventory==true and collect~=nil
            rev=response.rev
            if saved then
                if saved.rev==rev and e.history and saved.bag==e.bag and (not saved.native or e.native)
                    and wall()>=saved.epoch then
                    run,resuming=saved.run,saved
                else e.erase() e.stop("History consent changed") return end
                saved=nil
            end
        elseif request.op=="sessions" then
            if type(response.sid)~="string" or #response.sid~=32 or response.rev~=rev then e.stop("Invalid session") return end
            sid=response.sid
            if resuming and sid~=resuming.sid and (#resuming.queue>0 or #resuming.points>0) then
                e.stop("Different device · previous queue retained · clear to start over")
                return
            end
            if resuming and sid==resuming.sid then
                local d=resuming
                resuming=nil
                epoch,seq,points,queue,sizes,bytes=d.epoch,d.seq,d.points,d.queue,d.sizes,d.bytes
                start=now-(wall()-epoch)
                e.pending=#queue
                latestT=d.latestT or 0
                nextSample=math.max(now,start+latestT+1)
                flush,nextSend,nextWrite,marker=now,now,now,"reconnect"
                e.state="Restored"
                return
            end
            latestT=0
            epoch=wall and wall()
            -- Capture the origin here. Waiting for the next tick loses t=0
            -- and makes session net unknowable for the entire run.
            e.latest,observedAt=observe(read,e.bag,0),now
            table.insert(points,e.latest)
            start,nextSample,flush=now,now+5,now+55+math.random()*10
            persist(now)
            e.state="Connected"
        else
            if response.ack~=request.body.seq then e.stop("Invalid acknowledgement") return end
            local head=table.remove(queue,1)
            for kind,value in pairs(head.values) do bases[kind]=value end
            bytes-=table.remove(sizes,1)
            e.pending=#queue
            e.rechecking=nil
            e.last=now
            persist(now)
            e.state="Connected"
        end
        e.failures,nextSend=0,now+2
    end
    function e.tick(now)
        if not e.enabled then return end
        if active and now-active.sent>=12 then e.finish(now,active,nil,"network") end
        local drain=sid and #points>0 and now-start-points[1].t>120
        if drain then flush=now end
        if (not journal or #queue<120) and not drain and now>=nextSample and (not e.share or sid) then
            local p=observe(read,e.bag,math.floor(now-start))
            e.latest,observedAt=p,now
            nextSample=now+(p.honey and 5 or 15)
            if e.share then
                if #points>0 and p.t-points[1].t>120 then e.stop("Observation gap · restart") return end
                if e.history and e.activity then
                    local ok,phase,levels=pcall(e.activity)
                    if ok then p.phase,p.buffs=phase,levels end
                end
                if marker then p.event=marker marker=nil end
                latestT=p.t
                table.insert(points,p)
                if nextWrite and now>=nextWrite then persist(now) end
            end
        end
        if not e.share then return end
        if #points>0 and (now>=flush or #points>=24) then
            if #queue>=120 then
                if journal then
                    e.warning="Queue full · sampling paused"
                    nextSample=now+5
                else e.stop("Queue full · cleared") return end
            else
                seq+=1
                local packet={schema=1,rev=rev,sid=sid,seq=seq,points=points}
                local size=4096
                if journal then
                    size=math.max(size,#encode(packet)+512)
                end
                local extra={}
                if e.native then
                    local ok,result,warning=pcall(collect,not last.gear or seq%3==0,decimal)
                    e.warning=warning
                    if not ok then e.warning="Snapshot read failed" end
                    if not e.enabled or sid~=packet.sid then return end
                    if ok and type(result)=="table" then
                        for _,kind in ipairs({"overview","gear","stock"}) do
                            if result[kind] then
                                local valid,raw=pcall(encode,result[kind])
                                local limit=kind=="overview" and 4096 or kind=="gear" and 65536 or 49152
                                if not valid or #raw>limit then
                                    e.warning=kind.." encoding/size limit"
                                elseif (last[kind]~=raw or now-(checked[kind] or 0)>=300) then
                                    size+=#raw
                                    local full=not checked[kind] or now-checked[kind]>=300
                                    extra[kind]={items=result[kind],t=points[#points].t,full=full}
                                    last[kind]=raw
                                    if full then checked[kind]=now end
                                end
                            end
                        end
                    end
                end
                if bytes+size>1572864 then
                    if not journal then e.stop("Queue byte limit · cleared") return end
                    extra,size={},#encode(packet)+512
                    last,checked={},{}
                    e.warning="Snapshot deferred · cache limit"
                end
                bytes+=size
                table.insert(sizes,size)
                table.insert(queue,{body=packet,values=extra})
                points,flush={},now+55+math.random()*10
                e.pending=#queue
                persist(now)
            end
        end
        if active or now<nextSend then return end
        if not rev or (journal and recheck and now>=recheck) then active={op="permissions",body={schema=1}}
        elseif not sid then active={op="sessions",body={schema=1,rev=rev,run=run,bag=e.bag,history=e.history}}
        elseif queue[1] then
            local head=queue[1]
            if next(head.values) and not head.body.sync then
                local ok,sync=pcall(frame,head.values,bases,encode)
                if not ok then e.stop("Snapshot encoding failed") return end
                head.body.sync=sync
            end
            if head.body.sync and not head.saved then persist(now) head.saved=true end
            active={op="batches",body=head.body}
        else return end
        active.sent=now
        return active
    end
    function e.close()
        if sid then return {schema=1,sid=sid,rev=rev} end
    end
    return e
end

-- A single owner-initiated observation, bound to this device in RAM. No event
-- hooks, disk, host identifiers, logs, or automatic retries. Receipt means
-- accepted by the diagnostics API, not confirmed Telegram delivery.
local function manualReports(guid)
    local m={enabled=false,state="Manual reports off"}
    local binding,pending,active,confirmUntil
    local notBefore=0
    local function clear(text)
        pending,active,confirmUntil=nil,nil,nil
        m.state=text
    end
    function m.off(text)
        m.enabled,binding,notBefore=false,nil,0
        clear(text or "Manual reports off")
    end
    function m.on(device)
        m.off()
        if not device then m.state="Diagnostics unavailable" return end
        m.enabled,binding,m.state=true,device,"Manual reports only"
    end
    function m.check(now,device,paused)
        if not m.enabled then return end
        if not paused and binding~=device then m.off("Diagnostic access changed") return end
        if pending and now>=pending.expires then clear("Expired locally · receipt unknown") return end
        if active and (paused or now>=active.deadline) then
            active=nil
            m.state=pending and "Receipt unknown · retry manually" or "Permission unconfirmed · report again"
        end
        if confirmUntil and now>confirmUntil then
            confirmUntil=nil
            m.state=active and "Report in progress" or pending and "Receipt unknown · retry manually" or m.state
        end
    end
    function m.current(now,req,device,paused)
        m.check(now,device,paused)
        return req~=nil and req==active and device==binding and m.enabled and not paused
    end
    function m.discard(now)
        if not pending and not active then m.state="No pending report" return end
        if confirmUntil and now<=confirmUntil then
            clear("Cleared locally · cannot unsend")
        else
            confirmUntil=now+5
            m.state="Press Discard again within 5s"
        end
    end
    -- A nil reason asks to retry the prior frozen body, not to create an event.
    function m.begin(now,device,paused,reason)
        m.check(now,device,paused)
        if not m.enabled then m.state="Enable manual diagnostics first" return end
        if paused or not device then m.state="Diagnostic access paused" return end
        if active then m.state="Report already in progress" return end
        confirmUntil=nil
        if reason~=nil then
            if reason~="disconnect" and reason~="kick" and reason~="unknown" then
                m.state="Unsupported manual reason" return
            end
            if pending then m.state="Retry or discard the prior report" return end
        elseif not pending then m.state="No pending report" return end
        if pending and pending.tries>=3 then m.state="Retry limit · discard locally" return end
        if now<notBefore then m.state="Wait before the next request" return end
        notBefore=now+2
        active={op="diagnostic-permissions",body={schema=1},reason=reason,deadline=now+12}
        m.state="Checking diagnostic consent"
        return active
    end
    function m.finish(now,req,device,paused,reply,problem)
        if not m.current(now,req,device,paused) then return end
        active=nil
        if reply==nil then
            if problem=="rate" then notBefore=now+60 end
            if problem=="network" or problem=="rate" or problem=="server" or problem=="busy"
                or problem=="invalid" or problem=="transport" then
                m.state=pending and "Receipt unknown · retry manually" or "Permission unconfirmed · report again"
            else
                m.off("Diagnostic request stopped · check access")
            end
            return
        end
        if req.op=="incidents" then
            if type(reply)=="table" and reply.ok==true then clear("Server accepted manual report")
            else m.state="Receipt unknown · retry manually" end
            return
        end
        if type(reply)~="table" or reply.diagnostics~=true or type(reply.rev)~="number"
            or reply.rev%1~=0 or reply.rev<0 or reply.rev>2147483647 then
            m.off("Diagnostic consent unavailable") return
        end
        if pending and pending.body.rev~=reply.rev then m.off("Consent changed · report cleared") return end
        if not pending then
            local ok,id=pcall(guid)
            if not ok or type(id)~="string" or #id~=32 or not id:match("^[0-9a-f]+$") then
                clear("Could not create report ID") return
            end
            pending={body={schema=1,rev=reply.rev,id=id,reason=req.reason},tries=0,expires=now+180}
        end
        pending.tries+=1
        active={op="incidents",body=pending.body,deadline=now+12}
        m.state="Sending owner-reported observation"
        return active
    end
    return m
end

local function attach(tab,player,http,access,collect,journal,ui)
    local f=tab.AddFolder("Telemetry")
    local function guid() return (http:GenerateGUID(false):lower():gsub("-","")) end
    local e=engine(function(name) return player.CoreStats[name].Value end,guid,collect,function(x) return http:JSONEncode(x) end,journal,os.time)
    if ui then
        e.activity=ui.readActivity
        ui.markTelemetry=function(kind) e.mark(kind,os.clock()) end
    end
    local previousDevice=access()
    if previousDevice then e.resume(os.clock()) end
    local status,settings,latest=f.AddLabel(""),f.AddLabel(""),f.AddLabel("")
    local pollen,capacity,sampled=f.AddLabel(""),f.AddLabel(""),f.AddLabel("")
    local diagnosticsStatus=f.AddLabel("")
    local reports=manualReports(guid)
    local report=f.AddLabel("")
    local inflight=0
    local function hint(text) status.Text=text end
    local function show()
        status.Text=e.state..(e.warning and " · "..e.warning or "").." · "..e.pending.." queued · sent "..(e.last and math.floor(os.clock()-e.last).."s ago" or "—")
        settings.Text="Statistics "..(e.enabled and "on" or "off").." · Dashboard "..(e.share and "on" or "off").." · History "..(e.history and "on" or "off").." · Snapshots "..(e.native and "on" or e.optIn and "pending consent" or "off")
        local h,p,c,age=e.readout(os.clock())
        latest.Text="Honey: "..h
        pollen.Text="Pollen: "..p
        capacity.Text="Capacity: "..c
        sampled.Text=age and "Last sample attempt: "..age.."s ago" or "No sample yet"
        diagnosticsStatus.Text="Manual diagnostics: "..(reports.enabled and "on · RAM only" or "off")
        report.Text=reports.state
    end
    local function send(device,op,body,callback,allowed)
        if inflight>=2 then return false end
        inflight+=1
        task.spawn(function()
            if allowed and not allowed() then inflight-=1 return end
            local ok,data,problem=pcall(device.telemetry,op,body)
            inflight-=1
            if callback then
                if ok then callback(data,problem) else callback(nil,"network") end
            end
        end)
        return true
    end
    local function stop(reason)
        e.stop(reason)
        reports.off()
        show()
    end
    local function cycle()
        local device,closed,paused=access()
        if closed then stop() return end
        if device and device~=previousDevice and journal then
            e.stop()
            e.resume(os.clock())
        end
        if not paused then previousDevice=device end
        local diag,_,diagPaused=access("diagnostics")
        reports.check(os.clock(),diag,diagPaused)
        if not device and not paused and e.enabled then e.stop("Access unavailable")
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
        e.erase()
        local ending=e.close()
        if device and ending then
            if not enabled and e.history then ending.event="manual_stop" end
            send(device,"end",ending)
        end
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
    f.AddButton("Toggle profile snapshots (gear, field, shop, quests, inventory)",function()
        if not e.history then hint("Enable Dashboard history and website snapshot consent first") return end
        local enabled=not e.optIn
        change(true,true,e.bag,true)
        e.optIn=enabled
        hint(enabled and "Snapshots requested" or "Snapshots off")
    end)
    f.AddButton("Stop statistics and clear queue",function() change(false) end)
    -- Each button is a manual owner claim, never an inferred native cause.
    local function dispatch(req)
        if req then
            local device=access("diagnostics")
            local function current()
                local nowDevice,_,paused=access("diagnostics")
                return nowDevice==device and reports.current(os.clock(),req,nowDevice,paused)
            end
            local function receive(data,problem)
                local nowDevice,_,paused=access("diagnostics")
                dispatch(reports.finish(os.clock(),req,nowDevice,paused,data,problem))
            end
            if current() and not send(device,req.op,req.body,receive,current) then receive(nil,"busy") end
        end
        show()
    end
    local function submit(reason)
        local device,_,paused=access("diagnostics")
        dispatch(reports.begin(os.clock(),device,paused,reason))
    end
    f.AddButton("Toggle manual diagnostics",function()
        if reports.enabled then reports.off() else reports.on(access("diagnostics")) end
        show()
    end)
    f.AddButton("Report a disconnect",function() submit("disconnect") end)
    f.AddButton("Report a kick (manual)",function() submit("kick") end)
    f.AddButton("Report unknown cause",function() submit("unknown") end)
    f.AddButton("Retry pending manual report",function() submit(nil) end)
    f.AddButton("Discard pending locally",function() reports.discard(os.clock()) show() end)
    show()
    if journal and player.OnTeleport then
        player.OnTeleport:Connect(function(state)
            if state==Enum.TeleportState.Started then e.mark(ui.transferKind(),os.clock()) end
        end)
    end
    task.delay(1,cycle)
    return stop
end
return {decimal=decimal,attach=attach,new=engine,observe=observe,manualReports=manualReports}
