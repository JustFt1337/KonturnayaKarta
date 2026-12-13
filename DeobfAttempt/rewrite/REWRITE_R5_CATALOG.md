# Rewrite R5 — structural catalog (static review)

R4 pinned blob: `8635b7b52780bd0ae7f72e2ef9e13809c8f9c990`. R5 is documentation only; source unchanged. No execution, compile, behavioral reconstruction, or modifications to the game client.

## Method

Textual index of declarations matching `local function name(...)`, `function name(...)`, or `name = function(...)` at the start of a trimmed line. It includes table-method declarations but not arbitrary anonymous callbacks, dotted assignment forms or multiline declarations. The resulting 197 matches are NOT a count of all functions. Names can repeat in unrelated scopes. Ranges below are coarse browsing windows, not independently executable modules.

## Cross-version evidence — generic utilities and UI

| R4 line | R4 identifier / candidate | Clean module and line | Old build line | Assessment |
|---:|---|---|---|---|
| [309](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L309) | formatCompactNumber | 05_Utilities:425 formatNumber | 1380 formatNumber | High: same rounding/absolute-value structure; the small-negative sign issue appears in old build too. |
| [347](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L347) | containsArrayValue | 05_Utilities:550 arrayContains | 1362 findMatch (related, additional key mode) | High for Clean role; old is only a related utility. |
| [390](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L390) | deepCopyTable | 05_Utilities:242 deepCopy | 1409 deepCopy | High: recursive table copy. |
| [1236](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L1236) | mergePresetSettings | 02_ConfigAndPresets:124 mergeLoadedSettings | Not established | High for role, not behavioral equivalence. |
| [63072](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L63072) | createUiLabel | 06_UIFramework:736 createUiLabel | 2863 folderApi.AddLabel | Role match |
| [63181](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L63181) | createUiFolder | 06_UIFramework:528 createUiFolder | 2830 tabApi.AddFolder | Role match |
| [63305](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L63305) | createUiButton | 06_UIFramework:400 createUiButton | 2872 folderApi.AddButton | Role match |
| [63355](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L63355) | createUiToggle | 06_UIFramework:595 createUiToggle | 2907 folderApi.AddSwitch | Role match |
| [63480](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L63480) | createUiTextBox | 06_UIFramework:897 createUiTextBox | 3033 folderApi.AddTextBox | Role match |
| [63929](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L63929) | v3720 — createUiSlider (candidate) | 06_UIFramework:1269 buildDraggableSlider | 3556 folderApi.AddSlider | High: slider clone and drag UI; signatures differ. |
| [64038](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L64038) | v3748 — createColorPickerButton (candidate) | 06_UIFramework:3622 openColorPickerPopup (nested role) | Not established | High for wrapper role; not identical to popup function. |
| [64383](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L64383) | v3829 — openSelectionPopup (candidate) | 06_UIFramework:1986 openPositionSelectPopup | Not established | High: matching popup dimensions and title handling. |
| [64500](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L64500) | v3842 — createSelectionPopupButton (candidate) | Not established | Not established | High: button wraps v3829. |
| [69006](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L69006) | deepEqual | 05_Utilities:559 deepEqual | Not established | High for role. |

Clean paths are relative to its `modules/` directory. Old-build and Clean line numbers are from the respective uploaded originals. A role match is not proof of identical control flow. New names above are candidates only; no source renaming in R5.

## Coarse section map and complete textual declaration index

### 1–1697: Initialization, configuration, registries and generic utilities (19 matched declarations)

- [L17](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L17) — `local function createGeneralIterator(f, s, c)`
- [L87](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L87) — `v14 = function(p1)`
- [L119](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L119) — `v152 = function(p2, p3)`
- [L161](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L161) — `Add = function(p4, p5, p6, p7, p8, p9)`
- [L181](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L181) — `Cancel = function(p12, p13, p14, p15, p16, p17)`
- [L248](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L248) — `showNotification = function(p18, p19)`
- [L309](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L309) — `formatCompactNumber = function(inputNumber)`
- [L347](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L347) — `local function containsArrayValue(array, targetValue)`
- [L358](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L358) — `requestWithStatusLogging = function(p23, p24)`
- [L390](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L390) — `deepCopyTable = function(sourceTable)`
- [L405](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L405) — `Add = function(p26, p27, p28)`
- [L412](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L412) — `Get = function(p29, p30)`
- [L415](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L415) — `Cancel = function(p31, p32)`
- [L428](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L428) — `Add = function(p33, p34, p35)`
- [L431](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L431) — `Get = function(p36, p37)`
- [L434](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L434) — `Cancel = function(p38, p39)`
- [L512](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L512) — `local function v184(...)`
- [L564](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L564) — `local function canPurchase(p41, p42, p43)`
- [L1236](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L1236) — `mergePresetSettings = function(incomingPreset)`

