--[[
    mock_roblox.lua — minimal Roblox API mock for exercising
    neverlose_ui_lite.lua under a plain Lua runtime (fengari).

    Provides: Instance tree, Enum, Color3, UDim2/UDim/Vector2/Vector3/CFrame,
    TweenService, RunService, UserInputService, HttpService (JSON), Players,
    Lighting, task, typeof, executor file IO (in-memory) and signals.
]]

--// Signals ---------------------------------------------------------------

local Signal = {}
Signal.__index = Signal

function Signal.new(name)
    return setmetatable({ _name = name or "signal", _handlers = {} }, Signal)
end

function Signal:Connect(fn)
    assert(type(fn) == "function", "Signal:Connect expects a function")
    local handlers = self._handlers
    local disconnected = false
    local conn = {}
    function conn.Disconnect()
        if disconnected then return end
        disconnected = true
        for i, h in ipairs(handlers) do
            if h == fn then
                table.remove(handlers, i)
                break
            end
        end
    end
    table.insert(handlers, fn)
    return conn
end

function Signal:Wait()
    return nil
end

function Signal:Fire(...)
    local snapshot = {}
    for i, h in ipairs(self._handlers) do
        snapshot[i] = h
    end
    for _, h in ipairs(snapshot) do
        h(...)
    end
end

--// Class hierarchy -------------------------------------------------------

local CLASS_PARENT = {
    Instance = false,
    GuiObject = "Instance",
    Frame = "GuiObject",
    TextLabel = "GuiObject",
    TextButton = "GuiObject",
    TextBox = "GuiObject",
    ImageLabel = "GuiObject",
    ImageButton = "GuiObject",
    ScrollingFrame = "GuiObject",
    ViewportFrame = "GuiObject",
    LayerCollector = "Instance",
    ScreenGui = "LayerCollector",
    UIComponent = "Instance",
    UICorner = "UIComponent",
    UIStroke = "UIComponent",
    UIPadding = "UIComponent",
    UIListLayout = "UIComponent",
    UIGridLayout = "UIComponent",
    UIScale = "UIComponent",
    UIGradient = "UIComponent",
    Camera = "Instance",
    Folder = "Instance",
    Model = "Instance",
    Map = "Instance",
    PVInstance = "Instance",
    BasePart = "PVInstance",
    Part = "BasePart",
    SpawnLocation = "BasePart",
    Effect = "Instance",
    BlurEffect = "Effect",
    Player = "Instance",
    Workspace = "Instance",
}

local EVENTS = {
    MouseButton1Click = true,
    MouseButton2Click = true,
    MouseEnter = true,
    MouseLeave = true,
    MouseButton1Down = true,
    MouseButton1Up = true,
    InputBegan = true,
    InputChanged = true,
    InputEnded = true,
    FocusLost = true,
    FocusGained = true,
    Activated = true,
    AncestryChanged = true,
    CharacterAdded = true,
    PlayerRemoving = true,
    ChildAdded = true,
    ChildRemoved = true,
    DescendantRemoving = true,
    Destroying = true,
}

local VIEW_W, VIEW_H = 1920, 1080

--// Basic value types ----------------------------------------------------

UDim = {}
function UDim.new(scale, offset)
    return { Scale = scale or 0, Offset = offset or 0 }
end

UDim2 = {}
function UDim2.new(xs, xo, ys, yo)
    return {
        X = { Scale = xs or 0, Offset = xo or 0 },
        Y = { Scale = ys or 0, Offset = yo or 0 },
        __udim2 = true,
    }
end
function UDim2.fromOffset(x, y)
    return UDim2.new(0, x, 0, y)
end
function UDim2.fromScale(x, y)
    return UDim2.new(x, 0, y, 0)
end

Vector2 = {}
function Vector2.new(x, y)
    return { X = x or 0, Y = y or 0, __vector2 = true }
end

