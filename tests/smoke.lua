-- Minimal Roblox stubs for a desktop Lua 5.3+ smoke test; not a replacement
-- for running the UI in the Roblox client.
local function signal()
    local s = { listeners = {} }
    function s:Connect(fn)
        local connection = { Connected = true }
        function connection:Disconnect() self.Connected = false end
        table.insert(self.listeners, { connection, fn })
        return connection
    end
    function s:Fire(...)
        for _, item in ipairs(self.listeners) do if item[1].Connected then item[2](...) end end
    end
    return s
end

local enumTypes = {}
Enum = setmetatable({}, { __index = function(t, typeName)
    local enumType = setmetatable({}, { __index = function(et, name)
        local item = { Name = name, EnumType = et, __enum = true }
        rawset(et, name, item)
        return item
    end })
    enumTypes[typeName] = enumType
    rawset(t, typeName, enumType)
    return enumType
end })
function typeof(value)
    if type(value) == "table" and value.__enum then return "EnumItem" end
    if type(value) == "table" and value.__color then return "Color3" end
    return type(value)
end
Color3 = { fromRGB = function(r, g, b) return { R = r / 255, G = g / 255, B = b / 255, __color = true } end }
Font = { new = function(id, weight) return { Family = id, Weight = weight } end,
    fromEnum = function(font) return { Family = font } end }
task = { defer = function(fn) fn() end }
UDim = { new = function(a, b) return { Scale = a, Offset = b } end }
UDim2 = {
    new = function(a, b, c, d) return { X = UDim.new(a, b), Y = UDim.new(c, d) } end,
    fromOffset = function(x, y) return UDim2.new(0, x, 0, y) end,
    fromScale = function(x, y) return UDim2.new(x, 0, y, 0) end,
}
Vector2 = { new = function(x, y) return { X = x, Y = y } end }
local vectorMeta = {}
vectorMeta.__index = function(v, key)
    if key == "Magnitude" then return math.sqrt(v.X*v.X + v.Y*v.Y + v.Z*v.Z) end
end
vectorMeta.__add = function(a, b) return Vector3.new(a.X+b.X, a.Y+b.Y, a.Z+b.Z) end
vectorMeta.__sub = function(a, b) return Vector3.new(a.X-b.X, a.Y-b.Y, a.Z-b.Z) end
vectorMeta.__mul = function(a, b) return Vector3.new(a.X*b, a.Y*b, a.Z*b) end
vectorMeta.__div = function(a, b) return Vector3.new(a.X/b, a.Y/b, a.Z/b) end
Vector3 = { new = function(x, y, z) return setmetatable({ X = x, Y = y, Z = z }, vectorMeta) end }
local cfMeta = {}
cfMeta.__index = { Inverse = function(self) return setmetatable({ value = -self.value }, cfMeta) end }
cfMeta.__mul = function(a, b) return setmetatable({ value = a.value + b.value }, cfMeta) end
CFrame = {
    new = function(value) return setmetatable({ value = value or 0 }, cfMeta) end,
    fromMatrix = function(pos, x, y, z) return { Position = pos, XVector = x, YVector = y, ZVector = z } end,
    lookAt = function(pos, target) return { Position = pos, Target = target } end,
}
TweenInfo = { new = function(...) return { ... } end }
function math.clamp(n, low, high) return math.max(low, math.min(high, n)) end
function table.find(t, value) for i, v in ipairs(t) do if v == value then return i end end end
function warn(message) io.stderr:write(message .. "\n") end

local methods = {}
function methods:IsA(class)
    return self._class == class or (class == "BasePart" and self._class == "Part")
        or (class == "LuaSourceContainer" and (self._class == "Script" or self._class == "LocalScript" or self._class == "ModuleScript"))
        or (class == "GuiObject" and (self._class == "Frame" or self._class == "ScrollingFrame" or self._class == "TextButton" or self._class == "TextLabel" or self._class == "TextBox" or self._class == "ImageLabel" or self._class == "ViewportFrame"))
