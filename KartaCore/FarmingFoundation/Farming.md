# Сравнительная матрица Farming

[Все элементы, ключи и номера строк](Controls.md) · [Состояние мира](World.md) · [Дефекты и порядок работ](README.md)

Отдельный эксклюзивный режим поиска серверов и событий описан в [Server Hop](ServerHop.md).

## Phase 5.4 · Precision Maintain, X-Flame и прогноз спор

Срез #35. Исполнение находится в [release](../../release), а не в исследовательских копиях. Новые блоки помечены `FARM ABILITY WINDOWS`, `FARM ENGINE`, `FARM PUFF FORECAST` и `FARM PUFF RUN`.

| Механика | Исполняемая реализация | Источник состояния | Проверка и сохраняющееся ограничение |
|---|---|---|---|
| Precision Maintain | `state.precisionSnapshot`, `state.precisionNeedsMaintain`, `state.precisionMaintainTarget`; выбор цели `state.precisionTarget` и проверка радиуса в `eligible`; вызов из `pickTarget` | Живая плитка `buffs.Precision`: Text стаков и Percent.Size.Y.Scale остатка. Порог Atlas R6: нет баффа, стаков < 10 или возраст > 40 с; при принятой Картой шкале 60 с это остаток < 20 с | Проверены границы, отсутствие, x9, замена и удаление плитки. Далее работает существующий выбор Precision; достижимый Shower в обычном режиме сохраняет приоритет. `precisemin`, Convert `standInPrecise` и `rbc.precisemin` независимы. Возраст выводится из GUI-шкалы, серверные часы и точная длительность в живой игре не измерены |
| X-Flame, окно 12 с | `state.applyAbilityPayload`, `state.syncAbilityFeed`, `state.xflameActive`; `state.xflameTarget`; ветка `pickTarget` и обработчик `X-Flame` в `collectTarget` | Явный payload `X-Flame` из обычного подключения `Events.PlayerAbilityEvent.OnClientEvent` (без `hookfunction`); `Use` открывает окно, `Remove` закрывает, `Update` не продлевает. В оригинале `Use` приходит через `PlayerAbilityEvent`, а 29 огней — через `LocalFX` `LocalFlames` в `workspace.PlayerFlames` | Окно привязано к `farmEpoch` и персонажу, очищается при смене профиля, персонажа и отключении. RBC, подготовка и loot исключены; Precision Maintain имеет приоритет. Если среда не отдаёт payload, окно не открывается, а прежний выбор по видимым счётчикам из `FARM LINEUP` продолжает работать |
| Прогноз спор (эксперимент) | `FARM PUFF FORECAST` (модель и адаптер), `followPuffPrediction` в `FARM PUFF RUN` | `LocalFX` `PuffshroomSporeThrow` с `Start` и `End`, приходящий через существующий наблюдатель; подтверждение — новая модель World Tracker с большим serial и тем же X/Z | Настройка `puffshrooms.predict` по умолчанию выключена. Модель использует `d^0.7/6+0.2`, не читает `Generation`, хранит до 128 прогнозов, ждёт до `due+0.75`, объединяет повторы и закрывается при смене сессии, профиля, персонажа или мира. При отсутствии источника прогнозов нет и обычный поиск Puffshrooms не меняется. Схема `Start/End` подтверждена в собственном проекте Michael Swarm; оригинальная игра не проверялась |

### Phase 5.4 · UX

| Элемент | Где проверено | Результат |
|---|---|---|
| Token Catalog, квадратные иконки, общий `ItemIcons` | KartaConfig, KartaUI, release | Каталог и manifest-иконки используются в Priority Tokens и Allowed Duped Tokens; отдельные старые списки не восстанавливаются |
| Farm Smiley Tokens, вложенные Smiley Requirements | release, tests/AntiLag.luau, tests/Farming.luau | Smiley вынесен в отдельный переключатель; вложенные строки используют `ParentSwitch` и плавное inline-раскрытие KartaUI, а не пересоздание страницы |
| Независимая посадка Sprouts и Plant Only (Alt Mode) | release, tests/Farming.luau, KartaConfig/check.mjs | Раскладка не требует Farm Sprouts; при Plant Only `chooseSprout` не возвращает цель, а цикл вызывает только `farmSprouts`, без `farmStep` и сбора |
| Миграция профилей | KartaConfig/check.mjs, tests/profiles.py | Старые Smiley-списки и неактивная посадка мигрируют; `puffshrooms.predict` у старых профилей получает `false` |

### Проверки Phase 5.4

- Luau: `tests/farming.py` исполняет фрагменты release, включая `FARM ABILITY WINDOWS`, `FARM PUFF FORECAST` и `FARM PUFF RUN`, батчи `__Batch`, подтверждение прогноза, истечение, смену персонажа и профиля, RBC/Shower/Convert-ветки.
- KartaCore и KartaUI: contracts, interface, Anti-Lag, KartaConfig, LocalServices, RBC Research.
- Studio MCP, Michael Swarm: реальный `PuffshroomManager` создал Puffshroom, `OnPollenCollected` вызвал настоящий бросок через `LocalFX`; клиентская копия production-фрагмента предсказала X/Z `(174.30, 234.98)` и подтвердила реальную модель в `(174.3, 235.0)`. Через настоящий сетевой `LocalFX` также проверены `X-Flame` `Use`/`Remove` и границы Precision на реальных Frame/TextLabel. Сохранённый Place не изменялся, Play остановлен.
- Исходники Michael Swarm: `KartaCore/studio/PuffForecast.luau` обновлён без `Generation`; `MichaelSwarm.luau` передаёт только сигнал и часы. Это собственный проект, а не подтверждение поведения оригинальной игры.

## Phase 5.3 · исторический срез Farming

База #33 поверх #32 и #31. При расхождении с историческими разделами ниже использовать этот срез. [Все 123 объявления UI → обработчики и ключи](Controls.md) · [Michael Swarm, контракты и эксперимент](World.md) · [R6 review](../../DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt).

Классы П, Э, К, Н, И, О соответствуют полному переносу, альтернативной реализации, преимуществу Карты, незавершённой функции, реализации без проверки в оригинале и намеренному исключению. Класс присвоен каждой строке в Controls. Отдельные отличия внутри одной группы перечислены ниже.

