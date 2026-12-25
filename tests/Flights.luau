-- Run the output of python tests/Flights.py in Studio Edit. All motion is simulated.
local zones={}
for _,zone in workspace.FlowerZones:GetChildren() do
	if not zone.Name:find("Brick") and zone.Name~="Ant Field" and zone.Name~="Hub Field" then
		availableFields[zone.Name]=true
		table.insert(zones,zone)
	end
end
assert(#zones==17)
local grid=0
for _,zone in zones do
	for x=-4,4 do
		for z=-4,4 do
			local p=zone.CFrame:PointToWorldSpace(Vector3.new(zone.Size.X*x*.12,5,zone.Size.Z*z*.12))
			assert(state.sporeField(p)==zone,zone.Name)
			grid+=1
		end
	end
end
local now,launch=0,nil
local session={root={},serial=0,feed={snapshot=function()return {state="Running"}end}}
local pf=PuffForecast({world=function()return {},session end},state,function()return now end,function(f)
	launch=f
	return {Disconnect=function() end}
end)
local n=0
for _,source in zones do
	for _,dest in zones do
		local a=source.Position+Vector3.yAxis*5
		local b=dest.Position+Vector3.yAxis*5
		launch(a,b,state.sporeField(b)~=nil)
		local _,p,due,expires=pf.choose(a)
		assert(p==b and state.sporeField(p)==dest,dest.Name)
		assert(math.abs(due-now-math.max(0.75,(a-b).Magnitude^0.7/6+0.5))<0.001)
		now=expires+1
		assert(not select(2,pf.choose(a)))
		n+=1
	end
end
pf.close()
local path=require(game.ReplicatedStorage.LobPath)
local live=LobTracker(path,state.lobNames)
state.lobs=live
state.checkFarmPass=function()end
state.outsideLineup=function()return false end
local zone=workspace.FlowerZones["Pepper Patch"]
local start=zone.Position+Vector3.yAxis*3
local function spawn(id,icon,tint)
	return live.observe({ID=id,Start=start,Goal=start+zone.CFrame.RightVector*28,FloorY=start.Y-3,
		StartTime=now,Icon="rbxassetid://"..icon,IconColor=tint},now)
end
local seen={}
for _,icon in {2000457501,1442859163,3877732821,1442700745,1629649299,4519549299,177997841,1472135114,6087969886,1874564120,1442725244,1442764904} do
	for _,tint in {Color3.fromRGB(90,90,90),Color3.new(1,0,0),Color3.new(0,0,1)} do
		local item=spawn(icon,icon,tint)
		if item then seen[item.name]=true end
		live.clear()
	end
end
for _,name in state.lobNames do assert(seen[name],name) end
local af={enabled=true,farmlobs=true,lobRanks={Focus=1,Inspire=2},prioritytokens={},abilityRanks={Inspire=1}}
local detected={fastlobtween=true,fastloballowed={Focus=true}}
local cfg={autofarm=af,detected=detected}
local root={Position=start,CFrame=CFrame.new(start),Parent=true}
local target,playing
local hum={WalkSpeed=24,Health=100,Parent=true,MoveTo=function(_,p) target=p end}
local tween={Create=function(_,_,info,props)
	return {Play=function()playing=true target=props.CFrame.Position end,Cancel=function()playing=false end}
end}
local caught=0
local run={Heartbeat={Wait=function()
	now+=1/60
	local d=target-root.Position
	if d.Magnitude>0 then root.Position+=d.Unit*math.min(d.Magnitude,(playing and 400 or hum.WalkSpeed)/60) end
	for id,it in live.live do
		local t=now-it.start
		if path.CanCatchAt(it.flight,t) and path.Touches(root.Position,path.CatchSpotAt(it.flight,t),path.Reach()^2) then
			live.observe({Caught=id},now)
			caught+=1
		end
	end
	return true
end}}
local player={Character={HumanoidRootPart=root,Humanoid=hum,FindFirstChild=function(self,k) return self[k] end}}
local choose=setup({GetServerTimeNow=function()return now end},run,tween,player,cfg,zone)
state.walkOwned=function() return state.lobMove~=nil end
state.beginMotion=function()
	local cleanup={}
	return {current=function()return true end,scope={add=function(k,fn)cleanup[k]=fn return true end},
		close=function()for _,fn in cleanup do fn() end end}
end
local focus=spawn(1,1629649299)
local inspire=spawn(2,2000457501)
assert(not choose({rbc=true}) and not choose({range=1,origin=start}))
af.prioritytokens.Inspire=true
while not choose({}) and now<inspire.deadline do now+=1/60 end
assert(select(2,choose({}))==inspire and not inspire.fast and inspire.starRank==1)
live.observe({Caught=1},now)
state.collectLob(inspire,{})
assert(caught==1 and not playing,"walk")
root.Position=start
focus=spawn(3,1629649299)
assert(not choose({}) and not state.walkOwned())
while not choose({}) and now<focus.deadline do now+=1/60 end
assert(select(2,choose({}))==focus and focus.fast)
state.collectLob(focus,{})
assert(caught==2 and not playing and not state.lobMove,"tween")
local net=game.ReplicatedStorage.Shared.Network
assert(net.Events.LocalFX:IsA("RemoteEvent"))
local codec=require(net.RemotePayloadCodec)
local receive=receiver(codec,cfg)
local destination
state.puffSporeEffect=function(data) destination=state.sporeField(data.End) end
state.observeLob=function(data) live.observe(data,now) end
local msg={ID=7,Start=start,Goal=start+zone.CFrame.RightVector*28,StartTime=now,FloorY=start.Y-3,Icon="rbxassetid://2000457501"}
receive(codec.PackArgs("__Batch",{{"PuffshroomSporeThrow",{Start=start,End=start}},{"Lob",msg}}))
assert(destination==zone and live.live[7].name=="Inspire")
receive("Lob",{Caught=7})
assert(not live.live[7])
af.lobRanks,af.prioritytokens={},{}
spawn(8,1629649299)
local last=spawn(9,2000457501)
while not choose({}) and now<last.deadline do now+=1/60 end
assert(select(2,choose({})).name=="Inspire")
now+=20
assert(not choose({}) and next(live.live)==nil)
return string.format("%d grid points, %d routes, %d Lob types, %d simulated catches",grid,n,#state.lobNames,caught)
