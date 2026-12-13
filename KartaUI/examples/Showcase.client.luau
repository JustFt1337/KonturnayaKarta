-- Local fixtures only. Illustrations are temporary placeholders.
local UI = require(game:GetService("ReplicatedStorage"):WaitForChild("KartaUI"))
local data = game:GetService("HttpService"):JSONDecode(
	[==[[[1,"Overview","T","Stop Everything"],[2,"Farming","D","Field"],[2,"Farming","D","Field 2"],[2,"Farming","D","Field 3"],[2,"Farming","S","Field Interval (minutes)"],[2,"Farming","T","Autofarm"],[2,"Farming","T","Auto Sprinkler"],[2,"Farming","T","Auto Dig"],[2,"Farm Settings","T","Auto Pop Star"],[2,"Farm Settings","T","Auto Scorching Star"],[2,"Farm Settings","S","Maximum Scorching Score"],[2,"Farm Settings","T","Auto Line Up X-Flame"],[2,"Farm Settings","T","Auto Gummy Star"],[2,"Farm Settings","T","Farm Blooms"],[2,"Farm Settings","T","Farm Petals"],[2,"Farm Settings","T","Farm Bubbles"],[2,"Farm CocoCombo","T","Farm Coconuts"],[2,"Farm CocoCombo","T","Farm Combo Coconuts"],[2,"Farm CocoCombo","S","Maximum Combo Amount"],[2,"Farm CocoCombo","T","Change Field During Combo (Alt)"],[2,"Farm Settings","T","Farm Duped Tokens"],[2,"Farm Settings","S","Smiley Token Wait Duration (secs)"],[2,"Farm Settings","T","Farm Fires"],[2,"Farm Settings","T","Farm Fireflies"],[2,"Farm Settings","T","Farm Fuzz Bombs"],[2,"Farm Settings","T","Farm Leaves"],[2,"Farm Settings","T","Farm Marks"],[2,"Farm Settings","T","Farm Meteor Showers"],[2,"Farm Settings","T","Farm Precise"],[2,"Farm Settings","T","Farm Precise Mark"],[2,"Farm Settings","T","Track Precise"],[2,"Farm Settings","S","Minimum Time Left To Farm Precise (secs)"],[2,"Farm Settings","T","Farm Puppy Ball"],[2,"Farm Settings","T","Farm Showers"],[2,"Farm Settings","T","Farm Triangulate"],[2,"Farm Settings","T","Farm Under Clouds"],[2,"Farm Settings","T","Farm Under Balloons"],[2,"Farm Settings","T","Ignore Honey Tokens"],[2,"Farm Settings","T","Farm Near Position"],[2,"Farm Settings","D","Field Position"],[2,"Farm Settings","M","Priority Tokens"],[2,"Farm Settings","M","Allowed Duped Tokens"],[2,"Convert Settings","T","Convert Honey"],[2,"Convert Settings","S","Convert Honey At"],[2,"Convert Settings","T","Convert Hive Balloon"],[2,"Convert Settings","S","Convert Balloon At (blessing minutes)"],[2,"Convert Settings","T","Wait Before Converting"],[2,"Convert Settings","S","Time To Wait (seconds)"],[2,"Convert Settings","T","Stand In Precise Crosshair"],[2,"Convert Settings","S","Stand In Precise Crosshair At"],[2,"Convert Settings","T","Use Coconut To Convert"],[2,"Convert Settings","S","Use Coconut At Percentage"],[2,"Convert Settings","T","Use Snowflake To Convert"],[2,"Convert Settings","S","Use Snowflake At Percentage"],[2,"Convert Settings","T","Instant Convert"],[2,"Convert Settings","M","Instant Convert Type"],[2,"Convert Settings","T","Auto Honey Mask For Balloon"],[2,"Convert Settings","D","Default Mask"],[2,"Convert Settings","T","Auto Honey Mask For Honey Wreath"],[2,"Convert Settings","T","Collect Festive Blessing"],[2,"Convert Settings","T","Convert Only When In Field"],[2,"Convert Settings","T","Convert Balloon When Bag Full"],[2,"Convert Settings","T","Convert Balloon When Bag Full + 6x Bubble Bloat"],[2,"Convert Settings","T","Maintain Cool Breeze When Converting"],[2,"Convert Settings","T","Use Enzymes For Converting Balloon"],[2,"Convert Settings","T","Reset When Converting"],[2,"Guiding Star Settings","T","Auto Guiding Star"],[2,"Guiding Star Settings","M","Allowed Fields"],[2,"Sprout Settings","T","Farm Sprouts"],[2,"Sprout Settings","M","Allowed Fields"],[2,"Sprout Settings","M","Sprout Rarity"],[2,"Sprout Settings","T","Auto Plant Sprouts"],[2,"Sprout Settings","T","Collect Tokens"],[2,"Sprout Settings","T","Plant During Day Only"],[2,"Sprout Settings","T","Plant During Night Only"],[2,"Sprout Settings","X","Amount To Plant"],[2,"Natro Patterns","T","Use Pattern"],[2,"Natro Patterns","D","Pattern"],[2,"Natro Patterns","D","Pattern Start"],[2,"Natro Patterns","D","Sprinkler Position"],[2,"Natro Patterns","M","Allowed Fields"],[2,"Natro Patterns","X","Import Pattern"],[2,"Natro Patterns","X","Delete Pattern"],[2,"Face Settings","T","Face Balloons During Tidal Surge"],[2,"Face Settings","T","Face Golden Balloons During Tidal Surge"],[2,"Face Settings","T","Face Bubbles"],[2,"Face Settings","T","Face Golden Bubbles"],[2,"Face Settings","T","Face Blooms"],[2,"Face Settings","T","Face Center"],[2,"Face Settings","T","Face Fires"],[2,"Face Settings","T","Refresh Flames"],[2,"Face Settings","T","Farm With Shift Lock"],[2,"Face Settings","D","Face Method"],[2,"Face Settings","D","Shift Lock Direction"],[2,"Puffshrooms","T","Farm Puffshrooms"],[2,"Puffshrooms","T","High Level Priority"],[2,"Puffshrooms","T","Maintain 100x Blessing"],[2,"Puffshrooms","S","Minimum Level"],[2,"Puffshrooms","S","Maximum Level"],[2,"Puffshrooms","S","Minimum Time (seconds)"],[2,"Puffshrooms","D","Minimum Rarity"],[2,"Puffshrooms","M","Allowed Fields"],[2,"Puffshrooms","M","Priority Fields"],[2,"Follow Player","D","Follow Player"],[2,"Follow Player","M","Allowed Fields"],[2,"Badges","T","Farm Badges"],[2,"Badges","T","Auto Claim Badges"],[2,"Badges","M","Allowed Badges"],[2,"Badges","D","Priority"],[3,"Combat","T","Auto Demon Mask"],[3,"Combat","M","Demon Mask Whitelist"],[3,"Combat","T","Auto Stingers"],[3,"Combat","M","Stingers Whitelist"],[3,"Combat","T","Auto Star Saw"],[3,"Combat","M","Star Saw Whitelist"],[3,"Bosses","T","Wait For Baby Love"],[3,"Bosses","T","Auto Kill Tunnel Bear"],[3,"Bosses","T","Auto Kill King Beetle"],[3,"Bosses","T","Auto King Beetle Amulet"],[3,"Bosses","T","Auto Keep Old"],[3,"Monsters","T","Auto Avoid Mobs"],[3,"Monsters","T","Auto Kill Aphid"],[3,"Monsters","T","Auto Kill Ladybug"],[3,"Monsters","T","Auto Kill Rhino Beetle"],[3,"Monsters","T","Auto Kill Spider"],[3,"Monsters","T","Auto Kill Mantis"],[3,"Monsters","T","Auto Kill Scorpion"],[3,"Monsters","T","Auto Kill Werewolf"],[3,"Vicious Bee","T","Auto Kill Vicious Bee"],[3,"Vicious Bee","T","Gifted Vicious Only"],[3,"Vicious Bee","S","Min Level"],[3,"Vicious Bee","S","Max Level"],[3,"Windy Bee","T","Auto Kill Windy Bee"],[3,"Windy Bee","T","Auto Donate Cloud Vials"],[3,"Windy Bee","S","Min Level"],[3,"Windy Bee","S","Max Level"],[3,"Coconut Crab","T","Auto Kill Coconut Crab"],[3,"Coconut Crab","D","Kill Method"],[3,"Coconut Crab","T","Auto Oil"],[3,"Mondo Chick","T","Auto Kill Mondo Chick"],[3,"Mondo Chick","T","Collect Mondo Chick Loot"],[3,"Mondo Chick","S","Time To Kill Mondo Chick At (minutes)"],[3,"Mondo Chick","T","Prepare To Kill Mondo Chick"],[3,"Mondo Chick","S","Time Before Spawning (seconds)"],[3,"Ant Challenge","T","Auto Ant Challenge"],[3,"Ant Challenge","T","Auto Buy Ant Pass"],[3,"Ant Challenge","T","Auto Ant Amulet"],[3,"Ant Challenge","T","Auto Keep Old"],[3,"Commando Chick","T","Auto Kill Commando Chick"],[3,"Commando Chick","D","Kill Method"],[3,"Commando Chick","T","Respawn When Shell"],[3,"Commando Chick","T","Help Alt"],[3,"Stump Snail","T","Train Stump Snail"],[3,"Stump Snail","T","Auto Shell Amulet"],[3,"Stump Snail","T","Auto Keep Old"],[3,"Stick Bug Challenge","T","Auto Stick Bug"],[3,"Stick Bug Challenge","T","Tween In Circle"],[3,"Stick Bug Challenge","T","Destroy Totems"],[3,"Stick Bug Challenge","T","Collect Loot"],[3,"Stick Bug Challenge","T","Auto Spawn"],[3,"Stick Bug Challenge","T","Use Tickets"],[3,"Stick Bug Challenge","T","Maintain Nymph Blessing"],[3,"Stick Bug Challenge","T","Auto Stick Bug Amulet"],[3,"Stick Bug Challenge","T","Auto Keep Old"],[3,"Beesmas","T","Auto Snowbear"],[3,"Beesmas","T","Auto Robo Party"],[3,"Beesmas","T","Auto Spawn Robo Party"],[3,"Beesmas","M","Mobs To Kill"],[4,"Quests","T","Auto Quest"],[4,"Quests","M","Auto Claim Quests"],[4,"Quest Settings","D","Best Blue Field"],[4,"Quest Settings","D","Best Red Field"],[4,"Quest Settings","D","Best White Field"],[4,"Quest Settings","D","Goo Method"],[4,"Quest Settings","T","Do Xmas Quests"],[4,"Quest Settings","T","Farm Pollen"],[4,"Quest Settings","T","Farm Goo"],[4,"Quest Settings","T","Farm Mobs"],[4,"Quest Settings","T","Farm Ants"],[4,"Quest Settings","T","Farm Rage Tokens"],[4,"Quest Settings","T","Farm Puffshrooms"],[4,"Quest Settings","T","Farm Blooms"],[4,"Quest Settings","T","Do Duped Tokens"],[4,"Quest Settings","T","Do Wind Shrine"],[4,"Quest Settings","T","Do Memory Match"],[4,"Quest Settings","T","Share Jelly Beans"],[4,"Quest Settings","T","Craft Items"],[4,"Quest Settings","T","Use Toys"],[4,"Quest Settings","T","Use Tools"],[4,"Quest Settings","T","Plant Planters"],[4,"Quest Settings","M","Allowed Planters"],[4,"Main Quest Toggles","T","Auto Bee Bear"],[4,"Main Quest Toggles","T","Auto Gummy Bear"],[4,"Main Quest Toggles","T","Auto Stick Bug"],[4,"Main Quest Toggles","T","Auto Black Bear"],[4,"Main Quest Toggles","T","Auto Mother Bear"],[4,"Main Quest Toggles","T","Auto Panda Bear"],[4,"Main Quest Toggles","T","Auto Science Bear"],[4,"Main Quest Toggles","T","Auto Dapper Bear"],[4,"Main Quest Toggles","T","Auto Onett"],[4,"Main Quest Toggles","T","Auto Spirit Bear"],[4,"Repeatable Quest Toggles","T","Auto Black Bear"],[4,"Repeatable Quest Toggles","T","Auto Brown Bear"],[4,"Repeatable Quest Toggles","T","Auto Bucko Bee"],[4,"Repeatable Quest Toggles","T","Auto Riley Bee"],[4,"Repeatable Quest Toggles","T","Auto Honey Bee"],[4,"Repeatable Quest Toggles","T","Auto Polar Bear"],[4,"Feed Settings","T","Feed Bees"],[4,"Feed Settings","T","Level Up Bees"],[4,"Feed Settings","T","Purchase Treats To Level Up"],[4,"Feed Settings","T","Use Royal Jelly"],[4,"Feed Settings","M","Allowed Bees To RJ"],[5,"Planters","T","Auto Planters"],[5,"Planters","D","Method"],[5,"Planter 1","T","Auto Harvest"],[5,"Planter 2","T","Auto Harvest"],[5,"Planter 3","T","Auto Harvest"],[5,"Planter 1","T","Auto Plant"],[5,"Planter 2","T","Auto Plant"],[5,"Planter 3","T","Auto Plant"],[5,"Planter 1","T","Farm In Field"],[5,"Planter 1","T","Don't Harvest Smoking"],[5,"Planter 2","T","Don't Harvest Smoking"],[5,"Planter 3","T","Don't Harvest Smoking"],[5,"Planter 1","D","Planter"],[5,"Planter 2","D","Planter"],[5,"Planter 3","D","Planter"],[5,"Planter 1","D","Field 1"],[5,"Planter 2","D","Field 1"],[5,"Planter 3","D","Field 1"],[5,"Planter 1","D","Field 2"],[5,"Planter 1","D","Field 3"],[5,"Planter 1","D","Field 4"],[5,"Planter 2","D","Field 2"],[5,"Planter 2","D","Field 3"],[5,"Planter 2","D","Field 4"],[5,"Planter 3","D","Field 2"],[5,"Planter 3","D","Field 3"],[5,"Planter 3","D","Field 4"],[5,"Planter 1","T","Harvest At Percentage"],[5,"Planter 2","T","Harvest At Percentage"],[5,"Planter 3","T","Harvest At Percentage"],[5,"Planter 1","S","Harvest At"],[5,"Planter 2","S","Harvest At"],[5,"Planter 3","S","Harvest At"],[5,"Planter 1","T","Harvest After Time"],[5,"Planter 2","T","Harvest After Time"],[5,"Planter 3","T","Harvest After Time"],[5,"Planter 1","S","Time To Harvest (hours)"],[5,"Planter 2","S","Time To Harvest (hours)"],[5,"Planter 3","S","Time To Harvest (hours)"],[5,"Nectar","T","Farm In Field"],[5,"Nectar","T","Don't Harvest Smoking"],[5,"Nectar","T","Ignore Field Degradation"],[5,"Nectar","D","Preset"],[5,"Nectar","M","Allowed Planters"],[5,"Nectar","M","Allowed Fields"],[5,"Nectar","T","Harvest At Percentage"],[5,"Nectar","S","Harvest At"],[5,"Nectar","T","Harvest After Time"],[5,"Nectar","S","Time To Harvest (hours)"],[5,"Nectar","T","Comforting Nectar"],[5,"Nectar","T","Motivating Nectar"],[5,"Nectar","T","Satisfying Nectar"],[5,"Nectar","T","Refreshing Nectar"],[5,"Nectar","T","Invigorating Nectar"],[5,"Nectar","S","Comforting Priority"],[5,"Nectar","S","Motivating Priority"],[5,"Nectar","S","Satisfying Priority"],[5,"Nectar","S","Refreshing Priority"],[5,"Nectar","S","Invigorating Priority"],[5,"Nectar","S","Comforting Minimum"],[5,"Nectar","S","Motivating Minimum"],[5,"Nectar","S","Satisfying Minimum"],[5,"Nectar","S","Refreshing Minimum"],[5,"Nectar","S","Invigorating Minimum"],[5,"Cycle 1","T","Harvest At Percentage"],[5,"Cycle 2","T","Harvest At Percentage"],[5,"Cycle 3","T","Harvest At Percentage"],[5,"Cycle 4","T","Harvest At Percentage"],[5,"Cycle 5","T","Harvest At Percentage"],[5,"Cycle 1","S","Harvest At"],[5,"Cycle 2","S","Harvest At"],[5,"Cycle 3","S","Harvest At"],[5,"Cycle 4","S","Harvest At"],[5,"Cycle 5","S","Harvest At"],[5,"Cycle 1","T","Harvest After Time"],[5,"Cycle 2","T","Harvest After Time"],[5,"Cycle 3","T","Harvest After Time"],[5,"Cycle 4","T","Harvest After Time"],[5,"Cycle 5","T","Harvest After Time"],[5,"Cycle 1","S","Time To Harvest (hours)"],[5,"Cycle 2","S","Time To Harvest (hours)"],[5,"Cycle 3","S","Time To Harvest (hours)"],[5,"Cycle 4","S","Time To Harvest (hours)"],[5,"Cycle 5","S","Time To Harvest (hours)"],[5,"Cycle 1","T","Don't Harvest Smoking"],[5,"Cycle 2","T","Don't Harvest Smoking"],[5,"Cycle 3","T","Don't Harvest Smoking"],[5,"Cycle 4","T","Don't Harvest Smoking"],[5,"Cycle 5","T","Don't Harvest Smoking"],[5,"Cycle 1","D","Planter1"],[5,"Cycle 1","D","Planter2"],[5,"Cycle 1","D","Planter3"],[5,"Cycle 2","D","Planter1"],[5,"Cycle 2","D","Planter2"],[5,"Cycle 2","D","Planter3"],[5,"Cycle 3","D","Planter1"],[5,"Cycle 3","D","Planter2"],[5,"Cycle 3","D","Planter3"],[5,"Cycle 4","D","Planter1"],[5,"Cycle 4","D","Planter2"],[5,"Cycle 4","D","Planter3"],[5,"Cycle 5","D","Planter1"],[5,"Cycle 5","D","Planter2"],[5,"Cycle 5","D","Planter3"],[5,"Cycle 1","D","Field1"],[5,"Cycle 1","D","Field2"],[5,"Cycle 1","D","Field3"],[5,"Cycle 2","D","Field1"],[5,"Cycle 2","D","Field2"],[5,"Cycle 2","D","Field3"],[5,"Cycle 3","D","Field1"],[5,"Cycle 3","D","Field2"],[5,"Cycle 3","D","Field3"],[5,"Cycle 4","D","Field1"],[5,"Cycle 4","D","Field2"],[5,"Cycle 4","D","Field3"],[5,"Cycle 5","D","Field1"],[5,"Cycle 5","D","Field2"],[5,"Cycle 5","D","Field3"],[5,"Monthly Rewards","T","Auto Monthly Rewards"],[5,"Monthly Rewards","T","Farm Super Smoothie"],[5,"Monthly Rewards","T","Farm Swirled Wax"],[5,"Monthly Rewards","M","Swirled Wax Planters"],[5,"Monthly Rewards","T","Farm Caustic Wax"],[5,"Monthly Rewards","M","Caustic Wax Planters"],[6,"Toys","T","Auto Toys"],[6,"Toys","T","Allow Gather Interrupt"],[6,"Toys","S","Amount Of Conversions"],[6,"Toys","M","Gather Interrupt Whitelist"],[6,"Beesmas","T","Auto Beesmas Feast"],[6,"Beesmas","T","Auto Candles"],[6,"Beesmas","T","Auto Gingerbread House"],[6,"Beesmas","T","Auto Onett's Lid Art"],[6,"Beesmas","T","Auto Samovar"],[6,"Beesmas","T","Auto Stockings"],[6,"Beesmas","T","Auto Snow Machine"],[6,"Gummy Beacon","T","Auto Gummy Beacon"],[6,"Gummy Beacon","T","Auto Activate"],[6,"Gummy Beacon","M","Allowed Fields"],[6,"Miscellaneous","T","Auto Honeystorm"],[6,"Miscellaneous","T","Auto Wealth Clock"],[6,"Miscellaneous","T","Auto Sprout Summoner"],[6,"Miscellaneous","T","Auto Meteor Shower"],[6,"Boosters","T","Auto Boosters"],[6,"Boosters","T","Require Field Booster"],[6,"Boosters","M","Blue Fields"],[6,"Boosters","M","Red Fields"],[6,"Boosters","M","White Fields"],[6,"Boosters","M","Allowed Boosters"],[6,"Boosters","S","Minimum Field Boost To Farm"],[6,"Boosters","S","Wanted Field Boost"],[6,"Boosters","T","Auto Glitter"],[6,"Boosters","S","Glitter Interval (Minutes)"],[6,"Auto Blender","T","Auto Blender"],[6,"Auto Blender","T","Auto Claim Finished Items"],[6,"Auto Blender","D","Item To Craft"],[6,"Auto Blender","X","Enter craft quantity"],[6,"Dispensers","T","Auto Blueberry Dispenser"],[6,"Dispensers","T","Auto Honey Dispenser"],[6,"Dispensers","T","Auto Strawberry Dispenser"],[6,"Dispensers","T","Auto Treat Dispenser"],[6,"Dispensers","T","Auto Coconut Dispenser"],[6,"Dispensers","T","Auto Ant Pass Dispenser"],[6,"Dispensers","T","Auto Robo Pass Dispenser"],[6,"Dispensers","T","Auto Royal Jelly Dispenser"],[6,"Dispensers","T","Auto Glue Dispenser"],[6,"Memory Match","M","Blacklisted Items"],[6,"Memory Match","T","Auto Memory Match"],[6,"Memory Match","T","Auto Mega Memory Match"],[6,"Memory Match","T","Auto Night Memory Match"],[6,"Memory Match","T","Auto Extreme Memory Match"],[6,"Memory Match","T","Auto Winter Memory Match"],[6,"Wind Shrine","T","Auto Wind Shrine"],[6,"Wind Shrine","T","Farm Winds"],[6,"Wind Shrine","M","Allowed Fields"],[6,"Wind Shrine","X","Item Name"],[6,"Wind Shrine","X","Amount"],[6,"Materials","T","Auto Use Materials"],[6,"Stickers","T","Auto Sticker Stacker"],[6,"Stickers","D","Stack Method"],[6,"Stickers","D","Manage Stacker Stickers"],[6,"Stickers","X","Add Sticker"],[6,"Stickers","T","Auto Delete Stickers"],[6,"Stickers","D","Manage Discard Stickers"],[6,"Stickers","X","Add Sticker"],[6,"Stickers","T","Auto Sticker Printer"],[6,"Stickers","M","Egg Types"],[6,"Stickers","T","Auto Collect Hidden Stickers"],[6,"Progression","T","Auto Progression"],[6,"Progression","T","Show Blender Messages"],[6,"Progression","X","Import Route (JSON)"],[6,"Dapper Bear Shop","T","Auto Buy Beequips"],[6,"Dapper Bear Shop","S","Allowed Slots"],[6,"Dapper Bear Shop","T","Auto Delete Beequips"],[6,"Dapper Bear Shop","T","Show Real Potential"],[6,"Nectar Condenser","T","Auto Nectar Condenser"],[6,"Nectar Condenser","M","Nectars"],[6,"Auto Moon Amulet","T","Auto Moon Amulet"],[6,"Auto Star Amulet","T","Auto Star Amulet"],[6,"Auto Star Amulet","T","Roll Double Passive"],[6,"Hive","T","Auto Royal Jelly"],[6,"Hive","T","Stop On Any Gifted"],[6,"Hive","M","Bee Types"],[6,"Hive","M","Stop On Bee Rarity"],[6,"Hive","T","Auto Gifted Basic Bee"],[6,"Hive","T","Auto Mutations"],[6,"Hive","T","Feed Neonberry"],[6,"Hive","D","Feed Type"],[6,"Hive","S","Bitterberry Feed Amount"],[6,"Hive","M","Bee Types"],[8,"Robo Bear Challenge","T","Auto RBC"],[8,"Bee Priorities","T","Bee Priorities"],[8,"Robo Bear Challenge","M","Drives To Buy"],[8,"Robo Bear Challenge","M","Drives To Use"],[8,"Robo Bear Challenge","T","Quit After Round"],[8,"Robo Bear Challenge","T","Disable RBC After Round"],[8,"Robo Bear Challenge","S","Maximum Round"],[8,"Robo Bear Challenge","T","Auto Buy Robo Pass"],[8,"Robo Bear Challenge","S","Purchase Cooldown (mins)"],[8,"Robo Bear Challenge","T","Maintain 10x Precision"],[8,"Robo Bear Challenge","S","Minimum Round"],[8,"Robo Bear Challenge","T","Reroll Bees For Digital"],[8,"Robo Bear Challenge","S","Maximum Rerolls"],[8,"Robo Bear Challenge","T","Kill Gold Cogmowers"],[8,"Robo Bear Challenge","T","Track Mobs"],[8,"Robo Bear Challenge","T","Auto Use Materials"],[8,"Quest Settings","D","Best Blue Field"],[8,"Quest Settings","D","Best Red Field"],[8,"Quest Settings","D","Best White Field"],[8,"Quest Settings","D","Goo Method"],[8,"Quest Settings","T","Auto Homepage"],[8,"Quest Settings","S","Minimum Level"],[8,"Quest Settings","T","Choose Highest Cog Quest"],[8,"Quest Settings","T","Allow Convert For Cogs"],[8,"Quest Settings","S","Maximum Round For Cog Quest"],[8,"Quest Settings","T","Reroll If Hive Color Not Met"],[8,"Quest Settings","S","Minimum Round For Reroll"],[8,"Upgrade Settings","T","Buy Cog Upgrades"],[8,"Upgrade Settings","T","Auto Buy Upgrades"],[8,"Upgrade Settings","T","Reroll After Buying"],[8,"Upgrade Settings","S","Maximum Rerolls"],[8,"Equipment Settings","T","Auto Equip Mask"],[8,"Equipment Settings","S","Minimum Round"],[8,"Equipment Settings","D","Best Blue Mask"],[8,"Equipment Settings","D","Best Red Mask"],[8,"Equipment Settings","D","Best White Mask"],[8,"Equipment Settings","T","Auto Equip Tool"],[8,"Equipment Settings","S","Minimum Round"],[8,"Equipment Settings","D","Best Blue Tool"],[8,"Equipment Settings","D","Best Red Tool"],[8,"Equipment Settings","D","Best White Tool"],[8,"Amulet Settings","T","Auto Cog Amulet"],[8,"Amulet Settings","T","Auto Keep Old"],[9,"Dashboard Settings","T","Enabled"],[9,"Dashboard Settings","X","API Key"],[10,"Movement","D","Movement"],[10,"Movement","T","Use Red Cannon"],[10,"Movement","T","Use Jump Shortcuts"],[10,"Movement","T","Enable Walk Speed"],[10,"Movement","T","Dynamic Walk Speed"],[10,"Movement","S","Walk Speed"],[10,"Movement","S","Walk Speed Multiplier"],[10,"Movement","S","Tween Speed"],[10,"Settings","D","Selected Config"],[10,"Settings","X","Autoload For Username"],[10,"Settings","X","Rename Config"],[10,"Settings","D","Create Config"],[10,"Settings","X","Import Config"],[11,"Debug","T","Anonymous Mode"],[11,"Debug","T","Farm Multiple Fields"],[11,"Debug","T","Mobile Toggle Button"],[11,"Debug","T","Show Atlas Console"],[11,"Debug","T","Auto Rejoin"],[11,"Anti Lag","T","Hide Tokens"],[11,"Anti Lag","T","Hide Particles"],[11,"Anti Lag","T","Hide Precise Targets"],[11,"Anti Lag","T","Hide Duped Tokens"],[11,"Anti Lag","T","Hide Marks"],[11,"Anti Lag","T","Hide Bees"],[11,"Anti Lag","T","Hide Flowers"],[11,"Anti Lag","T","Destroy Balloons"],[11,"Anti Lag","T","Destroy Textures"],[11,"Anti Lag","T","Destroy Decorations"],[11,"Anti Lag","T","Disable 3D Rendering"],[11,"Anti Lag","T","Hide Other Players"],[11,"Anti Lag","T","Hide BSS UI"],[11,"Anti Lag","T","Anti Lag"],[11,"Detected Features","T","Run without autofarm"],[11,"Detected Features","T","Fast Shower Tween"],[11,"Detected Features","T","Fast Coconut Tween"],[11,"Detected Features","T","Fast Tween To Rares"],[11,"Detected Features","M","Rares List"],[8,"Bee Priorities","S","Basic"],[8,"Bee Priorities","S","Bomber"],[8,"Bee Priorities","S","Brave"],[8,"Bee Priorities","S","Bumble"],[8,"Bee Priorities","S","Cool"],[8,"Bee Priorities","S","Hasty"],[8,"Bee Priorities","S","Looker"],[8,"Bee Priorities","S","Rad"],[8,"Bee Priorities","S","Rascal"],[8,"Bee Priorities","S","Stubborn"],[8,"Bee Priorities","S","Bubble"],[8,"Bee Priorities","S","Bucko"],[8,"Bee Priorities","S","Commander"],[8,"Bee Priorities","S","Demo"],[8,"Bee Priorities","S","Exhausted"],[8,"Bee Priorities","S","Fire"],[8,"Bee Priorities","S","Frosty"],[8,"Bee Priorities","S","Honey"],[8,"Bee Priorities","S","Rage"],[8,"Bee Priorities","S","Riley"],[8,"Bee Priorities","S","Shocked"],[8,"Bee Priorities","S","Baby"],[8,"Bee Priorities","S","Carpenter"],[8,"Bee Priorities","S","Demon"],[8,"Bee Priorities","S","Diamond"],[8,"Bee Priorities","S","Lion"],[8,"Bee Priorities","S","Music"],[8,"Bee Priorities","S","Ninja"],[8,"Bee Priorities","S","Shy"],[8,"Bee Priorities","S","Buoyant"],[8,"Bee Priorities","S","Fuzzy"],[8,"Bee Priorities","S","Precise"],[8,"Bee Priorities","S","Spicy"],[8,"Bee Priorities","S","Tadpole"],[8,"Bee Priorities","S","Vector"],[8,"Bee Priorities","S","Bear"],[8,"Bee Priorities","S","Cobalt"],[8,"Bee Priorities","S","Crimson"],[8,"Bee Priorities","S","Digital"],[8,"Bee Priorities","S","Festive"],[8,"Bee Priorities","S","Gummy"],[8,"Bee Priorities","S","Photon"],[8,"Bee Priorities","S","Puppy"],[8,"Bee Priorities","S","Tabby"],[8,"Bee Priorities","S","Vicious"],[8,"Bee Priorities","S","Windy"]]]==]
)
local function show()
	local R = UI.SettingsRegistry.new()
	local ok, sheet = pcall(function()
		return game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(512, 512) })
	end)
	if not ok then
		sheet = nil
	end
	local V = Vector2.new
	local function rgb(s)
		return Color3.fromHex(s)
	end
	local ink, white, gold, leaf = "352841", "FFF6DD", "FFC242", "44D6A4"
	local palette = { "FF799B", "73CDFE", "E998FF", "FF994D", "60E5BC", "A9A1FF", "FF6362", "FFDC61" }
	local function tile(n)
		local gold = gold
		local base = V((n - 1) % 8 * 64, math.floor((n - 1) / 8) * 64)
		local function c(x, y, r, col)
			sheet:DrawCircle(base + V(math.round(x), math.round(y)), r, rgb(col), 0, Enum.ImageCombineType.Overwrite)
		end
		local function b(x, y, a, h, col)
			sheet:DrawRectangle(base + V(x, y), V(a, h), rgb(col), 0, Enum.ImageCombineType.Overwrite)
		end
		local function eye(x, y)
			c(x, y, 4, ink)
			c(x + 1, y - 1, 1, white)
		end
		local function ring(x, y, r, col)
			c(x, y, r, ink)
			c(x, y, r - 2, col)
		end
		local function orbit(k, r, size, col)
			for i = 1, k do
				local a = i * math.pi * 2 / k
				c(32 + math.cos(a) * r, 32 + math.sin(a) * r, size, col)
			end
		end
		local t = palette[(n - 1) % 8 + 1]
		if n >= 9 and n <= 16 then
			t = palette[(n + 2) % 8 + 1]
			gold = "FFA96B"
		else
			gold = "FFC242"
		end
		if n <= 16 then
			local m = (n - 1) % 8
			if m == 0 then
				orbit(6, 16, 12, ink)
				orbit(6, 16, 10, t)
				ring(32, 32, 14, gold)
				eye(27, 31)
				eye(37, 31)
			elseif m == 1 then
				ring(32, 32, 24, t)
				for i = -16, 16 do
					c(32 + i, 32 - math.floor(i * 0.38), 2, "5194D5")
				end
				for i = -26, 26 do
					c(32 + i, 39 - math.floor(i * 0.35), 3, white)
				end
				c(24, 18, 4, white)
			elseif m == 2 then
				for _, x in { 16, 48 } do
					ring(x, 39, 11, t)
					ring(x, 21, 14, t)
					c(x, 20, 6, white)
				end
				b(28, 20, 8, 30, ink)
				c(32, 25, 7, ink)
				c(26, 12, 3, ink)
				c(38, 12, 3, ink)
			elseif m == 3 then
				ring(32, 36, 23, t)
				ring(41, 12, 9, leaf)
				c(21, 27, 5, white)
				eye(26, 38)
				eye(40, 38)
			elseif m == 4 then
				b(27, 24, 10, 30, leaf)
				ring(18, 20, 14, t)
				ring(44, 30, 14, leaf)
				c(15, 16, 4, white)
				b(17, 51, 30, 5, gold)
			elseif m == 5 then
				ring(32, 33, 23, t)
				c(39, 26, 14, "7364BB")
				c(45, 19, 10, gold)
				c(34, 31, 5, white)
				c(19, 42, 3, white)
			elseif m == 6 then
				ring(32, 44, 15, white)
				c(32, 26, 21, t)
				b(9, 24, 46, 9, t)
				c(18, 24, 5, white)
				c(37, 14, 6, white)
				c(46, 27, 3, white)
				eye(27, 43)
				eye(37, 43)
			else
				orbit(10, 24, 5, t)
				ring(32, 32, 21, gold)
				eye(24, 30)
				eye(40, 30)
				b(29, 38, 7, 3, ink)
			end
		elseif n <= 24 then
			ring(18, 14, 11, white)
			ring(46, 14, 11, white)
			ring(32, 35, 25, t)
			b(10, 41, 44, 6, ink)
			b(18, 49, 28, 5, ink)
			c(32, 31, 20, t)
			c(17, 35, 7, t)
			c(47, 35, 7, t)
			if n % 3 == 0 then
				b(13, 25, 39, 10, ink)
				c(23, 28, 3, white)
				c(42, 28, 3, white)
			else
				eye(22, 31)
				eye(42, 31)
			end
			b(29, 37, 7, 3, ink)
			c(32, 16, 4, white)
		elseif n <= 30 then
			if n % 2 == 1 then
				ring(32, 30, 22, t)
				b(5, 37, 54, 10, ink)
				b(7, 38, 50, 6, t)
				b(13, 28, 39, 9, "715085")
				ring(33, 32, 7, gold)
				c(21, 17, 4, white)
			else
				for _, x in { 17, 47 } do
					ring(x, 32, 15, t)
					c(x, 28, 6, white)
				end
				ring(32, 32, 11, gold)
			end
		elseif n <= 33 then
			if n == 32 then
				t = palette[2]
			end
			b(30, 13, 4, 29, leaf)
			c(24, 15, 9, leaf)
			c(42, 20, 8, "ACFF98")
			b(15, 32, 34, 25, t)
			b(10, 26, 44, 10, ink)
			b(12, 27, 40, 6, t)
			ring(32, 45, 8, gold)
			b(18, 37, 3, 14, white)
		else
			b(3, 6, 58, 51, "77CBFF")
			c(45, 18, 9, white)
			b(3, 27, 58, 30, leaf)
			b(3, 36, 58, 21, "278782")
			for i = 1, 8 do
				c(8 + (i * 19) % 48, 32 + i * 3 % 22, 5, t)
				c(8 + (i * 19) % 48, 32 + i * 3 % 22, 2, gold)
			end
		end
	end
	if sheet then
		for i = 1, 39 do
			tile(i)
		end
	end

	local manifest = {}
	if sheet then
		for i = 1, 39 do
			manifest[i] =
				{ image = sheet, offset = V((i - 1) % 8 * 64, math.floor((i - 1) / 8) * 64), size = V(64, 64) }
		end
	end
	local assets = UI.AssetProvider.new(manifest)
	local pages = {}
	local function add(t, name, fn)
		local a = pages[t].sections
		table.insert(a, { name = name, build = fn })
		return #a
	end
	for i, name in
		{ "Home", "Farming", "Combat", "Quests", "Planters", "Toys", "Stats", "RBC", "Dashboard", "Config", "Debug" }
	do
		pages[i] = { name = name, icon = i == 2 and "Sprout" or name, sections = {} }
	end
	local ids, groups = {}, {}
	local fields = { "Rose Field", "Clover Field", "Blue Flower", "Sunflower", "Pine Forest", "Strawberry" }
	local priorities = {}
	for i, row in data do
		local tab, group, kind, name = unpack(row)
		local key = tab .. "/" .. group
		local id = "demo." .. i
		local d =
			{ id = id, name = name, tab = tab, path = pages[tab].name .. "  /  " .. group, kind = kind, category = group }
		if name == "API Key" then
			d.name = "Local alias"
		end
		if kind == "T" then
			d.default = i % 3 == 0 or name == "Farm Precise"
		elseif kind == "S" then
			d.default = 30
			d.min = 0
			d.max = 100
		elseif kind == "D" or kind == "M" then
			d.items = string.find(name, "Field") and fields or { "Default", "Custom", "Off" }
			d.default = if kind == "D" then d.items[1] else {}
			if kind == "D" then
				d.allowed = d.items
			end
		else
			d.default = ""
		end
		if tab == 8 and group == "Bee Priorities" and kind == "S" then
			local k = #priorities + 1
			d.default = k
			d.min = 1
			d.max = 46
			table.insert(
				priorities,
				{ id = id, name = name .. " Bee", image = 17 + (k - 1) % 8, rank = k, rarity = ({
					"Common",
					"Rare",
					"Epic",
					"Legendary",
				})[k % 4 + 1] }
			)
		end
		ids[name] = ids[name] or id
		if not groups[key] then
			groups[key] = { tab = tab, title = group, ids = {}, order = i }
		end
		table.insert(groups[key].ids, id)
		R:Register(d)
	end
	local pins = { ids["Farm Precise"], ids["Farm Blooms"], ids["Convert Honey At"] }
	for _, id in pins do
		R:Pin(id, true)
	end
	local settings = {
		{ "scale", "Scale", "S", 100, 75, 108 },
		{ "glass", "Transparency", "S", 12, 0, 55 },
		{ "blur", "Blur", "S", 3, 0, 3 },
		{ "density", "Density", "D", "Auto" },
		{ "motion", "Reduced Motion", "T", false },
		{ "perf", "Performance Mode", "T", false },
	}
	local appearance = {}
	for _, s in settings do
		table.insert(appearance, s[1])
		R:Register({
			id = s[1],
			name = s[2],
			kind = s[3],
			default = s[4],
			min = s[5],
			max = s[6],
			items = { "Auto", "Comfortable", "Compact" },
			path = "Home  /  Appearance",
			tab = 1,
			section = 3,
		})
	end
	local planters = {
		{ name = "Paper Planter", image = 31, value = 0.72, detail = "Rose Field   ·   18 min" },
		{ name = "Blue Clay Planter", image = 32, value = 0.38, detail = "Blue Flower   ·   42 min" },
		{ name = "Petal Planter", image = 33, value = 0.95, detail = "Sunflower   ·   3 min" },
	}
	local function content(w, v, minHeight)
		local s = w:Scroll(v.host, 0, 0, v.width, v.height, minHeight)
		return s, v.width - 9
	end
	local function panel(w, p, x, y, a, h)
		return w:glass(p, x, y, a, h, 17, "Panel", "Panel", 0.14)
	end
	local function header(w, p, name, x, y, a)
		return w:label(p, name, x, y, a, 34, "SectionTitle")
	end
	local function strip(w, p, x, y, a, ratio)
		w:box(p, x, y, a, 5, 3, "Inactive", 0.18)
		local fill = w:box(p, x, y, a * ratio, 5, 3, "White")
		w:gradient(fill, "Accent", "Secondary")
	end
	local profile = "Local"
	local function overview(w, v)
		local p, a = content(w, v, w.mobile and 620 or 287)
		local wide = w.mobile and a or math.floor(a * 0.57)
		local b = panel(w, p, 1, 1, wide - 2, 284)
		header(w, b, "Active planters", 17, 9, wide - 40)
		for i, r in planters do
			w:ProgressCard(b, r, 15, 40 + (i - 1) * 78, wide - 30, function()
				w:Show(5, 1)
			end)
		end
		local x = w.mobile and 0 or wide + 24
		local y = w.mobile and 313 or 0
		local u = a - x
		w:StatusIndicator(p, "Local preview", x, y, u)
		local current = w:StatCard(p, "Profile", profile, x, y + 34, u / 2)
		w:StatCard(p, "Session", "Offline", x + u / 2, y + 34, u / 2)
		header(w, p, "Nectar", x, y + 104, u)
		for j, n in { "Comforting", "Motivating", "Satisfying", "Refreshing", "Invigorating" } do
			local qty = ({ 18, 9, 16, 6, 12 })[j]
			local py = y + 138 + (j - 1) * 31
			w:label(p, n, x, py, 121, 26, "Body")
			strip(w, p, x + 125, py + 11, u - 182, qty / 24)
			w:label(p, qty .. " h", x + u - 52, py, 52, 26, "Description", "Text", "Right")
		end
		v.resume = function()
			current.Text = profile
		end
	end
	add(1, "Overview", overview)
	add(1, "Pinned", function(w, v)
		v.resume = function()
			v.host:ClearAllChildren()
			local sc, a = content(w, v, 200)
			local y = 0
			local seen = {}
			for _, id in R.order do
				if R.pins[id] then
					seen[id] = true
					w:Setting(sc, id, 0, y, a, function()
						w:Jump(R.defs[id])
					end)
					y += 55
				end
			end
			header(w, sc, "Recently opened", 2, y + 10, a)
			y += 55
			for _, id in R.recent do
				if not seen[id] then
					w:Action(sc, R.defs[id].name, 0, y, a, function()
						w:Jump(R.defs[id])
					end)
					y += 46
				end
			end
			sc.CanvasSize = UDim2.fromOffset(0, y + 5)
		end
	end)
	add(1, "Appearance", function(w, v)
		local p, a = content(w, v, w.mobile and 630 or 288)
		local wide = w.mobile and a or math.floor(a * 0.53)
		local cw = math.floor((wide - 20) / 3)
		for i, name in w.themes.Names do
			local t = w.themes.Palettes[name]
			local b = w:box(p, (i - 1) % 3 * (cw + 9), math.floor((i - 1) / 3) * 144, cw, 137, 16, "White")
			local function sw(parent, x, y, xx, yy, r, c)
				local f = w:box(parent, x, y, xx, yy, r)
				f.BackgroundTransparency = 0
				f.BackgroundColor3 = t[c]
				return f
			end
			local g = Instance.new("UIGradient")
			g.Color = ColorSequence.new(t.Background, t.BackgroundEnd)
			g.Rotation = 40
			g.Parent = b
			sw(b, 9, 10, cw - 18, 15, 6, "Glass")
			sw(b, 14, 16, 21, 3, 2, "Text")
			sw(b, 9, 30, cw - 18, 54, 9, "Panel")
			for j = 1, 3 do
				local y = 39 + (j - 1) * 16
				sw(b, 16, y, cw * 0.34, 3, 2, "Muted")
				sw(b, cw - 37, y - 3, 20, 10, 5, j == 2 and "Inactive" or "Accent")
				sw(b, cw - (j == 2 and 35 or 26), y - 1, 6, 6, 3, "White")
			end
			sw(b, 9, 89, cw - 18, 14, 6, "Glass")
			sw(b, 14, 92, 16, 8, 4, "Active")
			for k = 1, 5 do
				sw(b, 31 + k * (cw - 53) / 5, 94, 4, 4, 2, "Muted")
			end
			w:label(b, name, 0, 106, cw, 30, "Body", function()
				return t.Text
			end, "Center")
			local stroke = w:rim(b)
			w:bind(stroke, function()
				stroke.Transparency = w.theme == name and 0.06 or 0.78
				stroke.Thickness = w.theme == name and 2 or 1
			end)
			w:button(b, 0, 0, cw, 142, function()
				w:SetTheme(name)
			end, 15)
		end
		local x = w.mobile and 0 or wide + 20
		for j, id in appearance do
			v.rows[id] = w:Setting(p, id, x, (w.mobile and 300 or 0) + (j - 1) * 48, a - x)
		end
	end)
	local precise = ids["Farm Precise"]
	local timing = ids["Minimum Time Left To Farm Precise (secs)"]
	local selected = precise
	local farmIds = {
		ids["Farm Blooms"],
		ids["Farm Petals"],
		ids["Farm Bubbles"],
		precise,
		ids["Farm Showers"],
		ids["Farm Triangulate"],
	}
	add(2, "Farm", function(w, v)
		local left, right, a = w:SplitView(v, 0.6)
		local function inspect(id)
			selected = id
			local d = R.defs[id]
			local b = right
			local size = a
			if not b then
				size = w.W - 36
				b = w:Overlay(size, 280)
			else
				b:ClearAllChildren()
			end
			local f = w:box(b, 0, 7, size, 266)
			w:animate(f, { Position = UDim2.fromOffset(0, 0) }, "Entrance")
			w:label(f, "Options", 21, 15, size - 44, 30, "Description")
			header(w, f, d.name, 21, 49, size - 44)
			if id == precise then
				w:label(f, "Minimum time left", 21, 96, size - 42, 28, "Body", "Muted")
				local n = w:label(f, "", 21, 164, 150, 44, "NumericValue")
				local update = w:Slider(f, 24, 141, size - 49, 0, 100, 1, function()
					return R:Get(timing)
				end, function(t)
					R:Set(timing, t, "user")
				end)
				w:Watch(f, timing, function(val)
					update(val)
					n.Text = val .. " sec"
				end)
			else
				w:Setting(f, id, 16, 96, size - 32)
			end
			local pin
			pin = w:Action(f, R.pins[id] and "Unpin" or "Pin", 20, 225, 95, function()
				R:Pin(id, not R.pins[id])
				pin.Text = R.pins[id] and "Unpin" or "Pin"
			end)
			w:Action(f, "Reset", size - 117, 225, 96, function()
				R:Reset(id)
				if id == precise then
					R:Reset(timing)
				end
			end)
		end
		w:RuleGroup(left, farmIds, inspect)
		v.rows = left.rows
		v.resume = left.resume
		if right then
			inspect(selected)
		end
	end)
	local planned = { 1, 3, 4 }
	local slot = 1
	local choices = {}
	for i, name in fields do
		table.insert(choices, { name = name, image = 33 + i })
	end
	add(5, "Overview", function(w, v)
		local p, a = content(w, v, w.mobile and 548 or 284)
		local wide = w.mobile and a or math.floor(a * 0.595)
		local x = w.mobile and 0 or wide + 16
		local y = w.mobile and 296 or 0
		local size = a - x
		local aside = panel(w, p, x, y, size, 267)
		local focusBar = w:box(p, 1, 0, 4, 80, 2, "Accent")
		local function inspect()
			local old = aside:FindFirstChild("Details")
			if old then
				old:Destroy()
			end
			local details = w:box(aside, 0, 6, size, 265)
			details.Name = "Details"
			w:animate(details, { Position = UDim2.fromOffset(0, 0) }, "Normal")
			header(w, details, "Next field", 18, 16, size - 36)
			local idx = planned[slot]
			w:Thumbnail(details, choices[idx].image, 18, 65, 57)
			w:label(details, fields[idx], 88, 61, size - 106, 35, "ControlLabel")
			w:label(details, "Slot " .. slot, 88, 96, size - 110, 24, "Description")
			w:Action(details, "Choose field   ›", 18, 154, size - 36, function()
				w:ImageDropdown(choices, function(_, i)
					planned[slot] = i
					inspect()
				end, "Choose field", true)
			end, true)
			w:Action(details, "Cycles", 18, 207, size - 36, function()
				w:Show(5, 2)
			end)
			w:animate(focusBar, { Position = UDim2.fromOffset(1, (slot - 1) * 94 + 5) }, "Normal")
		end
		for j, r in planters do
			local yy = (j - 1) * 94
			local b = panel(w, p, 10, yy, wide - 10, 88)
			w:ProgressCard(b, r, 9, 3, wide - 30, function()
				slot = j
				inspect()
			end)
		end
		inspect()
	end)
	local cycles = {}
	for i = 1, 5 do
		table.insert(
			cycles,
			{ id = tostring(i), name = "Cycle " .. i, field = fields[i], image = 33 + i, percent = 60 + 5 * i }
		)
	end
	local cycleModel = UI.CollectionModel.new(UI.EntitySource.new(cycles))
	add(5, "Cycles", function(w, v)
		w:DataTable(v.host, 0, 0, v.width, v.height, cycleModel, {
			columns = {
				{ title = "Cycle", key = "name", x = 0, w = 0.26 },
				{ title = "Field", key = "field", image = true, x = 0.26, w = 0.49 },
				{
					title = "%",
					key = "percent",
					x = 0.75,
					w = 0.24,
					align = "Right",
					edit = function(row, val)
						local t = tonumber(val)
						if t and t >= 0 and t <= 100 then
							cycleModel.source:Update(row.id, { percent = t })
						end
					end,
				},
			},
			filterName = "Ready ≥ 80%",
			filter = function(row)
				return row.percent >= 80
			end,
		})
	end)
	local function collection(rows, multi)
		return UI.CollectionModel.new(UI.EntitySource.new(rows), multi)
	end
	local cells = {}
	for j = 1, 50 do
		local k = (j - 1) % 5 + 1
		local y = 10 - math.floor((j - 1) / 5)
		table.insert(
			cells,
			{
				id = k .. "," .. y,
				name = priorities[(j - 1) % 46 + 1].name,
				image = 17 + (j - 1) % 8,
				level = 10 + j % 7,
				empty = y == 10,
				gifted = j % 3 == 0,
				mutation = j % 7 == 0,
				rarity = priorities[(j - 1) % 46 + 1].rarity,
			}
		)
	end
	local hive = collection(cells, true)
	hive:Focus("2,8")
	hive:Select("4,6")
	local function count(t)
		local n = 0
		for _ in t do
			n += 1
		end
		return n
	end
	add(6, "Hive", function(w, v)
		local a = w.mobile and v.width or math.floor(v.width * 0.54)
		local sc, draw
		local info
		local function inspect(item, update)
			if info then
				info:Destroy()
			end
			local size = w.mobile and w.W - 38 or v.width - a - 25
			info = w.mobile and w:Overlay(size, 278) or w:box(v.host, a + 10, 0, size, 281)
			w:EntityCard(
				info,
				{ name = item.name, image = item.image, detail = item.rarity .. "   ·   Level " .. item.level },
				5,
				8,
				size - 10
			)
			for j, pair in
				{
					{ "Cell", item.id },
					{ "Gifted", item.gifted and "Yes" or "No" },
					{ "Mutation", item.mutation and "Speed" or "—" },
				}
			do
				w:label(info, pair[1], 15, 91 + j * 31 - 30, 130, 30, "Description")
				w:label(info, pair[2], size - 149, 91 + j * 31 - 30, 130, 30, "Body", "Text", "Right")
			end
			local label
			label = w:Action(info, hive.selection[item.id] and "Deselect" or "Select", 14, 202, 126, function()
				hive:Select(item.id)
				update()
				inspect(item, update)
			end, true)
			w:label(
				info,
				count(hive.selection) .. " selected",
				147,
				202,
				size - 164,
				38,
				"Description",
				"Muted",
				"Right"
			)
		end
		sc, draw = w:GridSelector(v.host, 0, 0, a, v.height, hive, 5, 10, inspect)
		if not w.mobile then
			inspect(hive.source.map[hive.focus], draw)
		end
	end)
	local stickers = {}
	for j = 1, 500 do
		local k = 1 + (j - 1) % 16
		local name = ({
			"Blossom",
			"Saturn",
			"Silkwing",
			"Citrus",
			"Sprout",
			"Moon dust",
			"Morel",
			"Sunbeam",
			"Azalea",
			"Neptune",
			"Monarch",
			"Lemon",
			"Basil",
			"Twilight",
			"Toadstool",
			"Sunrise",
		})[k]
		table.insert(
			stickers,
			{ id = "s" .. j, name = name .. " " .. math.ceil(j / 16), image = k, detail = "Pollen  +"
				.. (j % 8 + 2)
				.. "%" }
		)
	end
	local book = collection(stickers, true)
	book:Focus("s3")
	book:Select("s3")
	add(6, "Stickers", function(w, v)
		local left, right, a = w:SplitView(v, 0.68)
		local function inspect(item, refresh)
			local b = right
			local size = a
			if not b then
				size = w.W - 36
				b = w:Overlay(size, 305)
			else
				b:ClearAllChildren()
			end
			w:Thumbnail(b, item.image, size / 2 - 51, 11, 102)
			w:label(b, item.name, 8, 117, size - 16, 35, "SectionTitle", "Text", "Center")
			w:label(b, item.detail, 8, 152, size - 16, 30, "Body", "Muted", "Center")
			local action, summary
			action = w:Action(b, book.selection[item.id] and "Remove" or "Add", 24, 202, size - 48, function()
				book:Select(item.id)
				refresh()
				summary.Text = count(book.selection) .. " selected"
				action.Text = book.selection[item.id] and "Remove" or "Add"
			end, true)
			summary = w:label(
				b,
				count(book.selection) .. " selected",
				10,
				248,
				size - 20,
				29,
				"Description",
				"Muted",
				"Center"
			)
		end
		local _, refresh = w:ImageGrid(left.host, 0, 0, left.width, left.height, book, { focus = inspect })
		if right then
			inspect(book.source.map[book.focus], refresh)
		end
	end)
	local items = { "Rose cap", "Snow bow", "Violet hat", "Citrus bow", "Forest cap", "Amber bow" }
	for j, n in items do
		R:Register({ id = "gear" .. j, default = j % 6, min = 0, max = 5, name = n, hidden = true })
	end
	local gear = 1
	add(6, "Beequip", function(w, v)
		local left, right, a = w:SplitView(v, 0.57)
		local p = w:Scroll(v.host, 0, 0, left.width, v.height, 6 * 81)
		local function inspect(j)
			gear = j
			local id = "gear" .. j
			local function build(b, draft, size)
				local value = w:label(b, "", 18, 56, size - 36, 34, "ControlLabel")
				local preview = w:label(b, "", 18, 144, size - 36, 40, "Body", "Accent")
				local buttons = {}
				local function change(k)
					draft:Set(id, k)
					value.Text = "Minimum potential    " .. k
					preview.Text = k <= 3 and "Potential 3 meets this rule" or "Potential 3 is below threshold"
					for i, t in buttons do
						w:animate(t.Parent, { BackgroundTransparency = k == i and 0 or 0.68 })
					end
				end
				for i = 0, 5 do
					local u = math.floor((size - 32) / 6)
					buttons[i] = w:Action(b, tostring(i), 16 + i * u, 102, u - 4, function()
						change(i)
					end, true, 36)
				end
				change(draft:Get(id))
			end
			if not right then
				w:EditorHost(items[j], build)
				return
			end
			right:ClearAllChildren()
			local draft = UI.EditorSession.Open(R)
			local f = w:box(right, 0, 6, a, v.height)
			f.Destroying:Once(function()
				draft:Destroy()
			end)
			w:animate(f, { Position = UDim2.fromOffset(0, 0) }, "Normal")
			w:Thumbnail(f, j + 24, 14, 6, 43)
			header(w, f, items[j], 65, 10, a - 80)
			build(f, draft, a)
			w:Action(f, "Cancel", 17, 212, a / 2 - 23, function()
				inspect(j)
			end)
			w:Action(f, "Apply", a / 2 + 5, 212, a / 2 - 22, function()
				local ok, msg = draft:Apply()
				if ok then
					inspect(j)
					w:Notify("Rule updated")
				else
					w:Notify(msg)
				end
			end, true)
		end
		for j, n in items do
			local b = w:box(p, 0, (j - 1) * 81, left.width - 6, 77, 13, "Panel", 0.49)
			local detail = w:EntityCard(b, { name = n, image = j + 24 }, 7, 0, left.width - 21, function()
				inspect(j)
			end)
			w:Watch(b, "gear" .. j, function(n0)
				detail.Text = "Potential   " .. n0 .. " / 5"
			end)
		end
		if right then
			inspect(gear)
		end
	end)
	local rank = collection(priorities, false)
	local function connectRank()
		for _, r in priorities do
			R:Subscribe(r.id, function(value)
				rank.source:Update(r.id, { rank = value })
			end)
		end
	end
	connectRank()
	add(8, "Priorities", function(w, v)
		local cols = {
			{ key = "name", title = "Bee", x = 0, w = w.mobile and 0.69 or 0.47, image = true },
			{
				key = "rank",
				title = "Priority",
				x = w.mobile and 0.69 or 0.74,
				w = w.mobile and 0.3 or 0.25,
				align = "Right",
				edit = function(row, val)
					local n = tonumber(val)
					if not n or n % 1 ~= 0 or not R:Set(row.id, n, "user") then
						w:Notify("Use a whole number from 1 to 46")
					end
				end,
			},
		}
		if not w.mobile then
			table.insert(cols, { key = "rarity", title = "Rarity", x = 0.47, w = 0.27 })
		end
		w:DataTable(v.host, 0, 0, v.width, v.height, rank, {
			columns = cols,
			filterName = "Top 10",
			filter = function(r)
				return r.rank <= 10
			end,
		})
	end)
	add(7, "Session", function(w, v)
		local p, a = content(w, v, 240)
		for j, s in { "Duration", "Honey", "Pollen" } do
			w:StatCard(p, s, "—", 15, (j - 1) * 77, a - 30)
		end
		w:InlineAlert(p, "No session connected", 16, 245, a - 30)
	end)
	R:Register({ id = "list", default = { "Morning", "Evening" }, hidden = true })
	add(9, "Shortcuts", function(w, v)
		w:EditableList(v.host, 0, 0, v.width, v.height, "list")
	end)
	add(10, "Profiles", function(w, v)
		local p, a = content(w, v, 224)
		local current = w:StatCard(p, "Active profile", profile, 10, 5, a - 20)
		w:Action(p, "Select profile", 10, 91, 157, function()
			w:ProfilePicker({ "Local", "Quiet" }, function(n)
				local patch = { [pins[1]] = n == "Local", [pins[2]] = n == "Local" }
				w:Modal({
					Title = "Apply " .. n .. "?",
					Message = "Settings to update    " .. count(R:Diff(patch)),
					Callback = function(yes)
						if yes then
							R:Batch(patch, "user")
							profile = n
							current.Text = n
						end
					end,
				})
			end, "Profiles")
		end, true)
		w:Action(p, "Reset", 185, 91, 102, function()
			w:Modal({
				Title = "Reset pinned settings?",
				Message = "Restore default values for pinned settings.",
				Callback = function(yes)
					if yes then
						local patch = {}
						for id in R.pins do
							patch[id] = R.defs[id].default
						end
						R:Batch(patch, "user")
					end
				end,
			})
		end)
	end)
	add(11, "About", function(w, v)
		w:StatusIndicator(v.host, "Local preview", 10, 12, 270)
		w:InlineAlert(v.host, "Images are temporary placeholders.", 10, 57, v.width - 20)
		w:Action(v.host, "Test notification", 10, 116, 194, function()
			w:Notify("Preview ready")
		end, true)
	end)
	local ordered = {}
	for _, g in groups do
		table.insert(ordered, g)
	end
	table.sort(ordered, function(a, b)
		return a.order < b.order
	end)
	for _, group in ordered do
		local tab = group.tab
		if tab == 1 then
			for _, id in group.ids do
				R.defs[id].hidden = true
			end
			continue
		end
		local names = {
			Farming = "Fields",
			["Farm Settings"] = "Advanced",
			["Farm CocoCombo"] = "Coconuts",
			Toys = "General",
			["Robo Bear Challenge"] = "Rules",
			["Bee Priorities"] = "Ranks",
			Stickers = "Sticker rules",
			Hive = "Hive rules",
			Planters = "Settings",
			Combat = "General",
			Quests = "General",
			Debug = "Settings",
		}
		local idx = add(tab, names[group.title] or group.title:gsub(" Settings$", ""), function(w, v)
			w:RuleGroup(v, group.ids, function(id)
				local d = R.defs[id]
				w:Choose({ R.pins[id] and "Unpin" or "Pin", "Reset" }, function(choice)
					if choice == "Reset" then
						R:Reset(id)
					else
						R:Pin(id, choice == "Pin")
					end
				end, d.name)
			end)
		end)
		for _, id in group.ids do
			R.defs[id].section = idx
		end
	end
	R.defs[ids["Farm Precise"]].description = "Select the label to adjust the timer."
	local app = UI:CreateApp({
		Theme = "Amethyst",
		Registry = R,
		Assets = assets,
		Pages = pages,
		Cleanup = function()
			assets:Destroy()
			if sheet then
				sheet:Destroy()
			end
			R:Destroy()
		end,
	})
	for _, id in appearance do
		R:Subscribe(id, function(v)
			if id == "scale" then
				app.appearance.Scale = v / 100
				app.afterDrag = function()
					app:resize()
				end
				task.defer(function()
					if not app.drag and not app.dead and app.afterDrag then
						app.afterDrag = nil
						app:resize()
					end
				end)
			elseif id == "density" then
				task.defer(function()
					if not app.dead then
						app:SetDensity(v)
					end
				end)
			else
				local key = ({ glass = "Transparency", blur = "Blur", motion = "ReducedMotion", perf = "Performance" })[id]
				app.appearance[key] = id == "glass" and v / 100 or v
				app:refresh()
			end
		end)
	end
	app.appearance.Transparency = 0.12
	app:refresh()
	return app
end
show()
