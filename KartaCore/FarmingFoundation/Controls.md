# Реестр элементов Farming

[Сравнение поведения](Farming.md) · [границы исследования](README.md)

Каждая строка сопоставляет точки создания UI на фиксированном срезе. Число слева от типа — номер строки в соответствующем исходнике. Прочерк означает отсутствие прямой пары в просмотренной вкладке. Учитываются сезонные ветви, подписи и отдельные кнопки. Это не число одновременно видимых контролов. Имена ключей приведены для прямой привязки, произвольные обработчики разобраны в матрице. У Allowed Fields обычно хранится список исключённых полей. У Priority Fields хранится положительный выбор.

В К 111 объявлений, в A 102 с учётом Configure Boosts. Отдельно показаны три переключателя Debug → Boost Assist. Farm CocoCombo в A находится в Farm Settings, там же у A расположен Sprinkler Position. Внешний переключатель нескольких полей см. в матрице.

## Farming

| К · release | A · R6 |
|---|---|
| 71184 Dropdown · Field · `autofarm.field1` | 66825 Dropdown · Field 1 · `autofarm.field1` |
| 71192 Dropdown · Field 2 · `autofarm.field2` | 66828 Dropdown · Field 2 · `autofarm.field2` |
| 71203 Dropdown · Field 3 · `autofarm.field3` | 66832 Dropdown · Field 3 · `autofarm.field3` |
| 71213 Slider · Field Interval (minutes) · `autofarm.fieldinterval` | 66836 Slider · Field Interval (minutes) · `autofarm.fieldinterval` |
| 71217 Switch · Autofarm · `autofarm.enabled` | 66839 Toggle · Autofarm · `autofarm.enabled` |
| 71226 Switch · Auto Sprinkler · `autofarm.autosprinkler` | 66844 Toggle · Auto Sprinkler · `autofarm.sprinklers` |
| 71245 Switch · Auto Dig · `autofarm.autodig` | 66847 Toggle · Auto Dig · `autofarm.autodig` |

## Farm Settings

| К · release | A · R6 |
|---|---|
| 71262 Switch · Auto Pop Star · `autofarm.autopopstar` | 66885 Toggle · Auto Pop Star · `autofarm.pop` |
| 71264 Switch · Auto Scorching Star · `autofarm.autoscorchingstar` | 66869 Toggle · Auto Scorching Star · `autofarm.scorching` |
| 71268 Slider · Maximum Scorching Score · `autofarm.scorchingscore` | 66874 Slider · Maximum Scorching Score · `autofarm.scorchingscore` |
| 71269 Switch · Auto Line Up X-Flame · `autofarm.autoxflame` | 66877 Toggle · Auto Line Up X-Flame (When >= 18) · `autofarm.xflame` |
| 71270 Switch · Auto Gummy Star · `autofarm.autogummystar` | 66890 Toggle · Auto Gummy Star · `autofarm.gummy` |
| 71272 Switch · Farm Blooms · `autofarm.farmblooms` | 66891 Toggle · Farm Blooms · `autofarm.blooms` |
| 71276 Switch · Farm Petals · `autofarm.farmpetals` | 66895 Toggle · Farm Petals · `autofarm.petals` |
| 71277 Switch · Farm Bubbles · `autofarm.farmbubbles` | 66896 Toggle · Farm Bubbles · `autofarm.bubbles` |
| 71283 Switch · Farm Duped Tokens · `autofarm.farmdupedtokens` | 66918 Toggle · Farm Duped Tokens · `autofarm.dupedtokens` |
| 71287 Slider · Smiley Token Wait Duration (secs) · `autofarm.smileytime` | — |
| 71289 Switch · Farm Fires · `autofarm.farmfires` | 66924 Toggle · Farm Fires · `autofarm.flames` |
| 71293 Switch · Farm Fireflies · `autofarm.farmfireflies` | — |
| 71297 Switch · Farm Fuzz Bombs · `autofarm.farmfuzzbombs` | 66929 Toggle · Farm Fuzz Bombs · `autofarm.fuzzbombs` |
| 71299 Switch · Farm Leaves · `autofarm.farmleaves` | 66930 Toggle · Farm Leaves · `autofarm.leaves` |
| 71303 Switch · Farm Marks · `autofarm.farmmarks` | 66931 Toggle · Farm Marks · `autofarm.marks` |
| 71307 Switch · Farm Meteor Showers · `autofarm.farmmeteorshowers` | — |
| 71309 Switch · Farm Precise · `autofarm.farmprecise` | 66935 Toggle · Farm Precise · `autofarm.precise` |
| 71313 Switch · Farm Precise Mark · `autofarm.farmprecisemark` | 66940 Toggle · Farm Precise Mark · `autofarm.precisemark` |
| 71317 Switch · Track Precise · `autofarm.trackprecise` | — |
| 71330 Slider · Minimum Time Left To Farm Precise (secs) · `autofarm.precisemin` | — |
| 71332 Switch · Farm Puppy Ball · `autofarm.farmpuppyball` | — |
| 71351 Switch · Farm Showers · `autofarm.farmshowers` | 66951 Toggle · Farm Showers · `autofarm.showers` |
| 71352 Switch · Farm Triangulate · `autofarm.farmtriangulate` | — |
| 71354 Switch · Farm Under Clouds · `autofarm.farmclouds` | 66956 Toggle · Farm Under Clouds · `autofarm.clouds` |
| 71358 Switch · Farm Under Balloons · `autofarm.farmballoons2` | 66957 Toggle · Farm Under Balloons · `autofarm.balloons` |
| 71363 Switch · Ignore Honey Tokens · `autofarm.ignorehoneytokens` | 66961 Toggle · Ignore Honey Tokens · `autofarm.ignorehoney` |
| 71364 Switch · Farm Near Position · `autofarm.farmposenabled` | — |
| 71365 Dropdown · Field Position · `autofarm.farmposition` | — |
| 71416 Dropdown · Priority Tokens · `autofarm.prioritytokens` | 67008 Dropdown · Priority Tokens · `autofarm.priority` |
| 71440 Dropdown · Allowed Duped Tokens · `autofarm.dupedtokens` | 67036 Dropdown · Allowed Duped Tokens · `autofarm.dupedtokens2` |
| — | 66882 Slider · Minimum Scorching Tokens To Line Up · `autofarm.xflametokens` |
| — | 66917 Label · Set this to 100 to always farm |
| — | 66922 Toggle · Require Boosts For Smiley · `autofarm.smileyboosts` |
| — | 66948 Toggle · Stand In Mark To Build Scorching Boost Tokens · `autofarm.precisemarkstand` |
| — | 67007 Label · Some tokens like inspire are enabled by default |
| — | 66923 Button · Configure Boosts · `autofarm.smileyboosts2` |

