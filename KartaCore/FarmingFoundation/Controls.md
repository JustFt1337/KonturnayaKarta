# Farming · сверка Phase 5.3

[Матрица и ограничения](Farming.md) · [release](../../release) · [Atlas R6](../../DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt)

Срез [c62a7b2](https://github.com/JustFt1337/KonturnayaKarta/blob/c62a7b2eb9f9153d30f339326a8cfb8e778964f9/release). Проверены 123 объявления Карты, включая подписи, редакторы и сезонные элементы. В столбцах UI и исполнения указаны номера строк. Исполнение указывает на чтение, обработчик или начало соответствующей ветви. Для динамических ключей приведены общие обработчики. Прочерк в исполнении R6 означает, что самостоятельное чтение в review не подтверждено. Это сравнение кода, не результат прогона клиента.

- **П** — полностью перенесено.
- **Э** — функционально эквивалентная альтернативная реализация.
- **К** — собственное преимущество Карты.
- **Н** — незавершённая функция.
- **И** — реализовано, но требует игрового подтверждения.
- **О** — намеренно исключено или отложено.

## Phase 5.4 · дополнения

Срез #35. Строки ниже добавлены после среза c62a7b2; старые номера UI сохраняют смысл исторического реестра. Реализация находится в [release](../../release).

| Элемент | Ключ Карты | UI → исполнение | R6 UI → исполнение | Статус |
|---|---|---|---|---|
| Predict Puffshroom Spawns (Experimental) | `puffshrooms.predict` | Puffshrooms → `state.observeLocalFX` → `FARM PUFF FORECAST` → `followPuffPrediction` | 41320–41395, 51298–51332 | И |
| Окно X-Flame 12 с | `autofarm.autoxflame` | `FARM ABILITY WINDOWS` → `state.observeLocalFX` → `state.xflameTarget` | 42093–42105, 59148–59168 | И |
| Precision Maintain (нет отдельного UI) | `autofarm.farmprecise`, `autofarm.farmprecisemark` | `FARM ABILITY WINDOWS` → `state.precisionMaintainTarget` → `state.precisionTarget` | 59355–59376, 58988–59042 | И |

## Farming

| Элемент | Ключ Карты | UI → исполнение | R6 UI → исполнение | Статус |
|---|---|---|---|---|
| Field | `autofarm.field1` | 65930 → 11145 | 66825 → 57718 | Э |
| Field 2 | `autofarm.field2` | 65938 → 11145 | 66828 → 57697 | Э |
| Field 3 | `autofarm.field3` | 65949 → 11145 | 66832 → 57707 | Э |
| Field Interval (minutes) | `autofarm.fieldinterval` | 65959 → 11170 | 66836 → 57695 | П |
| Autofarm | `autofarm.enabled` | 65963 → 65963 | 66839 → 66839 | Э |
| Auto Sprinkler | `autofarm.autosprinkler` | 65972 → 65242 | 66844 → 58936 | Э |
| Auto Dig | `autofarm.autodig` | 66001 → 66003 | 66847 → 66847 | П |
## Farm Settings

| Элемент | Ключ Карты | UI → исполнение | R6 UI → исполнение | Статус |
|---|---|---|---|---|
| Auto Pop Star | `autofarm.autopopstar` | 66018 → 51858 | 66885 → 60787 | Э |
| Auto Scorching Star | `autofarm.autoscorchingstar` | 66020 → 51734 | 66869 → 59246 | Э |
| Maximum Scorching Score | `autofarm.scorchingscore` | 66024 → 51735 | 66874 → 60975 | И |
| Auto Line Up X-Flame | `autofarm.autoxflame` | 66025 → 52162 | 66877 → 59148 | И |
| Minimum Scorching Tokens To Line Up | `autofarm.xflametokens` | 66026 → 51574 | 66882 → 59156 | И |
| Auto Gummy Star | `autofarm.autogummystar` | 66027 → 56405 | 66890 → 60788 | Э |
| Farm Blooms | `autofarm.farmblooms` | 66029 → 52093 | 66891 → 60176 | Э |
| Farm Petals | `autofarm.farmpetals` | 66033 → 52036 | 66895 → 60177 | Э |
| Farm Bubbles | `autofarm.farmbubbles` | 66034 → 51858 | 66896 → 60895 | Э |
| Farm Duped Tokens | `autofarm.farmdupedtokens` | 66040 → 52127 | 66918 → 59728 | Э |
| Smiley Token Wait Duration (secs) | `autofarm.smileytime` | 66044 → 51835 | — | К |
| Farm Fires | `autofarm.farmfires` | 66058 → 51733 | 66924 → 60974 | Э |
| Farm Fireflies | `autofarm.farmfireflies` | 66062 → 65122 | — | К |
| Farm Fuzz Bombs | `autofarm.farmfuzzbombs` | 66066 → 51854 | 66929 → 60891 | Э |
| Farm Leaves | `autofarm.farmleaves` | 66068 → 51872 | 66930 → 61552 | Э |
| Farm Marks | `autofarm.farmmarks` | 66072 → 51413 | 66931 → 61726 | Э |
| Farm Meteor Showers | `autofarm.farmmeteorshowers` | 66076 → 65068 | — | К |
| Farm Precise | `autofarm.farmprecise` | 66078 → 51920 | 66935 → 59231 | И |
| Farm Precise Mark | `autofarm.farmprecisemark` | 66082 → 51547 | 66940 → 59260 | И |
| Stand In Mark To Build Scorching Boost Tokens | `autofarm.precisemarkstand` | 66085 → 52780 | 66948 → 59626 | И |
| Track Precise | `autofarm.trackprecise` | 66087 → 10960 | — | К |
| Finish Precise Groups | `autofarm.precisegroup` | `FARM ENGINE` → `precise` | — | И |
| Bypass method | `autofarm.precisemethod` | `FARM ENGINE` → `dispatchTarget` / `preciseSpeedCap` | — | И |
| Precise Refresh (secs) | `autofarm.preciserefresh` | `FARM ENGINE` → `preciseRefreshSkip` | — | И |
| Enable Precise Speed Limit | `autofarm.preciselimitenabled` | `FARM ENGINE` → `preciseSpeedCap` | — | И |
| Precise Speed Limit | `vars.precisespeedbonus` | `FARM ENGINE` → `preciseSpeedCap` / walkspeed loop | — | И |
| Minimum Time Left To Farm Precise (secs) | `autofarm.precisemin` | 66100 → 51556 | — | К |
| Farm Puppy Ball | `autofarm.farmpuppyball` | 66102 → 52063 | — | К |
| Farm Showers | `autofarm.farmshowers` | 66121 → 52014 | 66951 → 59379 | И |
| Farm Triangulate | `autofarm.farmtriangulate` | 66122 → 51866 | — | К |
| Farm Under Clouds | `autofarm.farmclouds` | 66124 → 51850 | 66956 → 60773 | Э |
| Farm Under Balloons | `autofarm.farmballoons2` | 66128 → 51402 | 66957 → 61726 | Э |
| Ignore Honey Tokens | `autofarm.ignorehoneytokens` | 66133 → 51690 | 66961 → 61227 | П |
| Farm Near Position | `autofarm.farmposenabled` | 66134 → 65255 | — | К |
| Field Position | `autofarm.farmposition` | 66135 → 65258 | — | К |
## Priority Tokens

| Элемент | Ключ Карты | UI → исполнение | R6 UI → исполнение | Статус |
|---|---|---|---|---|
| Priority Tokens | `autofarm.prioritytokens` | 66186 → 51685 | 67008 → 41681 | Э |
| Allowed Duped Tokens | `autofarm.dupedtokens` | 66211 → 51823, 51834 | 67036 → 60247 | Э |
## Smiley Requirements

| Элемент | Ключ Карты | UI → исполнение | R6 UI → исполнение | Статус |
|---|---|---|---|---|
| Require Boosts For Smiley | `autofarm.smileyboosts` | 66047 → 51777 | 66922 → 59732 | П |
| Bear Morph | `autofarm.smileymorph` | 66048 → 51778 | 66923 → 59735 | Э |
| Baby Love | `autofarm.smileylove` | 66049 → 51778 | 66923 → 59752 | П |
| Focus | `autofarm.smileyfocus` | 66050 → 51780 | 66923 → 59757 | П |
| Red Boost | `autofarm.smileyredboost` | 66051 → 51780 | 66923 → 59757 | П |
| Blue Boost | `autofarm.smileyblueboost` | 66052 → 51780 | 66923 → 59757 | П |
| Inspire | `autofarm.smileyinspire` | 66053 → 51780 | 66923 → 59757 | П |
| Duped Tokens In Field | `autofarm.smileyduped` | 66054 → 51786 | 66923 → 59766 | Э |
| Marks In Field | `autofarm.smileymarks` | 66055 → 51796 | 66923 → 59789 | Э |
## Coco Combo

| Элемент | Ключ Карты | UI → исполнение | R6 UI → исполнение | Статус |
|---|---|---|---|---|
| Farm Coconuts | `autofarm.farmcoconuts` | 66035 → 52073 | 66901 → 60355 | Э |
| Farm Combo Coconuts | `autofarm.farmcombococonuts` | 66036 → 52117 | 66906 → 58652 | Э |
| Maximum Combo Amount | `autofarm.comboamount` | 66037 → 51887 | 66914 → 58655 | Э |
| Change Field During Combo (Alt) | `autofarm.combofield` | 66038 → 65013 | 66911 → 56866 | Э |
## Convert Settings

| Элемент | Ключ Карты | UI → исполнение | R6 UI → исполнение | Статус |
|---|---|---|---|---|
| Convert Honey | `convert.convertHoney` | 66218 → 56421 | 67066 → 58110 | Э |
| Bag Threshold (%) | `convert.convertHoneyAt` | 66219 → 56413 | 67067 → 58111 | Э |
| Convert Hive Balloon | `convert.convertHiveBalloon` | 66220 → 56514 | 67070 → 58198 | Э |
| Convert Balloon At (blessing minutes) | `convert.convertHiveBalloonAt` | 66221 → 56410 | 67072 → 57883 | И |
| Wait Before Converting | `convert.waitBeforeConverting` | 66222 → 56414 | 67075 → 58103 | Э |
| Time To Wait (seconds) | `convert.timeToWait` | 66223 → 56414 | 67076 → 58104 | П |
| Stand In Precise Crosshair | `convert.standInPrecise` | 66225 → 51917 | 67079 → 59592 | Э |
| Stand In Precise Crosshair At | `convert.standInPreciseAt` | 66229 → 51917 | 67085 → 59594 | П |
| Coconut Convert | `convert.coconut` | 66230 → 52073 | 67088 → 60351 | Э |
| Use Coconut At Percentage | `convert.coconutAt` | 66231 → 52073 | 67089 → 60353 | П |
| Use Snowflake To Convert | `beesmas.snowflake` | 66234 → 56518 | 67094 → 58001 | Э |
| Use Snowflake At Percentage | `beesmas.snowflakeAt` | 66235 → 56495 | 67096 → 58002 | П |
| Instant Convert | `convert.instantToggle` | 66238 → 56489 | 67101 → 58093 | Э |
| Instant Convert Type | `convert.instantType` | 66245 → 56497 | 67118 → 58137 | Э |
| Auto Honey Mask | `convert.autoHoneyMask` | 66246 → 56551 | 67122 → 58126 | Э |
| Default Mask | `convert.defaultMask` | 66247 → 65173 | 67129 → 58298 | Э |
| Auto Honey Mask For Honey Wreath | `beesmas.honeymaskforwreath` | 66250 → 56491 | 67126 → 58290 | Э |
| Collect Festive Blessing | `convert.festivegift` | 66253 → 56605 | 67155 → — | К |
| Field Only (Bag Triggers) | `convert.convertField` | 66254 → 56413 | 67156 → 58113 | Э |
| Convert Balloon At Bag Threshold (Any Bloat) | `convert.alwaysConvertBalloon` | 66255 → 56416 | 67151 → 58119 | Э |
| Convert Balloon At Bag Threshold With Bloat > 80% | `convert.convert6xBubbleBloat` | 66256 → 56417 | 67152 → 58146 | Э |
| Maintain Cool Breeze When Converting | `beesmas.coolbreeze` | 66259 → 56583 | 67159 → 58239 | Э |
| Use Enzymes For Converting Balloon | `convert.useEnzymesBalloon` | 66262 → 56578 | 67162 → 58232 | Э |
| Reset When Converting | `convert.resetWhenConverting` | 66263 → 56540 | 67163 → — | К |
## Guiding Star

| Элемент | Ключ Карты | UI → исполнение | R6 UI → исполнение | Статус |
|---|---|---|---|---|
| Auto Guiding Star | `autofarm.autoguidingstar` | 66264 → 64987 | 67173 → 57029 | Э |
| Allowed Fields | `autofarm.guidingfieldblacklist` | 66265 → 64990 | 67185 → 57054 | П |
## Sprouts

| Элемент | Ключ Карты | UI → исполнение | R6 UI → исполнение | Статус |
|---|---|---|---|---|
| Farm Sprouts | `sprouts.enabled` | 66267 → 65126 | 67194 → 50839 | Э |
| Allowed Fields | `sprouts.fieldsblacklist` | 66272 → 57680 | 67195 → 50801 | П |
| Sprout Rarity | `sprouts.rarity3` | 66273 → 57681 | 67200 → 50811 | Э |
| Auto Plant Sprouts | `sprouts.plant` | 66274 → 57710 | 67219 → 51163 | Н |
| Collect Tokens | `sprouts.collect` | 66275 → 57837 | 67226 → 50971 | Э |
| Plant During Day Only | `sprouts.plantday` | 66276 → 57710 | 67220 → 51178 | П |
| Plant During Night Only | `sprouts.plantnight` | 66277 → 57710 | 67223 → 51179 | П |
| Amount To Plant | `sprouts.amount` | 66279 → 57731 | 67227 → 51164 | Э |
| Sprouts Left | `sprouts.left` | 66295 → 57732 | 67243 → 51035 | Э |
## Puffshrooms

| Элемент | Ключ Карты | UI → исполнение | R6 UI → исполнение | Статус |
|---|---|---|---|---|
| Farm Puffshrooms | `puffshrooms.enabled` | 66423 → 65114 | 67285 → 51701 | Э |
| High Level Priority | `puffshrooms.highlvlpriority` | 66427 → 56854 | 67286 → 51286 | Э |
| Maintain 100x Blessing | `puffshrooms.maintain` | 66428 → 56839 | 67287 → 51701 | И |
| Minimum Level | `puffshrooms.min` | 66429 → 56847 | 67288 → 51249 | П |
| Maximum Level | `puffshrooms.max` | 66430 → 56847 | 67291 → 51249 | П |
| Minimum Time (seconds) | `puffshrooms.mintime` | 66431 → 56846 | 67294 → 51249 | Э |
| Minimum Rarity | `puffshrooms.rarity` | 66432 → 56847 | 67297 → 51266 | Э |
| Allowed Fields | `puffshrooms.blacklistedfields` | 66433 → 56849 | 67302 → 51265 | П |
| Priority Fields | `puffshrooms.priorityfields` | 66434 → 56851 | 67308 → 51280 | Э |
## Face Settings

| Элемент | Ключ Карты | UI → исполнение | R6 UI → исполнение | Статус |
|---|---|---|---|---|
| Face Balloons During Tidal Surge | `face.balloons` | 66386 → 53064 | 67251 → 43226 | Э |
| Face Golden Balloons During Tidal Surge | `face.gballoons` | 66391 → 53064 | 67255 → 43234 | Э |
| Face Bubbles | `face.bubbles` | 66396 → 53055 | 67259 → 43194 | Э |
| Face Golden Bubbles | `face.gbubbles` | 66400 → 53055 | 67260 → 43194 | Э |
| Face Blooms | `face.blooms` | 66404 → 53072 | 67261 → 43437 | Э |
| Face Center | `face.center` | 66409 → 53099 | 67265 → 43384 | Э |
| Face Fires | `face.fires` | 66413 → 53078 | 67266 → 43355 | Э |
| Refresh Flames | `face.refresh` | 66418 → 53092 | 67267 → 43303 | И |
| Farm With Shift Lock | `face.shiftlock` | 66419 → 65250 | 67271 → — | К |
| Face Method | `face.method` | 66420 → 53127 | 67272 → 43394 | Э |
| Shift Lock Direction | `face.sldirection` | 66421 → 53160 | 67276 → — | К |
## Follow Player

| Элемент | Ключ Карты | UI → исполнение | R6 UI → исполнение | Статус |
|---|---|---|---|---|
| This will not work if hide other players is enabled | Подпись | 66435 → 11155 | 67316 → 56872 | Э |
| Follow Player | `misc.follow` | 66436 → 11150 | 67317 → 56872 | Э |
| Place Sprinkler Only | `misc.sprinkleronly` | 66437 → 64824 | 67355 → 56888 | Э |
| Allowed Fields | `misc.followfieldblacklist` | 66438 → 11158 | 67350 → 56880 | П |
## Badges

| Элемент | Ключ Карты | UI → исполнение | R6 UI → исполнение | Статус |
|---|---|---|---|---|
| Farm Badges | `autofarm.farmbadges` | 66439 → 64840 | 67360 → 57527 | Э |
| Auto Claim Badges | `autofarm.badgesclaim` | 66440 → 64934 | 67371 → 57502 | П |
| Allowed Badges | `autofarm.badgebl` | 66441 → 64866 | 67361 → 57552 | Э |
| Priority | `autofarm.badgep` | 66442 → 64902 | 67366 → 57563 | Э |
## Sprinklers

| Элемент | Ключ Карты | UI → исполнение | R6 UI → исполнение | Статус |
|---|---|---|---|---|
| Sprinkler Position | `autofarm.sprinklerpos` | 66315 → 51340 | 67052 → 58947 | П |
## Natro Patterns

| Элемент | Ключ Карты | UI → исполнение | R6 UI → исполнение | Статус |
|---|---|---|---|---|
| Use Pattern | `autofarm.patternenabled` | 66299 → 65254 | — | К |
| Pattern | `autofarm.pattern` | 66300 → 52942 | — | К |
| Pattern Start | `autofarm.patternstart` | 66314 → 52943 | — | К |
| Allowed Fields | `autofarm.patternblacklist` | 66316 → 65254 | — | К |
| Import Pattern | `misc.custompatterns` | 66318 → 66318 | — | К |
| Delete Pattern | `misc.custompatterns` | 66358 → 66358 | — | К |
| Export Pattern | `misc.custompatterns` | 66370 → 66370 | — | К |

## Связанные элементы и исключения

| Элемент | Карта | R6 | Статус |
|---|---|---|---|
| Farm Multiple Fields | Debug 68455 → 11144 | 70728, 57695 | Э |
| Подсказка лимита Coco | 66036, 51887 | 66917 | Э |
| Подпись о стандартных приоритетах | Предустановки 51457 | 67007 | О |
| Configure Boosts | 66046–55 → 51775 | 66923, 66523 → 59732 | Э |
| Опережающий выбор поля спор | FARM PUFF FORECAST + FARM PUFF RUN (выключено по умолчанию) | 41320 → 51302 | И |
| Отдельная задача поддержания Precision | FARM ABILITY WINDOWS → state.precisionMaintainTarget | 59355 | И |
| Окно X-Flame 12 с | FARM ABILITY WINDOWS → state.xflameTarget | 42093–42105, 59148 | И |
| Boost Assist | Вне итерации | 71390, 71462–63 | О |

Ниже сохранён исторический реестр с исходными именами ключей R6. Ссылки на строки прежнего release относятся к первоначальному срезу.

# Исторический реестр элементов Farming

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
