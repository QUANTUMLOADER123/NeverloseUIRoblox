# Neverlose UI for Roblox

Luau UI-библиотека по предоставленным скриншотам меню Neverlose CS2: тёмное окно, настраиваемая подсветка, вложенные вкладки, поиск, всплывающие списки и 3D-превью персонажа. Пример по умолчанию открывает Visuals → Players по последнему присланному референсу. Значения палитры, размеры окна и семейство Noto Sans взяты из предоставленного проекта OverlayMenu (C++/DirectX). Нативное размытие `UIBlur` автоматически используется в Studio при наличии; запасное акриловое размытие адаптировано из Fluent. Интерфейс создаётся на клиенте в `gethui()` (если доступен) или `CoreGui`, с запасным вариантом `PlayerGui`. Библиотека не содержит игровых функций; подписи в примере демонстрационные. Внешний вид в Roblox и Solara ещё не проверен, поэтому попиксельное совпадение не гарантируется.

## Файлы

- [`src/neverlose.lua`](src/neverlose.lua) — библиотека.
- [`examples/example.lua`](examples/example.lua) — готовый пример с `loadstring` и элементами.

## Запуск через Solara

Опубликуйте файлы в доступном GitHub-репозитории: локальные изменения не становятся доступны через `HttpGet` автоматически. Пример ниже использует текущую ветку; если она не опубликована или библиотека перенесена в другую ветку/репозиторий, замените URL. Для приватного репозитория публичный raw URL без авторизации не подойдёт.

```lua
local base = "https://raw.githubusercontent.com/QUANTUMLOADER123/NeverloseUIRoblox/refs/heads/arena/786749f4-neverloseuiroblox"
loadstring(game:HttpGet(base .. "/examples/example.lua"))()
```

Сам `example.lua` загружает библиотеку отдельно через `loadstring(game:HttpGet(...))`. Если меняете URL, обновите `BRANCH` и `BASE` также в примере. Доступность `loadstring`, `HttpGet` и CoreGui зависит от среды исполнения; в Roblox Studio вместо загрузки через executor используйте ModuleScript и `require`. Код не тестировался внутри Solara.

## Использование

```lua
local Library = loadstring(game:HttpGet("https://YOUR_RAW_URL/src/neverlose.lua"))()
local Window = Library:CreateWindow({
    Title = "Neverlose",
    Subtitle = "Counter-Strike 2",
    Profile = "Default",
    Keybind = Enum.KeyCode.RightShift, -- скрыть/показать
})
local Tab = Window:CreateTab({ Name = "Main", Icon = "crosshair", Category = "GENERAL" })
local Section = Tab:CreateSection({ Name = "General", Side = "Left" })
local Toggle = Section:Toggle({
    Name = "Enabled", Flag = "enabled", Default = false,
    Callback = function(value) print(value) end,
})
Toggle:Set(true)           -- обновляет интерфейс, флаг и вызывает Callback
print(Toggle:Get())
print(Window.Flags.enabled)
-- Window:Destroy()       -- удалить GUI и отключить обработчики
```

### API

