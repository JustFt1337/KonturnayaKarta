# KartaCore

Самостоятельное ядро на Luau для синтетических задач. Нужен Luau CLI с относительным require. Из корня репозитория запустите

```sh
luau KartaCore/tests/Registry.luau KartaCore/tests/Lifecycle.luau KartaCore/tests/Diagnostics.luau KartaCore/tests/Scheduler.luau KartaCore/tests/Integration.luau
luau KartaCore/demo/Main.luau
```

[Контракты и сверка аудита](ARCHITECTURE.md) · [Решения](CHANGELOG.md) · [Исходный аудит](CORE_AUDIT.md)

### Пример из каталога KartaCore

```luau
local Lifecycle = require("./src/Lifecycle")
local Scheduler = require("./src/Scheduler")
local queue
local app = Lifecycle.new(function(add)
    queue = Scheduler.new(16)
    assert(add("queue", queue.close))
    assert(queue.enqueue("example", 1, 10, function(now)
        if now < 2 then return "Pending" end
        return "Completed", "ready"
    end))
end)
assert(app.start())
queue.tick(1)
assert(queue.tick(2).outcome == "Completed")
assert(app.destroy())
```

### Проверка 14 декабря 2026

Локальный Luau CLI на Windows, версия бинарника не установлена. На коде 9b65a1c выполнены все пять файлов тестов и консольный стенд. Каждый файл тестов напечатал OK, процесс завершился с кодом 0. Сценарии используют явные отметки времени без сна и случайности.

| Набор | Проверенные свойства |
| --- | --- |
| Registry | 50 000 завершений с одним живым соседом, повтор ключа, старый callback, ошибки и вложенная очистка |
| Lifecycle | частичный старт, две ошибки сразу, 1 000 циклов, повторные операции |
| Diagnostics | 50 000 событий, последние три доступны в порядке записи, снимки изолированы |
| Scheduler | два повтора с одинаковым ожидаемым порядком, 50 000 заданий при ёмкости 4, дедлайн, отмена, неверный результат и исключение при закрытии |
| Integration | старые callbacks после перезапуска, остановка из шага, естественное завершение сигнала и таймаут |
| demo/Main | в первом прогоне по одному Timeout, Completed, Skipped, Failed и Cancelled, во втором пять Cancelled. После каждого прогона 0 активных задач и ресурсов |

Это проверки логических инвариантов. Размер кучи и производительность не измерялись. Клиент, release, Atlas, KartaUI и RBC не запускаются. Как в синтетической модели RBCResearch, время задаёт вызывающий код. Из проверок KartaUI заимствован подход с тестовыми callback и проверкой поздних событий. Для отдельных модулей достаточно require и assert без сборки, Node и Studio.