Vector3 = {}
setmetatable(Vector3, {
    __call = function(_, x, y, z)
        return Vector3.new(x, y, z)
    end,
})
function Vector3.new(x, y, z)
    return setmetatable({
        X = x or 0, Y = y or 0, Z = z or 0,
        __vector3 = true,
    }, {
        __add = function(a, b)
            return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
        end,
        __sub = function(a, b)
            return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
        end,
    })
end

CFrame = {}
function CFrame.lookAt(pos, _target)
    return { Position = pos, __cframe = true }
end

local Color3MT = {}
Color3MT.__index = {
    ToHSV = function(self)
        local r, g, b = self.R, self.G, self.B
        local max = math.max(r, g, b)
        local min = math.min(r, g, b)
        local d = max - min
        local h = 0
        if d > 0 then
            if max == r then
                h = ((g - b) / d) % 6
            elseif max == g then
                h = (b - r) / d + 2
            else
                h = (r - g) / d + 4
            end
            h = h / 6
            if h < 0 then h = h + 1 end
        end
        local s = 0
        if max > 0 then s = d / max end
        return h, s, max
    end,
}

Color3 = {}
function Color3.fromRGB(r, g, b)
    return setmetatable({
        R = (r or 0) / 255,
        G = (g or 0) / 255,
        B = (b or 0) / 255,
        __color = true,
    }, Color3MT)
end
function Color3.fromHSV(h, s, v)
    local i = math.floor(h * 6) % 6
    local f = h * 6 - math.floor(h * 6)
    local p = v * (1 - s)
    local q = v * (1 - f * s)
    local t = v * (1 - (1 - f) * s)
    local r, g, b
    if i == 0 then r, g, b = v, t, p
    elseif i == 1 then r, g, b = q, v, p
    elseif i == 2 then r, g, b = p, v, t
    elseif i == 3 then r, g, b = p, q, v
    elseif i == 4 then r, g, b = t, p, v
    else r, g, b = v, p, q end
    return setmetatable({
        R = r, G = g, B = b,
        __color = true,
    }, Color3MT)
end

Enum = setmetatable({}, {
    __index = function(t, k)
        local e = setmetatable({}, {
            __index = function(t2, k2)
                local item = setmetatable({
                    Name = k2,
                    EnumType = k,
                    __enum = true,
                }, {
                    __tostring = function(i)
                        return "Enum." .. i.EnumType .. "." .. i.Name
                    end,
                })
                rawset(t2, k2, item)
                return item
            end,
        })
        rawset(t, k, e)
        return e
    end,
})

TweenInfo = {
    new = function(...)
        return { ... }
    end,
}

ColorSequence = {
    new = function(...)
        return { __colorsequence = true, ... }
    end,
}
ColorSequenceKeypoint = {
    new = function(time, color)
        return { Time = time, Color = color }
    end,
}
NumberSequence = {
    new = function(...)
        return { __numbersequence = true, ... }
    end,
}
NumberSequenceKeypoint = {
    new = function(time, value)
        return { Time = time, Value = value }
    end,
}

--// Instances -------------------------------------------------------------

local InstanceMT = {}
local INSTANCE_METHODS
local captureCounter = 0

local function isInstance(v)
    return type(v) == "table" and getmetatable(v) == InstanceMT
end

local function absRect(inst)
    local cls = rawget(inst, "_className")
    if cls == "ScreenGui" then
        return 0, 0, VIEW_W, VIEW_H
    end
    local parent = rawget(inst, "_parent")
    local px, py, pw, ph
    if not parent or not isInstance(parent) or rawget(parent, "_className") == "ScreenGui" then
        px, py, pw, ph = 0, 0, VIEW_W, VIEW_H
    else
        px, py, pw, ph = absRect(parent)
    end
    local props = rawget(inst, "_props")
    local size = props.Size
    local w, h = 0, 0
    if size then
        w = size.X.Scale * pw + size.X.Offset
        h = size.Y.Scale * ph + size.Y.Offset
    end
    local pos = props.Position or { X = { Scale = 0, Offset = 0 }, Y = { Scale = 0, Offset = 0 } }
    local anc = props.AnchorPoint or { X = 0, Y = 0 }
    local x = px + pos.X.Scale * pw + pos.X.Offset - anc.X * w
    local y = py + pos.Y.Scale * ph + pos.Y.Offset - anc.Y * h
    return x, y, w, h