## Farm CocoCombo

| К · release | A · R6 |
|---|---|
| 71278 Switch · Farm Coconuts · `autofarm.farmcoconuts` | 66901 Toggle · Farm Coconuts · `autofarm.coconuts` |
| 71279 Switch · Farm Combo Coconuts · `autofarm.farmcombococonuts` | 66906 Toggle · Farm Combo Coconuts · `autofarm.combococonuts` |
| 71280 Slider · Maximum Combo Amount · `autofarm.comboamount` | 66914 Slider · Maximum Combo Amount · `autofarm.comboamount` |
| 71281 Switch · Change Field During Combo (Alt) · `autofarm.combofield` | 66911 Toggle · Change Field (Alt) · `autofarm.combofield` |

## Convert Settings

| К · release | A · R6 |
|---|---|
| 71446 Switch · Convert Honey · `convert.convertHoney` | 67066 Toggle · Convert Honey · `convert.honey` |
| 71447 Slider · Convert Honey At · `convert.convertHoneyAt` | 67067 Slider · Convert Honey At · `convert.honeyat` |
| 71448 Switch · Convert Hive Balloon · `convert.convertHiveBalloon` | 67070 Toggle · Convert Hive Balloon · `convert.balloon` |
| 71449 Slider · Convert Balloon At (blessing minutes) · `convert.convertHiveBalloonAt` | 67072 Slider · Convert Balloon At (blessing minutes) · `convert.balloonat` |
| 71450 Switch · Wait Before Converting · `convert.waitBeforeConverting` | 67075 Toggle · Wait Before Converting · `convert.wait` |
| 71451 Slider · Time To Wait (seconds) · `convert.timeToWait` | 67076 Slider · Time To Wait (seconds) · `convert.waittime` |
| 71453 Switch · Stand In Precise Crosshair · `convert.standInPrecise` | 67079 Toggle · Stand In Precise Crosshair · `convert.precisestand` |
| 71457 Slider · Stand In Precise Crosshair At · `convert.standInPreciseAt` | 67085 Slider · Stand In Precise Crosshair At · `convert.precisestandat` |
| 71458 Switch · Use Coconut To Convert · `convert.coconut` | 67088 Toggle · Use Coconut To Convert · `convert.coconut` |
| 71459 Slider · Use Coconut At Percentage · `convert.coconutAt` | 67089 Slider · Use Coconut At Percentage · `convert.coconutat` |
| 71462 Switch · Use Snowflake To Convert · `beesmas.snowflake` | 67094 Toggle · Use Snowflake To Convert · `beesmas.snowflake` |
| 71463 Slider · Use Snowflake At Percentage · `beesmas.snowflakeAt` | 67096 Slider · Use Snowflake At Percentage · `beesmas.snowflakeat` |
| 71466 Switch · Instant Convert · `convert.instantToggle` | 67101 Toggle · Instant Convert · `convert.instant` |
| 71477 Dropdown · Instant Convert Type · `convert.instantType` | 67118 Dropdown · Instant Convert Type · `convert.instants` |
| 71478 Switch · Auto Honey Mask For Balloon · `convert.autoHoneyMask` | 67122 Toggle · Auto Honey Mask For Balloon · `convert.honeymask` |
| 71479 Dropdown · Default Mask · `convert.defaultMask` | 67129 Dropdown · Default Mask · `convert.defaultmask` |
| 71482 Switch · Auto Honey Mask For Honey Wreath · `beesmas.honeymaskforwreath` | 67126 Toggle · Auto Honey Mask For Honey Wreath · `beesmas.honeymaskwreath` |
| 71485 Switch · Collect Festive Blessing · `convert.festivegift` | 67155 Toggle · Collect Festive Blessing · `convert.festivegift` |
| 71486 Switch · Convert Only When In Field · `convert.convertField` | 67156 Toggle · Convert Only When In Field · `convert.convertfield` |
| 71487 Switch · Convert Balloon When Bag Full · `convert.alwaysConvertBalloon` | 67151 Toggle · Convert Balloon When Bag Full · `convert.balloonbag` |
| 71488 Switch · Convert Balloon When Bag Full + 6x Bubble Bloat · `convert.convert6xBubbleBloat` | 67152 Toggle · Require Max Bubble Bloat · `convert.balloonbloat` |
| 71491 Switch · Maintain Cool Breeze When Converting · `beesmas.coolbreeze` | 67159 Toggle · Maintain Cool Breeze When Converting · `beesmas.coolbreeze` |
| 71494 Switch · Use Enzymes For Converting Balloon · `convert.useEnzymesBalloon` | 67162 Toggle · Use Enzymes For Converting Balloon · `convert.enzymes` |
| 71495 Switch · Reset When Converting · `convert.resetWhenConverting` | 67163 Toggle · Reset When Converting · `convert.resetconvert` |