| Область | Класс | Путь исполнения и остаточные отличия |
|---|---|---|
| Farming и Farm Settings | Э | baseField → chooseFarmField → farmStep. Непустые слоты и ротация по времени, флаг нескольких полей в Debug. Сохранены отмена владельца, локальный индекс целей, временные поля заданий и приоритет доступного Shower перед Precise после расчёта обхода. |
| Дополнения Карты | К | Позиция в поле, Fireflies, Meteor Showers, Puppy Ball, Triangulate, Track Precise, регулируемые задержки Smiley и порог Precision. В сравнённой панели R6 прямых пар нет. |
| Precision | И | При x10 и 60 с линейного остатка >30 с эквивалентно возрасту <30 с. Проверено округление границы, 0 и 60, замена GUI, подготовка RBC и Convert. Michael Swarm допускает модификаторы. Не переносить его длительность, серверные часы или визуальный Dur на все клиенты. |
| Precision, самостоятельное поддержание | И | Phase 5.4 добавила условие R6 59355 (нет баффа, <10 стаков или возраст >40 с) в `FARM ABILITY WINDOWS` и вызов из `pickTarget` для X-Flame/lineup. Обычный Crosshair не несёт FEID; группа использует три записи одного FEID, срок 2,5 с и защиту повторного ID. Convert сохраняет свой приоритет; точная оценка End и стояние после Purple остаются ограничениями. |
| X-Flame и Scorching | И | 18/22 и радиус 40/30 сохранены. При 1–29 нужен заряд либо действующая видимая аура. 0 отключает проверку заряда, у R6 даже при 0 нужен известный счётчик или аура. 25 соответствует стандартному порогу R6. Скрытая или удалённая аура больше не даёт разрешения. Шкала score 0–250 не участвует в заряде. |
| События пассивов | И | Снимки счётчиков и ауры сохранены. Build 5 читает `X-Flame` из обычного `PlayerAbilityEvent.OnClientEvent`-подключения (без hook) и 12-секундного окна с привязкой к профилю и персонажу. В оригинале `Use`/`Update`/`Remove` подтверждены через Potassium MCP; отрисовка 29 огней идёт через `LocalFX` `LocalFlames {A="N", T=8, PID=localPlayer.UserId}` в `workspace.PlayerFlames`. Без payload окно неактивно. Текст без временной метки по-прежнему может устареть. |
| Showers | И | R6 41175, 59379–59465 — 2 с, быстрый выбор в последнюю секунду, обычный до 1,75 с с квадратом времени пути. Карта сравнивает линейное время d/v с остатком 1,9 с, без искусственной задержки быстрого режима. Эти окна — политика выбора. Исправлено сравнение Transparency с абсолютным временем и выбор неподвижным персонажем недостижимой цели. Оба быстрых входа и ожидание используют возраст os.clock, отбрасывают возраст ≥2 с. RBC имеет собственный путь. |
| Coco Combo | Э | Слайдер 0–99, 0 без лимита. Импорт 100 → 0 через K.snapshot, прежние значения 0–20 неизменны. Проверены обычный выбор, чтение лимита быстрым путём, ограничения и сброс. Сохранено окно серии 30 с от выбора по Points или подписи, в R6 58652–55 другое окно 10 с. |
| Convert | Э | См. Phase 5 ниже. Собственные порядок расхода, таймер, порог рюкзака, Bloat >80%, сезонные условия, восстановление маски, reset и отдельный режим RBC. Точный перевод полосы Balloon Blessing в минуты остаётся допущением клиента. |
| Guiding Star и Badges | Э | Чтение живых частиц и списка полей, фильтры, приоритеты, пересмотр badge через 3 с, выдача отдельно. Планировщик R6 и идентичный порядок разрешения ничьих не воспроизводятся. |
| Sprouts | Э | Живой набор, первичное поле может обходить фильтры редкости и поля, привязка остатка к профилю. Как в R6 50801–04 проверяются Stump, Coconut и Mountain. Проверка повторяется перед первой посадкой после перехода. |
| Auto Plant без Farm Sprouts | Н | R6 50839, 51162 подписывается и при одном plant. В Карте посадка доступна с Farm Sprouts. Новый расход Magic Bean у сохранённых профилей с выключенным основным переключателем не включался. |
| Puffshrooms | Э | Сначала редкость и приоритет, затем уровень при включённом highlvlpriority, расстояние и порядок. R6 51286 в реконструкции инвертирует проверку. Сохранены текущая цель при равенстве и исключение mintime для неё. Проверяется также Stump Snail. Maintain 100x использует долю >0,3 вместо возраста <7500. Экспериментальный прогноз включается отдельно и не меняет обычный выбор. |
| Прогноз спор | И | Phase 5.4 перенесла production-модель и адаптер в release, добавила `puffshrooms.predict` (по умолчанию выключено) и ожидание в `followPuffPrediction`. Источник — `LocalFX` `PuffshroomSporeThrow`; подтверждение идёт по новой модели и X/Z без `Generation`. Схема оригинала не проверялась; при отсутствии источника функция остаётся неактивной. Результаты и пределы в World.md. |
| Face | Э | См. Phase 5.1. Единый владелец, освобождение при смене поля, профиля и Convert. Сохранены управление Shift Lock, выбор направления, приоритеты и обновление Flames. В R6 не все UI-ключи читаются непосредственно. |
| Follow Player | Э | R6 912, 56871–56901, 58936, 67355, 71630. В Карте режим по умолчанию выключен. Требует выбранного игрока и Auto Sprinkler. Допустимое поле посещается для размещения, затем возобновляется обычный выбор без замены разбрызгивателей в основном поле. При потере игрока, запрете поля или отключении Auto Sprinkler визита нет. Проверка повторяется после перехода и перед действиями. Отдельные маршруты RBC, Sprouts и заданий сохраняют собственные правила. |
| Sprinklers | Э | Кэш завершённой раскладки, проверка Owner и занятых точек, сброс при удалении и повтор после отмены. Команда размещения не доказывает принятие сервером. В отличие от глобальной проверки R6 ограничение применяется только к обычному Follow. |
| Priority Tokens | Э | Приоритетные иконки, Sprout, Link, Smiley, фильтр Honey, раздельный список дублей. Исправлено неработавшее разрешение Smiley в Allowed Duped Tokens. Для совместимости достаточно одного из двух списков. В R6 Smiley выбирается отдельной задачей. |
| Smiley Requirements | Э | Вместо модального Configure Boosts отдельные настройки. Morph, Love, Focus, Red, Blue, Inspire, количество дублей и меток. В Карте подсчёт в текущем поле, R6 59766–59805 проходит коллекции без явного фильтра поля. |
| Natro Patterns | К | Пять встроенных вариантов, пять стартов, разрешённые поля, импорт, удаление, экспорт и обновление профиля. Позиция разбрызгивателя имеет аналог в R6. |
| Boost Assist | О | Отложен до завершения остальных вкладок. Исторический план ниже не определяет очередность разработки. |

### Границы проверки

- Статика — сопоставлены объявления, обработчики, прямые и динамические обращения. R6 реконструирован и не выполнялся.
- Luau — tests/farming.py подставляет код release в Farming.luau, включая дифференциальные случаи, выбор поля и целей, жизненный цикл, Convert и Face отдельными файлами. KartaConfig/check.mjs проверяет импорт Atlas, экспорт и значения 0/1/20/21/99/100. Для быстрых перемещений проверены выбор и отсечка, физическое движение полного клиента не воспроизводилось.
- Michael Swarm — фрагменты исходников, изолированные Instance, управляемые часы и зависимости. У Precision переход x8 → x9 → x10 и повторный x10 обновили старт до 135, следующий старт 135,2 оставил UI на 135. При остатке 30 из 60 Purple не выбирался. Для X-Flame и Scorching проверены независимый расход, таймер, скрытие и удаление. Для десяти точек Shower последний конец окна +8,75 с, поэтому время получения целой пачки непригодно как общий старт всех целей. Отдельно пройдены смешанные источники Shower и отмена визита Follow при смене поля.
- Оригинальная игра — прямых измерений нет. Доказательств для автоматического включения прогноза или замены новых параметров таймерами Michael Swarm нет. Остатки не блокируют Combat.

## Phase 5.2 · Advanced Farming Mechanics

База #32 поверх #31. Этот раздел уточняет исторические срезы ниже. [Карта](../../release) · [Atlas R6, только статический разбор](../../DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt).

| Механика | R6, номера строк review | Карта и граница подтверждения |
|---|---|---|
| Precision | 59245–59353, 58996–59002, 59355–59376 | Частично. x10 и строгий остаток по GUI. Исправлены граница float32, замена плитки, выбор по FEID и удаление старым таймером. Реальная синхронизация часов неизвестна. |
| X-Flame и Scorching | 42084–42115, 59148–59173, 66881–83 | Частично. Снимок трёх отдельных индикаторов, новый порог KartaUI, сохранены 18/22 и независимый score. Проверен контракт GUI в Place1. |
| Puffshrooms | 41320–41395, 39922–29, 51298–51332, 51709–38 | Только эксперимент. Нет разрешённого источника пары Start/End. В рабочем коде остаются модели, GUI и текущая отмена. |

### Precision