end

local function setParent(inst, newParent)
    local old = rawget(inst, "_parent")
    if old == newParent then return end
    if old and isInstance(old) then
        local kids = rawget(old, "_children")
        for i, c in ipairs(kids) do
            if c == inst then
                table.remove(kids, i)
                break
            end
        end
    end
    rawset(inst, "_parent", newParent)
    if newParent and isInstance(newParent) then
        table.insert(rawget(newParent, "_children"), inst)
    end
end

local function newInst(className, parent)
    local inst = setmetatable({
        _className = className,
        _props = { Name = className },
        _children = {},
        _events = {},
        _attrs = {},
        _parent = nil,
    }, InstanceMT)
    if parent then
        setParent(inst, parent)
    end
    return inst
end

local function cloneInst(self)
    local c = newInst(rawget(self, "_className"))
    for k, v in pairs(rawget(self, "_props")) do
        rawget(c, "_props")[k] = v
    end
    for _, ch in ipairs(rawget(self, "_children")) do
        setParent(cloneInst(ch), c)
    end
    return c
end

local function destroyInst(self)
    if rawget(self, "_destroyed") then return end
    rawset(self, "_destroyed", true)
    local snapshot = {}
    for i, ch in ipairs(rawget(self, "_children")) do
        snapshot[i] = ch
    end
    for _, ch in ipairs(snapshot) do
        destroyInst(ch)
    end
    setParent(self, nil)
end

INSTANCE_METHODS = {
    IsA = function(self, cls)
        local c = rawget(self, "_className")
        while c do
            if c == cls then return true end
            c = CLASS_PARENT[c]
            if c == false then c = nil end
        end
        return false
    end,
    GetChildren = function(self)
        local out = {}
        for i, ch in ipairs(rawget(self, "_children")) do
            out[i] = ch
        end
        return out
    end,
    GetDescendants = function(self)
        local out = {}
        local function walk(inst)
            for _, ch in ipairs(rawget(inst, "_children")) do
                table.insert(out, ch)
                walk(ch)
            end
        end
        walk(self)
        return out
    end,
    FindFirstChild = function(self, name)
        for _, ch in ipairs(rawget(self, "_children")) do
            if rawget(ch, "_props").Name == name then
                return ch
            end
        end
        return nil
    end,
    FindFirstChildOfClass = function(self, cls)
        for _, ch in ipairs(rawget(self, "_children")) do
            if rawget(ch, "_className") == cls then
                return ch
            end
        end
        return nil
    end,
    WaitForChild = function(self, name)
        local f = INSTANCE_METHODS.FindFirstChild(self, name)
        if f then return f end
        error("WaitForChild timeout: '" .. tostring(name) .. "'", 2)
    end,
    Clone = function(self)
        return cloneInst(self)
    end,
    Destroy = function(self)
        destroyInst(self)
    end,
    IsDescendantOf = function(self, other)
        local p = rawget(self, "_parent")
        while p do
            if p == other then return true end
            p = isInstance(p) and rawget(p, "_parent") or nil
        end
        return false
    end,
    GetPropertyChangedSignal = function(_self, prop)
        return Signal.new("changed:" .. tostring(prop))
    end,
    SetAttribute = function(self, key, value)
        rawget(self, "_attrs")[key] = value
    end,
    GetAttribute = function(self, key)
        return rawget(self, "_attrs")[key]
    end,
    IsFocused = function(_self)
        return false
    end,
    Capture = function(_self)
        captureCounter = captureCounter + 1
        return "mockcapture://" .. captureCounter
    end,
    GetBoundingBox = function(_self)
        return { Position = Vector3.new(0, 0, 0), __cframe = true },
            Vector3.new(10, 10, 10)
    end,
    GetScale = function(_self)
        return 1
    end,
}

