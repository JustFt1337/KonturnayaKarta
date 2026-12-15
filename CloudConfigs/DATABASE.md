# D1 • модель и миграции

Проект для SQLite/D1. Выполнять блоки по порядку один раз через Wrangler migrations только после разрешения на реализацию. Каждый блок станет отдельным файлом. Мигратор хранит журнал. Перед обновлением зафиксировать bookmark и выгрузку, прогнать на копии, после проверить foreign_key_check и integrity_check. Не отключать FK. Unix seconds UTC, day = floor(now/86400), идентификаторы TEXT генерирует Worker (префикс сущности + 128 случайных бит). Roblox sub хранить строкой. Ключи поиска вычисляет Worker через NFKC, Unicode casefold фиксированной версии и сжатие пробелов.

## 0001_identity.sql

```sql
CREATE TABLE users(
 id TEXT PRIMARY KEY NOT NULL, roblox_id TEXT NOT NULL UNIQUE,
 username TEXT NOT NULL, name_key TEXT NOT NULL,
 banned INTEGER NOT NULL DEFAULT 0 CHECK(banned IN(0,1)),
 created INTEGER NOT NULL, last_login INTEGER NOT NULL
) STRICT;
CREATE INDEX user_search ON users(name_key,id);
CREATE TABLE admins(
 user_id TEXT PRIMARY KEY NOT NULL REFERENCES users(id),
 role TEXT NOT NULL CHECK(role IN('moderator','admin')),
 staff_sub TEXT NOT NULL UNIQUE
) STRICT;
CREATE TABLE sessions(
 digest TEXT PRIMARY KEY NOT NULL, user_id TEXT NOT NULL REFERENCES users(id),
 family TEXT NOT NULL, issued INTEGER NOT NULL, expires INTEGER NOT NULL,
 absolute_end INTEGER NOT NULL, retired INTEGER, revoked INTEGER,
 CHECK(issued<expires AND expires<=absolute_end)
) STRICT;
CREATE INDEX session_owner ON sessions(user_id,revoked);
CREATE INDEX session_family ON sessions(family);
CREATE INDEX session_gc ON sessions(absolute_end);
CREATE TABLE oauth_states(
 digest TEXT PRIMARY KEY NOT NULL, browser_hash TEXT NOT NULL,
 verifier_box TEXT NOT NULL, nonce_hash TEXT NOT NULL, expires INTEGER NOT NULL
) STRICT;
CREATE INDEX oauth_gc ON oauth_states(expires);
CREATE TABLE quotas(
 subject TEXT NOT NULL, action TEXT NOT NULL, bucket INTEGER NOT NULL,
 n INTEGER NOT NULL CHECK(n>0), PRIMARY KEY(subject,action,bucket)
) STRICT;
CREATE TABLE receipts(
 user_id TEXT NOT NULL REFERENCES users(id), request_id TEXT NOT NULL,
 body_hash TEXT NOT NULL, resource TEXT NOT NULL, revision INTEGER NOT NULL,
 expires INTEGER NOT NULL, PRIMARY KEY(user_id,request_id)
) STRICT;
CREATE INDEX receipt_gc ON receipts(expires);
```

## 0002_catalog.sql

