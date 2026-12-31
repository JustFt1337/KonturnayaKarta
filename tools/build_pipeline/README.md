# Сборка Karta · шаг 2

Запускайте команды из корня репозитория. Нужен Python 3.12+ без пакетов pip и комплект [Luau CLI](https://github.com/luau-lang/luau/releases/tag/0.750) в `PATH`. Для анализа обязателен **`luau-ast`**. Для проверки компиляции нужен `luau-compile` либо `luau` с `loadstring`. Можно передать пути через `--ast-cli` и `--compiler`. Пайплайн не исполняет входной скрипт.

## 0. Две стадии загрузчика

```sh
python tools/build_pipeline/build_stages.py
python tools/build_pipeline/pack_release.py --input stage1_loader.luau --stage 1 --out-dir build_out/stage1
python tools/build_pipeline/pack_release.py --input stage2_core.luau --stage 2 --func-key - --out-dir build_out/stage2
```

`build_stages.py` заново собирает `stage1_loader.luau` из `KartaUI/account/build.py` и `release`, а `stage2_core.luau` — из игрового ядра `release`. Ручного копирования KartaUI нет. Stage 1 получает `localFirst = false`, анти-тампер, крипто-модуль, протокол загрузчика и вызов `chunk(kk, serverData, funcKey, watermarkId)`. Stage 2 гидрирует `planterInfo`, `locations` и пять списков `Profiles` из переданного `serverData`; справочники-литералы в нём отсутствуют. Критический блок ядра объявляет `LPH_ATTRIBUTES(ENCRYPT("__KARTA_LPH_FUNC_KEY__", funcKey))`, а покадровые `Heartbeat`/`RenderStepped` обратные вызовы — `LPH_ATTRIBUTES(VM(NONE))` внутри тела функции. В обе стадии встроены официальные заглушки [Luraph Macro SDK](https://github.com/Luraph/macrosdk) под `if not LPH_OBFUSCATED`. Проверка синхронности: `python tools/build_pipeline/build_stages.py --check`.

`pack_release.py --stage 2` по-прежнему сам создаёт `server_data.json` со `schemaVersion = 1`. Если входной Stage 2 уже гидрирован (нет литералов), источником каталогов служит `--catalog-input PATH`, а без него — корневой `release`, из которого собрана стадия. Это позволяет получить готовый пакет одной командой.

## 1. Локальная проверка без сети

```sh
python tools/build_pipeline/pack_release.py --input release --stage 2 --version 2.0.0 --seed smoke --out-dir build_out/check
python -m unittest discover -s tools/build_pipeline/tests -v
```

Команда читает копию `release` в памяти. `--stage` выбирает режим упаковки. В текущем репозитории `release` остаётся единым скриптом. Рабочий домен аккаунта — `https://getkarta.store`. Каждый новый запуск требует пустой выходной папки. Для тестов исполнения установите также `luau`. Сетевые тесты используют локальный макет API.

`--seed` фиксирует только переименование. Для боевой сборки опустите его. Параметр `--header` добавляет шапку, `--no-drm` отключает метку `getkarta.store`. Правила задаёт [mangler_policy.json](mangler_policy.json), свою копию можно подключить через `--policy`. Список таблиц задаёт кандидатов. При неоднозначном или динамическом доступе имена сохраняются. Оставляйте общие `_G.loading` и `_G.atlas` без переименования для совместимости между запусками и внешним кодом.

Для Stage 2 исходные литералы `planterInfo` без изменяемых таймеров, `locations` с координатами `[x,y,z]` и пять списков `Profiles` копируются в `server_data.json`. Корневой объект всегда содержит числовое поле `"schemaVersion": 1`, даже если в исходнике нет справочников. Изменения значений подхватываются при следующей сборке. Новые списки регистрируйте в `PROFILE_LISTS` в [server_data.py](server_data.py) и тестах. Рабочие обращения в Luau остаются прежними. Лимит компактного JSON-объекта с версией схемы составляет 8 192 байта UTF-8. Динамические значения в извлекаемых справочниках и превышение лимита останавливают сборку.

Для `release` на `f7441cd` анализатор нашёл 51 ключ в шести локальных таблицах. В `reporting` их 13, в `input` 10, в `inventory` 9, в `LegacyImport` 8, в `questTasks` 7 и в `gameGui` 4. Например, переименование ссылки в `gameGui` сохраняет имена полей Roblox на самом объекте.

Динамическая индексация защищает `state`, `toyUse`, `cache`, `monsterSpawners`, `gameApi` и `handlers`. Таблицы `logger`, `threads` и `connections` передаются другому коду. У `Profiles` есть публичный контракт. Имена в этих таблицах сохраняются. Сводка находится в `mangler_stats` манифеста. В `private/private_sourcemap.json` раздел `tables` хранит соответствия, а `skipped` показывает причины пропуска.

Модуль [KartaConfig/ServerData.luau](../../KartaConfig/ServerData.luau) проверяет уже декодированные справочники версии 1. Он создаёт отдельные таблицы, восстанавливает координаты через `Vector3.new` и возвращает пустые `timers`. Для неизвестной версии или неполного набора каталогов возвращается `nil`. Тест `test_real_catalogs_fit_server_contract` проверяет модуль на данных из текущего `release` с локальной заменой конструктора векторов. Сам `release` пока использует свои встроенные справочники.

## 2. Проверка настроек Luraph без платного задания

Задайте `LURAPH_API_KEY` через менеджер секретов в окружении процесса. Для обеих команд нужен доступ к API. Они запрашивают метаданные узлов без отправки скрипта и без создания задания.

```sh
python tools/build_pipeline/pack_release.py --list-luraph-options
python tools/build_pipeline/pack_release.py --stage 2 --luraph-dry-run --luraph-node v15 --luraph-profile stage2 --luraph-option "VM Compression=true"
```

Быстрый dry-run проверяет только профиль. Добавьте `--input release --out-dir build_out/preflight`, чтобы сначала выполнить локальную обработку и компиляцию. Любая ошибка компиляции остановит сборку до обращения к API.

По умолчанию профиль `stage1` или `stage2` берётся из [luraph_profiles.json](luraph_profiles.json) по номеру стадии. Проверьте `node`, `version` и `options` в выводе. `--luraph-node` по умолчанию равен `v15`; значение `recommended` следует `recommendedId` API. Клиент проверяет имена, типы, варианты и зависимости настроек выбранного узла. Флаг `--luraph-option "KEY=VALUE"` можно повторять. Для флажков допустимы `true` и `false`. Убедитесь, что выбранному тарифу доступны Premium-опции.

**До оплаты** сверьте синтаксис макросов с [документацией Luraph v15](https://docs.luaprot.net/luaprot/macro-documentation/luraph-v15-macros-and-migration) для указанной версии узла. Проверка схемы [REST API](https://lura.ph/dashboard/documents/apidoc) не гарантирует совместимость макросов. Макросы v14 `LPH_ENCFUNC`/`LPH_NO_VIRTUALIZE`/`LPH_JIT`/`LPH_JIT_MAX` заменены атрибутами `ENCRYPT(...)` и `VM(NONE)`. Пайплайн заменяет строку `"__KARTA_LPH_FUNC_KEY__"` в первом аргументе `ENCRYPT` и генерирует ключ из 64 hex-символов. Для ключа из админки подайте его через защищённый stdin с `--func-key -`, чтобы значение не появилось в командной строке. Профили `stage1`/`stage2` для узла `v15` (Roblox) включают `Target Version=Roblox`, `VM Compression=true`, `Use Debug Library=false`, `Enable Compatibility Mode=false` и `Hardcode Globals=false`; `Intense VM Structure=true` оставлен для `stage1` и отключён для `stage2`, чтобы снизить нагрузку VM в горячих полевых циклах. `Static Environment` в v15 помечена deprecated и не задаётся; `Enable FFI Library` требует `Target Version=LuaJIT` и также не задаётся. Перед платным POST действует гейт: если в prepared есть `LPH_ATTRIBUTES`, а мажорная версия выбранного узла меньше 15, сборка падает без отправки задания.

## 3. Платная сборка и восстановление

```sh
python tools/build_pipeline/pack_release.py --input release --stage 2 --luraph-node v15 --version 2.0.0 --out-dir build_out/core-2.0.0 --obfuscate-luraph --use-tokens
```

Команда отправляет подготовленный скрипт в Luraph и создаёт одно платное задание. `--use-tokens` включён по умолчанию. Если тариф Luraph Now предусматривает один токен за задание, будет списан один токен. Проверьте стоимость в кабинете перед запуском. Флаг `--no-use-tokens` меняет способ оплаты, задание остаётся платным.

При сбое после получения `luraph_job_id` сохраните всю папку и продолжите без нового POST.

```sh
python tools/build_pipeline/pack_release.py --resume --out-dir build_out/core-2.0.0
```

Готовый результат берётся из `private/download.luau`, если он уже скачан. Если в манифесте осталось `state=submitting` без ID, проверьте историю заданий в Luraph до повторной отправки. Повторный запуск в новой папке может списать токен ещё раз.

**Ручной резервный путь.** Подготовьте сборку по шагу 1 без `--seed`. Передайте только `private/prepared.luau` через личный кабинет [lura.ph](https://lura.ph/), выберите Luau и проверенные настройки. Сохраните результат отдельно. Убедитесь, что он непустой, укладывается в 8 МиБ и не содержит открытый ключ или плейсхолдер. При ручной обработке локальный манифест описывает файл до Luraph. Размер и SHA-256 результата рассчитывайте заново.

## 4. Administration → Releases

Выберите канал и стадию. Укажите версию из `build_manifest.json`, описание и разрешённые Place IDs. После автоматической платной сборки проверьте `state=ready`, `obfuscated=true`, `bytes` и `final_sha256`.

| Поле | Stage 1 | Stage 2 |
| --- | --- | --- |
| Build file | `final.luau` загрузчика | `final.luau` ядра |
| ENCRYPT key (поле LPH_ENCFUNC key в админке) | Не заполнять | Значение из `private/func_key.secret.txt` этой сборки |
| server_data.json | Не загружать | `server_data.json` этой сборки |

После ручной обфускации выбирайте скачанный результат в поле Build file. При локальной проверке без Luraph `obfuscated=false`. Если подставлен ключ, локальная проверка оставляет только приватную подготовленную копию скрипта.

**Приватные файлы.** Храните `build_out/` на закрытом диске. Не публикуйте папку целиком, манифест, `private_sourcemap.json`, `*.secret.txt`, исходник `prepared.luau` или кеш `download.luau`. В подготовленной копии возможен открытый ключ. Не передавайте API-ключ в Administration. Проверьте `git status --short` перед коммитом. Правила `.gitignore` не защищают от принудительного добавления и загрузки файлов в публичные артефакты.

## 5. Сквозная проверка загрузчика

Из корня репозитория с установленными `luau-web`, Node, OpenSSL и зависимостями KKartaBot (ветка `feat/loader-releases-stage1`, коммит `dba575e`):

```sh
luau tests/LoaderCrypto.luau tests/AntiTamper.luau tests/LoaderProtocol.luau tests/LoaderFlow.luau
KK_BOT_PATH=../KKartaBot python tests/loader_e2e.py
```

E2E сам собирает обе стадии, загружает их через `/kk/v1/admin/releases/upload/*` в локальный KKartaBot с `KK_LOADER_ENABLED=1` и проходит реальный цикл Stage 1: `GET /release` → SHA-256 → challenge → proof → payload → ChaCha20 → запуск Stage 2. Проверяются ретрай с новым challenge, `409 update_required`, Level 1-блокировки, Level 2-алерты, фоновый report и поиск по `watermarkId`. Тестовый сервер слушает loopback с временной БД и самоподписанным сертификатом.
