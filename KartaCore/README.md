# KartaCore

V0.4 — кооперативный планировщик на Luau. Встроен в локальные службы `release`. Из корня репозитория запустите Python 3.9+ и Luau CLI с относительным require. Без аргумента раннер ищет luau в PATH.

```sh
python3 KartaCore/check.py
python3 KartaCore/check.py ./build/luau
python3 tests/services.py ./build/luau
python3 tests/services.py ./build/luau --soak
luau KartaCore/bench/Frame.luau
luau KartaCore/bench/Timers.luau
```

Первые две команды взаимозаменяемы. Раннер находит все tests/**/*.luau, запускает каждый файл и demo/Main.luau в отдельных процессах с таймаутом 90 секунд и прекращает работу при первом сбое. Профиль запускается отдельно. [GitHub Actions](../.github/workflows/kartacore.yml) собирает Luau 0.750 из коммита `d87dca357ec377579c12e68651356f7d08fbedfb` на Ubuntu 24.04 и вызывает тот же check.py. Для точного повтора сборки используйте команды CMake из workflow на этом коммите Luau.

[Ревью v0.2 и результаты](REVIEW_V0.2.md) · [Контракты](ARCHITECTURE.md) · [Решения](CHANGELOG.md) · [Исходный аудит](CORE_AUDIT.md)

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

### Стабилизация V0.4

`tests/services.py` сверяет встроенные модули с исходниками и испытывает адаптер на подменных сигналах без запуска приложения. `--soak` выполняет 1 000 циклов, затем 280 000 кадров с замером времени и памяти. Полный обработчик включает работу вне бюджета `frame`, в том числе выбор страницы и восстановление секций. Таблицы измерений входят в размер кучи.

### Историческая проверка v0.2

Девять наборов и демо. Добавлены Boundaries, Model, Reentry и Retention. Регистрируйте queue.close напрямую, чтобы Lifecycle мог дождаться завершения шага при вложенном stop. В Stopping повторный запуск отклоняется.

### Исторический прогон foundation, 14 декабря 2026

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