end
function methods:GetChildren() return self._children end
function methods:FindFirstChild(name)
    for _, child in ipairs(self._children) do if child.Name == name then return child end end
end
function methods:FindFirstChildOfClass(class)
    for _, child in ipairs(self._children) do if child:IsA(class) then return child end end
end
function methods:GetPropertyChangedSignal(name)
    self._signals[name] = self._signals[name] or signal()
    return self._signals[name]
end
function methods:Destroy() self._destroyed = true end
function methods:CaptureFocus() self._focused = true end
local eventNames = { InputBegan = true, InputChanged = true, InputEnded = true, MouseButton1Click = true, FocusLost = true, MouseEnter = true, MouseLeave = true }
local instanceMeta = {
    __index = function(self, key)
        if methods[key] then return methods[key] end
        if eventNames[key] then
            self._events[key] = self._events[key] or signal()
            return self._events[key]
        end
        return self._props[key]
    end,
    __newindex = function(self, key, value)
        self._props[key] = value
        if key == "Parent" and value and value._children then table.insert(value._children, self) end
        if self._signals[key] then self._signals[key]:Fire() end
    end,
}
local instances = {}
Instance = { new = function(class)
    local object = setmetatable({ _class = class, _children = {}, _signals = {}, _events = {},
        _props = { Enabled = true, Visible = true, AbsoluteContentSize = { Y = 0 }, AbsolutePosition = { X = 0, Y = 0 }, AbsoluteSize = { X = 800, Y = 600 } } }, instanceMeta)
    table.insert(instances, object)
    return object
end }
local input = Instance.new("UserInputService")
local camera = Instance.new("Camera")
camera.ViewportSize = { X = 1920, Y = 1080 }
camera.CFrame = { XVector = Vector3.new(1,0,0), YVector = Vector3.new(0,1,0), ZVector = Vector3.new(0,0,1) }
camera.ScreenPointToRay = function(_, x, y) return { Origin = Vector3.new(x,y,0), Direction = Vector3.new(0,0,-1) } end
local runService = { RenderStepped = signal() }
workspace = Instance.new("Workspace")
workspace.CurrentCamera = camera
local tweenService = { Create = function(_, object, _, properties)
    return { Play = function() for key, value in pairs(properties) do object[key] = value end end }
end }
local services = { RunService = runService, TweenService = tweenService, Players = { LocalPlayer = {} }, UserInputService = input, CoreGui = Instance.new("CoreGui"), Lighting = Instance.new("Lighting") }
game = { GetService = function(_, name) assert(services[name], name); return services[name] end }