[Описание Precise Bee](https://www.eggvalues.com/bee-swarm-simulator/bees/precise-bee/) и [описание Test Realm](https://bss-test-realm.fandom.com/wiki/Precise_Bee) указывают 60 с и максимум 10 стаков. Это вторичные источники. В R6 первый результат GetBuffInfo вычитается из os.time() в секундах, второй сравнивается с 10. По коду можно установить трактовку первого значения как отметки начала или обновления. Публичный контракт BuffTile, точный момент обновления на x10 и линейность шкалы в живой игре не установлены. R6 для Purple проверяет возраст <30, для maintain отсутствие стаков, <10 или возраст >40. При длительности 60 и линейном остатке это соответственно >30 и <20 секунд. Равенство исключено. Эти условия выполняют разные задачи.

Карта (FARM PRECISION, FARM SPECIAL) перечитывает текущую долю Y.Scale. При x1–x9, отсутствии или отсоединении индикатора Purple не выбирается. При x10 проверяется остаток выше autofarm.precisemin (0–60, по умолчанию 30). Обновление полосы действует на следующем выборе без локального обратного отсчёта. Погрешность 2 мкс покрывает округление float32. В Studio 1/3 × 60 дала 20.000000596. Само значение 60 в настройке исключает Purple. Старая плитка при удалении больше не стирает замену.

Обычный Crosshair различается по цвету, FEID у него нет. Для обеих ветвей обход строится до оценки путей. В группе Purple требуется ровно три записи одного FEID, касание обычной метки возвращает сбор своей группы. Для обычного сбора Precise2 допустима оставшаяся одиночная цель. Таймер 2,5 с удаляет только свою запись. У R6 есть дополнительная оценка достижимости по End, в Карте абсолютное время появления не подтверждено. Доступный Shower сохраняет приоритет, Convert при достижении порога выбирает режим стояния, precisionPrep исключает Purple и Convert. Половина шкалы RBC и rbc.precisemin (номер раунда) независимы. Код NeedsPrecision не менялся.

### Precise safety · build 6–7

Добавлены пять мер, которые в старых Atlas 1.0/1.2/AtlasRework/Never отсутствуют, а в AtlasX уже проверялись как средство от Precise-киков. `Stand In Precise Crosshair` по-прежнему имеет прежний default; его поведение не менялось.

- **Bypass method** — `autofarm.precisemethod` selects either `Recommended: Precise Speed Limit` (default) or `Pace Precise Targets`. Old profiles migrate from `autofarm.precisepace`: true becomes Pace, false becomes Recommended. The old pace switch and the Token Speed Limit setting are gone.
- **Precise Speed Limit** — `vars.precisespeedbonus` (0–100%, default 0), enabled by `autofarm.preciselimitenabled` (default true). While Karta has actually selected and is chasing a Precise target (`state.preciseChase`, same farm epoch and character, autofarm running and not stopped), `WalkSpeed` is capped to `PlayerMovespeed * (1 + bonus / 100)`. A visible target while Karta is busy with another task does not slow the player. At 100% the cap is off; the speed comes from the game's `ModifierCaches.Value.PlayerMovespeed`, not the user's `walkspeed`. The method and slider now live in Farming → Tokens → Precise.
- **Pace Precise Targets** — the second method of `autofarm.precisemethod` (not the default). Before running to a Precise target Karta waits so `distance / time` stays within the game's own speed. With an active Speed Limit the pause is usually unnecessary.
- **Precise Refresh** — `autofarm.preciserefresh` (0–60 с, default 30). При Precision x10 и остатке больше порога пропускаются обычные Precise-цели; Precise Mark-цели, Convert и добивание начатой группы остаются доступны. При активном Convert и заполненной до `standInPreciseAt` сумке пропуск отключается. 60 — всегда трогать, 0 — только при отсутствии x10/просроченном баффе.
- **Finish Precise Groups** — `autofarm.precisegroup` (default true). После выбора цели группа удерживается до её добития или 5 с; выбор других групп ограничивается. Работает по цветовым записям и их `precisegroup`; для RBC/подготовки не применяется.
- **PreciseLog** — в `meta.precise` отчёта build 7: `preciseChases`, `preciseAboveGame`, `preciseMaxImplied`, `preciseMaxVelocity` и до 12 записей `preciseLog` с дистанцией, временем, implied/фактической скоростью, игровой скоростью, `limit` и флагом превышения `limit`. Замер идёт вокруг выбора Precise-цели и её достижения. `Precise2All` и Purple-маршруты обходят остальные нетронутые Precise-цели; допуск достижения waypoint снижен с 6 до 2 studs, чтобы маршрут не срезал угол в зону цели. Обычные цели по-прежнему достигаются `Humanoid:MoveTo`.

Скорость подхода — гипотеза, а не подтверждённая причина серверного `Server error`: отчёты build 5 коррелируют с `walkSpeed = 70…79.2`, а AtlasX-заметки сообщают о том же. Precise targets now come from the LocalFX `Make`/`Touch` events with `FEID` groups (the same source Atlas 1.2 used), and the `LocalFX.ClientRun` hook always calls the original function; Crosshair colours are only a fallback when no event feed is available. The rest of Farm Precise still uses ordinary `Humanoid:MoveTo`. Проверка новых мер — A/B по инструкции в отчёте `KK_PRECISE_ATLAS_COMPARISON.md` (вне репозитория).

### X-Flame

R6 при Update сохраняет Values[1] отдельно для двух пассивов, при Use/Remove сбрасывает соответствующий счётчик. Use X-Flame также ставит задачу на 12 с. Эти события не подключались. [Demon Mask](https://bssmeta.org/database/gear/demon-mask) и [описание пассивов](https://bee-swarm-simulator.fandom.com/wiki/Passive_Abilities) описывают циклы 25 и 30. В Карте идентификатор X-Flame 2594637519 уже использовался в pickTarget, заряд Scorching 5101327864 в rbc.PassiveCount, аура 5101329167 в boostsgrid. Это соглашения клиента, без гарантии стабильности Roblox API.

FARM LINEUP считывает GUI заново при выборе. 18–21 дают радиус 40, 22–24 дают 30. Minimum Scorching Tokens To Line Up (autofarm.xflametokens) равен 0 для совместимости со старыми профилями. Для режима с порогом R6 выбрать 25. При 1–29 нужен заряд не ниже порога либо активная аура. В R6 даже порог 0 требует известного счётчика или ауры. Score ауры 0–250 и RBC scorchthreshold не участвуют. Пропущенные, дублирующиеся, затенённые плитки, cooldown и выход за диапазон не дают достоверного счётчика. Старое число не кэшируется. Зависший видимый текст без временной метки отличить от неизменного заряда невозможно. При отсутствии X-Flame выравнивания нет.

### Puffshrooms

R6 сопоставляет первый совпавший X/Z исходной модели со Start, проверяет остаток, уровень, поле, редкость и ограничения боссов. Совпадающие координаты неоднозначны. Конец полёта оценивается как os.clock() + |End − Start|^0.7 / 6 + 0.2 (трёхмерная дистанция). Словарь по End заменяет запись при совпадении. До дедлайна выбирается ближайшая по X/Z точка с полем, только если нет подходящей модели. Бросок может отменить менее приоритетную задачу. Для прогноза выбирается поле, продолжение возвращает farm. Подтверждения родства с новой моделью по ID нет. Удаление источника само по себе не отзывает точку. Задержка доставки и ошибка ETA не измерены.

В Карте PuffshroomSporeThrow встречается в фильтре эффектов. Одна строка имени не подтверждает доступ к Start/End, их системе координат или моменту броска. [Изолированная модель](../../tests/PuffForecastResearch.luau) проверяет совпадение, перекрытие, неверный прогноз, отмену и очистку. Не включать в World Trackers до получения разрешённых наблюдений броска и фактического появления с сопоставимыми часами. Настроек прогноза нет.

### Проверка и переход

- Статика — review R6 и указанные блоки release. Полный клиент и R6 не запускались.
- CI — tests/farming.py подставляет фрагменты release в tests/Farming.luau. RuntimeFixes.mjs проверяет замену плитки. Модель спор запускается отдельно и не доказывает интеграцию.
- Studio — неопубликованный Place1, Server Play, управляемые Frame, TextLabel, ImageLabel и Part. Проверены пороги, удаление индикаторов, группы, замена прогноза реальной целью и истечение. Сеанс остановлен.
- Живая игра — измерений нет. Нужны разрешённые записи переходов x9 → x10 → обновление → исчезновение, заряд → аура → сброс и бросок → появление. Это не блокирует отдельный Boost Assist. Convert, Face и Scheduler остаются существующими владельцами своих состояний.

## Phase 5 · Convert

Срез main после #29 и #30. В R6 учитывается только подтверждённое исполнение в review-файле. Новый блок [BEGIN CONVERT](../../release) проверяет вход отдельно от продолжения. state.lastConvert хранит причину входа и результат последней операции.

| Функция | Карта до | Atlas R6 | После |
|---|---|---|---|
|UI и профили|[66671-66720](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/release#L66671-L66720) Общий процент подписан как Honey|[67064-67163](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L67064-L67163) Общий honeyat и отдельный balloonat|Bag Threshold (%) для обоих режимов, ключи сохранены. Выбор Wreath сохраняется вне сезона.|
|Мёд и задержка|[56388-56401](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/release#L56388-L56401) Таймер без привязки к профилю|[57736-57752](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L57736-L57752) Старт возможен от 95%|Сохраняем точный порог 1–100 включительно, ожидание от достижения порога. Сброс при падении, смене параметров, персонажа или профиля.|
|Balloon Blessing|[56507-56543](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/release#L56507-L56543) Шкала × 60, до проверки поля|[58071-58103](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L58071-L58103) Время по BuffTile, отсутствие баффа или ≤ порога|Сохраняем шкалу Карты и приоритет до Field Only и Wait. Запоминаем конкретный шар для завершения.|
|Bag и Bloat|[56545-56681](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/release#L56545-L56681) Повторные OR-ветки|[58119-58178](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L58119-L58178) Любой Bloat либо строго > 0.8|Сначала Any Bloat, затем > 80%. При отключённых условиях остаётся независимый Honey.|
|Field Only|[56920-56939](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/release#L56920-L56939) Исключение у Ace|[58110-58118](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L58110-L58118) Есть исключение для начального таймера|Для запуска по рюкзаку требуется текущее поле, включая временное. После выхода к улью проверка поля не повторяется.|
|Instant|[56361-56387](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/release#L56361-L56387) Wreath, Micro, Ticket A/B/C|[67101-67121](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L67101-L67121) Есть UI, в 57991–58190 подтверждён только Whirligig как действие Instant|Сохранён порядок Карты и доступ 0/10/25 пчёл. Один успешный расход на проход без рекурсии. Micro только в поле. Instant и материалы предшествуют ожиданию у улья.|
|Сезон и защиты|[56705-56745](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/release#L56705-L56745) Festive, звёзды и Tidal|[57991-58057](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L57991-L58057) Snowflake и Coconut до звёзд|Wreath только в сезон вне активного RBC. Snowflake и Cool Breeze только в сезон. Festive блокирует вход, ауры блокируют обычный возврат и Instant.|
|Precision и Coconut|[51875-51878](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/release#L51875-L51878) Отдельная цель Precision|[59592-59625](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L59592-L59625) Отдельный порог Precision|Не меняем выбор цели. [Coconut](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/release#L52043) и [R6](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L60351) используют ≥. Расход Coconut требует также порога Honey.|
|Reset и Whirligig|[56508-56541](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/release#L56508-L56541) Ожидание CharacterAdded без срока, затем фиксированная пауза для Whirligig|[57754-57805](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L57754-L57805) Проверка расстояния до 4 с|Один намеренный reset до маски, максимум 15 с. Whirligig при удалении > 9, ожидание до 4 с, далее штатный путь.|
|Маски|[55313-55320](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/release#L55313-L55320) Для Wreath нужны оба флага|[58290-58304](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L58290-L58304) Восстановление defaultmask|Wreath независим. Возврат обнаруженной маски или defaultMask, при смене профиля учитывается новый default. Чужая маска не заменяется.|
|Исполнение|[56946-57055](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/release#L56946-L57055) Ошибка могла повторяться без ограничения, счётчик безусловный|[58198-58265](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L58198-L58265) Отдельный запрос на принудительный режим|RBC Convert Pollen явно запрашивает rbc. Иные вызовы через selectMode. Считаем drained и empty. После трёх ошибок шага выходим. Enzymes для выбранного шара.|
|Совместимость|[63901-63910](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/release#L63901-L63910) RBC вызывает общий цикл|[58198-58212](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L58198-L58212) Есть принудительный вызов|Нет записи в currentField, combat или quest. Используются checkFarmPass, farmEpoch и retire владельца потока.|

[Интеграционные тесты](../../tests/Convert.luau) выполняют блок из release с подменёнными временем, персонажем, инвентарём, игрушками и ульем. Проверка реального времени появления аксессуара, активации улья и переходов между RBC, Combat и Quests остаётся клиентской.

## Phase 5.1 · Face

Зависимость — [Phase 5](https://github.com/JustFt1337/KonturnayaKarta/pull/31). Точки входа в [release](../../release) — BEGIN FACE, FLAME REFRESH, state.faceQuest. Для полевых целей сравниваются расстояния в XZ.

| Функция | Карта до | Atlas R6 | После |
|---|---|---|---|
|Параметры и частота|[66461-66496](https://github.com/JustFt1337/KonturnayaKarta/blob/bd487d624fa86d12ee353a5643148de15f2af5ec/release#L66461-L66496) 11 существующих элементов|[67249-67281](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L67249-L67281) Те же режимы и направления|Сохранены ключи KartaUI. Обновление на Heartbeat. Refresh Flames задаёт приоритет пламени, отдельной настройки частоты в этом R6 нет.|
|Поле и движение|[53030-53043](https://github.com/JustFt1337/KonturnayaKarta/blob/bd487d624fa86d12ee353a5643148de15f2af5ec/release#L53030-L53043) Любое поле под игроком|[43152-43165](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L43152-L43165) Активное поле и фаза farm|Проверяем текущую зону и поток Autofarm. Уступаем движению, Convert, stop и отдельному запросу Quests.|
|Bubbles|[53043-53076](https://github.com/JustFt1337/KonturnayaKarta/blob/bd487d624fa86d12ee353a5643148de15f2af5ec/release#L53043-L53076) Два обхода|[43165-43225](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L43165-L43225) Дальний пузырь > 6, Gold из события|Один обход particles, поддерживаются данные события и Fire Yellow. Обычный режим включает золотые объекты.|
|Balloons|[53077-53101](https://github.com/JustFt1337/KonturnayaKarta/blob/bd487d624fa86d12ee353a5643148de15f2af5ec/release#L53077-L53101) Два обхода, > 6|[43226-43273](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L43226-L43273) > 5, Tidal Surge|Один обход World Trackers, собственный шар, > 5, Gold, без Transparency. Проверяются Body и PlayerName.|
|Blooms и Center|[53103-53116](https://github.com/JustFt1337/KonturnayaKarta/blob/bd487d624fa86d12ee353a5643148de15f2af5ec/release#L53103-L53116) Дальний Stem|[43274-43302](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L43274-L43302) Ближний Stem|Берём более близкий Stem при d > 6. Резервный центр активного поля при d > 6, как в [R6](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L43384).|
|Flames|[53117-53178](https://github.com/JustFt1337/KonturnayaKarta/blob/bd487d624fa86d12ee353a5643148de15f2af5ec/release#L53117-L53178) Дистанция > 4, два пути|[43303-43383](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L43303-L43383) Ближний > 5, обновление в радиусе < 30|Общий fireView. Событие с остатком от 1 (исключая) до 3 с имеет приоритет. Больше 3 с блокирует копание при Refresh до появления срочной цели. Для Instance без End остаётся оценка по времени регистрации.|
|Время жизни|[48267-48308](https://github.com/JustFt1337/KonturnayaKarta/blob/bd487d624fa86d12ee353a5643148de15f2af5ec/release#L48267-L48308) Старый таймер удалял новую запись|[41296-41313](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L41296-L41313) Обновление End, максимум 12 с|Срок до 12 с. Удаление только собственной записи. Для обычного Farming размер остаётся ограничен шестисекундной шкалой.|
|BodyGyro|[60643-60679](https://github.com/JustFt1337/KonturnayaKarta/blob/bd487d624fa86d12ee353a5643148de15f2af5ec/release#L60643-L60679) Общий объект для Face и Quests|[43394-43428](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L43394-L43428) Повторное использование и снятие|Один владелец, только ось Y. Все три пути Jelly Beans используют faceQuest. При смене корня, метода или профиля объект снимается. Направление Shift Lock уступает цели BodyGyro.|
|Shift Lock|[12837-12848](https://github.com/JustFt1337/KonturnayaKarta/blob/bd487d624fa86d12ee353a5643148de15f2af5ec/release#L12837-L12848) Иконка, направление только при включении|[1837-1873](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L1837-L1873) MouseBehavior и кнопки GUI|Проверяем LockCenter и иконку, оставляем клавиатурный ввод Карты. Поворот меняется при смене направления. Снимаем только свой lock. Возвращаем камеру, если её последняя запись осталась нашей.|

[Тест Face](../../tests/Face.luau) исполняет оба блока release с имитацией Heartbeat, камеры, клавиш, экземпляров и World Trackers. Для клиента остаются задержка применения Shift Lock, мобильное управление, реальные материалы частиц, физика BodyGyro и переходы между полями с Anti-Lag.

### Историческая заметка · Boost Assist отложен

[Atlas R6, 71388–71464](https://github.com/JustFt1337/KonturnayaKarta/blob/5eedf31/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt#L71388-L71464) запускает помощь при выключенном Autofarm. Сначала Combo Coconuts, затем Showers. Пустой выбор выключает помощь.

1. Добавить в KartaConfig независимые ключи assist.enabled, combococonuts и showers, по умолчанию false. Связать их с тремя контролами KartaUI после подключения исполнения. Проверить импорт старых профилей.
2. Запускать через существующий threads при включении и live apply. На Heartbeat снять текущие root, фактическое поле, farmEpoch и состояние отмены. Пропускать при Autofarm, Convert, RBC, Combat, Quests, stop и чужом движении. Не присваивать currentField и не включать Face.
3. Передать поле и локальный радиус через opts существующим combo и showers. Отделить разрешение Showers для assist от autofarm.farmshowers. Сохранить лимит Coco Combo и проверку достижимости Shower. При успехе первой цели не брать вторую в том же проходе.
4. Выполнять только выбранную цель через существующее движение с проверкой владельца до и после ожиданий. Отменять собственную прогулку при ручном вводе, смене поля, профиля, персонажа или старте другой задачи. Не менять маски, камеру, Shift Lock, приоритеты токенов и настройки владельца поля.
5. Проверить четыре сочетания настроек, одновременные цели, исчезновение WarningDisk, смену профиля в пути, смерть, ручной ввод и включение Autofarm во время движения. Проверить отсутствие оставшихся соединений и отсутствие вызовов Convert. Запустить оба набора CI и отдельно проверить клиент с Anti-Lag и Natro Patterns.


## Phase 3.5 и 4 · исторический срез до #31

База Phase 3.5 — [#28](https://github.com/JustFt1337/KonturnayaKarta/pull/28), сравнение с [#27](https://github.com/JustFt1337/KonturnayaKarta/pull/27). Оба PR уже были слиты, стабилизация опубликована отдельно в [#29](https://github.com/JustFt1337/KonturnayaKarta/pull/29). Исторические номера строк ниже относятся к исходным снимкам. Текущие точки входа удобно искать по именам в [release](../../release).

Д — дифференциальная проверка с сохранённым телом pickTarget из feb6110. Л — Luau с фрагментами release и подменёнными зависимостями. С — ручная проверка в Studio на отделённых от сцены Instance в Place1, без запуска клиента. Р — статическое ревью. Покрытие относится к указанному сценарию, не ко всем комбинациям настроек.

| Функция | Карта / R6 | Исполнение и отличия | Покрытие и остаток |
|---|---|---|---|
| Основной цикл | Да / да | Один диспетчер specialTarget, затем commonTarget. R6 разбивает выбор на задачи с приоритетами. В Карте исполнение остаётся за collectTarget и farmStep | Д по 12 путям. Игровые прерывания проверить отдельно |
| Поля и Follow | Да / да | Ротация заполненных слотов, профиль и исчезновение игрока обработаны в chooseFarmField | Л. Проверить с исчезновением персонажа и переходом в Quests |
| Badges, Planters, Quests, Boosters | Да / да | Временные назначения поля сохранены, порядок не менялся | Л по выбору поля, Р по выполнению заданий |
| Sprouts | Да / да | Membership и обратимые фильтры, общий короткий путь loot | Л по 25 парам и отмене, Д по loot. Проверить реальный сбор |
| Puffshrooms | Частично / да | Фильтры и D10 исправлены. R6 41320 получает начало броска и сопоставляет с родителем. В Карте имя события присутствует в списке, подтверждённого потока данных для прогноза нет | Л по смене приоритета, таймера, профиля, папки и исчезновению. Нужен источник с началом, назначением и временем |
| Guiding Star | Да / да | Один Particles и фильтр в выборе поля вместо отдельного владельца | Л, С по замене папки. Проверить совместно с ветром и бустерами |
| Priority Tokens, Link, Ignore Honey | Да / да | Текущие правила поверх индекса по полям, в R6 классификация при появлении | Д по Link, приоритету, запасной цели и пропуску. Л по изменению правил и позиций. Проверить стоимость Raycast |
| Duped, Bear, Smiley | Да / да | Сохранена задержка Карты и условия по баффам и количеству объектов поля | Л по порогам и поздней иконке. Время рождения до подписки неизвестно |
| Precision и Track Precise | Да / да | Одна оценка обычных и групповых меток. Перед Showers строится avoid, выбор метки возвращается после Showers. R6 59260 проверяет возраст менее 30 с. В Карте 60 — масштаб UI, реальная длительность не доказана | Д и С по очередности, Л по отмене hold и разделению RBC. Сверить таймер и групповые метки в клиенте |
| Showers | Да / да | В R6 41175 и 59379–59465 отдельное окно 2 с и отсечка 1,75 с, в реконструкции квадрат времени пути. Карта сохраняет 1,9 с, линейное расстояние и Fast-режим. Возраст по монотонной отметке вместо целых секунд. Для существующего диска возраст начинается при синхронизации | Д по nowait и RBC, Л и С по смене размера и удалению. Подтвердить границу попадания |
| Clouds, Balloons, Marks | Да / да | Снимки общие с Windy и Face, группы по близости пересчитываются отдельно | Л по смене поля, равенству групп, очистке. Нужен клиент с Anti-Lag |
| Blooms и Petals | Да / да | Живой Stem задаёт origin и range в пределах шага. Petals используют общий Particles и сохраняют задания | Д по переопределениям, С по появлению PetalPart. Проверить сбор при смене задания |
| Bubbles, Fuzz, Flames | Да / да | Один источник частиц для первых двух, временные свойства читаются при выборе, фильтры не уничтожают исходный объект | Д по Bubble, Л по Fuzz и Flames. Проверить смену размера PF |
| Pop, Gummy, Scorching, X-Flame | Частично / да | У Карты остались 18/22 по X-Flame и score ауры. В R6 42108 и 59156 независимое число токенов до активации. Чтение ауры его не заменяет | Р. Нужен подтверждённый счётчик с событиями расхода и сброса |
| Auto Dig, Sprinklers | Да / да | Расстановка сохраняет проверку владельца. Закрыто окно повторного захвата между установками. Без Owner или PlayerName возможен повтор | Л по отмене и персонажу, Р по Dig. Проверить имена владельцев в клиенте |
| Natro, Farm Near Position | Да / прямой аналог не установлен | Сохранены редактор и позиции. Таймауты и отмена движения общие | Л по walkTo, Р по маршрутам. Пройти точные шаги и Toys |
| Coco Combo | Да / да | Один выбор Combo. У Карты ноль без лимита, в R6 100. Сохранены два входа и окно 30 с | Д по обычному режиму и loot. Проверить смену поля при активной серии |
| Fireflies, Meteor, Puppy Ball, Triangulate | Да / прямые пары не установлены | Сохранены собственные условия, Triangle в общем Particles. Поздний Heartbeat не возвращает удалённый диск | Л по событиям, Р по специальным маршрутам |
| Convert и маски | Да / да | Сохранены Honey, Balloon, Instant и сезонные условия. Собственные пороги Convert продолжают влиять на Precise и Coconut | Р. Следующий набор тестов по границам и восстановлению после отмены |
| Face | Да / да | Отдельный цикл, общие источники. Методы ориентации не менялись | Р. Проверить снятие Shift Lock и BodyGyro |
| Boost Assist | Нет / да | Boosters Карты не эквивалентны двум фоновым задачам R6 | Р. Отдельная итерация после Convert и Face |

### Контракты и намеренные отличия

- [Стенд](../../tests/farming.py) исполняет [сценарии](../../tests/Farming.luau) и замороженную версию выбора из #27. Прежние маршруты 1–3 — loot без Combo, при достигнутом лимите и при отсутствии цели. Маршруты 4–6, 7–9 и 10–12 — Combo выключен, лимит достигнут или нет кандидата. В каждой тройке проверяются обычный режим, отсутствие подходящего Bloom и активный Bloom. Сравниваются тип, объект, origin и range. При ignorefield посадка на поле исключается. Ветка выбора вне поля не означает «любое поле».
- Пробный выбор копирует avoid, исполняемый шаг передаёт собственную копию. Последний владелец движения, персонаж и поле проверяются после ожиданий. Неполная разметка Combo пропускается. Отмена return прерывает проход, прочие ошибки специализированного этапа регистрируются в targetFailure.
- Частицы используют один ChildAdded и ChildRemoved плюс наблюдение родителя при наличии сигнала. Данные WarningDisk очищаются по факту ухода независимо от размера на выходе. После замены источника отложенная обработка не может заново опубликовать старый диск. Неизменившийся Membership возвращает тот же замороженный набор, оболочка snapshot создаётся при чтении. Группы пересобираются при изменении состава. Совмещение с дополнительными записями требует копии.
- Scheduler V0.4 уместен для ограниченной по времени отложенной диагностики. В текущем пути необходимости нет. Выбор зависит от данных текущего шага, обход всех пар overlap не ограничен фиксированным бюджетом, движение и ожидание требуют yield. Сохранены текущие владельцы и один периодический поток overlap. Глобальные threads и connections не заменялись. Л проверяет повторную регистрацию, отказ запуска, позднее событие, CancelAll и очистку.

### Цена индекса

[Один прогон CI](https://github.com/JustFt1337/KonturnayaKarta/actions/runs/49581711453/job/152674633109). Команда `python3 tests/farming.py ./build/luau`, Luau 0.750. 24 запроса по 12 полосам, включая холодное заполнение. Время CPU в мс. Изменяемые позиции меняют поле. Одинаковая сумма X и проверка числа определений поля обязательны. Часы игры в стенде не идут, периодический сброс через 2 секунды сюда не входит.

| N | Доля перемещений, % | Полный проход | Индекс #28 | Индекс Phase 4 | Определений поля у каждого индекса |
|---:|---:|---:|---:|---:|---:|
| 120 | 0 | 0.61 | 0.28 | 0.31 | 120 |
| 120 | 10 | 0.61 | 0.46 | 0.44 | 396 |
| 120 | 100 | 0.62 | 2.07 | 1.55 | 2880 |
| 1200 | 0 | 7.05 | 3.15 | 3.02 | 1200 |
| 1200 | 10 | 7.14 | 5.59 | 4.74 | 3960 |
| 1200 | 100 | 6.81 | 22.59 | 16.88 | 28800 |
| 4800 | 0 | 29.17 | 14.20 | 14.58 | 4800 |
| 4800 | 10 | 29.35 | 24.30 | 21.14 | 15840 |
| 4800 | 100 | 32.86 | 105.50 | 72.32 | 115200 |

Сверка обоих наборов и удаление пропавших записей по reverse остаются O(n), чтение выбранной корзины O(k). Два соединения на Collectibles независимо от N. Новая версия сохраняет запись при перемещении и не создаёт список источников при каждом проходе. При 4800 объектах и 100% перемещений исключается создание 110400 повторных записей за 23 обновления. Таблицы корзин могут пересоздаваться. heapDelta по gcinfo включает сборку мусора и подготовку данных, поэтому не измеряет суммарные аллокации. Дешёвое определение поля и непрерывное движение могут сделать полный проход выгоднее. Синтетическая геометрия не измеряет FPS и Raycast в Roblox.

### Дальнейшая приёмка

1. В клиенте сравнить порядок Shower и Precise на границе таймера, сменить профиль во время ожидания и перехода к Puff. Проверить реальные индикаторы Precision и владельцев Sprinklers, затем Natro, Combat, Quests и Toys при смене персонажа.
2. Зафиксировать достоверный источник счётчика Scorching и траектории спор. Для первого проверить сброс после активации, для второго сопоставить прогноз с появившейся моделью и проверить отмену при ошибке. Пока источников нет, не добавлять переключатели.
3. Следующие самостоятельные PR — Convert с таблицей порогов, Face с освобождением ориентации, затем Boost Assist с отменой и восстановлением исходного режима. Не ставить их в зависимость от прогноза спор.

## Phase 3 · состояние поверх PR #27

База сравнения — `feb6110`, референс — Rewrite R6. Ссылки на строки ниже в историческом разделе относятся к снимкам Phase 1. В новой версии искать по именам функций и маркерам в [release](../../release). Проверки — [извлечение фрагментов](../../tests/farming.py) и [стенд Luau](../../tests/Farming.luau). Ни один результат стенда не подтверждает поведение в Roblox.

| Категория | Возможность | Контракт и отличие |
|---|---|---|
| Реализовано | Поля, Follow, Sprouts, Badges | Сохраняется порядок `chooseFarmField` Phase 2, включая пропущенные слоты, отмену при смене профиля и собственный выбор поля Combo. |
| Реализовано | Guiding Star | Как в R6 67173–86, доступны объекты до включения. Один поток событий Particles для нескольких видов. При нескольких разрешённых полях берём первое по имени. Фильтр обратим, Boosters по-прежнему проверяются после звезды. |
| Реализовано | Puffshrooms и Quests | В R6 51210–96 и 51335–51575 разделены наблюдение и выбор. В Карте начальный снимок и повторное чтение неполных моделей. Включение квеста независимо от обычного режима. Приоритеты по убыванию — редкость, поле квеста или приоритетное поле, уровень при High Level Priority, расстояние, порядок появления. Удержание равной текущей цели исключает переключения из-за движения. D10 исправлен и проверен в обоих порядках. |
| Реализовано | Условия Puff | Minimum Time включительно при выборе, активная цель остаётся до исчезновения или истечения таймера. Фильтры времени, уровня, редкости, поля и доступности не удаляют объект. Верхние две редкости доступны и в списке минимума. После удаления — прежнее окно сбора. При замене источника или профиля — выход без сбора. Сохранена проверка x100 по локальной шкале. |
| Реализовано | Priority Tokens и Loot | Группировка по полям из R6 41644–97. В отличие от одноразового elseif при появлении, каждый выбор читает действующие правила и текущую иконку, включая Link, Spots и добычу Sprout. Сохранена трактовка ignorefield как зоны вне полей. Допущение при неизменной позиции — статичные границы зон максимум две секунды. |
| Реализовано | Duped, Smiley и Bear | Одна классификация на решение, без ожидания FrontDecal в подписке. Исправлен инвертированный фильтр Smiley. Помимо старой задержки есть выключенные по умолчанию требования R6 59727–59804 — Bear Morph, Baby Love, четыре счётчика, количество дубликатов и меток именно текущего поля. Ноль отключает порог. Возраст существующих объектов отсчитывается с начала наблюдения. |
| Реализовано | Balloons, Marks, Flames, Clouds, Blooms, Bubbles, Precision | Повторное чтение тела, владельца, PF, Plane, Stem, цвета и Sign. Выбор группы сначала по размеру, потом по близости. Удалены сравнения с переменными другого регистра и поиск BalloonBody внутри самого тела. Частичные Station не создают вложенных бессрочных подписок. |
| Реализовано | Precise | `precisemarkstand` по R6 59620–35 ждёт до четырёх секунд у последней доступной цели без Scorching. Выключено по умолчанию, исключены RBC, подготовка и loot. Основной порог оставлен на шкале 60 с. R6 59260 и две ветви RBC соответствуют середине шкалы при 30 с, реальная длительность этим не установлена. |
| Уступает Atlas | Farming Engine | Вместо 12 копий используется `commonTarget`. До него остаются специализированные ветви RBC, Combo, Precise и событий. Последовательность общего выбора — Link, приоритет, Cloud, Fuzz, Bubble, Flame, Triangulate, запасной токен, Leaf. Ошибка шага видна в Field Decision, отмена распространяется наверх. Ожидания остаются в текущем потоке, Scheduler локальных служб не получает блокирующие задачи. |
| Уступает Atlas | События, Puff и время жизни | Физические объекты и GUI остаются источником данных. Прогноз спор R6 41320 и точный возраст до старта наблюдения не восстановлены. Индекс сверяет позиции за O(n) на решение. Ветви Showers, Petals, Fuzz и Coco используют прежние входы. |
| Отсутствует | Отдельный порог Scorching для X-Flame | R6 59153–62 требует независимый счётчик. Карта сохраняет пороги X-Flame 18/22 и отдельный score активной ауры. Источник именно предактивационного счётчика не подтверждён. |
| Отсутствует | Boost Assist | Оставлен за пределами итерации. Convert и Face остаются отдельными потребителями. |
| Преимущество Карты | Natro, Coco Combo, позиции, Fireflies, Meteor Showers, Puppy Ball, Triangulate | Сохранены редактор, нулевой лимит Combo, собственный выбор позиции и дополнительные цели. Воспроизведение паттернов и боевые маршруты не менялись. |
| Преимущество Карты | Обратимые фильтры, переключение профиля | KartaUI, KartaConfig и KartaCore V0.4 сохранены. Выбор токена не требует повторного появления при изменении приоритета. Наблюдатели не зависят от переключателя Anti-Lag. |

### Воспроизведение замеров

Запустить `python3 tests/farming.py ./build/luau` из корня с Luau 0.750. [Прогон на 6a46a6e](https://github.com/JustFt1337/KonturnayaKarta/actions/runs/49571982967/job/152639711825) включает 1200 объектов, 12 полей и 120 запросов с чередованием полей. Измеряется часть выбора ближайшего токена с начальным заполнением и сверкой индекса, без чтения иконок, движения и отрисовки. Контрольная сумма 780 в обоих случаях. Логические часы заморожены, периодическая очистка за двухсекундной границей не входит в замер. Время CPU по os.clock, единичные замеры, порогов CI по скорости нет.

| Определение поля | Полный проход | Индекс |
|---|---:|---:|
| Чтение готового поля | 4,280 мс | 5,488 мс |
| Поиск по 12 полосам | 18,667 мс | 5,818 мс |
| Число вызовов в каждом варианте | 144 000 | 1 200 |

После 60 перемещений и 60 удалений следующий запрос выполнил 60 определений поля. Для дешёвого чтения полный проход быстрее. При более дорогом поиске окупается кеширование. Это не измерение Roblox Raycast, потребления памяти или FPS.

### Регрессии и границы

- Глобальные threads публикуют владельца до запуска и снимают только своего. Ошибка запуска теперь тоже освобождает запись. Замена connections и отмена движения проверены моками. Для точного walkTo событие завершения повторно сверяется с целью. Допуск 1,5 по горизонтали сохранён. Sprinklers больше не повторяют отменённый запрос. Совпадение имени и позиции без владельца не доказывает принадлежность, поэтому в таком случае возможна повторная установка.
- Membership владеет данными папок через Registry. Смена источника обнаруживается при чтении, удаление корня снимает подписки через AncestryChanged. Particles общие с прежними событиями. Отключение одного потребителя не останавливает остальных. Collectibles используют прежнюю пару connections с начальной синхронизацией и проверкой владельца. Отметка о попытке сбора действует секунду отдельно от исходного набора.
- Стенд не запускает клиент. В Roblox проверить два профиля на одном поле, смену во время пути к Puff, исчезновение перед сбором, живого Crab, таймеры и тексты пяти редкостей, выключение и повторный запуск. Повторить с Anti-Lag и без него, переключить Face и Windy независимо от Farming. Проверить реальные имена, типы и владельцев частей.
- Для точных шагов Natro и Toys проверить смену персонажа и таймаут. Для Quests и Combat проверить переключение поля в пути. Для RBC проверить приоритет подготовки и возврат в обычный Farming. Для Smiley проверить пороги, номер поля и видимость после зарядки. Для Precision сверить шкалу с секундомером и прерывание ожидания при появлении ауры.

### Следующая итерация

1. Сверить эти сценарии в Roblox, измерить стоимость getFieldAt и обработки появления на реальном потоке. Сначала устранить фактические регрессии.
2. Объединить оставшиеся развилки Precise, Showers и Coco на трассах с фиксированным порядком, затем перенести оставшиеся краткоживущие цели. Не менять геометрию навигации.
3. Подключить порог X-Flame и прогноз Puff только при достоверных данных. Затем отдельными изменениями сравнить Convert, Face и Boost Assist.

## Историческая матрица Phase 1

К — release, A — реконструкция R6. В таблице приведены пути исполнения отдельно от [объявлений UI](Controls.md). В означает высокую уверенность в прямой связи кода, С — частичное сопоставление или условный путь, Н — полноценная реализация не установлена. Ни одна оценка не означает проверку в игре.

| Раздел и настройки | К · связь с исполнением | A · связь с исполнением | Вывод, зависимости и риск |
|---|---|---|---|
| Farming · поля 1–3, интервал 1–60 минут, включение | 71184–71224 смена поля перезапускает активный поток. 70158–70206 таймеры, 73719–37 внешний misc.farmmultiplefields | 66818–43 отменяет setfield через context. 57687–57731 смена полей, 70718–39 autofarm.multiplefields | В. Проверять None и смену профиля посреди интервала. Два разных ключа внешнего переключателя |
| Farming · Auto Dig, Auto Sprinkler | 71226–59 отдельный поток копания и пара событий Gadgets, 51122–79 постановка и сброс | 66844–62 копание тоже отдельный поток, 58936–77 установка по полю | В. Не считать все действия A задачами scheduler. У К D4. Позиция разбрызгивателя действует и без паттерна |
| Farm Settings · Pop, Gummy, Scorching, score 0–250, X-Flame | 70099 ограничивает прерывания по аурам, 51494–51509 читает пассивный счётчик с границами 18 и 22, 51695–51738 score | 51740–52,58988–59161 использует состояние пассивов и дополнительный xflametokens 0–29 | В. Два порога имеют разный смысл. Не заменять score настройкой токенов |
| Blooms, Petals, Bubbles, Fires, Marks | 12030–33,12069,51236–51324,51619–51,52887. Общий overlap для шаров и меток, Face тоже потребитель | 41738–62,42028–79,60180,60894,60963,61110. Задачи и данные поля | В по связям, С по эквивалентности. Учитывать задания и разные требования к времени жизни |
| Leaves, Clouds, Balloons, Fuzz Bombs, Showers | 51583–51603,51882,52819,51242–60. Облака делятся с Windy, листья с Ant | 59479,60718,60847,61110,61551. Переключатели 66929–57 | В. Повторный обход и устаревшие ключи после отключения у К. Не снимать общий источник по одному флагу |
| Fireflies, Meteor Showers, Puppy Ball, Triangulate | 61886,70047–69,52946–47,51869. Зависят от времени суток, Particles, мяча и ReindeerFetch | Отдельных контролов в Farming не обнаружено. Triangulate как иконка 66978 не равнозначен режиму | В по К, С по отсутствию пар. Сохранить. Проверить появление мяча до включения |
| Precise, Mark, Track, minimum time | 52717–88 и 57374–57479 используют Precision, проценты и два набора целей. Track 71317 вызывает 10880. Для ползунка 71330 прямой связи с решением нет | 59231,59355,59588–59626 отдельные avoid, maintain, precise. 66948 отдельный режим ожидания в метке для Scorching | В по ветвям, Н по работоспособности Track и minimum time. D1, D2. Условие 50% на 52723 нельзя трактовать как секунды |
| Duped Tokens, Smiley | К 52855–65,52923,55722–84 ожидание 0–8 секунд, список разрешённых, Bear отдельно | A 66922–23 и 59727–58 проверяют выбранные баффы, 59924,60226 отдельные задачи | В. Секунды и условия баффов независимы. Не терять таймер при миграции |
| Farm Near Position, Field Position | 70513–64 выбирает край или центр и range 40, если маршрут не применяется | Прямой пары в Farming нет. Sprinkler Position 67052 относится к установке | В по К. Проверять обе ориентации поля и приоритет паттерна |
| Priority Tokens, Allowed Duped Tokens, Ignore Honey | 71367–71444 карты иконок, Link и Smiley явно добавлены. 51519–55 учитывает loot, ignoreprio, цветные и обычные токены. 60288–60309 временно меняется sprout | 66962–67050 таблицы t289–291 и t19. 41676–92 раскладывает по категориям, 60564–60625 читает индексы | В. Оба исключают Neonberry и Bitterberry из общего переноса в sprout. В A ветвь autofarm предшествует elseif sprout, двойная принадлежность не гарантирует обе категории. В К досрочный выход может оставить временное правило |
| Convert Settings · Honey 1–100%, Balloon 5–55 минут, Wait 1–60 с, field only, full bag, Bubble Bloat, reset | 61195–61530 проверяет заполнение, благословения, позицию и время. Ветка 61327–61465 повторяет условия. 70145 результат меняет проход Farming | 57812–58179 две группы проверок, в том числе Bubble Bloat и Balloon Blessing | В по наличию, С по равенству порогов. Подписи «+ 6x» и «Require Max» не доказывают идентичность. Нужна таблица исходов ниже, на и выше границы |
| Convert · Precise, Coconut, Snowflake и пороги 1–100%, Instant | 52717 и 61215–61306. Выбор Honey Wreath, Micro Converter, Ticket Converters, Whirligig, сезонная очистка 71466–77 | 59239,59594,57897–99,67101–18. Совпадает перечень, очистка обращается к instantType при основном instants | В. Риск A при смене сезона. Настройка Snowflake хранится в beesmas |
| Convert · маски, Festive, Cool Breeze, Enzymes | 60092,60524,61297,61762–88,70152–54. Маска по умолчанию, для шара и венка, сезонные ветви | 57819–31,58232–90,67122–63. Чтение BuffTile | В по наличию. Проверять восстановление после отмены и сочетание с Combat. Сохранять сезонные настройки между профилями |
| Guiding Star Settings · включение и поля | 12038–39 добавляет только после включения. 70351–79 удаляет неподходящие записи, затем возможен выбор boosters | 67173–86 начальный обход, 57028–54 отдельный выбор | В. У A выгоден начальный снимок. Фильтр поля не должен удалять сам факт присутствия |
| Sprout Settings · поля, пять редкостей, plant, collect, day, night, количество и остаток | 71531–48 меняет amount и left. 62807–40 основной field1 имеет особые условия. 62935–58 сбор и повтор. 70105 отдельная проверка enabled | 50838–50905 наблюдение при enabled или plant, 51009–11,51133–80 и 67227–43 | В. У К несовпадение Epic+ и Epic, D3. У A наблюдение при plant не доказывает посадку. Проверить оба флага времени и границы 5/19 |
| Puffshrooms · уровень 1–30, время 1–60, редкость, поля, приоритет уровня и 100x | 61946–62035 GUI, остаток, ограничения поля, редкость, приоритет, расстояние и PuffBlessing | 51210–96,51335–51575,51676–51702 кэш, задания и споры | В. A 51286 при highlvlpriority в данной ветви сравнивает расстояние, при выключенном флаге учитывает уровень. Это риск реконструкции. Нужны пары с противоположными уровнем и дистанцией |
| Face Settings · обычные и золотые шары и пузыри, Blooms, Center, Fires, Refresh, Shift Lock, метод и направление | 12704,57797–57962 отдельный цикл, Tidal Surge для шаров, центр при отсутствии цели. 70509 направление при фарме | 43155–43394 отдельный цикл с чтением BuffTile, 67251–76 UI | В. Два метода Shift Lock и BodyGyro. Согласовать освобождение ориентации с остановкой движения. Не привязывать к визуальной прозрачности |
| Follow Player · игрок, разрешённые поля | 71702–04 выбор без callback, 70385–70402 последнее поле и задания | 67317–55 очищает три ссылки, 56870–99 задача, 58936 режим Place Sprinkler Only | В. D5. Сначала определить, удерживать ли последнее поле при временной потере игрока. При смене игрока старое поле недействительно |
| Badges · поля, три приоритета, получение | 70207–70324 вычисление и получение внутри прохода без Follow | 57503–57678 отдельные поток и задача, 67360–71 UI | В. Highest Level, Lowest Level и Lowest Pollen Needed. Проверять равенство кандидатов, отсутствие доступных полей и повторное получение |
| Natro Patterns | 71551–71636 пять встроенных вариантов, пять стартов, поля, импорт, удаление, экспорт и обновление профиля. 57698–57715 читает координаты, 70565 вызывает walkPattern | В A нет эквивалентного редактора Farming. Позиция разбрызгивателя 58947–48 присутствует | В. Сохранить редактор. При импорте 71570–98 проверяется начало массива, хвост копируется целиком. 71610–18 нет явного выбора замены при удалении текущего шаблона |
| Coco Combo | 71278–81 собственная папка. 51901–07,52704,70404–24 счётчик, окно времени и смена поля. 0 означает без лимита, максимум 20 | 66901–17 внутри Farm Settings, 41213–35,56812,58652–60. Диапазон 1–100, 100 означает без лимита | В. Переносить значение «без лимита» отдельно. Для 21–99 фиксировать потерю представимости, не обрезать молча |
| Boost Assist | Самостоятельная пара в К не найдена. pickBoostedField 70380 и режимы Combo и Showers не эквивалентны | Debug 71388–71463 при выключенном основном Farming выбирает из fallback две функции и пишет task1, task2 и флаги общего context | В по A. Изолировать логику выбора, не копировать владение общим контекстом. Отложить до проверки отмены |

## Связи за пределами вкладки

К 70581–70610 запускает в одном защищённом вызове проверку RBC при включении, закрытие окон, v127 (63595, Combat) и v134 (70042). Внутри v134 возможны длительные ветви до базового поля. Puff идёт до проверки аур, Sprouts внутри неё. Выбор поля включает ротацию, Badges, Planters, Quest, Beacon, Guiding и Boosters, либо Follow. Combo может вмешаться после обеих ветвей. Вызов setField меняет общий контекст, поэтому последовательность проверок нельзя без тестов заменить сортировкой по названиям. Progression 69644 пишет даже исходный field1. Применение профиля, пересборка custompatterns и остановка текущей задачи должны проверяться вместе.

A 154–197 присваивает приоритет по порядку регистрации. 46101–61 очищает context, учитывает задачи и условия пропуска, обрабатывает исключение отдельного шага. Это упрощает локализацию отказа относительно общего pcall К. Побочный эффект — зависимость от порядка регистрации и доступ к общим флагам из UI. Взять именованные решения и отдельные причины пропуска, сохранить KartaUI, действующие настройки и независимые режимы Карты.

## Ротация двух полей

Статическая трасса с началом в t=0, интервалом 60 с, полями X, Y, None, без Follow и других переопределений. В К 70158 задаёт X перед проверками. В A 57682–86 переменные времени живут вне функции задачи, 57722–24 использует X при пустом результате.

| t, с | Начало X / Y | К и A по условиям кода | Ожидаемая циклическая ротация |
|---:|---|---|---|
| 0 | 0 / нет | X | X |
| 60 | 0 / 60 | Y | Y |
| 120 | 0 / 60 | X | X |
| 180 | 0 / 60 | X | Y |
| 240 | 0 / 60 | X | X |

В К 70189 пропускает весь блок сброса 70197–99 при None. В A 57707–21 тот же эффект. По истечении двух интервалов оба таймера навсегда просрочены в рамках неизменного запуска. В Phase 2 проверить также пропуск среднего слота, повтор поля, смену интервала и перезапуск после смены профиля. Приёмочное правило для новой модели — переход к первому слоту после последнего заполненного.
