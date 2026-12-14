--[[
    Neverlose UI v2 — Roblox Adaptation (theme-locked)

    A ScreenGui UI library modelled on the Neverlose v2 interface.
    Every colour is driven by the active theme; swap themes at runtime
    with SetTheme() or register custom screenshots for the theme browser.

    Credits: original UI concept by Neverlose (neverlose.gg).

    Usage:
        local NL = loadstring(game:HttpGet("<raw url>"))()
        local win = NL.CreateWindow({ Title = "Neverlose", Size = UDim2.fromOffset(760, 480) })
        local tab = win:CreateTab("Combat")
        local left, right = tab:CreateLeft(), tab:CreateRight()

        local g = left:Add("Toggle", { Text = "Enable", Value = false, Callback = print })
        g:Child("Slider", { Text = "FOV", Min = 1, Max = 180, Value = 90, Callback = print })

        right:Add("Keybind", { Text = "Menu", Value = Enum.KeyCode.RightShift, Callback = function() end })

        NL.SetTheme("Rose")
        NL.RegisterScreenshot("Rose", "rbxassetid://000000")
        local saved = NL.GetConfig()
        NL.SetConfig(saved)

    Widgets: Button, Toggle, Switch, Slider, Dropdown, Combobox, MultiBox,
             ColorPicker, Textbox, TextBox, TextArea, Label, LabelHeading,
             Keybind, Hotkey, List, TextList, Progress, ButtonRow, ColorList,
             ThemeList, Line, Spacer
]]

--// Services -----------------------------------------------------------

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer

local PlayerGui
do
    if type(gethui) == "function" then
        local ok, hui = pcall(gethui)
        if ok and hui then
            PlayerGui = hui
        end
    end
    if not PlayerGui then
        PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
    end
end

--// Small helpers -------------------------------------------------------

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function round(v, step)
    step = step or 1
    return math.floor(v / step + 0.5) * step
end

local function tw(inst, props, dur, style, dir)
    local info = TweenInfo.new(
        dur or 0.2,
        style or Enum.EasingStyle.Quad,
        dir or Enum.EasingDirection.Out
    )
    local t = TweenService:Create(inst, info, props)
    t:Play()
    return t
end

local function new(className, props)
    local inst = Instance.new(className)
    local parent
    if props then
        for k, v in pairs(props) do
            if k == "Parent" then
                parent = v
            else
                inst[k] = v
            end
        end
    end
    if parent then
        inst.Parent = parent
    end
    return inst
end

local function addCorner(inst, radius)
    return new("UICorner", {
        CornerRadius = UDim.new(0, radius or 6),
        Parent = inst,
    })
end

local function addStroke(inst, color, thickness, transparency)
    return new("UIStroke", {
        Color = color,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        Parent = inst,
    })
end

local function addPad(inst, t, b, l, r)
    return new("UIPadding", {
        PaddingTop = UDim.new(0, t or 0),
        PaddingBottom = UDim.new(0, b or 0),
        PaddingLeft = UDim.new(0, l or 0),
        PaddingRight = UDim.new(0, r or 0),
        Parent = inst,
    })
end

local function isColor3(v)
    if type(typeof) == "function" then
        return typeof(v) == "Color3"
    end
    return type(v) == "table" and v.R ~= nil and v.G ~= nil and v.B ~= nil
end

local function isEnumItem(v)
    if type(typeof) == "function" then
        return typeof(v) == "EnumItem"
    end
    return type(v) == "table" and v.EnumType ~= nil and v.Name ~= nil
end

local function packValue(v)
    if isColor3(v) then
        return { __type = "Color3", r = v.R, g = v.G, b = v.B }
    end
    if isEnumItem(v) then
        return { __type = "Enum", enum = tostring(v.EnumType), name = v.Name }
    end
    if type(v) == "table" then
        local out = {}
        for i, item in ipairs(v) do
            out[i] = packValue(item)
        end
        return out
    end
    return v
end

local function unpackValue(v)
    if type(v) == "table" then
        if v.__type == "Color3" then
            return Color3.fromRGB(v.r or 0, v.g or 0, v.b or 0)
        end
        if v.__type == "Enum" then
            local ok, enum = pcall(function()
                return Enum[v.enum][v.name]
            end)
            if ok then
                return enum
            end
            return nil
        end
        local out = {}
        for i, item in ipairs(v) do
            out[i] = unpackValue(item)
        end
        return out
    end
    return v
end

--// NLDX namespace ------------------------------------------------------

local NLDX = {
    Version = "2.0.0",
    Theme = nil,
    ThemeName = "Neverlose",
    AccentOverride = nil,
    Configs = {},
    DebugLog = {},
    ScreenshotCache = {},
    AllWidgets = {},
    Window = nil,
    OnThemeChanged = {},
}

local function log(msg)
    local entry = string.format("[%s] %s", os.date("%H:%M:%S"), tostring(msg))
    table.insert(NLDX.DebugLog, entry)
    if #NLDX.DebugLog > 250 then
        table.remove(NLDX.DebugLog, 1)
    end
    local win = NLDX.Window
    if win and win.DebugList and type(win.DebugList.SetValue) == "function" then
        pcall(function()
            win.DebugList:SetValue(NLDX.DebugLog)
        end)
    end
    print("[NLDX] " .. tostring(msg))
end

NLDX.log = log

--// Theme data ----------------------------------------------------------

local THEMES = {
    {
        Name = "Neverlose",
        Category = "Default",
        Accent = Color3.fromRGB(88, 133, 255),
        Background = Color3.fromRGB(17, 17, 22),
        Panel = Color3.fromRGB(26, 26, 34),
        Stroke = Color3.fromRGB(55, 55, 70),
        Text = Color3.fromRGB(240, 240, 245),
        SubText = Color3.fromRGB(145, 145, 160),
        Hover = Color3.fromRGB(38, 38, 50),
        Header = Color3.fromRGB(22, 22, 28),
    },
    {
        Name = "Rose",
        Category = "Pastel",
        Accent = Color3.fromRGB(255, 95, 131),
        Background = Color3.fromRGB(24, 17, 21),
        Panel = Color3.fromRGB(34, 24, 29),
        Stroke = Color3.fromRGB(74, 50, 60),
        Text = Color3.fromRGB(245, 238, 241),
        SubText = Color3.fromRGB(170, 145, 155),
        Hover = Color3.fromRGB(48, 33, 40),
        Header = Color3.fromRGB(29, 20, 25),
    },
    {
        Name = "Cyan",
        Category = "Neon",
        Accent = Color3.fromRGB(80, 220, 255),
        Background = Color3.fromRGB(14, 20, 24),
        Panel = Color3.fromRGB(20, 29, 34),
        Stroke = Color3.fromRGB(44, 64, 74),
        Text = Color3.fromRGB(232, 246, 250),
        SubText = Color3.fromRGB(130, 160, 170),
        Hover = Color3.fromRGB(30, 44, 52),
        Header = Color3.fromRGB(17, 25, 30),
    },
    {
        Name = "Orange",
        Category = "Warm",
        Accent = Color3.fromRGB(255, 160, 60),
        Background = Color3.fromRGB(24, 19, 14),
        Panel = Color3.fromRGB(34, 27, 20),
        Stroke = Color3.fromRGB(74, 60, 42),
        Text = Color3.fromRGB(248, 242, 234),
        SubText = Color3.fromRGB(175, 160, 140),
        Hover = Color3.fromRGB(48, 39, 28),
        Header = Color3.fromRGB(29, 23, 17),
    },
    {
        Name = "Green",
        Category = "Cool",
        Accent = Color3.fromRGB(96, 220, 130),
        Background = Color3.fromRGB(15, 22, 17),
        Panel = Color3.fromRGB(21, 32, 25),
        Stroke = Color3.fromRGB(46, 70, 54),
        Text = Color3.fromRGB(234, 246, 238),
        SubText = Color3.fromRGB(140, 170, 150),
        Hover = Color3.fromRGB(31, 47, 37),
        Header = Color3.fromRGB(18, 27, 21),
    },
}

local themeBindings = {}

local function getRoleColor(role, owner)
    if role == "Accent" then
        if owner and owner.AccentOverride then
            return owner.AccentOverride
        end
        if NLDX.AccentOverride then
            return NLDX.AccentOverride
        end
    end
    local theme = NLDX.Theme
    if theme then
        return theme[role]
    end
    return nil
end

NLDX.GetRoleColor = getRoleColor

local function bindTheme(inst, prop, role, owner)
    local binding = {
        Inst = inst,
        Prop = prop,
        Role = role,
        Owner = owner,
    }
    table.insert(themeBindings, binding)
    local color = getRoleColor(role, owner)
    if color ~= nil then
        pcall(function()
            inst[prop] = color
        end)
    end
    return binding
end

NLDX.BindTheme = bindTheme

local function pruneBindings()
    local alive = {}
    for _, b in ipairs(themeBindings) do
        local ok, parent = pcall(function()
            return b.Inst.Parent
        end)
        if ok and parent ~= nil then
            table.insert(alive, b)
        end
    end
    themeBindings = alive
end

function NLDX.SetTheme(name, silent)
    local theme
    for _, t in ipairs(THEMES) do
        if t.Name == name then
            theme = t
            break
        end
    end
    if not theme then
        log("SetTheme: unknown theme '" .. tostring(name) .. "'")
        return false
    end

    pruneBindings()
    NLDX.Theme = theme
    NLDX.ThemeName = theme.Name

    for _, b in ipairs(themeBindings) do
        local color = getRoleColor(b.Role, b.Owner)
        if color ~= nil then
            pcall(function()
                tw(b.Inst, { [b.Prop] = color }, 0.4)
            end)
        end
    end

    for _, cb in ipairs(NLDX.OnThemeChanged) do
        pcall(cb, theme)
    end

    if not silent then
        log("Theme set to '" .. theme.Name .. "'")
    end
    return true
end

function NLDX.GetThemes()
    local names = {}
    for _, t in ipairs(THEMES) do
        table.insert(names, t.Name)
    end
    return names
end

function NLDX.GetThemeData(name)
    for _, t in ipairs(THEMES) do
        if t.Name == name then
            return t
        end
    end
    return nil
end

function NLDX.OnTheme(cb)
    if type(cb) == "function" then
        table.insert(NLDX.OnThemeChanged, cb)
    end
end

function NLDX.SetAccent(color)
    NLDX.AccentOverride = color
    pruneBindings()
    for _, b in ipairs(themeBindings) do
        if b.Role == "Accent" then
            local c = getRoleColor("Accent", b.Owner)
            if c ~= nil then
                pcall(function()
                    tw(b.Inst, { [b.Prop] = c }, 0.3)
                end)
            end
        end
    end
    if color then
        log("Accent override applied")
    else
        log("Accent override cleared")
    end
end

-- Re-applies theme colours to every binding owned by one widget; used by
-- widget-level accent overrides (w:SetAccent).
function NLDX.RefreshOwner(owner)
    pruneBindings()
    for _, b in ipairs(themeBindings) do
        if b.Owner == owner then
            local color = getRoleColor(b.Role, b.Owner)
            if color ~= nil then
                pcall(function()
                    tw(b.Inst, { [b.Prop] = color }, 0.3)
                end)
            end
        end
    end
end

--// Config system -------------------------------------------------------

local CONFIG_DIR = "NeverloseUI_Configs"

local function ensureConfigDir()
    if type(makefolder) == "function" then
        pcall(makefolder, CONFIG_DIR)
    end
end

local function configPath(name)
    return CONFIG_DIR .. "/" .. name .. ".json"
end

function NLDX.ListConfigs()
    ensureConfigDir()
    local out = {}
    if type(listfiles) == "function" then
        local ok, files = pcall(listfiles, CONFIG_DIR)
        if ok and type(files) == "table" then
            for _, f in ipairs(files) do
                local base = f:match("([^/\\]+)$") or f
                local name = base:gsub("%.json$", "")
                if name ~= "" then
                    table.insert(out, name)
                end
            end
        end
    end
    table.sort(out)
    return out
end

function NLDX.SaveConfig(name, data)
    if not name or name == "" then
        log("SaveConfig: missing name")
        return false
    end
    ensureConfigDir()
    data = data or {}
    if NLDX.Window and type(NLDX.Window.Serialize) == "function" then
        local ok, serialized = pcall(function()
            return NLDX.Window:Serialize()
        end)
        if ok and type(serialized) == "table" then
            data = serialized
        end
    end
    data.Theme = NLDX.ThemeName
    data.Version = NLDX.Version
    local ok, json = pcall(function()
        return HttpService:JSONEncode(data)
    end)
    if not ok then
        log("SaveConfig: encode failed - " .. tostring(json))
        return false
    end
    if type(writefile) ~= "function" then
        log("SaveConfig: writefile unavailable")
        return false
    end
    local wok, err = pcall(writefile, configPath(name), json)
    if not wok then
        log("SaveConfig: write failed - " .. tostring(err))
        return false
    end
    log("Saved config '" .. name .. "'")
    return true
end

function NLDX.LoadConfig(name)
    if type(readfile) ~= "function" then
        log("LoadConfig: readfile unavailable")
        return nil
    end
    local path = configPath(name)
    if type(isfile) == "function" then
        local iok, exists = pcall(isfile, path)
        if iok and not exists then
            return nil
        end
    end
    local ok, raw = pcall(readfile, path)
    if not ok then
        log("LoadConfig: read failed for '" .. tostring(name) .. "'")
        return nil
    end
    local dok, data = pcall(function()
        return HttpService:JSONDecode(raw)
    end)
    if not dok or type(data) ~= "table" then
        log("LoadConfig: decode failed for '" .. tostring(name) .. "'")
        return nil
    end
    log("Loaded config '" .. name .. "'")
    return data
end

function NLDX.DeleteConfig(name)
    if type(delfile) ~= "function" then
        log("DeleteConfig: delfile unavailable")
        return false
    end
    local ok, err = pcall(delfile, configPath(name))
    if not ok then
        log("DeleteConfig: failed - " .. tostring(err))
        return false
    end
    log("Deleted config '" .. name .. "'")
    return true
end

function NLDX.RenameConfig(oldName, newName)
    if not oldName or not newName or oldName == "" or newName == "" then
        log("RenameConfig: missing names")
        return false
    end
    local data = NLDX.LoadConfig(oldName)
    if not data then
        return false
    end
    if not NLDX.SaveConfig(newName, data) then
        return false
    end
    NLDX.DeleteConfig(oldName)
    log("Renamed config '" .. oldName .. "' -> '" .. newName .. "'")
    return true
end

function NLDX.GetConfig()
    if NLDX.Window and type(NLDX.Window.Serialize) == "function" then
        local ok, data = pcall(function()
            return NLDX.Window:Serialize()
        end)
        if ok and type(data) == "table" then
            data.Theme = NLDX.ThemeName
            return data
        end
    end
    return { Theme = NLDX.ThemeName }
end

function NLDX.SetConfig(data)
    if type(data) ~= "table" then
        log("SetConfig: expected table")
        return false
    end
    if data.Theme then
        NLDX.SetTheme(data.Theme, true)
    end
    if NLDX.Window and type(NLDX.Window.Apply) == "function" then
        local ok, err = pcall(function()
            NLDX.Window:Apply(data)
        end)
        if not ok then
            log("SetConfig: apply failed - " .. tostring(err))
            return false
        end
    end
    log("Config applied")
    return true