InstanceMT.__index = function(t, k)
    local m = INSTANCE_METHODS[k]
    if m ~= nil then return m end
    if k == "Parent" then return rawget(t, "_parent") end
    if k == "ClassName" then return rawget(t, "_className") end
    local props = rawget(t, "_props")
    local v = props[k]
    if v ~= nil then return v end
    if k == "AbsoluteSize" then
        local _, _, w, h = absRect(t)
        return Vector2.new(w, h)
    end
    if k == "AbsolutePosition" then
        local x, y = absRect(t)
        return Vector2.new(x, y)
    end
    -- Roblox defaults for commonly-read properties
    if k == "Visible" then return true end
    if k == "Rotation" then return 0 end
    if k == "BackgroundTransparency" then return 0 end
    if k == "Text" then return "" end
    if k == "Image" then return "" end
    if EVENTS[k] then
        local evs = rawget(t, "_events")
        local s = evs[k]
        if not s then
            s = Signal.new(k)
            evs[k] = s
        end
        return s
    end
    return nil
end

InstanceMT.__newindex = function(t, k, v)
    if k == "Parent" then
        setParent(t, v)
        return
    end
    rawget(t, "_props")[k] = v
end

Instance = {
    new = function(className, parent)
        return newInst(className, parent)
    end,
}

--// typeof ----------------------------------------------------------------

function typeof(v)
    local t = type(v)
    if t ~= "table" then
        return t
    end
    if isInstance(v) then return "Instance" end
    if v.__color then return "Color3" end
    if v.__enum then return "EnumItem" end
    if v.__udim2 then return "UDim2" end
    if v.__vector2 then return "Vector2" end
    if v.__vector3 then return "Vector3" end
    if v.__cframe then return "CFrame" end
    return "table"
end

--// Services --------------------------------------------------------------

local localPlayer = newInst("Player")
local playerGui = newInst("ScreenGui")
rawget(playerGui, "_props").Name = "PlayerGui"
setParent(playerGui, localPlayer)

local players = {
    LocalPlayer = localPlayer,
    PlayerRemoving = Signal.new("PlayerRemoving"),
}

local runService = {
    RenderStepped = Signal.new("RenderStepped"),
    Heartbeat = Signal.new("Heartbeat"),
    Stepped = Signal.new("Stepped"),
}

local uis = {
    InputBegan = Signal.new("InputBegan"),
    InputChanged = Signal.new("InputChanged"),
    InputEnded = Signal.new("InputEnded"),
    IsKeyDown = function(_self, _key)
        return false
    end,
    GetMouseLocation = function(_self)
        return Vector2.new(0, 0)
    end,
}

local tweenService = {
    Create = function(_self, inst, _info, props)
        return {
            Play = function(_t)
                for k, v in pairs(props) do
                    pcall(function()
                        inst[k] = v
                    end)
                end
            end,
            Cancel = function(_t) end,
            Pause = function(_t) end,
        }
    end,
}

--// JSON ------------------------------------------------------------------

local function jsonEscape(s)
    s = s:gsub("\\", "\\\\")
    s = s:gsub('"', '\\"')
    s = s:gsub("\n", "\\n")
    s = s:gsub("\r", "\\r")
    s = s:gsub("\t", "\\t")
    return s
end

