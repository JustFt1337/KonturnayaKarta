# API KartaUI

Вызовы используют двоеточие. Конструкторы принимают таблицу. Пример со всеми компонентами находится в [Showcase](../examples/Showcase.client.luau).

## Окно

`UI:CreateWindow({Title="KARTA", Theme="Aurora", Size=Vector2.new(720,510), Scale=1, UseBlur=true})` возвращает окно. Необязательный Parent по умолчанию равен LocalPlayer.PlayerGui. Size задаёт желаемую область, пропорции сохраняются. Несколько окон имеют независимые состояния.

- `window:AddTab({Name, Icon, Layout, Build})` создаёт вкладку. Icon по умолчанию совпадает с Name. Доступны Home, Sprout, Combat, Quests, Planters, Toys, Stats, RBC, Dashboard, Config, Debug, Search, Close и Min. Неизвестный ключ отображается как Dashboard.
- `tab:AddSubTab({Name, Layout, Build})` создаёт подраздел. Первый выбирается автоматически. `Build(page)` вызывается один раз при первом выборе. В поиск попадают уже созданные узлы. Для немедленного поиска создавайте разделы без Build.
- `page:Select()` активирует страницу. `window:Minimize(true)` сворачивает окно, false восстанавливает. `window:Destroy()` освобождает ввод, анимации и GUI.
- `window:Find(query)` возвращает массив записей с полями Node и Path. Сопоставление по подстроке имени без учёта регистра латиницы ASCII и русских букв. `window:Reveal(node)` раскрывает путь. Enter выбирает первый результат. Визуальный список догружается порциями по 40 строк.
- `window:SetTheme(name)` обновляет существующее окно. `tab:AddAppearance()` создаёт страницу Home и возвращает таблицу контролов Scale, Transparency, Blur, Animations и Performance. Сброс возвращает Aurora.
- `UI:RegisterTheme(name, palette)` принимает значения Color3 или шестнадцатеричные строки. Обязательные ключи Background, BackgroundEnd, Glass, Surface, Panel, Accent, Secondary, Text и Muted. Inactive вычисляется, если пропущен. Регистрируйте темы до создания карточек. Стандартная Home показывает шесть встроенных тем. Для собственных используйте AddThemePicker.

## Раскладка

Страница содержит либо подразделы, либо панели. Single даёт одну колонку, Double две равные, Split основную и узкую. Задайте Layout на той странице, где расположены панели. Для правой колонки укажите Column = 2. Inspector требует Split. Используйте по одной полноразмерной панели на колонку. Для нескольких панелей задайте им непересекающиеся Y и Height либо складывайте карточки в один прокручиваемый контейнер.

| Вызов | Результат |
| --- | --- |
| page:AddSection({Name, Column, Y, Height}) | Панель со списком и прокруткой |
| page:AddScrollContainer({Name, Column}) | Такая же панель для коллекции карточек |
| container:AddCard({Name, Height}) | Вложенная карточка без Height подстраивается под дочерние элементы |
| container:AddGroup({Name, Collapsed}) | Группа с методом SetCollapsed(bool) |
| page:AddInspector({Title, Caption, For, Selected}) | Контекстная панель с обычными контролами. For связывает её с контролом, Selected выбирает начальную панель. inspector:Select() переключает её программно |

## Контролы

Каждый метод вызывается на секции, карточке, группе или инспекторе. Общие параметры Name и Tooltip. Состояние меняют `node:SetText(text)`, `node:SetVisible(bool)`, `node:SetDisabled(bool)`, `node:SetTooltip(text)` и `node:Destroy()`. SetText переименовывает узел. Поля ввода меняют значение через Set.

Для контролов со значением `Get()` читает состояние, `Set(value)` вызывает Callback(new, previous) один раз после нормализации, `Set(value, true)` подавляет уведомление. Создание и повтор равного значения уведомлений не вызывают. Массивы копируются. Сравнение учитывает порядок. При перетаскивании уведомление приходит для каждого нового шага.

| Метод | Параметры и поведение |
| --- | --- |
| AddLabel, AddParagraph | Name содержит текст. Height задаёт высоту. Для абзацев предусмотрен перенос |
| AddSeparator() | Горизонтальная линия |
| AddButton | Callback() при нажатии |
| AddToggle | Default типа boolean. Нажатие также выбирает связанный инспектор |
| AddSlider, AddRangeSlider | Min = 0, Max = 100, Increment = 1, Suffix, Large. Default число или пара {low, high}. Шаг отсчитывается от Min |
| AddProgressBar | Те же числовые параметры, обновление через Set |
| AddDropdown, AddMultiDropdown | Items массив уникальных строк. Default строка или массив строк. Open() раскрывает список. SetItems(array) меняет варианты, текущее значение задавайте отдельно |
| AddTextBox, AddNumberInput | Default, Placeholder. Ввод подтверждается при потере фокуса. Для числа действуют Min, Max и Increment |
| AddKeybind | Default типа Enum.KeyCode. Callback получает переназначение, OnTrigger(key) выполняется по горячей клавише вне полей ввода. Escape отменяет захват |
| AddColorPicker | Default типа Color3. Три дорожки HSV |
| AddThemePicker | Names массив имён, Columns по умолчанию 3. Callback(name) при выборе карточки |

## Временные элементы

`window:Notify({Title, Text, Duration})` показывает одно уведомление на 3 секунды по умолчанию. Следующее заменяет предыдущее. `window:Modal({Title, Text, AcceptText, Callback})` и `window:ConfirmDialog({...})` открывают диалог. Подтверждение передаёт true, кнопка Cancel передаёт false. Подпись отмены задаёт CancelText. Крестик закрывает без вызова. `window:closePopup()` закрывает текущий диалог или список.
