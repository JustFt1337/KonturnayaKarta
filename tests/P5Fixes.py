"""Exercise P5 movement, hive trips, side tasks, Beesmas and RBC regressions."""
from pathlib import Path
import subprocess
import sys
import tempfile

root = Path(__file__).resolve().parents[1]
src = (root / "release").read_text(encoding="utf-8")


def section(name):
    begin = "-- BEGIN " + name + "\n"
    end = "-- END " + name
    assert src.count(begin) == 1, begin
    assert src.count(end) == 1, end
    return src.split(begin, 1)[1].split(end, 1)[0]


def run_token_pickup():
    pickup = (root / "tests/TokenPickup.luau").read_text(encoding="utf-8")
    pickup = pickup.replace("-- INSERT FARM WALK", section("FARM WALK"))
    # The source initializes tokenBorn immediately after the liveness section.
    born = src.index("tracked.tokenBorn = tracked.tokenBorn or setmetatable(")
    pickup = pickup.replace("-- INSERT LIVENESS", section("TOKEN LIVENESS") + src[born:src.index("\n", born)])
    for name, first, last in (
        ("REGISTRY", "local Registry = (function()", "local Lifecycle = (function()"),
        ("PICKUP", "local function tokenIconId(", "-- BEGIN PRECISE HOLD"),
        ("FARM STEP", "\t\tfarmStep = function(options)", "\t\tfarmFor = function("),
    ):
        start = src.index(first)
        pickup = pickup.replace("-- INSERT " + name, src[start:src.index(last, start)])
    pickup += """
run({},false,60,0,"stuck")
assert(now<=0.4, "a stalled long pickup held the field walk")
run({},false,8,0,"timeout")
assert(root.AssemblyLinearVelocity.X~=0, "Smart Wait braked the next field walk")
for _,steer in ipairs({false,true}) do
    local probes=0
    state.urgentFieldTarget=function() probes+=1 return true end
    run({pickupClass="Fallback"},steer,8,0,"interrupt")
    assert(now<=0.15 and probes==1 and root.AssemblyLinearVelocity.X~=0,"late or braking retarget")
    run({pickupClass="Priority"},steer,8,0,"timeout")
    run({pickupClass="Link"},steer,8,0,"timeout")
    run({pickupClass="Fallback"},steer,2,0,"timeout")
    assert(probes==1,"redirected a priority token or Smart Wait")
end
for _,steer in ipairs({false,true}) do
    state.mondoBlocked=function() return now>=0.1 end
    run({mondoRoot={}},steer,8,0,"interrupt")
    assert(now<=0.15,"pickup continued after Mondo blocked the route")
    state.mondoBlocked=function() return now>=0.45 end
    run({mondoRoot={}},steer,8,0,"interrupt")
    assert(now>=0.45 and now<0.6,"Mondo did not interrupt Smart Wait")
    state.mondoBlocked=function() return false end
    run({mondoRoot={},nowait=true},steer,8,0,"interrupt")
    assert(now<0.45,"Smart Wait held the character through Hide")
end
local body={Parent=true,Transparency=0,FindFirstChild=function() end}
local map={first={Body=body}}
state.tokenAnimatorMap=function() return map end
tracked.tokenAnimatorIndex()
assert(tokenStillPresent(body))
map.first.Transparency=0.7
assert(not tokenStillPresent(body),"missed animator fade")
map.first.Body={}
assert(tokenStillPresent(body),"reused animator ID hid a live token")
map.second={Body=body,Transparency=0.7}
tracked.tokenAnimatorIndex()
assert(not tokenStillPresent(body),"new animator ID missing after sync")
print("Token stall detection, retarget, motion handoff and animator reuse passed")
"""
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "TokenPickup.luau"
        path.write_text(pickup, encoding="utf-8")
        cli = sys.argv[1] if len(sys.argv) > 1 and sys.argv[1] != "--token-pickup" else "luau"
        subprocess.run([cli, str(path)], check=True, timeout=15)


