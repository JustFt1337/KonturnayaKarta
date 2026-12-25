# Karta P5 — критические исправления Tween/Quest/Beesmas/RBC

## Итог

- Ветка: `feat/karta-p5`, база `b1fa53e`.
- Build: `cda62f42` (пересчитан через `KartaUI/account/build.py`).
- `release`: SHA-256 `07A3AB4923E3A3094F690DA1544099696B79BFAB466CA19C0E59B5764DDE96FD`, 95 595 строк, CRLF.
- Тесты: **31/31** команд, включая Python, Node, KartaCore, KartaUI, RBCResearch, RedBoosting, `KartaUI/account/check.mjs`, `luau-compile --binary release` и новый `tests/P5Fixes.py`.
- Лог: `KARTA_P5_FIXES-tests.txt`.
- Полный live-снимок RBC: `KARTA_P5_RBC_UPGRADES-live.txt`.

## 1. Tween: залипание, ragdoll, Anchored и остаточная скорость

### 1.1. Что показала живая диагностика

Проверялся реальный движок Karta в Michael Swarm (PlaceId `1537690962`, PID `40640`, игрок `fthftyhd2`) через MCP Potassium. На момент диагностики бот был остановлен (`state.stop=true`), поэтому контролируемые tween-проверки не мешали автофарму. Использовались настоящие `state.beginMotion`, `state.alignMotion`, `request.close` и `state.tweenVelocity` из живого клиента; персонаж после проверок восстановлен в исходную точку.

На момент диагностики в клиенте работал предыдущий build `4859e495`; новый `cda62f42` в уже запущенный Karta не подменялся. Новая функция `resetTweenPhysics` из финального release проверена на том же живом персонаже отдельным probe; интегральный tween-путь покрыт регрессионным тестом и `luau-compile`.

Подтверждённые причины:

1. `alignMotion` запоминает `previous = humanoid:GetState()` до перевода в `Physics`, а старый cleanup возвращал состояние только при условии `current == Physics and previous ~= Physics`. Если tween начинался из `Physics`, `FallingDown` или `Ragdoll`, cleanup возвращал именно это состояние (или оставлял `Physics`).
2. Старый cleanup не сбрасывал `HumanoidRootPart.Anchored`, `PlatformStand`, `Sit`, `AssemblyLinearVelocity` и `AssemblyAngularVelocity`.

Живые результаты старого кода:

| Сценарий | Результат после закрытия tween |
|---|---|
| Flat, нормальное завершение | сразу `Physics`, через 0.2 с `Running` с остаточной скоростью `(-12.9, 0, -41.4)` |
| Adaptive, отмена посередине | через 0.2 с `Running`, но без принудительного сброса скорости/состояния |
| root.Anchored=true перед tween | `Anchored=true` остался и после закрытия |
| предыдущее состояние `Physics` | после закрытия и через 0.2 с осталось `Physics` (заклинивание) |
| предыдущее состояние `FallingDown` | через 0.2 с вернулось `FallingDown` (падение набок) |
| предыдущее состояние `Ragdoll` | через 0.2 с вернулось `Ragdoll` |

При этом временные `AlignPosition`/`AlignOrientation` удалялись scope-очисткой (в проверке осталось 0 констрейнтов). Причина была не в незакрытом Align, а в том, что после удаления констрейнтов персонажу возвращались bad state / скорость / Anchored.

### 1.2. Исправление

- `tweenTo` помечает request (`request.tween = true`) и перед началом снимает `Anchored`, `PlatformStand`, `Sit`.
- Добавлен `resetTweenPhysics`:
  - `Anchored = false`;
  - `AssemblyLinearVelocity = (0,0,0)`, `AssemblyAngularVelocity = (0,0,0)`;
  - `PlatformStand = false`, `Sit = false`;
  - `FallingDown`, `Ragdoll`, `Physics` переводятся в `GettingUp`, а на полу — в `Running`;
  - `Humanoid:Move(0)`.
