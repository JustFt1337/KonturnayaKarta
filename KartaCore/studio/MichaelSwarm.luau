-- Owned Studio client only. Inject LocalFX.OnClientEvent or a controlled signal.
-- This adapter never discovers or intercepts networking in an external game.
local Forecast = require(script.Parent.PuffForecast)
local function bind(tracked, state, signal, clock, step)
	return Forecast(tracked,state,clock,step,function(observe)
		local function decode(name,data)
			if name ~= "PuffshroomSporeThrow" or type(data) ~= "table" then return end
			if typeof(data.Start) == "Vector3" and typeof(data.End) == "Vector3" then
				observe(data.Start,data.End)
			end
		end
		return signal:Connect(function(name,data)
			if name == "__Batch" and type(data) == "table" then
				for _,entry in ipairs(data) do
					if type(entry) == "table" then decode(entry[1],entry[2]) end
				end
			else decode(name,data) end
		end)
	end)
end

-- Pass the normal filtered model selector as actual. Output is a model OR a
-- provisional waypoint with ETA. Never insert synthetic models in Membership.
local function mount(folder, tracked, state, signal, clock, step, actual)
	local settings = {predict=false}
	local current, disposed
	local function reset()
		if current then current.close() current=nil end
	end
	local function enable(on)
		reset()
		settings.predict = not disposed and on == true
		if settings.predict and select(2,tracked.world("puffs")) then
			current = bind(tracked,state,signal,clock,step)
		end
	end
	local button = folder.AddSwitch("Predict Puffshroom Spawns (Experimental)", enable, settings, "predict")
	local function choose(position)
		if disposed then return end
		local model = actual()
		if not settings.predict then return model end
		if not current or not current.running() then enable(true) end
		if current then
			local live,point,due=current.choose(position,model)
			if live or point then return live,point,due end
		end
		return model
	end
	return {choose=choose,button=button,close=function() disposed=true enable(false) end}
end
return {bind=bind,mount=mount}
