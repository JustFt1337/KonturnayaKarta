# API 2.0

```lua
local UI = require(game.ReplicatedStorage.KartaUI)
local r = UI.SettingsRegistry.new()
r:Register({id="demo.visible",name="Visible",default=true,kind="T",tab=1,section=1,path="Home / Main"})
r:Register({id="demo.delay",name="Delay",default=20,kind="S",min=0,max=60,step=1,
    depends={["demo.visible"]=true},tab=1,section=1,path="Home / Main"})
local w = UI:CreateApp({Registry=r, Theme="Aurora", Pages={
    {name="Home",sections={{name="Main",build=function(app,v)
        app:RuleGroup(v,{"demo.visible","demo.delay"})
    end}}}
}})
```

## Реестр

`Register` требует уникальных непустых id и default отличного от nil. Метаданные name, description, tags, category, path, tab и section задают поиск и маршрут. hidden убирает из поиска. type по умолчанию берётся из typeof. allowed — массив одиночных значений. validate(value, proposedValues) возвращает true либо false, message. depends — словарь равенств. kind выбирает внешний вид T, S, D, M, X для переключателя, числа, одиночного и множественного списка, текста. Для D и M задайте items, для S — min, max и step.

- Get(id), Snapshot() → values, revision. Diff(values) выдаёт изменения известных ключей. Pin(id, bool), Visit(id), Find(query), Enabled(id), Reset(id).
- Set(id, value, origin), Batch(patch, origin, expectedRevision) → ok, error. Без origin выполняется синхронизация. Только "user" вызывает callback(value, old, id). Subscribe(id или "*", fn) возвращает функцию отключения. Аргументы fn — value, old, origin, id.
- UI.EditorSession.Open(registry), затем Get, Set, Validate, Apply, Cancel, Destroy. Конфликт общей revision запрещает Apply даже при изменении другого ключа. Откройте новый снимок после сравнения.

## Окно

CreateApp принимает Pages, Registry, Assets, CacheSize, Theme, Size, Scale, Density, UseBlur, Cleanup и Parent. build(app, view) получает host, width, height, rows и может назначить resume. Нумерация с 1. Show(tab, section?, reset?), SetTheme(name), SetDensity(mode), SetViewport(vector или nil), Minimize(bool), CommandPalette(), Jump(def), Close() для оверлея и Destroy() для окна. Параметры appearance.ReducedMotion и appearance.Performance независимы, после изменения вызовите refresh().

## Представления

Координаты x, y, ширина a и высота h в логических пикселях. В примерах ниже p — родительский GuiObject.

- RuleGroup(view, ids, focus), Setting(p,id,x,y,a,focus), Watch(p,id,fn), SplitView(view,ratio) → left,right,width. На узком экране right равен nil.
- Toggle(p,x,y,get,set), Slider(p,x,y,a,min,max,step,get,set) возвращают функцию обновления. Action(p,text,x,y,a,fn,primary,h) возвращает подпись.
- Choose(items,fn,title,search), SearchableDropdown, ImageDropdown и ProfilePicker используют одну форму. Пункт — строка или запись с name и image. Для обязательного поиска передайте true. fn получает запись и исходный индекс. EditableList(p,x,y,a,h,id) редактирует массив строк.
- EntityCard(p,row,x,y,a,fn), Thumbnail(p,key,x,y,size,alt,tint), StatCard(p,title,value,x,y,a), ProgressCard(p,row,x,y,a,activate) → update(value,status). Прогресс 0…1, nil означает отсутствие данных, подпись status задаёт адаптер. Пустой и устаревший слот обозначайте явной строкой.
- StatusIndicator(p,name,x,y,a,token), InlineAlert(p,name,x,y,a), EmptyState(p,name,x,y,a), LoadingState(p,x,y,a), Tooltip(obj,text), Notify(text), Modal({Title,Message,Callback}), EditorHost(title,build) с build(panel,draft,width).

## Коллекции

UI.EntitySource.new(rows) принимает массив записей с уникальным строковым id и name. Replace(rows), Update(id,patch), Subscribe(fn), Destroy(). UI.CollectionModel.new(source,multi) хранит query, sort, desc, filter, selection и focus. Focus(id) не меняет выбор, Select(id) переключает отметку. Rows() возвращает отсортированный список. Две модели могут делить источник.

- GridSelector(p,x,y,a,h,model,columns,rows,fn). Ключи "x,y", строка 1 снизу. Признаки empty, level, gifted, mutation, image. fn(item,redraw) явно решает, когда записать выбор.
- ImageGrid и DataTable принимают p,x,y,a,h,model,options. options.focus(row,refresh), filter(row,selected), filterName. У таблицы columns — массив с key, title, x и w в долях ширины, align, image, format(row), edit(row,text). Первая колонка с image использует row.image. Возвращаются scroller, refresh. После прямого изменения модели вызовите refresh.
- UI.AssetProvider.new(manifest). Значение ключа — {id,version,offset,size,bounds,mask} либо локальный {image=editableImage,offset,size}. Изображения только из доверенного манифеста. Bind(label,key,placeholder,tint,priority) возвращает release. Внешний владелец освобождает провайдер и созданные EditableImage.

## Совместимый API 1.0

# API KartaUI

