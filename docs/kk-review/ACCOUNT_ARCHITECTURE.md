# Границы системы и переходный интерфейс

Сайт и Mini App используют один фронтенд и одно HTTPS API на одном origin. Cloudflare пропускает только согласованные методы и пути, исключает кеш, аналитику тел и логирование авторизации на приватных маршрутах. Проверить защиту origin от прямого доступа. Бот KKartaBot вызывает тот же Account Service внутри процесса через проверенный контекст обновления. Публичный HTTP не принимает Telegram ID как полномочие.

|Владелец записи|Вход и результат|
|---|---|
|Account Service|Методы входа, состояния аккаунта, привязки, веб-сессии, согласия. Возвращает внутреннего субъекта|
|Entitlements в том же сервисе|Лицензия, профили, устройства. authorize(subject, profile, action, now) выдаёт решение и версии прав в текущей транзакции|
|Statistics|Настройки, привязанный получатель, снимок и задания. Доставка получает адрес исключительно из проверенной привязки|
|Dashboard|Чтение через сервисы с проверкой каждой карточки. Нет дополнительной базы состояний|
|Cloud, Studio|Публикации и личные темы с FK на владельца. Отдельные валидаторы. Публичный alias не раскрывает внутренний ключ|
|MichaelSwarm вне KK|Самостоятельные OAuth, пропуск, заказы и действующие старые интеграции остаются в независимом проекте|

## Проверенный срез и задание интегратору

На срезе PR [#15](https://github.com/JustFt1337/MichaelSwarm/pull/15) и [#40](https://github.com/JustFt1337/KonturnayaKarta/pull/40) открыты. Базы и прототипы закреплены в [README](README.md). До реализации пересверить SHA.

- [KKService](https://github.com/JustFt1337/MichaelSwarm/blob/58567f32b424cae2088e0c976a8e3bb837f6f21f/kk_service.py) вызывает linked_matches и license_info в key_access. deliver_due берёт готовый адрес и отправляет JSON. Для Statistics требуется отдельный исполнитель с повторной проверкой. [KKStore](https://github.com/JustFt1337/MichaelSwarm/blob/58567f32b424cae2088e0c976a8e3bb837f6f21f/kk_store.py) использует records, при issue_key перебирает активные ключи владельца, grant_license считает срок от now. Не наследовать эту семантику продления.
- [kk_web](https://github.com/JustFt1337/MichaelSwarm/blob/58567f32b424cae2088e0c976a8e3bb837f6f21f/kk_web.py) оставляет GET /kk/me, POST /kk/reports и /kk/unlink с прежними ответами. Переиспользовать aiohttp, ограниченное чтение и принципы навигации в собственном меню. Отдельные лимиты, задачи, счётчики и флаги. Не копировать выдачу tokens из stats_delivery.py.
- [Клиент](https://github.com/JustFt1337/KonturnayaKarta/blob/99b8da92d30731e16312bda9d20f4d7c452df716/release#L74217) использует Stability, ключ вне CFG и отдельный outbox с captureGeneration (14494–14543). Добавить секцию Statistics в том же Integrations, свои поколения, согласие, дедупликацию и отмену. Не включать Diagnostics при тесте.
- [GraphStart](https://github.com/JustFt1337/KonturnayaKarta/blob/99b8da92d30731e16312bda9d20f4d7c452df716/release#L54573) зависит от webhookgraph, перезаписывает минутную ячейку, при отсутствии плитки возможен ноль. [Основной release](https://github.com/JustFt1337/KonturnayaKarta/blob/4cbab85bbc32e683b48d7b248c13a8886e4c997d/release#L51002) уже формирует ряды. В разрешённом источнике выделить одну подписку с независимым временем жизни и неизменяемой базой. Нельзя включать сторонний webhook ради отчёта.

## Пилот до аккаунта

[KK Backend](STANDALONE.md) выдаёт временный контекст через конфигурацию закрытого стенда. Независимые случайные subject и profile, фиксированный личный получатель, хеш отдельного секрета устройства, срок и отзыв. Запрещена выдача по Telegram ID, Roblox ID или ключу старого проекта. При A заменить допуск на Account Service и Entitlements. Старые тестовые связи и разрешения удалить, согласие получить заново.

## Совместимость с прототипом

[Прототип бота](https://github.com/JustFt1337/MichaelSwarm/blob/9503855524c01e598dc877f4831a3107870d2179/stats_delivery.py#L53) регистрирует /stats/report, использует отдельный token store и last_sent. Переиспользовать UX теста, исключить этот маршрут и память процесса как источник дедупликации. [Существующий транспорт диагностики](https://github.com/JustFt1337/KonturnayaKarta/blob/99b8da92d30731e16312bda9d20f4d7c452df716/docs/DISCONNECT_DIAGNOSTICS.md) не должен принимать Statistics. При переходе на device session сохранить для Diagnostics форму ответа и отключение только своей сессии через /kk/unlink. Старые клиенты без поддержки pairing после переноса требуют обновления. Проверить сообщение об этом до отключения legacy.
