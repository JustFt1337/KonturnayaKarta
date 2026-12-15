# Идентичность и границы доверия

## Решение до запуска

В release:6 есть проверка стороннего executor. Нельзя считать эту среду доверенным сервером игры. Roblox [запрещает cheating и exploiting](https://en.help.roblox.com/hc/en-us/articles/203312450-Cheating-and-Exploiting). До регистрации проверить допустимость назначения продукта, правил конкретной игры и обработки данных. Не обещать approval, не скрывать назначение. При несовместимости запуск интеграции остановить. Для разрешённого сценария дальнейший контракт такой.

|Вариант|Что доказано|Решение|
|---|---|---|
|Roblox OAuth 2.0 + OIDC в браузере|Контроль аккаунта при входе, не уникальность человека и не личность внутри запущенной игры|Основной вариант при допуске|
|Собственный разрешённый experience|Сервер видит Player.UserId подключённого игрока. Сайт показывает одноразовый код, игрок подтверждает его внутри experience, сервер по аутентифицированному каналу связывает код с ID, браузер подтверждает результат|Отдельная разработка, необходим контроль сервера, защита от пересылки кода, отдельное согласование. В v1 отсутствует|
|Независимый аккаунт сайта с passkey|Контроль ключа сайта, нет подтверждения Roblox|При смене требований нужен новый тип identity и явная отметка «не подтверждён». Не присваивать Roblox ID|
|Переданный ID, ник, скриншот, общий ключ клиента|Нет доказательства|Отклонить|

[Обзор Roblox](https://create.roblox.com/docs/cloud/auth/oauth2-overview), [регистрация](https://create.roblox.com/docs/cloud/auth/oauth2-registration), [поток](https://create.roblox.com/docs/cloud/auth/oauth2-develop), [discovery](https://apis.roblox.com/oauth/.well-known/openid-configuration). Регистратору нужна ID verification, авторизация доступна аккаунтам 13+, private mode ограничен 10 уникальными пользователями. До публичного доступа пройти review, оформить политику приватности, условия, поддержку и удаление данных. Проверить фактическую квоту после review. До допуска только синтетические данные на стенде.

## Первый вход и повторная авторизация

1. Сайт отправляет POST /v1/auth/start с Turnstile и credentials include. Worker проверяет Origin, создаёт независимые 32-байтные state, nonce, browser binding и PKCE verifier в base64url. В oauth_states помещает SHA-256 первых трёх и verifier под AES-GCM с уникальным IV и digest как AAD на 5 минут. Browser binding только в __Host-kk-flow Secure HttpOnly SameSite=Lax Path=/ на api. Один поток на браузер. Сайт переходит по возвращённому URL.
2. Зафиксировать issuer https://apis.roblox.com/oauth/ и endpoints из discovery. authorize с response_type=code, client_id, scope=openid profile, state, nonce, code_challenge=S256(verifier), code_challenge_method=S256 и единственным точно зарегистрированным https://api.michaelswarm.site/v1/auth/callback. Никаких пользовательских redirect_uri.
3. Callback проверяет binding, state и срок атомарным DELETE ... RETURNING, очищает cookie. При отказе завершает поток. Worker обменивает code через POST form-urlencoded на token endpoint с grant_type=authorization_code, client_id, redirect_uri и code_verifier по инструкции PKCE. Не добавлять client_secret в PKCE. До beta проверить возврат nonce и обязательные claims реальным тестом. Несовпадение или отсутствие закрывает вход.
4. OIDC библиотека проверяет ES256 по JWKS фиксированного провайдера, kid с однократным обновлением кеша, iss, aud клиента, azp при нескольких aud, exp, iat, nonce и непустой числовой sub. Допуск часов 60 с. Получить preferred_username через userinfo с access token, проверить тот же sub. Не принимать JWT от сайта. Не сохранять токены провайдера, включая refresh. Не запрашивать email, пароль или cookie Roblox.
5. UPSERT users по roblox_id=sub. При повторном входе обновить username, name_key и last_login, сохранить ID, дату создания и бан. Имя может устареть, постоянная ссылка использует users.id. При бане 403 без сессии. Иначе открыть новую семью и вернуть 303 на фиксированный /account. Ошибки callback перенаправляют на /login с одним разрешённым кодом, без данных провайдера. Referrer-Policy no-referrer, Cache-Control no-store.

## Сессия KK Cloud

Только браузер. Непрозрачный CSPRNG 256 бит в __Host-kk-session, Secure, HttpOnly, SameSite=Lax, Path=/, без Domain, Max-Age до expires. В sessions только SHA-256. Срок 30 минут, абсолютный 12 часов от OIDC. На GET /me вернуть csrf = HMAC отдельного ключа от digest и срока. Хранить в памяти сайта. Все изменения с cookie требуют точного Origin и X-CSRF, включая refresh и logout. Начало входа вместо CSRF требует Origin и Turnstile.

За 5 минут до истечения единственная вкладка под Web Lock вызывает refresh, повторно читая /me под блокировкой. Атомарно погасить текущий digest через retired и вставить новый в ту же family до min(now+1800,absolute_end). При повторном предъявлении retired для refresh отозвать семью, требовать вход. Потеря ответа тоже ведёт к повторному входу. Каждая проверка требует active, неистёкшие сроки и users.banned=0. Logout отзывает семью, logout-all и бан все семьи. Удалять cookie при выходе. После абсолютного срока снова OIDC. Восстановление только через Roblox с тем же sub, без переноса по нику. Компрометация провайдера требует блокировки и ручного рассмотрения после восстановления.

## Связь с KK

В v1 клиент читает публичное API без cookie. Приватные экраны и подтверждения открываются в системном браузере по фиксированной ссылке или вручную. Публикация через очищенный JSON в буфере с явным согласием. Нет секретов на диске, device grant Roblox, доступа к браузерным cookie или доверия к local player. Цена решения — дополнительное подтверждение и отсутствие приватных данных внутри процесса. Нативный вход отложен до появления доверенной среды. Автором считается подтвердивший публикацию пользователь сайта, оригинальность настроек этим не доказана.
