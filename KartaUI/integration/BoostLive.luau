-- Read-only field preview. No simulated events or consumable adapter.
local player=game:GetService("Players").LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local storage=game:GetService("ReplicatedStorage")
for _,name in {"KartaBoostPreview","KartaBoostLive"} do
	local old=pg:FindFirstChild(name)
	if old then old:Destroy() end
end
local gui=Instance.new("ScreenGui")
gui.Name="KartaBoostLive"
gui.ResetOnSpawn=false
gui.ScreenInsets=Enum.ScreenInsets.None
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.DisplayOrder=50
gui.Parent=pg
local function signal(name)
	local events=storage:FindFirstChild("Events")
	local event=events and events:FindFirstChild(name)
	if not event then
		local shared=storage:FindFirstChild("Shared")
		local network=shared and shared:FindFirstChild("Network")
		local folder=network and network:FindFirstChild("Events")
		event=folder and folder:FindFirstChild(name)
	end
	if event and (event:IsA("RemoteEvent") or event:IsA("UnreliableRemoteEvent")) then return event.OnClientEvent end
end
local function start()
	local shared=storage:FindFirstChild("Shared")
	local network=shared and shared:FindFirstChild("Network")
	local codec
	local function dispatch(fn,...)
		if select("#",...)==1 and network then
			if codec==nil then
				local module=network:FindFirstChild("RemotePayloadCodec")
				codec=false
				if module then
					local ok,value=pcall(require,module)
					if ok and type(value)=="table" and value.IsPacket and value.UnpackArgs then codec=value end
				end
			end
			if codec and codec.IsPacket(...) then
				local args=codec.UnpackArgs(...)
				return fn(table.unpack(args,1,args.n))
			end
		end
		return fn(...)
	end
	local settings={enabled=true,tokens=true,tracker=false,buffs=false,smile=false,cards=false,
		tokenField=false,field=false,pink=true,notifications=false,
		tokenFocus=true,tokenMelody=true,tokenInferno=true}
	local store={prefs={boostHelperV1=settings},queue=function() end}
	local api={env={store=store}}
	Host(api,{})
	Boost(api,{
		extras=Extra,world=workspace,playerGui=pg,heartbeat=RunService.Heartbeat,clock=os.clock,
		camera=function() return workspace.CurrentCamera end,
		position=function()
			local character=player.Character
			local root=character and character:FindFirstChild("HumanoidRootPart")
			return root and root.Position
		end,
		fieldAt=function() return nil end,
		time=function(dupe)
			if not dupe then return workspace:GetServerTimeNow() end
			local server=workspace:FindFirstChild("ServerTime")
			return server and server.Value
		end,
		signal=signal,dispatch=dispatch,
	})
	local pages={{name="Boost",sections={{name="Overlay",build=function() end}}}}
	local w=UI:CreateApp({ScreenGui=gui,Theme="Amethyst",Pages=pages,UseBlur=false})
	api.window=w
	w.root.Parent.Visible=false
	api.boost.start()
	local menu=w:box(gui,0,0,106,32)
	menu.Position=UDim2.new(1,-118,0,64)
	menu.ZIndex=8
	w:Action(menu,"Exit overlay",0,0,106,function() w:Destroy() end,false,32)
	return gui
end
local ok,result=xpcall(start,debug.traceback)
if not ok then gui:Destroy() error(result,0) end
return result
