# KartaUI 1.0 · Liquid Glass

Клиентская библиотека Luau для Roblox Studio. Все компоненты работают локально. Нет HTTP, телеметрии, сохранения данных и зависимости от игрового скрипта.

![Farming в Roblox Studio](docs/screenshots/Farming.jpg)

## Запуск за минуту

1. Создайте ModuleScript `ReplicatedStorage.KartaUI` и вставьте [сборку](dist/KartaUI.luau).
2. Создайте LocalScript в `StarterPlayer.StarterPlayerScripts` и вставьте [Showcase](examples/Showcase.client.luau).
3. Нажмите Play. Откроется Farming → Farm в Amethyst. Для выбора оформления перейдите в Home. Крестик уничтожает окно.

Для работы с исходниками используйте [Rojo-проект](default.project.json) в тестовом месте или создайте ModuleScript из `src/init.luau` и поместите в него соседние модули с именами без расширений. Выберите один способ установки.

```luau
local UI = require(game.ReplicatedStorage.KartaUI)
local window = UI:CreateWindow({Title = "KARTA"})
local tab = window:AddTab({Name = "Farming", Icon = "Sprout", Layout = "Split"})
local section = tab:AddSection({Name = "Farm preferences"})
local toggle = section:AddToggle({Name = "Farm Precise", Default = true})
local inspector = tab:AddInspector({Title = "Farm Precise", For = toggle})
local timer = inspector:AddSlider({
    Name = "Minimum Time Left", Max = 60, Default = 30,
    Increment = 1, Suffix = "secs", Callback = print,
})
timer:Set(45)
```

## Разработка

Из каталога KartaUI запустите `python build.py` с Python 3.9+. Скрипт читает локальные модули, встраивает их в порядке require и записывает UTF-8 с LF. Внешние пакеты не нужны. Изменяйте src, затем пересобирайте dist.

Для проверки поместите [Smoke](tests/Smoke.client.luau) отдельным LocalScript в StarterPlayerScripts и запустите Play. В Output должна появиться строка `KartaUI smoke passed`. Числа рядом показывают количество модификаторов при разрешённом и принудительно отключённом размытии.

[API](docs/API.md) · [Дизайн](docs/DESIGN.md) · [Интеграция](docs/INTEGRATION.md) · [Сопоставление с release](docs/COMPATIBILITY.md) · [Проверки](docs/TESTS.md) · [История](CHANGELOG.md)

![Оформление](docs/screenshots/Appearance.jpg)