## Guiding Star Settings

| К · release | A · R6 |
|---|---|
| 71496 Switch · Auto Guiding Star · `autofarm.autoguidingstar` | 67173 Toggle · Farm Guiding Star · `autofarm.guiding` |
| 71497 Dropdown · Allowed Fields · `autofarm.guidingfieldblacklist` | 67185 Dropdown · Allowed Fields · `autofarm.guidingfieldsbl` |

## Sprout Settings

| К · release | A · R6 |
|---|---|
| 71499 Switch · Farm Sprouts · `sprouts.enabled` | 67194 Toggle · Farm Sprouts · `sprouts.enabled` |
| 71524 Dropdown · Allowed Fields · `sprouts.fieldsblacklist` | 67195 Dropdown · Allowed Fields · `sprouts.fieldsbl` |
| 71525 Dropdown · Sprout Rarity · `sprouts.rarity3` | 67200 Dropdown · Sprout Rarity · `sprouts.raritybl` |
| 71526 Switch · Auto Plant Sprouts · `sprouts.plant` | 67219 Toggle · Auto Plant Sprouts · `sprouts.plant` |
| 71527 Switch · Collect Tokens · `sprouts.collect` | 67226 Toggle · Collect Tokens · `sprouts.collect` |
| 71528 Switch · Plant During Day Only · `sprouts.plantday` | 67220 Toggle · Day Only · `sprouts.plantday` |
| 71529 Switch · Plant During Night Only · `sprouts.plantnight` | 67223 Toggle · Night Only · `sprouts.plantnight` |
| 71531 TextBox · Amount To Plant | 67227 TextBox · Amount To Plant · `sprouts.amount` |
| 71547 Label · Amount Left:  | 67243 Label · Amount Left: 0? |

## Natro Patterns

| К · release | A · R6 |
|---|---|
| 71551 Switch · Use Pattern · `autofarm.patternenabled` | — |
| 71552 Dropdown · Pattern · `autofarm.pattern` | — |
| 71566 Dropdown · Pattern Start · `autofarm.patternstart` | — |
| 71567 Dropdown · Sprinkler Position · `autofarm.sprinklerpos` | 67052 Dropdown · Sprinkler Position · `autofarm.sprinklerpos` |
| 71568 Dropdown · Allowed Fields · `autofarm.patternblacklist` | — |
| 71570 TextBox · Import Pattern | — |
| 71610 TextBox · Delete Pattern | — |
| 71622 Button · Export Pattern | — |

