# Karta P5 — живые баги: Stockings и остановка RBC после выбора квеста

## Итог

- Ветка: `feat/karta-p5`, база `e7db9ba`.
- Build: `726c8982` (пересчитан через `KartaUI/account/build.py`).
- `release`: SHA-256 `14D4955F8B629C8272538EE78B78F9C2C7EA1F4F8B8FA8DCCF7F8B2CDBD3055C`, 95 668 строк, CRLF.
- Тесты: **31/31** команд; лог — `KARTA_P5_LIVE_BUGFIX-tests.txt`.
- Живой клиент: Michael Swarm, PlaceId `1537690962`, PID `40640`, игрок `fthftyhd2`.

## 1. Stockings: высокие токены, defer и smart wait

### 1.1. Живая диагностика

Через MCP Potassium прочитана модель `Workspace.Toys.Stockings` и точки `Platform.RewardPos1..3`. Корень персонажа на платформе был `232.77, 35.13, 232.80`; `Platform` — `232.77, 30.78, 232.80`.

`RewardPos` — Attachment; его `.Position` локален, реальная точка спавна — `.WorldPosition`:

| Точка | WorldPosition | `Y - root.Y` | Плоская дистанция от платформы |
|---|---|---:|---:|
| RewardPos1 | 244.24, 38.21, 243.43 | 3.09 | 15.64 |
| RewardPos2 | 232.51, 38.21, 243.43 | 3.09 | 10.63 |
| RewardPos3 | 223.06, 38.21, 243.43 | 3.09 | 14.40 |

Проверка выполнялась без активации Stockings (он был на cooldown; live `ButtonText` показывал `Check inside the Stockings (53:17)`), поэтому замерена именно живая точка, передаваемая `Collectibles.Make` как `Pos`, а не выдуманная высота. Абсолютный `Y` токена на 3.09 выше `HumanoidRootPart` стоящего на платформе персонажа — выше обычного хитбокса без прыжка.

Причина в release:

- `collectToken` после `shortWalk`/`MoveTo` считает токен достигнутым по `distanceTo(token.Position, true)` — это **плоская** дистанция, Y игнорируется. Персонаж стоит под токеном и не прыгает.
- `waitForToken` (Smart Token Wait) работает только для токенов, найденных в animator-карте (`state.tokenAnimatorMap`), а collectibles Stockings туда не входят; поэтому Smart Wait сразу выходил.
- После этого `tracked.deferTarget(token)` ставил defer на 1 секунду; высокий токен снова выбирался, снова не доставался, и так до конца окна сбора.
- Ветка Stockings делала короткую первую попытку `farmFor(options,1)` и затем основной сбор; без прыжка токен не мог быть подобран.

### 1.2. Исправление

- Добавлен `tryHighTokenJump`: если `token.Y - root.Y >= 2`, персонаж многократно прыгает (`humanoid.Jump = true` + `ChangeState(Jumping)`), оставаясь под токеном через `MoveTo`; для loot-токенов окно попытки 4 секунды, для остальных — 1.5 секунды. Успех определяется по исчезновению реального токена.
- После неудачной попытки loot-токен получает короткий defer `0.25s` вместо 1 секунды.
- Для Stockings добавлен отдельный цикл с жёстким верхним лимитом **20 секунд**: пока токен существует в мире, бот повторно вызывает выбор/сбор с прыжком; при отсутствии целей ждёт 1 секунду (smart wait для следующей волны) и выходит.
- `waitForToken` расширен: для `options.toyLoot` (не animator-токены) даёт игре ограниченное окно до 0.4 секунды на событие подбора, затем возвращается к jump-попытке.
- `rewards` для toy-loot передаёт `toyLoot=true`; общий range сбора — 36.

### 1.3. Проверка Smart Wait в живом клиенте

- Live `cfg.autofarm.tokenhold = 0.3`, `cfg.autofarm.smarttokenpriority = false`.
- `state.tokenCollectHook = true`, `state.tokenAnimatorMap` доступна и возвращает таблицу из **99** записей.
- Отдельного game-side модуля `SmartWait` в `ReplicatedStorage` не найдено; механизм Smart Token Wait — это Karta-хук `state.tokenCollectHook`/`state.tokenAnimatorMap` с задержкой `tokenhold`.
- Хук в live-клиенте активен и не сломан. Ограничение: он не покрывает toy-collectibles; для них теперь работают `options.toyLoot` и отдельный Stockings/лойтный цикл.

## 2. RBC: остановка после выбора квеста

### 2.1. Живая диагностика

