# KartaUI 2.0 — Reimagined & Fluid Glass

Клиентский UI для Roblox Studio. Рабочая ветка 2.0 для проверки перед интеграцией. Модуль не запускает приложение, не хранит данные на диске и не обращается к игровым объектам.

![Farming и Inspector](docs/screenshots/v2/Farming.jpg)

## Запуск

1. Скопируйте содержимое `dist/KartaUI.luau` в ModuleScript `ReplicatedStorage.KartaUI`.
2. Вставьте `examples/Showcase.client.luau` в LocalScript под StarterPlayerScripts. Запустите Play. Альтернативный способ — подключить `default.project.json` через Rojo.
3. Откройте Home → Appearance для настройки темы и масштаба. В Farming нажмите название строки для просмотра и отдельно переключатель для изменения. В Toys доступны Hive, Stickers и Beequip. В RBC можно редактировать приоритеты, в Config сравнить два локальных набора. Поиск открывается также по Ctrl+K.

В Showcase 550 локальных записей по каталогу предыдущего исследования и 13 дополнительных параметров. Значения, изображения, имена демонстрационных предметов и профили условные. Доступ к оригинальным ресурсам не предполагается. Изменения живут до конца сеанса. Для старого API запустите отдельно `examples/Classic.client.luau`.

## Сборка

В каталоге KartaUI запустите `python build.py` с Python 3.9+. Генератор читает только src, разворачивает прямые require из init и записывает UTF-8 с LF. Вручную редактируйте модули, затем пересобирайте dist.

[API](docs/API.md) · [Архитектура](docs/ARCHITECTURE.md) · [Дизайн и движение](docs/DESIGN.md) · [Совместимость](docs/COMPATIBILITY.md) · [Интеграция](docs/INTEGRATION.md) · [Тесты и ограничения](docs/TESTS.md) · [Кадры Studio](docs/screenshots/v2)

### Dropdown artwork

Pass `ItemIcons = { [name] = { image = "group/key", background = Color3.fromHex("90ff8e"), tint = Color3.new(1,1,1) } }` in Bridge AddDropdown options. Register the asset in the host manifest with mask enabled for tint. ImageDropdown accepts the same fields on each row. Omit background for the regular thumbnail. Selection and filtering use the original item key. The 30 px tile stays fixed while the Fit image loads.

### Setting artwork

Pass `Image = "group/key"` to a Bridge control, with optional `Icon`, `Tint`, `Background` and `Slot`. `w:Setting` renders the manifest-backed 28 px thumbnail before the label, including in the command palette, and keeps the right-hand control geometry unchanged. `Icon` names one of the built-in vector shapes and remains visible if the manifest image is unavailable. Register the asset in the host manifest; `serverhop/*` is an example of using the game's StickerTypes artwork without bee faces.
