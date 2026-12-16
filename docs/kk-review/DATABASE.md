# SQLite на Bothost · физическая модель v1

Один новый локальный файл kk_account.sqlite на постоянном томе для связанных транзакций. [EncryptedDB.verify](https://github.com/JustFt1337/MichaelSwarm/blob/58567f32b424cae2088e0c976a8e3bb837f6f21f/storage.py) допускает ровно records и storage_key. Нельзя просто добавить FK-таблицы в KKStore. Оставить существующие файлы для прежних функций, исключить доступ к ним из KK Backend. Только после согласования миграции предусмотреть автономный экспорт. Использовать подходы Crypto для закрытых полей, canary и BEGIN IMMEDIATE. Версионировать новую схему отдельно. Никаких обещаний общей транзакции между файлами.

Схема ниже предназначена для A. [S1](STANDALONE.md) использует отдельный одноразовый файл стенда с таблицами pilot, latest, jobs и seen. Он не мигрирует в аккаунты.

## Словарь для будущих миграций

Все ID TEXT случайные 128+ бит, uid = kk_user_id, pid = profile_id. Время и версии INTEGER (Unix UTC секунды и монотонный счётчик ≥1). H — BLOB digest либо библиотечный keyed index для перебираемых значений, E — шифрованный BLOB с версией ключа. Остальное TEXT, числовые лимиты и флаги INTEGER. По умолчанию NOT NULL, ? допускает NULL. PK и U означают PRIMARY KEY и UNIQUE. Каждая ссылка uid → users, пары (uid,pid) → profiles, ссылки с did и rid включают ту же пару. FK с ON DELETE CASCADE для зависимых данных, исключения ниже.

|Версия / таблица|Колонки и ограничения|
|---|---|
|1 schema_versions|v INTEGER PK, checksum, applied_at|
|1 users|uid PK, state CHECK bootstrap/active/deleting, epoch, created_at, alias?, alias_key? U|
|1 identities|iid PK, uid, kind CHECK email/telegram, lookup_H, value_E, verified_at, rev, U(kind,lookup_H), U(uid,kind), U(uid,iid)|
|1 credentials|uid PK, argon_phc, changed_at. Только после проверки почты|
|1 web_sessions|sid PK, uid, iid, epoch, token_H U, csrf_H, label_E, created_at, seen_at, expires_at, elevated_at?, revoked_at?, FK(uid,iid)|
|1 challenges|id PK, purpose, secret_H U, code_H? U, uid?, sid?, state, attempts, context_E, expires_at, consumed_at?. Контекст фиксирует цель, версии, предложенный адрес или scopes. До регистрации uid=NULL. Для непустых uid и sid требовать существующего владельца и совпадение сессии|
|2 licenses|uid PK, state CHECK enabled/revoked, activated_at, ends_at CHECK > activated_at, profile_limit CHECK ≥0, plan?, rev, security_generation INTEGER ≥1|
|2 grants|uid FK licenses, feature из реестра, PK(uid,feature)|
|2 profiles|pid PK, uid, label_E, roblox_H?, roblox_E?, proof CHECK claimed/verified, evidence_E?, verified_at?, assignment CHECK assigned/free/suspended_limit, assigned_at?, rev, U(uid,pid), U(uid,roblox_H). Для verified обязательны свидетельство, ID и дата|
|2 devices|did PK, uid,pid, token_H U, label_E, epoch, security_generation, profile_rev, created_at, seen_at?, expires_at, revoked_at?, U(uid,pid,did)|
|2 scopes|did FK devices, scope, PK(did,scope)|
|2 audit|event PK, request_id U, actor_ref, subject_ref, action, reason_code, before_E?, after_E?, digest_H, at. Псевдонимы без FK, без контактов, тел и секретов|
|2 staff|uid PK, staff_sub_H U, role CHECK moderator/admin/license_operator. Назначение с двумя согласующими и аудитом|
|2 license_restrictions|uid PK FK licenses, allowed_pid, reason_code. Ограничения FK и отзыва в MIGRATION|
|2 imports|source_H PK, uid? SET NULL, snapshot_H, state, decided_at?, audit_ref?. Нельзя повторно импортировать удалённое право|
|3 integration|uid,pid, rev, upload_consent CHECK 0/1, last_contact_at?, PK(uid,pid). Смена согласия и получателя повышает интеграционную rev и rev настроек атомарно|
|3 recipients|rid PK, uid,pid, iid, rev, enabled CHECK 0/1, U(uid,pid), U(uid,pid,rid), FK(uid,iid) только telegram по проверке сервиса|
|3 stats_preferences|uid,pid, rev, settings_E, PK(uid,pid)|
|3 stats_latest|uid,pid,source_ref? (псевдоним без FK на устройство), rid?, recipient_rev?, report_id, window_start, window_end, partial CHECK 0/1, observed_at, accepted_at, summary_E, coverage_E, status, file_id_E?, PK(uid,pid). Ровно одна строка максимум|
|3 stats_dedup|uid,pid, kind, event_id, digest_H, expires_at, PK(uid,pid,kind,event_id)|
|3 stats_jobs|job PK, uid,pid,did,rid, recipient_rev, settings_rev, kind, event_id, state, attempts, due_at, lease_until?, expires_at, payload_E, U(uid,pid,kind,event_id). Версии доступа через неизменяемое устройство|
|3 operations|uid, request_id, digest_H, result_id?, expires_at, PK(uid,request_id). Для повторов команд профиля, без выдаваемых секретов|

Для асинхронных команд без устройства в stats_jobs выделить kind=test с did NULL и инициирующей сессией sid FK web_sessions CASCADE (sid nullable для остальных команд), без доступа к данным. Для повтора did NULL, проверять текущего инициатора и согласие получателя. Для заданий из бота вместо sid допускается проверенный iid получателя с закреплённой ревизией. Для теста из кабинета проверять активность sid, право stats и получателя. Тест в личном чате до регистрации выполняется отдельно на синтетике.

Индексы profiles(uid,assignment,assigned_at,pid), devices(uid,pid,revoked_at), web_sessions(uid,revoked_at), identities(uid,iid), licenses(ends_at), audit(subject_ref,at), stats_jobs(state,due_at), stats_jobs(uid,pid,did), по expires_at для всех TTL-таблиц. Для свободных профилей assigned_at NULL. Внешние ключи проверять на каждом соединении. Получателя при отзыве отключить, увеличить rev и удалить связанные jobs, обнулить rid, recipient_rev и file_id в latest до перепривязки. Для latest нет каскада от устройства или получателя. Владельцем остаётся профиль. Аккаунт, активные методы, назначения и отзыв меняются через одну точку записи. Статус expired вычисляемый. Миграция 4 — [каталог](../../CloudConfigs/DATABASE.md), 5 — личные темы из Studio.

## Эксплуатация и стирание

1. До запуска подтвердить постоянный путь, права 0700/0600, локальную блокировку, сохранность после redeploy и единственный экземпляр записи. При сетевом томе не включать [WAL](https://sqlite.org/wal.html). При неподтверждённой сохранности остановить выпуск. Проверить поддерживаемую исправленную SQLite. WAL, synchronous FULL, foreign_keys ON, busy_timeout 2000 мс, secure_delete ON, temp_store MEMORY. Короткие чтения, отдельное соединение на задачу вне event loop, один writer. Контроль размера WAL, passive checkpoint, при росте найти долгие чтения, truncate только в обслуживании.
2. Отдельные ключи окружения для KK, бэкапа и индексов вне git, БД и логов. Стандартная AEAD через проверенную библиотеку, привязка к таблице, ID и версии, отдельный canary. При потере ключа остановить запись. Ротация с новым key_id, пакетной перепаковкой, проверкой чтения, пересчётом уникальных индексов в окне обслуживания и сохранением старого ключа до истечения копий. Хеш пароля не шифрует файл.
3. Ежедневно и перед миграцией получать согласованную копию через [SQLite Backup API](https://sqlite.org/backup.html) в изолированном временном хранилище. Из неё строить новый экспорт **только** постоянных таблиц по allowlist. Исключить все stats_* кроме preferences, сессии, challenges, операции, токены и очереди. Не архивировать исходный образ, WAL или страницы после DELETE. Удалять временный образ сразу, очищать после сбоя. Хранить 7 зашифрованных суточных экспортов вне тома при подтверждённом доступном месте. Обособленный журнал удалений и отзывов с псевдонимами и монотонной версией до подтверждённого истечения всех затронутых копий. Без его актуальной копии восстановление только закрытое.
4. Ежемесячная репетиция на изолированной копии. Проверить подпись/аутентичность, canary, schema_versions, integrity_check, foreign_key_check. Применить журнал запретов, сверить изменения прав после копии, отключить несверенные привязки и лицензии. Сбросить сессии и попытки, потребовать восстановление пароля при возможном откате учётных данных. Проверить количества и отсутствие отправок, затем переключить. Цели RPO 24 ч для настроек, RTO 4 ч, последний снимок при аварии может пропасть. Не восстанавливать отправки из бэкапа.
5. Удаление немедленно блокирует вход и очередь. Удалить личные поля, связи, профили, публикации, реакции, приватные фоны, проекции и кеши за 24 ч, проверить каскады. Не затрагивать отдельный аккаунт бота. Аудит без персональных значений хранить 90 дней, затем чистить. Минимальный маркер импорта до закрытия старого пути. Копии выбывают за 7 суток. Удаление из SQLite логическое, возможны остатки на носителе и у хостера. Проверить политику снимков тома до пилота. Чат и скачанные пользователем копии отдельно.