local Library = assert(loadfile("src/neverlose.lua"))()
-- These assertions correspond to menu_core.h and players_ui.h, with the
-- supplied Noto Sans FreeType metrics at scale 1; they are not render tests.
local metrics = Library._reference
assert(metrics.width == 800 and metrics.height == 613 and metrics.sidebar == 170 and metrics.header == 55)
assert(metrics.fontHeight == 18 and metrics.headingHeight == 14 and metrics.rowHeight == 24)
assert(metrics.groupWidth == 296.5 and metrics.innerWidth == 268.5 and metrics.selectWidth == 134)
assert(metrics.cardHeight(3) == 116 and metrics.cardHeight(7) == 272)
assert(metrics.header + metrics.groupTop + metrics.headingHeight + 5 == 89)
assert(metrics.header + metrics.groupTop + metrics.headingHeight + 5 + metrics.cardHeight(3) + metrics.groupGap == 220)
assert(metrics.preview.x == 490 and metrics.preview.toolbarY == 66)
assert(metrics.preview.childY == 95 and metrics.preview.childWidth == 294 and metrics.preview.childHeight == 507)
assert(metrics.preview.boxX == 550 and metrics.preview.boxY == 130 and metrics.preview.boxWidth == 174 and metrics.preview.boxHeight == 387)
local externalBlur = Instance.new("BlurEffect")
externalBlur.Enabled = true
externalBlur.Parent = services.Lighting
local window = Library:CreateWindow({ Title = "Test" })
assert(window.Blur and window.Blur:IsA("DepthOfFieldEffect") and window.Blur.Enabled and externalBlur.Enabled)
assert(window.Blur.FarIntensity == 0 and window._blurGlass.Material == Enum.Material.Glass)
runService.RenderStepped:Fire()
assert(window._blurGlass.Parent == camera and window._blurGlass.Transparency == 0.98)
local mesh = window._blurGlass:FindFirstChildOfClass("SpecialMesh")
assert(mesh and math.abs(mesh.Scale.X - (800 - (8 + 1080 * 48 / 2560))) < 0.0001)
assert(math.abs(mesh.Scale.Y - (600 - (8 + 1080 * 48 / 2560))) < 0.0001)
window.Root.AbsolutePosition = { X = 200, Y = 100 }
runService.RenderStepped:Fire()
assert(window._blurGlass.CFrame.Position.X > 200)
local camera2 = Instance.new("Camera")
camera2.ViewportSize = { X = 1600, Y = 900 }
camera2.CFrame = camera.CFrame
camera2.ScreenPointToRay = camera.ScreenPointToRay
workspace.CurrentCamera = camera2
runService.RenderStepped:Fire()
assert(window._blurGlass.Parent == camera2 and window.Blur.Enabled)
workspace.CurrentCamera = camera
runService.RenderStepped:Fire()
assert(window._blurGlass.Parent == camera)
workspace.CurrentCamera = nil
runService.RenderStepped:Fire()
assert(not window.Blur.Enabled and window._blurGlass.Transparency == 1)
workspace.CurrentCamera = camera
runService.RenderStepped:Fire()
assert(window.Blur.Enabled and window._blurGlass.Parent == camera)
assert(window.Root.Size.X.Offset == 800 and window.Root.Size.Y.Offset == 613)
local tab = window:CreateTab({ Name = "Main", Category = "GENERAL" })
assert(tab._navIcon:IsA("ImageLabel") and tab._navIcon.Image:find("rbxassetid://", 1, true))
assert(tab._navText.FontFace.Family == "rbxassetid://12187370747" and tab._navText.FontFace.Weight == Enum.FontWeight.Medium)
local parent = window:CreateTab({ Name = "Visuals" })
local later = window:CreateTab({ Name = "Later" })
local nested = parent:CreateSubTab({ Name = "Players", Icon = "user" })
local nested2 = parent:CreateSubTab({ Name = "World", Icon = "globe" })
assert(not nested._navSlot.Visible and nested._navSlot.LayoutOrder > parent._navSlot.LayoutOrder)
assert(nested2._navSlot.LayoutOrder < later._navSlot.LayoutOrder)
nested:Select()
assert(parent._expanded and nested._navSlot.Visible and nested._page.Visible and not tab._page.Visible)
parent._button.MouseButton1Click:Fire()
assert(not parent._expanded and not nested._navSlot.Visible and parent._page.Visible)
parent._button.MouseButton1Click:Fire()
assert(parent._expanded and nested._page.Visible)
local preview = nested:CreatePreview({ Name = "Preview" })
assert(preview.Viewport:IsA("ViewportFrame"))
local source = Instance.new("Model"); source.Archivable = false
local modelClone = Instance.new("Model")
local clonedScript = Instance.new("Script")
local clonedPart = Instance.new("Part")
clonedPart.Name = "HumanoidRootPart"; clonedPart.CFrame = CFrame.new(10); clonedPart.Parent = modelClone
local limb = Instance.new("Part"); limb.CFrame = CFrame.new(200)
local joint = Instance.new("Motor6D"); joint.Part0 = clonedPart; joint.Part1 = limb
joint.C0 = CFrame.new(3); joint.C1 = CFrame.new(1); joint.Transform = CFrame.new(99)
local animator = Instance.new("Animator")
modelClone.GetDescendants = function() return { clonedScript, clonedPart, limb, joint, animator } end
modelClone.GetBoundingBox = function() return { Position = Vector3.new(0, 1, 0) }, Vector3.new(2, 5, 1) end
modelClone.GetPivot = function() return { LookVector = Vector3.new(0, 0, -1) } end
source.Clone = function() assert(source.Archivable); return modelClone end
assert(preview:SetModel(source))
assert(source.Archivable == false and clonedScript._destroyed and clonedPart.Anchored and clonedPart.CanCollide == false)
assert(preview._model == modelClone and preview.Viewport.CurrentCamera.CFrame ~= nil)
assert(animator._destroyed and joint.Transform.value == 0 and limb.CFrame.value == 12 and limb.Anchored)
assert(preview.Viewport.Position.Y.Offset == 90 and preview.Viewport.Size.Y.Offset == -130)
local oldCameraFrame = preview.Viewport.CurrentCamera.CFrame
preview.Viewport.AbsoluteSize = { X = 60, Y = 344 }
assert(preview.Viewport.CurrentCamera.CFrame ~= oldCameraFrame)
assert(preview.Viewport.CurrentCamera.CFrame.Position.Z < oldCameraFrame.Position.Z)
preview.Viewport.AbsoluteSize = { X = 0, Y = 0 }
assert(preview.Viewport.CurrentCamera.CFrame ~= nil)
preview:SetModel(nil); assert(modelClone._destroyed and preview._model == nil)
preview:SetName("Other"); preview:SetStatus("75 HP"); preview:SetDetails("VISIBLE")
preview:Destroy(); preview:Destroy(); assert(preview.Frame._destroyed and not preview:SetModel(source))
local boxedPreview = nested:CreatePreview({ ESPBox = true })
local espBox = boxedPreview.Frame:FindFirstChild("ESPBox")
assert(espBox and espBox.Position.X.Offset == 60 and espBox.Position.Y.Offset == 64)
assert(espBox:FindFirstChild("HealthBar") and espBox:FindFirstChild("ArmorBar"))
boxedPreview:Destroy()
local player = services.Players.LocalPlayer
player.CharacterAdded, player.CharacterAppearanceLoaded = signal(), signal()
local respawnSource = Instance.new("Model"); respawnSource.Archivable = false
local cloneCount = 0
respawnSource.Clone = function()
    cloneCount = cloneCount + 1
    local clone = Instance.new("Model")
    clone.GetDescendants = function() return {} end
    clone.GetBoundingBox = function() return { Position = Vector3.new(0, 0, 0) }, Vector3.new(2, 5, 2) end
    clone.GetPivot = function() return { LookVector = Vector3.new(0, 0, -1) } end
    return clone
