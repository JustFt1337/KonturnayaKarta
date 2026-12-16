# REST v1

База https://api.michaelswarm.site/v1. JSON UTF-8. GET без тела, параметры после ? в таблице, :id всегда path. Для POST и PUT Content-Type application/json, пустой объект обозначен {}. DELETE без тела. ID соответствуют [a-z]_[A-Za-z0-9_-]{1,32}. Время — целые секунды UTC. Неизвестные параметры запрещены. Ответ по умолчанию 200. Любой список L<T> = {"items":[T],"next":null} либо next строка. P означает limit 1..40 (20), cursor до 1024 байт, непрозрачный base64url с HMAC, последним ключом сортировки, ID, хешем фильтров и субъекта, сроком 15 минут. Неверный или устаревший курсор 400. Списки живые, клиент удаляет повторы по ID.

## Права и отказы

Общие права из [AUTH](AUTH.md) обязательны в дополнение к обозначениям таблицы. Вход, выход, CSRF и сессии принадлежат /kk/v1.

G — общедоступно, U — сессия KK Account по AUTH.md, O — U и владелец, M — U + сотрудник moderator либо admin, A — только admin. Для M/A дополнительно Access и staff_sub. Запись U/O/M/A требует X-CSRF и Origin. T — X-Turnstile-Token для соответствующего действия. R — If-Match с заключённым в кавычки десятичным rev, обязательно. I — Idempotency-Key UUIDv4. Ответ Ack содержит rev для следующего If-Match. Значение для первой правки брать из Card.rev. Все ответы no-store.

Число в последней колонке — запросов за 60 секунд по маршруту и IP, дополнительно по субъекту для U и выше. Это порог edge. Строгие суточные квоты в SECURITY. Общие ошибки для всех строк 400 format, 429 limited с Retry-After в секундах, 500 internal, 503 unavailable. Для тела также 413 too_large, 415 media, 422 invalid. Для U+ 401 session, 403 forbidden, T 403 challenge, R 428 missing_precondition и 412 stale, I 409 key_reused. Отсутствующий или недоступный ресурс 404. При 5xx изменения повторять только по правилу конкретной операции. Ошибка всегда вида

```json
{"error":{"code":"invalid","path":"profile.settings.autofarm.fieldinterval","message":"Допустимо целое от 1 до 60","requestId":"q_91"}}
```

## Типы

- User = {id,username,created}. User.id — публичный ID. Card и Version обязательно содержат min_build и max_build (целая ревизия совместимости KK и nullable верхняя граница включительно), сервер назначает их по проверенной схеме. Card приведена ниже. State = public|hidden|deleted. Ack = {id,rev}. Profile = {version:1,settings:object}. Content = {id,versionNo,schema,sha256,profile}. sha256 — 64 hex от JCS(Profile). Version = {versionNo,schema,sha256,created,title,description,category,tags}. Write содержит все поля примера. Опциональных полей в Write нет.
- Report = {id,configId,versionNo,reporterId,reason,detail,status,created,closed,reviewerId}, последние два nullable до решения, configId nullable после purge. Log = {id,actor,action,target,reason,prior,result,requestId,created}. Изменения модератора требуют reasonCode из spam|privacy|abuse|mistake|policy, сервер формирует requestId.
- F = P + category и tag (по одному slug из /taxonomy), sort=recent|top|trending (recent), q и author (нормализованные префиксы 2..64), фильтры через AND. При q порядок title_key,id ASC, при одном author искать сначала /users/search для выбора ID либо фильтровать по name_key в ленте. При q явный sort запрещён. Статические маршруты имеют приоритет над :id.

