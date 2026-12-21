"""Emit an isolated Studio client test of the embedded UI, with no gameplay services."""
from pathlib import Path
import sys

source = (Path(__file__).resolve().parents[2] / "release").read_text("utf8")


def section(start, end):
    i = source.index(start)
    return source[i:source.index(end, i)]


ui = section(
    "local UI = (function()", "return KartaUI\n\nend)()"
) + "return KartaUI\nend)()"
bridge = section("local Bridge = (function()", "return V\n\nend)()") + "return V\nend)()"
pages = section("local KUUserInputService =", "Engine.UIState = KUState")
assert "kuNativeArt" in pages
fixture = '''
local cfg={hive={}}
local ui=Bridge(UI,{config=cfg,save=function()end},Editors,Views)
local hasAnomalies=true
local Anomaly={}
local runeEntries={{ID=3,Field="Bamboo Field",Shape="Test",Cooldown=60,LastUsed=os.time()}}
local function osTime() error("page called the game clock module") end
local combo={index=1,name="Demo",plainName="Demo",display="Test",slots={{index=1,bee="Bear",x=1,y=1,gifted=true}}}
local done={name="Done",index=0,slots=combo.slots,display="Test",plainName="Done"}
local sent={}
local function remoteEvent(command,x,y,item,n,mode)
    assert(command=="ConstructHiveCellFromEgg" and x==5 and y==10 and item=="Bitterberry")
    table.insert(sent,{n,mode})
    return true,0,true
end
local function updateAfterConstruct() end
-- CONSTRUCT
local function cacheGet() return {} end
local Engine={HasHiveCombos=true,HasHiveUI=true,HasAutoJelly=true,HasAnomalies=true,Anomaly=Anomaly,
    Core={combos={done,combo},discoveredSet=function() return {Done=true} end,
        analyzeCombo=function() return {feasible=false,reasons={"Not enough slots"}} end,
        invCount=function() return 81 end,
        constructCell=constructCell,
        beeInfo={Basic={Rarity="Common"},Baby={Rarity="Legendary"},Bear={Rarity="Event",Thumbnail="rbxassetid://1472425802"}},
        isUnlocked=function() return true end, getCell=function() return {Type="Bear",Lvl=10} end}}
local function require() error("game modules unavailable in UI test") end
'''
checks = '''
local tab=ui.AddTab("Misc")
tab.AddFolder("Test").AddLabel("Start")
Engine.RegisterHiveSections(tab)
Engine.AddWorldEventControls(tab.AddFolder("World Events"))
local tries=0
table.insert(tab.sections,{name="Retry",build=function(w,v)
    tries+=1
    if tries==1 then error("intentional page error") end
    w:label(v.host,"Recovered",0,0,160,32,"Body")
end})
local gui=Instance.new("ScreenGui",game.Players.LocalPlayer.PlayerGui)
local w
local ok,err=xpcall(function()
    w=UI:CreateApp({ScreenGui=gui,Pages={tab},Registry=ui.registry,Assets=ui.assets,Theme="Amethyst",UseBlur=false})
    ui.window=w
    local function show(i)
        w:Show(1,i)
        local v=w.current
        assert(v.section==i and v.host.Parent and not v.disposed)
        if v.refreshLocal then v.refreshLocal() end
        return v.host
    end
    local click
    local action=w.Action
    function w:Action(parent,name,x,y,width,fn,...)
        if name=="Configure bee types" then click=fn end
        return action(self,parent,name,x,y,width,fn,...)
    end
    assert(kuSlot("1,1")=="Slot 1" and kuSlot("1,2")=="Slot 6" and kuSlot("5,10")=="Slot 50")
    cfg.hive.bee="5,10"
    for _,mode in {"Combo","Auto Jelly"} do
        KUState.hiveMode=mode
        w:Invalidate(1,3)
        local list=show(2)
        local page=KUState.ui.combos
        assert(page.rows[1].combo==combo and page.rows[2].check.Visible)
        KUState.toggleSelection(done,true)
        KUState.toggleSelection(combo,true)
        assert(not next(KUState.selected))
        KUState.filter="feasible"
        KUState.applyFilter(false)
        assert(page.empty.Visible)
        KUState.filter="all"
        KUState.applyFilter(false)
        KUState.showDetails(combo,true)
        assert(list:FindFirstChild("ComboShape",true))
        assert(KUState.ui.combos.detailScroll:FindFirstChild("ComboShape",true))
        local hive=show(3)
        assert(hive:FindFirstChild("Cell5,10",true))
        if mode=="Combo" then assert(hive:FindFirstChild("BeeFace",true)) end
        if mode=="Auto Jelly" then
            local page=KUState.ui.hive
            assert(page.selectedLabel.Text=="Selected: Slot 50")
            local choose=w.Choose
            function w:Choose(rows,select,title,search,command,observe,multiple)
                assert(multiple and #rows==2)
                rows=select(rows[1])
                rows=select(rows[2])
                assert(rows[1].grade and rows[2].grade)
            end
            click()
            w.Choose=choose
            local confirm
            function w:Modal(opts) confirm=opts.Callback end
            kuFeedBerries(w,page,false,7)
            confirm(false)
            assert(#sent==0)
            kuFeedBerries(w,page,false,7)
            confirm(true)
            kuFeedBerries(w,page,true,7)
            confirm(true)
            assert(#sent==2 and sent[1][1]==7 and not sent[1][2] and sent[2][1]==81 and sent[2][2]=="Mutation")
        end
        local events=show(4)
        local found=false
        for _,v in events:GetDescendants() do
            if v:IsA("TextLabel") and v.Text:find("Bamboo Field",1,true) then found=true end
        end
        assert(found,"rune snapshot missing")
        show(1)
    end
    local built,reason=pcall(show,5)
    assert(not built and tostring(reason):find("intentional page error") and not w.cache["1/5"])
    show(5)
    assert(tries==2)
end,debug.traceback)
if w then w:shutdown() end
gui:Destroy()
assert(ok,err)
return "Combos, Hive (both modes), World Events and retry passed"
'''
fixture = fixture.replace("-- CONSTRUCT",section("local function constructCell(", "Core.constructCell ="))
parts = [ui, bridge, fixture,
         section("function Anomaly.GetRunes()", "-- ==="),
         section("function Engine.RuneText()", "function Engine.SaveConfig"),
         pages, checks]
Path(sys.argv[1]).write_bytes("\n".join(parts).encode())
