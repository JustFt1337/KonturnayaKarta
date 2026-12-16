# Konturnaya Karta · архитектура и задания

Редакция 6 · 16 декабря 2026 · только документация для ревью. [Решения владельца](ADR.md) → [порядок реализации](ROADMAP.md) → [матрица приёмки](ACCEPTANCE_TESTS.md). Текущий этап — [KKartaBot и закрытый синтетический S1](STANDALONE.md). Ни один этап не обозначает наличие production-функции.

|Область|Нормативные документы|
|---|---|
|Интеграция и границы|[Адаптер и сверка PR](ACCOUNT_ARCHITECTURE.md), [итоги ревью](Review.md)|
|Telegram Statistics и Dashboard|[Правила](Design.md), [S1](Statistics-S1.openapi.json), [проект rc.3](MichaelSwarm-Stats.openapi.json)|
|KK Account|[Вход](AUTHENTICATION.md), [устройства](DEVICE_SESSIONS.md), [лицензия](LICENSING.md), [OpenAPI](API.openapi.json)|
|Хранение|[Схема и восстановление](DATABASE.md), [перенос](MIGRATION.md)|
|Допуск|[Угрозы и источники](SECURITY.md), [расчёты](CAPACITY.md)|
|Следующие этапы|[Cloud Configs](../../CloudConfigs/README.md), [Studio](Studio.md), [макет](Classic.layout.json)|
|Исследование|[Матрица Atlas](Atlas.md), [каталог активов](Atlas-Assets.json), [реконструкция](Atlas-Research.png)|

Приоритет ADR → правила предметной области и согласованная схема HTTP. При противоречии остановить затронутую операцию и поправить оба документа до реализации. Ветки-предшественники и Atlas сохраняют происхождение решений. Реестр метрик в Design ограничивает использование исследовательского каталога.

![Демонстрационная реконструкция](Atlas-Research.png)

## Где проверять исходные утверждения

| Срез | Источник |
|---|---|
| KonturnayaKarta main | [4cbab85 · release](https://github.com/JustFt1337/KonturnayaKarta/blob/4cbab85bbc32e683b48d7b248c13a8886e4c997d/release), [старый Lua](https://github.com/JustFt1337/KonturnayaKarta/blob/4cbab85bbc32e683b48d7b248c13a8886e4c997d/DeobfAttempt/atlas%20super%20old%20build.lua), [R6](https://github.com/JustFt1337/KonturnayaKarta/blob/4cbab85bbc32e683b48d7b248c13a8886e4c997d/DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt) |
| MichaelSwarm main | [4c3668a · menu.py](https://github.com/JustFt1337/MichaelSwarm/blob/4c3668a1f69ef9b399bc299afaea38d7e9f89cde/menu.py#L91) |
| Telegram Integration (ранний срез) | [763a518 · документация](https://github.com/JustFt1337/MichaelSwarm/blob/763a518eef24f7fc5523b8348751de4bf140b681/docs/konturnaya-karta.md) |
| Disconnect Diagnostics (ранний срез) | [0b5b049 · границы интеграции](https://github.com/JustFt1337/KonturnayaKarta/blob/0b5b0496a1d2d1cc8ee3b21c1d711315922a71fc/docs/DISCONNECT_DIAGNOSTICS.md) |
| Прототип codex/telegram-stats | [Карта](https://github.com/JustFt1337/KonturnayaKarta/blob/c9d583bb9f60c2c35ccc569fe7f969869a3f6c6c/testrealm-v2#L66630) и [бот](https://github.com/JustFt1337/MichaelSwarm/blob/9503855524c01e598dc877f4831a3107870d2179/stats_delivery.py#L53) |
| Cloud Configs | [bb3fdc3 · проект каталога](https://github.com/JustFt1337/KonturnayaKarta/tree/bb3fdc3e5a5a07ae83d8cbc1fab72378c7c37d17/CloudConfigs) |
| Natro | [094f9c7 · StatMonitor.ahk](https://github.com/NatroTeam/NatroMacro/blob/094f9c7b97e27f05e23f04beebecb7396bff5fd9/submacros/StatMonitor.ahk) |

Метка «Atlas 1.0» дана по заданию. R6 — восстановленный текст. Статическое исследование не доказывает текущую доступность удалённых сервисов. Функции внешнего сервера, права на материалы, состояние production, фактическое одобрение способов входа и тарифные квоты требуют самостоятельной проверки. Параллельные ветки не следует считать уже объединёнными.