Вызовы используют двоеточие. Конструкторы принимают таблицу. Пример со всеми компонентами находится в [Showcase](../examples/Classic.client.luau).

## Окно

`UI:CreateWindow({Title="KARTA", Theme="Aurora", Size=Vector2.new(720,510), Scale=1, UseBlur=true})` возвращает окно. Необязательный Parent по умолчанию равен LocalPlayer.PlayerGui. Size задаёт желаемую область, пропорции сохраняются. Несколько окон имеют независимые состояния.

- `window:AddTab({Name, Icon, Layout, Build})` создаёт вкладку. Icon по умолчанию совпадает с Name. Доступны Home, Sprout, Combat, Quests, Planters, Toys, Stats, RBC, Dashboard, Config, Debug, Search, Close и Min. Неизвестный ключ отображается как Dashboard.
- `tab:AddSubTab({Name, Layout, Build})` создаёт подраздел. Первый выбирается автоматически. `Build(page)` вызывается один раз при первом выборе. В поиск попадают уже созданные узлы. Для немедленного поиска создавайте разделы без Build.
- `page:Select()` активирует страницу. `window:Minimize(true)` сворачивает окно, false восстанавливает. `window:Destroy()` освобождает ввод, анимации и GUI.
- `window:Find(query)` возвращает массив записей с полями Node и Path. Сопоставление по подстроке имени без учёта регистра латиницы ASCII и русских букв. `window:Reveal(node)` раскрывает путь. Enter выбирает первый результат. Визуальный список догружается порциями по 40 строк.
- `window:SetTheme(name)` обновляет существующее окно. `tab:AddAppearance()` создаёт страницу Home и возвращает таблицу контролов Scale, Transparency, Blur, Animations и Performance. Сброс возвращает Aurora.
- `UI:RegisterTheme(name, palette)` принимает значения Color3 или шестнадцатеричные строки. Обязательные ключи Background, BackgroundEnd, Glass, Surface, Panel, Accent, Secondary, Text и Muted. Inactive вычисляется, если пропущен. Регистрируйте темы до создания карточек. В Appearance доступны все зарегистрированные темы, включая семь встроенных. У Festive статичный декор при ReducedMotion или выключенных Animations. Performance скрывает его полностью.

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
| AddThemePicker | Names массив имён. Без Columns сетка подбирает от 1 до 3 колонок по доступной ширине. Callback(name) при выборе карточки |

## Временные элементы

`window:Notify({Title, Text, Duration})` показывает одно уведомление на 3 секунды по умолчанию. Следующее заменяет предыдущее. `window:Modal({Title, Text, AcceptText, Callback})` и `window:ConfirmDialog({...})` открывают диалог. Подтверждение передаёт true, кнопка Cancel передаёт false. Подпись отмены задаёт CancelText. Крестик закрывает без вызова. `window:closePopup()` закрывает текущий диалог или список.

## HUD и Configure Positions в CreateApp

В Карте откройте **Home → Boost Helper → Configure Positions**. Редактор показывает примеры даже у скрытых панелей. Игровой HUD остаётся видимым. Редактор не меняет состояние фарма и не использует предметы. Хотбар в предпросмотре закреплён внизу, без привязки к игровым слотам.

- Перетащите панель мышью или пальцем. Угол выбранной панели меняет масштаб. Стрелки сдвигают на пиксель, Shift со стрелками на восемь.
- **Next** переключает выделение при перекрытии панелей. Выбор уведомления повторяет анимацию. **Move** переносит панель управления вверх или вниз.
- **Size** меняет масштаб от 55 до 180%, **Fill** меняет непрозрачность фона. **Lock** блокирует перемещение и изменение размера и фона. **Snap** включает сетку с шагом 8 пикселей и выравнивание по направляющим.
- **↺** сбрасывает выбранную панель, **Reset all** сбрасывает все. **Cancel** и Esc отменяют изменения. **Save** записывает раскладку в настройки интерфейса через очередь KartaConfig, ключ `boostHudV1`.

### Подключение своей панели

```luau
local alert = w:CreateOverlay({
    Id = "example.notice", Title = "Notice", Width = 220, Height = 64,
    Alert = true, Layout = {x=0.5, y=0.25, opacity=0.85, scale=1},
    Preview = function(parent)
        w:label(parent, "Sample", 14, 8, 166, 48, "SectionTitle")
    end,
})
local message = w:label(alert.live, "", 14, 8, 190, 48, "SectionTitle")
w:LoadOverlayLayout(settings, saveLayout)
-- В обработчике события
message.Text = "Ready"
alert:ShowFor(3)
```

Регистрируйте панели до загрузки раскладки. Идентификаторы уникальны в пределах окна. Значения x и y задают долю свободного места после вычитания размеров панели. Fixed исключает панель из редактирования. По умолчанию панели скрыты. Для постоянной панели используйте SetVisible(true), для временной ShowFor(seconds). Повторный вызов заменяет таймер. Предпросмотр и живые данные имеют разные контейнеры.

В хосте Карты вызов api.BoostPanels() создаёт панели один раз и загружает их позиции. Метод w:ConfigurePositions() открывает редактор. Программно закрыть его можно через w:FinishPositions(true) с сохранением или w:FinishPositions(false) с отменой.