- `Library:CreateWindow({Title, Subtitle, LogoText, User, Avatar, AvatarText, Footer, Profile, Scope, ShowScope, ShowClose, SearchCollapsed, Accent, Keybind, Blur, BlurIntensity, BlurSize, BlurInset, BlurMode, PersistentPresets})` → окно. `Keybind` по умолчанию `RightShift`. Кнопка × скрывает меню (`ShowClose = false` прячет кнопку); горячая клавиша открывает его снова. Окно можно перетаскивать за заголовок.
- `Window:CreateTab({Name, Icon, Category})` → вкладка; `Tab:Select()` выбирает её. `Category` добавляет заголовок в навигацию перед вкладкой. `Icon` принимает имя встроенной иконки (например, `crosshair`, `mouse`, `image`, `layers`, `sliders-horizontal`, `puzzle`, `settings`) или `rbxassetid://...`.
- `Tab:CreateSubTab({Name, Icon})` → вложенная вкладка (один уровень). `Tab:SetExpanded(boolean)` раскрывает или скрывает дочерние вкладки.
- `Tab:CreatePreview({Title, Name, Status, Details, Side, Height, Model, ESPBox, Animate})` → превью. По умолчанию копирует персонажа LocalPlayer в `ViewportFrame` и обновляет его после респавна; можно передать свой `Model` или изменить его через `Preview:SetModel(model)`. Доступны `SetName`, `SetStatus`, `SetDetails`, `SetVisible`, `Destroy`. Скрипты и старый Animator из копии удаляются, суставы Motor6D и Weld сначала возвращаются в нейтральную позу. По умолчанию копия пытается воспроизвести первую оснащённую эмоцию, при ошибке загрузки — idle из HumanoidDescription или из Animate персонажа; `Animate = false` оставляет статичную позу. Выбранная именно для профиля поза отдельным API здесь не определяется, а воспроизведение зависит от доступности анимации в игре; камера повторно подгоняется при изменении размеров превью; нестандартные риги и аксессуары могут выглядеть иначе. Это Roblox-аватар, а не модель CS2; `ESPBox = true` добавляет декоративную рамку и полосы 50%; подписи HP, статусов и значки панели превью в примере декоративные. В архиве превью получает модель из работающей CS2, а не содержит готовую Roblox-модель солдата.
- `Tab:CreateSection({Name, Side})` → секция. `Side`: `"Left"`/`1` или `"Right"`/`2`.
- `Section:Label(text)`; `Section:Button({Name, Callback})`.
- `Section:Toggle({Name, Flag, Default, Callback, Color, ColorFlag, ColorCallback, Alpha, AlphaFlag, AlphaCallback})`. Необязательный `Color` добавляет редактор цвета. Доступны `:GetColor()` / `:SetColor(color, silent)` и `:GetAlpha()` / `:SetAlpha(opacity, silent)`. `Alpha` — непрозрачность от 0 до 1.
- `Section:Slider({Name, Flag, Min, Max, Step, Default, Suffix, Callback})`; значение можно перетащить или ввести в поле справа.
- `Section:Dropdown({Name, Flag, Items, Default, Callback, Color, ColorFlag, ColorCallback, Alpha, AlphaFlag, AlphaCallback})`; поддерживает тот же необязательный редактор цвета и альфа-канал; `Dropdown:Refresh(items, default)` заменяет список. `Section:MultiDropdown({...})` или `Dropdown({Multi = true, ...})` выбирает несколько значений; `PopupStyle = "Players"` задаёт геометрию списка Players; для Visuals → Players она выбирается автоматически. Одиночный выбор не резервирует место под галочку: текст идёт от левого края (по образцу `players_ui.h`), выбранное значение выделяется цветом; множественный выбор оставляет колонку галочек шириной 34. Попапы списков (дропдаун и режим клавиши) скруглены до радиуса 8, строки вариантов — до 5, чтобы скругление не выглядело слишком большим рядом с радиусом 15 референса. `Default`, `Get`, `Set`, `Callback` и флаг используют массив выбранных элементов в порядке `Items`. `Get` и `Callback` возвращают копии; `Refresh` сохраняет доступные выбранные значения, если новый default не указан.
- `Section:Textbox({Name, Flag, Placeholder, Default, Callback})`; callback вызывается при потере фокуса.
- `Section:Colorpicker({Name, Flag, Default, Callback, Alpha, AlphaFlag, AlphaCallback, Colors})`. Нажатие открывает редактор в масштабе 75% с полем насыщенности/яркости, вертикальной полосой оттенка справа, полосой непрозрачности, плавным перемещением маркеров, вводом HEX/RGB/HSV и сохранёнными образцами. RGB и HSV вводятся в диапазоне 0–255; HEX принимает `RRGGBB` или `RRGGBBAA`. `Colors` — необязательные готовые образцы. `:Get()` / `:Set()` работают с `Color3`; `:GetAlpha()` / `:SetAlpha(opacity, silent)` — с непрозрачностью. Сохранённые в редакторе образцы живут до уничтожения окна и не записываются на диск.
- `Section:Keybind({Name, Flag, Default, Callback, Changed, Mode, ModeSelector, ModeFlag, ModeChanged, ActiveFlag, ActiveChanged})`. Без `Mode` сохраняется прежний режим `Press`: `Callback(key)` при нажатии. `Mode = "Toggle"` или `"Hold"` показывает выбор режима и вызывает `Callback(key, active)` и `ActiveChanged(active)` при изменении состояния. `ModeSelector = true` показывает выбор и для режима Press; `:SetMode(mode, silent)`, `:GetMode()`, `:IsActive()` управляют состоянием. `Changed(key)` вызывается при изменении клавиши; Escape при назначении снимает привязку. Потеря фокуса отпускает Hold.
- Для Toggle, Slider, Dropdown, Textbox, Colorpicker и Keybind можно задать `Description`: при наведении появляется подсказка после 0,3 секунды. `Disabled = true` и `Visible = false` задают начальные состояния; после создания доступны `:SetEnabled(bool)`, `:IsEnabled()`, `:SetVisible(bool)`, `:IsVisible()`. Поиск не показывает элементы, скрытые через `SetVisible(false)`; `IsVisible()` возвращает установленное состояние, независимо от фильтра поиска. Программный `Set` работает и для отключённого элемента.
- Для Toggle, Slider, Dropdown, Textbox, Colorpicker и Keybind доступны `:Get()` и `:Set(value, silent)`. `silent = true` подавляет callback. Начальные значения устанавливаются без вызова callback.
- Значения с `Flag` доступны в `Window.Flags` и `Library.Flags`; имена флагов должны быть уникальны. `Window:SetVisible(boolean)`, `Window:Toggle()`, `Window:Destroy()` управляют окном.