if sys.argv[-1] == "--token-pickup":
    run_token_pickup()
    raise SystemExit(0)


spec = (root / "tests/P5Fixes.luau").read_text(encoding="utf-8")
for name in ("TWEEN RETIRE", "SIDE TASK PRIORITY", "SIDE TASK ADMISSION", "TOY COOLDOWN", "TOY UNAVAILABLE", "TOY LOOT", "TOKEN JUMP", "STICKER ICON", "STICK BUG OIL"):
    marker = "-- INSERT " + name
    assert spec.count(marker) == 1, marker
    spec = spec.replace(marker, section(name))

for name, first, last in (
    ("QUEST SETTINGS", "local function same(saved, live)", "local rules = {"),
    ("QUEST FILTER", "function planterInfo.questEnabled(", "function planterInfo.questEntries()"),
    ("AUTOQUEST", "v129 = function(options)", "\n\tend\n\n\tlocal rbc"),
    ("CHOOSE FIELD", "function state.chooseFarmField()", "-- END FARM OVERRIDES"),
    ("MATERIAL TIME", "function state.materialTime(value)", "local function latestUse("),
    ("MATERIALS", "useItems = function(useOptions)", "-- BEGIN ANT LANES"),
    ("INVENTORY", "inventory.Use = function(owner, itemName", "local function getTimer(name)"),
):
    start = src.index(first)
    assert spec.count("-- INSERT " + name) == 1
    spec = spec.replace("-- INSERT " + name, src[start:src.index(last, start)])

# Static integration contracts for the fixes.
assert "request.tween = true" in src
assert "request.tweenConstraints" in src
assert "function state.alignMotion(request" in src
assert "function state.stickBugHudShown(info)" in src
assert "function state.stickBugChallengeActive()" in src
assert "function state.inStickBugLoot()" in src
assert "function state.stickBugWindowActive()" in src
assert "function state.isStickerIcon(icon)" in src
assert "or (state.isStickerIcon and state.isStickerIcon(icon))" in src
assert src.count('if state.stickBugWindowActive and state.stickBugWindowActive() then return end') == 2
assert 'if name == "Bosses" or name == "stickbug" then return end' in src
assert 'and (name == "Bosses" or name == "stickbug") then' in src
assert "sbChallengeInfo.Position.X.Scale" not in src
# Execute the actual entry, transition and cleanup paths in tests/stickbug.py.
# There should no longer be a parallel field watcher or a second answer loop.
stickbug = section("STICK BUG CHALLENGE")
assert 'threads:Add("stickbugfield"' not in src
assert "if not state.stickBugHudShown(info) then" in stickbug
assert "return position.X.Offset < 0" in src
assert "getFieldAt(root.Position) == field" in stickbug
assert "if not circle or stickBugStickerAvailable() then" in stickbug
assert "collectStickBugLoot(run, label, 10, true, anchor, missingSince)" in stickbug
assert "collectStickBugLoot(run, target.field, 6," in stickbug
loot = stickbug[stickbug.index("local function rewardIcon("):stickbug.index("local function totemStep(")]
assert "pickTarget(" not in loot and "farmStep(" not in loot and "tokenPriority" not in loot
assert loot.count("state.withFieldMotion(") == 1
assert ":Move(" in loot and ":MoveTo(" in loot and "request.steering = false" in loot
assert "MoveToFinished" not in loot and "waitForToken(" not in loot
assert "local function useStickBugOil()" in src
assert 'inventory:Use("Oil", true)' in src
assert "useStickBugOil()" in src
assert 'stickBugFolder.AddSwitch("Auto Oil", nil, "stickbug", "oil"' in src
assert "\n\t\toil = false," in src
assert 'logger.warn("Stick Bug start timeout"' in stickbug
assert "input.clickButton = function(owner, button)" in src
assert "atlas.Enabled =" not in src[src.index("input.clickButton ="):src.index("input.pressActivateButton =")]
assert "owner:pressButton(yesButton, true, true)" in src
assert 'input:clickButton(paid)' in stickbug
assert 'input:pressButton(free, true, true)' in stickbug
assert 'input:questionBox(' not in stickbug
assert "handleMondoChick" not in src and "killMondo(" not in stickbug
assert "killMondo = function()" in src
assert "not questHasActiveTasks(cfg.autoquest, questData)" in src
assert "elseif rbc.RoundActive() then" in src
assert "if not rbc.RoundActive() or not (os.clock() - now < 300) then" in src
assert 'if not activeSession() or not rbc.RoundActive() then error("return", 0) end' in src
assert "local function tryHighTokenJump" in src
assert "tracked.deferTarget(token, options.loot and 0.25 or nil)" in src
assert "local hardDeadline=os.clock()+20" in src
assert "if not timer and not paid" not in src
assert 'if not paid and name~="Blue Portal" and name~="Red Portal" then' in src
assert "local function parseToyCooldown" in src
assert 'lootTime = {\n\t\t\t\t["Honey Wreath"]=12, ["Beesmas Feast"]=10, ["Honeyday Candles"]=3,' in src
for name in ("Autocomplete", "DDoS", "Monetize", "Multi-Core"):
    assert ('["' + name + '"] =') in src, "missing RBC effect: " + name
    assert ('\n\t\t\t\t\t"' + name + '",') in src, "missing RBC UI row: " + name
    assert ('"' + name + '"') in src, "missing RBC name: " + name

