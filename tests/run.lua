--[[
    run.lua — smoke test for neverlose_ui_lite.lua on the Roblox mock.
    Expects LIB_SRC (library source) as a global set by the runner.
]]

local failures = {}
local passed = 0

local function check(cond, msg)
    if cond then
        passed = passed + 1
    else
        table.insert(failures, msg or "assertion failed")
        print("[FAIL] " .. (msg or "assertion failed"))
    end
end

local function section(name)
    print("== " .. name)
end

--// Load library -----------------------------------------------------------

section("load")
local chunk, err = load(LIB_SRC, "@neverlose_ui_lite.lua")
if not chunk then
    print("[FAIL] compile error: " .. tostring(err))
    os.exit(1)
end
local ok, api = pcall(chunk)
if not ok then
    print("[FAIL] runtime error during load: " .. tostring(api))
    os.exit(1)
end
check(type(api) == "table", "api table returned")
check(api.Version == "2.0.0", "api.Version")
check(type(api.CreateWindow) == "function", "api.CreateWindow")

--// Window + built-in tabs ------------------------------------------------

section("window")
local win = api.CreateWindow({ Title = "UnitTest" })
check(win ~= nil, "window created")
check(win.Root ~= nil, "root frame")
check(#win.Tabs == 2, "two built-in tabs (Settings, Theme), got " .. #win.Tabs)
check(win.DebugList ~= nil, "debug list bound")
check(win.Overlay ~= nil, "overlay present")
check(win.Watermark ~= nil, "watermark present")
check(win.BlurInst ~= nil, "blur effect present")

local settingsTab, themeTab
for _, t in ipairs(win.Tabs) do
    if t.Name == "Settings" then settingsTab = t end
    if t.Name == "Theme" then themeTab = t end
end
check(settingsTab ~= nil, "Settings tab")
check(themeTab ~= nil, "Theme tab")
check(win.ActiveTab == settingsTab, "Settings is active by default")

--// User tab + widgets ----------------------------------------------------

section("widgets")
local tab = win:CreateTab("Main")
local left, right = tab:CreateLeft(), tab:CreateRight()
check(tab.Left == left and tab.Right == right, "tab columns")

local clicked = false
local btn = left:Add("Button", { Text = "Click me", Callback = function() clicked = true end })
check(btn ~= nil, "button created")
btn.Row.MouseButton1Click:Fire()
check(clicked, "button callback fired")

local tog = left:Add("Toggle", { Text = "Aim", Value = false })
check(tog:GetValue() == false, "toggle initial false")
local toggleCalls = 0
local lastToggleVal
tog.Options.Callback = function(v)
    toggleCalls = toggleCalls + 1
    lastToggleVal = v
end
tog:SetValue(true)
check(toggleCalls == 1 and lastToggleVal == true, "toggle callback fired with true")
check(tog:GetValue() == true, "toggle set true")
tog:SetValue(true)
check(toggleCalls == 1, "toggle callback not duplicated")

local child = tog:Child("Slider", { Text = "FOV", Min = 1, Max = 180, Value = 90 })
check(child ~= nil, "child widget created")
check(tog.ChildFrame ~= nil, "child frame exists")
check(tog.ChildFrame.Visible == true, "children visible while toggle on")
tog:SetValue(false)
check(tog.ChildFrame.Visible == false, "children hidden while toggle off")
tog:SetValue(true)

local sld = left:Add("Slider", { Text = "Speed", Min = 0, Max = 10, Value = 5 })
check(sld:GetValue() == 5, "slider initial")
sld:SetValue(7.4)
check(sld:GetValue() == 7, "slider rounds to step, got " .. tostring(sld:GetValue()))
sld:SetValue(99)
check(sld:GetValue() == 10, "slider clamps to max")

local dd = left:Add("Dropdown", { Text = "Mode", Options = { "A", "B", "C" }, Value = "A" })
dd:SetValue("B")
check(dd:GetValue() == "B", "dropdown value")

local cbx = left:Add("Combobox", { Options = { "x", "y" }, Value = { "x" } })
cbx:SetValue({ "x", "y" })
check(#cbx:GetValue() == 2, "combobox multi value")

local mb = left:Add("MultiBox", { Options = { "p", "q" }, Value = {} })
mb:SetValue({ "p" })
check(mb:GetValue()[1] == "p", "multibox value")

local cp = left:Add("ColorPicker", { Text = "Color", Value = Color3.fromRGB(255, 0, 0) })
check(math.abs(cp:GetValue().R - 1) < 0.001, "colorpicker initial red")
cp:SetValue(Color3.fromRGB(0, 128, 255))
check(math.abs(cp:GetValue().B - 1) < 0.001, "colorpicker set blue")

local tb = left:Add("Textbox", { Value = "hi" })
tb:SetValue("yo")
check(tb:GetValue() == "yo", "textbox value")

local tbx = left:Add("TextBox", { Text = "Labeled", Value = "a" })
tbx:SetValue("b")
check(tbx:GetValue() == "b", "labeled textbox value")

local ta = left:Add("TextArea", { Value = "long" })
ta:SetValue("longer")
check(ta:GetValue() == "longer", "textarea value")

local kb = left:Add("Keybind", { Text = "Key", Value = Enum.KeyCode.E })
check(kb:GetInput() == Enum.KeyCode.E, "keybind initial")

-- capture flow: click row -> press Q
kb.Row.MouseButton1Click:Fire()
__mockUis.InputBegan:Fire({
    UserInputType = Enum.UserInputType.Keyboard,
    KeyCode = Enum.KeyCode.Q,
}, false)
check(kb:GetInput() == Enum.KeyCode.Q, "keybind captured Q, got " .. tostring(kb:GetInput()))

local hkState = "none"
local hk = left:Add("Hotkey", {
    Text = "Hot",
    Value = Enum.KeyCode.F,
    Hold = true,
    Callback = function(state)
        hkState = state
    end,
})
__mockUis.InputBegan:Fire({
    UserInputType = Enum.UserInputType.Keyboard,
    KeyCode = Enum.KeyCode.F,
}, false)
check(hkState == true, "hotkey hold press")
__mockUis.InputEnded:Fire({
    UserInputType = Enum.UserInputType.Keyboard,
    KeyCode = Enum.KeyCode.F,
})
check(hkState == false, "hotkey hold release")

local lst = left:Add("List", { Items = { "one", "two" }, Value = "one" })
lst:SetValue("two")
check(lst:GetValue() == "two", "list value")

local tl = left:Add("TextList", { Value = { "a", "b" } })
tl:SetValue({ "a", "b", "c" })
check(#tl:GetValue() == 3, "textlist value")

local pr = left:Add("Progress", { Value = 0.5 })
pr:SetValue(50)
check(math.abs(pr:GetValue() - 0.5) < 0.001, "progress normalizes 50 -> 0.5")

local brHit = false
left:Add("ButtonRow", {
    Buttons = {
        { Name = "Go", Callback = function() brHit = true end },
    },
})
-- fire the first TextButton inside the ButtonRow row
local brWidget = left.Widgets[#left.Widgets]
for _, childInst in ipairs(brWidget.Row:GetChildren()) do
    if childInst.ClassName == "TextButton" then
        childInst.MouseButton1Click:Fire()
        break
    end
end
check(brHit, "button row callback")

local cl = left:Add("ColorList", { Colors = { Color3.fromRGB(1, 2, 3), Color3.fromRGB(4, 5, 6) } })
cl:SetValue(cl.Options.Colors[2])
check(cl:GetValue() == cl.Options.Colors[2], "colorlist value")

local thl = left:Add("ThemeList", { Height = 100 })
check(thl ~= nil, "themelist created")

left:Add("Label", { Text = "static" })
left:Add("LabelHeading", { Text = "head" })
left:Add("Line", {})
left:Add("Spacer", { Height = 10 })

local sw = right:Add("Switch", { Text = "Sw", Value = false })
sw:SetValue(true)
check(sw:GetValue() == true, "switch value")

-- MoveTo
section("moveto")
check(sld:MoveTo("Right") == true, "move slider to right")
check(sld.Column == right, "slider column is right")
check(sld:MoveTo("Left") == true, "move slider back left")

-- Dropdown popup open / close
section("popups")
dd.Row.MouseButton1Click:Fire()
check(win.ActivePopup ~= nil, "dropdown popup opened")
win.Scrim.MouseButton1Click:Fire()
check(win.ActivePopup == nil, "scrim click closes popup")

dd.Row.MouseButton1Click:Fire()
check(win.ActivePopup ~= nil, "dropdown popup reopened")
__mockUis.InputBegan:Fire({
    UserInputType = Enum.UserInputType.Keyboard,
    KeyCode = Enum.KeyCode.Escape,
}, false)
check(win.ActivePopup == nil, "escape closes popup")

-- ColorPicker popup
cp.Row.MouseButton1Click:Fire()
check(win.ActivePopup ~= nil, "colorpicker popup opened")
win.Scrim.MouseButton1Click:Fire()
check(win.ActivePopup == nil, "colorpicker popup closed")

--// Theme system -----------------------------------------------------------

section("themes")
check(api.GetTheme() == "Neverlose", "initial theme")
check(#api.GetThemes() == 5, "five themes")
check(api.SetTheme("Rose") == true, "set Rose")
check(api.GetTheme() == "Rose", "theme is Rose")
check(api.SetTheme("NoSuchTheme") == false, "unknown theme rejected")
check(api.SetTheme("Neverlose") == true, "back to Neverlose")

--// Theme tab cards --------------------------------------------------------

section("theme cards")
local cardCount = 0
local camButton
for _, c in ipairs(themeTab.Right.Scroll:GetChildren()) do
    if c:IsA("GuiObject") then
        cardCount = cardCount + 1
        if not camButton then
            for _, sub in ipairs(c:GetChildren()) do
                if sub.ClassName == "TextButton" and sub.Text == "◉" then
                    camButton = sub
                end
            end
        end
    end
end
check(cardCount == 5, "five theme cards, got " .. cardCount)
check(camButton ~= nil, "camera button found")

-- Screenshot popup flow
if camButton then
    camButton.MouseButton1Click:Fire()
    check(win.ActivePopup ~= nil, "screenshot popup opened")
    -- capture runs synchronously in the mock; result cached, close queued
    task.runQueue()
    check(win.ActivePopup == nil, "screenshot popup auto-closed")
    local cached = api.GetScreenshot("Neverlose")
    check(cached ~= nil, "screenshot cached for Neverlose")
end

-- Screenshot helper directly
section("screenshot helper")
local guiImg = api.ThemeThumbScreenshot(api.Themes[1].preview, 480, 270)
check(guiImg ~= nil, "ScreenGui thumb captured")

local model = Instance.new("Model")
local part = Instance.new("Part")
part.Parent = model
local modelImg = api.ThemeThumbScreenshot(model, 480, 270)
check(modelImg ~= nil, "Model thumb captured")

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(100, 50)
local frameImg = api.ThemeThumbScreenshot(frame, 100, 50)
check(frameImg ~= nil, "GuiObject thumb captured")

check(api.ThemeThumbScreenshot(nil) == nil, "nil object -> nil")

-- RegisterScreenshot
api.RegisterScreenshot("Custom", "rbxasset://123")
check(api.GetScreenshot("Custom") == "rbxasset://123", "register/get screenshot")

--// Window settings --------------------------------------------------------

section("window settings")
win:SetOpacity(80)
check(win.Opacity == 80, "opacity set")
win:SetBlur(12)
check(win.BlurAmount == 12, "blur set")
check(win.BlurInst.Size == 12, "blur effect size")
win:SetScale(1.2)
check(win.Scale == 1.2, "scale set")
win:SetWatermark(false)
check(win.WatermarkEnabled == false, "watermark off")
win:SetWatermark(true)
win:LockPosition(true)
check(win.PositionLocked == true, "position locked")
win:LockPosition(false)
win:ResetPosition()
check(win.SavedPos == nil, "position reset")

-- Menu keybind toggles the root
section("menu keybind")
local menuKeyInput = {
    UserInputType = Enum.UserInputType.Keyboard,
    KeyCode = Enum.KeyCode.RightShift,
}
__mockUis.InputBegan:Fire(menuKeyInput, false)
check(win.Root.Visible == false, "menu hidden by keybind")
__mockUis.InputBegan:Fire(menuKeyInput, false)
check(win.Root.Visible == true, "menu shown by keybind")

-- RenderStepped drives watermark updates without error
__mockRunService.RenderStepped:Fire(0.3)
__mockRunService.RenderStepped:Fire(0.3)
check(true, "renderstepped watermark pump")

-- Theme change via ThemeList / dropdown callbacks
api.SetTheme("Cyan")
api.SetTheme("Neverlose")
check(true, "theme switch pump")

--// Config round-trip ------------------------------------------------------

section("config")
tog:SetValue(true)
sld:SetValue(7)
sld:MoveTo("Right")

local data = api.GetConfig()
check(type(data) == "table", "GetConfig table")
check(type(data.Values) == "table", "GetConfig values")
check(data.Theme == "Neverlose", "GetConfig theme")

check(api.SaveConfig("unit") == true, "SaveConfig unit")
check(api.ListConfigs()[1] == "unit", "ListConfigs contains unit")

-- mutate
tog:SetValue(false)
sld:SetValue(1)
sld:MoveTo("Left")

local loaded = api.LoadConfig("unit")
check(loaded ~= nil, "LoadConfig unit")
check(api.SetConfig(loaded) == true, "SetConfig applied")
check(tog:GetValue() == true, "toggle restored from config")
check(sld:GetValue() == 7, "slider restored from config")

-- delete / rename
check(api.DeleteConfig("unit") == true, "DeleteConfig")
check(#api.ListConfigs() == 0, "configs empty after delete")

api.SaveConfig("alpha")
check(api.RenameConfig("alpha", "beta") == true, "RenameConfig")
local names = api.ListConfigs()
check(#names == 1 and names[1] == "beta", "renamed config present")

-- colon-call style (Env API)
local colonTheme = api:GetTheme()
check(colonTheme == api.GetTheme(), "colon GetTheme works")
check(type(api:GetConfig()) == "table", "colon GetConfig works")

--// Cleanup ----------------------------------------------------------------

section("cleanup")
check(api.GetScreenshot("Neverlose") ~= nil, "screenshot survived")
__mockPlayers = nil
-- PlayerRemoving path
_G.__mockSignal = __mockSignal -- keep ref
local playersService = game:GetService("Players")
playersService.PlayerRemoving:Fire(playersService.LocalPlayer)
check(api ~= nil, "api still alive after leave")
-- window destroyed: creating a fresh one should work again
local win2 = api.CreateWindow({ Title = "Second" })
check(win2 ~= nil and win2 ~= win, "window recreated after leave")
check(#win2.Tabs == 2, "rebuilt built-in tabs")

--// Summary ----------------------------------------------------------------

print(string.rep("-", 60))
if #failures == 0 then
    print(string.format("ALL TESTS PASSED (%d checks)", passed))
else
    print(string.format("%d checks passed, %d FAILED:", passed, #failures))
    for _, f in ipairs(failures) do
        print("  - " .. f)
    end
    os.exit(1)
end
