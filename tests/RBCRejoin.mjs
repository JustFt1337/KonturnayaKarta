// RBC Auto Rejoin flow: real extracted flow module and RejoinDue rules with
// a deterministic virtual clock. No game startup.
import {readFileSync} from "node:fs";
import {LuauState} from "luau-web";

const source = readFileSync(process.argv[2] ?? "release","utf8").replace(/\r\n/g,"\n");
function section(start,end) {
    const i=source.indexOf(start), j=source.indexOf(end,i);
    if(i<0 || j<i) throw Error(start);
    return source.slice(i,j);
}
function callback(marker) {
    const at=source.indexOf(marker);
    if(at<0) throw Error(marker);
    const start=source.indexOf("function",at);
    if(start<0) throw Error(marker+" callback");
    let depth=0, i=start;
    while(i<source.length) {
        const c=source[i];
        if(c==="-" && source[i+1]==="-") {
            if(source.startsWith("--[[",i)) { const j=source.indexOf("]]",i+4); i=j<0?source.length:j+2; continue; }
            const j=source.indexOf("\n",i); i=j<0?source.length:j+1; continue;
        }
        if(c==="\"" || c==="'") {
            const quote=c; i++;
            while(i<source.length) {
                if(source[i]==="\\") i+=2;
                else if(source[i]===quote) { i++; break; }
                else i++;
            }
            continue;
        }
        if(c==="[" && source[i+1]==="[") {
            const j=source.indexOf("]]",i+2); i=j<0?source.length:j+2; continue;
        }
        if(/[A-Za-z_]/.test(c)) {
            let j=i+1;
            while(j<source.length && /[A-Za-z0-9_]/.test(source[j])) j++;
            const word=source.slice(i,j);
            if(word==="function" || word==="if" || word==="do") depth++;
            else if(word==="end") {
                depth--;
                if(depth===0) return source.slice(start,j);
            }
            i=j;
            continue;
        }
        i++;
    }
    throw Error("unterminated function "+marker);
}

const flowModule=section("-- BEGIN RBC TELEPORT FLOW","-- END RBC TELEPORT FLOW");
const roundKey=callback("RoundKey = function");
const validNumber=callback("ValidNumber = function");
const rejoinDue=callback("RejoinDue = function");