with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp) / "P5Fixes.luau"
    path.write_text(spec, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(path)], check=True, timeout=30)

    run_token_pickup()

    hive = (root / "tests/HiveTrips.luau").read_text(encoding="utf-8")
    hive = hive.replace("-- INSERT CONVERT", section("CONVERT"))
    for name, first, last in (
        ("TRAVEL", "goTo = function(target, label, gentleTween)", "goToField = function(roundTools)"),
        ("ROUND", "RunningSnapshot = function(expected)", "QuitRound = function(expected)"),
        ("RECOVERY", 'threads:Add("antistuck",', "\ndo\n\tlocal pending, nextCheck = nil, 0"),
    ):
        start = src.index(first)
        hive = hive.replace("-- INSERT " + name, src[start:src.index(last, start)])
    path.write_text(hive, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(path)], check=True, timeout=30)

    priorities = (root / "tests/Priorities.luau").read_text(encoding="utf-8")
    for marker, start, end in (
        ("PASS", "function state.checkFarmPass()", "setField = function(fieldName"),
        ("PING", "local pingEMA, nextSample = nil, 0", "-- Flight selection must never wait for a respawn."),
        ("LOOT", "-- BEGIN REWARD WINDOW", "-- END REWARD WINDOW"),
        ("OUTCOME", "function state.recordCombatOutcome(", "getAggroMobs = function(puffAlive)"),
        ("MONDO", "function state.mondoReady(", "killMondo = function("),
        ("DISPATCH", "local function killStumpSnail(", "questData = {"),
        ("FIELD", "local function v134()", 'local mondo = currentFieldName == "Mountain Top Field" and tracked.mondo'),
    ):
        begin = src.index(start)
        priorities = priorities.replace("-- INSERT " + marker, src[begin:src.index(end, begin)])
    path.write_text(priorities, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(path)], check=True, timeout=30)

    click = (root / "tests/InputClick.luau").read_text(encoding="utf-8")
    begin = src.index("input.clickButton = function(owner, button)")
    click = click.replace("-- INSERT CLICK", src[begin:src.index("\ninput.pressActivateButton = function", begin)])
    path.write_text(click, encoding="utf-8")
    subprocess.run([sys.argv[1] if len(sys.argv) > 1 else "luau", str(path)], check=True, timeout=15)
