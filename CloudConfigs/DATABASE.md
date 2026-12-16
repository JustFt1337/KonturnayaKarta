# Миграция 4 общей SQLite

Соглашения типов и удаления из [DATABASE](../docs/kk-review/DATABASE.md). uid всегда FK users.uid. Не выполнять старый SQL D1. Время и счётчики INTEGER, ключи TEXT. Для изменяемых объектов rev≥1.

|Таблица|Ключи и поля|
|---|---|
|author_cards|uid PK, public_id U, name_key, created, banned. Псевдоним берётся из users.alias. Это публичное представление, без методов входа|
|configs|id PK, uid, title_key, state public/hidden/deleted, current_no, rev, created, updated, deleted_at?, up, down, downloads, score REAL, trend REAL. Частичный U(uid,title_key) для неудалённых|
|versions|PK(config_id,no), FK configs CASCADE, schema, min_build, max_build?, title, description, category, tags_json, body_jcs, sha256, created. Составной FK configs(id,current_no) → versions(config_id,no) deferred|
|config_tags|PK(tag,config_id), FK configs CASCADE|
|votes, favorites|Отдельно PK(config_id,uid), FK configs CASCADE, updated. В votes дополнительно value CHECK IN (-1,1)|
|downloads|PK(config_id,utc_day,visitor_H), FK configs CASCADE|
|complaints|id PK, config_id? SET NULL, version_no, reporter_uid, reason, detail_E, state, created, closed?, reviewer_uid?, U(config_id,version_no,reporter_uid)|
|cloud_quota, receipts|PK(uid,day,action) с count и PK(uid,request_id) с hash, result, expires_at соответственно|
|staff|uid PK, staff_sub_H U, role из разрешённого списка, назначение через проверяемый аудит. Ссылка на общую таблицу сотрудников версии 2, повторно не создавать|

Индексы author_cards(name_key,public_id), configs(state,title_key,id), configs(uid,state,created,id), (state,score,id), (state,trend,id), (state,created,id), complaints(state,created), votes(updated), downloads(utc_day). Проверить план по EXPLAIN. Внешние ключи аккаунта каскадные, reviewer_uid SET NULL. Решения модератора в общем audit.

BEGIN IMMEDIATE → повтор прав → квитанция 24 ч с digest команды → проверка квоты, rev и состояния → неизменяемая версия и переключение указателя с тегами → квитанция → commit. Тот же ключ с другим содержимым 409. Максимум 50 версий. При смене голоса вычесть старый и прибавить новый в той же транзакции, 0 удаляет, автору отказ. Восстановление deleted до 30 суток только с повторной проверкой названия, схемы и квоты. Hidden возвращает только модератор. Удаление аккаунта отменяет льготный срок. Очистка downloads после расчёта за семь полных дней, квот через двое суток. При ошибке откатить команду целиком.