end

--// Screenshot system ---------------------------------------------------

function NLDX.RegisterScreenshot(name, image)
    if not name or image == nil then
        log("RegisterScreenshot: missing name/image")
        return false
    end
    NLDX.ScreenshotCache[name] = image
    log("Screenshot registered for '" .. name .. "'")
    local win = NLDX.Window
    if win and type(win.RefreshThemeCards) == "function" then
        pcall(function()
            win:RefreshThemeCards()
        end)
    end
    return true
end

function NLDX.GetScreenshot(name)
    return NLDX.ScreenshotCache[name]
end

-- Captures a thumbnail of an object:
--   * Model / Map  -> rendered through a ViewportFrame camera framing its bounding box
--   * ScreenGui / GuiObject -> contents cloned into a ViewportFrame sized to the object
-- Returns the captured image content, or nil when capture is unavailable.
local function themeThumbScreenshot(object, width, height)
    if object == nil then
        return nil
    end
    width = width or 480
    height = height or 270

    local ok, result = pcall(function()
        if object:IsA("Model") or object:IsA("Map") then
            local vp = new("ViewportFrame", {
                Size = UDim2.fromOffset(width, height),
                BackgroundColor3 = Color3.fromRGB(15, 15, 20),
                BackgroundTransparency = 0,
                Parent = PlayerGui,
            })
            local cam = new("Camera", { Parent = vp })
            vp.CurrentCamera = cam

            local clone = object:Clone()
            local cf, size = clone:GetBoundingBox()
            local maxDim = math.max(size.X, size.Y, size.Z, 1)
            local dist = maxDim * 1.6
            local look = cf.Position + Vector3.new(dist * 0.6, dist * 0.45, dist * 0.6)
            cam.CFrame = CFrame.lookAt(look, cf.Position)
            cam.FieldOfView = 45

            local holder = new("Folder", { Parent = workspace })
            clone.Parent = holder

            RunService.RenderStepped:Wait()

            local img = nil
            if type(vp.Capture) == "function" then
                img = vp:Capture()
            end

            pcall(function()
                holder:Destroy()
            end)
            pcall(function()
                vp:Destroy()
            end)
            return img
        elseif object:IsA("ScreenGui") or object:IsA("GuiObject") then
            local vp = new("ViewportFrame", {
                Size = UDim2.fromOffset(width, height),
                BackgroundColor3 = Color3.fromRGB(15, 15, 20),
                BackgroundTransparency = 0,
                Parent = PlayerGui,
            })

            local holder = new("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Parent = vp,
            })

            if object:IsA("ScreenGui") then
                for _, child in ipairs(object:GetChildren()) do
                    if child:IsA("GuiObject") then
                        pcall(function()
                            child:Clone().Parent = holder
                        end)
                    end
                end
            else
                pcall(function()
                    object:Clone().Parent = holder
                end)
            end

            RunService.RenderStepped:Wait()

            local img = nil
            if type(vp.Capture) == "function" then
                img = vp:Capture()
            end

            pcall(function()
                vp:Destroy()
            end)
            return img
        end
        return nil
    end)

    if not ok then
        log("themeThumbScreenshot failed - " .. tostring(result))
        return nil
    end
    return result
end

NLDX.ThemeThumbScreenshot = themeThumbScreenshot

-- Builds a small ScreenGui mock of the UI in a theme's colours, used as
-- the source object for the theme browser screenshot popup.
local function buildThemePreview(theme)
    local sg = new("ScreenGui", {
        Name = "NLPreview_" .. theme.Name,
        ResetOnSpawn = false,
    })

    local bg = new("Frame", {
        Size = UDim2.fromOffset(340, 210),
        BackgroundColor3 = theme.Background,
        Parent = sg,
    })
    addCorner(bg, 8)
    addStroke(bg, theme.Stroke, 1, 0)

    local header = new("Frame", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundColor3 = theme.Header,
        Parent = bg,
    })
    addCorner(header, 8)
    new("Frame", {
        Size = UDim2.new(1, 0, 0, 8),
        Position = UDim2.new(0, 0, 1, -8),
        BackgroundColor3 = theme.Header,
        Parent = header,
    })
    new("TextLabel", {
        Size = UDim2.new(1, -60, 1, 0),
        Position = UDim2.new(0, 12, 0, 0),
        BackgroundTransparency = 1,
        Text = "Neverlose — " .. theme.Name,
        TextColor3 = theme.Text,
        TextSize = 14,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = header,
    })
    new("Frame", {
        Size = UDim2.new(0, 46, 0, 3),
        Position = UDim2.new(0, 12, 1, -3),
        BackgroundColor3 = theme.Accent,
        Parent = header,
    })

    local body = new("Frame", {
        Size = UDim2.new(1, -20, 1, -50),
        Position = UDim2.new(0, 10, 0, 42),
        BackgroundTransparency = 1,
        Parent = bg,
    })
    local layout = new("UIListLayout", {
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = body,
    })

    local function row(order, label, accentBar)
        local f = new("Frame", {
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundColor3 = theme.Panel,
            LayoutOrder = order,
            Parent = body,
        })
        addCorner(f, 6)
        addStroke(f, theme.Stroke, 1, 0.4)
        new("TextLabel", {
            Size = UDim2.new(1, -24, 1, 0),
            Position = UDim2.new(0, 12, 0, 0),
            BackgroundTransparency = 1,
            Text = label,
            TextColor3 = theme.Text,
            TextSize = 13,
            Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = f,
        })
        if accentBar then
            new("Frame", {
                Size = UDim2.new(0, 34, 0, 14),
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -10, 0.5, 0),
                BackgroundColor3 = theme.Accent,
                Parent = f,
            })
        end
        return f
    end

    row(1, "Enable aimbot", true)

    local sliderRow = row(2, "Field of view", false)
    new("Frame", {
        Size = UDim2.new(1, -24, 0, 4),
        Position = UDim2.new(0, 12, 1, -10),
        BackgroundColor3 = theme.Stroke,
        Parent = sliderRow,
    })
    new("Frame", {
        Size = UDim2.new(0.55, 0, 0, 4),
        Position = UDim2.new(0, 12, 1, -10),
        BackgroundColor3 = theme.Accent,
        Parent = sliderRow,
    })

    row(3, "Menu key: RightShift", false)

    pcall(function()
        layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            -- keep static preview sizing
        end)
    end)

    return sg
end

for _, t in ipairs(THEMES) do
    local ok, preview = pcall(buildThemePreview, t)
    if ok then
        t.preview = preview
    else
        log("Preview build failed for '" .. t.Name .. "' - " .. tostring(preview))
    end
end

-- Initial theme
NLDX.SetTheme("Neverlose", true)

--// Widget core ---------------------------------------------------------

local FACTORIES = {}

local createWidget -- forward declaration (used by Child())

-- Row background transparency before any Disabled dimming (WeakKeyed so we
-- never store custom fields on Roblox instances).
local rowBaseTrans = setmetatable({}, { __mode = "k" })

local function makeShell(column, opts, height, asButton)
    local w = {}
    w.Connections = {}

    -- Available already during the factory (finalizeWidget re-defines it).
    function w:Connect(signal, fn)
        local c = signal:Connect(fn)
        table.insert(self.Connections, c)
        return c
    end

    w.Frame = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = column.Scroll,
    })

    local rowProps
    if asButton then
        rowProps = {
            Size = UDim2.new(1, 0, 0, height or 34),
            BackgroundColor3 = getRoleColor("Panel"),
            Text = "",
            AutoButtonColor = false,
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            Parent = w.Frame,
        }
    else
        rowProps = {
            Size = UDim2.new(1, 0, 0, height or 34),
            BackgroundColor3 = getRoleColor("Panel"),
            Parent = w.Frame,
        }
    end

    w.Row = new(asButton and "TextButton" or "Frame", rowProps)
    rowBaseTrans[w.Row] = w.Row.BackgroundTransparency
    addCorner(w.Row, 6)
    w.RowStroke = addStroke(w.Row, getRoleColor("Stroke"), 1, 0.5)
    bindTheme(w.Row, "BackgroundColor3", "Panel")
    bindTheme(w.RowStroke, "Color", "Stroke")
    return w
end

local function makeLabel(parent, text, props)
    local p = {
        BackgroundTransparency = 1,
        Text = text or "",
        TextColor3 = getRoleColor("Text"),
        TextSize = 13,
        Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = parent,
    }
    local role = "Text"
    if props then
        for k, v in pairs(props) do
            if k == "TextRole" then
                role = v
            else
                p[k] = v
            end
        end
    end
    local l = new("TextLabel", p)
    bindTheme(l, "TextColor3", role)
    return l
end

local function finalizeWidget(w)
    w.Connections = w.Connections or {}
    w.Children = w.Children or {}

    function w:Connect(signal, fn)
        local c = signal:Connect(fn)
        table.insert(self.Connections, c)
        return c
    end

    function w:SetVisible(b)
        if self.Frame then
            self.Frame.Visible = b ~= false
        end
    end

    function w:Hide()
        self:SetVisible(false)
    end

    function w:Show()
        self:SetVisible(true)
    end

    function w:SetDisabled(b)
        self.Disabled = b and true or false
        local row = self.Row
        if row then
            pcall(function()
                row.Interactable = not self.Disabled
            end)
            local base = rowBaseTrans[row] or 0
            row.BackgroundTransparency = self.Disabled and math.min(1, base + 0.35) or base
            if self.NameLabel then
                self.NameLabel.TextTransparency = self.Disabled and 0.55 or 0
            end
        end
    end

    function w:SetName(name)
        self.Options.Text = name
        if self.NameLabel then
            self.NameLabel.Text = name
        end
    end

    function w:GetName()
        if self.Options and self.Options.Text then
            return self.Options.Text
        end
        if self.NameLabel then
            return self.NameLabel.Text
        end
        return self.Type or "Widget"
    end

    function w:SetAccent(color)
        self.AccentOverride = color
        NLDX.RefreshOwner(self)
    end

    function w:ResetPosition()
        -- overridden by widgets with floating popups (ColorPicker, Dropdown...)
    end

    if w.SetValue == nil then
        function w:SetValue()
            -- overridden by value widgets
        end
    end

    if w.GetValue == nil then
        function w:GetValue()
            return nil
        end
    end

    function w:Destroy()
        for _, fn in ipairs(self.OnDestroy or {}) do
            pcall(fn)
        end
        self.OnDestroy = {}
        for _, c in ipairs(self.Connections) do
            pcall(function()
                c:Disconnect()
            end)
        end
        self.Connections = {}
        if self.Column then
            for i, item in ipairs(self.Column.Widgets) do
                if item == self then
                    table.remove(self.Column.Widgets, i)
                    break
                end
            end
        end
        for i, item in ipairs(NLDX.AllWidgets) do
            if item == self then
                table.remove(NLDX.AllWidgets, i)
                break
            end
        end
        if self.Frame then
            pcall(function()
                self.Frame:Destroy()
            end)
        end
    end

    -- Toggle/Switch children are shown only while enabled.
    if (w.Type == "Toggle" or w.Type == "Switch") and w.SetValue then
        local rawSet = w.SetValue
        w.SetValue = function(self, v, silent)
            rawSet(self, v, silent)
            if self.ChildFrame then
                self.ChildFrame.Visible = (v == true)
            end
        end
    end

    function w:Child(typeName, opts)
        if not self.ChildFrame then
            self.ChildFrame = new("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Visible = true,
                Parent = self.Frame,
            })
            addPad(self.ChildFrame, 4, 2, 16, 0)
            self.ChildLayout = new("UIListLayout", {
                Padding = UDim.new(0, 6),
                SortOrder = Enum.SortOrder.LayoutOrder,
                Parent = self.ChildFrame,
            })
            self.ChildWidgets = {}
            if (self.Type == "Toggle" or self.Type == "Switch") then
                self.ChildFrame.Visible = (self.Value == true)
            end
        end

        local proxy = {
            Side = self.Side,
            Tab = self.Tab,
            Scroll = self.ChildFrame,
            Layout = self.ChildLayout,
            Widgets = self.ChildWidgets,
            IsChild = true,
        }
        return createWidget(proxy, typeName, opts, self)
    end

    function w:MoveTo(side)
        local tab = self.Tab
        if not tab then
            log("MoveTo: widget has no tab")
            return false
        end
        local target = (side == "Right") and tab.Right or tab.Left
        if not target or target == self.Column then
            return false
        end
        local col = self.Column
        for i, item in ipairs(col.Widgets) do
            if item == self then
                table.remove(col.Widgets, i)
                break
            end
        end
        table.insert(target.Widgets, self)
        self.Column = target
        self.Side = target.Side
        if self.Frame then
            self.Frame.LayoutOrder = #target.Widgets
            self.Frame.Parent = target.Scroll
        end
        log("Moved '" .. self:GetName() .. "' to " .. tostring(side))
        return true
    end

    return w
end

createWidget = function(column, typeName, opts, parentWidget)
    opts = opts or {}
    local factory = FACTORIES[typeName]
    if not factory then
        log("Unknown widget type '" .. tostring(typeName) .. "'")
        return nil
    end

    local ok, w = pcall(factory, column, opts, parentWidget)
    if not ok then
        log("Factory '" .. tostring(typeName) .. "' failed - " .. tostring(w))
        return nil
    end
    if type(w) ~= "table" then
        log("Factory '" .. tostring(typeName) .. "' returned nothing")
        return nil
    end

    w.Type = typeName
    w.Options = opts
    w.Column = column
    w.Tab = column.Tab
    w.Side = column.Side
    w.ParentWidget = parentWidget
    w.NameLabel = w.NameLabel or nil

    -- Stable id for config serialisation (creation order is deterministic).
    if column.Tab then
        local tab = column.Tab
        tab._serial = (tab._serial or 0) + 1
        local n = tab._serial
        if parentWidget and parentWidget.SerialId then
            w.SerialId = parentWidget.SerialId .. "/" .. typeName .. "#" .. n
        else
            w.SerialId = string.format(
                "%s/%s/%s#%d",
                tostring(tab.Name),
                typeName,
                tostring(opts.Text or ""),
                n
            )
        end
    end

    if w.Frame then
        w.Frame.LayoutOrder = opts.Order or (#column.Widgets + 1)
    end

    finalizeWidget(w)

    table.insert(column.Widgets, w)
    if parentWidget then
        table.insert(parentWidget.Children, w)
    end
    table.insert(NLDX.AllWidgets, w)

    if opts.Visible == false then
        w:SetVisible(false)
    end
    if opts.Disabled then
        w:SetDisabled(true)
    end
    return w
end

local function createColumn(parent, side, tab)
    local scroll = new("ScrollingFrame", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = getRoleColor("Stroke"),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        BorderSizePixel = 0,
        Parent = parent,
    })
    bindTheme(scroll, "ScrollBarImageColor3", "Stroke")

    local layout = new("UIListLayout", {
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = scroll,
    })

    local column = {
        Scroll = scroll,
        Layout = layout,
        Side = side,
        Tab = tab,
        Widgets = {},
    }

    function column:Add(typeName, opts)
        return createWidget(self, typeName, opts)
    end

    return column
