// Regression coverage for three client runtime failures:
// 1. initial Switch callback resolving its tracking helper;
// 2. GUI Destroying racing with explicit Destroy;
// 3. unknown buff icons creating nil table keys.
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

const registry=section("local S = (function()\n\tlocal function copy(t)","local Typography =");
const bridge=section("local Bridge = (function()","local Editors = (function()");
const trackPrecise=callback('farmFolder.AddSwitch("Track Precise", ');
const trackMobs=callback('rbcFolder.AddSwitch("Track Mobs", ');
const attachGuiDestroy=callback("local function attachGuiDestroy");
const destroyMethod=callback("function w:Destroy()");
const buffTracking=section("-- BEGIN BUFF TRACKING","-- END BUFF TRACKING");
const localFXTracking=section("-- BEGIN LOCAL FX TRACKING","-- END LOCAL FX TRACKING");

const vm=await LuauState.createAsync({});
try {
    vm.loadstring(source,"CompileOnly",true);
    const test=vm.loadstring(String.raw`
local warn = function() end
${registry}
${bridge}

do
	local state = {}
	${localFXTracking}
	assert(type(state.syncLocalFXTracking) == "function", "tracking helper is published on state")
	local calls = 0
	state.syncLocalFXTracking = function()
		calls += 1
		return true
	end
	local ui = { Notify = function() end }
	local sourceAutofarm = { trackprecise = true }
	local sourceRbc = { trackmobs = true }
	local config = { autofarm = sourceAutofarm, rbc = sourceRbc }
	local api = Bridge({ SettingsRegistry = S.Registry, AssetProvider = { new = function() return {} end } },
		{ config = config, save = function() end }, {}, {})
	local folder = api.AddTab("Runtime").AddFolder("Tracking")
	local precise = folder.AddSwitch("Track Precise", ${trackPrecise}, "autofarm", "trackprecise", { Hook = true })
	local mobs = folder.AddSwitch("Track Mobs", ${trackMobs}, "rbc", "trackmobs", { Hook = true })
	assert(calls == 2, "initial true switches must invoke their callbacks")
	assert(precise.Get() == true and mobs.Get() == true)
	precise.Set(false)
	assert(calls == 3, "explicit switch update keeps invoking the callback")
	print("Initial Track Precise/Track Mobs callbacks OK")
end

do
	${attachGuiDestroy}
	local function newGui()
		local gui = {destroyed = 0, destroying = false, handlers = {}}
		gui.Destroying = { Once = function(_, fn) table.insert(gui.handlers, fn) end }
		function gui:Destroy()
			if gui.destroying then error("The Parent property of Container.ScreenGui is locked") end
			gui.destroying = true
			gui.destroyed += 1
			local handlers = gui.handlers
			gui.handlers = {}
			for _, fn in ipairs(handlers) do fn() end
			gui.destroying = false
		end
		function gui:ExternalDestroy()
			gui.destroying = true
			local handlers = gui.handlers
			gui.handlers = {}
			for _, fn in ipairs(handlers) do fn() end
			gui.destroying = false
		end
		return gui
	end
	local function newWindow(gui)
		local w = {
			gui = gui, connections = {}, running = {}, nodes = {}, tabs = {},
			bindings = {}, keys = {}, dead = false,
			shutdown = function(self) self.shutdownCalls = (self.shutdownCalls or 0) + 1 end,
		}
		${destroyMethod}
		attachGuiDestroy(w, gui)
		return w
	end
	local gui = newGui()
	local w = newWindow(gui)
	w:Destroy()
	assert(w.dead and gui.destroyed == 1 and w.shutdownCalls == 1)
	w:Destroy()
	assert(gui.destroyed == 1 and w.shutdownCalls == 1)
	local externalGui = newGui()
	local externalWindow = newWindow(externalGui)
	externalGui:ExternalDestroy()
	assert(externalWindow.dead and externalWindow.guiDestroying)
	assert(externalGui.destroyed == 0 and externalWindow.shutdownCalls == 1)
	externalWindow:Destroy()
	assert(externalGui.destroyed == 0 and externalWindow.shutdownCalls == 1)
	for i = 1, 10 do
		local g = newGui()
		local win = newWindow(g)
		if i % 2 == 0 then g:ExternalDestroy() else win:Destroy() end
		win:Destroy()
		assert(win.dead and win.shutdownCalls == 1)
	end
	print("Idempotent GUI destroy and reinitialization OK")
end

do
	local function signal()
		local callbacks = {}
		return {
			Connect = function(_, fn)
				callbacks[fn] = true
				return { Disconnect = function() callbacks[fn] = nil end }
			end,
			fire = function(_, ...)
				for fn in pairs(table.clone(callbacks)) do fn(...) end
			end,
		}
	end
	local function buffChild(image, text, color)
		local bg = {
			Icon = { Image = image },
			Text = { Text = text },
			Bar = { BackgroundColor3 = color, Size = { Y = { Scale = 0.5 } } },
		}
		function bg:FindFirstChild(name)
			if name == "Icon" then return self.Icon end
			if name == "Text" then return rawget(self,"Text") end
			if name == "Bar" then return rawget(self,"Bar") end
			return nil
		end
		local child = { BG = bg }
		function child:FindFirstChild(name)
			return name == "BG" and self.BG or nil
		end
		return child
	end
	local grid = { Name = "TileGrid", AbsolutePosition = { Y = 0 }, children = {} }
	grid.ChildAdded, grid.ChildRemoved = signal(), signal()
	function grid:GetChildren() return table.clone(self.children) end
	local initialBlueUnknown = buffChild("rbxassetid://999999999", "x2", "231,248,255")
	local initialYellowUnknown = buffChild("rbxassetid://999999998", "x2", "255,228,81")
	local initialField = buffChild("rbxassetid://2908769047", "x2", "255,228,81")
	local initialWind = buffChild("http://www.roblox.com/asset/?id=2908769047", "x3", "231,248,255")
	local initialNil = buffChild(nil, "x1", "231,248,255")
	local initialMaterial = buffChild("rbxassetid://2495936060", nil, nil)
	initialMaterial.BG.Text, initialMaterial.BG.Bar = nil, nil
	local initialBuffKey = buffChild("rbxassetid://1442863423", "x2", nil)
	initialBuffKey.BG.Bar = nil
	local initialNectar = buffChild("rbxassetid://8137322789", nil, "231,248,255")
	initialNectar.BG.Text = nil
	grid.children = {
		initialBlueUnknown, initialYellowUnknown, initialField, initialWind, initialNil,
		initialMaterial, initialBuffKey, initialNectar,
	}
	local localPlayer = { PlayerGui = { ScreenGui = { GetChildren = function() return { grid } end } } }
	local connections = { list = {}, Add = function(self, id, connection) self.list[id] = connection end }
	local Color3 = { fromRGB = function(r, g, b) return r .. "," .. g .. "," .. b end }
	local state = {}
	local buffs = {}
	${buffTracking}
	assert(connections.list.boosts and connections.list.boosts2, "both buff handlers are connected")
	assert(buffs.Fields["Dandelion Field"] and buffs.Fields["Dandelion Field"].Text == initialField.BG.Text)
	assert(buffs.Winds["Dandelion Field"] == 3)
	assert(next(buffs.Fields) and next(buffs.Winds))
	assert(buffs.Materials.BlueExtract == true, "initial material buff without Text or Bar")
	assert(buffs.Graph.blueboost == initialBuffKey.BG.Text, "initial graph buff without Bar")
	assert(buffs.Nectar.Comforting == initialNectar.BG.Bar, "initial nectar buff without Text")
	grid.ChildRemoved:fire(initialMaterial)
	grid.ChildRemoved:fire(initialBuffKey)
	grid.ChildRemoved:fire(initialNectar)
	assert(buffs.Materials.BlueExtract == nil and buffs.Graph.blueboost == nil and buffs.Nectar.Comforting == nil)
	grid.ChildRemoved:fire(initialBlueUnknown)
	grid.ChildRemoved:fire(initialYellowUnknown)
	assert(buffs.Winds["Dandelion Field"] == 3 and buffs.Fields["Dandelion Field"])
	local addedUnknown = buffChild("rbxassetid://777777777", "x9", "231,248,255")
	grid.ChildAdded:fire(addedUnknown)
	local addedField = buffChild("rbxassetid://2908769405", "x4", "255,228,81")
	grid.ChildAdded:fire(addedField)
	local addedWind = buffChild("http://www.roblox.com/asset/?id=2908769405", "x5", "231,248,255")
	grid.ChildAdded:fire(addedWind)
	local addedNil = buffChild(nil, "x1", "255,228,81")
	grid.ChildAdded:fire(addedNil)
	local noBar = buffChild("rbxassetid://2908769124", "x1", "255,228,81")
	noBar.BG.Bar = nil
	grid.ChildAdded:fire(noBar)
	grid.ChildRemoved:fire(noBar)
	local noText = buffChild("rbxassetid://2908769124", "x1", "255,228,81")
	noText.BG.Text = nil
	grid.ChildAdded:fire(noText)
	grid.ChildRemoved:fire(noText)
	assert(buffs.Fields["Mushroom Field"] == nil, "field buff without Text or Bar is skipped")
	assert(buffs.Fields["Sunflower Field"] and buffs.Fields["Sunflower Field"].Text == addedField.BG.Text)
	assert(buffs.Winds["Sunflower Field"] == 5)
	grid.ChildRemoved:fire(addedUnknown)
	grid.ChildRemoved:fire(addedNil)
	assert(buffs.Fields["Sunflower Field"] and buffs.Winds["Sunflower Field"])
	grid.ChildRemoved:fire(addedField)
	grid.ChildRemoved:fire(addedWind)
	assert(buffs.Fields["Sunflower Field"] == nil and buffs.Winds["Sunflower Field"] == nil)
	grid.ChildRemoved:fire(initialField)
	grid.ChildRemoved:fire(initialWind)
	assert(buffs.Fields["Dandelion Field"] == nil and buffs.Winds["Dandelion Field"] == nil)
	local materialOnly = buffChild("rbxassetid://2495936060", nil, nil)
	materialOnly.BG.Text, materialOnly.BG.Bar = nil, nil
	grid.ChildAdded:fire(materialOnly)
	assert(buffs.Materials.BlueExtract == true, "material buff without Text or Bar")
	grid.ChildRemoved:fire(materialOnly)
	assert(buffs.Materials.BlueExtract == nil, "material buff removal")
	local buffKeyOnly = buffChild("rbxassetid://1442863423", "x2", nil)
	buffKeyOnly.BG.Bar = nil
	grid.ChildAdded:fire(buffKeyOnly)
	assert(buffs.Graph.blueboost == buffKeyOnly.BG.Text, "graph buff without Bar")
	grid.ChildRemoved:fire(buffKeyOnly)
	assert(buffs.Graph.blueboost == nil, "graph buff removal")
	local nectarOnly = buffChild("rbxassetid://8137322789", nil, "231,248,255")
	nectarOnly.BG.Text = nil
	grid.ChildAdded:fire(nectarOnly)
	assert(buffs.Nectar.Comforting == nectarOnly.BG.Bar, "nectar buff without Text")
	grid.ChildRemoved:fire(nectarOnly)
	assert(buffs.Nectar.Comforting == nil, "nectar buff removal")
	local simpleOnly = buffChild("rbxassetid://15943639398", nil, nil)
	simpleOnly.BG.Text, simpleOnly.BG.Bar = nil, nil
	grid.ChildAdded:fire(simpleOnly)
	assert(buffs["Sticker Stacker"] == true, "boolean buff without Text or Bar")
	grid.ChildRemoved:fire(simpleOnly)
	assert(buffs["Sticker Stacker"] == nil, "boolean buff removal")
	local tidalOnly = buffChild("rbxassetid://7052520309", "50%", nil)
	tidalOnly.BG.Bar = nil
	grid.ChildAdded:fire(tidalOnly)
	assert(buffs["Tidal Surge"] == true, "text-only Tidal Surge")
	local blessing=buffChild("7052520309","x3",nil)
	grid.ChildAdded:fire(blessing)
	grid.ChildRemoved:fire(tidalOnly)
	assert(buffs.Graph.tideblessing==blessing.BG.Text and not buffs["Tidal Surge"])
	grid.ChildRemoved:fire(blessing)
	assert(buffs["Tidal Surge"] == nil, "Tidal Surge removal")
	local precisionPartial = buffChild("rbxassetid://8172818074", "x5", nil)
	precisionPartial.BG.Bar = nil
	grid.ChildAdded:fire(precisionPartial)
	grid.ChildRemoved:fire(precisionPartial)
	assert(buffs.Precision == nil, "partial table buff skipped")
	local precisionFull = buffChild("rbxassetid://8172818074", "x5", "255,228,81")
	grid.ChildAdded:fire(precisionFull)
	assert(buffs.Precision and buffs.Precision.Text == precisionFull.BG.Text, "full table buff")
	local refreshed = buffChild("rbxassetid://8172818074", "x10", "255,228,81")
	grid.ChildAdded:fire(refreshed)
	grid.ChildRemoved:fire(precisionFull)
	assert(buffs.Precision.Text == refreshed.BG.Text)
	grid.ChildRemoved:fire(refreshed)
	assert(buffs.Precision == nil, "table buff removal")
	-- Missing Roblox children throw on direct indexing. Plain tables mask this.
	local red = buffChild("rbxassetid://1442859163","x7",nil)
	red.BG.Bar=nil
	setmetatable(red.BG,{__index=function(_,k) error("missing child "..k) end})
	grid.ChildAdded:fire(red)
	assert(buffs.Graph.redboost.Text=="x7")
	local full = buffChild("rbxassetid://1442859163","x10",nil)
	grid.ChildAdded:fire(full)
	grid.ChildRemoved:fire(red)
	assert(buffs.Graph.redboost==full.BG.Text)
	grid.ChildRemoved:fire(full)
	assert(not buffs.Graph.redboost)
	for _,case in ipairs({
		{"1472256444",function() return buffs.BabyLove end},
		{"1472425802",function() return buffs.Bear end},
		{"8083443467",function() return buffs.Balloon end},
		{"8137322789",function() return buffs.Nectar.Comforting end},
		{"2908769047",function() return buffs.Fields["Dandelion Field"] end},
	}) do
		local first=buffChild(case[1],"x1","255,228,81")
		local last=buffChild(case[1],"x2","255,228,81")
		grid.ChildAdded:fire(first)
		grid.ChildAdded:fire(last)
		local active=case[2]()
		grid.ChildRemoved:fire(first)
		assert(active and case[2]()==active,case[1])
		grid.ChildRemoved:fire(last)
		assert(not case[2](),case[1])
	end
	print("Unknown, normalized and removed buff icons OK")
end

print("Runtime regression checks passed")
`,"RuntimeFixes",true);
    await test();
} finally {vm.destroy()}

if (/mountRetro|retroOwner|retroRequested|autoRetro|hideRetro|retroItems|Retro Swarm Boosts/.test(source)) throw Error("Removed Retro automation is present");
