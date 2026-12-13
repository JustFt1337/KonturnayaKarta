-- Run separately from Showcase, in an empty Studio client with both ModuleScripts.
local UI = require(game.ReplicatedStorage.KartaUI)
local V1 = require(game.ReplicatedStorage.Baseline)
local data = game.HttpService:JSONDecode(
	[==[[[1,"Overview","T","Stop Everything"],[2,"Farming","D","Field"],[2,"Farming","D","Field 2"],[2,"Farming","D","Field 3"],[2,"Farming","S","Field Interval (minutes)"],[2,"Farming","T","Autofarm"],[2,"Farming","T","Auto Sprinkler"],[2,"Farming","T","Auto Dig"],[2,"Farm Settings","T","Auto Pop Star"],[2,"Farm Settings","T","Auto Scorching Star"],[2,"Farm Settings","S","Maximum Scorching Score"],[2,"Farm Settings","T","Auto Line Up X-Flame"],[2,"Farm Settings","T","Auto Gummy Star"],[2,"Farm Settings","T","Farm Blooms"],[2,"Farm Settings","T","Farm Petals"],[2,"Farm Settings","T","Farm Bubbles"],[2,"Farm CocoCombo","T","Farm Coconuts"],[2,"Farm CocoCombo","T","Farm Combo Coconuts"],[2,"Farm CocoCombo","S","Maximum Combo Amount"],[2,"Farm CocoCombo","T","Change Field During Combo (Alt)"],[2,"Farm Settings","T","Farm Duped Tokens"],[2,"Farm Settings","S","Smiley Token Wait Duration (secs)"],[2,"Farm Settings","T","Farm Fires"],[2,"Farm Settings","T","Farm Fireflies"],[2,"Farm Settings","T","Farm Fuzz Bombs"],[2,"Farm Settings","T","Farm Leaves"],[2,"Farm Settings","T","Farm Marks"],[2,"Farm Settings","T","Farm Meteor Showers"],[2,"Farm Settings","T","Farm Precise"],[2,"Farm Settings","T","Farm Precise Mark"],[2,"Farm Settings","T","Track Precise"],[2,"Farm Settings","S","Minimum Time Left To Farm Precise (secs)"],[2,"Farm Settings","T","Farm Puppy Ball"],[2,"Farm Settings","T","Farm Showers"],[2,"Farm Settings","T","Farm Triangulate"],[2,"Farm Settings","T","Farm Under Clouds"],[2,"Farm Settings","T","Farm Under Balloons"],[2,"Farm Settings","T","Ignore Honey Tokens"],[2,"Farm Settings","T","Farm Near Position"],[2,"Farm Settings","D","Field Position"],[2,"Farm Settings","M","Priority Tokens"],[2,"Farm Settings","M","Allowed Duped Tokens"],[2,"Convert Settings","T","Convert Honey"],[2,"Convert Settings","S","Convert Honey At"],[2,"Convert Settings","T","Convert Hive Balloon"],[2,"Convert Settings","S","Convert Balloon At (blessing minutes)"],[2,"Convert Settings","T","Wait Before Converting"],[2,"Convert Settings","S","Time To Wait (seconds)"],[2,"Convert Settings","T","Stand In Precise Crosshair"],[2,"Convert Settings","S","Stand In Precise Crosshair At"],[2,"Convert Settings","T","Use Coconut To Convert"],[2,"Convert Settings","S","Use Coconut At Percentage"],[2,"Convert Settings","T","Use Snowflake To Convert"],[2,"Convert Settings","S","Use Snowflake At Percentage"],[2,"Convert Settings","T","Instant Convert"],[2,"Convert Settings","M","Instant Convert Type"],[2,"Convert Settings","T","Auto Honey Mask For Balloon"],[2,"Convert Settings","D","Default Mask"],[2,"Convert Settings","T","Auto Honey Mask For Honey Wreath"],[2,"Convert Settings","T","Collect Festive Blessing"],[2,"Convert Settings","T","Convert Only When In Field"],[2,"Convert Settings","T","Convert Balloon When Bag Full"],[2,"Convert Settings","T","Convert Balloon When Bag Full + 6x Bubble Bloat"],[2,"Convert Settings","T","Maintain Cool Breeze When Converting"],[2,"Convert Settings","T","Use Enzymes For Converting Balloon"],[2,"Convert Settings","T","Reset When Converting"],[2,"Guiding Star Settings","T","Auto Guiding Star"],[2,"Guiding Star Settings","M","Allowed Fields"],[2,"Sprout Settings","T","Farm Sprouts"],[2,"Sprout Settings","M","Allowed Fields"],[2,"Sprout Settings","M","Sprout Rarity"],[2,"Sprout Settings","T","Auto Plant Sprouts"],[2,"Sprout Settings","T","Collect Tokens"],[2,"Sprout Settings","T","Plant During Day Only"],[2,"Sprout Settings","T","Plant During Night Only"],[2,"Sprout Settings","X","Amount To Plant"],[2,"Natro Patterns","T","Use Pattern"],[2,"Natro Patterns","D","Pattern"],[2,"Natro Patterns","D","Pattern Start"],[2,"Natro Patterns","D","Sprinkler Position"],[2,"Natro Patterns","M","Allowed Fields"],[2,"Natro Patterns","X","Import Pattern"],[2,"Natro Patterns","X","Delete Pattern"],[2,"Face Settings","T","Face Balloons During Tidal Surge"],[2,"Face Settings","T","Face Golden Balloons During Tidal Surge"],[2,"Face Settings","T","Face Bubbles"],[2,"Face Settings","T","Face Golden Bubbles"],[2,"Face Settings","T","Face Blooms"],[2,"Face Settings","T","Face Center"],[2,"Face Settings","T","Face Fires"],[2,"Face Settings","T","Refresh Flames"],[2,"Face Settings","T","Farm With Shift Lock"],[2,"Face Settings","D","Face Method"],[2,"Face Settings","D","Shift Lock Direction"],[2,"Puffshrooms","T","Farm Puffshrooms"],[2,"Puffshrooms","T","High Level Priority"],[2,"Puffshrooms","T","Maintain 100x Blessing"],[2,"Puffshrooms","S","Minimum Level"],[2,"Puffshrooms","S","Maximum Level"],[2,"Puffshrooms","S","Minimum Time (seconds)"],[2,"Puffshrooms","D","Minimum Rarity"],[2,"Puffshrooms","M","Allowed Fields"],[2,"Puffshrooms","M","Priority Fields"],[2,"Follow Player","D","Follow Player"],[2,"Follow Player","M","Allowed Fields"],[2,"Badges","T","Farm Badges"],[2,"Badges","T","Auto Claim Badges"],[2,"Badges","M","Allowed Badges"],[2,"Badges","D","Priority"],[3,"Combat","T","Auto Demon Mask"],[3,"Combat","M","Demon Mask Whitelist"],[3,"Combat","T","Auto Stingers"],[3,"Combat","M","Stingers Whitelist"],[3,"Combat","T","Auto Star Saw"],[3,"Combat","M","Star Saw Whitelist"],[3,"Bosses","T","Wait For Baby Love"],[3,"Bosses","T","Auto Kill Tunnel Bear"],[3,"Bosses","T","Auto Kill King Beetle"],[3,"Bosses","T","Auto King Beetle Amulet"],[3,"Bosses","T","Auto Keep Old"],[3,"Monsters","T","Auto Avoid Mobs"],[3,"Monsters","T","Auto Kill Aphid"],[3,"Monsters","T","Auto Kill Ladybug"],[3,"Monsters","T","Auto Kill Rhino Beetle"],[3,"Monsters","T","Auto Kill Spider"],[3,"Monsters","T","Auto Kill Mantis"],[3,"Monsters","T","Auto Kill Scorpion"],[3,"Monsters","T","Auto Kill Werewolf"],[3,"Vicious Bee","T","Auto Kill Vicious Bee"],[3,"Vicious Bee","T","Gifted Vicious Only"],[3,"Vicious Bee","S","Min Level"],[3,"Vicious Bee","S","Max Level"],[3,"Windy Bee","T","Auto Kill Windy Bee"],[3,"Windy Bee","T","Auto Donate Cloud Vials"],[3,"Windy Bee","S","Min Level"],[3,"Windy Bee","S","Max Level"],[3,"Coconut Crab","T","Auto Kill Coconut Crab"],[3,"Coconut Crab","D","Kill Method"],[3,"Coconut Crab","T","Auto Oil"],[3,"Mondo Chick","T","Auto Kill Mondo Chick"],[3,"Mondo Chick","T","Collect Mondo Chick Loot"],[3,"Mondo Chick","S","Time To Kill Mondo Chick At (minutes)"],[3,"Mondo Chick","T","Prepare To Kill Mondo Chick"],[3,"Mondo Chick","S","Time Before Spawning (seconds)"],[3,"Ant Challenge","T","Auto Ant Challenge"],[3,"Ant Challenge","T","Auto Buy Ant Pass"],[3,"Ant Challenge","T","Auto Ant Amulet"],[3,"Ant Challenge","T","Auto Keep Old"],[3,"Commando Chick","T","Auto Kill Commando Chick"],[3,"Commando Chick","D","Kill Method"],[3,"Commando Chick","T","Respawn When Shell"],[3,"Commando Chick","T","Help Alt"],[3,"Stump Snail","T","Train Stump Snail"],[3,"Stump Snail","T","Auto Shell Amulet"],[3,"Stump Snail","T","Auto Keep Old"],[3,"Stick Bug Challenge","T","Auto Stick Bug"],[3,"Stick Bug Challenge","T","Tween In Circle"],[3,"Stick Bug Challenge","T","Destroy Totems"],[3,"Stick Bug Challenge","T","Collect Loot"],[3,"Stick Bug Challenge","T","Auto Spawn"],[3,"Stick Bug Challenge","T","Use Tickets"],[3,"Stick Bug Challenge","T","Maintain Nymph Blessing"],[3,"Stick Bug Challenge","T","Auto Stick Bug Amulet"],[3,"Stick Bug Challenge","T","Auto Keep Old"],[3,"Beesmas","T","Auto Snowbear"],[3,"Beesmas","T","Auto Robo Party"],[3,"Beesmas","T","Auto Spawn Robo Party"],[3,"Beesmas","M","Mobs To Kill"],[4,"Quests","T","Auto Quest"],[4,"Quests","M","Auto Claim Quests"],[4,"Quest Settings","D","Best Blue Field"],[4,"Quest Settings","D","Best Red Field"],[4,"Quest Settings","D","Best White Field"],[4,"Quest Settings","D","Goo Method"],[4,"Quest Settings","T","Do Xmas Quests"],[4,"Quest Settings","T","Farm Pollen"],[4,"Quest Settings","T","Farm Goo"],[4,"Quest Settings","T","Farm Mobs"],[4,"Quest Settings","T","Farm Ants"],[4,"Quest Settings","T","Farm Rage Tokens"],[4,"Quest Settings","T","Farm Puffshrooms"],[4,"Quest Settings","T","Farm Blooms"],[4,"Quest Settings","T","Do Duped Tokens"],[4,"Quest Settings","T","Do Wind Shrine"],[4,"Quest Settings","T","Do Memory Match"],[4,"Quest Settings","T","Share Jelly Beans"],[4,"Quest Settings","T","Craft Items"],[4,"Quest Settings","T","Use Toys"],[4,"Quest Settings","T","Use Tools"],[4,"Quest Settings","T","Plant Planters"],[4,"Quest Settings","M","Allowed Planters"],[4,"Main Quest Toggles","T","Auto Bee Bear"],[4,"Main Quest Toggles","T","Auto Gummy Bear"],[4,"Main Quest Toggles","T","Auto Stick Bug"],[4,"Main Quest Toggles","T","Auto Black Bear"],[4,"Main Quest Toggles","T","Auto Mother Bear"],[4,"Main Quest Toggles","T","Auto Panda Bear"],[4,"Main Quest Toggles","T","Auto Science Bear"],[4,"Main Quest Toggles","T","Auto Dapper Bear"],[4,"Main Quest Toggles","T","Auto Onett"],[4,"Main Quest Toggles","T","Auto Spirit Bear"],[4,"Repeatable Quest Toggles","T","Auto Black Bear"],[4,"Repeatable Quest Toggles","T","Auto Brown Bear"],[4,"Repeatable Quest Toggles","T","Auto Bucko Bee"],[4,"Repeatable Quest Toggles","T","Auto Riley Bee"],[4,"Repeatable Quest Toggles","T","Auto Honey Bee"],[4,"Repeatable Quest Toggles","T","Auto Polar Bear"],[4,"Feed Settings","T","Feed Bees"],[4,"Feed Settings","T","Level Up Bees"],[4,"Feed Settings","T","Purchase Treats To Level Up"],[4,"Feed Settings","T","Use Royal Jelly"],[4,"Feed Settings","M","Allowed Bees To RJ"],[5,"Planters","T","Auto Planters"],[5,"Planters","D","Method"],[5,"Planter 1","T","Auto Harvest"],[5,"Planter 2","T","Auto Harvest"],[5,"Planter 3","T","Auto Harvest"],[5,"Planter 1","T","Auto Plant"],[5,"Planter 2","T","Auto Plant"],[5,"Planter 3","T","Auto Plant"],[5,"Planter 1","T","Farm In Field"],[5,"Planter 1","T","Don't Harvest Smoking"],[5,"Planter 2","T","Don't Harvest Smoking"],[5,"Planter 3","T","Don't Harvest Smoking"],[5,"Planter 1","D","Planter"],[5,"Planter 2","D","Planter"],[5,"Planter 3","D","Planter"],[5,"Planter 1","D","Field 1"],[5,"Planter 2","D","Field 1"],[5,"Planter 3","D","Field 1"],[5,"Planter 1","D","Field 2"],[5,"Planter 1","D","Field 3"],[5,"Planter 1","D","Field 4"],[5,"Planter 2","D","Field 2"],[5,"Planter 2","D","Field 3"],[5,"Planter 2","D","Field 4"],[5,"Planter 3","D","Field 2"],[5,"Planter 3","D","Field 3"],[5,"Planter 3","D","Field 4"],[5,"Planter 1","T","Harvest At Percentage"],[5,"Planter 2","T","Harvest At Percentage"],[5,"Planter 3","T","Harvest At Percentage"],[5,"Planter 1","S","Harvest At"],[5,"Planter 2","S","Harvest At"],[5,"Planter 3","S","Harvest At"],[5,"Planter 1","T","Harvest After Time"],[5,"Planter 2","T","Harvest After Time"],[5,"Planter 3","T","Harvest After Time"],[5,"Planter 1","S","Time To Harvest (hours)"],[5,"Planter 2","S","Time To Harvest (hours)"],[5,"Planter 3","S","Time To Harvest (hours)"],[5,"Nectar","T","Farm In Field"],[5,"Nectar","T","Don't Harvest Smoking"],[5,"Nectar","T","Ignore Field Degradation"],[5,"Nectar","D","Preset"],[5,"Nectar","M","Allowed Planters"],[5,"Nectar","M","Allowed Fields"],[5,"Nectar","T","Harvest At Percentage"],[5,"Nectar","S","Harvest At"],[5,"Nectar","T","Harvest After Time"],[5,"Nectar","S","Time To Harvest (hours)"],[5,"Nectar","T","Comforting Nectar"],[5,"Nectar","T","Motivating Nectar"],[5,"Nectar","T","Satisfying Nectar"],[5,"Nectar","T","Refreshing Nectar"],[5,"Nectar","T","Invigorating Nectar"],[5,"Nectar","S","Comforting Priority"],[5,"Nectar","S","Motivating Priority"],[5,"Nectar","S","Satisfying Priority"],[5,"Nectar","S","Refreshing Priority"],[5,"Nectar","S","Invigorating Priority"],[5,"Nectar","S","Comforting Minimum"],[5,"Nectar","S","Motivating Minimum"],[5,"Nectar","S","Satisfying Minimum"],[5,"Nectar","S","Refreshing Minimum"],[5,"Nectar","S","Invigorating Minimum"],[5,"Cycle 1","T","Harvest At Percentage"],[5,"Cycle 2","T","Harvest At Percentage"],[5,"Cycle 3","T","Harvest At Percentage"],[5,"Cycle 4","T","Harvest At Percentage"],[5,"Cycle 5","T","Harvest At Percentage"],[5,"Cycle 1","S","Harvest At"],[5,"Cycle 2","S","Harvest At"],[5,"Cycle 3","S","Harvest At"],[5,"Cycle 4","S","Harvest At"],[5,"Cycle 5","S","Harvest At"],[5,"Cycle 1","T","Harvest After Time"],[5,"Cycle 2","T","Harvest After Time"],[5,"Cycle 3","T","Harvest After Time"],[5,"Cycle 4","T","Harvest After Time"],[5,"Cycle 5","T","Harvest After Time"],[5,"Cycle 1","S","Time To Harvest (hours)"],[5,"Cycle 2","S","Time To Harvest (hours)"],[5,"Cycle 3","S","Time To Harvest (hours)"],[5,"Cycle 4","S","Time To Harvest (hours)"],[5,"Cycle 5","S","Time To Harvest (hours)"],[5,"Cycle 1","T","Don't Harvest Smoking"],[5,"Cycle 2","T","Don't Harvest Smoking"],[5,"Cycle 3","T","Don't Harvest Smoking"],[5,"Cycle 4","T","Don't Harvest Smoking"],[5,"Cycle 5","T","Don't Harvest Smoking"],[5,"Cycle 1","D","Planter1"],[5,"Cycle 1","D","Planter2"],[5,"Cycle 1","D","Planter3"],[5,"Cycle 2","D","Planter1"],[5,"Cycle 2","D","Planter2"],[5,"Cycle 2","D","Planter3"],[5,"Cycle 3","D","Planter1"],[5,"Cycle 3","D","Planter2"],[5,"Cycle 3","D","Planter3"],[5,"Cycle 4","D","Planter1"],[5,"Cycle 4","D","Planter2"],[5,"Cycle 4","D","Planter3"],[5,"Cycle 5","D","Planter1"],[5,"Cycle 5","D","Planter2"],[5,"Cycle 5","D","Planter3"],[5,"Cycle 1","D","Field1"],[5,"Cycle 1","D","Field2"],[5,"Cycle 1","D","Field3"],[5,"Cycle 2","D","Field1"],[5,"Cycle 2","D","Field2"],[5,"Cycle 2","D","Field3"],[5,"Cycle 3","D","Field1"],[5,"Cycle 3","D","Field2"],[5,"Cycle 3","D","Field3"],[5,"Cycle 4","D","Field1"],[5,"Cycle 4","D","Field2"],[5,"Cycle 4","D","Field3"],[5,"Cycle 5","D","Field1"],[5,"Cycle 5","D","Field2"],[5,"Cycle 5","D","Field3"],[5,"Monthly Rewards","T","Auto Monthly Rewards"],[5,"Monthly Rewards","T","Farm Super Smoothie"],[5,"Monthly Rewards","T","Farm Swirled Wax"],[5,"Monthly Rewards","M","Swirled Wax Planters"],[5,"Monthly Rewards","T","Farm Caustic Wax"],[5,"Monthly Rewards","M","Caustic Wax Planters"],[6,"Toys","T","Auto Toys"],[6,"Toys","T","Allow Gather Interrupt"],[6,"Toys","S","Amount Of Conversions"],[6,"Toys","M","Gather Interrupt Whitelist"],[6,"Beesmas","T","Auto Beesmas Feast"],[6,"Beesmas","T","Auto Candles"],[6,"Beesmas","T","Auto Gingerbread House"],[6,"Beesmas","T","Auto Onett's Lid Art"],[6,"Beesmas","T","Auto Samovar"],[6,"Beesmas","T","Auto Stockings"],[6,"Beesmas","T","Auto Snow Machine"],[6,"Gummy Beacon","T","Auto Gummy Beacon"],[6,"Gummy Beacon","T","Auto Activate"],[6,"Gummy Beacon","M","Allowed Fields"],[6,"Miscellaneous","T","Auto Honeystorm"],[6,"Miscellaneous","T","Auto Wealth Clock"],[6,"Miscellaneous","T","Auto Sprout Summoner"],[6,"Miscellaneous","T","Auto Meteor Shower"],[6,"Boosters","T","Auto Boosters"],[6,"Boosters","T","Require Field Booster"],[6,"Boosters","M","Blue Fields"],[6,"Boosters","M","Red Fields"],[6,"Boosters","M","White Fields"],[6,"Boosters","M","Allowed Boosters"],[6,"Boosters","S","Minimum Field Boost To Farm"],[6,"Boosters","S","Wanted Field Boost"],[6,"Boosters","T","Auto Glitter"],[6,"Boosters","S","Glitter Interval (Minutes)"],[6,"Auto Blender","T","Auto Blender"],[6,"Auto Blender","T","Auto Claim Finished Items"],[6,"Auto Blender","D","Item To Craft"],[6,"Auto Blender","X","Enter craft quantity"],[6,"Dispensers","T","Auto Blueberry Dispenser"],[6,"Dispensers","T","Auto Honey Dispenser"],[6,"Dispensers","T","Auto Strawberry Dispenser"],[6,"Dispensers","T","Auto Treat Dispenser"],[6,"Dispensers","T","Auto Coconut Dispenser"],[6,"Dispensers","T","Auto Ant Pass Dispenser"],[6,"Dispensers","T","Auto Robo Pass Dispenser"],[6,"Dispensers","T","Auto Royal Jelly Dispenser"],[6,"Dispensers","T","Auto Glue Dispenser"],[6,"Memory Match","M","Blacklisted Items"],[6,"Memory Match","T","Auto Memory Match"],[6,"Memory Match","T","Auto Mega Memory Match"],[6,"Memory Match","T","Auto Night Memory Match"],[6,"Memory Match","T","Auto Extreme Memory Match"],[6,"Memory Match","T","Auto Winter Memory Match"],[6,"Wind Shrine","T","Auto Wind Shrine"],[6,"Wind Shrine","T","Farm Winds"],[6,"Wind Shrine","M","Allowed Fields"],[6,"Wind Shrine","X","Item Name"],[6,"Wind Shrine","X","Amount"],[6,"Materials","T","Auto Use Materials"],[6,"Stickers","T","Auto Sticker Stacker"],[6,"Stickers","D","Stack Method"],[6,"Stickers","D","Manage Stacker Stickers"],[6,"Stickers","X","Add Sticker"],[6,"Stickers","T","Auto Delete Stickers"],[6,"Stickers","D","Manage Discard Stickers"],[6,"Stickers","X","Add Sticker"],[6,"Stickers","T","Auto Sticker Printer"],[6,"Stickers","M","Egg Types"],[6,"Stickers","T","Auto Collect Hidden Stickers"],[6,"Progression","T","Auto Progression"],[6,"Progression","T","Show Blender Messages"],[6,"Progression","X","Import Route (JSON)"],[6,"Dapper Bear Shop","T","Auto Buy Beequips"],[6,"Dapper Bear Shop","S","Allowed Slots"],[6,"Dapper Bear Shop","T","Auto Delete Beequips"],[6,"Dapper Bear Shop","T","Show Real Potential"],[6,"Nectar Condenser","T","Auto Nectar Condenser"],[6,"Nectar Condenser","M","Nectars"],[6,"Auto Moon Amulet","T","Auto Moon Amulet"],[6,"Auto Star Amulet","T","Auto Star Amulet"],[6,"Auto Star Amulet","T","Roll Double Passive"],[6,"Hive","T","Auto Royal Jelly"],[6,"Hive","T","Stop On Any Gifted"],[6,"Hive","M","Bee Types"],[6,"Hive","M","Stop On Bee Rarity"],[6,"Hive","T","Auto Gifted Basic Bee"],[6,"Hive","T","Auto Mutations"],[6,"Hive","T","Feed Neonberry"],[6,"Hive","D","Feed Type"],[6,"Hive","S","Bitterberry Feed Amount"],[6,"Hive","M","Bee Types"],[8,"Robo Bear Challenge","T","Auto RBC"],[8,"Bee Priorities","T","Bee Priorities"],[8,"Robo Bear Challenge","M","Drives To Buy"],[8,"Robo Bear Challenge","M","Drives To Use"],[8,"Robo Bear Challenge","T","Quit After Round"],[8,"Robo Bear Challenge","T","Disable RBC After Round"],[8,"Robo Bear Challenge","S","Maximum Round"],[8,"Robo Bear Challenge","T","Auto Buy Robo Pass"],[8,"Robo Bear Challenge","S","Purchase Cooldown (mins)"],[8,"Robo Bear Challenge","T","Maintain 10x Precision"],[8,"Robo Bear Challenge","S","Minimum Round"],[8,"Robo Bear Challenge","T","Reroll Bees For Digital"],[8,"Robo Bear Challenge","S","Maximum Rerolls"],[8,"Robo Bear Challenge","T","Kill Gold Cogmowers"],[8,"Robo Bear Challenge","T","Track Mobs"],[8,"Robo Bear Challenge","T","Auto Use Materials"],[8,"Quest Settings","D","Best Blue Field"],[8,"Quest Settings","D","Best Red Field"],[8,"Quest Settings","D","Best White Field"],[8,"Quest Settings","D","Goo Method"],[8,"Quest Settings","T","Auto Homepage"],[8,"Quest Settings","S","Minimum Level"],[8,"Quest Settings","T","Choose Highest Cog Quest"],[8,"Quest Settings","T","Allow Convert For Cogs"],[8,"Quest Settings","S","Maximum Round For Cog Quest"],[8,"Quest Settings","T","Reroll If Hive Color Not Met"],[8,"Quest Settings","S","Minimum Round For Reroll"],[8,"Upgrade Settings","T","Buy Cog Upgrades"],[8,"Upgrade Settings","T","Auto Buy Upgrades"],[8,"Upgrade Settings","T","Reroll After Buying"],[8,"Upgrade Settings","S","Maximum Rerolls"],[8,"Equipment Settings","T","Auto Equip Mask"],[8,"Equipment Settings","S","Minimum Round"],[8,"Equipment Settings","D","Best Blue Mask"],[8,"Equipment Settings","D","Best Red Mask"],[8,"Equipment Settings","D","Best White Mask"],[8,"Equipment Settings","T","Auto Equip Tool"],[8,"Equipment Settings","S","Minimum Round"],[8,"Equipment Settings","D","Best Blue Tool"],[8,"Equipment Settings","D","Best Red Tool"],[8,"Equipment Settings","D","Best White Tool"],[8,"Amulet Settings","T","Auto Cog Amulet"],[8,"Amulet Settings","T","Auto Keep Old"],[9,"Dashboard Settings","T","Enabled"],[9,"Dashboard Settings","X","API Key"],[10,"Movement","D","Movement"],[10,"Movement","T","Use Red Cannon"],[10,"Movement","T","Use Jump Shortcuts"],[10,"Movement","T","Enable Walk Speed"],[10,"Movement","T","Dynamic Walk Speed"],[10,"Movement","S","Walk Speed"],[10,"Movement","S","Walk Speed Multiplier"],[10,"Movement","S","Tween Speed"],[10,"Settings","D","Selected Config"],[10,"Settings","X","Autoload For Username"],[10,"Settings","X","Rename Config"],[10,"Settings","D","Create Config"],[10,"Settings","X","Import Config"],[11,"Debug","T","Anonymous Mode"],[11,"Debug","T","Farm Multiple Fields"],[11,"Debug","T","Mobile Toggle Button"],[11,"Debug","T","Show Atlas Console"],[11,"Debug","T","Auto Rejoin"],[11,"Anti Lag","T","Hide Tokens"],[11,"Anti Lag","T","Hide Particles"],[11,"Anti Lag","T","Hide Precise Targets"],[11,"Anti Lag","T","Hide Duped Tokens"],[11,"Anti Lag","T","Hide Marks"],[11,"Anti Lag","T","Hide Bees"],[11,"Anti Lag","T","Hide Flowers"],[11,"Anti Lag","T","Destroy Balloons"],[11,"Anti Lag","T","Destroy Textures"],[11,"Anti Lag","T","Destroy Decorations"],[11,"Anti Lag","T","Disable 3D Rendering"],[11,"Anti Lag","T","Hide Other Players"],[11,"Anti Lag","T","Hide BSS UI"],[11,"Anti Lag","T","Anti Lag"],[11,"Detected Features","T","Run without autofarm"],[11,"Detected Features","T","Fast Shower Tween"],[11,"Detected Features","T","Fast Coconut Tween"],[11,"Detected Features","T","Fast Tween To Rares"],[11,"Detected Features","M","Rares List"],[8,"Bee Priorities","S","Basic"],[8,"Bee Priorities","S","Bomber"],[8,"Bee Priorities","S","Brave"],[8,"Bee Priorities","S","Bumble"],[8,"Bee Priorities","S","Cool"],[8,"Bee Priorities","S","Hasty"],[8,"Bee Priorities","S","Looker"],[8,"Bee Priorities","S","Rad"],[8,"Bee Priorities","S","Rascal"],[8,"Bee Priorities","S","Stubborn"],[8,"Bee Priorities","S","Bubble"],[8,"Bee Priorities","S","Bucko"],[8,"Bee Priorities","S","Commander"],[8,"Bee Priorities","S","Demo"],[8,"Bee Priorities","S","Exhausted"],[8,"Bee Priorities","S","Fire"],[8,"Bee Priorities","S","Frosty"],[8,"Bee Priorities","S","Honey"],[8,"Bee Priorities","S","Rage"],[8,"Bee Priorities","S","Riley"],[8,"Bee Priorities","S","Shocked"],[8,"Bee Priorities","S","Baby"],[8,"Bee Priorities","S","Carpenter"],[8,"Bee Priorities","S","Demon"],[8,"Bee Priorities","S","Diamond"],[8,"Bee Priorities","S","Lion"],[8,"Bee Priorities","S","Music"],[8,"Bee Priorities","S","Ninja"],[8,"Bee Priorities","S","Shy"],[8,"Bee Priorities","S","Buoyant"],[8,"Bee Priorities","S","Fuzzy"],[8,"Bee Priorities","S","Precise"],[8,"Bee Priorities","S","Spicy"],[8,"Bee Priorities","S","Tadpole"],[8,"Bee Priorities","S","Vector"],[8,"Bee Priorities","S","Bear"],[8,"Bee Priorities","S","Cobalt"],[8,"Bee Priorities","S","Crimson"],[8,"Bee Priorities","S","Digital"],[8,"Bee Priorities","S","Festive"],[8,"Bee Priorities","S","Gummy"],[8,"Bee Priorities","S","Photon"],[8,"Bee Priorities","S","Puppy"],[8,"Bee Priorities","S","Tabby"],[8,"Bee Priorities","S","Vicious"],[8,"Bee Priorities","S","Windy"]]]==]
)
local function bench()
	local run = game:GetService("RunService")
	local function count(t)
		local s = 0
		for _ in t do
			s += 1
		end
		return s
	end
	local function tweens(w)
		local n = 0
		for _, s in w.running do
			n += count(s)
		end
		return n
	end
	local function ms(t)
		return math.round(10000 * (os.clock() - t)) / 10
	end
	local out = {}
	local tabs =
		{ "Home", "Farming", "Combat", "Quests", "Planters", "Toys", "Stats", "RBC", "Dashboard", "Config", "Debug" }
	for version = 1, 2 do
		local results = {}
		out[version] = results
		local start = os.clock()
		local w, r
		local ids = {}
		local nav = {}
		if version == 1 then
			w = V1:CreateWindow({ Theme = "Amethyst" })
			for i, name in tabs do
				local tab = w:AddTab({ Name = name })
				nav[i] = tab
				local section = tab:AddSubTab({ Name = "Settings" }):AddSection({ Name = name })
				local groups = {}
				for k, row in data do
					if row[1] == i then
						local g = groups[row[2]] or section:AddGroup({ Name = row[2] })
						groups[row[2]] = g
						local method = ({
							T = "AddToggle",
							S = "AddSlider",
							D = "AddDropdown",
							M = "AddMultiDropdown",
							X = "AddTextBox",
						})[row[3]]
						ids[k] = g[method](g, { Name = row[4], Items = { "A", "B" } })
					end
				end
			end
		else
			r = UI.SettingsRegistry.new()
			for i, name in tabs do
				local rows = {}
				for k, row in data do
					if row[1] == i then
						local id = "item" .. k
						local kind = row[3]
						r:Register({
							id = id,
							name = row[4],
							path = name .. " / " .. row[2],
							kind = kind,
							items = { "A", "B" },
							default = ({ T = false, S = 0, X = "", M = {}, D = "A" })[kind],
						})
						table.insert(rows, id)
					end
				end
				nav[i] = { name = name, sections = { {
					name = "Settings",
					build = function(app, v)
						app:RuleGroup(v, rows)
					end,
				} } }
			end
			w = UI:CreateApp({ Registry = r, Pages = nav, Theme = "Amethyst" })
		end
		results.build = ms(start)
		results.tree = #w.gui:GetDescendants()
		run.RenderStepped:Wait()
		run.RenderStepped:Wait()
		results.ready = ms(start)
		local function page(i)
			if r then
				w:Show(i, 1)
			else
				nav[i]:Select()
			end
		end
		local t = os.clock()
		page(2)
		results.open = ms(t)
		run.RenderStepped:Wait()
		results.firstFrame = ms(t)
		task.wait(0.55)
		results.farm = #w.gui:GetDescendants()
		local times = {}
		local peak = 0
		for i = 1, 180 do
			if i % 10 == 0 then
				page(i / 10 % 11 + 1)
			end
			if i % 30 == 0 then
				w:SetTheme(({ "Pearl", "Glacier", "Aurora", "Honey", "Obsidian", "Amethyst" })[i / 30])
			end
			if r then
				r:Set("item14", i % 2 == 0)
			else
				ids[14]:Set(i % 2 == 0, true)
			end
			peak = math.max(peak, tweens(w))
			local dt = run.RenderStepped:Wait()
			table.insert(times, math.round(dt * 10000) / 10)
		end
		table.sort(times)
		results.median = times[90]
		results.p95 = times[171]
		results.peak = peak
		task.wait(0.6)
		results.tweens = tweens(w)
		results.subs = r and r.count or "n/a"
		results.final = #w.gui:GetDescendants()
		w:Destroy()
		task.wait(0.22)
		results.subsAfter = r and r.count or "n/a"
		results.connectionsAfter = #w.connections
	end
	local r = UI.SettingsRegistry.new()
	r:Register({ id = "v", default = 0 })
	local w = UI:CreateApp({ Registry = r, Pages = { { name = "Home", sections = {
		{ name = "Overview", build = function() end },
	} } } })
	local cycles = {}
	for i = 0, 30 do
		if i > 0 then
			local session = w:EditorHost("Test", function(p, d)
				w:Watch(p, "v", function() end)
				d:Set("v", i)
			end)
			if i % 2 == 0 then
				assert(session:Apply())
			end
			w:Close()
		end
		if i % 10 == 0 then
			task.wait(0.85)
			table.insert(cycles, { i, math.round(gcinfo()), #w.gui:GetDescendants(), r.count, tweens(w) })
		else
			task.wait(0.025)
		end
	end
	local gallery = {}
	for _, n in { 50, 500, 2000 } do
		local data = {}
		for i = 1, n do
			table.insert(data, { id = tostring(i), name = "Card " .. i })
		end
		local model = UI.CollectionModel.new(UI.EntitySource.new(data), true)
		local p = w:box(w.root, 20, 90, 620, 300)
		local start = os.clock()
		local scroll = w:ImageGrid(p, 0, 0, 620, 300, model, {})
		local build = ms(start)
		task.wait(0.1)
		scroll.CanvasPosition = Vector2.new(0, 20000)
		task.wait(0.08)
		model.query = "card"
		local t = os.clock()
		local result = model:Rows()
		table.insert(gallery, { n, build, #p:GetDescendants(), #result, ms(t) })
		p:Destroy()
		task.wait()
	end
	w:Destroy()
	return { runs = out, cycles = cycles, gallery = gallery }
end
print(game.HttpService:JSONEncode(bench()))
