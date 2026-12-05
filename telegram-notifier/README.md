# Telegram-уведомления

Скрипт для отправки уведомлений от своих приложений в Telegram. Использует стандартную библиотеку Python.

## Запуск в PowerShell

1. Создай бота через [@BotFather](https://t.me/BotFather) командой `/newbot`. Открой чат с новым ботом и нажми **Start**.
2. Открой PowerShell в папке с `notify.py`. Введи токен по запросу и посмотри идентификатор чата.

   ```powershell
   $env:TELEGRAM_BOT_TOKEN = [System.Net.NetworkCredential]::new('', (Read-Host 'Токен Telegram-бота' -AsSecureString)).Password
   python notify.py chats
   ```

3. Подставь показанный идентификатор и отправь тестовое сообщение.

   ```powershell
   $env:TELEGRAM_CHAT_ID = '123456789'
   python notify.py send "Проверка уведомлений"
   ```

Команда `chats` рассчитана на нового бота. Если у бота уже настроен входящий вебхук, возьми идентификатор чата из поля `message.chat.id` в событии, которое получает твой обработчик.

Из своего Python-приложения в той же папке можно вызвать `from notify import send_notification`, а затем `send_notification("Задача завершена")`. Токен берётся из переменной окружения текущего процесса. Храни его вне репозитория.

[Документация Telegram Bot API](https://core.telegram.org/bots/api#sendmessage)