const vm=await LuauState.createAsync({});
try {
    vm.loadstring(source,"CompileOnly",true);
    const test=vm.loadstring(String.raw`
${flowModule}
local rbc = {}
rbc.RoundKey = ${roundKey}
rbc.ValidNumber = ${validNumber}
rbc.RejoinDue = ${rejoinDue}

do
	local settings={enabled=true,autorejoin=true,rejointimer=true,rejoinminutes=5,rejoinrounds={["Round 5"]=true}}
	local session={}
	assert(rbc.RejoinDue(session,settings,100,5,0,true)==nil)
	assert(session.round==5 and session.pending==nil)
	assert(rbc.RejoinDue(session,settings,101,nil,5,true)=="Round 5")
	assert(session.pending==5 and session.round==nil)
	local timer={since=0}
	assert(rbc.RejoinDue(timer,settings,299,nil,0,true)==nil)
	assert(rbc.RejoinDue(timer,settings,300,nil,0,true)=="Timer")
	local disabled={since=0,round=5,pending=5}
	assert(rbc.RejoinDue(disabled,{enabled=false,autorejoin=true},400,true,0,true)==nil)
	assert(disabled.since==nil and disabled.round==nil and disabled.pending==nil)
	local unsafe={round=5}
	assert(rbc.RejoinDue(unsafe,settings,301,nil,5,false)==nil and unsafe.pending==5)
	print("RBC RejoinDue round and timer rules OK")
end

local function makeHarness(behaviour)
	local env={now=0,timeline={},waits=0,calls={},cancels=0,options=0,logs=0}
	function env.schedule(delay, fn)
		env.timeline[#env.timeline+1]={at=env.now+delay,fn=fn}
	end
	local function runDue()
		while true do
			local bestIndex, best
			for i,item in ipairs(env.timeline) do
				if item.at<=env.now and (not best or item.at<best.at) then bestIndex,best=i,item end
			end
			if not best then break end
			table.remove(env.timeline,bestIndex)
			best.fn()
		end
	end
	function env.wait(seconds)
		env.waits += 1
		env.now += seconds
		runDue()
		return true
	end
	local game={PlaceId=1234,JobId="job-1",PrivateServerId="",PrivateServerOwnerId=0}
	local player={Name="Sample",UserId=1}
	local state={}
	local cfg={rbc={enabled=true,autorejoin=true}}
	local states={Started="Started",WaitingForServer="WaitingForServer",InProgress="InProgress",Failed="Failed"}
	local service={}
	service.TeleportToPlaceInstance=function(_, place, job, target)
		table.insert(env.calls,{kind="same",place=place,job=job,player=target})
		if behaviour.same then behaviour.same(env,place,job,target) end
	end
	service.Teleport=function(_, place, target)
		table.insert(env.calls,{kind="public",place=place,player=target})
		if behaviour.public then behaviour.public(env,place,target) end
	end
	service.TeleportAsync=function(_, place, players, options)
		table.insert(env.calls,{kind="private",place=place,players=players,options=options})
		if behaviour.private then behaviour.private(env,place,players,options) end
	end
	service.TeleportCancel=function() env.cancels += 1 end
	local flow
	flow=newRBCRejoinFlow({
		state=state,
		service=service,
		player=player,
		game=game,
		task={wait=env.wait},
		clock=function() return env.now end,
		teleportStates=states,
		newTeleportOptions=function()
			env.options += 1
			return {}
		end,
		config=function() return cfg end,
		log=function() env.logs += 1 end,
		sameTimeout=1,
		privateTimeout=1,
		publicTimeout=1,
		retryDelay=3,
		waitStep=0.25,
	})
	env.flow,env.service,env.game,env.state,env.cfg,env.player,env.states=flow,service,game,state,cfg,player,states
	return env
end

do
	local env=makeHarness({
		same=function(h,place)
			h.schedule(0.5,function() h.flow.onTeleportState(h.states.Started,place,"") end)
		end,
	})
	local result=env.flow.rejoin("Round 5")
	assert(result.status=="started" and result.route=="same")
	assert(#env.calls==1 and env.calls[1].kind=="same")
	assert(env.calls[1].place==1234 and env.calls[1].job=="job-1" and env.calls[1].player==env.player)
	assert(env.state.rbcTransfer==nil and result.attempts[1].started)
	assert(env.cancels==0 and env.waits<10)
	print("RBC rejoin same JobId OK")
end

do
	local env=makeHarness({
		same=function(h,place)
			h.schedule(0.25,function()
				h.flow.onTeleportInitFailed(h.player,"Failure","Attempted to teleport to a place that is restricted",place,nil)
			end)
		end,
		public=function(h,place)
			h.schedule(0.25,function() h.flow.onTeleportState(h.states.Started,place,"") end)
		end,
	})
	local result=env.flow.rejoin("Round 5")
	assert(result.status=="started" and result.route=="public")
	assert(#env.calls==2 and env.calls[1].kind=="same" and env.calls[2].kind=="public")
	local attempt=result.attempts[1]
	assert(attempt.result=="Failure" and attempt.resultName=="Failure" and attempt.message:find("restricted"))
	assert(env.state.rbcTransfer==nil)
	print("RBC rejoin Restricted Place fallback OK")
end

do
	local env=makeHarness({
		same=function(h,place)
			h.schedule(0.25,function()
				h.flow.onTeleportInitFailed(h.player,"GameEnded","The game you are trying to join has ended.",place,nil)
			end)
		end,
		public=function(h,place)
			h.schedule(0.25,function() h.flow.onTeleportState(h.states.Started,place,"") end)
		end,
	})
	local result=env.flow.rejoin("Timer")
	assert(result.status=="started" and result.route=="public")
	assert(#env.calls==2 and result.attempts[1].resultName=="GameEnded")
	assert(result.attempts[1].message:find("ended"))
	assert(env.state.rbcTransfer==nil)
	print("RBC rejoin unavailable server fallback OK")
end

do
	local env=makeHarness({
		same=function(h,place)
			h.schedule(0.25,function()
				h.flow.onTeleportInitFailed(h.player,{Name="Unauthorized"},"Not authorized",place,{tag="retry"})
			end)
		end,
		public=function(h,place)
			h.schedule(0.25,function() h.flow.onTeleportState(h.states.Started,place,"") end)
		end,
	})
	local result=env.flow.rejoin("Timer")
	local attempt=result.attempts[1]
	assert(result.status=="started" and result.route=="public")
	assert(attempt.result.Name=="Unauthorized" and attempt.resultName=="Unauthorized")
	assert(attempt.message=="Not authorized" and attempt.options.tag=="retry")
	print("RBC rejoin TeleportInitFailed result and message OK")
end

do
	local env=makeHarness({})
	local result=env.flow.rejoin("Timer")
	assert(result.status=="failed")
	assert(#env.calls==2 and env.calls[1].kind=="same" and env.calls[2].kind=="public")
	assert(env.cancels==2 and env.state.rbcTransfer==nil)
	assert(result.attempts[1].timedOut and result.attempts[2].timedOut)
	assert(env.waits<30)
	print("RBC rejoin timeout and bounded fallback OK")
end

do
	local env=makeHarness({
		public=function(h,place)
			h.schedule(0.25,function() h.flow.onTeleportState(h.states.Started,place,"") end)
		end,
	})
	env.game.JobId=""
	local result=env.flow.rejoin("Timer")
	assert(result.status=="started" and result.route=="public")
	assert(#env.calls==1 and env.calls[1].kind=="public")
	assert(env.state.rbcTransfer==nil)
	print("RBC rejoin successful public fallback OK")
end

do
	local env=makeHarness({
		same=function(h,place)
			h.schedule(0.25,function() h.flow.onTeleportInitFailed(h.player,"Failure","unknown",place,nil) end)
		end,
		public=function(h,place)
			h.schedule(0.25,function() h.flow.onTeleportInitFailed(h.player,"Failure","unknown",place,nil) end)
		end,
	})
	local result=env.flow.rejoin("Round 5")
	assert(result.status=="failed" and env.state.rbcTransfer==nil)
	assert(#env.calls==3,"expected two same-server attempts and one public fallback")
	local consumed=env.flow.onTeleportInitFailed(env.player,"Failure","unknown",env.game.PlaceId,nil)
	assert(consumed==false,"ordinary Auto Rejoin must not be blocked after the final refusal")
	local second=env.flow.rejoin("Timer")
	assert(second.status=="failed" and #env.calls==6 and env.state.rbcTransfer==nil)
	print("RBC rejoin repeated failure bounded and unblocked OK")
end

do
	local env=makeHarness({})
	env.state.rbcTransfer={}
	local result=env.flow.rejoin("Timer")
	assert(result.status=="busy" and #env.calls==0)
	env.state.rbcTransfer=nil
	print("RBC rejoin refuses concurrent teleports OK")
end

do
	local env=makeHarness({
		same=function(h,place)
			h.schedule(0.25,function() h.flow.onTeleportInitFailed(h.player,"Failure","restricted place",place,nil) end)
		end,
		private=function(h,place,players,options)
			assert(options.VipServerId=="vip-123")
			h.schedule(0.25,function() h.flow.onTeleportState(h.states.Started,place,"") end)
		end,
	})
	env.game.PrivateServerId="vip-123"
	env.game.PrivateServerOwnerId=42
	local result=env.flow.rejoin("Timer")
	assert(result.status=="started" and result.route=="vip")
	assert(#env.calls==2 and env.calls[1].kind=="same" and env.calls[2].kind=="private")
	assert(env.options==1 and env.state.rbcTransfer==nil)
	print("RBC rejoin preserves VIP server route OK")
end

do
	local env=makeHarness({
		same=function(h,place)
			h.schedule(0.25,function() h.flow.onTeleportState(h.states.Failed,place,"") end)
		end,
		public=function(h,place)
			h.schedule(0.25,function() h.flow.onTeleportState(h.states.Started,place,"") end)
		end,
	})
	local result=env.flow.rejoin("Timer")
	assert(result.status=="started" and result.route=="public")
	assert(#env.calls==3 and result.attempts[1].outcome=="failed" and result.attempts[2].outcome=="failed")
	print("RBC rejoin OnTeleport Failed state fallback OK")
end

do
	local env=makeHarness({
		same=function()
			error("teleport denied: restricted place")
		end,
		public=function(h,place)
			h.schedule(0.25,function() h.flow.onTeleportState(h.states.Started,place,"") end)
		end,
	})
	local result=env.flow.rejoin("Timer")
	assert(result.status=="started" and result.route=="public")
	assert(result.attempts[1].accepted==false and result.attempts[1].outcome=="failed")
	assert(#env.calls==2 and env.state.rbcTransfer==nil)
	print("RBC rejoin rejected teleport call fallback OK")
end

local function makeSharedFlow(behaviour)
	behaviour=behaviour or {}
	local env={now=0,timeline={},calls={},cancels=0}
	function env.schedule(delay,fn)
		env.timeline[#env.timeline+1]={at=env.now+delay,fn=fn}
	end
	local function runDue()
		while true do
			local bestIndex,best
			for i,item in ipairs(env.timeline) do
				if item.at<=env.now and (not best or item.at<best.at) then bestIndex,best=i,item end
			end
			if not best then break end
			table.remove(env.timeline,bestIndex)
			best.fn()
		end
	end
	function env.wait(seconds)
		env.now+=seconds
		runDue()
		return true
	end
	local game={PlaceId=1234,JobId="job-1",PrivateServerId="",PrivateServerOwnerId=0}
	local player={Name="Sample",UserId=1}
	local state={}
	local states={Started="Started",WaitingForServer="WaitingForServer",InProgress="InProgress",Failed="Failed"}
	local service={}
	service.TeleportToPlaceInstance=function(_,place,job,target)
		table.insert(env.calls,{kind="job",place=place,job=job,player=target})
		if behaviour.job then behaviour.job(env,place,job,target) end
	end
	service.Teleport=function(_,place,target)
		table.insert(env.calls,{kind="public",place=place,player=target})
		if behaviour.public then behaviour.public(env,place,target) end
	end
	service.TeleportCancel=function() env.cancels+=1 end
	env.active=true
	env.flow=newTeleportFlow({
		state=state,
		service=service,
		player=player,
		game=game,
		task={wait=env.wait},
		clock=function() return env.now end,
		teleportStates=states,
		newTeleportOptions=function() return {} end,
		config=function() return {} end,
		transferField="serverHopTransfer",
		active=function() return env.active end,
		log=function() end,
		sameTimeout=1,publicTimeout=1,retryDelay=1,waitStep=0.25,
	})
	env.game,env.player,env.state,env.states,env.service=game,player,state,states,service
	return env
end

do
	local env=makeSharedFlow({
		job=function(h,place,job)
			h.schedule(0.25,function() h.flow.onTeleportState(h.states.Started,place,"") end)
		end,
	})
	local result=env.flow.rejoin("Server Hop",{{kind="job",place=1234,job="job-2",timeout=1,attempts=1}})
	assert(result.status=="started" and result.route=="job")
	assert(#env.calls==1 and env.calls[1].kind=="job" and env.calls[1].job=="job-2")
	assert(result.request.started and env.state.serverHopTransfer==nil)
	assert(env.state.rbcTransfer==nil,"Server Hop must not use RBC's transfer slot")
	print("Shared teleport flow job route and separate transfer field OK")
end

do
	local attempts=0
	local env=makeSharedFlow({
		job=function(h,place,job)
			attempts+=1
			if attempts==1 then
				h.schedule(0.25,function() h.flow.onTeleportInitFailed(h.player,"Failure","temporary",place,nil) end)
			else
				h.schedule(0.25,function() h.flow.onTeleportState(h.states.Started,place,"") end)
			end
		end,
	})
	local result=env.flow.rejoin("Server Hop",{{kind="job",place=1234,job="job-2",timeout=1,attempts=2}})
	assert(result.status=="started" and result.route=="job")
	assert(#env.calls==2 and attempts==2 and env.calls[1].job=="job-2")
	print("Shared teleport flow repeats a non-terminal job failure OK")
end

do
	local env=makeSharedFlow({
		job=function(h,place)
			h.schedule(0.25,function() h.flow.onTeleportInitFailed(h.player,"GameFull","Server full",place,nil) end)
		end,
		public=function(h,place)
			h.schedule(0.25,function() h.flow.onTeleportState(h.states.Started,place,"") end)
		end,
	})
	local result=env.flow.rejoin("Server Hop",{
		{kind="job",place=1234,job="job-2",timeout=1,attempts=2},
		{kind="public",place=1234,timeout=1,attempts=1},
	})
	assert(result.status=="started" and result.route=="public")
	assert(#env.calls==2 and env.calls[1].job=="job-2" and env.calls[2].kind=="public")
	assert(result.attempts[1].resultName=="GameFull")
	print("Shared teleport flow public fallback for a terminal job failure OK")
end

do
	local env=makeSharedFlow({})
	env.active=false
	local result=env.flow.rejoin("Server Hop",{{kind="public",place=1234,timeout=1,attempts=1}})
	assert(result.status=="disabled" and #env.calls==0)
	print("Shared teleport flow respects the custom active predicate OK")
end

print("RBC Auto Rejoin checks passed")
`,"RBCRejoin",true);
    await test();
} finally {vm.destroy()}