### Привязка клавиш к настройкам

Нажмите **правой кнопкой** по строке элемента с `Flag`: откроется редактор привязок к этой настройке. Через `+` добавляется привязка; в редакторе задаются клавиша, режим `Toggle`/`Hold` и значение. Escape при назначении снимает клавишу. Для дополнительного цветового поля нажмите правой кнопкой на его образце: нужен `ColorFlag`. Значения вводятся как `true`/`false`, число, имя варианта, список через запятую или цвет `#RRGGBB`.

```lua
local bind = Window:CreateBinding({ Target = "enabled", Key = Enum.KeyCode.F,
    Mode = "Hold", Value = true })
-- bind:SetKey(Enum.KeyCode.G), bind:SetMode("Toggle"), bind:SetValue(false)
-- bind:IsActive(), bind:Destroy()
```

`Window:GetBindings(flag)` возвращает привязки, `Window:OpenBindingEditor(flag)` открывает редактор программно. Во время действия привязки `Window.Flags`, `Library.Flags`, `Window:GetEffective(flag)` и callback получают временное значение; `control:Get()` и вид элемента хранят исходное значение. При отпускании Hold или повторном нажатии Toggle исходное значение возвращается. Несколько одновременных привязок разрешаются по порядку создания: последняя имеет приоритет. Потеря фокуса сбрасывает активные привязки. Флаги, значения привязок и их клавиши сохраняются в пресете, но активное состояние — нет. При обновлении списка Dropdown привязки с недопустимыми вариантами удаляются.

### Конфигурации и пресеты

Кнопка слева от профиля в заголовке (иконка кассеты) сохраняет **текущий загруженный** конфиг. Изначально активный конфиг называется `Default`; быстрое сохранение записывает значения в него. Кнопка профиля открывает менеджер конфигов в стиле Neverlose: заголовок Presets с кнопками share (копирует JSON конфига в буфер обмена), удалить активный конфиг и создать новый, поиск и сортировка (новые / недавно изменённые / по алфавиту) и список конфигов. В строке конфига клик по кнопке загружает конфиг и закрывает попап, клик по имени активного конфига переименовывает его, правая кнопка сохраняет в активный конфиг или загружает неактивный, меню «...» содержит Load, Save current, Rename, Duplicate и Delete. Кнопка «+» создаёт конфиг из текущих значений и сразу предлагает переименовать его. Если доступны файловые функции executor (`writefile`, `readfile`, `isfolder`, `makefolder`, `listfiles`, `isfile`, `delfile`), конфиги сохраняются в `NeverloseUI` и видны после перезапуска. Иначе они находятся только в памяти окна и исчезают после `Destroy`. `PersistentPresets = false` принудительно оставляет их в памяти. Имена конфигов: 1–64 символа, без управляющих символов и `\ / : * ? " < > |`; для файлового хранения имена percent-кодируются. Сохраняются элементы с `Flag`, отдельные `ColorFlag`, `AlphaFlag` и `ModeFlag`, а также привязки; текущие активные состояния не сохраняются. Имена флагов должны быть уникальны.

