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
function typeof(value) return type(value) == "table" and value.__enum and "EnumItem" or type(value) end
Color3 = { fromRGB = function(r, g, b) return { r, g, b } end }
UDim = { new = function(a, b) return { Scale = a, Offset = b } end }
UDim2 = {
    new = function(a, b, c, d) return { X = UDim.new(a, b), Y = UDim.new(c, d) } end,
    fromOffset = function(x, y) return UDim2.new(0, x, 0, y) end,
    fromScale = function(x, y) return UDim2.new(x, 0, y, 0) end,
}
Vector2 = { new = function(x, y) return { X = x, Y = y } end }
function math.clamp(n, low, high) return math.max(low, math.min(high, n)) end
function table.find(t, value) for i, v in ipairs(t) do if v == value then return i end end end
function warn(message) io.stderr:write(message .. "\n") end

local methods = {}
function methods:IsA(class)
    return self._class == class or (class == "GuiObject" and (self._class == "Frame" or self._class == "ScrollingFrame" or self._class == "TextButton" or self._class == "TextLabel" or self._class == "TextBox"))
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
local eventNames = { InputBegan = true, InputChanged = true, InputEnded = true, MouseButton1Click = true, FocusLost = true }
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
Instance = { new = function(class)
    return setmetatable({ _class = class, _children = {}, _signals = {}, _events = {},
        _props = { Enabled = true, AbsoluteContentSize = { Y = 0 }, AbsolutePosition = { X = 0 }, AbsoluteSize = { X = 100 } } }, instanceMeta)
end }
local input = Instance.new("UserInputService")
local camera = Instance.new("Camera")
camera.ViewportSize = { X = 1920, Y = 1080 }
workspace = Instance.new("Workspace")
workspace.CurrentCamera = camera
local services = { Players = { LocalPlayer = {} }, UserInputService = input, CoreGui = Instance.new("CoreGui") }
game = { GetService = function(_, name) assert(services[name], name); return services[name] end }

local Library = assert(loadfile("src/neverlose.lua"))()
local window = Library:CreateWindow({ Title = "Test" })
local tab = window:CreateTab({ Name = "Main", Category = "GENERAL" })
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
dropdown:Set("invalid"); assert(dropdown:Get() == "B")
dropdown:Refresh({ "C", "D" }, "C"); assert(dropdown:Get() == "C")
dropdown:Refresh({ "E" }); assert(dropdown:Get() == nil)
local textbox = section:Textbox({ Flag = "text", Default = "abc" })
textbox:Set(42); assert(textbox:Get() == "42" and window.Flags.text == "42")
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
assert(window.Gui._destroyed)
print("Smoke tests passed")