local function jsonEncode(v)
    local t = type(v)
    if v == nil then
        return "null"
    end
    if t == "number" then
        if v ~= v or v == math.huge or v == -math.huge then
            error("cannot encode non-finite number")
        end
        if math.type and math.type(v) == "integer" then
            return tostring(v)
        end
        if v == math.floor(v) and math.abs(v) < 1e14 then
            return string.format("%d", v)
        end
        return string.format("%.14g", v)
    end
    if t == "string" then
        return '"' .. jsonEscape(v) .. '"'
    end
    if t == "boolean" then
        return v and "true" or "false"
    end
    if t == "table" then
        local n = #v
        local isArray = true
        local count = 0
        for k in pairs(v) do
            count = count + 1
            if type(k) ~= "number" or k < 1 or k > n or k % 1 ~= 0 then
                isArray = false
            end
        end
        if count ~= n then
            isArray = false
        end
        if isArray then
            local parts = {}
            for i = 1, n do
                parts[i] = jsonEncode(v[i])
            end
            return "[" .. table.concat(parts, ",") .. "]"
        end
        local parts = {}
        for k, val in pairs(v) do
            if type(k) == "string" and val ~= nil then
                table.insert(parts, '"' .. jsonEscape(k) .. '":' .. jsonEncode(val))
            end
        end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    error("cannot encode type " .. t)
end

local function jsonDecode(s)
    local i = 1
    local len = #s

    local function skipWs()
        while i <= len do
            local c = s:sub(i, i)
            if c == " " or c == "\t" or c == "\n" or c == "\r" then
                i = i + 1
            else
                break
            end
        end
    end

    local parseValue

    local function parseString()
        local buf = {}
        i = i + 1 -- skip opening quote
        while i <= len do
            local c = s:sub(i, i)
            if c == '"' then
                i = i + 1
                return table.concat(buf)
            elseif c == "\\" then
                local n = s:sub(i + 1, i + 1)
                if n == "n" then table.insert(buf, "\n")
                elseif n == "t" then table.insert(buf, "\t")
                elseif n == "r" then table.insert(buf, "\r")
                elseif n == '"' then table.insert(buf, '"')
                elseif n == "\\" then table.insert(buf, "\\")
                elseif n == "u" then
                    local hex = s:sub(i + 2, i + 5)
                    local cp = tonumber(hex, 16) or 63
                    if cp < 128 then
                        table.insert(buf, string.char(cp))
                    else
                        table.insert(buf, "?")
                    end
                    i = i + 4
                else
                    table.insert(buf, n)
                end
                i = i + 2
            else
                table.insert(buf, c)
                i = i + 1
            end
        end
        error("unterminated string at " .. i)
    end

    local function parseNumber()
        local numStr = s:match("^%-?%d+%.?%d*", i)
        if not numStr then
            error("bad number at " .. i)
        end
        i = i + #numStr
        return tonumber(numStr)
    end

    local function parseArray()
        local out = {}
        i = i + 1
        skipWs()
        if s:sub(i, i) == "]" then
            i = i + 1
            return out
        end
        while true do
            skipWs()
            local v = parseValue()
            table.insert(out, v)
            skipWs()
            local c = s:sub(i, i)
            if c == "," then
                i = i + 1
            elseif c == "]" then
                i = i + 1
                return out
            else
                error("expected , or ] at " .. i)
            end
        end
    end

    local function parseObject()
        local out = {}
        i = i + 1
        skipWs()
        if s:sub(i, i) == "}" then
            i = i + 1
            return out
        end
        while true do
            skipWs()
            if s:sub(i, i) ~= '"' then
                error("expected string key at " .. i)
            end
            local k = parseString()
            skipWs()
            if s:sub(i, i) ~= ":" then
                error("expected : at " .. i)
            end
            i = i + 1
            skipWs()
            out[k] = parseValue()
            skipWs()
            local c = s:sub(i, i)
            if c == "," then
                i = i + 1
            elseif c == "}" then
                i = i + 1
                return out
            else
                error("expected , or } at " .. i)
            end
        end
    end

    parseValue = function()
        skipWs()
        local c = s:sub(i, i)
        if c == '"' then
            return parseString()
        elseif c == "{" then
            return parseObject()
        elseif c == "[" then
            return parseArray()
        elseif c == "t" and s:sub(i, i + 3) == "true" then
            i = i + 4
            return true
        elseif c == "f" and s:sub(i, i + 4) == "false" then
            i = i + 5
            return false
        elseif c == "n" and s:sub(i, i + 3) == "null" then
            i = i + 4
            return nil
        else
            return parseNumber()
        end
    end

    local v = parseValue()
    return v