end

--// Factories: basic ----------------------------------------------------

FACTORIES.Button = function(column, opts)
    local w = makeShell(column, opts, 34, true)

    w.NameLabel = makeLabel(w.Row, opts.Text or "Button", {
        Size = UDim2.new(1, -24, 1, 0),
        Position = UDim2.new(0, 12, 0, 0),
        TextColor3 = getRoleColor("Text"),
        Parent = w.Row,
    })

    local hovering = false
    w:Connect(w.Row.MouseEnter, function()
        if w.Disabled then return end
        hovering = true
        tw(w.Row, { BackgroundColor3 = getRoleColor("Hover") }, 0.15)
    end)
    w:Connect(w.Row.MouseLeave, function()
        hovering = false
        tw(w.Row, { BackgroundColor3 = getRoleColor("Panel") }, 0.15)
    end)
    w:Connect(w.Row.MouseButton1Click, function()
        if w.Disabled then return end
        if opts.Callback then
            pcall(opts.Callback)
        end
    end)

    function w:Trigger()
        if not self.Disabled and opts.Callback then
            pcall(opts.Callback)
        end
    end

    w.HasValue = false
    return w
end

FACTORIES.Toggle = function(column, opts)
    local w = makeShell(column, opts, 34, true)
    w.HasValue = true
    w.Value = opts.Value == true

    w.NameLabel = makeLabel(w.Row, opts.Text or "Toggle", {
        Size = UDim2.new(1, -74, 1, 0),
        Position = UDim2.new(0, 12, 0, 0),
        Parent = w.Row,
    })

    local pill = new("Frame", {
        Size = UDim2.fromOffset(40, 20),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        BackgroundColor3 = w.Value and getRoleColor("Accent") or getRoleColor("Stroke"),
        Parent = w.Row,
    })
    addCorner(pill, 10)
    bindTheme(pill, "BackgroundColor3", w.Value and "Accent" or "Stroke", w)

    local knob = new("Frame", {
        Size = UDim2.fromOffset(14, 14),
        Position = w.Value and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3),
        BackgroundColor3 = Color3.fromRGB(245, 245, 248),
        Parent = pill,
    })
    addCorner(knob, 7)

    local function paint()
        local role = w.Value and "Accent" or "Stroke"
        local color = getRoleColor(role, w)
        tw(pill, { BackgroundColor3 = color }, 0.18)
        tw(knob, { Position = w.Value and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3) }, 0.18)
        -- keep binding in sync with the current state
        for _, b in ipairs(themeBindings) do
            if b.Inst == pill then
                b.Role = role
                b.Owner = w
            end
        end
    end

    function w:SetValue(v, silent)
        v = v == true
        if self.Value == v then return end
        self.Value = v
        paint()
        if not silent and opts.Callback then
            pcall(opts.Callback, v)
        end
    end

    function w:GetValue()
        return self.Value
    end

    w:Connect(w.Row.MouseButton1Click, function()
        if w.Disabled then return end
        w:SetValue(not w.Value)
    end)

    if w.Value and opts.Callback and opts.FireInitial then
        pcall(opts.Callback, true)
    end
    return w
end

FACTORIES.Switch = function(column, opts)
    local w = makeShell(column, opts, 34, true)
    w.HasValue = true
    w.Value = opts.Value == true

    w.NameLabel = makeLabel(w.Row, opts.Text or "Switch", {
        Size = UDim2.new(1, -86, 1, 0),
        Position = UDim2.new(0, 12, 0, 0),
        Parent = w.Row,
    })

    local pill = new("Frame", {
        Size = UDim2.fromOffset(52, 22),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        BackgroundColor3 = w.Value and getRoleColor("Accent") or getRoleColor("Stroke"),
        Parent = w.Row,
    })
    addCorner(pill, 11)
    bindTheme(pill, "BackgroundColor3", w.Value and "Accent" or "Stroke", w)

    local state = makeLabel(pill, w.Value and "ON" or "OFF", {
        Size = UDim2.new(1, -20, 1, 0),
        Position = UDim2.new(0, 6, 0, 0),
        TextSize = 9,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = pill,
    })

    local knob = new("Frame", {
        Size = UDim2.fromOffset(16, 16),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = w.Value and UDim2.new(1, -3, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
        BackgroundColor3 = Color3.fromRGB(245, 245, 248),
        Parent = pill,
    })
    addCorner(knob, 8)

    local function paint()
        local role = w.Value and "Accent" or "Stroke"
        tw(pill, { BackgroundColor3 = getRoleColor(role, w) }, 0.18)
        tw(knob, {
            Position = w.Value and UDim2.new(1, -3, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
        }, 0.18)
        state.Text = w.Value and "ON" or "OFF"
        for _, b in ipairs(themeBindings) do
            if b.Inst == pill then
                b.Role = role
                b.Owner = w
            end
        end
    end

    function w:SetValue(v, silent)
        v = v == true
        if self.Value == v then return end
        self.Value = v
        paint()
        if not silent and opts.Callback then
            pcall(opts.Callback, v)
        end
    end

    function w:GetValue()
        return self.Value
    end

    w:Connect(w.Row.MouseButton1Click, function()
        if w.Disabled then return end
        w:SetValue(not w.Value)
    end)

    return w
end

FACTORIES.Slider = function(column, opts)
    local minV = opts.Min or 0
    local maxV = opts.Max or 100
    if maxV < minV then minV, maxV = maxV, minV end
    local step = opts.Step or 1
    local decimals = step >= 1 and 0 or (step >= 0.1 and 1 or (step >= 0.01 and 2 or 3))
    local suffix = opts.Suffix or ""

    local w = makeShell(column, opts, 44, false)
    w.HasValue = true
    w.Value = opts.Value or minV
    if w.Value < minV then w.Value = minV end
    if w.Value > maxV then w.Value = maxV end

    w.NameLabel = makeLabel(w.Row, opts.Text or "Slider", {
        Size = UDim2.new(1, -80, 0, 18),
        Position = UDim2.new(0, 12, 0, 6),
        Parent = w.Row,
    })

    local valueLabel = makeLabel(w.Row, "", {
        Size = UDim2.fromOffset(70, 18),
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -12, 0, 6),
        TextXAlignment = Enum.TextXAlignment.Right,
        TextRole = "Accent",
        TextColor3 = getRoleColor("Accent"),
        Font = Enum.Font.GothamBold,
        Parent = w.Row,
    })
    bindTheme(valueLabel, "TextColor3", "Accent")

    local track = new("Frame", {
        Size = UDim2.new(1, -24, 0, 5),
        Position = UDim2.new(0, 12, 0, 30),
        BackgroundColor3 = getRoleColor("Stroke"),
        Parent = w.Row,
    })
    addCorner(track, 3)
    bindTheme(track, "BackgroundColor3", "Stroke")

    local fill = new("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = getRoleColor("Accent", w),
        Parent = track,
    })
    addCorner(fill, 3)
    bindTheme(fill, "BackgroundColor3", "Accent", w)

    local knob = new("Frame", {
        Size = UDim2.fromOffset(12, 12),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        BackgroundColor3 = Color3.fromRGB(245, 245, 248),
        Parent = track,
    })
    addCorner(knob, 6)

    local function fmt(v)
        return string.format("%." .. decimals .. "f", v) .. suffix
    end

    local function repaint()
        local ratio = (maxV > minV) and ((w.Value - minV) / (maxV - minV)) or 0
        ratio = clamp(ratio, 0, 1)
        fill.Size = UDim2.new(ratio, 0, 1, 0)
        knob.Position = UDim2.new(ratio, 0, 0.5, 0)
        valueLabel.Text = fmt(w.Value)
    end

    function w:SetValue(v, silent)
        v = tonumber(v) or minV
        v = round((v - minV) / step) * step + minV
        v = clamp(v, minV, maxV)
        v = tonumber(string.format("%." .. decimals .. "f", v)) or v
        if self.Value == v then
            repaint()
            return
        end
        self.Value = v
        repaint()
        if not silent and opts.Callback then
            pcall(opts.Callback, v)
        end
    end

    function w:GetValue()
        return self.Value
    end

    local dragging = false
    local function updateFromX(x)
        local abs = track.AbsolutePosition.X
        local sx = math.max(track.AbsoluteSize.X, 1)
        local ratio = clamp((x - abs) / sx, 0, 1)
        w:SetValue(minV + ratio * (maxV - minV))
    end

    w:Connect(w.Row.InputBegan, function(input)
        if w.Disabled then return end
        local t = input.UserInputType
        if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
            dragging = true
            updateFromX(input.Position.X)
        end
    end)
    w:Connect(UserInputService.InputChanged, function(input)
        if not dragging then return end
        local t = input.UserInputType
        if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch then
            updateFromX(input.Position.X)
        end
    end)
    w:Connect(UserInputService.InputEnded, function(input)
        local t = input.UserInputType
        if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    repaint()
    return w
end

FACTORIES.Label = function(column, opts)
    local w = makeShell(column, opts, opts.Height or 26, false)
    w.Row.BackgroundTransparency = 1
    w.RowStroke.Enabled = false

    w.NameLabel = makeLabel(w.Row, opts.Text or "Label", {
        Size = UDim2.new(1, -20, 1, 0),
        Position = UDim2.new(0, 10, 0, 0),
        TextWrapped = true,
        TextRole = opts.TextRole or "SubText",
        TextColor3 = getRoleColor(opts.TextRole or "SubText"),
        Parent = w.Row,
    })
    w.HasValue = false
    return w
end

FACTORIES.LabelHeading = function(column, opts)
    local w = makeShell(column, opts, 30, false)
    w.Row.BackgroundTransparency = 1
    w.RowStroke.Enabled = false

    local bar = new("Frame", {
        Size = UDim2.fromOffset(3, 14),
        Position = UDim2.new(0, 2, 0.5, -7),
        BackgroundColor3 = getRoleColor("Accent"),
        Parent = w.Row,
    })
    addCorner(bar, 2)
    bindTheme(bar, "BackgroundColor3", "Accent")

    w.NameLabel = makeLabel(w.Row, opts.Text or "Section", {
        Size = UDim2.new(1, -16, 1, 0),
        Position = UDim2.new(0, 14, 0, 0),
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        Parent = w.Row,
    })
    w.HasValue = false
    return w
end

FACTORIES.Line = function(column, opts)
    local w = makeShell(column, opts, 9, false)
    w.Row.BackgroundTransparency = 1
    w.RowStroke.Enabled = false

    local line = new("Frame", {
        Size = UDim2.new(1, -8, 0, 1),
        Position = UDim2.new(0, 4, 0.5, 0),
        BackgroundColor3 = getRoleColor("Stroke"),
        Parent = w.Row,
    })
    bindTheme(line, "BackgroundColor3", "Stroke")
    w.HasValue = false
    return w
end

FACTORIES.Spacer = function(column, opts)
    local w = makeShell(column, opts, opts.Height or 12, false)
    w.Row.BackgroundTransparency = 1
    w.RowStroke.Enabled = false
    w.HasValue = false
    return w
end

FACTORIES.Progress = function(column, opts)
    local w = makeShell(column, opts, 42, false)
    w.HasValue = true
    local v = tonumber(opts.Value) or 0
    if v > 1 then v = v / 100 end
    w.Value = clamp(v, 0, 1)

    w.NameLabel = makeLabel(w.Row, opts.Text or "Progress", {
        Size = UDim2.new(1, -60, 0, 16),
        Position = UDim2.new(0, 12, 0, 6),
        Parent = w.Row,
    })

    local pctLabel = makeLabel(w.Row, "", {
        Size = UDim2.fromOffset(50, 16),
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -12, 0, 6),
        TextXAlignment = Enum.TextXAlignment.Right,
        Font = Enum.Font.GothamBold,
        TextColor3 = getRoleColor("Accent"),
        Parent = w.Row,
    })
    bindTheme(pctLabel, "TextColor3", "Accent")

    local track = new("Frame", {
        Size = UDim2.new(1, -24, 0, 8),
        Position = UDim2.new(0, 12, 0, 26),
        BackgroundColor3 = getRoleColor("Stroke"),
        Parent = w.Row,
    })
    addCorner(track, 4)
    bindTheme(track, "BackgroundColor3", "Stroke")

    local fill = new("Frame", {
        Size = UDim2.new(w.Value, 0, 1, 0),
        BackgroundColor3 = getRoleColor("Accent", w),
        Parent = track,
    })
    addCorner(fill, 4)
    bindTheme(fill, "BackgroundColor3", "Accent", w)

    local function repaint()
        fill.Size = UDim2.new(w.Value, 0, 1, 0)
        pctLabel.Text = math.floor(w.Value * 100 + 0.5) .. "%"
    end

    function w:SetValue(val, silent)
        val = tonumber(val) or 0
        if val > 1 then val = val / 100 end
        val = clamp(val, 0, 1)
        self.Value = val
        repaint()
        if not silent and opts.Callback then
            pcall(opts.Callback, val)
        end
    end

    function w:GetValue()
        return self.Value
    end

    repaint()
    return w
end

--// Popup helper --------------------------------------------------------
-- Popups live in the window overlay; clicking the scrim (or Escape)
-- closes the active popup through the window's ActivePopup slot.

local function makePopup(w)
    local win = (w.Tab and w.Tab.Window) or NLDX.Window
    if not win or not win.Overlay then
        return nil
    end

    local pop = new("Frame", {
        Size = UDim2.fromOffset(160, 160),
        BackgroundColor3 = getRoleColor("Panel"),
        Visible = false,
        ZIndex = 60,
        Parent = win.Overlay,
    })
    addCorner(pop, 8)
    local st = addStroke(pop, getRoleColor("Stroke"), 1, 0.2)
    bindTheme(pop, "BackgroundColor3", "Panel")
    bindTheme(st, "Color", "Stroke")

    local closed = true

    local api = {}
    api.Frame = pop

    function api.Close()
        if closed then return end
        closed = true
        pop.Visible = false
        if win.ActivePopup and win.ActivePopup.Pop == pop then
            win.ActivePopup = nil
            win.Overlay.Visible = false
        end
    end

    function api.Open(anchor, width, height)
        if not anchor then return end
        if win.ActivePopup then
            win.ActivePopup.Close()
        end
        closed = false

        width = width or math.max(anchor.AbsoluteSize.X, 120)
        height = height or 160
        pop.Size = UDim2.fromOffset(width, height)

        local ap = anchor.AbsolutePosition
        local asz = anchor.AbsoluteSize
        local op = win.Overlay.AbsolutePosition
        local osz = win.Overlay.AbsoluteSize

        local x = clamp(ap.X - op.X, 4, math.max(4, osz.X - width - 4))
        local y = ap.Y - op.Y + asz.Y + 6
        if y + height > osz.Y - 4 then
            y = math.max(4, ap.Y - op.Y - height - 6)
        end
        pop.Position = UDim2.fromOffset(x, y)

        win.Overlay.Visible = true
        pop.Visible = true
        win.ActivePopup = { Pop = pop, Close = api.Close }
    end

    return api
end

--// Factories: dropdowns ------------------------------------------------