### 1698–3280: Mixed early helpers; exact subsystem boundaries unresolved (16 matched declarations)

- [L1698](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L1698) — `v123 = function(p55, p56)`
- [L1726](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L1726) — `v124 = function(p57, p58)`
- [L1795](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L1795) — `v68 = function(c)`
- [L1809](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L1809) — `v125 = function(p59)`
- [L1823](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L1823) — `v126 = function()`
- [L1837](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L1837) — `v172 = function(p60, p61)`
- [L1987](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L1987) — `local function v301(p62, p63, p64, p65)`
- [L1995](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L1995) — `u130 = function(p66)`
- [L2130](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L2130) — `local function v345(p67, p68)`
- [L2219](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L2219) — `u131 = function(p69, p70, p71, p72, p73, p74, p75)`
- [L2396](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L2396) — `v132 = function(p76, p77, p78, p79)`
- [L2484](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L2484) — `v133 = function(p80, p81, p82, p83)`
- [L2643](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L2643) — `v134 = function(p84, p85, p86, p87, p88, p89)`
- [L2687](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L2687) — `u111 = function(p90)`
- [L2745](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L2745) — `u135 = function(p91, p92, p93, p94, p95, p96, p97, p98, p99, p100)`
- [L3143](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L3143) — `local function blueCannon(p124)`

### 3281–39127: Large embedded static-data region; boundaries approximate (0 matched declarations)

No matches under the selected rule.

### 39128–61966: Mixed runtime subsystems; not a one-to-one module map (108 matched declarations)

