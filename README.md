# Neverlose UI for Roblox

Luau UI-библиотека в стиле Neverlose: тёмная панель, голубой акцент, боковая навигация и секции в две колонки. Интерфейс создаётся на клиенте в `gethui()` (если доступен) или `CoreGui`, с запасным вариантом `PlayerGui`. Библиотека не содержит игровых функций. Для точного визуального совпадения с конкретной версией меню нужен её скриншот-референс; пиксельная идентичность не заявляется.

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
    Title = "NEVERLOSE",
    Subtitle = "PRIVATE BUILD",
    Keybind = Enum.KeyCode.RightShift, -- скрыть/показать
})
local Tab = Window:CreateTab({ Name = "Main", Icon = "◇", Category = "GENERAL" })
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

- `Library:CreateWindow({Title, Subtitle, Footer, Keybind})` → окно. `Keybind` по умолчанию `RightShift`. Кнопка × скрывает меню; горячая клавиша открывает его снова. Окно можно перетаскивать за заголовок.
- `Window:CreateTab({Name, Icon, Category, Description})` → вкладка; `Tab:Select()` выбирает её. `Category` добавляет заголовок в навигацию перед вкладкой.
- `Tab:CreateSection({Name, Side})` → секция. `Side`: `"Left"`/`1` или `"Right"`/`2`.
- `Section:Label(text)`; `Section:Button({Name, Callback})`.
- `Section:Toggle({Name, Flag, Default, Callback})`.
- `Section:Slider({Name, Flag, Min, Max, Step, Default, Suffix, Callback})`.
- `Section:Dropdown({Name, Flag, Items, Default, Callback})`; `Dropdown:Refresh(items, default)` заменяет список.
- `Section:Textbox({Name, Flag, Placeholder, Default, Callback})`; callback вызывается при потере фокуса.
- `Section:Keybind({Name, Flag, Default, Callback, Changed})`; `Callback` вызывается при нажатии, `Changed` — при изменении клавиши; Escape при назначении снимает привязку.
- Для Toggle, Slider, Dropdown, Textbox и Keybind доступны `:Get()` и `:Set(value, silent)`. `silent = true` подавляет callback. Начальные значения устанавливаются без вызова callback.
- Значения с `Flag` доступны в `Window.Flags` и `Library.Flags`; имена флагов должны быть уникальны. `Window:SetVisible(boolean)`, `Window:Toggle()`, `Window:Destroy()` управляют окном.

Интерфейс не сохраняет конфигурацию на диск и не выполняет действия за элементы — прикрепите собственную логику в callbacks.

## Проверка

`tests/smoke.lua` запускается из корня обычным Lua 5.3+ (`lua tests/smoke.lua`). Это проверка API на минимальных заглушках Roblox, а не проверка внешнего вида или совместимости в Solara.
