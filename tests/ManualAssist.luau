-- tests/services.py prepends the production KartaUI HUD, Boost installer and
-- Scorch Analytics with the same mock field and fake clock as the other specs.
local adapter = {
-- ASSIST ENTRY
}
local createOverlay, overlay = w.CreateOverlay, nil
function w:CreateOverlay(options)
    local result = createOverlay(self,options)
    if options.Id == "boost.redAssist" then
        assert(not overlay)
        overlay = result
    end
    return result
end
env.assist = adapter.assist
local ability = signal()
env.signal = function(name)
    assert(name == "PlayerAbilityEvent")
    return ability
end
env.dispatch = function(fn,payload) fn(payload) end
env.percent = function()
    local stats = localPlayer.CoreStats
    return 100 * stats.Pollen.Value / stats.Capacity.Value
end
local used = 0
env.use = function() used += 1 end
local ping = 0.045
function localPlayer:GetNetworkPing() return ping end
local human = {Health=100}
local function actor()
    return {FindFirstChild=child, HumanoidRootPart=part("Root",0),
        FindFirstChildOfClass=function(_,name) assert(name == "Humanoid") return human end}
end
localPlayer.Character = actor()
localPlayer.CoreStats.Pollen.Value = 20
state.farmEpoch = 5
state.rbc = {frame={Visible=false,Parent=true},challenge={Visible=false,Parent=true,Position={X={Scale=0}}}}
state.precise = true
tracked.planters = {}
local stacks = 9
function state.precisionSnapshot() return {stacks=stacks,remaining=30} end
local marks = {}
for i=1,3 do
    marks[i]={FindFirstChild=child,Base=part("Base",i),
        Sign={FindFirstChild=child,FrontDecal={Texture="8173559749"}}}
end
workspace.Stations=folder(marks)
workspace.CurrentCamera=folder({})
workspace.CurrentCamera.DupedTokens=folder({})
local charges=tile("5101327864","17/30")
state.passivesgrid=folder({tile("2594637519","23/25"),charges})
local function star(value)
    buffs["Scorching Star Aura"] = value and {Text=value}
end
local function fire(action) ability.fn({["X-Flame"]={Action=action}}) end
local function tick(dt)
    now += dt or 0.41
    assert(heartbeat.fn)
    heartbeat.fn(dt or 0.41)
    assert(not api.boost.updateError)
end
local function text()
    local result = {}
    local function collect(n)
        if n.Text then table.insert(result,n.Text) end
        for _,c in n.children do collect(c) end
    end
    collect(overlay.live)
    return table.concat(result," | ")
end
local function expect(s)
    local actual = text()
    assert(string.find(actual,s,1,true),s.." missing in: "..actual)
end
local function fresh()
    tick()
    assert(not api.boost.assistError)
end

-- A stale saved value must not arm any observer or change the helper settings.
store.prefs.boostHelperV1 = {enabled=false,redAssist=true,pink=false,tracker=false}
install(api,env)
api.boost.start()
api.BoostPage(w,{host=gui,width=720})
local toggle = assert(controls["Red Manual Assist"])
local lastReport
function api.ShowScheduler(rows,title)
    assert(title=="Red Manual Assist")
    lastReport=rows