В live-клиенте после RoundStart Round 3 бот не двигался с позиции Robo Bear; пользователь подтвердил, что специально стоит на месте для диагностики.

Live-факты:

- `ClientStatCache.RoboChallenges.ActiveChallenge.RoundState = "Running"`, `Round = 3` (затем Round 4), `RoundProgressPercent = 0`, `Score = 0`.
- `state.rbc.challenge` — `RBChallengeInfo`: `Visible = true`, но `Position.X.Scale = 1.25` (GUI фактически за экраном).
- Стек потока Autofarm был снят через `debug.traceback(state.passOwner)`:

```
:75424 function rbcStep         -- task.wait(0.1) в ветке entry == "wait"
:75567 function rbcAmuletCheck
:78797 autofarmLoop
```

- Логи KartaConsole: `RBC menu Quest RoboBearQuestSelect 2`, `Bee ...`, `Round RoboBearRoundStart`; затем только `Character is stuck, resetting` и `Paused`. Раунды 1–4 заканчивались с `Score=0`.
- `ClientStatCache` видел `RoundState = "Running"`, но `rbcStep` выбирал ветку `entry == "wait"` и каждые 0.1 с возвращался в ожидание. `RunningSnapshot` строится на этом же кэше, поэтому и он считал раунд активным.

Причина:

- `rbcStep` входил в активную обработку раунда только при условии
  `rbc.challenge.Visible and rbc.challenge.Position.X.Scale < 0.9`.
- При этом `EntryStatus` при `ActiveChallenge.RoundState == "Running"` возвращал `"wait"`.
- Итог: сервер уже запустил раунд, но Karta видела запущенный раунд в кэше, не видела активный RBC HUD (он был `Visible=true`, но сдвинут на X=1.25) и вечно крутилась в `entry == "wait"`, не заходя в выбор поля/фарм.
- Это не ошибка `tweenTo`/`retire`, не `Lob`/`Shower` и не выбор квеста в CombatMenu: стек остановлен именно на UI-условии активного раунда RBC. Game-side `PopupStack` может оставлять `RBChallengeInfo` off-screen; Karta должна доверять `ClientStatCache.RoboChallenges.ActiveChallenge`.

### 2.2. Исправление

- Добавлен `rbc.RoundActive()`:
  - если `RBChallengeInfo.Visible == false`, считаем раунд неактивным (сохраняет корректный конец раунда/меню);
  - если `Visible == true`, приоритет у `rbc.RunningSnapshot()` (кэш); при отсутствии Running — старая проверка `Position.X.Scale < 0.9`.
- `rbc.CanPrepare`, `QuitRound`, `ToyReady`, `EquipmentStep`, `DriveStep`, `UseMaterials`, `FarmCogmowers`, collector/mask leases, ожидание после меню и вся активная ветка/цикл `rbcStep` переведены на `rbc.RoundActive()`.
- После выбора квеста/старта раунда активная ветка теперь входит по `ActiveChallenge.RoundState == "Running"` даже при off-screen HUD; далее выполняются выбор поля, фарм, мобы, апгрейды и переход к следующему раунду.

### 2.3. Что не менялось

- Логика выбора квеста/`CombatMenu`, tween-очистки, Lob/Shower и tween-скоростей не является причиной; регрессионные тесты P5 и `RBCResearch` проходят.
- Live-клиент во время диагностики работал на предыдущем build; финальный `726c8982` в уже запущенный Karta не подменялся. После перезагрузки release исправление вступит в силу.

## 3. Тесты

Новые/расширенные проверки:

- `tests/P5Fixes.py` / `.luau`: высокий токен — `Jump` и исчезновение; ограниченный таймаут высокого токена; Stockings retries без выхода после первого промаха; 20-секундный предел; отсутствие цели ждёт ограниченно; RBC active-state маркеры исходников.
- `RBCResearch/ReleaseMenuSpec.luau`: `RoundActive` при off-screen UI и `RoundState=Running`; `CanPrepare=false` для всех комбинаций `autofarm.enabled`/`autoquest.enabled`/`rbc.enabled`; `Visible=false` остаётся неактивным; UI fallback при `X.Scale<0.9`.
- `RBCResearch/release-check.mjs`: 1963 menu assertions passed.
- Полный набор: Python, Node, KartaCore, KartaUI integration, KartaConfig, Profiles, RBCResearch, RedBoosting, account check, `luau-compile`.

Финальные значения: build `726c8982`, SHA-256 `14D4955F8B629C8272538EE78B78F9C2C7EA1F4F8B8FA8DCCF7F8B2CDBD3055C`, 95 668 строк.