end

local httpService = {
    JSONEncode = function(_self, v)
        return jsonEncode(v)
    end,
    JSONDecode = function(_self, s)
        return jsonDecode(s)
    end,
    GenerateGUID = function(_self)
        return "00000000-0000-0000-0000-000000000000"
    end,
}

--// Lighting / workspace --------------------------------------------------

local lighting = newInst("Lighting")

local workspace = newInst("Workspace")
rawget(workspace, "_props").CurrentCamera = {
    ViewportSize = Vector2.new(VIEW_W, VIEW_H),
    FieldOfView = 70,
}

--// Game / services -------------------------------------------------------

local serviceMap = {
    Players = players,
    RunService = runService,
    UserInputService = uis,
    TweenService = tweenService,
    HttpService = httpService,
    Lighting = lighting,
    Workspace = workspace,
    WorkspaceService = workspace,
}

game = {
    GetService = function(_self, name)
        local s = serviceMap[name]
        if not s then
            error("unknown service: " .. tostring(name), 2)
        end
        return s
    end,
    FindService = function(_self, name)
        return serviceMap[name]
    end,
    Workspace = workspace,
}

workspace.Parent = nil

--// task ------------------------------------------------------------------

task = {
    _queue = {},
}

function task.spawn(fn, ...)
    local co = coroutine.create(fn)
    local ok, err = coroutine.resume(co, ...)
    if not ok then
        error(err, 0)
    end
    local guard = 0
    while coroutine.status(co) ~= "dead" do
        guard = guard + 1
        if guard > 1000 then
            error("task.spawn: coroutine did not finish", 0)
        end
        local ok2, err2 = coroutine.resume(co)
        if not ok2 then
            error(err2, 0)
        end
    end
end

function task.delay(_n, fn, ...)
    table.insert(task._queue, { fn = fn, args = { ... } })
end

function task.wait(n)
    return n or 0
end

function task.defer(fn, ...)
    task.spawn(fn, ...)
end

function task.runQueue()
    local q = task._queue
    task._queue = {}
    for _, item in ipairs(q) do
        item.fn(table.unpack(item.args))
    end
end

--// Executor file IO (in-memory) -----------------------------------------

local fsFiles = {}
local fsFolders = {}

function makefolder(path)
    fsFolders[path] = true
end

function isfolder(path)
    return fsFolders[path] == true
end

function writefile(path, content)
    fsFiles[path] = content
end

function readfile(path)
    local v = fsFiles[path]
    if v == nil then
        error("readfile: '" .. path .. "' does not exist")
    end
    return v
end

function isfile(path)
    return fsFiles[path] ~= nil
end

function delfile(path)
    if fsFiles[path] == nil then
        error("delfile: '" .. path .. "' does not exist")
    end
    fsFiles[path] = nil
end

function listfiles(path)
    local out = {}
    local prefix = path .. "/"
    for k in pairs(fsFiles) do
        if k:sub(1, #prefix) == prefix then
            table.insert(out, k)
        end
    end
    table.sort(out)
    return out
end

function appendfile(path, content)
    fsFiles[path] = (fsFiles[path] or "") .. content
end

--// Misc globals ----------------------------------------------------------

function identifyexecutor()
    return "MockExecutor", "mock"
end

function setclipboard(text)
    _G.__clipboard = text
end

function gethui()
    error("gethui should not be called in the mock")
end

_G.__mockSignal = Signal
_G.__mockInstanceNew = newInst
_G.__mockPlayerGui = playerGui
_G.__mockRunService = runService
_G.__mockUis = uis
_G.__mockTask = task
_G.__mockFs = { files = fsFiles }