|Метод и маршрут|Доступ|Вход|Результат|Доп. ошибки|/мин|
|---|---|---|---|---|---:|
|GET /me/configs|U|?P,state (по умолчанию public)|L<Card>|400 state|30|
|GET /me/favorites|U|?P|L<Card> по добавлению DESC|—|30|
|GET /me/configs/:id|U|—|{favorite:bool,vote:-1 или 0 или 1}|404|60|
|GET /taxonomy|G|—|{categories:[{id,label}],tags:[{id,label}],schemas:["kk-1"]}|—|15|
|GET /users/search|G|?P,q обязательный префикс ника|L<User> имя ASC|400 q|20|
|GET /users/:id|G|—|User|404|60|
|GET /users/:id/configs|G|?F без author|L<Card>|404|30|
|GET /configs|G|?F|L<Card>|400 filter|60|
|GET /configs/search|G|?F требуется q или author|L<Card>|400 query_required|30|
|GET /configs/:id|G|—|Card|404|60|
|GET /configs/:id/preview|G|?versionNo текущий обязательный|Content|409 changed|30|
|POST /configs/:id/download|G|{versionNo} текущий|Content|409 changed|15|
|GET /configs/:id/versions|O|?P|L<Version> no DESC|403|20|
|GET /configs/:id/versions/:no|O|положительное no|Content|404|10|
|POST /configs/publish|U T I|Write|201 Ack|409 capacity/title_taken, 422 schema|3|
|PUT /configs/:id|O T R I|Write|Ack|409 state/title_taken/version_limit|5|
|DELETE /configs/:id|O R|—|Ack|409 state|5|
|POST /configs/:id/restore|O R|{}|Ack|409 state/title_taken, 410 expired|3|
|POST /configs/:id/rate|U|{value:-1 или 0 или 1}|{vote,up,down}|403 self_vote, 404|15|
|POST /configs/:id/favorite|U|{enabled:bool}|{favorite:bool}|404 при добавлении|20|
|POST /configs/:id/report|U T|{versionNo,reason,detail}|201 {id,status}|409 changed/duplicate|3|
|GET /admin/configs/:id/versions|M|?P|L<Version> no DESC|404|20|
|GET /admin/configs/:id/versions/:no|M|положительное no|Content|404|10|
|GET /admin/reports|M|?P,status=open по умолчанию|L<Report> старые первыми|400 status|30|
|GET /admin/configs|M|?P,state,id опциональны|L<Card> новые первыми|400 state|30|
|POST /admin/reports/:id/decision|M|{status:resolved или dismissed,reasonCode}|Report|409 closed|15|
|POST /admin/configs/:id/state|M R, для delete/restore A R|{action:hide или unhide или delete или restore,reasonCode}|Ack|409 transition/title_taken,410 expired|15|
|POST /admin/users/:id/ban|A|{banned:bool,reasonCode}|{id,banned}|403 staff,409 unchanged|5|
|GET /admin/logs|A|?P,target обязательный ID|L<Log> новые первыми|400 target|20|

OPTIONS для каждого пути G, Origin и Access-Control-Request-Method/Headers, 204 либо 403, 120/мин.  Вызовы admin и просмотра версий сотрудником через защищённую консоль по SECURITY. Жалоба reason=spam|privacy|abuse|other, detail 0..500, other требует текст. status=open|resolved|dismissed. Лимиты и представление Write в SECURITY. Указание enabled/value задаёт состояние, повтор не инвертирует. POST download учитывает выдачу, preview даёт те же данные без счётчика. Для гостя идентификатор приблизительный. Удаление из избранного всегда допустимо для собственной записи.

## Сквозной пример

POST /configs/publish (служебные заголовки не показаны)

```json
{"title":"Endgame Blue","description":"Интервал 10","category":"autofarm","tags":["blue","endgame"],"schema":"kk-1","profile":{"version":1,"settings":{"autofarm":{"fieldinterval":10}}}}
```

201

```json
{"id":"c_87","rev":1}
```

GET /configs/search?q=end&tag=blue после накопления голосов. Отдельная карточка возвращает объект из items.

```json
{"items":[{"id":"c_87","author":{"id":"u_12","username":"Player123","created":1797000000},"title":"Endgame Blue","description":"Интервал 10","category":"autofarm","tags":["blue","endgame"],"min_build":1,"max_build":1,"up":124,"down":8,"downloads":856,"created":1797100000,"updated":1797100000,"rev":1,"versionNo":1,"schema":"kk-1","state":"public"}],"next":null}
```

POST /configs/c_87/download

```json
{"versionNo":1}
```

```json
{"id":"c_87","versionNo":1,"schema":"kk-1","sha256":"1ee6b6b19ca915b40935045e2b7cd475de645dcdb3c574a18ca4076495141b37","profile":{"version":1,"settings":{"autofarm":{"fieldinterval":10}}}}
```

POST /configs/c_87/rate

```json
{"value":-1}
```

```json
{"vote":-1,"up":124,"down":9}
```

POST /configs/c_87/report

```json
{"versionNo":1,"reason":"spam","detail":"Повторная публикация"}
```

```json
{"id":"r_44","status":"open"}
```
