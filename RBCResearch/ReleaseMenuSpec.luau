-- Executed only with synthetic local tables, never in the game.
local count = 0
local function eq(actual, expected)
	assert(actual == expected, tostring(actual) .. " != " .. tostring(expected))
	count += 1
end
eq(rbc.RoundKey("Round 5"), 5)
eq(rbc.RoundKey(25), 25)
eq(rbc.RoundKey("unknown"), nil)
eq(rbc.RoundKey(0), nil)
eq(rbc.RoundKey(1.5), nil)
eq(rbc.RerollBudget(1, nil, nil, 0), false)
local allowed, nextCount = rbc.RerollBudget(1, nil, nil, 2)
eq(allowed, true)
eq(nextCount, 1)
eq(rbc.RerollBudget(1, 1, 2, 2), false)
eq(rbc.RerollBudget(1, 1, nil, 2), false)
eq(rbc.RerollBudget(2, 1, 2, 2), true)
eq(rbc.QuestScore({Type="Collect Pollen", Color="BLUE"}, "blue"), 2)
eq(rbc.QuestScore({Type="Collect Pollen", Zone="Rose Field"}, "blue"), -1)
eq(rbc.QuestScore({Type="Collect Goo"}, "blue"), 8)
eq(rbc.QuestScore({Type="Convert Pollen"}, "blue"), -25)
eq(rbc.QuestScore({Type="Collect Pollen", Color="White"}, "blue"), 1)
local challenge = {ActiveQuestOptions={
	{Reward=10,Tasks={{Type="Convert Pollen"}}},
	{Reward=9,Tasks={{Type="Collect Pollen",Color="BLUE"}}},
	{Reward=2,Tasks={{Type="Collect Goo"}}},
}}
cfg.rbc.highestcog=true
cfg.rbc.highestcogmax=9
cfg.rbc.cogconvert=false
local best, reroll = rbc.QuestChoice(challenge, 5)
eq(best.index, 2)
eq(not not reroll, false)
cfg.rbc.cogconvert=true
eq(rbc.QuestChoice(challenge, 5).index, 1)
cfg.rbc.highestcog=false
eq(rbc.QuestChoice(challenge, 5).index, 3)
cfg.rbc.rerollquests=true
cfg.rbc.rerollmin=10
best, reroll = rbc.QuestChoice(challenge, 9)
eq(not not reroll, false)
best, reroll = rbc.QuestChoice(challenge, 10)
eq(not not reroll, true)
eq(rbc.QuestChoice({ActiveQuestOptions={}}, 10), nil)
eq(rbc.QuestChoice({ActiveQuestOptions={{Reward=1,Tasks={}}}}, 10), nil)
eq(rbc.QuestChoice({ActiveQuestOptions={{Reward=1,Tasks={{}}}}}, 10), nil)
local tied = {Reward=3,Tasks={{Type="Collect Goo"}}}
eq(rbc.QuestChoice({ActiveQuestOptions={tied,tied}}, 10).index, 1)
local hive = {x1={y1={Type="Basic",Lvl=5,Traits={}},y2={Type="Basic",Lvl=4,Traits={"Gifted"}},y3={Type="Digital",Lvl=1,Traits={}}}}
local bees = {ActiveBeeOptions={{1,1},{1,2}}, ActiveBees={}}
best, reroll = rbc.BeeChoice(bees, {Honeycomb=hive})
eq(best.index, 2)
eq(reroll, true)
bees.ActiveBeeOptions={{1,1},{1,3}}
eq(rbc.BeeChoice(bees,{Honeycomb=hive}).index,2)
bees.ActiveBees={x1={y3=true}}
best,reroll=rbc.BeeChoice(bees,{Honeycomb=hive})
eq(reroll,false)
bees.ActiveBees=nil
best,reroll=rbc.BeeChoice(bees,{Honeycomb=hive})
eq(reroll,false)
bees.ActiveBeeOptions={{1,99}}
eq(rbc.BeeChoice(bees,{Honeycomb=hive}),nil)
cfg.rbc.cogupgrades=true
cfg.rbc.upgradesenabled=true
cfg.rbc.upgrades={Orb={true,true,3}, Skip={false,true,5}}
local up = {ActiveUpgradeOptions={{"Skip",999,false},{"Orb",4,false},{"Credit",2,false}},ActiveUpgrades={{"Orb",2}}}
local choice, canReroll, valid = rbc.UpgradeChoice(up,{Eggs={Cog=4}},5)
eq(choice.name,"Orb")
eq(choice.level,3)
eq(choice.kind,"buy")
eq(canReroll,true)
eq(valid,true)
choice,canReroll,valid=rbc.UpgradeChoice(up,{Eggs={Cog=1}},5)
eq(choice.kind,"lock")
eq(canReroll,false)
up.ActiveUpgradeOptions={{"Skip",999,false}}
choice,canReroll,valid=rbc.UpgradeChoice(up,{Eggs={Cog=1}},5)
eq(choice,nil)
eq(canReroll,true)
eq(valid,true)
up.ActiveUpgradeOptions={{"Orb",0,false}}
up.ActiveUpgrades={{"Orb",3}}
choice,canReroll,valid=rbc.UpgradeChoice(up,{Eggs={Cog=0}},5)
eq(choice,nil)
eq(canReroll,true)
up.ActiveUpgradeOptions={{"Orb",nil,false}}
choice,canReroll,valid=rbc.UpgradeChoice(up,{Eggs={Cog=0}},5)
eq(valid,false)
eq(rbc.UpgradeChoice(up,{},5),nil)
local box={TitleBar={Title={Text="Round 5"}}}
gameApi.Cache=function() return {RoboChallenges={ActiveChallenge={Round=5,RoundState="Menu"}}} end
local snapshot, data, round=rbc.MenuSnapshot(box)
eq(round,5)
eq(snapshot.Round,5)
box.TitleBar.Title.Text="Round 6"
eq(rbc.MenuSnapshot(box),nil)
gameApi.Cache=function() return {RoboChallenges={ActiveChallenge={Round=6,RoundState="Lost"}}} end
eq(rbc.MenuSnapshot(box),nil)
gameApi.Cache=function() error("synthetic failure") end
eq(rbc.MenuSnapshot(box),nil)
-- Active-round identity is independent of the menu title.
gameApi.Cache=function() return {RoboChallenges={ActiveChallenge={Round=12,RoundState="Running"}}} end
local live, _, liveRound = rbc.ChallengeSnapshot()
eq(liveRound,12)
eq(live.RoundState,"Running")
eq(rbc.MenuSnapshot(box),nil)
gameApi.Cache=function() return {RoboChallenges={ActiveChallenge={Round=nil,RoundState="Running"}}} end
eq(rbc.ChallengeSnapshot(),nil)
gameApi.Cache=nil
eq(rbc.ChallengeSnapshot(),nil)
up.ActiveUpgradeOptions={{"Orb",2}}
up.ActiveUpgrades={}
choice,canReroll,valid=rbc.UpgradeChoice(up,{Eggs={Cog=0}},5)
eq(choice.kind,"lock")
eq(canReroll,false)
eq(valid,true)
return count