```sql
CREATE TABLE categories(id TEXT PRIMARY KEY NOT NULL,label TEXT NOT NULL UNIQUE) STRICT;
CREATE TABLE tags(id TEXT PRIMARY KEY NOT NULL,label TEXT NOT NULL UNIQUE) STRICT;
INSERT INTO categories VALUES ('general','General'),('autofarm','Autofarm'),('rbc','RBC');
INSERT INTO tags VALUES ('blue','Blue'),('red','Red'),('white','White'),('beginner','Beginner'),('endgame','Endgame');
CREATE TABLE configs(
 id TEXT PRIMARY KEY NOT NULL, author TEXT NOT NULL REFERENCES users(id),
 title TEXT NOT NULL CHECK(length(title) BETWEEN 3 AND 64), title_key TEXT NOT NULL,
 description TEXT NOT NULL CHECK(length(description)<=500),
 category TEXT NOT NULL REFERENCES categories(id),
 state TEXT NOT NULL CHECK(state IN('public','hidden','deleted')),
 before_delete TEXT CHECK(before_delete IN('public','hidden')),
 removed_by TEXT REFERENCES users(id), deleted INTEGER,
 rev INTEGER NOT NULL CHECK(rev>0), current_no INTEGER NOT NULL CHECK(current_no>0),
 created INTEGER NOT NULL, updated INTEGER NOT NULL,
 up INTEGER NOT NULL DEFAULT 0 CHECK(up>=0), down INTEGER NOT NULL DEFAULT 0 CHECK(down>=0),
 downloads INTEGER NOT NULL DEFAULT 0 CHECK(downloads>=0),
 score REAL NOT NULL DEFAULT 0, trend REAL NOT NULL DEFAULT 0,
 CHECK((state='deleted' AND deleted IS NOT NULL AND removed_by IS NOT NULL AND before_delete IS NOT NULL)
 OR (state!='deleted' AND deleted IS NULL AND removed_by IS NULL AND before_delete IS NULL)),
 FOREIGN KEY(id,current_no) REFERENCES config_versions(config_id,no) DEFERRABLE INITIALLY DEFERRED
) STRICT;
CREATE TABLE config_versions(
 config_id TEXT NOT NULL REFERENCES configs(id) ON DELETE CASCADE,
 no INTEGER NOT NULL CHECK(no>0), schema_id TEXT NOT NULL,
 payload TEXT NOT NULL CHECK(json_valid(payload) AND length(CAST(payload AS BLOB)) BETWEEN 2 AND 65536),
 sha256 TEXT NOT NULL CHECK(length(sha256)=64),
 metadata TEXT NOT NULL CHECK(json_valid(metadata)), created INTEGER NOT NULL,
 PRIMARY KEY(config_id,no)
) STRICT;
CREATE TRIGGER immutable_version BEFORE UPDATE ON config_versions
BEGIN SELECT RAISE(ABORT,'immutable version'); END;
CREATE TRIGGER fixed_owner BEFORE UPDATE OF author ON configs
BEGIN SELECT RAISE(ABORT,'immutable author'); END;
CREATE UNIQUE INDEX author_title ON configs(author,title_key) WHERE state!='deleted';
CREATE INDEX mine ON configs(author,state,created DESC,id DESC);
CREATE INDEX search_title ON configs(state,title_key,id);
CREATE INDEX recent ON configs(state,created DESC,id DESC);
CREATE INDEX category_feed ON configs(state,category,created DESC,id DESC);
CREATE INDEX top_feed ON configs(state,score DESC,id DESC);
CREATE INDEX hot_feed ON configs(state,trend DESC,id DESC);
CREATE INDEX purge ON configs(state,deleted);
CREATE INDEX versions_time ON config_versions(created,config_id);
CREATE TABLE config_tags(
 config_id TEXT NOT NULL REFERENCES configs(id) ON DELETE CASCADE,
 tag TEXT NOT NULL REFERENCES tags(id), PRIMARY KEY(config_id,tag)
) STRICT;
CREATE INDEX by_tag ON config_tags(tag,config_id);
```

## 0003_community.sql

```sql
CREATE TABLE ratings(
 config_id TEXT NOT NULL REFERENCES configs(id) ON DELETE CASCADE,
 user_id TEXT NOT NULL REFERENCES users(id), value INTEGER NOT NULL CHECK(value IN(-1,1)),
 updated INTEGER NOT NULL, PRIMARY KEY(config_id,user_id)
) STRICT;
CREATE INDEX votes_time ON ratings(updated,config_id);
CREATE INDEX votes_user ON ratings(user_id,config_id);
CREATE TRIGGER no_self BEFORE INSERT ON ratings
WHEN NEW.user_id=(SELECT author FROM configs WHERE id=NEW.config_id)
BEGIN SELECT RAISE(ABORT,'self vote'); END;
CREATE TRIGGER vote_add AFTER INSERT ON ratings BEGIN
 UPDATE configs SET up=up+(NEW.value=1),down=down+(NEW.value=-1) WHERE id=NEW.config_id;
END;
CREATE TRIGGER vote_change AFTER UPDATE OF value ON ratings BEGIN
 UPDATE configs SET up=up+(NEW.value=1)-(OLD.value=1),down=down+(NEW.value=-1)-(OLD.value=-1) WHERE id=NEW.config_id;
END;
CREATE TRIGGER vote_remove AFTER DELETE ON ratings BEGIN
 UPDATE configs SET up=up-(OLD.value=1),down=down-(OLD.value=-1) WHERE id=OLD.config_id;
END;
CREATE TABLE favorites(
 user_id TEXT NOT NULL REFERENCES users(id), config_id TEXT NOT NULL REFERENCES configs(id) ON DELETE CASCADE,
 created INTEGER NOT NULL, PRIMARY KEY(user_id,config_id)
) STRICT;
CREATE INDEX fav_feed ON favorites(user_id,created DESC,config_id DESC);
CREATE INDEX fav_config ON favorites(config_id);
CREATE TABLE downloads(
 config_id TEXT NOT NULL REFERENCES configs(id) ON DELETE CASCADE,
 day INTEGER NOT NULL, visitor_hash TEXT NOT NULL, version_no INTEGER NOT NULL,
 PRIMARY KEY(config_id,day,visitor_hash),
 FOREIGN KEY(config_id,version_no) REFERENCES config_versions(config_id,no) ON DELETE CASCADE
) STRICT;
CREATE INDEX download_gc ON downloads(day,config_id);
CREATE TRIGGER count_issue AFTER INSERT ON downloads BEGIN
 UPDATE configs SET downloads=downloads+1 WHERE id=NEW.config_id;
END;
CREATE TABLE reports(
 id TEXT PRIMARY KEY NOT NULL, config_id TEXT REFERENCES configs(id) ON DELETE SET NULL,
 version_no INTEGER NOT NULL, reporter TEXT NOT NULL REFERENCES users(id),
 reason TEXT NOT NULL CHECK(reason IN('spam','privacy','abuse','other')),
 detail TEXT NOT NULL CHECK(length(detail)<=500),
 status TEXT NOT NULL CHECK(status IN('open','resolved','dismissed')),
 created INTEGER NOT NULL, closed INTEGER, reviewer TEXT REFERENCES users(id),
 CHECK((status='open' AND closed IS NULL AND reviewer IS NULL) OR
 (status!='open' AND closed IS NOT NULL AND reviewer IS NOT NULL))
) STRICT;
CREATE UNIQUE INDEX open_once ON reports(config_id,reporter,version_no) WHERE status='open';
CREATE INDEX inbox ON reports(status,created,id);
CREATE TABLE moderation_logs(
 id TEXT PRIMARY KEY NOT NULL, actor TEXT NOT NULL REFERENCES users(id),
 action TEXT NOT NULL, target TEXT NOT NULL, reason TEXT NOT NULL,
 prior TEXT NOT NULL, result TEXT NOT NULL, request_id TEXT NOT NULL UNIQUE, created INTEGER NOT NULL
) STRICT;
CREATE INDEX history ON moderation_logs(target,created DESC,id DESC);
CREATE TRIGGER audit_lock BEFORE UPDATE ON moderation_logs
BEGIN SELECT RAISE(ABORT,'append only'); END;
CREATE TRIGGER audit_keep BEFORE DELETE ON moderation_logs
BEGIN SELECT RAISE(ABORT,'append only'); END;
CREATE TABLE guards(ok INTEGER NOT NULL CHECK(ok=1)) STRICT;
```