- `finishTween` выполняется после `scope.close()` при любом завершении/отмене/передаче владения tween-request:
  - явно уничтожает сохранённые `AlignPosition`/`AlignOrientation` (scope делает это тоже);
  - повторно восстанавливает `CanCollide` для изменённых частей;
  - вызывает `resetTweenPhysics`.
- Ветка `request.tween` в `retire` возвращается до старого AntiGlide (`haltHumanoid`/`stopHorizontal`), поэтому запаздывающий AntiGlide не конфликтует с очисткой tween.
- В tween-пути временных `BodyVelocity`, `LinearVelocity`, `BodyGyro` и Attachment не создаётся. Единственный `BodyGyro` в release относится к Face-системе и tween-очистке не принадлежит.
- Проверено live на реальном персонаже новым `resetTweenPhysics`: для `FallingDown`, `Ragdoll` и `Physics` получены `Running`, `Anchored=false`, `PlatformStand=false`, `Sit=false`, обе скорости `0`.

### 1.3. Пинг-понг «Квест ↔ Улитка»

- В основном цикле `state.runSideTask("Snail", killStumpSnail)` стоял **до** `state.chooseFarmField()`/AutoQuest. Если AutoQuest имел активные задачи, отдельная тренировка Улитки каждый проход снова выбирала Stump Field, а AutoQuest возвращал поле квеста — отсюда чередование.
- Введён `questHasActiveTasks(autoquest, questData)` и guard:
  `if cfg.combat.snail and state.bees >= 15 and not questHasActiveTasks(cfg.autoquest, questData) then ...`.
  Приоритет теперь явный:
  - при любых активных задачах AutoQuest (поле или side-task, включая Rage/Mob Stump Snail) отдельная Улитка не запускается;
  - AutoQuest сам обрабатывает задачу Улитки, пока она активна;
  - отдельная Улитка доступна только когда активных задач AutoQuest нет.
- Для сбора токенов добавлен `pass.toyLoot`: короткое окно уже начатого сбора не прерывается звёздами/шоуэрами (`Pop Star`, `Scorching Star`, `Gummy Star`, `Tidal Surge`, `Star Shower`). RBC/Convert/stop всё ещё имеют приоритет.

На момент live-проверки `autoquest.enabled=false` и `combat.snail=false`; live-конфиг не менялся. Приоритет подтверждён кодом и тестом `P5Fixes` (активные field/side задачи блокируют отдельную Улитку, пустые/выключенные — нет).

## 2. Beesmas-тойсы

### 2.1. Что найдено в живом клиенте

`workspace.Toys` содержит 112 объектов. `ReplicatedStorage.Activatables.Toys` — ModuleScript с `ButtonText`/`ButtonEffect`; `ClientStatCache` содержит `ToyTimes` и `ToyPlaytimes`. Для получения текста кнопок нужно вызывать `ButtonText` под secure identity (как это делает Karta).

Ключевые значения:

| Той | Cooldown value | PlaytimeCooldown | Live ButtonText |
|---|---:|---:|---|
| Gingerbread House | nil | 7200 | `Check inside the Gingerbread House (1:28:09 Playtime)` |
| Beesmas Feast | 5400 | nil | `Dig in to the Beesmas Feast (58:23)` |
| Stockings | 3600 | nil | `Check inside the Stockings (28:14)` |
| Samovar | 21600 | nil | `This strange thing is looking a little rusty...` |
| Honeyday Candles | 14400 | nil | `The Red Bees are having trouble lighting the candles...` |
| Onett's Lid Art | 28800 | nil (CooldownReal=1800) | `This art is missing something...` |
| Snow Machine | 7200 | nil | `The Snow Machine is missing some integral parts...` |
| Honey Wreath | 1800 | nil | `Admire the Honey Wreath` |
| Gummy Beacon | 28800 | nil | `This satellite dish isn't working...` |
| Snowbear | 5400 | nil | `Summon a Lvl 2 Snowbear (35:26)` |
| Robo Party Cake | 10800 | nil | `Is this unsightly scaffolding...` |