end
player.Character = respawnSource
local autoPreview = nested:CreatePreview({})
assert(cloneCount == 1 and autoPreview._model and respawnSource.Archivable == false)
local oldClone = autoPreview._model
player.CharacterAdded:Fire(respawnSource)
assert(cloneCount == 2 and oldClone._destroyed and autoPreview._model ~= oldClone)
autoPreview:Destroy()
player.CharacterAdded:Fire(respawnSource)
assert(cloneCount == 2)
player.Character, player.CharacterAdded, player.CharacterAppearanceLoaded = nil, nil, nil
tab:Select()
local section = tab:CreateSection({ Name = "Controls", Side = "Right" })
assert(section._wrapper.Parent.Position.X.Offset == 318.5 and section._wrapper.Parent.Position.Y.Offset == 15)
local panel
for _, child in ipairs(section._wrapper:GetChildren()) do
    if child:IsA("Frame") then panel = child end
end
assert(panel)
local panelPadding, panelLayout = panel:FindFirstChildOfClass("UIPadding"), panel:FindFirstChildOfClass("UIListLayout")
assert(panelPadding.PaddingTop.Offset == 7 and panelPadding.PaddingBottom.Offset == 7 and panelPadding.PaddingLeft.Offset == 14)
assert(panelLayout.Padding.Offset == 15)
local calls = 0
local toggle = section:Toggle({ Flag = "t", Default = true, Callback = function(v) calls = calls + 1; assert(v == false) end })
assert(toggle:Get() == true and window.Flags.t == true and calls == 0)
toggle:Set(false)
assert(toggle:Get() == false and Library.Flags.t == false and calls == 1)
toggle:Set(true, true)
assert(calls == 1)
local slider = section:Slider({ Flag = "s", Min = 0, Max = 10, Step = 2, Default = 5 })
assert(slider:Get() == 6)
local sliderRow = section._entries[#section._entries].object
local sliderHit, sliderValue = sliderRow:FindFirstChild("SliderHit"), sliderRow:FindFirstChild("SliderValue")
assert(sliderHit and sliderValue and sliderHit.Position.X.Offset == -134 and sliderValue.Size.Y.Offset == 24)
sliderValue.TextBounds = { X = 40, Y = 12 }
assert(sliderValue.Size.X.Offset == 52 and sliderHit.Size.X.Offset == 70)
slider:Set(50); assert(slider:Get() == 10)
slider:Set(-5); assert(slider:Get() == 0)
local dropdown = section:Dropdown({ Flag = "d", Items = { "A", "B" }, Default = "B" })
assert(dropdown:Get() == "B")
local trigger
for _, object in ipairs(instances) do if object.Name == "DropdownButton" then trigger = object end end
assert(trigger and trigger.Position.X.Scale == 1 and trigger.Position.X.Offset == -134 and trigger.Size.X.Offset == 134)
assert(section._entries[1].object.Size.Y.Offset == 24)
assert(not section._entries[1].separator.Visible and section._entries[2].separator.Visible)
local controlLabel
for _, child in ipairs(section._entries[1].object:GetChildren()) do if child:IsA("TextLabel") then controlLabel = child end end
assert(controlLabel and controlLabel.TextSize == 16)
trigger.MouseButton1Click:Fire()
assert(window._popup and window._popup.frame.Name == "DropdownPopup")
assert(window._popup.frame.Parent.Name == "PopupLayer")
assert(section._entries[3].object == trigger.Parent) -- dropdown stays one row
local popup = window._popup
local options = popup.frame._children
local scroll
for _, child in ipairs(options) do if child:IsA("ScrollingFrame") then scroll = child end end
assert(scroll)
local firstOption
for _, child in ipairs(scroll._children) do if child:IsA("TextButton") then firstOption = child; break end end
assert(firstOption); firstOption.MouseButton1Click:Fire()
assert(dropdown:Get() == "A" and window._popup == nil and popup.frame._destroyed)
dropdown:Set("B")
trigger.MouseButton1Click:Fire(); assert(window._popup)
window:SetVisible(false); assert(window._popup == nil and window.Blur.Enabled == false and window._blurGlass.Transparency == 1)
window:SetVisible(true); runService.RenderStepped:Fire(); assert(window.Blur.Enabled == true and window._blurGlass.Transparency == 0.98)
assert(externalBlur.Enabled and not externalBlur._destroyed)
trigger.MouseButton1Click:Fire(); assert(window._popup)
input.InputBegan:Fire({ UserInputType = Enum.UserInputType.MouseButton1, Position = { X = 2000, Y = 2000 } }, false)
assert(window._popup == nil)
trigger.MouseButton1Click:Fire(); assert(window._popup)
tab._page.CanvasPosition = Vector2.new(0, 20); assert(window._popup == nil)
dropdown:Set("invalid"); assert(dropdown:Get() == "B")
dropdown:Refresh({ "C", "D" }, "C"); assert(dropdown:Get() == "C")
dropdown:Refresh({ "E" }); assert(dropdown:Get() == nil)
local swatchColor = Color3.fromRGB(100, 150, 200)
local tintToggle = section:Toggle({ Name = "Tint toggle", Color = swatchColor, ColorFlag = "swatch" })
assert(tintToggle:GetColor() == swatchColor and window.Flags.swatch == swatchColor)
assert(tintToggle:Get() == false and section._entries[#section._entries].object.Size.Y.Offset == 24)
local offTrack
for _, child in ipairs(section._entries[#section._entries].object:GetChildren()) do
    if child:IsA("TextButton") and child.Size.X.Offset == 32 then offTrack = child end
end
assert(offTrack and offTrack.BackgroundColor3.G < 0.1)
local toggleRowHit = section._entries[#section._entries].object:FindFirstChild("ToggleRowHit")
assert(toggleRowHit); toggleRowHit.MouseButton1Click:Fire(); assert(tintToggle:Get() == true)
toggleRowHit.MouseButton1Click:Fire(); assert(tintToggle:Get() == false)
local swatch
for _, object in ipairs(instances) do if object.Name == "ColorSwatch" then swatch = object end end
assert(swatch and swatch.Size.X.Offset == 16 and swatch.Size.Y.Offset == 16); swatch.MouseButton1Click:Fire()
assert(window._popup and window._popup.frame.Name == "ColorPalette")
local palette
for _, child in ipairs(window._popup.frame._children) do if child:IsA("ScrollingFrame") then palette = child end end
assert(palette)
local chip
for _, child in ipairs(palette._children) do if child:IsA("TextButton") then chip = child; break end end
assert(chip); chip.MouseButton1Click:Fire()
assert(window._popup == nil and tintToggle:GetColor() ~= swatchColor and window.Flags.swatch == tintToggle:GetColor())
local tintDropdown = section:Dropdown({ Name = "Model", Items = { "Off", "On" }, Color = swatchColor, ColorFlag = "model_color" })
assert(tintDropdown:GetColor() == swatchColor and window.Flags.model_color == swatchColor)
local dropdownRow = section._entries[#section._entries].object
local colorButton, dropdownButton
for _, child in ipairs(dropdownRow:GetChildren()) do
    if child.Name == "ColorSwatch" then colorButton = child end
    if child.Name == "DropdownButton" then dropdownButton = child end
end
assert(colorButton and dropdownButton and colorButton.Position.X.Scale == dropdownButton.Position.X.Scale)
assert(colorButton.Position.X.Offset + colorButton.Size.X.Offset <= dropdownButton.Position.X.Offset - 6)
local dropdownRowHit = dropdownRow:FindFirstChild("DropdownRowHit")
assert(dropdownRowHit); dropdownRowHit.MouseButton1Click:Fire(); assert(window._popup)
dropdownRowHit.MouseButton1Click:Fire(); assert(not window._popup)
tintDropdown:SetColor(Color3.fromRGB(1, 2, 3)); assert(math.floor(window.Flags.model_color.B * 255 + 0.5) == 3)
local textbox = section:Textbox({ Flag = "text", Default = "abc" })
textbox:Set(42); assert(textbox:Get() == "42" and window.Flags.text == "42")
local color = section:Colorpicker({ Name = "Tint", Flag = "tint", Default = Color3.fromRGB(10, 20, 30) })
assert(math.floor(color:Get().R * 255 + 0.5) == 10)
color:Set(Color3.fromRGB(60, 70, 80))
assert(math.floor(window.Flags.tint.B * 255 + 0.5) == 80)
color:Set("invalid"); assert(math.floor(color:Get().R * 255 + 0.5) == 60)
local search
for _, object in ipairs(instances) do
    if object:IsA("TextBox") and object.PlaceholderText == "Search" then search = object end
end
assert(search)
search.Text = "tint"
assert(section._wrapper.Visible == true)
local firstVisible = true
for _, entry in ipairs(section._entries) do
    assert(entry.object.Visible == (string.find(string.lower(entry.name), "tint", 1, true) ~= nil))
    if entry.object.Visible then
        if entry.separator then assert(entry.separator.Visible == not firstVisible) end
        firstVisible = false
    end
end
search.Text = "not-a-control"; assert(section._wrapper.Visible == false)
search.Text = ""; assert(section._wrapper.Visible == true)
window:SetProfile("Test profile")
local hits = 0
local keybind = section:Keybind({ Flag = "key", Default = Enum.KeyCode.F, Callback = function() hits = hits + 1 end })
input.InputBegan:Fire({ KeyCode = Enum.KeyCode.F }, false); assert(hits == 1)
keybind:Set(Enum.KeyCode.G)
input.InputBegan:Fire({ KeyCode = Enum.KeyCode.F }, false); assert(hits == 1)
input.InputBegan:Fire({ KeyCode = Enum.KeyCode.G }, false); assert(hits == 2)
input.InputBegan:Fire({ KeyCode = Enum.KeyCode.RightShift }, false); assert(window.Gui.Enabled == false)
input.InputBegan:Fire({ KeyCode = Enum.KeyCode.RightShift }, false); assert(window.Gui.Enabled == true)
window:Destroy(); window:Destroy()
input.InputBegan:Fire({ KeyCode = Enum.KeyCode.G }, false); assert(hits == 2)
assert(window.Gui._destroyed and window.Blur._destroyed and window._blurGlass._destroyed and externalBlur.Enabled and not externalBlur._destroyed)
runService.RenderStepped:Fire()
local lime = Color3.fromRGB(191, 255, 0)
local noBlurWindow = Library:CreateWindow({ Blur = false, SearchCollapsed = true, Accent = lime })
assert(noBlurWindow.Blur == nil and noBlurWindow._blurGlass == nil)
local noBlurTab = noBlurWindow:CreateTab({ Name = "Color test" })
assert(noBlurTab._navIcon.ImageColor3 == lime)
local collapsedSearch, collapsedButton
for _, object in ipairs(instances) do
    if object.Name == "SearchInput" then collapsedSearch = object end
    if object.Name == "SearchButton" then collapsedButton = object end
end
assert(collapsedSearch and not collapsedSearch.Visible)
collapsedButton.MouseButton1Click:Fire(); assert(collapsedSearch.Visible and collapsedSearch._focused)
collapsedSearch.Text = "test"
collapsedButton.MouseButton1Click:Fire(); assert(not collapsedSearch.Visible and collapsedSearch.Text == "")
noBlurWindow:Destroy()
local zeroBlurWindow = Library:CreateWindow({ BlurIntensity = 0 })
assert(zeroBlurWindow.Blur == nil)
zeroBlurWindow:Destroy()
-- Run the actual example with mocked HttpGet/loadstring, catching regressions
-- in its API usage as well as in the standalone module.
game.HttpGet = function(_, url)
    assert(url:find("/src/neverlose.lua", 1, true))
    return "mock-library-source"
end
local exampleLibrary
loadstring = function(source)
    assert(source == "mock-library-source")
    return function()
        exampleLibrary = assert(loadfile("src/neverlose.lua"))()
        return exampleLibrary
    end
end
assert(loadfile("examples/example.lua"))()
assert(#services.CoreGui._children >= 2)
assert(exampleLibrary.Flags.players_enabled == false and exampleLibrary.Flags.kill_effect == false)
assert(exampleLibrary.Flags.glow == true and exampleLibrary.Flags.model_shot == "Glow")
local foundExampleBox = false
for _, object in ipairs(instances) do if object.Name == "ESPBox" and not object._destroyed then foundExampleBox = true end end
assert(foundExampleBox)
print("Smoke tests passed")