## Face Settings

| К · release | A · R6 |
|---|---|
| 71638 Switch · Face Balloons During Tidal Surge · `face.balloons` | 67251 Toggle · Face Balloons During Tidal Surge · `face.balloons` |
| 71643 Switch · Face Golden Balloons During Tidal Surge · `face.gballoons` | 67255 Toggle · Face Golden Balloons During Tidal Surge · `face.gballoons` |
| 71648 Switch · Face Bubbles · `face.bubbles` | 67259 Toggle · Face Bubbles · `face.bubbles` |
| 71652 Switch · Face Golden Bubbles · `face.gbubbles` | 67260 Toggle · Face Golden Bubbles · `face.gbubbles` |
| 71656 Switch · Face Blooms · `face.blooms` | 67261 Toggle · Face Blooms · `face.blooms` |
| 71661 Switch · Face Center · `face.center` | 67265 Toggle · Face Center · `face.center` |
| 71665 Switch · Face Fires · `face.fires` | 67266 Toggle · Face Fires · `face.fires` |
| 71670 Switch · Refresh Flames · `face.refresh` | 67267 Toggle · Refresh Flames · `face.refresh` |
| 71671 Switch · Farm With Shift Lock · `face.shiftlock` | 67271 Toggle · Farm With Shift Lock · `face.shiftlock` |
| 71672 Dropdown · Face Method · `face.method` | 67272 Dropdown · Face Method · `face.method` |
| 71673 Dropdown · Shift Lock Direction · `face.sldirection` | 67276 Dropdown · Shift Lock Direction · `face.direction` |

## Puffshrooms

| К · release | A · R6 |
|---|---|
| 71675 Switch · Farm Puffshrooms · `puffshrooms.enabled` | 67285 Toggle · Farm Puffshrooms · `puffshrooms.enabled` |
| 71694 Switch · High Level Priority · `puffshrooms.highlvlpriority` | 67286 Toggle · High Level Priority · `puffshrooms.highlvlpriority` |
| 71695 Switch · Maintain 100x Blessing · `puffshrooms.maintain` | 67287 Toggle · Maintain 100x Blessing · `puffshrooms.maintain` |
| 71696 Slider · Minimum Level · `puffshrooms.min` | 67288 Slider · Minimum Level · `puffshrooms.min` |
| 71697 Slider · Maximum Level · `puffshrooms.max` | 67291 Slider · Maximum Level · `puffshrooms.max` |
| 71698 Slider · Minimum Time (seconds) · `puffshrooms.mintime` | 67294 Slider · Minimum Time (seconds) · `puffshrooms.mintime` |
| 71699 Dropdown · Minimum Rarity · `puffshrooms.rarity` | 67297 Dropdown · Minimum Rarity · `puffshrooms.rarity` |
| 71700 Dropdown · Allowed Fields · `puffshrooms.blacklistedfields` | 67302 Dropdown · Allowed Fields · `puffshrooms.fieldsbl` |
| 71701 Dropdown · Priority Fields · `puffshrooms.priorityfields` | 67308 Dropdown · Priority Fields · `puffshrooms.priorityfields` |

## Follow Player

| К · release | A · R6 |
|---|---|
| 71702 Label · This will not work if hide other players is enabled | 67316 Label · This will not work if hide other players is enabled |
| 71703 Dropdown · Follow Player · `misc.follow` | 67317 Dropdown · Follow Player · `misc.follow` |
| 71704 Dropdown · Allowed Fields · `misc.followfieldblacklist` | 67350 Dropdown · Allowed Fields · `misc.followfieldsbl` |
| — | 67355 Toggle · Place Sprinkler Only · `misc.sprinkleronly` |

## Badges

| К · release | A · R6 |
|---|---|
| 71705 Switch · Farm Badges · `autofarm.farmbadges` | 67360 Toggle · Farm Badges · `autofarm.badges` |
| 71706 Switch · Auto Claim Badges · `autofarm.badgesclaim` | 67371 Toggle · Auto Claim Badges · `autofarm.badgesclaim` |
| 71707 Dropdown · Allowed Badges · `autofarm.badgebl` | 67361 Dropdown · Allowed Badges · `autofarm.badgesbl` |
| 71708 Dropdown · Priority · `autofarm.badgep` | 67366 Dropdown · Priority · `autofarm.badgesp` |

## Boost Assist

| К · release | A · R6 |
|---|---|
| — | 71390 Toggle · Enabled · `assist.enabled` |
| — | 71462 Toggle · Farm Combo Coconuts · `assist.combococonuts` |
| — | 71463 Toggle · Farm Showers · `assist.showers` |
