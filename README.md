# NeverloseUIRoblox

**Neverlose v2 — Roblox adaptation (theme-locked).** A pure-ScreenGui UI library
modelled on the Neverlose v2 interface, driven entirely by a runtime theme system.

## Files

| Path | Purpose |
| --- | --- |
| `neverlose_ui_lite.lua` | The library. Load it with `loadstring` (or `load`) and call `CreateWindow`. |
| `tests/` | Mock-Roblox smoke test (fengari): `npm install && npm test`. |

## Quick start

```lua
local NL = loadstring(game:HttpGet("<raw url to neverlose_ui_lite.lua>"))()

local win = NL.CreateWindow({ Title = "Neverlose", Size = UDim2.fromOffset(760, 480) })
local tab = win:CreateTab("Combat")
local left, right = tab:CreateLeft(), tab:CreateRight()

local aim = left:Add("Toggle", { Text = "Aimbot", Value = false, Callback = print })
aim:Child("Slider", { Text = "FOV", Min = 1, Max = 180, Value = 90, Callback = print })

right:Add("Keybind", { Text = "Menu", Value = Enum.KeyCode.RightShift })

NL.SetTheme("Rose")                       -- Neverlose / Rose / Cyan / Orange / Green
NL.RegisterScreenshot("Rose", "rbxassetid://123")
local saved = NL.GetConfig()
NL.SetConfig(saved)
```

Colon-call style works too (`NL:GetConfig()`, `NL:SetConfig(data)`).

## Features

- **Themes** — 5 built-in themes (Neverlose, Rose, Cyan, Orange, Green) with a
  0.4 s colour tween across every bound instance; per-widget `SetAccent` and a
  global accent override.
- **Widgets** — Button, Toggle, Switch, Slider, Dropdown, Combobox, MultiBox,
  ColorPicker (SV + hue + hex), Textbox, TextBox, TextArea, Label, LabelHeading,
  Keybind, Hotkey (hold/toggle), List, TextList, Progress, ButtonRow, ColorList,
  ThemeList, Line, Spacer. Every widget supports `SetValue/GetValue`,
  `SetVisible/Hide/Show`, `SetDisabled`, `SetName`, `SetAccent`, `Destroy`, and
  `MoveTo("Left"/"Right")`.
- **Child widgets** — `widget:Child(type, opts)` nests options under a toggle/
  switch (shown only while enabled) or any other parent.
- **Window** — draggable header, close button, opacity/blur/scale sliders,
  watermark with FPS, configurable menu keybind (default RightShift), position
  lock/reset, popup overlay with scrim + Escape dismissal.
- **Config system** — save/load/delete/rename JSON configs via `writefile`,
  covering widget values, placements, theme, accent, window state and the active
  tab; auto-saved on close and on leave.
- **Theme browser** — category filter, search, theme cards, and a screenshot
  popup with a 90°-step spinner that captures `ScreenGui`, `GuiObject` and
  `Model`/`Map` previews through a `ViewportFrame`.
- **Settings tab** — library/executor info, debug log, window controls.
- **Cleanup** — saves and tears down on `PlayerRemoving`, re-parents the GUI
  after respawn (`ResetOnSpawn = false`).

## Tests

```bash
npm install
npm test
```

`tests/mock_roblox.lua` implements a minimal Roblox API surface (instances,
signals, Enum, Color3/UDim2, tweening, JSON file IO) and `tests/run.lua` runs
101 assertions covering widget behaviour, popups, theming, screenshots, config
round-trips and lifecycle cleanup.

## Credits

Original UI concept by Neverlose (neverlose.gg).