local function buildOptionList(pop, items, isSelected, onPick)
    local scroll = new("ScrollingFrame", {
        Size = UDim2.new(1, -8, 1, -8),
        Position = UDim2.new(0, 4, 0, 4),
        BackgroundTransparency = 1,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = getRoleColor("Stroke"),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        ZIndex = 61,
        Parent = pop,
    })
    local layout = new("UIListLayout", {
        Padding = UDim.new(0, 2),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = scroll,
    })

    for i, item in ipairs(items) do
        local selected = isSelected and isSelected(item) or false
        local btn = new("TextButton", {
            Size = UDim2.new(1, -4, 0, 26),
            BackgroundColor3 = selected and getRoleColor("Accent") or getRoleColor("Panel"),
            Text = tostring(item),
            TextColor3 = getRoleColor("Text"),
            TextSize = 13,
            Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Left,
            AutoButtonColor = false,
            LayoutOrder = i,
            ZIndex = 61,
            Parent = scroll,
        })
        addCorner(btn, 4)
        new("UIPadding", {
            PaddingLeft = UDim.new(0, 8),
            Parent = btn,
        })
        bindTheme(btn, "BackgroundColor3", selected and "Accent" or "Panel")
        btn.MouseEnter:Connect(function()
            if not btn:IsDescendantOf(game) then return end
            tw(btn, { BackgroundColor3 = getRoleColor(selected and "Accent" or "Hover") }, 0.1)
        end)
        btn.MouseLeave:Connect(function()
            tw(btn, { BackgroundColor3 = getRoleColor(selected and "Accent" or "Panel") }, 0.1)
        end)
        btn.MouseButton1Click:Connect(function()
            onPick(item, i)
        end)
    end
end