- `Window:ExportConfig()` возвращает снимок в виде таблицы; `Window:ImportConfig(snapshot, silent)` проверяет значения до применения и возвращает `true` либо `false, error`. Неизвестные флаги игнорируются. `silent = true` подавляет callbacks.
- `Window:EncodeConfig()` возвращает JSON; `Window:DecodeConfig(json, silent)` проверяет и загружает JSON, возвращая `true` либо `false, error`. Цвета, клавиши и мультивыбор кодируются с типом.
- `Window:SavePreset(name)`, `Window:LoadPreset(name, silent)`, `Window:DeletePreset(name)`, `Window:ListPresets()` сохраняют, загружают и удаляют конфиги и возвращают список имён; удаление активного конфига возвращает профиль к `Default`.
- `Window:ReadPreset(name)` читает конфиг (с диска при необходимости) без применения; `Window:CreatePreset(name)` создаёт конфиг из текущих значений (без имени — `New config` с уникальным суффиксом); `Window:RenamePreset(old, new)`, `Window:DuplicatePreset(name)` и `Window:ExportPresetJSON(name)` переименовывают, копируют и экспортируют конфиг в JSON.
- `Window:GetActivePreset()` возвращает имя загруженного конфига; `Window:SetProfile(name)` меняет подпись профиля в верхней строке.
- `Window:SetPresetSort(mode)` (`1` — новые, `2` — недавно изменённые, `3` — по алфавиту), `Window:GetPresetSort()` и `Window:SortedPresets(filter)` управляют порядком списка; `filter` — регистронезависимое вхождение подстроки.
- `Window:SavePresetFile(name)` и `Window:LoadPresetFile(name, silent)` **явно** сохраняют/читают текущую конфигурацию в `NeverloseUI/<name>.json` через файловые функции executor; при отсутствии файлового API или ошибке возвращаются `false, error`. Совместимость этих функций с конкретной версией Solara не проверена. При отсутствии полного набора файловых функций менеджер работает только с памятью.

```lua
local ok, err = Window:SavePresetFile("MyPreset")
if not ok then warn(err) end
-- Позже: Window:LoadPresetFile("MyPreset")
```

