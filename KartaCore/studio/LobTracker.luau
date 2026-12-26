-- Event-driven trajectory and priority selection. The caller owns movement.
return function(path,names)
	local defaults={}
	for i,name in ipairs(names or {}) do defaults[name]=i end
	local icons={
		["2000457501"]="Inspire", ["1442859163"]="Red Boost", ["3877732821"]="White Boost",
		["1442700745"]="Rage", ["1629649299"]="Focus", ["4519549299"]="Inferno",
		["177997841"]="Glob", ["1952683491"]="Honey Gift", ["1472135114"]="Honey Gift", ["6087969886"]="Snowflake",
	}
	local function identify(data)
		local id=tostring(data.Icon):match("%d+")
		if id=="1442725244" or id=="1442764904" then
			local tint=data.IconColor
			if typeof(tint)~="Color3" then return end
			local kind=tint.R>tint.B+0.25 and "Red" or tint.B>tint.R+0.25 and "Blue" or "Buzz"
			return kind.." Bomb"..(id=="1442764904" and "+" or "")
		end
		if id=="1874564120" and typeof(data.IconColor)=="Color3" then
			local c=data.IconColor
			if math.abs(c.R-90/255)<0.02 and math.abs(c.G-c.R)<0.02 and math.abs(c.B-c.R)<0.02 then return "Colorless Pulse" end
		end
		return icons[id]
	end
	local function finite(n) return type(n)=="number" and n==n and math.abs(n)<math.huge end
	local function vector(v) return typeof(v)=="Vector3" and finite(v.X) and finite(v.Y) and finite(v.Z) end
	local live={}
	local function observe(data,now)
		if type(data)~="table" then return end
		local id=data.Caught or data.Bounce or data.ID
		if not finite(id) and type(id)~="string" then return end
		if data.Caught then live[id]=nil return end
		local start=data.StartTime or now
		if not finite(start) or start>now+2 then return end
		local previous=live[id]
		if previous and start<=previous.start then return end
		local name,flight
		if data.Bounce then
			if not previous or not vector(data.Pos) or not vector(data.Velocity) or not finite(data.Gravity) or data.Gravity<=0 then return end
			name=previous.name
			flight=path.MakeFrom(data.Pos,data.Velocity,data.Gravity,previous.flight.FloorY,previous.flight.TopY)
		else
			name=identify(data)
			if not name or not vector(data.Start) or not vector(data.Goal) then return end
			for _,key in ipairs({"TopY","FloorY","PeakHeight","FlightTime"}) do
				if data[key]~=nil and not finite(data[key]) then return end
			end
			if data.FlightTime and data.FlightTime<=0 then return end
			flight=path.Make(data.Start,data.Goal,data.FloorY or data.Start.Y-3,data.TopY,data.PeakHeight,data.FlightTime)
		end
		if not finite(flight.TimeFloor) or flight.TimeFloor<=flight.TimeUp or flight.TimeFloor>15 or start+flight.TimeFloor<=now then return end
		local item={id=id,name=name,start=start,flight=flight,deadline=start+flight.TimeFloor}
		live[id]=item
		return item
	end
	local function fast(name,detected)
		return detected.fastlobtween and detected.fastloballowed and detected.fastloballowed[name]==true
	end
	local function selectLob(now,root,speed,af,detected,allowed,pingLead,fastWindow)
		local best,bestTier,bestDeadline,bestBoost,bestOrder,bestTime
		local reach=math.max(0,path.Reach()-1)
		for id,item in pairs(live) do
			if now>=item.deadline then live[id]=nil continue end
			local name=item.name
			if name=="Honey Gift" and af.ignorehoneytokens then continue end
			local key=name=="Honey Gift" and "Honey" or name
			local loot=key=="Honey" or key=="Snowflake"
			local stars=if loot then af.lootTokens else af.prioritytokens
			local order=if loot then af.lootRanks else af.abilityRanks
			local boost=stars and stars[key] and (order and order[key] or 256) or 512
			local rank=(af.lobRanks and af.lobRanks[name]) or (256+(defaults[name] or 999))
			local flight=item.flight
			local elapsed=now-item.start
			local useFast=fast(name,detected)
			if fastWindow and not useFast then continue end
			local velocity=useFast and 400 or speed
			if velocity<=0 then continue end
			-- Prefer the latest catchable point before the Lob lands.
			-- A Lob that is caught while still high in its arc is not
			-- actually inside the catch volume; standing at the
			-- landing point (near TimeFloor) is what registers it.
			local first=math.max(flight.TimeUp+0.001,elapsed+0.05)
			local last=flight.TimeFloor-0.045
			if first>last then continue end
			local chosen,chosenT,departAt
			for step=0,12 do
				local t=last-(last-first)*step/12
				if not path.CanCatchAt(flight,t) then continue end
				local point=path.CatchSpotAt(flight,t)
				if not allowed(point) then continue end
				local ballY
				if type(path.PositionAt)=="function" then
					local ball=path.PositionAt(flight,t)
					if typeof(ball)=="Vector3" then ballY=ball.Y end
				end
				local vertical=ballY and math.abs(ballY-point.Y) or 0
				local remaining=t-elapsed-(useFast and pingLead or 0.04)
				if remaining<0 then continue end
				local shortfall=math.max(0,(root-point).Magnitude-velocity*remaining)
				if shortfall*shortfall+vertical*vertical>reach*reach then continue end
				if fastWindow then
					-- Ant only. Leave at the latest safe instant, reserving at least
					-- the selector's 50 ms lookahead plus one 30 Hz frame.
					local at=item.start+t
					departAt=at-math.max(0.05,(root-point).Magnitude/velocity+pingLead)-1/30
					if now+0.12<departAt then break end
					if not fastWindow(point,departAt,at) then continue end
					if now<departAt then break end
				end
				chosen,chosenT=point,t
				break
			end
			if not chosen then continue end
			local at=item.start+chosenT
			-- Re-evaluate from the current root before ranking. A future
			-- high-priority Lob must not mask another one due now.
			departAt=departAt or at-(root-chosen).Magnitude/velocity-(useFast and pingLead or 0.04)
			if now+0.12<departAt then continue end
			-- Starred Lobs always jump ahead of ordinary ones. Within a
			-- priority tier, select the one whose catch window closes
			-- first so a cluster can be cleared in order without losing
			-- the later Lobs. Star/lob ranks only break deadline ties.
			local tier=if boost<512 then 0 else 1
			local better=not best
				or tier<bestTier
				or tier==bestTier and item.deadline~=bestDeadline and item.deadline<bestDeadline
				or tier==bestTier and item.deadline==bestDeadline and boost<bestBoost
				or tier==bestTier and item.deadline==bestDeadline and boost==bestBoost
					and (rank<bestOrder or rank==bestOrder and at<bestTime)
			if better then
				best,bestTier,bestDeadline,bestBoost,bestOrder,bestTime=item,tier,item.deadline,boost,rank,at
				item.Position,item.fast=chosen,useFast
				item.catchAt,item.departAt=at,departAt
				item.targetT=chosenT
				item.starRank=if boost<512 then boost else nil
			end
		end
		return best
	end
	return {observe=observe,select=selectLob,fast=fast,live=live,clear=function() table.clear(live) end}
end
