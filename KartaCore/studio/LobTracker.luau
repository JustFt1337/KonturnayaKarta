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
		local previous=live[id]
		if data.Caught then
			if previous then
				previous.caught,previous.by=true,data.By
				live[id]=nil
			end
			return
		end
		local start=data.StartTime or now
		if not finite(start) or start>now+2 or previous and start<=previous.start then return end
		for _,key in ipairs({"TopY","FloorY","GroundBounces"}) do
			if data[key]~=nil and not finite(data[key]) then return end
		end
		local name,flight
		if data.Bounce then
			if not previous or now>=previous.expires or type(path.MakeFrom)~="function"
				or not vector(data.Pos) or not vector(data.Velocity) or not finite(data.Gravity) or data.Gravity<=0 then return end
			name=previous.name
			flight=path.MakeFrom(data.Pos,data.Velocity,data.Gravity,
				data.FloorY or previous.flight.FloorY,data.TopY or previous.flight.TopY)
		else
			name=identify(data)
			if not name or not vector(data.Start) or not vector(data.Goal) then return end
			if data.PeakHeight~=nil and not finite(data.PeakHeight) then return end
			if data.FlightTime~=nil and (not finite(data.FlightTime) or data.FlightTime<=0) then return end
			flight=path.Make(data.Start,data.Goal,data.FloorY or data.Start.Y-3,data.TopY,data.PeakHeight,data.FlightTime)
		end
		if type(flight)~="table" or not finite(flight.TimeUp) or not finite(flight.TimeFloor)
			or flight.TimeFloor<=flight.TimeUp or flight.TimeFloor>15 or start+flight.TimeFloor<=now then return end
		-- A bounce revises the same live Lob. Its motion owner and completion
		-- record outlive the arc, but old aim points and cleanup timers do not.
		local item=data.Bounce and previous or {id=id,name=name,arc=0}
		item.arc+=1
		item.start,item.flight,item.deadline=start,flight,start+flight.TimeFloor
		item.groundBounces=data.GroundBounces or math.max(0,(item.groundBounces or 0)-1)
		item.expires=item.deadline+(item.groundBounces>0 and 0.45 or 0.25)
		item.Position,item.targetT,item.catchAt,item.departAt=nil,nil,nil,nil
		live[id]=item
		return item
	end
	local function fast(name,detected)
		return detected.fastlobtween and detected.fastloballowed and detected.fastloballowed[name]==true
	end
	-- Limit an Ant command to less than the fire radius even if the next
	-- heartbeat is late. Budget its travel at 30 Hz when deciding to depart.
	local antStep=6
	local antSpeed=antStep*30
	local function intercept(item,now,root,speed,useFast,allowed,pingLead,fastWindow,following)
		local flight,elapsed=item.flight,now-item.start
		local velocity=useFast and (fastWindow and antSpeed or 400) or speed
		if velocity<=0 then return end
		local lead=useFast and pingLead or 0.04
		local last=flight.TimeFloor-(useFast and 0.001 or 0.045)
		local first=math.max(flight.TimeUp,elapsed+(useFast and lead or 0.05))
		if following then first=math.min(first,last) end
		if first>last then return end
		-- CatchSpotAt is the game's 3D catch center (TopY+3). The height
		-- of the animated ball above that center is not a second miss distance.
		local reach=path.Reach()
		if useFast then
			-- Predict a meeting time, then refine once for horizontal motion.
			-- Re-evaluate this on every heartbeat while we own the approach.
			for _=1,2 do
				local p=path.CatchSpotAt(flight,first)
				first=math.min(last,math.max(flight.TimeUp,elapsed+lead+(p-root).Magnitude/velocity))
			end
		end
		for step=0,12 do
			local t=useFast and first+(last-first)*step/12 or last-(last-first)*step/12
			if not path.CanCatchAt(flight,t) then continue end
			local point=path.CatchSpotAt(flight,t)
			local distance=(root-point).Magnitude
			local remaining=math.max(0,t-elapsed-lead)
			if distance>velocity*remaining+reach then continue end
			local at=item.start+t
			local departAt=at-distance/velocity-lead
			if fastWindow then departAt=at-math.max(0.05,distance/velocity+lead)-1/30 end
			if not allowed(point) then continue end
			if not following and now+(fastWindow and 0 or 0.12)<departAt then break end
			if fastWindow and not fastWindow(point,departAt,at) then continue end
			return point,t,departAt
		end
	end
	local function selectLob(now,root,speed,af,detected,allowed,pingLead,fastWindow)
		local best,bestTier,bestDeadline,bestBoost,bestOrder,bestTime
		for id,item in pairs(live) do
			if now>=item.deadline then
				if now>=(item.expires or item.deadline) then live[id]=nil end
				continue
			end
			local name=item.name
			if name=="Honey Gift" and af.ignorehoneytokens then continue end
			local key=name=="Honey Gift" and "Honey" or name
			local loot=key=="Honey" or key=="Snowflake"
			local stars=if loot then af.lootTokens else af.prioritytokens
			local order=if loot then af.lootRanks else af.abilityRanks
			local boost=stars and stars[key] and (order and order[key] or 256) or 512
			local rank=(af.lobRanks and af.lobRanks[name]) or (256+(defaults[name] or 999))
			local useFast=fast(name,detected)
			if fastWindow and not useFast then continue end
			local chosen,chosenT,departAt=intercept(item,now,root,speed,useFast,allowed,pingLead,fastWindow)
			if not chosen then continue end
			local at=item.start+chosenT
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
	return {observe=observe,select=selectLob,fast=fast,live=live,intercept=intercept,antStep=antStep,antSpeed=antSpeed,
		clear=function() table.clear(live) end}
end
