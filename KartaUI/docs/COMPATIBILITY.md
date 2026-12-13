# Матрица 2.0

| Контракт | Реализация | Ограничение |
|---|---|---|
| Публичные методы v1 | CreateWindow, Classic и Smoke | Подпись переключателя теперь фокусирует. Значение меняет отдельная область |
| AddTab / AddFolder | Compatibility, вызов через точку | Колонки преобразуются в секции и группы. Произвольные ID иконок игнорируются |
| Switch и Slider | Get, Set, SetTitle, SetVisible, Sync, Destroy | Set(v,true) только меняет представление. Для Sync сначала обновите профиль. Decimal трактуется как шаг 0,1 |
| AddDropdown | Add, Remove, Toggle, keyed и Multiple | Внутри массив. Для Multiple обработчик получает множество отмеченных ключей. Не гарантирована семантика каждой старой команды |
| AddTextBox / Button / Label | Поле с handle, кнопка без результата, TextLabel | Конструктор не вызывает callback. Прикладные проверки, Skip и ширина требуют адаптации |
| Профиль | Export возвращает глубокую копию, неизвестные поля сохраняются | Нет формата файлов, сохранения и миграции. Не подавайте боевой профиль по ссылке |
| Специальные окна | EditorHost, GridSelector, DataTable, ProgressCard | Нет автоматического метода для каждой старой AddModal. Правила и кодеки задаёт приложение |
| Сущности | Локальные каталоги и изображения, выбор по ID | Нет доступа к игровому каталогу. Hive и редактор рангов проверяются отдельно |

## Историческая таблица для v1.0

# Переход с release

Изучена версия `eb1323e`. Старые функции вызываются через точку. Новый API использует двоеточие и именованные параметры. Это таблица миграции, автоматической подмены нет.

| Вызов в release | Замена | Что перенести вручную |
| --- | --- | --- |
| ui.AddTab(tabName, image, twoColumn, v71) | window:AddTab({Name=tabName, Icon=icon, Layout=layout}) | Возвращает вкладку. Замените ID изображения ключом Icons, twoColumn переведите в Double или Single. Начальную страницу выберите через Select() |
| tabApi.AddFolder(folderName, useRightColumn) | tab:AddSection({Name=folderName, Column=useRightColumn and 2 or 1}) | Для многих папок в одной колонке используйте AddGroup внутри общей секции. Toggle и SetVisible разделите на SetCollapsed и SetVisible. Refresh для обычных строк не нужен |
| folderApi.AddSwitch(text, callback, configSource, configKey, options) | section:AddToggle({Name=text, Default=configSource[configKey], Callback=callback, Tooltip=options.Tooltip}) | Set, SetTitle, SetVisible переходят в Set, SetText, SetVisible. Проверки доступности из options остаются в приложении |
| folderApi.AddSlider(sliderTitle, callback, minValue, maxValue, configSource, configKey, options) | section:AddSlider({Name=sliderTitle, Callback=callback, Min=minValue, Max=maxValue, Default=value, Increment=step}) | Set и SetVisible сохраняются, SetTitle переходит в SetText. Decimal переводите в шаг требуемой точности |
| folderApi.AddDropdown(dropdownTitle, items, itemsAreKeyed, callback, configSource, configKey, options) | section:AddDropdown({Name=dropdownTitle, Items=names, Default=value, Callback=callback}) | Для Multiple используйте AddMultiDropdown. Словарь преобразуйте в упорядоченный массив имён и храните обратную карту. Add и Remove замените пересборкой Items через SetItems, Toggle через Open и window:closePopup() |
| folderApi.AddButton(text, callback, width) | section:AddButton({Name=text, Callback=callback}) | Старый метод не возвращал handle. Новый возвращает узел. Ширину определяет контейнер |
| folderApi.AddLabel(n) | section:AddLabel({Name=n}) | Вместо TextLabel возвращается узел. Присваивание .Text замените SetText |
| folderApi.AddTextBox(placeholderText, callback, text, skipInitialCallback, options) | section:AddTextBox({Name=label, Placeholder=placeholderText, Default=text, Callback=callback}) | Для Number используйте AddNumberInput. Старый callback мог вызываться при создании. Вызовите его отдельно, если он необходим |

Значения configSource и options в таблице предполагаются доступными. В реальном адаптере проверяйте их на nil. Параметры поля, ограничения вариантов, команды очистки и прикладные действия не являются частью KartaUI.

Старое dropdownApi.SetValue меняло только надпись кнопки. Новый Set меняет состояние, Set(value, true) пропускает callback. Для отдельной подписи используйте AddLabel. Старое IsVisible возвращало локальный флаг. В новой интеграции храните его в модели приложения или читайте node.visible. Старый мультивыбор и пары new/previous нормализуйте на границе. Не передавайте таблицу настроек по ссылке для изменения внутри контрола.
