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
CFrame = { fromMatrix = function(pos, x, y, z) return { Position = pos, XVector = x, YVector = y, ZVector = z } end }
TweenInfo = { new = function(...) return { ... } end }
function math.clamp(n, low, high) return math.max(low, math.min(high, n)) end
function table.find(t, value) for i, v in ipairs(t) do if v == value then return i end end end
function warn(message) io.stderr:write(message .. "\n") end

local methods = {}
function methods:IsA(class)
    return self._class == class or (class == "GuiObject" and (self._class == "Frame" or self._class == "ScrollingFrame" or self._class == "TextButton" or self._class == "TextLabel" or self._class == "TextBox" or self._class == "ImageLabel"))
end
function methods:GetChildren() return self._children end
function methods:FindFirstChildOfClass(class)
    for _, child in ipairs(self._children) do if child:IsA(class) then return child end end
end
function methods:GetPropertyChangedSignal(name)
    self._signals[name] = self._signals[name] or signal()
    return self._signals[name]
end
function methods:Destroy() self._destroyed = true end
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
local section = tab:CreateSection({ Name = "Controls", Side = "Right" })
local calls = 0
local toggle = section:Toggle({ Flag = "t", Default = true, Callback = function(v) calls = calls + 1; assert(v == false) end })
assert(toggle:Get() == true and window.Flags.t == true and calls == 0)
toggle:Set(false)
assert(toggle:Get() == false and Library.Flags.t == false and calls == 1)
toggle:Set(true, true)
assert(calls == 1)
local slider = section:Slider({ Flag = "s", Min = 0, Max = 10, Step = 2, Default = 5 })
assert(slider:Get() == 6)
slider:Set(50); assert(slider:Get() == 10)
slider:Set(-5); assert(slider:Get() == 0)
local dropdown = section:Dropdown({ Flag = "d", Items = { "A", "B" }, Default = "B" })
assert(dropdown:Get() == "B")
local trigger
for _, object in ipairs(instances) do if object.Name == "DropdownButton" then trigger = object end end
assert(trigger)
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
for _, entry in ipairs(section._entries) do assert(entry.object.Visible == (entry.name == "Tint")) end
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
local noBlurWindow = Library:CreateWindow({ Blur = false })
assert(noBlurWindow.Blur == nil and noBlurWindow._blurGlass == nil)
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
loadstring = function(source)
    assert(source == "mock-library-source")
    return assert(loadfile("src/neverlose.lua"))
end
assert(loadfile("examples/example.lua"))()
assert(#services.CoreGui._children >= 2)
print("Smoke tests passed")