- [L39128](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L39128) — `local function v489(p132)`
- [L39224](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L39224) — `Modifier = function(p133, p134)`
- [L39243](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L39243) — `ShouldReplace = function(p135, p136, p137)`
- [L39381](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L39381) — `v74 = function(p138)`
- [L39419](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L39419) — `v138 = function(p139)`
- [L39446](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L39446) — `Get = function(p140, p141, p142, p143, p144)`
- [L39495](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L39495) — `Do = function(p145, p146, p147, p148, p149)`
- [L39963](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L39963) — `u139 = function()`
- [L40301](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L40301) — `local function v677(p157)`
- [L40393](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L40393) — `local function v685(c)`
- [L40449](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L40449) — `local function v692(p159, p160)`
- [L40639](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L40639) — `local function v734(c)`
- [L40821](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L40821) — `local function v747(child)`
- [L41874](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L41874) — `local function v862(p192, p193)`
- [L42167](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L42167) — `local function v883(descendant)`
- [L42272](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L42272) — `Dialog = function(p208, p209)`
- [L42332](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L42332) — `CheckNpc = function(p210, p211, p212)`
- [L42350](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L42350) — `Refresh = function(p213)`
- [L42681](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L42681) — `local function v925(p218, p219, p220, p221, p222, p223, p224, p225)`
- [L42776](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L42776) — `u141 = function(p226, p227, p228)`
- [L43152](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L43152) — `v78 = function(p231)`
- [L43812](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L43812) — `itemsquest = function(p232, p233, p234)`
- [L43833](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L43833) — `timer = function(p235, p236, p237)`
- [L43922](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L43922) — `local function v1031(p238, p239)`
- [L44441](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L44441) — `Send = function(p241, p242, p243)`
- [L44463](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L44463) — `getinventory = function(p244)`
- [L44486](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L44486) — `split = function(p245, p246, p247, p248)`
- [L44535](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L44535) — `items = function(p249)`
- [L44617](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L44617) — `local function v1123()`
- [L44774](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L44774) — `local function v1138()`
- [L44783](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L44783) — `u80 = function(p251)`
- [L44803](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L44803) — `local function v1153()`
- [L44904](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L44904) — `local function v1162()`
- [L44916](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L44916) — `u81 = function(p253)`
- [L45949](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L45949) — `v142 = function(p263, p264, p265)`
- [L46016](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L46016) — `v143 = function(p266, p267)`
- [L46029](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L46029) — `v144 = function(p268, p269)`
- [L46251](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L46251) — `local function v1406(p271, p272, p273, p274)`
- [L46276](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L46276) — `local function v1409(p275)`
- [L46323](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L46323) — `local function v1410(p276, p277, p278)`
- [L46468](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L46468) — `local function v1437(p281, p282, p283)`
- [L46582](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L46582) — `local function v1459(p284, p285, p286)`
- [L46906](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L46906) — `local function v1487(p288, p289)`
- [L46923](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L46923) — `local function v1495(p290, p291, p292, p293)`
- [L47498](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L47498) — `local function v1572(p295)`
- [L47699](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L47699) — `local function v1597(p296)`
- [L47919](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L47919) — `local function v1622(p297)`
- [L48148](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L48148) — `u82 = function(p298, p299)`
- [L48322](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L48322) — `local function v1688(p303)`
- [L48398](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L48398) — `local function v1692(p304)`
- [L48510](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L48510) — `u145 = function(p306, p307)`
- [L48534](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L48534) — `local function v1709(p308)`
- [L48889](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L48889) — `local function v1744(p310)`
- [L49189](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L49189) — `local function v1765(p312)`
- [L49559](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L49559) — `local function v1802(p315, p316)`
- [L49581](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L49581) — `local function v1808(p317, p318)`
- [L49586](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L49586) — `local function v1810(p319, p320, p321)`
- [L49591](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L49591) — `local function v1812(p322, p323)`
- [L50438](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L50438) — `local function v1861(p325, p326)`
- [L50649](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L50649) — `local function v1882(p328, p329)`
- [L50774](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L50774) — `local function v1910()`
- [L50783](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L50783) — `local function v1913(p331)`
- [L50919](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L50919) — `local function v1930(p332, p333, p334, p335)`
- [L51059](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L51059) — `local function v1945(p336)`
- [L51209](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L51209) — `local function v1967(p338)`
- [L51577](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L51577) — `local function v2029(p339, p340, p341)`
- [L51869](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L51869) — `local function v2053(p344, p345, p346, p347, p348)`
- [L51924](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L51924) — `local function v2066(p349, p350)`
- [L51966](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L51966) — `local function v2075(p351, p352)`
- [L52005](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L52005) — `u1963 = function(p353, p354, p355, p356)`
- [L52378](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L52378) — `local function v2141(p360, p361, p362, p363)`
- [L52470](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L52470) — `local function v2147(p364, p365, p366, p367)`
- [L52499](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L52499) — `local function v2151(p368, p369)`
- [L52506](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L52506) — `local function v2154()`
- [L52520](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L52520) — `local function v2159(p370)`
- [L52527](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L52527) — `local function v2162(p371, p372, p373, p374, p375)`
- [L52582](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L52582) — `local function v2179(p376, p377)`
- [L53479](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L53479) — `local function v2323(p381, p382, p383)`
- [L53505](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L53505) — `local function v2331(p384, p385, p386)`
- [L53916](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L53916) — `local function v2343(p388, p389)`
- [L53975](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L53975) — `local function v2345(p390, p391, p392, p393, p394, p395, p396)`
- [L55024](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L55024) — `local function v2475(p400, p401)`
- [L55037](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L55037) — `u114 = function(p402, p403, p404)`
- [L55284](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L55284) — `local function v2508(p406)`
- [L55325](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L55325) — `local function v2510(p407)`
- [L55340](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L55340) — `local function v2513()`
- [L55349](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L55349) — `local function v2516(p408, p409, p410, p411, p412)`
- [L55395](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L55395) — `local function v2528(p413, p414)`
- [L55450](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L55450) — `local function v2538(p415)`
- [L55510](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L55510) — `u113 = function(p416, p417)`
- [L56201](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L56201) — `local function v2624(p423)`
- [L56289](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L56289) — `local function v2638(p425)`
- [L56464](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L56464) — `u1964 = function(p428, p429, p430)`
- [L56571](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L56571) — `u116 = function(p432, p433)`
- [L56903](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L56903) — `u115 = function(p437, p438)`
- [L57105](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L57105) — `local function v2729(p440)`
- [L57488](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L57488) — `local function v2764()`
- [L57540](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L57540) — `local function v2771(p444, p445)`
- [L57738](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L57738) — `local function v2791()`
- [L57755](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L57755) — `local function v2793()`
- [L57770](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L57770) — `local function v2797(p447, p448)`
- [L57806](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L57806) — `u112 = function(p449, p450, p451)`
- [L58882](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L58882) — `local function v2883()`
- [L58899](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L58899) — `local function v2884(p463, p464, p465)`
- [L61065](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L61065) — `local function v3285(p487)`
- [L61082](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L61082) — `check = function(p488, p489)`
- [L61101](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L61101) — `task = function(p490, p491)`
- [L61635](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L61635) — `local function v3404(c)`