## Протокол записи

- Один D1 batch на изменение. Не делить его между HTTP вызовами. Для проверок использовать INSERT INTO guards SELECT CASE WHEN EXISTS(...) THEN 1 ELSE 0 END и в конце DELETE FROM guards. Ошибка CHECK отменяет весь batch. Проверять активную сессию, статус, роль, владельца, rev, видимость и квоты внутри. Ноль изменённых строк сам по себе не ошибка. Для обязательного UPDATE можно сразу проверить changes()=1 таким же guard. После конфликта перечитать для классификации, без автоматической перезаписи.
- Создание вставляет configs с rev=current_no=1, затем config_versions и связи тегов. Отложенный FK проверяется при commit. metadata фиксирует title, description, category, tags. PUT только для public, всегда новая полная версия, даже при смене описания. Обновить указатель и обе последовательности на 1, заменить теги, сохранить created. Отмена версии через новый PUT из проверенного снимка. Никаких прямых UPDATE версий. Уникальность названия в пределах автора включает скрытые.
- Для POST publish и PUT записать receipts в том же batch. Повтор того же ключа и SHA-256 метода, пути, If-Match и канонического тела возвращает прежние id/rev без повторной записи, иной хеш даёт 409. При гонке UNIQUE перечитать receipt. TTL 24 ч. Квоты через UPSERT n=n+1 и guard n<=limit. Проверка Turnstile после поиска повтора, перед batch.
- Голос через UPSERT только value,updated и только при изменении, 0 удаляет строку. Избранное INSERT ON CONFLICT DO NOTHING либо DELETE. Выдача проверяет текущую версию и публичность, вставляет уникальное событие с ON CONFLICT DO NOTHING, читает payload в этом же batch. Повтор отдаёт JSON. Чистка событий не уменьшает итог.
- Видимость всегда требует public и users.banned=0 для автора. Hidden исключается также из поиска, профиля, preview, избранного и скачивания. Автор удаляет только public. Модератор скрывает public, снимает hidden. Администратор удаляет также hidden. При удалении сохранить состояние, инициатора и время. Восстановление до 30 суток возвращает before_delete, при конфликте имени 409. Автор восстанавливает только своё удаление из public. Все переходы повышают rev, не current_no. После срока удалять родителя с каскадом только без открытого дела, сначала закрыть дела. target в аудите — строка без FK, сохраняется после очистки. Версии живут до purge, 50 на публикацию, далее 409 и рассмотрение архивации.
- Ежечасная очистка истёкших состояний, receipts, сессий после absolute_end, квот старше 2 суток, событий старше 8 суток. Порции по 100 с бюджетом времени. Закрытые жалобы очищать через 90 суток. Аудит без текста профиля, только ID, переход, код причины. Для удаления персональных данных отдельная контролируемая миграция согласно утверждённому сроку хранения.

## Проверки и откат

Проверить deferred FK в локальном D1 batch, rollback при сбое после смены указателя, EXPLAIN QUERY PLAN для каждого фильтра, каскад при наличии голосов и downloads. Для боевой среды откатывать Worker на совместимую версию, БД исправлять новой миграцией. На пустом стенде обратный порядок 0003 → 0001, сначала очистить configs, затем удалить дочерние таблицы и родителей. Восстановление всей БД откатывает и баны, и сессии, поэтому заморозить запись, отозвать сессии и сверить аудит до открытия.