end
buttons["Assist Report"]()
assert(lastReport[1][2]=="Выключено")
assert(not heartbeat.fn and not ability.fn)
local before = writes
toggle(true)
local hb = heartbeat.fn
assert(hb and #w.hudLayer.children == 14)
local panel = overlay.frame
assert(panel.Visible and panel.Name=="boost.redAssist")
fresh()
expect("Подними Precision")
expect("Bag 20%")
assert(ability.fn and writes==before and not api.boostPanels.scorch.visible)
stacks=10
marks[3].Base.Position.X=9
fresh()
expect("пересечение 3 марок")
marks[3].Base.Position.X=2
charges.BG.Text.Text="14/30"
fresh()
expect("Собирай Red Boost")
charges.BG.Text.Text="17/30"
fresh()
expect("Жду данных")
for _=1,30 do fresh() end
expect("Совмести X-Flame")
fire("Use")
fresh()
expect("Окно X-Flame открыто")
for _=1,30 do fresh() end
expect("Совмести X-Flame")
local late
env.dispatch=function(fn,payload) late=function() fn(payload) end end
fire("Use")
env.dispatch=function(fn,payload) fn(payload) end
fire("Remove")
late()
fresh()
expect("Совмести X-Flame")
star("x149")
fresh()
expect("ScorchGrowth")
expect("Scorch ×149")
star("×150")
fresh()
expect("ScorchHarvest")
expect("Собери доступные цели")
star("100")
fresh()
expect("Не удалось прочитать")
star("6.2k")
fresh()
expect("ScorchHarvest")
localPlayer.CoreStats.Pollen.Value=96
fresh()
expect("Освободи рюкзак")
localPlayer.CoreStats.Pollen.Value=70
fresh()
expect("до 60%")
state.farmEpoch+=1
fresh()
expect("ScorchHarvest")
star(nil)
fresh()
expect("Проверяю окончание")
star("x150")
fresh()
expect("ScorchHarvest")
star(nil)
for _=1,3 do fresh() end
expect("Звезда закончилась")
localPlayer.CoreStats.Pollen.Value=97
fresh()
expect("Convert")
fire("Use")
local previousField=ability.fn
field.Name="Rose Field"
localPlayer.CoreStats.Pollen.Value=70
fresh()
expect("Rose Field")
expect("Lineup")
expect("Жду данных")
assert(previousField~=ability.fn)
previousField({["X-Flame"]={Action="Use"}})
fresh()
expect("Жду данных")
fire("Use")
state.farmEpoch+=1
fresh()
expect("Жду данных")
state.convertRun={}
fresh()
expect("Идёт конвертация")
local inPause=ability.fn
fresh()
assert(ability.fn==inPause)
state.convertRun=nil
state.rbc.challenge.Visible=true
fresh()
expect("Robo Bear Challenge")
state.rbc.challenge.Visible=false
tracked.planters[1]={field=field.Name,percent={Parent=true}}
fresh()
expect("есть плантер")
tracked.planters[1].percent.Parent=nil
fresh()
expect("Lineup")
ping=0.31
for _=1,3 do fresh() end
expect("Пинг выше")
ping=0.025
for _=1,3 do fresh() end
expect("Lineup")
local old = ability.fn
state.boostsgrid.Visible=false
fresh()
expect("Не видна панель")
state.boostsgrid.Visible=true
human.Health=0
fresh()
expect("Жду появления персонажа")
human.Health=100
localPlayer.Character=actor()
fresh()
assert(ability.fn and ability.fn~=old)
old({["X-Flame"]={Action="Use"}})
fresh()
expect("Жду данных")
local read = analytics.read
analytics.read=function() error("simulated sampler error") end
tick()
expect("Данные кадра недоступны")
assert(api.boost.assistError)
buttons["Assist Report"]()
assert(lastReport[2][2]:find("ошибки 1") and lastReport[4][2]:find("simulated sampler error"))
assert(lastReport[5][1]=="Последние изменения")
analytics.read=read
fresh()
assert(w:ConfigurePositions())
assert(panel.Visible and overlay.preview.Visible and not overlay.live.Visible)
tick()
w:FinishPositions(false)
fresh()
assert(not analytics.session and not analytics.saved and #report.stars==0 and used==0 and writes==before)
local afterEdit=#w.hudLayer.children
toggle(false)
assert(not panel.Visible and not heartbeat.fn and not ability.fn)
old({["X-Flame"]={Action="Use"}})
toggle(true)
fresh()
assert(#w.hudLayer.children==afterEdit and panel.Visible)
expect("Жду данных")
buttons["Assist Report"]()
assert(lastReport[2][2]:find("ошибки 0") and lastReport[3][2]:find("12 с"))
for _=1,50 do
    local stale=ability.fn
    toggle(false)
    assert(not heartbeat.fn and not ability.fn and not panel.Visible)
    toggle(true)
    fresh()
    stale({["X-Flame"]={Action="Use"}})
    fresh()
    expect("Жду данных")
end
assert(#w.hudLayer.children==afterEdit and used==0 and writes==before)
env.signal=function() return nil end
for _=1,3 do fresh() end
assert(not ability.fn)
buttons["Assist Report"]()
assert(lastReport[3][2]=="Источник недоступен")
env.signal=function() return ability end
for _=1,3 do fresh() end
assert(ability.fn)
local shared = heartbeat.fn
controls["Enable Boost Helper"](true)
assert(heartbeat.fn == shared)
controls["Enable Boost Helper"](false)
assert(heartbeat.fn == shared)
assert(store.prefs.boostHelperV1.redAssist == nil and not store.prefs.boostHelperV1.enabled)
w.dead=true
w:shutdown()
assert(not heartbeat.fn and not ability.fn and not analytics.session and #report.stars==0 and used==0)
print("Manual Assist: real embedded planner, live HUD, isolation, expiry, conflicts and cleanup passed")