### 61967–66800: UI construction and mixed helpers (30 matched declarations)

- [L61967](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L61967) — `v101 = function(p495, p496, p497, p498)`
- [L63063](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L63063) — `createUiSeparator = function(p509, p510)`
- [L63072](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L63072) — `createUiLabel = function(p511, p512, p513)`
- [L63099](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L63099) — `createUiTab = function(p514, p515, p516, p517)`
- [L63181](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L63181) — `createUiFolder = function(p518, p519, p520)`
- [L63305](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L63305) — `createUiButton = function(p525, p526, p527)`
- [L63355](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L63355) — `createUiToggle = function(p528, p529, p530, p531, p532, p533, p534)`
- [L63480](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L63480) — `createUiTextBox = function(p538, p539, p540, p541, p542, p543)`
- [L63560](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L63560) — `createUiDropdown = function(p546, p547, p548, p549, p550, p551, p552, p553)`
- [L63654](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L63654) — `local function formatDropdownItemText(p554, p555, p556)`
- [L63929](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L63929) — `local function v3720(p568, p569, p570, p571, p572, p573, p574, p575)`
- [L64028](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L64028) — `local function formatColorChannels(p580, p581, p582)`
- [L64038](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L64038) — `local function v3748(p583, p584, p585, p586, p587)`
- [L64121](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L64121) — `local function v3768(p589, p590, p591, p592)`
- [L64275](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L64275) — `local function v3799(p595, p596)`
- [L64325](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L64325) — `local function v3812(p597, p598)`
- [L64383](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L64383) — `local function v3829(p599, p600, p601, p602)`
- [L64500](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L64500) — `local function v3842(p605, p606, p607, p608, p609)`
- [L64552](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L64552) — `local function v3846(p610)`
- [L64597](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L64597) — `local function v3858(p611, p612, p613, p614, p615, p616, p617, p618)`
- [L64640](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L64640) — `local function v3864(p619, p620, p621, p622)`
- [L64788](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L64788) — `local function v3893(p627, p628)`
- [L65224](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L65224) — `local function v3963()`
- [L65285](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L65285) — `local function v3975()`
- [L65658](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L65658) — `local function v4019(p650, p651, p652, p653)`
- [L65819](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L65819) — `local function v4053(p662)`
- [L65974](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L65974) — `local function v4078(p665, p666, p667)`
- [L66120](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L66120) — `local function v4100(p668, p669, p670, p671, p672, p673, p674)`
- [L66319](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L66319) — `local function v4140(p679, p680, p681, p682)`
- [L66622](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L66622) — `local function v4196(p692)`

### 66801–71469: UI assembly and configuration callbacks (23 matched declarations)

- [L66819](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L66819) — `local function v4231(p694, p695)`
- [L67060](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L67060) — `local function v4247()`
- [L67167](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L67167) — `local function v4250()`
- [L67345](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L67345) — `local function v4261()`
- [L67426](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L67426) — `local function v4276(p722, p723)`
- [L67474](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L67474) — `local function v4282()`
- [L67527](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L67527) — `local function v4287()`
- [L67744](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L67744) — `local function v4301(p726)`
- [L68361](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L68361) — `local function v4377(p731)`
- [L68501](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L68501) — `local function v4392()`
- [L68674](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L68674) — `local function v4410()`
- [L68863](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L68863) — `local function v4425(p747)`
- [L68928](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L68928) — `local function v4429(p750)`
- [L69006](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L69006) — `local function deepEqual(leftValue, rightValue)`
- [L69033](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L69033) — `local function v4453(p754, p755)`
- [L69247](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L69247) — `local function v4490()`
- [L69393](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L69393) — `local function v4507()`
- [L69460](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L69460) — `local function v4517()`
- [L69548](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L69548) — `local function v4523()`
- [L69634](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L69634) — `local function v4534()`
- [L69639](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L69639) — `local function v4535()`
- [L69936](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L69936) — `local function v4556(p773)`
- [L70263](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L70263) — `local function v4610(p786)`

### 71470–72674: Final initialization / omitted tail (1 matched declarations)

- [L71470](https://github.com/JustFt1337/KonturnayaKarta/blob/b870bac3179f898a6a325163157c95057d9f60e0/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r4.lua.txt#L71470) — `u34 = function(p818, p819)`

## Limitations

Clean was compared for generic utility and UI roles, not matched exhaustively function by function. The older build has a different API and modified content. Source blocks remain in a non-executable long comment; no additional safety claims. Existing R1–R4 and release are unchanged.