FACTORIES.Dropdown = function(column, opts)
    local w = makeShell(column, opts, 34, true)
    w.HasValue = true
    w.Value = opts.Value
    local items = opts.Options or opts.Items or {}

    w.NameLabel = makeLabel(w.Row, opts.Text or "Dropdown", {
        Size = UDim2.new(1, -150, 1, 0),
        Position = UDim2.new(0, 12, 0, 0),
        Parent = w.Row,
    })

    local valueLabel = makeLabel(w.Row, "", {
        Size = UDim2.fromOffset(100, 18),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -30, 0.5, 0),
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextRole = "SubText",
        TextColor3 = getRoleColor("SubText"),
        Parent = w.Row,
    })

    local arrow = makeLabel(w.Row, "▼", {
        Size = UDim2.fromOffset(16, 18),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        TextSize = 10,
        TextRole = "SubText",
        TextColor3 = getRoleColor("SubText"),
        Parent = w.Row,
    })

    local function repaint()
        if w.Value ~= nil then
            valueLabel.Text = tostring(w.Value)
        else
            valueLabel.Text = opts.Placeholder or "—"
        end
    end

    local popup = nil

    local function ensurePopup()
        if not popup then
            popup = makePopup(w)
        else
            popup.Close()
            for _, c in ipairs(popup.Frame:GetChildren()) do
                if c:IsA("GuiObject") then
                    c:Destroy()
                end
            end
        end
        return popup
    end

    w:Connect(w.Row.MouseButton1Click, function()
        if w.Disabled then return end
        local pop = ensurePopup()
        if not pop then return end
        buildOptionList(pop.Frame, items, function(item)
            return item == w.Value
        end, function(item)
            w:SetValue(item)
            pop.Close()
        end)
        local rowH = math.min(#items * 28 + 14, 190)
        pop.Open(w.Row, math.max(w.Row.AbsoluteSize.X, 140), rowH)
    end)

    function w:SetValue(v, silent)
        self.Value = v
        repaint()
        if not silent and opts.Callback then
            pcall(opts.Callback, v)
        end
    end

    function w:GetValue()
        return self.Value
    end

    function w:SetOptions(list)
        items = list or {}
        opts.Options = items
    end

    function w:ResetPosition()
        if popup then popup.Close() end
    end

    repaint()
    return w
end

FACTORIES.Combobox = function(column, opts)
    local w = makeShell(column, opts, 34, true)
    w.HasValue = true
    w.Value = type(opts.Value) == "table" and opts.Value or {}
    local items = opts.Options or opts.Items or {}

    w.NameLabel = makeLabel(w.Row, opts.Text or "Combobox", {
        Size = UDim2.new(1, -150, 1, 0),
        Position = UDim2.new(0, 12, 0, 0),
        Parent = w.Row,
    })

    local valueLabel = makeLabel(w.Row, "", {
        Size = UDim2.fromOffset(110, 18),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -30, 0.5, 0),
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextRole = "SubText",
        TextColor3 = getRoleColor("SubText"),
        Parent = w.Row,
    })

    makeLabel(w.Row, "▼", {
        Size = UDim2.fromOffset(16, 18),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        TextSize = 10,
        TextRole = "SubText",
        TextColor3 = getRoleColor("SubText"),
        Parent = w.Row,
    })

    local function has(item)
        for _, v in ipairs(w.Value) do
            if v == item then return true end
        end
        return false
    end

    local function repaint()
        if #w.Value == 0 then
            valueLabel.Text = opts.Placeholder or "—"
        else
            local parts = {}
            for _, v in ipairs(w.Value) do
                table.insert(parts, tostring(v))
            end
            valueLabel.Text = table.concat(parts, ", ")
        end
    end

    local popup = nil

    local function ensurePopup()
        if not popup then
            popup = makePopup(w)
        else
            popup.Close()
            for _, c in ipairs(popup.Frame:GetChildren()) do
                if c:IsA("GuiObject") then
                    c:Destroy()
                end
            end
        end
        return popup
    end

    w:Connect(w.Row.MouseButton1Click, function()
        if w.Disabled then return end
        local pop = ensurePopup()
        if not pop then return end
        buildOptionList(pop.Frame, items, has, function(item)
            local out = {}
            if has(item) then
                for _, v in ipairs(w.Value) do
                    if v ~= item then table.insert(out, v) end
                end
            else
                for _, v in ipairs(w.Value) do table.insert(out, v) end
                table.insert(out, item)
            end
            w:SetValue(out)
            -- rebuild so checkmarks update
            pop.Close()
        end)
        local rowH = math.min(#items * 28 + 14, 190)
        pop.Open(w.Row, math.max(w.Row.AbsoluteSize.X, 140), rowH)
    end)

    function w:SetValue(v, silent)
        if type(v) ~= "table" then v = {} end
        self.Value = v
        repaint()
        if not silent and opts.Callback then
            pcall(opts.Callback, self.Value)
        end
    end

    function w:GetValue()
        return self.Value
    end

    function w:ResetPosition()
        if popup then popup.Close() end
    end

    repaint()
    return w
end

FACTORIES.MultiBox = function(column, opts)
    local w = makeShell(column, opts, 36, true)
    w.HasValue = true
    w.Value = type(opts.Value) == "table" and opts.Value or {}
    local items = opts.Options or opts.Items or {}

    local label = makeLabel(w.Row, opts.Text or "MultiBox", {
        Size = UDim2.new(0, math.max(90, (opts.Text and #opts.Text or 8) * 7), 1, 0),
        Position = UDim2.new(0, 12, 0, 0),
        Parent = w.Row,
    })
    w.NameLabel = label

    local chipArea = new("ScrollingFrame", {
        Size = UDim2.new(1, -140, 1, -8),
        Position = UDim2.new(0, math.max(100, (opts.Text and #opts.Text or 8) * 7 + 18), 0, 4),
        BackgroundTransparency = 1,
        ScrollBarThickness = 0,
        ScrollingDirection = Enum.ScrollingDirection.X,
        AutomaticCanvasSize = Enum.AutomaticSize.X,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Parent = w.Row,
    })
    local chipLayout = new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 4),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = chipArea,
    })

    local addBtn = new("TextButton", {
        Size = UDim2.fromOffset(46, 24),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -8, 0.5, 0),
        BackgroundColor3 = getRoleColor("Accent"),
        Text = "+ Edit",
        TextColor3 = Color3.fromRGB(245, 245, 248),
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = false,
        Parent = w.Row,
    })
    addCorner(addBtn, 5)
    bindTheme(addBtn, "BackgroundColor3", "Accent")

    local function rebuildChips()
        for _, child in ipairs(chipArea:GetChildren()) do
            if child:IsA("GuiObject") then
                child:Destroy()
            end
        end
        for i, item in ipairs(w.Value) do
            local chip = new("Frame", {
                Size = UDim2.fromOffset(10, 22),
                BackgroundColor3 = getRoleColor("Hover"),
                LayoutOrder = i,
                Parent = chipArea,
            })
            addCorner(chip, 5)
            local txt = makeLabel(chip, tostring(item), {
                Size = UDim2.new(1, -18, 1, 0),
                Position = UDim2.new(0, 7, 0, 0),
                TextSize = 11,
                Parent = chip,
            })
            local x = makeLabel(chip, "×", {
                Size = UDim2.fromOffset(14, 22),
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -2, 0, 0),
                TextSize = 12,
                Font = Enum.Font.GothamBold,
                Parent = chip,
            })
            local removeBtn = new("TextButton", {
                Size = UDim2.fromOffset(14, 22),
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -2, 0, 0),
                BackgroundTransparency = 1,
                Text = "",
                ZIndex = 3,
                Parent = chip,
            })
            removeBtn.MouseButton1Click:Connect(function()
                local out = {}
                for j, v in ipairs(w.Value) do
                    if j ~= i then table.insert(out, v) end
                end
                w:SetValue(out)
            end)
        end
        -- size chips to content
        pcall(function()
            chipArea.CanvasSize = UDim2.fromOffset(
                math.max(chipLayout.AbsoluteContentSize.X + 4, 0), 0)
        end)
    end

    local popup = nil
    local function has(item)
        for _, v in ipairs(w.Value) do
            if v == item then return true end
        end
        return false
    end

    local function openPopup()
        if not popup then
            popup = makePopup(w)
        else
            popup.Close()
            for _, c in ipairs(popup.Frame:GetChildren()) do
                if c:IsA("GuiObject") then
                    c:Destroy()
                end
            end
        end
        if not popup then return end
        buildOptionList(popup.Frame, items, has, function(item)
            local out = {}
            if has(item) then
                for _, v in ipairs(w.Value) do
                    if v ~= item then table.insert(out, v) end
                end
            else
                for _, v in ipairs(w.Value) do table.insert(out, v) end
                table.insert(out, item)
            end
            w:SetValue(out)
            popup.Close()
        end)
        local rowH = math.min(#items * 28 + 14, 190)
        popup.Open(w.Row, math.max(w.Row.AbsoluteSize.X, 140), rowH)
    end

    addBtn.MouseButton1Click:Connect(function()
        if w.Disabled then return end
        openPopup()
    end)
    w:Connect(w.Row.MouseButton1Click, function(input)
        -- clicking the row itself also opens, unless a chip button was hit
        if w.Disabled then return end
        openPopup()
    end)

    function w:SetValue(v, silent)
        if type(v) ~= "table" then v = {} end
        self.Value = v
        rebuildChips()
        if not silent and opts.Callback then
            pcall(opts.Callback, self.Value)
        end
    end

    function w:GetValue()
        return self.Value
    end

    function w:ResetPosition()
        if popup then popup.Close() end
    end

    rebuildChips()
    return w
end

--// Factories: text -----------------------------------------------------

FACTORIES.Textbox = function(column, opts)
    local w = makeShell(column, opts, 34, false)
    w.HasValue = true
    w.Value = opts.Value or ""

    local box = new("TextBox", {
        Size = UDim2.new(1, -16, 1, -8),
        Position = UDim2.new(0, 8, 0, 4),
        BackgroundColor3 = getRoleColor("Background"),
        Text = tostring(w.Value),
        PlaceholderText = opts.Placeholder or "",
        TextColor3 = getRoleColor("Text"),
        PlaceholderColor3 = getRoleColor("SubText"),
        TextSize = 13,
        Font = Enum.Font.GothamMedium,
        ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = w.Row,
    })
    addCorner(box, 5)
    local bst = addStroke(box, getRoleColor("Stroke"), 1, 0.5)
    bindTheme(box, "BackgroundColor3", "Background")
    bindTheme(box, "TextColor3", "Text")
    bindTheme(bst, "Color", "Stroke")

    w.Input = box
    w.NameLabel = nil

    w:Connect(box.FocusLost, function(enter)
        w.Value = box.Text
        if opts.Callback then
            pcall(opts.Callback, w.Value, enter)
        end
    end)

    function w:SetValue(v, silent)
        v = tostring(v or "")
        self.Value = v
        box.Text = v
        if not silent and opts.Callback then
            pcall(opts.Callback, v, false)
        end
    end

    function w:GetValue()
        return self.Value
    end

    return w
end

FACTORIES.TextBox = function(column, opts)
    local w = makeShell(column, opts, 58, false)
    w.HasValue = true
    w.Value = opts.Value or ""

    w.NameLabel = makeLabel(w.Row, opts.Text or "Text", {
        Size = UDim2.new(1, -20, 0, 16),
        Position = UDim2.new(0, 10, 0, 5),
        Parent = w.Row,
    })

    local box = new("TextBox", {
        Size = UDim2.new(1, -16, 0, 28),
        Position = UDim2.new(0, 8, 0, 24),
        BackgroundColor3 = getRoleColor("Background"),
        Text = tostring(w.Value),
        PlaceholderText = opts.Placeholder or "",
        TextColor3 = getRoleColor("Text"),
        PlaceholderColor3 = getRoleColor("SubText"),
        TextSize = 13,
        Font = Enum.Font.GothamMedium,
        ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = w.Row,
    })
    addCorner(box, 5)
    local bst = addStroke(box, getRoleColor("Stroke"), 1, 0.5)
    bindTheme(box, "BackgroundColor3", "Background")
    bindTheme(box, "TextColor3", "Text")
    bindTheme(bst, "Color", "Stroke")

    w.Input = box

    w:Connect(box.FocusLost, function(enter)
        w.Value = box.Text
        if opts.Callback then
            pcall(opts.Callback, w.Value, enter)
        end
    end)

    function w:SetValue(v, silent)
        v = tostring(v or "")
        self.Value = v
        box.Text = v
        if not silent and opts.Callback then
            pcall(opts.Callback, v, false)
        end
    end

    function w:GetValue()
        return self.Value
    end

    return w
end

FACTORIES.TextArea = function(column, opts)
    local w = makeShell(column, opts, opts.Height or 110, false)
    w.HasValue = true
    w.Value = opts.Value or ""

    w.NameLabel = makeLabel(w.Row, opts.Text or "Text area", {
        Size = UDim2.new(1, -20, 0, 16),
        Position = UDim2.new(0, 10, 0, 5),
        Parent = w.Row,
    })

    local box = new("TextBox", {
        Size = UDim2.new(1, -16, 1, -32),
        Position = UDim2.new(0, 8, 0, 24),
        BackgroundColor3 = getRoleColor("Background"),
        Text = tostring(w.Value),
        PlaceholderText = opts.Placeholder or "",
        TextColor3 = getRoleColor("Text"),
        PlaceholderColor3 = getRoleColor("SubText"),
        TextSize = 13,
        Font = Enum.Font.GothamMedium,
        ClearTextOnFocus = false,
        MultiLine = true,
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = w.Row,
    })
    addCorner(box, 5)
    local bst = addStroke(box, getRoleColor("Stroke"), 1, 0.5)
    bindTheme(box, "BackgroundColor3", "Background")
    bindTheme(box, "TextColor3", "Text")
    bindTheme(bst, "Color", "Stroke")
    addPad(box, 6, 6, 8, 8)

    w.Input = box

    w:Connect(box.FocusLost, function(enter)
        w.Value = box.Text
        if opts.Callback then
            pcall(opts.Callback, w.Value, enter)
        end
    end)

    function w:SetValue(v, silent)
        v = tostring(v or "")
        self.Value = v
        box.Text = v
        if not silent and opts.Callback then
            pcall(opts.Callback, v, false)
        end
    end

    function w:GetValue()
        return self.Value
    end

    return w
end

--// Factories: keybinds ------------------------------------------------

local function keyToString(key)
    if key == nil then return "None" end
    if isEnumItem(key) then return key.Name end
    return tostring(key)
end

local function toKeyCode(v)
    if v == nil then return nil end
    if isEnumItem(v) then return v end
    if type(v) == "string" then
        local ok, code = pcall(function()
            return Enum.KeyCode[v]
        end)
        if ok then return code end
    end
    return nil
end

FACTORIES.Keybind = function(column, opts)
    local w = makeShell(column, opts, 34, true)
    w.HasValue = true
    w.Value = toKeyCode(opts.Value)

    w.NameLabel = makeLabel(w.Row, opts.Text or "Keybind", {
        Size = UDim2.new(1, -140, 1, 0),
        Position = UDim2.new(0, 12, 0, 0),
        Parent = w.Row,
    })

    local valueLabel = makeLabel(w.Row, keyToString(w.Value), {
        Size = UDim2.fromOffset(110, 18),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextRole = "SubText",
        TextColor3 = getRoleColor("SubText"),
        Font = Enum.Font.GothamBold,
        Parent = w.Row,
    })

    local listening = false

    local function repaint()
        if listening then
            valueLabel.Text = "Press a key…"
            valueLabel.TextColor3 = getRoleColor("Accent")
        else
            valueLabel.Text = keyToString(w.Value)
            valueLabel.TextColor3 = getRoleColor("SubText")
        end
    end

    w:Connect(w.Row.MouseButton1Click, function()
        if w.Disabled then return end
        listening = not listening
        repaint()
    end)

    w:Connect(UserInputService.InputBegan, function(input, processed)
        if listening then
            if input.UserInputType == Enum.UserInputType.Keyboard then
                listening = false
                if input.KeyCode == Enum.KeyCode.Escape then
                    w:SetValue(nil)
                else
                    w:SetValue(input.KeyCode)
                end
            end
            return
        end
        if not processed
            and input.UserInputType == Enum.UserInputType.Keyboard
            and w.Value ~= nil
            and input.KeyCode == w.Value
        then
            if opts.Callback then
                pcall(opts.Callback, w.Value)
            end
        end
    end)

    function w:SetValue(v, silent)
        self.Value = toKeyCode(v)
        listening = false
        repaint()
        if not silent and opts.Callback then
            pcall(opts.Callback, self.Value)
        end
    end

    function w:GetValue()
        return self.Value
    end

    function w:GetInput()
        return self.Value
    end

    repaint()
    return w
end

FACTORIES.Hotkey = function(column, opts)
    local w = makeShell(column, opts, 34, true)
    w.HasValue = true
    w.Value = toKeyCode(opts.Value)
    w.ActiveState = false

    w.NameLabel = makeLabel(w.Row, opts.Text or "Hotkey", {
        Size = UDim2.new(1, -140, 1, 0),
        Position = UDim2.new(0, 12, 0, 0),
        Parent = w.Row,
    })

    local valueLabel = makeLabel(w.Row, keyToString(w.Value), {
        Size = UDim2.fromOffset(110, 18),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextRole = "SubText",
        TextColor3 = getRoleColor("SubText"),
        Font = Enum.Font.GothamBold,
        Parent = w.Row,
    })

    local listening = false

    local function repaint()
        if listening then
            valueLabel.Text = "Press a key…"
            valueLabel.TextColor3 = getRoleColor("Accent")
        else
            valueLabel.Text = keyToString(w.Value)
            valueLabel.TextColor3 = getRoleColor("SubText")
        end
    end

    w:Connect(w.Row.MouseButton1Click, function()
        if w.Disabled then return end
        listening = not listening
        repaint()
    end)

    w:Connect(UserInputService.InputBegan, function(input, processed)
        if listening then
            if input.UserInputType == Enum.UserInputType.Keyboard then
                listening = false
                if input.KeyCode == Enum.KeyCode.Escape then
                    w:SetValue(nil)
                else
                    w:SetValue(input.KeyCode)
                end
            end
            return
        end
        if processed then return end
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if w.Value == nil or input.KeyCode ~= w.Value then return end

        if opts.Hold then
            if not w.ActiveState then
                w.ActiveState = true
                if opts.Callback then pcall(opts.Callback, true) end
            end
        else
            if opts.Callback then pcall(opts.Callback) end
        end
    end)

    w:Connect(UserInputService.InputEnded, function(input)
        if opts.Hold
            and w.ActiveState
            and input.UserInputType == Enum.UserInputType.Keyboard
            and w.Value ~= nil
            and input.KeyCode == w.Value
        then
            w.ActiveState = false
            if opts.Callback then pcall(opts.Callback, false) end
        end
    end)

    function w:SetValue(v, silent)
        self.Value = toKeyCode(v)
        listening = false
        repaint()
        if not silent and opts.Callback then
            if opts.Hold then
                pcall(opts.Callback, false)
            else
                pcall(opts.Callback)
            end
        end
    end

    function w:GetValue()
        return self.Value
    end

    function w:GetInput()
        return self.Value
    end

    repaint()
    return w
end

--// Factories: lists ----------------------------------------------------

FACTORIES.List = function(column, opts)
    local height = opts.Height or 140
    local w = makeShell(column, opts, height, false)
    w.HasValue = true
    local items = opts.Items or opts.Options or {}
    w.Value = opts.Value

    local scroll = new("ScrollingFrame", {
        Size = UDim2.new(1, -8, 1, -8),
        Position = UDim2.new(0, 4, 0, 4),
        BackgroundTransparency = 1,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = getRoleColor("Stroke"),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Parent = w.Row,
    })
    local layout = new("UIListLayout", {
        Padding = UDim.new(0, 3),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = scroll,
    })

    local function selectedIndex()
        for i, item in ipairs(items) do
            if item == w.Value then return i end
        end
        return nil
    end

    local function rebuild()
        for _, child in ipairs(scroll:GetChildren()) do
            if child:IsA("GuiObject") then
                child:Destroy()
            end
        end
        local sel = selectedIndex()
        for i, item in ipairs(items) do
            local selected = (i == sel)
            local btn = new("TextButton", {
                Size = UDim2.new(1, -4, 0, 26),
                BackgroundColor3 = selected and getRoleColor("Accent") or getRoleColor("Panel"),
                Text = tostring(item),
                TextColor3 = getRoleColor("Text"),
                TextSize = 13,
                Font = Enum.Font.GothamMedium,
                TextXAlignment = Enum.TextXAlignment.Left,
                AutoButtonColor = false,
                LayoutOrder = i,
                Parent = scroll,
            })
            addCorner(btn, 4)
            new("UIPadding", {
                PaddingLeft = UDim.new(0, 8),
                Parent = btn,
            })
            bindTheme(btn, "BackgroundColor3", selected and "Accent" or "Panel")
            btn.MouseButton1Click:Connect(function()
                w:SetValue(items[i])
            end)
        end
    end

    function w:SetValue(v, silent)
        self.Value = v
        rebuild()
        if not silent and opts.Callback then
            local idx = selectedIndex()
            pcall(opts.Callback, v, idx)
        end
    end

    function w:GetValue()
        return self.Value
    end

    function w:SetItems(list)
        items = list or {}
        opts.Items = items
        rebuild()
    end

    rebuild()
    return w
end

FACTORIES.TextList = function(column, opts)
    local height = opts.Height or 150
    local w = makeShell(column, opts, height, false)
    w.HasValue = true
    w.Value = opts.Value or {}

    local scroll = new("ScrollingFrame", {
        Size = UDim2.new(1, -8, 1, -8),
        Position = UDim2.new(0, 4, 0, 4),
        BackgroundColor3 = getRoleColor("Background"),
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = getRoleColor("Stroke"),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Parent = w.Row,
    })
    addCorner(scroll, 5)
    local bst = addStroke(scroll, getRoleColor("Stroke"), 1, 0.6)
    bindTheme(scroll, "BackgroundColor3", "Background")
    bindTheme(bst, "Color", "Stroke")

    local layout = new("UIListLayout", {
        Padding = UDim.new(0, 1),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = scroll,
    })

    local function rebuild()
        for _, child in ipairs(scroll:GetChildren()) do
            if child:IsA("GuiObject") then
                child:Destroy()
            end
        end
        local list = w.Value
        if type(list) ~= "table" then list = {} end
        for i, entry in ipairs(list) do
            local line = new("TextLabel", {
                Size = UDim2.new(1, -6, 0, 15),
                BackgroundTransparency = 1,
                Text = tostring(entry),
                TextColor3 = getRoleColor("SubText"),
                TextSize = 11,
                Font = Enum.Font.Code,
                TextXAlignment = Enum.TextXAlignment.Left,
                LayoutOrder = i,
                Parent = scroll,
            })
            bindTheme(line, "TextColor3", "SubText")
        end
    end

    function w:SetValue(v, silent)
        if type(v) ~= "table" then v = { tostring(v) } end
        self.Value = v
        rebuild()
        if not silent and opts.Callback then
            pcall(opts.Callback, v)
        end
    end

    function w:GetValue()
        return self.Value
    end

    rebuild()
    return w
end

--// Factories: button row / colour rows ---------------------------------

FACTORIES.ButtonRow = function(column, opts)
    local w = makeShell(column, opts, 34, false)
    w.Row.BackgroundTransparency = 1
    w.RowStroke.Enabled = false
    w.HasValue = false

    local buttons = opts.Buttons or {}
    local n = math.max(#buttons, 1)

    for i, b in ipairs(buttons) do
        local name, cb
        if type(b) == "table" then
            name = b.Name or b[1]
            cb = b.Callback or b[2]
        else
            name = tostring(b)
        end

        local btn = new("TextButton", {
            Size = UDim2.new(1 / n, -8, 1, -6),
            Position = UDim2.new((i - 1) / n, 4, 0, 3),
            BackgroundColor3 = getRoleColor("Panel"),
            Text = tostring(name or ("Btn " .. i)),
            TextColor3 = getRoleColor("Text"),
            TextSize = 12,
            Font = Enum.Font.GothamMedium,
            AutoButtonColor = false,
            Parent = w.Row,
        })
        addCorner(btn, 5)
        local bst = addStroke(btn, getRoleColor("Stroke"), 1, 0.5)
        bindTheme(btn, "BackgroundColor3", "Panel")
        bindTheme(bst, "Color", "Stroke")

        btn.MouseEnter:Connect(function()
            tw(btn, { BackgroundColor3 = getRoleColor("Hover") }, 0.12)
        end)
        btn.MouseLeave:Connect(function()
            tw(btn, { BackgroundColor3 = getRoleColor("Panel") }, 0.12)
        end)
        btn.MouseButton1Click:Connect(function()
            if cb then pcall(cb) end
        end)
    end

    return w
end

FACTORIES.ColorList = function(column, opts)
    local w = makeShell(column, opts, 34, false)
    w.HasValue = true
    local colors = opts.Colors or {}
    w.Value = opts.Value or colors[1]

    w.NameLabel = makeLabel(w.Row, opts.Text or "Colours", {
        Size = UDim2.new(0, 96, 1, 0),
        Position = UDim2.new(0, 10, 0, 0),
        Parent = w.Row,
    })

    local startX = 112
    local swatch = 20
    local gap = 6

    local swatches = {}
    for i, c in ipairs(colors) do
        local f = new("Frame", {
            Size = UDim2.fromOffset(swatch, swatch),
            Position = UDim2.fromOffset(startX + (i - 1) * (swatch + gap), 7),
            BackgroundColor3 = c,
            Parent = w.Row,
        })
        addCorner(f, 5)
        local st = addStroke(f, getRoleColor("Stroke"), 1, 0.4)
        if w.Value == c then
            st.Thickness = 2
            st.Color = getRoleColor("Text")
        end
        local hit = new("TextButton", {
            Size = UDim2.fromOffset(swatch, swatch),
            Position = f.Position,
            BackgroundTransparency = 1,
            Text = "",
            ZIndex = 2,
            Parent = w.Row,
        })
        local index = i
        hit.MouseButton1Click:Connect(function()
            w:SetValue(colors[index])
        end)
        swatches[i] = { Frame = f, Stroke = st }
    end

    function w:SetValue(v, silent)
        self.Value = v
        for i, s in ipairs(swatches) do
            local selected = (colors[i] == v)
            s.Stroke.Thickness = selected and 2 or 1
            s.Stroke.Color = selected and getRoleColor("Text") or getRoleColor("Stroke")
        end
        if not silent and opts.Callback then
            pcall(opts.Callback, v)
        end
    end

    function w:GetValue()
        return self.Value
    end

    return w
end

FACTORIES.ThemeList = function(column, opts)
    local height = opts.Height or 150
    local w = makeShell(column, opts, height, false)
    w.HasValue = true
    w.Value = NLDX.ThemeName

    local scroll = new("ScrollingFrame", {
        Size = UDim2.new(1, -8, 1, -8),
        Position = UDim2.new(0, 4, 0, 4),
        BackgroundTransparency = 1,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = getRoleColor("Stroke"),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Parent = w.Row,
    })
    new("UIListLayout", {
        Padding = UDim.new(0, 3),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = scroll,
    })

    local function rebuild()
        for _, child in ipairs(scroll:GetChildren()) do
            if child:IsA("GuiObject") then
                child:Destroy()
            end
        end
        for i, name in ipairs(NLDX.GetThemes()) do
            local theme = NLDX.GetThemeData(name)
            local selected = (name == NLDX.ThemeName)
            local btn = new("TextButton", {
                Size = UDim2.new(1, -4, 0, 28),
                BackgroundColor3 = selected and getRoleColor("Accent") or getRoleColor("Panel"),
                Text = "",
                AutoButtonColor = false,
                LayoutOrder = i,
                Parent = scroll,
            })
            addCorner(btn, 4)
            bindTheme(btn, "BackgroundColor3", selected and "Accent" or "Panel")

            if theme then
                new("Frame", {
                    Size = UDim2.fromOffset(14, 14),
                    Position = UDim2.new(0, 8, 0.5, -7),
                    BackgroundColor3 = theme.Accent,
                    Parent = btn,
                })
            end
            local label = makeLabel(btn, name, {
                Size = UDim2.new(1, -34, 1, 0),
                Position = UDim2.new(0, 28, 0, 0),
                Parent = btn,
            })

            btn.MouseButton1Click:Connect(function()
                NLDX.SetTheme(name)
            end)
        end
    end

    rebuild()

    w.OnDestroy = w.OnDestroy or {}
    table.insert(w.OnDestroy, function()
        w.Destroyed = true
    end)

    NLDX.OnTheme(function()
        if w.Destroyed then return end
        w.Value = NLDX.ThemeName
        rebuild()
    end)

    function w:SetValue(v, silent)
        if type(v) == "string" then
            NLDX.SetTheme(v, silent)
            self.Value = NLDX.ThemeName
        end
    end

    function w:GetValue()
        return NLDX.ThemeName
    end

    return w
end

--// Factory: ColorPicker ------------------------------------------------

local function colorToHSV(c)
    local ok, h, s, v = pcall(function()
        return c:ToHSV()
    end)
    if ok and h ~= nil then
        return h, s, v
    end
    local r, g, b = c.R, c.G, c.B
    local max = math.max(r, g, b)
    local min = math.min(r, g, b)
    local d = max - min
    local hh = 0
    if d > 0 then
        if max == r then
            hh = ((g - b) / d) % 6
        elseif max == g then
            hh = (b - r) / d + 2
        else
            hh = (r - g) / d + 4
        end
        hh = hh / 6
        if hh < 0 then hh = hh + 1 end
    end
    local ss = 0
    if max > 0 then ss = d / max end
    return hh, ss, max
end

local function colorToHex(c)
    return string.format(
        "%02X%02X%02X",
        math.floor(c.R * 255 + 0.5),
        math.floor(c.G * 255 + 0.5),
        math.floor(c.B * 255 + 0.5)
    )
end

local function hexToColor(hex)
    if type(hex) ~= "string" then return nil end
    local a, b, c = hex:match("^#?(%x%x)(%x%x)(%x%x)$")
    if not a then return nil end
    return Color3.fromRGB(tonumber(a, 16), tonumber(b, 16), tonumber(c, 16))
end

FACTORIES.ColorPicker = function(column, opts)
    local w = makeShell(column, opts, 34, true)
    w.HasValue = true

    local color = opts.Value or Color3.fromRGB(255, 255, 255)
    w.Value = color
    w.H, w.S, w.V = colorToHSV(color)

    local swatch = new("Frame", {
        Size = UDim2.fromOffset(20, 20),
        Position = UDim2.new(0, 10, 0.5, -10),
        BackgroundColor3 = color,
        Parent = w.Row,
    })
    addCorner(swatch, 5)
    local sst = addStroke(swatch, getRoleColor("Stroke"), 1, 0.3)

    w.NameLabel = makeLabel(w.Row, opts.Text or "Colour", {
        Size = UDim2.new(1, -140, 1, 0),
        Position = UDim2.new(0, 38, 0, 0),
        Parent = w.Row,
    })

    local hexLabel = makeLabel(w.Row, "#" .. colorToHex(color), {
        Size = UDim2.fromOffset(76, 18),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -30, 0.5, 0),
        TextXAlignment = Enum.TextXAlignment.Right,
        TextRole = "SubText",
        TextColor3 = getRoleColor("SubText"),
        Font = Enum.Font.Code,
        Parent = w.Row,
    })

    makeLabel(w.Row, "▼", {
        Size = UDim2.fromOffset(16, 18),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        TextSize = 10,
        TextRole = "SubText",
        TextColor3 = getRoleColor("SubText"),
        Parent = w.Row,
    })

    local popup
    local pconns = {}

    local function repaintRow()
        swatch.BackgroundColor3 = w.Value
        hexLabel.Text = "#" .. colorToHex(w.Value)
    end

    local function applyHSV(fire)
        w.Value = Color3.fromHSV(w.H, w.S, w.V)
        repaintRow()
        if popup and popup.Frame then
            local sv = popup.SV
            if sv then
                sv.BackgroundColor3 = Color3.fromHSV(w.H, 1, 1)
                if popup.Marker then
                    popup.Marker.Position = UDim2.fromOffset(w.S * sv.AbsoluteSize.X, (1 - w.V) * sv.AbsoluteSize.Y)
                end
            end
            if popup.HueMarker then
                local hue = popup.Hue
                popup.HueMarker.Position = UDim2.fromOffset(w.H * hue.AbsoluteSize.X, -3)
            end
            if popup.HexBox and not popup.HexBox:IsFocused() then
                popup.HexBox.Text = "#" .. colorToHex(w.Value)
            end
        end
        if fire and opts.Callback then
            pcall(opts.Callback, w.Value)
        end
    end

    local function closePopup()
        for _, c in ipairs(pconns) do
            pcall(function() c:Disconnect() end)
        end
        pconns = {}
        if popup then
            popup.Close()
        end
    end

    local function pconnect(sig, fn)
        local c = sig:Connect(fn)
        table.insert(pconns, c)
        return c
    end

    local function openPopup()
        closePopup()
        if not popup then
            popup = makePopup(w)
            if not popup then return end
            local rawClose = popup.Close
            popup.Close = function()
                for _, c in ipairs(pconns) do
                    pcall(function() c:Disconnect() end)
                end
                pconns = {}
                rawClose()
            end
        else
            for _, c in ipairs(popup.Frame:GetChildren()) do
                if c:IsA("GuiObject") then
                    c:Destroy()
                end
            end
        end
        local pop = popup.Frame

        -- saturation / value square
        local SV_W, SV_H = 196, 100
        local sv = new("Frame", {
            Size = UDim2.fromOffset(SV_W, SV_H),
            Position = UDim2.fromOffset(10, 10),
            BackgroundColor3 = Color3.fromHSV(w.H, 1, 1),
            ZIndex = 61,
            Parent = pop,
        })
        addCorner(sv, 6)
        popup.SV = sv

        local whiteLayer = new("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            ZIndex = 62,
            Parent = sv,
        })
        new("UIGradient", {
            Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(1, 1),
            }),
            Rotation = 0,
            Parent = whiteLayer,
        })

        local blackLayer = new("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Color3.fromRGB(0, 0, 0),
            ZIndex = 62,
            Parent = sv,
        })
        new("UIGradient", {
            Color = ColorSequence.new(Color3.fromRGB(0, 0, 0)),
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(1, 0),
            }),
            Rotation = 90,
            Parent = blackLayer,
        })

        local marker = new("Frame", {
            Size = UDim2.fromOffset(12, 12),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(w.S * SV_W, (1 - w.V) * SV_H),
            BackgroundColor3 = Color3.fromHSV(w.H, w.S, w.V),
            ZIndex = 64,
            Parent = sv,
        })
        addCorner(marker, 6)
        local mst = addStroke(marker, Color3.fromRGB(255, 255, 255), 2, 0)
        popup.Marker = marker
        popup.MarkerStroke = mst

        -- hue bar
        local HUE_W, HUE_H = 196, 14
        local hue = new("Frame", {
            Size = UDim2.fromOffset(HUE_W, HUE_H),
            Position = UDim2.fromOffset(10, 118),
            BackgroundColor3 = Color3.fromRGB(255, 0, 0),
            ZIndex = 61,
            Parent = pop,
        })
        addCorner(hue, 7)
        popup.Hue = hue
        new("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
                ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
                ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
                ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
                ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
                ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
                ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0)),
            }),
            Parent = hue,
        })

        local hueMarker = new("Frame", {
            Size = UDim2.new(0, 4, 0, HUE_H + 6),
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromOffset(w.H * HUE_W, -3),
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            ZIndex = 64,
            Parent = hue,
        })
        addCorner(hueMarker, 2)
        addStroke(hueMarker, Color3.fromRGB(20, 20, 24), 1, 0)
        popup.HueMarker = hueMarker

        -- hex entry
        local hexBox = new("TextBox", {
            Size = UDim2.fromOffset(HUE_W, 24),
            Position = UDim2.fromOffset(10, 140),
            BackgroundColor3 = getRoleColor("Background"),
            Text = "#" .. colorToHex(w.Value),
            TextColor3 = getRoleColor("Text"),
            PlaceholderColor3 = getRoleColor("SubText"),
            PlaceholderText = "#RRGGBB",
            TextSize = 13,
            Font = Enum.Font.Code,
            ClearTextOnFocus = false,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 61,
            Parent = pop,
        })
        addCorner(hexBox, 5)
        local hst = addStroke(hexBox, getRoleColor("Stroke"), 1, 0.5)
        bindTheme(hexBox, "BackgroundColor3", "Background")
        bindTheme(hexBox, "TextColor3", "Text")
        bindTheme(hst, "Color", "Stroke")
        popup.HexBox = hexBox

        pconnect(hexBox.FocusLost, function()
            local parsed = hexToColor(hexBox.Text)
            if parsed then
                w.H, w.S, w.V = colorToHSV(parsed)
                applyHSV(true)
            else
                hexBox.Text = "#" .. colorToHex(w.Value)
            end
        end)

        -- drag: SV square
        local svDrag = false
        local function svUpdate(x, y)
            local abs = sv.AbsolutePosition
            local sx = math.max(sv.AbsoluteSize.X, 1)
            local sy = math.max(sv.AbsoluteSize.Y, 1)
            w.S = clamp((x - abs.X) / sx, 0, 1)
            w.V = clamp(1 - (y - abs.Y) / sy, 0, 1)
            applyHSV(true)
        end
        pconnect(sv.InputBegan, function(input)
            local t = input.UserInputType
            if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
                svDrag = true
                svUpdate(input.Position.X, input.Position.Y)
            end
        end)

        -- drag: hue bar
        local hueDrag = false
        local function hueUpdate(x)
            local abs = hue.AbsolutePosition
            local sx = math.max(hue.AbsoluteSize.X, 1)
            w.H = clamp((x - abs.X) / sx, 0, 1)
            if w.H >= 1 then w.H = 0.99999 end
            applyHSV(true)
        end
        pconnect(hue.InputBegan, function(input)
            local t = input.UserInputType
            if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
                hueDrag = true
                hueUpdate(input.Position.X)
            end
        end)

        pconnect(UserInputService.InputChanged, function(input)
            local t = input.UserInputType
            if t ~= Enum.UserInputType.MouseMovement and t ~= Enum.UserInputType.Touch then
                return
            end
            if svDrag then
                svUpdate(input.Position.X, input.Position.Y)
            elseif hueDrag then
                hueUpdate(input.Position.X)
            end
        end)
        pconnect(UserInputService.InputEnded, function(input)
            local t = input.UserInputType
            if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
                svDrag = false
                hueDrag = false
            end
        end)

        popup.Open(w.Row, 216, 174)
        applyHSV(false)
    end

    w:Connect(w.Row.MouseButton1Click, function()
        if w.Disabled then return end
        openPopup()
    end)

    function w:SetValue(val, silent)
        if not isColor3(val) then return end
        self.Value = val
        self.H, self.S, self.V = colorToHSV(val)
        repaintRow()
        if popup and popup.HexBox then
            popup.HexBox.Text = "#" .. colorToHex(val)
        end
        if not silent and opts.Callback then
            pcall(opts.Callback, val)
        end
    end

    function w:GetValue()
        return self.Value
    end

    function w:ResetPosition()
        closePopup()
    end

    w.OnDestroy = w.OnDestroy or {}
    table.insert(w.OnDestroy, closePopup)

    repaintRow()
    return w