`Gingerbread House` хранит готовность в `PlaytimeCooldown` (7200 с) и `ToyPlaytimes`; `ToyTimes`/`Cooldown` для него отсутствуют. Live `ToyPlaytimes` Gingerbread House был `20045902.938891888`.

### 2.2. Причина `Unavailable toy` цикла

Старый парсер принимал только `([%d:]+)s?`: метка `1:54:28 Playtime` не подходила, поэтому ставился fallback 30 с и писалось `Warn Unavailable toy`. Теперь `parseToyCooldown` поддерживает:

- `H:MM:SS` и `MM:SS`;
- суффикс `Playtime` (без учёта регистра);
- секунды, `s`/`sec`/`seconds`.

`unavailable` ставит настоящий таймер (`os.time() + 6868` для `1:54:28 Playtime`), без warning. Проверка готовности теперь всегда идёт через `ToysText`, если закэшированный таймер уже истёк: из preflight убрано условие `not timer`. Поэтому после истечения старого таймера бот сначала читает реальную готовность и не летит в недоступный той.

### 2.3. Live-факты по наградам и токенам (ServerEffect)

| Той | Награда/токены | Задержка/интервал | Радиус/время |
|---|---|---|---|
| Gingerbread House | **не токены**, напрямую Gingerbread Bear eggs | 1 с после Alert | cooldown 2 playtime-часа |
| Beesmas Feast | 6 loot-элементов (2 Treat, 2 Bitterberry, 2 случайных) | 0.9 с, шаг 0.05 с | радиус 10, жизнь 30 с |
| Stockings | 3 элемента (beequip + 2 случайных) | 0.05 с, шаг 0.3 с | RewardPos платформы |
| Samovar | до 30 Honeysuckle + случайный предмет | 1.8 с, шаг 0.15 с | радиус 6.25, жизнь 30 с |
| Honeyday Candles | 3 пчелы + wax collectible | 0.5 с, wax к 2.25 с | WaxPosition |
| Onett's Lid Art | 5 фиксированных + 2 случайных = 7 | 2.0 с, шаг 0.05 с | LootPos, жизнь 120 с |
| Snow Machine | снегопад, не токены | 28 с | — |
| Honey Wreath | honey tokens | 1.8 с | платформа |
| Gummy Beacon / Snowbear / Robo Party | invasion/spawn, не токены | — | — |

Именно поэтому Gingerbread House не добавлен в `lootTime`: у него нет world-токенов, ему нужен только корректный cooldown. Для реально спавнящих токены тойсов добавлены:

- `lootSpawn` — максимальное окно появления (Feast 3, Stockings 3, Samovar 7, Candles 4, Onett 4, Wreath 4);
- `lootTime` Candles увеличен с 1 до 3 с;
- радиус сбора увеличен с 25 до 36 (края платформы/внешняя зона);
- `pass.toyLoot` не даёт мелким star/shower прерываниям сорвать сбор;
- общий сбор остаётся ограничен `farmFor(options, lootTime)`; ожидание появления ограничено `lootSpawn`.

## 3. RBC: полный diff по живому списку

Живой `ReplicatedStorage.RBCUpgrades.GetUpgrades()` вернул **73** апгрейда: Common 9, Rare 21, Epic 30, Legendary 13. В release до исправления было 69 позиций в UI-списке. Отсутствовали четыре новых:

| Апгрейд | Категория/редкость | MaxStacks | CogCost override | Базовая стоимость по редкости | PoolOdds | KeepBetweenRounds | Live-описание |
|---|---|---|---:|---:|---|---:|---|---|
| Autocomplete | Epic | 1 | nil → 12–14 | 12–14 | 1 | nil | One Bee option always continues a Hive Combo. |
| DDoS | Epic | 1 | nil → 12–14 | 12–14 | 1 | nil | Bees with Bomb Abilities have a 10% chance to lob their Bomb when attacking and gathering. |
| Monetize | Rare | 1 | nil → 9–11 | 9–11 | 1 | nil | +1 Cog per round per active Hive Combo. |
| Multi-Core | Legendary | 1 | nil → 15–18 | 15–18 | 1 | nil | Grants x1.04 Pollen and Capacity per active Hive Combo. |

`RARITY_TO_COST` в живом модуле: Common 6–8, Rare 9–11, Epic 12–14, Legendary 15–18; `MAX_INFLATION=0.25`. `CogCostOverride=nil` означает использование базового диапазона редкости.

Дополнительно live-имя `Refactor` (Epic, MaxStacks 10, стоимость по редкости, описание `Boosts Pollen from Bee Abilities by lowering Convert Rate.`) уже покрывалось старым алиасом `Refractor`; добавлен литеральный `Refactor` с живым описанием, а `Refractor` сохранён для совместимости старых профилей. Остальные 69 имён присутствуют; полный снимок — в `KARTA_P5_RBC_UPGRADES-live.txt`.

Что обновлено:

- `KartaUI/integration/Editors.luau`: `effects`, `upgradeGrades` (Red/Blue S/A), `blueHints`, Refactor-алиас; обновлён встроенный Editors в `release` и `KartaUI/dist/KartaUI.luau`;
- `release`: RBC UI-модалка `Configure Upgrades` (4 новые строки); 73 позиции в UI;
- `KartaConfig/check.mjs`: профиль-правила для новых апгрейдов проходят snapshot/save/load;
- `tests/Profiles.luau`: `Profiles.validate` принимает новые правила и старые `Refactor`;
- `RBCResearch/ReleaseMenuSpec.luau`: проверка наличия, описания, guide-грейда (Red/Blue) и меню выбора;
- `RBCResearch/release-check.mjs`: успешно проверяет 79 RBC-настроек, компиляцию и 1949 menu assertions.

Существующие сохранённые профили не переименовываются и не удаляются; новые имена добавляются как дополнительные ключи.

## 4. Тесты и сборка

Финальный build: `cda62f42`, SHA-256 `07A3AB4923E3A3094F690DA1544099696B79BFAB466CA19C0E59B5764DDE96FD`, 95 595 строк.

31/31 команд прошли:

- Python: `P5Fixes.py`, `motion.py`, `farming.py`, `profiles.py`, `antilag.py`, `Flights.py`, `trackprecise.py`, `serverhop.py`, `hubfield.py`, `services.py`, `services.py --soak`, `KartaCore/check.py`, `KartaUI/integration/check.py`, `mutation_preview.py`, `RankLayout.py`, `RBCResearch/bundle.py`.
- Luau: `KartaUI/tests/Transactions.luau`, `luau-compile --binary release`.
- Node: `KartaConfig/check.mjs`, `AtlasImport.mjs`, `LiveConfig.mjs`, `RuntimeFixes.mjs`, `Planters.mjs`, `RBCRejoin.mjs`, `FarmingRuntime.mjs`, `KartaUI/account/check.mjs`, `RBCResearch/lifecycle.mjs`, `RBCResearch/release-check.mjs`, `RBCResearch/test.mjs`, RedBoosting 22 tests.
- `KartaUI/build.py`: dist стабилен (idempotence PASS).

Live-проверки: персонаж после tween-сценариев возвращён в hub-точку (`-111.95, 5.77, 316.26`), live-конфиг `Tween/Flat/8/50` восстановлен; `autoquest.enabled=false` и `combat.snail=false` не менялись. Временные AlignPosition/AlignOrientation после проверок отсутствуют.

Live-проверки и новые очистки подробно описаны выше; временный tween-сценарий был остановлен и восстановлен. `autoquest/snail` настройки в живом профиле не менялись.
