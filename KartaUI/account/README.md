# KARTA · A.1 review build

[Client PR #42](https://github.com/JustFt1337/KonturnayaKarta/pull/42) · [KK Account PR #4](https://github.com/JustFt1337/KKartaBot/pull/4). No changes to the main release. Integration PR #4 includes the A.1 account changes.

## Studio acceptance

The two credential-shaped controls are browser shortcuts. They accept no text and never receive the account password. Sign in and Continue in browser use the same website approval flow. Use device code requests manual entry. Studio uses a mock transport and manual link selection. Approve demo simulates website approval only in this offline harness.

Drag the free upper edge with a mouse or touch. To check expiry, set the LocalScript number attribute CodeLifetime to 5 before requesting a code. Remove it to restore the normal demo duration. Scenario set to offline shows the connection error. The live countdown depends on expires_in returned by the service.

## Проверка без сборщика

Скачайте архив KartaAccount-A1 из задачи interface в GitHub Actions для нужного коммита. На первом этапе используйте пустое локальное место Roblox Studio.

1. Вставьте KartaPreview.rbxmx в StarterPlayer → StarterPlayerScripts. Второй вариант — вставьте содержимое KartaPreview.client.luau в один LocalScript в этом же разделе. Используйте только один из двух вариантов.
2. Запустите Play. Проверьте появление KARTA и окно входа. Выберите вход или код устройства. Нажмите «Approve demo». На главной странице доступен повтор запуска. В настройках можно включить уменьшение движения с повторным запуском. После приветствия открывается окно KartaUI Amethyst с разделами Home, KK Account и Settings.
3. Проверьте отмену, портретный и альбомный режимы, мышь и клавиатуру. Интерфейс клиента доступен на английском языке. В Studio кнопки Open website и Copy link позволяют выделить адрес вручную.
4. Это автономное воспроизведение с фиктивным ответом устройства. Оно не отправляет HTTP-запросы и не создаёт профиль. Во вкладке KK Account ссылки позволяют выделить публичные адреса. Данные KonturnayaKarta вымышлены. Для проверки ошибок задайте строковый атрибут Scenario у LocalScript перед Play. Поддерживаются offline, expired и revoked. Удалите атрибут для обычного входа. В нём нет игрового кода, реального входа, имитации защищённого хранилища или сохранённых ключей.

## Проверка на согласованном стенде

В workflow KartaCore укажите origin и bot при ручном запуске, когда эта версия workflow доступна в основной ветке. Для сборок PR используйте переменные репозитория KK_PUBLIC_ORIGIN и KK_BOT_USERNAME. Должны быть заданы обе. Значения публичные, они войдут в сборку. Не передавайте BOT_TOKEN, KK_EDGE_SECRET, OTP, пароль или внутренний адрес Bothost. Если параметры отсутствуют, файл KartaAccount-unconfigured.luau не отправляет запросов через стандартный адаптер. Для полноценной проверки используйте KartaAccount.luau из настроенной сборки.

Альтернативная однократная сборка из корня репозитория с Python 3.12:

```sh
python3 KartaUI/account/build.py KartaAccount.luau --origin "$KK_PUBLIC_ORIGIN" --bot "$KK_BOT_USERNAME"
python3 KartaUI/account/build.py KartaPreview.rbxmx --preview
npm install --ignore-scripts --no-save --no-package-lock luau-web@1.5.1
node KartaUI/account/check.mjs
```

Используйте разрешённую среду с проверкой HTTPS и запретом редиректов. Запускайте одну и ту же сборку для повторных проверок. Ввод пароля возможен только на согласованном сайте. Sign in создаёт попытку и передаёт в браузер /pair#USER_CODE. В ссылке только код сравнения. Проверьте адрес и совпадение кода, войдите, выберите профиль либо создайте новый и подтвердите. Повторный ввод пароля не требуется в течение пяти минут для этой попытки, если вход выполнен по этой ссылке. Для действующей сессии кабинета требуется подтверждение пароля. Device Code оставляет код на экране и открывает /pair без автоматического заполнения. В обоих случаях клиент сам завершает обмен. Telegram ведёт в бот стенда.

### Адаптер хоста

Первый аргумент сборки — необязательная таблица. Стандартный адаптер использует те же http_request и setclipboard, что release. В коде release нет подтверждённого системного хранилища секретов. Обычные файлы и профиль конфигурации для токена не применяются.

- request(options) проверяет сертификат, запрещает перенаправления, не пишет тела, ссылки и заголовки в логи. Возвращает StatusCode и Body. Ограничение ожидания экрана — 12 секунд на вызов.
- open(url) и copy(url) возвращают false при ошибке. Если их нет, доступно выделяемое поле.
- vault.read(origin), vault.save(value, origin), vault.clear(origin) — только быстрые атомарные операции защищённого хранилища хоста с отдельной записью для каждого origin. Включайте только для проверенного адаптера. Запись содержит привязку к origin и ограниченный токен. Ранее выданные записи без префикса читаются только на исходном домене. Хост с доступом к памяти может извлечь токен.
- reducedMotion = true для отключения анимаций входа.

### Приёмка владельцем

Проверить нативные шрифты, отсутствие обрезки и наложений, видимость приветствия, переход к полному Framework и вкладку KK Account. Проверить реальные возможности открытия браузера, буфер обмена, TLS и vault. После перезапуска с vault не должно быть окна входа или расхода нового места. Продлить лицензию, проверить доступ, отозвать устройство в кабинете и повторить запуск. Проверить обрыв сети при входе и выходе. После выхода без связи подтвердить отзыв через кабинет. Без vault новый запуск требует нового подтверждения. Не использовать production для проверки.

CI компилирует обе сборки и исполняет Device и экран входа с имитацией событий KartaUI, сети и vault. Нативный рендер, взаимодействие с хостом и реальная доставка остаются отдельной проверкой.