end

--// Window --------------------------------------------------------------

local function viewportSize()
    local cam = workspace.CurrentCamera
    if cam and cam.ViewportSize then
        return cam.ViewportSize
    end
    return Vector2.new(1920, 1080)
end

local function createWindow(opts)
    opts = opts or {}
    if NLDX.Window then
        log("CreateWindow: reusing existing window")
        return NLDX.Window
    end

    local title = opts.Title or "Neverlose"
    local size = opts.Size or UDim2.fromOffset(760, 480)

    local window = {}
    NLDX.Window = window
    window.Tabs = {}
    window.Connections = {}
    window.ActivePopup = nil
    window.Opacity = opts.Opacity or 100
    window.BlurAmount = opts.Blur or 0
    window.Scale = 1
    window.PositionLocked = false
    window.WatermarkEnabled = opts.Watermark ~= false
    window.ActiveConfig = opts.Config or "default"
    window.MenuKey = opts.Key or Enum.KeyCode.RightShift
    window.SavedPos = nil

    local function wconnect(sig, fn)
        local c = sig:Connect(fn)
        table.insert(window.Connections, c)
        return c
    end
    window.Connect = wconnect

    -- ScreenGui
    local gui = new("ScreenGui", {
        Name = "NLDX",
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        IgnoreGuiInset = true,
        DisplayOrder = 999,
        Parent = PlayerGui,
    })
    window.Gui = gui

    -- Root panel
    local root = new("Frame", {
        Name = "Root",
        Size = size,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        BackgroundColor3 = getRoleColor("Background"),
        Parent = gui,
    })
    addCorner(root, 10)
    local rootStroke = addStroke(root, getRoleColor("Stroke"), 1, 0.15)
    bindTheme(root, "BackgroundColor3", "Background")
    bindTheme(rootStroke, "Color", "Stroke")
    window.Root = root

    local scaleInst = new("UIScale", { Scale = 1, Parent = root })
    window.ScaleInst = scaleInst

    -- Header
    local header = new("Frame", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, 40),
        BackgroundColor3 = getRoleColor("Header"),
        Parent = root,
    })
    addCorner(header, 10)
    local headerCover = new("Frame", {
        Size = UDim2.new(1, 0, 0, 14),
        Position = UDim2.new(0, 0, 1, -14),
        BackgroundColor3 = getRoleColor("Header"),
        Parent = header,
    })
    bindTheme(header, "BackgroundColor3", "Header")
    bindTheme(headerCover, "BackgroundColor3", "Header")

    local titleLabel = makeLabel(header, title, {
        Size = UDim2.new(1, -120, 1, 0),
        Position = UDim2.new(0, 14, 0, 0),
        Font = Enum.Font.GothamBold,
        TextSize = 15,
        Parent = header,
    })
    local accentBar = new("Frame", {
        Size = UDim2.fromOffset(44, 3),
        Position = UDim2.new(0, 14, 1, -5),
        BackgroundColor3 = getRoleColor("Accent"),
        Parent = header,
    })
    addCorner(accentBar, 2)
    bindTheme(accentBar, "BackgroundColor3", "Accent")

    local closeBtn = new("TextButton", {
        Size = UDim2.fromOffset(30, 30),
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -8, 0.5, 0),
        BackgroundColor3 = getRoleColor("Panel"),
        Text = "✕",
        TextColor3 = getRoleColor("Text"),
        TextSize = 13,
        Font = Enum.Font.GothamMedium,
        AutoButtonColor = false,
        Parent = header,
    })
    addCorner(closeBtn, 6)
    bindTheme(closeBtn, "BackgroundColor3", "Panel")
    bindTheme(closeBtn, "TextColor3", "Text")
    closeBtn.MouseEnter:Connect(function()
        tw(closeBtn, { BackgroundColor3 = Color3.fromRGB(190, 60, 70) }, 0.15)
    end)
    closeBtn.MouseLeave:Connect(function()
        tw(closeBtn, { BackgroundColor3 = getRoleColor("Panel") }, 0.15)
    end)

    -- Tab bar + content
    local tabBar = new("Frame", {
        Name = "TabBar",
        Size = UDim2.new(1, 0, 0, 36),
        Position = UDim2.new(0, 0, 0, 40),
        BackgroundColor3 = getRoleColor("Background"),
        Parent = root,
    })
    bindTheme(tabBar, "BackgroundColor3", "Background")
    local tabLayout = new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 4),
        SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Parent = tabBar,
    })
    addPad(tabBar, 0, 0, 10, 10)

    local content = new("Frame", {
        Name = "Content",
        Size = UDim2.new(1, -20, 1, -90),
        Position = UDim2.new(0, 10, 0, 84),
        BackgroundTransparency = 1,
        Parent = root,
    })
    window.Content = content

    -- Overlay for popups
    local overlay = new("Frame", {
        Name = "Overlay",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 50,
        Parent = root,
    })
    local scrim = new("TextButton", {
        Name = "Scrim",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 1,
        Text = "",
        ZIndex = 50,
        Parent = overlay,
    })
    window.Overlay = overlay
    window.Scrim = scrim

    scrim.MouseButton1Click:Connect(function()
        if window.ActivePopup then
            window.ActivePopup.Close()
        end
    end)

    -- Watermark
    local watermark = new("Frame", {
        Name = "Watermark",
        Size = UDim2.fromOffset(10, 26),
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -16, 0, 16),
        BackgroundColor3 = getRoleColor("Header"),
        AutomaticSize = Enum.AutomaticSize.X,
        Visible = window.WatermarkEnabled,
        Parent = gui,
    })
    addCorner(watermark, 6)
    local wmStroke = addStroke(watermark, getRoleColor("Stroke"), 1, 0.3)
    bindTheme(watermark, "BackgroundColor3", "Header")
    bindTheme(wmStroke, "Color", "Stroke")
    addPad(watermark, 0, 0, 10, 10)
    local wmText = new("TextLabel", {
        Size = UDim2.fromOffset(0, 26),
        BackgroundTransparency = 1,
        Text = "Neverlose",
        TextColor3 = getRoleColor("Text"),
        TextSize = 12,
        Font = Enum.Font.GothamMedium,
        AutomaticSize = Enum.AutomaticSize.X,
        Parent = watermark,
    })
    bindTheme(wmText, "TextColor3", "Text")
    window.Watermark = watermark

    -- Blur effect
    local blur = nil
    local found = Lighting:FindFirstChild("NLDXBlur")
    if found and found:IsA("BlurEffect") then
        blur = found
    else
        blur = new("BlurEffect", { Name = "NLDXBlur", Size = 0, Parent = Lighting })
    end
    window.BlurInst = blur

    --// Window methods --------------------------------------------------

    function window:SetOpacity(pct)
        pct = clamp(tonumber(pct) or 100, 10, 100)
        self.Opacity = pct
        root.BackgroundTransparency = 1 - (pct / 100)
    end

    function window:SetBlur(amount)
        amount = clamp(tonumber(amount) or 0, 0, 30)
        self.BlurAmount = amount
        pcall(function()
            blur.Size = amount
        end)
    end

    function window:SetScale(s)
        s = clamp(tonumber(s) or 1, 0.7, 1.4)
        self.Scale = s
        tw(scaleInst, { Scale = s }, 0.2)
    end

    function window:SetWatermark(enabled)
        self.WatermarkEnabled = enabled and true or false
        watermark.Visible = self.WatermarkEnabled
    end

    function window:SetMenuKey(key)
        local code = toKeyCode(key)
        if not code then return end
        if self.MenuKey == code then return end
        self.MenuKey = code
        log("Menu keybind set to " .. code.Name)
    end

    function window:LockPosition(locked)
        self.PositionLocked = locked and true or false
        log(self.PositionLocked and "Position locked" or "Position unlocked")
    end

    function window:ResetPosition()
        root.Position = UDim2.fromScale(0.5, 0.5)
        self.SavedPos = nil
        log("Position reset")
    end

    function window:RefreshThemeCards()
        -- replaced by buildThemeTab
    end

    function window:SelectTab(name)
        local foundTab = nil
        for _, t in ipairs(self.Tabs) do
            local active = (t.Name == name)
            t.Frame.Visible = active
            if t.Button then
                t.Button.TextColor3 = active and getRoleColor("Accent") or getRoleColor("SubText")
                if t.Underline then
                    t.Underline.Visible = active
                end
            end
            if active then
                foundTab = t
            end
        end
        if foundTab then
            self.ActiveTab = foundTab
        end
        return foundTab
    end

    function window:CreateTab(name)
        for _, t in ipairs(self.Tabs) do
            if t.Name == name then
                return t
            end
        end

        local tab = { Name = name, Window = window }
        table.insert(self.Tabs, tab)

        local btn = new("TextButton", {
            Size = UDim2.fromOffset(math.max(#name * 8 + 28, 70), 28),
            BackgroundTransparency = 1,
            Text = name,
            TextColor3 = getRoleColor("SubText"),
            TextSize = 13,
            Font = Enum.Font.GothamMedium,
            AutoButtonColor = false,
            LayoutOrder = #self.Tabs,
            Parent = tabBar,
        })
        bindTheme(btn, "TextColor3", "SubText")
        local underline = new("Frame", {
            Size = UDim2.new(1, -20, 0, 2),
            Position = UDim2.new(0, 10, 1, -2),
            BackgroundColor3 = getRoleColor("Accent"),
            Visible = false,
            Parent = btn,
        })
        addCorner(underline, 1)
        bindTheme(underline, "BackgroundColor3", "Accent")
        tab.Button = btn
        tab.Underline = underline

        local frame = new("Frame", {
            Name = "Tab_" .. name,
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Visible = false,
            Parent = content,
        })
        tab.Frame = frame

        local leftHolder = new("Frame", {
            Size = UDim2.new(0.5, -6, 1, 0),
            BackgroundTransparency = 1,
            Parent = frame,
        })
        local rightHolder = new("Frame", {
            Size = UDim2.new(0.5, -6, 1, 0),
            Position = UDim2.new(0.5, 6, 0, 0),
            BackgroundTransparency = 1,
            Parent = frame,
        })

        tab.Left = createColumn(leftHolder, "Left", tab)
        tab.Right = createColumn(rightHolder, "Right", tab)

        function tab:CreateLeft()
            return self.Left
        end

        function tab:CreateRight()
            return self.Right
        end

        function tab:Add(widgetType, o)
            o = o or {}
            local col = (o.Place == "Right") and self.Right or self.Left
            return col:Add(widgetType, o)
        end

        btn.MouseButton1Click:Connect(function()
            window:SelectTab(name)
        end)

        if not window.ActiveTab then
            window:SelectTab(name)
        end

        log("Tab created: " .. name)
        return tab
    end

    -- Dragging
    local dragging = false
    local dragOffset = Vector2.new(0, 0)

    wconnect(header.InputBegan, function(input)
        if window.PositionLocked then return end
        local t = input.UserInputType
        if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
            dragging = true
            local mp = input.Position
            local rp = root.AbsolutePosition
            dragOffset = Vector2.new(mp.X - rp.X, mp.Y - rp.Y)
        end
    end)
    wconnect(UserInputService.InputChanged, function(input)
        if not dragging then return end
        local t = input.UserInputType
        if t ~= Enum.UserInputType.MouseMovement and t ~= Enum.UserInputType.Touch then
            return
        end
        local mp = input.Position
        local vs = viewportSize()
        local halfW = root.AbsoluteSize.X / 2
        local halfH = root.AbsoluteSize.Y / 2
        local cx = clamp(mp.X - dragOffset.X + halfW, halfW * 0.4, vs.X - halfW * 0.4)
        local cy = clamp(mp.Y - dragOffset.Y + halfH, 24, vs.Y - 40)
        root.Position = UDim2.fromOffset(cx, cy)
        window.SavedPos = { x = cx, y = cy }
    end)
    wconnect(UserInputService.InputEnded, function(input)
        local t = input.UserInputType
        if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
            if dragging then
                dragging = false
            end
        end
    end)

    -- Watermark updater + FPS
    local frames, elapsed = 0, 0
    local function updateWatermark()
        if not window.WatermarkEnabled then return end
        local x, y = 0, 0
        local pos = root.AbsolutePosition
        x, y = math.floor(pos.X), math.floor(pos.Y)
        local fps = 0
        if elapsed > 0 then
            fps = math.floor(frames / elapsed + 0.5)
        end
        wmText.Text = string.format(
            "Neverlose  |  %s  |  %s  |  %d,%d  |  %d fps",
            NLDX.ThemeName,
            tostring(window.ActiveConfig),
            x,
            y,
            fps
        )
    end
    window.UpdateWatermark = updateWatermark

    wconnect(RunService.RenderStepped, function(dt)
        frames = frames + 1
        elapsed = elapsed + dt
        if elapsed >= 0.5 then
            updateWatermark()
            frames = 0
            elapsed = 0
        end
    end)

    -- Menu keybind + Escape closes popups
    wconnect(UserInputService.InputBegan, function(input, processed)
        if input.UserInputType == Enum.UserInputType.Keyboard then
            if window.ActivePopup and input.KeyCode == Enum.KeyCode.Escape then
                window.ActivePopup.Close()
                return
            end
            if not processed
                and window.MenuKey ~= nil
                and input.KeyCode == window.MenuKey
            then
                root.Visible = not root.Visible
                if not root.Visible and window.ActivePopup then
                    window.ActivePopup.Close()
                end
                log(root.Visible and "Menu shown" or "Menu hidden")
            end
        end
    end)

    closeBtn.MouseButton1Click:Connect(function()
        if window.ActivePopup then
            window.ActivePopup.Close()
        end
        NLDX.SaveConfig(window.ActiveConfig)
        root.Visible = false
        log("Menu closed (press " .. keyToString(window.MenuKey) .. " to reopen)")
    end)

    --// Serialization ---------------------------------------------------

    function window:Serialize()
        local data = {
            Watermark = self.WatermarkEnabled,
            MenuKey = self.MenuKey and self.MenuKey.Name or nil,
            Opacity = self.Opacity,
            Blur = self.BlurAmount,
            Scale = self.Scale,
            Locked = self.PositionLocked,
            Accent = NLDX.AccentOverride and packValue(NLDX.AccentOverride) or nil,
            ActiveTab = self.ActiveTab and self.ActiveTab.Name or nil,
            Position = self.SavedPos and { x = self.SavedPos.x, y = self.SavedPos.y } or nil,
            Values = {},
            Placements = {},
        }
        for _, wd in ipairs(NLDX.AllWidgets) do
            if wd.SerialId then
                if wd.HasValue and type(wd.GetValue) == "function" then
                    local ok, v = pcall(function()
                        return wd:GetValue()
                    end)
                    if ok and v ~= nil then
                        data.Values[wd.SerialId] = packValue(v)
                    end
                end
                if not wd.ParentWidget and wd.Tab then
                    data.Placements[wd.SerialId] = wd.Side or "Left"
                end
            end
        end
        return data
    end

    function window:Apply(data)
        if type(data) ~= "table" then return end
        if data.Opacity then self:SetOpacity(data.Opacity) end
        if data.Blur then self:SetBlur(data.Blur) end
        if data.Scale then self:SetScale(data.Scale) end
        if data.Watermark ~= nil then self:SetWatermark(data.Watermark) end
        if data.MenuKey then
            local k = toKeyCode(data.MenuKey)
            if k then self:SetMenuKey(k) end
        end
        if data.Locked ~= nil then self:LockPosition(data.Locked) end
        if data.Accent then
            pcall(function()
                NLDX.SetAccent(unpackValue(data.Accent))
            end)
        end
        if type(data.Position) == "table" and data.Position.x then
            root.Position = UDim2.fromOffset(data.Position.x, data.Position.y)
            self.SavedPos = { x = data.Position.x, y = data.Position.y }
        end
        if data.ActiveTab then
            self:SelectTab(data.ActiveTab)
        end
        if type(data.Values) == "table" then
            for _, wd in ipairs(NLDX.AllWidgets) do
                if wd.SerialId and data.Values[wd.SerialId] ~= nil then
                    local packed = data.Values[wd.SerialId]
                    pcall(function()
                        wd:SetValue(unpackValue(packed), true)
                    end)
                end
            end
        end
        if type(data.Placements) == "table" then
            for _, wd in ipairs(NLDX.AllWidgets) do
                if wd.SerialId and not wd.ParentWidget and data.Placements[wd.SerialId] then
                    pcall(function()
                        wd:MoveTo(data.Placements[wd.SerialId])
                    end)
                end
            end
        end
    end

    function window:Destroy()
        NLDX.SaveConfig(self.ActiveConfig)
        for _, c in ipairs(self.Connections) do
            pcall(function()
                c:Disconnect()
            end)
        end
        self.Connections = {}
        pcall(function()
            blur.Enabled = false
            blur:Destroy()
        end)
        pcall(function()
            gui:Destroy()
        end)
        NLDX.Window = nil
        log("Window destroyed")
    end

    log("Window created (" .. title .. ")")
    return window
end

--// Built-in tabs -------------------------------------------------------

local function buildSettingsTab(window)
    local tab = window:CreateTab("Settings")
    local left = tab:CreateLeft()
    local right = tab:CreateRight()

    local executor = "Unknown"
    if type(identifyexecutor) == "function" then
        local ok, name = pcall(identifyexecutor)
        if ok and name then
            executor = tostring(name)
        end
    end

    -- Information + config --------------------------------------------
    left:Add("LabelHeading", { Text = "Information" })
    left:Add("Label", { Text = "Neverlose UI v2 — Roblox adaptation" })
    left:Add("Label", { Text = "Version: " .. NLDX.Version })
    left:Add("Label", { Text = "Executor: " .. executor })

    local themeLabel = left:Add("Label", { Text = "Theme: " .. NLDX.ThemeName })
    NLDX.OnTheme(function(t)
        pcall(function()
            themeLabel:SetName("Theme: " .. t.Name)
        end)
    end)

    left:Add("Line", {})
    left:Add("LabelHeading", { Text = "Config" })

    local nameBox = left:Add("Textbox", {
        Placeholder = "Config name",
        Value = window.ActiveConfig,
    })
    local cfgList = left:Add("List", {
        Height = 120,
        Items = NLDX.ListConfigs(),
        Callback = function(item)
            pcall(function()
                nameBox:SetValue(item)
            end)
        end,
    })

    local function refreshConfigs()
        pcall(function()
            cfgList:SetItems(NLDX.ListConfigs())
        end)
    end

    left:Add("ButtonRow", {
        Buttons = {
            {
                Name = "Save",
                Callback = function()
                    local n = nameBox:GetValue()
                    if n and n ~= "" then
                        window.ActiveConfig = n
                        NLDX.SaveConfig(n)
                        refreshConfigs()
                    end
                end,
            },
            {
                Name = "Load",
                Callback = function()
                    local n = nameBox:GetValue()
                    if n and n ~= "" then
                        local data = NLDX.LoadConfig(n)
                        if data then
                            window.ActiveConfig = n
                            NLDX.SetConfig(data)
                            refreshConfigs()
                        end
                    end
                end,
            },
            {
                Name = "Delete",
                Callback = function()
                    local n = nameBox:GetValue()
                    if n and n ~= "" and NLDX.DeleteConfig(n) then
                        refreshConfigs()
                    end
                end,
            },
        },
    })

    left:Add("Label", {
        Text = "Configs are stored as JSON via writefile and auto-saved on close/leave.",
        TextRole = "SubText",
        Height = 30,
    })

    -- Window settings --------------------------------------------------
    right:Add("LabelHeading", { Text = "Window" })

    right:Add("Slider", {
        Text = "Opacity",
        Min = 10, Max = 100, Value = window.Opacity, Suffix = "%",
        Callback = function(v)
            window:SetOpacity(v)
        end,
    })
    right:Add("Slider", {
        Text = "Blur",
        Min = 0, Max = 30, Value = window.BlurAmount,
        Callback = function(v)
            window:SetBlur(v)
        end,
    })
    right:Add("Slider", {
        Text = "Scale",
        Min = 70, Max = 140, Step = 5, Value = math.floor(window.Scale * 100 + 0.5), Suffix = "%",
        Callback = function(v)
            window:SetScale(v / 100)
        end,
    })
    right:Add("Toggle", {
        Text = "Watermark",
        Value = window.WatermarkEnabled,
        Callback = function(v)
            window:SetWatermark(v)
        end,
    })
    right:Add("Keybind", {
        Text = "Menu key",
        Value = window.MenuKey,
        Callback = function(k)
            if k then
                window:SetMenuKey(k)
            end
        end,
    })
    right:Add("Toggle", {
        Text = "Lock position",
        Value = window.PositionLocked,
        Callback = function(v)
            window:LockPosition(v)
        end,
    })
    right:Add("ButtonRow", {
        Buttons = {
            {
                Name = "Reset position",
                Callback = function()
                    window:ResetPosition()
                end,
            },
            {
                Name = "Close menu",
                Callback = function()
                    if window.ActivePopup then
                        window.ActivePopup.Close()
                    end
                    NLDX.SaveConfig(window.ActiveConfig)
                    window.Root.Visible = false
                end,
            },
        },
    })

    right:Add("ColorPicker", {
        Text = "Accent",
        Value = NLDX.AccentOverride or getRoleColor("Accent"),
        Callback = function(c)
            NLDX.SetAccent(c)
        end,
    })

    local themeDrop = right:Add("Dropdown", {
        Text = "Theme",
        Options = NLDX.GetThemes(),
        Value = NLDX.ThemeName,
        Callback = function(v)
            NLDX.SetTheme(v)
        end,
    })
    NLDX.OnTheme(function(t)
        pcall(function()
            themeDrop:SetValue(t.Name, true)
        end)
    end)

    right:Add("Line", {})
    right:Add("LabelHeading", { Text = "Debug log" })

    local debugList = right:Add("TextList", {
        Height = 150,
        Value = NLDX.DebugLog,
    })
    window.DebugList = debugList

    right:Add("ButtonRow", {
        Buttons = {
            {
                Name = "Refresh",
                Callback = function()
                    debugList:SetValue(NLDX.DebugLog)
                end,
            },
            {
                Name = "Copy info",
                Callback = function()
                    local info = string.format(
                        "Neverlose UI v2 | Theme: %s | Config: %s | Executor: %s",
                        NLDX.ThemeName,
                        tostring(window.ActiveConfig),
                        executor
                    )
                    if type(setclipboard) == "function" then
                        pcall(setclipboard, info)
                    else
                        log(info)
                    end
                end,
            },
        },
    })

    return tab
end

local function buildThemeTab(window)
    local tab = window:CreateTab("Theme")
    local left = tab:CreateLeft()
    local right = tab:CreateRight()

    local activeCat = "All"
    local searchTerm = ""

    local function openScreenshotPopup(theme, anchor)
        local fake = { Tab = tab }
        local pop = makePopup(fake)
        if not pop then
            log("Screenshot popup unavailable")
            return
        end
        local frame = pop.Frame

        local img = new("ImageLabel", {
            Size = UDim2.new(1, -20, 0, 190),
            Position = UDim2.new(0, 10, 0, 10),
            BackgroundColor3 = getRoleColor("Background"),
            BackgroundTransparency = 0,
            ScaleType = Enum.ScaleType.Crop,
            Visible = false,
            ZIndex = 62,
            Parent = frame,
        })
        addCorner(img, 6)

        local spinner = new("Frame", {
            Size = UDim2.fromOffset(44, 44),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0, 105),
            BackgroundTransparency = 1,
            ZIndex = 63,
            Parent = frame,
        })
        local ring = new("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            ZIndex = 63,
            Parent = spinner,
        })
        addCorner(ring, 22)
        local ringStroke = addStroke(ring, getRoleColor("Accent"), 4, 0)
        bindTheme(ringStroke, "Color", "Accent")
        local dot = new("Frame", {
            Size = UDim2.fromOffset(8, 8),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0),
            BackgroundColor3 = getRoleColor("Accent"),
            ZIndex = 64,
            Parent = spinner,
        })
        bindTheme(dot, "BackgroundColor3", "Accent")

        local loading = new("TextLabel", {
            Size = UDim2.new(1, -20, 0, 20),
            Position = UDim2.new(0, 10, 0, 216),
            BackgroundTransparency = 1,
            Text = "Loading, please wait...",
            TextColor3 = getRoleColor("SubText"),
            TextSize = 14,
            Font = Enum.Font.GothamMedium,
            ZIndex = 62,
            Parent = frame,
        })
        bindTheme(loading, "TextColor3", "SubText")

        local hint = new("TextLabel", {
            Size = UDim2.new(1, -20, 0, 16),
            Position = UDim2.new(0, 10, 0, 240),
            BackgroundTransparency = 1,
            Text = theme.Name .. " — " .. theme.Category,
            TextColor3 = getRoleColor("SubText"),
            TextSize = 11,
            Font = Enum.Font.GothamMedium,
            ZIndex = 62,
            Parent = frame,
        })
        bindTheme(hint, "TextColor3", "SubText")

        pop.Open(anchor, 480, 270)

        -- spinner: 90° step animation driven by RenderStepped
        local acc = 0
        local anim = nil
        anim = RunService.RenderStepped:Connect(function(dt)
            local ok, visible, parented = pcall(function()
                return frame.Visible, frame.Parent ~= nil
            end)
            if not ok or not visible or not parented then
                pcall(function()
                    anim:Disconnect()
                end)
                return
            end
            acc = acc + (tonumber(dt) or 0.016)
            while acc >= 0.15 do
                acc = acc - 0.15
                spinner.Rotation = (spinner.Rotation + 90) % 360
            end
        end)

        local function finish(result)
            if result then
                NLDX.ScreenshotCache[theme.Name] = result
                pcall(function()
                    img.Image = result
                    img.Visible = true
                    spinner.Visible = false
                    loading.Visible = false
                end)
                pcall(function()
                    window:RefreshThemeCards()
                end)
                task.delay(1.4, function()
                    pcall(function()
                        pop.Close()
                    end)
                end)
            else
                pcall(function()
                    spinner.Visible = false
                    loading.Text = "Screenshot unavailable"
                end)
                task.delay(1.2, function()
                    pcall(function()
                        pop.Close()
                    end)
                end)
            end
        end

        task.spawn(function()
            local result = NLDX.GetScreenshot(theme.Name)
            if not result then
                pcall(function()
                    RunService.RenderStepped:Wait()
                end)
                result = themeThumbScreenshot(theme.preview, 480, 270)
            end
            finish(result)
        end)
    end

    local function buildCards()
        local scroll = right.Scroll
        if not scroll then return end
        local okParent = pcall(function()
            return scroll.Parent
        end)
        if not okParent or scroll.Parent == nil then return end

        for _, child in ipairs(scroll:GetChildren()) do
            if child:IsA("GuiObject") then
                child:Destroy()
            end
        end

        local order = 0
        for _, theme in ipairs(THEMES) do
            local cat = string.lower(theme.Category)
            local nm = string.lower(theme.Name)
            local okCat = (activeCat == "All") or (theme.Category == activeCat)
            local okSearch = (searchTerm == "")
                or (nm:find(searchTerm, 1, true) ~= nil)
                or (cat:find(searchTerm, 1, true) ~= nil)

            if okCat and okSearch then
                order = order + 1
                local selected = (theme.Name == NLDX.ThemeName)

                local card = new("TextButton", {
                    Size = UDim2.new(1, -6, 0, 64),
                    BackgroundColor3 = getRoleColor("Panel"),
                    Text = "",
                    AutoButtonColor = false,
                    LayoutOrder = order,
                    ZIndex = 5,
                    Parent = scroll,
                })
                addCorner(card, 8)
                local cst = addStroke(
                    card,
                    selected and getRoleColor("Accent") or getRoleColor("Stroke"),
                    selected and 2 or 1,
                    0.3
                )
                bindTheme(card, "BackgroundColor3", "Panel")

                local cached = NLDX.GetScreenshot(theme.Name)
                local thumb = new("ImageLabel", {
                    Size = UDim2.fromOffset(84, 44),
                    Position = UDim2.fromOffset(10, 10),
                    BackgroundColor3 = getRoleColor("Hover"),
                    ScaleType = Enum.ScaleType.Crop,
                    ZIndex = 6,
                    Parent = card,
                })
                addCorner(thumb, 5)
                if cached then
                    thumb.Image = cached
                else
                    new("TextLabel", {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        Text = "no preview",
                        TextColor3 = getRoleColor("SubText"),
                        TextSize = 10,
                        Font = Enum.Font.GothamMedium,
                        ZIndex = 7,
                        Parent = thumb,
                    })
                end

                new("TextLabel", {
                    Size = UDim2.new(1, -200, 0, 20),
                    Position = UDim2.new(0, 104, 0, 10),
                    BackgroundTransparency = 1,
                    Text = theme.Name,
                    TextColor3 = getRoleColor("Text"),
                    TextSize = 14,
                    Font = Enum.Font.GothamBold,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ZIndex = 6,
                    Parent = card,
                })
                new("TextLabel", {
                    Size = UDim2.new(1, -200, 0, 16),
                    Position = UDim2.new(0, 104, 0, 32),
                    BackgroundTransparency = 1,
                    Text = theme.Category .. (selected and "  •  active" or ""),
                    TextColor3 = getRoleColor("SubText"),
                    TextSize = 11,
                    Font = Enum.Font.GothamMedium,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ZIndex = 6,
                    Parent = card,
                })

                new("Frame", {
                    Size = UDim2.fromOffset(20, 20),
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -12, 0.5, 0),
                    BackgroundColor3 = theme.Accent,
                    ZIndex = 6,
                    Parent = card,
                })
                local swatch = card:FindFirstChildOfClass("Frame")
                if swatch then
                    addCorner(swatch, 5)
                end

                local cam = new("TextButton", {
                    Size = UDim2.fromOffset(26, 26),
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -44, 0.5, 0),
                    BackgroundColor3 = getRoleColor("Hover"),
                    Text = "◉",
                    TextColor3 = getRoleColor("Text"),
                    TextSize = 13,
                    Font = Enum.Font.GothamMedium,
                    AutoButtonColor = false,
                    ZIndex = 7,
                    Parent = card,
                })
                addCorner(cam, 6)
                local camSt = addStroke(cam, getRoleColor("Stroke"), 1, 0.4)

                cam.MouseButton1Click:Connect(function()
                    openScreenshotPopup(theme, cam)
                end)

                card.MouseButton1Click:Connect(function()
                    NLDX.SetTheme(theme.Name)
                end)
            end
        end

        if order == 0 then
            local empty = new("TextLabel", {
                Size = UDim2.new(1, -6, 0, 40),
                BackgroundTransparency = 1,
                Text = "No themes match the filter.",
                TextColor3 = getRoleColor("SubText"),
                TextSize = 13,
                Font = Enum.Font.GothamMedium,
                LayoutOrder = 1,
                Parent = scroll,
            })
            bindTheme(empty, "TextColor3", "SubText")
        end
    end

    -- Left column: search + categories
    left:Add("LabelHeading", { Text = "Theme browser" })

    left:Add("Textbox", {
        Placeholder = "Search themes…",
        Value = "",
        Callback = function(v)
            searchTerm = string.lower(tostring(v or ""))
            buildCards()
        end,
    })

    local categories = { "All" }
    for _, t in ipairs(THEMES) do
        local seen = false
        for _, c in ipairs(categories) do
            if c == t.Category then
                seen = true
            end
        end
        if not seen then
            table.insert(categories, t.Category)
        end
    end

    local catButtons = {}
    for _, cat in ipairs(categories) do
        table.insert(catButtons, {
            Name = cat,
            Callback = function()
                activeCat = cat
                buildCards()
            end,
        })
    end
    left:Add("ButtonRow", { Buttons = catButtons })

    left:Add("Line", {})
    left:Add("Label", {
        Text = "Click a card to apply a theme. ◉ captures a preview screenshot for the theme browser.",
        TextRole = "SubText",
        Height = 44,
    })

    NLDX.OnTheme(function()
        buildCards()
    end)

    window.RefreshThemeCards = function()
        buildCards()
    end

    buildCards()
    return tab
