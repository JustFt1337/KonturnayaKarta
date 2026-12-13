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
