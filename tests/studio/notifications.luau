-- Studio Play preview with a KartaUI test window. No gameplay services.
return function(w)
	local function sample()
		w:Notify("Flow State","Select rollable slots in Hive first.")
	end
	local function long()
		w:Notify("Auto Mutations","Select an occupied slot in Hive, then choose a target and minimum bonus in Configure Mutations.")
	end
	local x=math.floor((w.W-348)/2)
	w:Action(w.root,"Flow State",x,202,168,sample,true)
	w:Action(w.root,"Auto Mutations",x+180,202,168,long)
	sample()
end