end

--// Cleanup -------------------------------------------------------------

local function attachCleanup(window)
    local c1 = Players.PlayerRemoving:Connect(function(plr)
        if plr == LocalPlayer then
            pcall(function()
                window:Destroy()
            end)
        end
    end)
    table.insert(window.Connections, c1)

    local c2 = LocalPlayer.CharacterAdded:Connect(function()
        pcall(function()
            if window.Gui and window.Gui.Parent == nil then
                window.Gui.Parent = PlayerGui
            end
        end)
    end)
    table.insert(window.Connections, c2)
end

--// Window wrapper: built-in tabs + config autoload ---------------------

local rawCreateWindow = createWindow

createWindow = function(opts)
    local win = rawCreateWindow(opts)
    if win and not win._built then
        win._built = true
        buildSettingsTab(win)
        buildThemeTab(win)
        attachCleanup(win)

        local saved = NLDX.LoadConfig(win.ActiveConfig)
        if saved then
            NLDX.SetConfig(saved)
        end
    end
    return win
end

--// Public API ----------------------------------------------------------

local api = {}

local function shift(fn)
    return function(a, b, c, d)
        if a == api then
            return fn(b, c, d)
        end
        return fn(a, b, c, d)
    end
end

api.CreateWindow = shift(createWindow)
api.SetTheme = shift(NLDX.SetTheme)
api.GetThemes = shift(NLDX.GetThemes)
api.GetTheme = shift(function()
    return NLDX.ThemeName
end)
api.GetConfig = shift(NLDX.GetConfig)
api.SetConfig = shift(NLDX.SetConfig)
api.SaveConfig = shift(NLDX.SaveConfig)
api.LoadConfig = shift(NLDX.LoadConfig)
api.ListConfigs = shift(NLDX.ListConfigs)
api.DeleteConfig = shift(NLDX.DeleteConfig)
api.RenameConfig = shift(NLDX.RenameConfig)
api.RegisterScreenshot = shift(NLDX.RegisterScreenshot)
api.GetScreenshot = shift(NLDX.GetScreenshot)
api.SetAccent = shift(NLDX.SetAccent)
api.ThemeThumbScreenshot = shift(themeThumbScreenshot)
api.Version = NLDX.Version
api.Themes = THEMES
api.Log = NLDX.log

return api