По умолчанию `Blur = true`, `BlurIntensity = 1` (0–1); `Blur = false` выключает размытие. В Studio при поддержке `UIBlur` создаётся нативное размытие под окном, включая нижележащие `ScreenGui`; интенсивность выбирает Light/Medium/Heavy. **По состоянию на 9 декабря 2026 это Studio Beta, которую Roblox ещё не разрешает публиковать в живых играх** ([анонс Roblox](https://devforum.roblox.com/t/studio-beta-uiblur/5025072)). В остальных клиентах библиотека автоматически использует семнадцать стеклянных областей перед камерой и `DepthOfFieldEffect` по образцу Fluent: этот запасной вариант размывает только 3D-мир, а не другие `ScreenGui`. Для него нужны достаточно высокие настройки графики; он может мешать `BillboardGui`/`SurfaceGui` или конфликтовать с чужим эффектом глубины резкости. `Window.BlurMode` показывает выбранный вариант: `Native`, `Acrylic` или `None`; `BlurMode = "Acrylic"` принудительно выбирает запасной вариант, `BlurMode = "Native"` пытается включить `UIBlur` вне Studio, если клиент это поддерживает. Частичная прозрачность фонов (окна, панелей, элементов управления и подсветки) уменьшена вдвое, фоны попапов и всплывающих меню непрозрачны; обводки, разделители, текст и иконки остаются с исходной прозрачностью референса. Полностью прозрачные технические слои, растровое сглаживание, тень, градиенты и заданная пользователем альфа цветов не меняются. Тень — узкая полупрозрачная аппроксимация вокруг окна с небольшим заходом под его края. `BlurInset` сужает только стеклянную маску, `BlurSize` — старая приближённая шкала. Эффекты скрываются вместе с окном и удаляются при `Destroy`; чужие эффекты не отключаются. Нативный и запасной варианты не проверены в Roblox и не гарантируют совпадения с Gaussian blur оригинала. Поиск фильтрует элементы по названию. Кнопка профиля открывает менеджер конфигов, кнопка с кассетой слева сохраняет текущий загруженный конфиг; сохранение на диск зависит от файловых функций executor, как описано выше. Подпись Global не управляет конфигурациями. Интерфейс не выполняет игровые действия за элементы — прикрепите собственную логику в callbacks.

## Перенос геометрии из C++

Для окна масштаба 1 перенесены формулы из `menu_core.h`, `menu_geometry.h`, `group_row_geometry.h`, `rage_ui.h` и `players_ui.h`: положение навигации и групп, высота строк и карточек, ширина выпадающего списка, геометрия Rage-слайдера, область Players-превью и его ESP-рамка. Горизонтальный промежуток между группами увеличен до 16 px по запросу, поэтому ширина колонок отличается от C++. Для прилагаемого Noto Sans Regular метрики FreeType при 13/10 px дают высоты 18/14 px. У Roblox `TextSize` задаёт высоту строки, а в C++ размер FreeType — размер em; номинальный размер шрифта C++ умножается на 1,15 (13 → 15) как приближение при отрисовке в Roblox. Все текстовые элементы используют Roblox FontFamily Noto Sans (`rbxassetid://12187370747`) с весами Medium для основного текста и SemiBold для навигации и выделенных заголовков; явной подмены на Builder Sans или Roboto нет. Семейство загружается клиентом Roblox из облака; если загрузка не удалась, сам клиент может показать резервный шрифт. В C++ обычные подписи используют Regular с FreeType, но в Roblox Medium выбран как приближение к требуемой толщине. Roblox рендерит текст своим движком, поэтому это приближение, а не проверенная эквивалентная растеризация.

Это **частичный перенос UI**, не перенос всего проекта: C++/DirectX, Windows-интеграция и считывание модели из CS2 не исполняются в Luau. Основные иконки навигации и логотип растеризованы из ресурсов архива во встроенные `Frame` без внешних asset ID; для некоторых других иконок используются Roblox-спрайты Lucide. Эти растры создают множество GUI-объектов, а их производительность в Roblox не измерена. HSV/RGBA-пикер использует Roblox `UIGradient`, а выпадающее меню — отдельную Roblox-реализацию. Перенесены часть переходов навигации, раскрытия вложенных вкладок, переключателя и открытия всплывающих окон (0,2 секунды, cubic-out), плавное перемещение маркеров пикера (0,09 секунды), а также переход страниц с затуханием и сдвигом (0,15 секунды на фазу); остальные анимации C++ не перенесены. Режимы Toggle/Hold и редактор привязок к зарегистрированным настройкам реализованы средствами Roblox; их оформление и взаимодействия ещё не проверены в Roblox. Пресеты в этой библиотеке имеют собственный формат и упрощённый интерфейс; это не полный перенос менеджера и формата конфигураций C++. Нативный CS2-предпросмотр также не перенесён. Неутверждённое совпадение пиксель-в-пиксель не следует считать проверенным.

## Проверка

`tests/smoke.lua` запускается из корня обычным Lua 5.3+ (`lua tests/smoke.lua`). Тест проверяет формулы геометрии, API, клики по строкам, вложенные вкладки, копирование модели, ввод и перетаскивание в пикере, альфа-канал и сохранённые образцы, мультивыбор, Toggle/Hold, приоритет и восстановление привязок к настройкам, подсказки, видимость/блокировку элементов и прерывание переходов страниц, редактирование и отмену анимации слайдера, положения списков Players, выбор `UIBlur` и запасного эффекта, экспорт/импорт и интерфейс пресетов (JSON и файлы замоканы), положение стеклянных областей, жизненный цикл эффекта и данные встроенных растров, фильтр поиска и запуск примера на минимальных заглушках Roblox; он не проверяет реальный рендер, внешний вид или совместимость в Solara.

Резервные иконки: спрайты [lucide-roblox](https://github.com/latte-soft/lucide-roblox) / Lucide; условия лицензий находятся в [`licenses/lucide-roblox.md`](licenses/lucide-roblox.md). Загрузка резервных изображений зависит от доступности соответствующих Roblox asset ID. Для воспроизведения встроенных растров из предоставленного ZIP нужен `freetype-py`: `python tools/extract_reference_assets.py path/to/nl.zip.txt`.

Размытие адаптировано из [Fluent](https://github.com/dawid-scripts/Fluent) (MIT); полный текст лицензии: [`licenses/fluent-mit.txt`](licenses/fluent-mit.txt).
