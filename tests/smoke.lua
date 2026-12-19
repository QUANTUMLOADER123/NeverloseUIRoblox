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
local colorMeta = {}
colorMeta.__index = { ToHSV = function(c)
    local max, min = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
    local delta, h = max - min, 0
    if delta > 0 then
        if max == c.R then h = ((c.G - c.B) / delta) % 6
        elseif max == c.G then h = (c.B - c.R) / delta + 2
        else h = (c.R - c.G) / delta + 4 end
        h = h / 6
    end
    return h, max == 0 and 0 or delta / max, max
end }
Color3 = {
    new = function(r, g, b) return setmetatable({ R = r, G = g, B = b, __color = true }, colorMeta) end,
    fromRGB = function(r, g, b) return setmetatable({ R = r / 255, G = g / 255, B = b / 255, __color = true }, colorMeta) end,
    fromHSV = function(h, s, v)
        local i = math.floor((h % 1) * 6)
        local f = (h % 1) * 6 - i
        local p, q, t = v * (1-s), v * (1-f*s), v * (1-(1-f)*s)
        local vals = { {v,t,p}, {q,v,p}, {p,v,t}, {p,q,v}, {t,p,v}, {v,p,q} }
        local a = vals[i + 1]
        return setmetatable({ R = a[1], G = a[2], B = a[3], __color = true }, colorMeta)
    end,
}
ColorSequence = { new = function(...) return { ... } end }
ColorSequenceKeypoint = { new = function(...) return { ... } end }
NumberSequence = { new = function(...) return { ... } end }
Font = { new = function(id, weight) return { Family = id, Weight = weight } end,
    fromEnum = function(font) return { Family = font } end }
local delayed = {}
task = { defer = function(fn) fn() end, spawn = function(fn) fn() end, delay = function(_, fn) table.insert(delayed, fn) end }
local function flushDelayed()
    local pending = delayed; delayed = {}
    for _, fn in ipairs(pending) do fn() end
end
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
        or (class == "GuiObject" and (self._class == "Frame" or self._class == "CanvasGroup" or self._class == "ScrollingFrame" or self._class == "TextButton" or self._class == "TextLabel" or self._class == "TextBox" or self._class == "ImageLabel" or self._class == "ViewportFrame"))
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
local eventNames = { InputBegan = true, InputChanged = true, InputEnded = true, MouseButton1Click = true, MouseButton2Click = true, FocusLost = true, MouseEnter = true, MouseLeave = true, WindowFocusReleased = true }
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
        -- Roblox's legacy Font property changes FontFace as well.
        if key == "Font" then self._props.FontFace = Font.fromEnum(value) end
        self._props[key] = value
        if key == "Parent" and value and value._children then table.insert(value._children, self) end
        if self._signals[key] then self._signals[key]:Fire() end
    end,
}
local instances = {}
local nativeBlurSupported = false
Instance = { new = function(class)
    if class == "UIBlur" and not nativeBlurSupported then error("UIBlur unavailable") end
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
local runService = { RenderStepped = signal(), studio = false }
function runService:IsStudio() return self.studio end
workspace = Instance.new("Workspace")
workspace.CurrentCamera = camera
local tweenService = { deferred = false, pending = {} }
function tweenService:Create(object, info, properties)
    local tween = { Completed = signal(), object = object, info = info, properties = properties }
    function tween:Finish()
        if self.cancelled then return end
        for key, value in pairs(self.properties) do self.object[key] = value end
        self.Completed:Fire()
    end
    function tween:Play()
        if tweenService.deferred then table.insert(tweenService.pending, self) else self:Finish() end
    end
    function tween:Cancel() self.cancelled = true; self.Completed:Fire() end
    return tween
end
local services = { RunService = runService, TweenService = tweenService, Players = { LocalPlayer = {} }, UserInputService = input, CoreGui = Instance.new("CoreGui"), Lighting = Instance.new("Lighting") }
game = { GetService = function(_, name) assert(services[name], name); return services[name] end }

local Library = assert(loadfile("src/neverlose.lua"))()
-- These assertions correspond to menu_core.h and players_ui.h, with the
-- supplied Noto Sans FreeType metrics at scale 1; they are not render tests.
local metrics = Library._reference
assert(metrics.width == 800 and metrics.height == 613 and metrics.sidebar == 170 and metrics.header == 55)
assert(metrics.fontHeight == 18 and metrics.headingHeight == 14 and metrics.rowHeight == 24)
assert(metrics.groupWidth == 292 and metrics.innerWidth == 264 and metrics.selectWidth == 132 and metrics.columnGap == 16)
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
assert(window.Blur and window.Blur:IsA("DepthOfFieldEffect") and window.BlurMode == "Acrylic" and window.Blur.Enabled and externalBlur.Enabled)
assert(window.Blur.FarIntensity == 0 and window._blurGlass.Material == Enum.Material.Glass)
runService.RenderStepped:Fire()
assert(window._blurGlass.Parent == camera and window._blurGlass.Transparency == 0.98)
local mesh = window._blurGlass:FindFirstChildOfClass("SpecialMesh")
assert(mesh and math.abs(mesh.Scale.X - 800) < 0.0001)
assert(math.abs(mesh.Scale.Y - 568) < 0.0001)
assert(#window._blurPieces == 17)
local upperEdge = window._blurPieces[2]
assert(upperEdge.part.Parent == camera and math.abs(upperEdge.mesh.Scale.X - 768) < 0.0001)
assert(math.abs(upperEdge.mesh.Scale.Y - 2) < 0.0001 and math.abs(upperEdge.part.CFrame.Position.Y - 1) < 0.0001)
local lowerEdge = window._blurPieces[10]
assert(math.abs(lowerEdge.part.CFrame.Position.Y - 599) < 0.0001)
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
for _, piece in ipairs(window._blurPieces) do assert(piece.part.Transparency == 1) end
workspace.CurrentCamera = camera
runService.RenderStepped:Fire()
assert(window.Blur.Enabled and window._blurGlass.Parent == camera)
assert(window.Root.Size.X.Offset == 800 and window.Root.Size.Y.Offset == 613)
do
local shadow = window._shadow
assert(shadow and shadow.Parent == window.Gui and shadow.BackgroundTransparency == 1)
local shadowRings, innerRings = 0, 0
for _, child in ipairs(shadow:GetChildren()) do
    if child.Name == "ShadowRing" then
        shadowRings = shadowRings + 1
        assert(child.BackgroundTransparency == 1 and child:FindFirstChildOfClass("UIStroke"))
    elseif child.Name == "ShadowInnerRing" then
        innerRings = innerRings + 1
        assert(child.Position.X.Offset >= 0 and child.Size.X.Offset <= 0)
        assert(child:FindFirstChildOfClass("UIStroke"))
    end
end
assert(shadowRings == 5 and innerRings == 4)
local firstRing = shadow:FindFirstChild("ShadowRing")
assert(firstRing:FindFirstChildOfClass("UIStroke").Transparency > 0.85)
local originalPosition = window.Root.Position
window.Root.Position = UDim2.new(0.5, 25, 0.5, 17)
assert(shadow.Position == window.Root.Position)
window.Root.Position = originalPosition
window.Root.Visible = false; assert(not shadow.Visible)
window.Root.Visible = true; assert(shadow.Visible)
camera.ViewportSize = { X = 420, Y = 400 }
assert(math.abs(shadow:FindFirstChildOfClass("UIScale").Scale - 0.5) < 0.00001)
assert(math.abs(window.Root:FindFirstChildOfClass("UIScale").Scale - 0.5) < 0.00001)
camera.ViewportSize = { X = 1920, Y = 1080 }
assert(shadow:FindFirstChildOfClass("UIScale").Scale == 1)
end
local contentSurface = window.Root:FindFirstChild("ContentSurface")
assert(contentSurface and math.abs(contentSurface.BackgroundTransparency - (1 - 0.63 * 0.7) * 0.5) < 0.0001)
assert(contentSurface:FindFirstChildOfClass("UIStroke").Transparency == 0.765)
assert(window.Root.BackgroundColor3.R == 5/255 and window.Root.BackgroundTransparency == 0.07)
do
    local saveIcon, profileArrow
    for _, object in ipairs(instances) do
        if object.Name == "ProfileSaveIcon" then saveIcon = object end
        if object.Name == "ProfileArrow" then profileArrow = object end
    end
    assert(saveIcon and saveIcon.Position.Y.Scale == 0.5 and saveIcon.Position.Y.Offset == -7)
    assert(profileArrow and profileArrow.Position.Y.Scale == 0.5 and profileArrow.Position.Y.Offset == -6)
    local profile = saveIcon.Parent
    assert(profile.Name == "ProfileControl" and profile.Position.X.Offset == 11 and profile.Position.Y.Offset == 13)
    assert(profile.Size.X.Offset == 128 and profile.Size.Y.Offset == 30)
    assert(profile:FindFirstChild("ProfileDivider").Position.X.Offset == 35)
    local quickSave, selector = profile:FindFirstChild("QuickSavePreset"), profile:FindFirstChild("ProfileButton")
    assert(quickSave.Size.X.Offset == 35 and selector.Position.X.Offset == 35 and selector.Size.X.Offset == -35)
    window:SetProfile("Unnamed"); assert(profile.Size.X.Offset == 142)
    window:SetProfile(string.rep("W", 64)); assert(profile.Size.X.Offset == 265)
    local scope = profile.Parent:FindFirstChild("ProfileScope")
    assert(scope.Position.X.Offset >= profile.Position.X.Offset + profile.Size.X.Offset)
    window:SetProfile("Default"); assert(profile.Size.X.Offset == 128)
    quickSave.MouseButton1Click:Fire(); assert(window._presets.Default and not window._popup)
    assert(window:DeletePreset("Default"))
    quickSave.MouseEnter:Fire(); assert(quickSave.BackgroundTransparency == 0.45)
    quickSave.MouseLeave:Fire(); assert(quickSave.BackgroundTransparency == 1)
end
local tab = window:CreateTab({ Name = "Main", Category = "GENERAL" })
assert(tab._navIcon:IsA("ImageLabel") and tab._navIcon.Image:find("rbxassetid://", 1, true))
assert(tab._navText.FontFace.Family == "rbxassetid://12187370747" and tab._navText.FontFace.Weight == Enum.FontWeight.Medium)
local sidebar = window.Root:FindFirstChild("Sidebar")
do
    local subtitle = sidebar and sidebar:FindFirstChild("Subtitle")
    assert(subtitle and subtitle.Text == "Fling Things and People" and subtitle.FontFace.Family == "rbxassetid://12187370747")
end
local logoFrame = sidebar and sidebar:FindFirstChild("Logo")
local referenceLogoFrame = logoFrame and logoFrame:FindFirstChild("ReferenceLogo")
assert(referenceLogoFrame and referenceLogoFrame.Size.X.Offset == 23 and referenceLogoFrame:FindFirstChild("ReferenceLogoPixel"))
local parent = window:CreateTab({ Name = "Visuals" })
assert(parent._navText.TextSize == 15 and parent._navIcon.Image == "")
assert(parent._navIcon.Position.Y.Scale == 0.5 and parent._navIcon.Position.Y.Offset == -7)
for _, pixel in ipairs(parent._navIcon:GetChildren()) do
    if pixel.Name == "ReferenceGlyphPixel" then
        assert(pixel.Position.X.Scale == 0 and pixel.Position.Y.Scale == 0)
        assert(pixel.Position.X.Offset % 1 == 0 and pixel.Position.Y.Offset % 1 == 0)
    end
end
local glyphPixel = parent._navIcon:FindFirstChild("ReferenceGlyphPixel")
assert(glyphPixel and glyphPixel:IsA("Frame"))
local glyphTint = Color3.fromRGB(30, 160, 230)
parent._navIcon.ImageColor3 = glyphTint; assert(glyphPixel.BackgroundColor3 == glyphTint)
parent._navIcon.ImageTransparency = 1; assert(glyphPixel.BackgroundTransparency == 1)
parent._navIcon.ImageTransparency = 0.4
local later = window:CreateTab({ Name = "Later" })
assert(later._navText.TextTransparency == 0.4 and later._navIcon.ImageTransparency == 0.4)
assert(tab._button.BackgroundTransparency == 0.32)
local nested = parent:CreateSubTab({ Name = "Players", Icon = "user" })
local nested2 = parent:CreateSubTab({ Name = "World", Icon = "globe" })
assert(not nested._navSlot.Visible and nested._navSlot.LayoutOrder > parent._navSlot.LayoutOrder)
assert(nested2._navSlot.LayoutOrder < later._navSlot.LayoutOrder)
nested:Select()
assert(parent._expanded and nested._navSlot.Visible and nested._navSlot.Size.Y.Offset == 32 and nested._navText.TextTransparency == 0 and nested._page.Visible and not tab._page.Visible)
parent._button.MouseButton1Click:Fire()
assert(not parent._expanded and not nested._navSlot.Visible and nested._navSlot.Size.Y.Offset == 0 and parent._page.Visible)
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
-- Animation is local to the clone. Prefer the first equipped emote, fall back
-- to the avatar idle on load failure, and cancel work on stale previews.
do
    local animatedPreview = nested:CreatePreview({})
    local animSource = Instance.new("Model")
    local sourceHumanoid = Instance.new("Humanoid"); sourceHumanoid.Parent = animSource
    local description = { IdleAnimation = 87654 }
    function description:GetEquippedEmotes() return { { Name = "Later", Slot = 4 }, { Name = "First", Slot = 1 } } end
    function description:GetEmotes() return { First = { 12345 }, Later = { 45678 } } end
    function description:Destroy() self.destroyed = true end
    sourceHumanoid.GetAppliedDescription = function() return description end
    local root, moving, lastTrack, ids, failEmote
    ids = {}
    function methods:LoadAnimation(animation)
        table.insert(ids, animation.AnimationId)
        if failEmote and animation.AnimationId == "rbxassetid://12345" then error("not available") end
        local track = {}
        function track:Play() self.played = true end
        function track:Stop() self.stopped = true end
        function track:Destroy() self.destroyed = true end
        lastTrack = track
        return track
    end
    animSource.Clone = function()
        local model = Instance.new("Model")
        root = Instance.new("Part"); root.Name = "HumanoidRootPart"; root.CFrame = CFrame.new(0); root.Parent = model
        moving = Instance.new("Part"); moving.CFrame = CFrame.new(0)
        local joint = Instance.new("Motor6D"); joint.Part0 = root; joint.Part1 = moving
        joint.C0 = CFrame.new(0); joint.C1 = CFrame.new(0)
        local humanoid = Instance.new("Humanoid"); humanoid.Parent = model
        model.GetDescendants = function() return { root, moving, joint, humanoid } end
        model.GetBoundingBox = function() return { Position = Vector3.new(0,0,0) }, Vector3.new(2,5,2) end
        model.GetPivot = function() return { LookVector = Vector3.new(0,0,-1) } end
        return model
    end
    assert(animatedPreview:SetModel(animSource))
    assert(ids[1] == "rbxassetid://12345" and lastTrack.played and lastTrack.Looped)
    assert(root.Anchored and not moving.Anchored and description.destroyed)
    local oldTrack, oldAnimation = lastTrack, animatedPreview._animation
    animatedPreview:SetModel(nil)
    assert(oldTrack.stopped and oldTrack.destroyed and oldAnimation._destroyed)
    failEmote = true
    assert(animatedPreview:SetModel(animSource))
    assert(ids[2] == "rbxassetid://12345" and ids[3] == "rbxassetid://87654")
    assert(lastTrack.played and lastTrack.Priority == Enum.AnimationPriority.Idle)
    sourceHumanoid.GetAppliedDescription = function() return nil end
    local animate = Instance.new("Folder"); animate.Name = "Animate"; animate.Parent = animSource
    local idleFolder = Instance.new("Folder"); idleFolder.Name = "idle"; idleFolder.Parent = animate
    local idleClip = Instance.new("Animation"); idleClip.Name = "Animation1"; idleClip.AnimationId = "rbxassetid://98765"; idleClip.Parent = idleFolder
    assert(animatedPreview:SetModel(animSource) and ids[4] == "rbxassetid://98765" and lastTrack.played)
    local queue = {}
    local previousSpawn = task.spawn; task.spawn = function(fn) table.insert(queue, fn) end
    assert(animatedPreview:SetModel(animSource)); local previousCount = #ids
    animatedPreview:Destroy(); queue[1]()
    assert(#ids == previousCount)
    task.spawn = previousSpawn
    local stillPreview = nested:CreatePreview({ Animate = false })
    local count = #ids
    assert(stillPreview:SetModel(animSource) and #ids == count and root.Anchored and moving.Anchored)
    stillPreview:Destroy(); methods.LoadAnimation = nil
end
local boxedPreview = nested:CreatePreview({ ESPBox = true })
local espBox = boxedPreview.Frame:FindFirstChild("ESPBox")
assert(espBox and espBox.Position.X.Offset == 60 and espBox.Position.Y.Offset == 64)
assert(espBox:FindFirstChild("HealthBar") and espBox:FindFirstChild("ArmorBar"))
boxedPreview:Destroy()
-- 3DModel/2DPlayer: generic preview panels (aliases + groupbox + avatar card).
do
    local aliasPreview = nested["3DModel"]({ Title = "Any", Height = 200 })
    assert(aliasPreview.Viewport:IsA("ViewportFrame") and aliasPreview.Frame.Name == "CharacterPreview")
    assert(aliasPreview.Frame:FindFirstChild("PreviewPanel") and not aliasPreview.Frame:FindFirstChild("ESPBox"))
    assert(not aliasPreview:SetModel("definitely-not-a-model"))
    aliasPreview:Destroy()
    local boxless = nested:Model3D({ Model = nil })
    assert(boxless.Frame:FindFirstChild("PreviewPanel"))
    boxless:Destroy()
    local alias2 = nested["2DPlayer"]({ Title = "Card", Player = "venade14", Height = 160 })
    assert(alias2.Frame.Name == "Player2D" and alias2.Avatar and alias2.Avatar.Image == "")
    local panel = alias2.Avatar.Parent
    local nameLabel
    for _, child in ipairs(panel:GetChildren()) do
        if child.Name == "Player2DName" then nameLabel = child end
    end
    assert(nameLabel and nameLabel.Text == "venade14")
    alias2:SetPlayer(nil)
    assert(nameLabel.Text == "Player")
    alias2:SetName("Renamed"); alias2:SetStatus("Online"); alias2:SetVisible(false); alias2:SetVisible(true)
    alias2:Destroy(); alias2:Destroy()
end
-- Account popup: the sidebar profile opens the account rows and scale submenu.
do
    local sidebarButton
    for _, object in ipairs(instances) do
        if object.Name == "SidebarProfileButton" and not object._destroyed then sidebarButton = object end
    end
    assert(sidebarButton)
    sidebarButton.MouseButton1Click:Fire()
    assert(window._popup and window._popup.kind == "Account" and window._popup.placement == "right" and window._popup.anchorAlign == "bottom")
    local accountFrame = window._popup.frame
    assert(accountFrame.Name == "AccountPopup")
    local menuRow, toggleHit
    for _, child in ipairs(accountFrame:GetChildren()) do
        if child.Name == "AccountRowMenuScale" then menuRow = child end
        if child.Name == "AccountToggleHit" and not toggleHit then toggleHit = child end
    end
    assert(menuRow and toggleHit)
    toggleHit.MouseButton1Click:Fire()
    assert(window.Account.Style == false)
    toggleHit.MouseButton1Click:Fire()
    assert(window.Account.Style == true)
    menuRow.MouseButton1Click:Fire()
    local menuItem
    for _, child in ipairs(accountFrame:GetChildren()) do
        if child.Name == "AccountMenu" then
            for _, item in ipairs(child:GetChildren()) do
                if item.Name == "AccountMenuItem" and item.Text == "100%" then menuItem = item end
            end
        end
    end
    assert(menuItem)
    menuItem.MouseButton1Click:Fire()
    assert(window.Account.MenuScale == "100%")
    window._closePopup()
end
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
do
local brokenSource = Instance.new("Model"); brokenSource.Clone = function() error("clone failed") end
assert(not autoPreview:SetModel(brokenSource) and autoPreview._model == oldClone and not oldClone._destroyed)
player.CharacterAdded:Fire(brokenSource); assert(cloneCount == 1 and autoPreview._model == oldClone)
end
player.CharacterAdded:Fire(respawnSource)
assert(cloneCount == 2 and oldClone._destroyed and autoPreview._model ~= oldClone)
autoPreview:Destroy()
player.CharacterAdded:Fire(respawnSource)
assert(cloneCount == 2)
player.Character, player.CharacterAdded, player.CharacterAppearanceLoaded = nil, nil, nil
do
local playerSection = nested:CreateSection({ Name = "Player dropdowns" })
playerSection:Dropdown({ Name = "Material", Items = { "Off", "Glow" } })
local playerRow = playerSection._entries[#playerSection._entries].object
local playerButton = playerRow:FindFirstChild("DropdownButton")
playerButton.AbsolutePosition = { X = 300, Y = 100 }; playerButton.AbsoluteSize = { X = 134, Y = 24 }
playerButton.MouseButton1Click:Fire()
assert(window._popup.width == 134 and window._popup.height == 58 and window._popup.placement == "below")
local playerScroll = window._popup.frame:FindFirstChildOfClass("ScrollingFrame")
local playerOption
for _, child in ipairs(playerScroll:GetChildren()) do if child.Name == "DropdownOption" then playerOption = child; break end end
local playerCaption, playerMark
for _, child in ipairs(playerOption:GetChildren()) do
    if child:IsA("TextLabel") then playerCaption = child elseif child:IsA("ImageLabel") then playerMark = child end
end
assert(playerCaption.TextSize == 15 and playerCaption.FontFace.Weight == Enum.FontWeight.Medium and playerCaption.Position.X.Offset == 12 and playerMark == nil)
window._closePopup()
playerSection:MultiDropdown({ Name = "Flags", Items = { "Visible", "Hidden" } })
local multiPlayerRow = playerSection._entries[#playerSection._entries].object
multiPlayerRow.AbsolutePosition = { X = 200, Y = 100 }; multiPlayerRow.AbsoluteSize = { X = 268, Y = 24 }
local playerMultiButton = multiPlayerRow:FindFirstChild("DropdownButton")
playerMultiButton.AbsolutePosition = { X = 300, Y = 100 }; playerMultiButton.AbsoluteSize = { X = 134, Y = 24 }; playerMultiButton.MouseButton1Click:Fire()
assert(window._popup.placement == "below" and window._popup.frame.Position.X.Offset == 300)
assert(window._popup.frame.Position.Y.Offset == 129)
window._closePopup()
end
tab:Select()
local section = tab:CreateSection({ Name = "Controls", Side = "Right" })
assert(section._wrapper.Parent.Position.X.Offset == 323 and section._wrapper.Parent.Position.Y.Offset == 15)
assert(section._wrapper.Parent.Size.X.Offset == 292)
do
    local leftSection = tab:CreateSection({ Name = "Left", Side = "Left" })
    local left = leftSection._wrapper.Parent
    assert(left.Position.X.Offset == 15 and left.Size.X.Offset == 292)
    assert(section._wrapper.Parent.Position.X.Offset - (left.Position.X.Offset + left.Size.X.Offset) == 16)
end
local panel
for _, child in ipairs(section._wrapper:GetChildren()) do
    if child:IsA("Frame") then panel = child end
end
assert(panel and panel.BackgroundTransparency == 0.147)
assert(panel:FindFirstChildOfClass("UIStroke").Transparency == 0.765)
local panelPadding, panelLayout = panel:FindFirstChildOfClass("UIPadding"), panel:FindFirstChildOfClass("UIListLayout")
assert(panelPadding.PaddingTop.Offset == 7 and panelPadding.PaddingBottom.Offset == 7 and panelPadding.PaddingLeft.Offset == 14)
assert(panelLayout.Padding.Offset == 15)
local calls, lastToggle = 0, nil
local toggle = section:Toggle({ Flag = "t", Default = true, Callback = function(v) calls = calls + 1; lastToggle = v end })
assert(toggle:Get() == true and window.Flags.t == true and calls == 0)
toggle:Set(false)
assert(toggle:Get() == false and Library.Flags.t == false and calls == 1 and lastToggle == false)
toggle:Set(true, true)
assert(calls == 1)
local slider = section:Slider({ Flag = "s", Min = 0, Max = 10, Step = 2, Default = 5 })
assert(slider:Get() == 6)
local sliderRow = section._entries[#section._entries].object
local sliderHit, sliderValue = sliderRow:FindFirstChild("SliderHit"), sliderRow:FindFirstChild("SliderValue")
assert(sliderHit and sliderValue and sliderHit.Position.X.Offset == -132 and sliderValue.Size.Y.Offset == 24)
sliderValue.TextBounds = { X = 40, Y = 12 }
assert(sliderValue.Size.X.Offset == 52 and sliderHit.Size.X.Offset == 68)
slider:Set(50); assert(slider:Get() == 10)
slider:Set(-5); assert(slider:Get() == 0)
sliderValue.Text = "9"; sliderValue.FocusLost:Fire(); assert(slider:Get() == 10)
sliderValue.Text = "invalid"; sliderValue.FocusLost:Fire(); assert(slider:Get() == 10 and tonumber(sliderValue.Text) == 10)
do
tweenService.deferred = true; tweenService.pending = {}
slider:Set(2); assert(slider:Get() == 2 and window.Flags.s == 2)
local firstSliderTween = tweenService.pending[#tweenService.pending]
assert(firstSliderTween.object == slider._sliderMotion and firstSliderTween.info[1] == 0.12 and firstSliderTween.properties.Value == 0.2)
slider:Set(8); assert(firstSliderTween.cancelled and slider:Get() == 8)
local secondSliderTween = tweenService.pending[#tweenService.pending]
secondSliderTween:Finish(); assert(math.abs(slider._sliderMotion.Value - 0.8) < 0.0001)
tweenService.deferred = false; tweenService.pending = {}
end
local dropdown = section:Dropdown({ Flag = "d", Items = { "A", "B" }, Default = "B" })
assert(dropdown:Get() == "B")
local trigger
for _, object in ipairs(instances) do if object.Name == "DropdownButton" then trigger = object end end
assert(trigger and trigger.Position.X.Scale == 1 and trigger.Position.X.Offset == -132 and trigger.Size.X.Offset == 132)
assert(trigger:FindFirstChild("DropdownArrow").Position.Y.Offset == -6)
assert(math.abs(trigger.BackgroundTransparency - (1 - 0.470588267) * 0.5) < 0.000001)
trigger.AbsolutePosition = { X = 300, Y = 100 }; trigger.AbsoluteSize = { X = 134, Y = 24 }
assert(section._entries[1].object.Size.Y.Offset == 24)
assert(not section._entries[1].separator.Visible and section._entries[2].separator.Visible)
assert(section._entries[2].separator.BackgroundTransparency == 0.53)
local controlLabel
for _, child in ipairs(section._entries[1].object:GetChildren()) do if child:IsA("TextLabel") then controlLabel = child end end
assert(controlLabel and controlLabel.TextSize == 15 and controlLabel.FontFace.Weight == Enum.FontWeight.Medium)
trigger.MouseButton1Click:Fire()
assert(window._popup and window._popup.frame.Name == "DropdownPopup")
assert(window._popup.frame.Parent.Name == "PopupLayer")
assert(window._popup.width == 140 and window._popup.height == 58)
assert(window._popup.frame.Position.X.Offset == 300 and window._popup.frame.Position.Y.Offset == 129)
assert(section._entries[3].object == trigger.Parent) -- dropdown stays one row
local popup = window._popup
local options = popup.frame._children
local scroll
for _, child in ipairs(options) do if child:IsA("ScrollingFrame") then scroll = child end end
assert(scroll)
local firstOption
for _, child in ipairs(scroll._children) do if child:IsA("TextButton") then firstOption = child; break end end
assert(firstOption)
do
local firstCaption, firstMark
for _, child in ipairs(firstOption:GetChildren()) do
    if child:IsA("TextLabel") then firstCaption = child elseif child:IsA("ImageLabel") then firstMark = child end
end
assert(firstCaption and firstCaption.Position.X.Offset == 12 and firstMark == nil)
assert(firstOption:FindFirstChildOfClass("UICorner").CornerRadius.Offset == 6)
assert(popup.frame:FindFirstChildOfClass("UICorner").CornerRadius.Offset == 10)
end
firstOption.MouseButton1Click:Fire()
assert(dropdown:Get() == "A" and window._popup == nil and popup.frame._destroyed)
-- At the bottom edge, the popup flips above instead of leaving the screen.
trigger.AbsolutePosition = { X = 300, Y = 570 }
trigger.MouseButton1Click:Fire()
assert(window._popup.frame.Position.Y.Offset == 507)
window._closePopup()
trigger.AbsolutePosition = { X = 300, Y = 100 }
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
local alphaEvents, colorEvents = 0, 0
local tintToggle = section:Toggle({ Name = "Tint toggle", Color = swatchColor, ColorFlag = "swatch", AlphaFlag = "swatch_alpha",
    AlphaCallback = function() alphaEvents = alphaEvents + 1 end, ColorCallback = function() colorEvents = colorEvents + 1 end })
assert(tintToggle:GetColor() == swatchColor and window.Flags.swatch == swatchColor)
assert(window.Flags.swatch_alpha == 1 and alphaEvents == 0 and colorEvents == 0)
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
assert(swatch and swatch.Size.X.Offset == 16 and swatch.Size.Y.Offset == 16)
swatch.AbsolutePosition = { X = 150, Y = 120 }; swatch.AbsoluteSize = { X = 16, Y = 16 }
swatch.MouseButton1Click:Fire()
assert(window._popup and window._popup.frame.Name == "ColorPickerPopup")
assert(window._popup.frame.Position.X.Offset == 150 and window._popup.frame.Position.Y.Offset == 141)
local picker = window._popup.frame
assert(picker.BackgroundTransparency == 0)
assert(picker.Size.X.Offset == 283 * 0.75 and picker.Size.Y.Offset == 288 * 0.75)
local sv, hue, opacity = picker:FindFirstChild("SaturationValue"), picker:FindFirstChild("HueBar"), picker:FindFirstChild("OpacityBar")
assert(sv and sv.Size.X.Offset == 245 * 0.75 and sv.Size.Y.Offset == 245 * 0.75 and hue.Position.X.Offset == 265 * 0.75 and hue.Position.Y.Offset == 10 * 0.75 and hue.Size.X.Offset == 8 * 0.75 and hue.Size.Y.Offset == 245 * 0.75 and opacity.Position.Y.Offset == 267 * 0.75)
assert(sv:FindFirstChild("SVWhite"):FindFirstChildOfClass("UICorner"))
assert(sv:FindFirstChild("SVBlack"):FindFirstChildOfClass("UICorner"))
assert(hue.BackgroundColor3.R == 1 and hue.BackgroundColor3.G == 1 and hue.BackgroundColor3.B == 1)
assert(hue:FindFirstChildOfClass("UIGradient").Rotation == 90)
assert(picker:FindFirstChild("HueMarker").Position.X.Offset == 269 * 0.75)
assert(picker:FindFirstChild("SVMarker").Size.X.Offset == 16 * 0.75 and picker:FindFirstChild("HueMarker").Size.X.Offset == 20 * 0.75)
assert(picker:FindFirstChild("OpacityMarker").Size.X.Offset == 14 * 0.75)
opacity.AbsolutePosition = { X = 100, Y = 300 }; opacity.AbsoluteSize = { X = 245 * 0.75, Y = 8 * 0.75 }
local mouse = { UserInputType = Enum.UserInputType.MouseButton1, Position = { X = 100 + 245 * 0.75 / 2, Y = 303 } }
opacity.InputBegan:Fire(mouse); input.InputEnded:Fire(mouse)
assert(math.abs(tintToggle:GetAlpha() - 0.5) < 0.00001)
assert(alphaEvents > 0)
tintToggle:SetColor(Color3.fromRGB(255, 0, 0)); tintToggle:SetAlpha(1)
sv.AbsolutePosition = { X = 100, Y = 100 }; sv.AbsoluteSize = { X = 245 * 0.75, Y = 245 * 0.75 }
local touch = { UserInputType = Enum.UserInputType.Touch, Position = { X = 100 + 245 * 0.75 / 2, Y = 100 + 245 * 0.75 / 2 } }
sv.InputBegan:Fire(touch); assert(math.abs(tintToggle:GetColor().R - 0.5) < 0.00001)
touch.Position = { X = 100 + 245 * 0.75, Y = 100 }; input.InputChanged:Fire(touch); input.InputEnded:Fire(touch)
assert(math.abs(tintToggle:GetColor().R - 1) < 0.00001)
hue.AbsolutePosition = { X = 100, Y = 200 }; hue.AbsoluteSize = { X = 8 * 0.75, Y = 245 * 0.75 }
local hueTouch = { UserInputType = Enum.UserInputType.Touch, Position = { X = 103, Y = 200 + 245 * 0.75 / 3 } }
hue.InputBegan:Fire(hueTouch); input.InputEnded:Fire(hueTouch)
assert(tintToggle:GetColor().G > 0.99 and tintToggle:GetColor().R < 0.01)
assert(colorEvents > 0)
-- Retargeting a marker cancels the previous tween while values update immediately.
do
tweenService.deferred = true; tweenService.pending = {}
touch.Position = { X = 200, Y = 200 }; sv.InputBegan:Fire(touch)
local markerMotion = tweenService.pending[#tweenService.pending]
assert(markerMotion and markerMotion.object == picker:FindFirstChild("SVMarker"))
touch.Position = { X = 300, Y = 120 }; input.InputChanged:Fire(touch)
local markerMotion2 = tweenService.pending[#tweenService.pending]
assert(markerMotion.cancelled and markerMotion2 ~= markerMotion)
assert(math.abs(tintToggle:GetColor().G - (1 - 20/(245 * 0.75))) < 0.00001)
input.InputEnded:Fire(touch)
markerMotion2:Finish(); tweenService.deferred = false; tweenService.pending = {}
end
assert(not picker:FindFirstChild("HexInput") and not picker:FindFirstChild("ColorFormat")
    and not picker:FindFirstChild("ColorComponent1") and not picker:FindFirstChild("OpacityInput")
    and not picker:FindFirstChild("SaveColor") and not picker:FindFirstChild("SavedColors"))
do
    tweenService.deferred = true; tweenService.pending = {}
    touch.Position = { X = 220, Y = 140 }; sv.InputBegan:Fire(touch)
    local motionOnClose = tweenService.pending[#tweenService.pending]
    swatch.MouseButton1Click:Fire(); assert(not window._popup and not picker._destroyed)
    assert(motionOnClose and motionOnClose.cancelled)
    local closeFade = tweenService.pending[#tweenService.pending]
    assert(closeFade and closeFade.object == picker); closeFade:Finish()
    assert(picker._destroyed)
    tweenService.deferred = false; tweenService.pending = {}
end
local eventsAfterClose = colorEvents
input.InputChanged:Fire({ UserInputType = Enum.UserInputType.MouseMovement, Position = { X = 0, Y = 0 } })
assert(colorEvents == eventsAfterClose)
-- Right-click on a color swatch opens the Copy/Paste clipboard popup.
swatch.MouseButton2Click:Fire()
assert(window._popup and window._popup.frame.Name == "ColorClipboardPopup")
local clipPopup = window._popup.frame
assert(clipPopup:FindFirstChild("ColorClipboardCopy") and clipPopup:FindFirstChild("ColorClipboardPaste"))
tintToggle:SetColor(Color3.fromRGB(10, 20, 30)); tintToggle:SetAlpha(0.5)
clipPopup:FindFirstChild("ColorClipboardCopy").MouseButton1Click:Fire()
assert(not window._popup and window._colorClipboard == "#0A141E80")
tintToggle:SetColor(Color3.fromRGB(0, 0, 0)); tintToggle:SetAlpha(1)
swatch.MouseButton2Click:Fire()
window._popup.frame:FindFirstChild("ColorClipboardPaste").MouseButton1Click:Fire()
assert(math.floor(tintToggle:GetColor().R * 255 + 0.5) == 10 and math.abs(tintToggle:GetAlpha() - 128/255) < 0.0001)

-- Element settings: "..." button opens the settings popup; Popper row opens it too.
local function findDesc(root, name)
    local direct = root:FindFirstChild(name)
    if direct then return direct end
    for _, child in ipairs(root:GetChildren()) do
        local found = findDesc(child, name)
        if found then return found end
    end
    return nil
end
local settingsToggle = section:Toggle({ Name = "Grenade Trajectory", Flag = "grenade_enabled", Default = true,
    Settings = {
        { Type = "Toggle", Name = "Future Ticks", Flag = "future_ticks", Default = true },
        { Type = "Slider", Name = "Duration", Flag = "duration", Min = 0, Max = 15, Step = 1, Default = 1, Suffix = "t" },
        { Type = "Multi", Name = "Flags", Flag = "flags", Options = { "Icon", "Text", "Progress Bar" }, Default = { "Text" } },
        { Type = "Combo", Name = "Mode", Flag = "mode", Options = { "A", "B" }, Default = "B" },
    } })
assert(settingsToggle:Get() == true and window.Flags.grenade_enabled == true)
local settingsRow = section._entries[#section._entries].object
local settingsButton = settingsRow:FindFirstChild("SettingsButton")
assert(settingsButton)
settingsButton.MouseButton1Click:Fire()
assert(window._popup and window._popup.frame.Name == "SettingsPopup")
local settingsPopup = window._popup.frame
assert(settingsPopup:FindFirstChild("SettingsCard") and window.Flags.future_ticks == true and window.Flags.duration == 1)
local toggleHit = findDesc(settingsPopup, "SettingsToggleHit")
assert(toggleHit); toggleHit.MouseButton1Click:Fire()
assert(window.Flags.future_ticks == false)
local sliderTrack = findDesc(settingsPopup, "SettingsSliderTrack")
assert(sliderTrack)
sliderTrack.AbsolutePosition = { X = 100, Y = 100 }; sliderTrack.AbsoluteSize = { X = 100, Y = 4 }
sliderTrack.InputBegan:Fire({ UserInputType = Enum.UserInputType.MouseButton1, Position = { X = 150, Y = 102 } })
input.InputEnded:Fire({ UserInputType = Enum.UserInputType.MouseButton1, Position = { X = 150, Y = 102 } })
assert(window.Flags.duration == 8)
local modeA
local pillCount = 0
local function scanPills(root)
    for _, child in ipairs(root:GetChildren()) do
        if child.Name == "SettingsPill" and not child._destroyed then
            pillCount = pillCount + 1
            if child.Text == "A" then modeA = child end
        end
        scanPills(child)
    end
end
scanPills(settingsPopup)
assert(pillCount == 5 and modeA)
modeA.MouseButton1Click:Fire(); assert(window.Flags.mode == "A")
local flagsBefore = #window.Flags.flags
local iconPill
local function scanIcon(root)
    for _, child in ipairs(root:GetChildren()) do
        if child.Name == "SettingsPill" and child.Text == "Icon" then iconPill = child end
        scanIcon(child)
    end
end
scanIcon(settingsPopup)
assert(iconPill); iconPill.MouseButton1Click:Fire()
assert(#window.Flags.flags == flagsBefore + 1)
settingsButton.MouseButton1Click:Fire(); assert(not window._popup)
-- Popper: arrow row opens the same settings popup; no "..." button on it.
local popper = section:Popper({ Name = "World ESP",
    Settings = { { Type = "Toggle", Name = "Grenade Proximity Warnings", Flag = "world_warn", Default = true } } })
local popperRow = section._entries[#section._entries].object
assert(popperRow:FindFirstChild("PopperRow") and popperRow:FindFirstChild("PopperArrow"))
popperRow:FindFirstChild("PopperRow").MouseButton1Click:Fire()
assert(window._popup and window._popup.frame.Name == "SettingsPopup" and window.Flags.world_warn == true)
assert(not popperRow:FindFirstChild("SettingsButton"))
popperRow:FindFirstChild("PopperRow").MouseButton1Click:Fire(); assert(not window._popup)
-- Settings of an element with a colorpicker live inside the picker (no "..." button).
local pickerSettings = section:Dropdown({ Name = "PS", Items = { "A" }, Flag = "ps_item",
    Color = Color3.fromRGB(9, 9, 9), ColorFlag = "ps_color",
    Settings = { { Type = "Slider", Name = "Inner", Flag = "inner", Min = 0, Max = 10, Default = 2 } } })
local psRow = section._entries[#section._entries].object
assert(not psRow:FindFirstChild("SettingsButton"))
psRow:FindFirstChild("ColorSwatch").MouseButton1Click:Fire()
assert(window._popup and window._popup.frame.Name == "ColorPickerPopup")
assert(window._popup.frame:FindFirstChild("SettingsCard") and not window._popup.frame:FindFirstChild("HexInput"))
assert(window.Flags.inner == 2)
psRow:FindFirstChild("ColorSwatch").MouseButton1Click:Fire(); assert(not window._popup)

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
local multiCallbacks, lastMulti = 0, nil
local multi = section:MultiDropdown({ Name = "Hitboxes", Flag = "multi", Items = { "Head", "Chest", "Legs" }, Default = { "Chest" },
    Callback = function(v) multiCallbacks = multiCallbacks + 1; lastMulti = v end })
assert(#multi:Get() == 1 and multi:Get()[1] == "Chest" and window.Flags.multi[1] == "Chest")
local detached = multi:Get(); detached[1] = "Legs"; assert(multi:Get()[1] == "Chest")
window.Flags.multi[1] = "Head"; assert(multi:Get()[1] == "Chest")
multi:Set({ "Legs", "Head", "Head", "invalid" }); assert(multiCallbacks == 1 and #multi:Get() == 2 and multi:Get()[1] == "Head")
lastMulti[1] = "modified"; assert(multi:Get()[1] == "Head")
local multiRow = section._entries[#section._entries].object
local multiButton = multiRow:FindFirstChild("DropdownButton"); multiButton.MouseButton1Click:Fire()
assert(window._popup and window._popup.frame.Name == "DropdownPopup")
local multiScroll
for _, child in ipairs(window._popup.frame:GetChildren()) do if child:IsA("ScrollingFrame") then multiScroll = child end end
local multiOptions = {}
for _, child in ipairs(multiScroll:GetChildren()) do if child.Name == "DropdownOption" then table.insert(multiOptions, child) end end
assert(#multiOptions == 3)
do
local headCaption, headMark, chestCaption, chestMark
for _, child in ipairs(multiOptions[1]:GetChildren()) do
    if child:IsA("TextLabel") then headCaption = child elseif child:IsA("ImageLabel") then headMark = child end
end
for _, child in ipairs(multiOptions[2]:GetChildren()) do
    if child:IsA("TextLabel") then chestCaption = child elseif child:IsA("ImageLabel") then chestMark = child end
end
assert(headCaption.Position.X.Offset == 34 and chestCaption.Position.X.Offset == 34)
assert(headMark and headMark.Visible and chestMark and not chestMark.Visible)
end
multiOptions[1].MouseButton1Click:Fire(); assert(window._popup and #multi:Get() == 1 and multi:Get()[1] == "Legs")
multiOptions[2].MouseButton1Click:Fire(); assert(window._popup and #multi:Get() == 2 and multi:Get()[1] == "Chest")
multiButton.MouseButton1Click:Fire(); assert(not window._popup)
multi:Refresh({ "Legs", "Feet" }); assert(#multi:Get() == 1 and multi:Get()[1] == "Legs")
multi:Set({}); assert(#multi:Get() == 0)
local textbox = section:Textbox({ Flag = "text", Default = "abc" })
textbox:Set(42); assert(textbox:Get() == "42" and window.Flags.text == "42")
local color = section:Colorpicker({ Name = "Tint", Flag = "tint", Default = Color3.fromRGB(10, 20, 30), Alpha = 0.8, AlphaFlag = "tint_alpha" })
assert(math.floor(color:Get().R * 255 + 0.5) == 10 and color:GetAlpha() == 0.8 and window.Flags.tint_alpha == 0.8)
color:SetAlpha(0.4); assert(window.Flags.tint_alpha == 0.4)
local standaloneSwatch = section._entries[#section._entries].object:FindFirstChild("ColorSwatch")
assert(standaloneSwatch); standaloneSwatch.MouseButton1Click:Fire(); assert(window._popup.frame.Name == "ColorPickerPopup")
standaloneSwatch.MouseButton1Click:Fire(); assert(not window._popup)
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
local stateEvents, lastState, modeEvents = 0, nil, 0
local modalKey = section:Keybind({ Name = "Mode key", Default = Enum.KeyCode.X, Mode = "Toggle", ActiveFlag = "active", ModeFlag = "mode",
    Callback = function(_, active) stateEvents = stateEvents + 1; lastState = active end,
    ModeChanged = function() modeEvents = modeEvents + 1 end })
assert(modalKey:GetMode() == "Toggle" and not modalKey:IsActive() and window.Flags.mode == "Toggle" and window.Flags.active == false)
local press = { KeyCode = Enum.KeyCode.X, UserInputType = Enum.UserInputType.Keyboard }
input.InputBegan:Fire(press, false); assert(modalKey:IsActive() and lastState == true and stateEvents == 1)
input.InputBegan:Fire(press, false); assert(stateEvents == 1)
input.InputEnded:Fire(press); input.InputBegan:Fire(press, false); assert(not modalKey:IsActive() and stateEvents == 2)
input.InputEnded:Fire(press)
local keyRow = section._entries[#section._entries].object
local modeButton = keyRow:FindFirstChild("KeybindMode"); modeButton.MouseButton1Click:Fire()
assert(window._popup.frame.Name == "KeybindModePopup")
assert(window._popup.frame:FindFirstChildOfClass("UICorner").CornerRadius.Offset == 8)
local holdChoice
for _, child in ipairs(window._popup.frame:GetChildren()) do if child.Name == "KeybindModeOption" and child.Text == "Hold" then holdChoice = child end end
assert(holdChoice); holdChoice.MouseButton1Click:Fire()
assert(modalKey:GetMode() == "Hold" and window.Flags.mode == "Hold" and modeEvents == 1 and not window._popup)
input.InputBegan:Fire(press, false); assert(modalKey:IsActive() and lastState == true)
input.InputEnded:Fire(press); assert(not modalKey:IsActive() and lastState == false)
input.InputBegan:Fire(press, false); assert(modalKey:IsActive())
input.WindowFocusReleased:Fire(); assert(not modalKey:IsActive() and lastState == false)
-- Snapshots contain only registered flags and validate every value before applying.
local snapshot = window:ExportConfig()
assert(snapshot.version == 1 and snapshot.values.s.type == "number" and snapshot.values.tint.type == "Color3")
assert(snapshot.values.key.type == "KeyCode" and snapshot.values.mode.value == "Hold" and snapshot.values.active == nil)
local oldSlider = slider:Get()
toggle:Set(false, true); slider:Set(2, true); color:Set(Color3.fromRGB(1, 2, 3), true); color:SetAlpha(0.1, true)
keybind:Set(Enum.KeyCode.Z, true); modalKey:SetMode("Toggle", true)
local ok, err = window:ImportConfig(snapshot, true)
assert(ok, err); assert(slider:Get() == oldSlider and math.floor(color:Get().R * 255 + 0.5) == 60)
assert(color:GetAlpha() == 0.4 and keybind:Get() == Enum.KeyCode.G and modalKey:GetMode() == "Hold")
local before = slider:Get()
local invalid = window:ExportConfig(); invalid.values.s = { type = "number", value = 2 }; invalid.values.tint = { type = "Color3", r = 7, g = 0, b = 0 }
assert(not window:ImportConfig(invalid) and slider:Get() == before)
local invalidMulti = window:ExportConfig(); invalidMulti.values.multi = { type = "array", value = { { type = "string", value = "not available" } } }
assert(not window:ImportConfig(invalidMulti))
assert(window:SavePreset("A") and window:SavePreset("B")); assert(table.concat(window:ListPresets(), ",") == "A,B")
slider:Set(0, true); assert(window:LoadPreset("A", true) and slider:Get() == before)
assert(window:DeletePreset("B") and not window:DeletePreset("B"))
do
    local quickSave
    for _, object in ipairs(instances) do if object.Name == "QuickSavePreset" and not object._destroyed then quickSave = object end end
    assert(quickSave)
    slider:Set(0, true); quickSave.MouseButton1Click:Fire()
    assert(not window._popup and window:LoadPreset("A", true) and slider:Get() == 0)
    slider:Set(before, true); quickSave.MouseButton1Click:Fire()
end
local profileButton
for _, object in ipairs(instances) do if object.Name == "ProfileButton" and not object._destroyed then profileButton = object end end
assert(profileButton); profileButton.MouseButton1Click:Fire(); assert(window._popup and window._popup.frame.Name == "ProfilePopup")
do -- creating a config renames it inline and keeps the popup open
    local popupFrame = window._popup.frame
    popupFrame:FindFirstChild("CreatePresetButton").MouseButton1Click:Fire()
    assert(table.find(window:ListPresets(), "New config"))
    local newRow
    for _, entry in ipairs(popupFrame:FindFirstChild("PresetList"):GetChildren()) do
        if entry.Name == "PresetRow" and not entry._destroyed then
            local candidate = entry:FindFirstChild("PresetNameButton")
            if candidate and candidate.Text == "New config" then newRow = entry end
        end
    end
    assert(newRow)
    local renameInput = newRow:FindFirstChild("PresetRenameInput")
    assert(renameInput and renameInput.Visible)
    renameInput.Text = "From UI"
    renameInput.FocusLost:Fire()
    assert(window._popup and table.find(window:ListPresets(), "From UI") and not table.find(window:ListPresets(), "New config"))
end
do -- loading closes the popup and restores the config values
    profileButton.MouseButton1Click:Fire(); assert(not window._popup)
    profileButton.MouseButton1Click:Fire()
    local rowUI
    for _, entry in ipairs(window._popup.frame:FindFirstChild("PresetList"):GetChildren()) do
        if entry.Name == "PresetRow" and not entry._destroyed then
            local candidate = entry:FindFirstChild("PresetNameButton")
            if candidate and candidate.Text == "From UI" then rowUI = entry end
        end
    end
    assert(rowUI and rowUI:FindFirstChild("PresetNameButton").Text == "From UI" and rowUI:FindFirstChild("PresetNameButton").BackgroundTransparency == 1)
    slider:Set(0, true)
    rowUI:FindFirstChild("LoadPresetButton").MouseButton1Click:Fire()
    assert(not window._popup and slider:Get() == before and window:GetActivePreset() == "From UI")
end
do -- the row menu deletes a config and keeps the popup open
    profileButton.MouseButton1Click:Fire()
    local rowUI
    for _, entry in ipairs(window._popup.frame:FindFirstChild("PresetList"):GetChildren()) do
        if entry.Name == "PresetRow" and not entry._destroyed then
            local candidate = entry:FindFirstChild("PresetNameButton")
            if candidate and candidate.Text == "From UI" then rowUI = entry end
        end
    end
    rowUI:FindFirstChild("PresetMoreButton").MouseButton1Click:Fire()
    local menu = window._popup.frame:FindFirstChild("PresetRowMenu")
    assert(menu)
    local deleteItem
    for _, item in ipairs(menu:GetChildren()) do
        if item.Name == "PresetMenuItem" and item.Text == "Delete" then deleteItem = item end
    end
    assert(deleteItem)
    deleteItem.MouseButton1Click:Fire()
    assert(not table.find(window:ListPresets(), "From UI") and window._popup)
    assert(window:GetActivePreset() == "Default")
end
do -- sorting and the search filter
    assert(window:SortedPresets("")[1] == "A")
    window:SetPresetSort(3)
    assert(window:GetPresetSort() == 3 and window:SortedPresets("")[1] == "A")
    assert(#window:SortedPresets("zz") == 0 and #window:SortedPresets("a") == 1)
    local searchInput = window._popup.frame:FindFirstChild("PresetSearchInput")
    searchInput.Text = "zz"
    local rowCount = 0
    for _, entry in ipairs(window._popup.frame:FindFirstChild("PresetList"):GetChildren()) do
        if entry.Name == "PresetRow" and not entry._destroyed then rowCount = rowCount + 1 end
    end
    assert(rowCount == 0 and window._popup.frame:FindFirstChild("PresetList"):FindFirstChild("PresetEmpty"))
    window:SetPresetSort(1)
end
profileButton.MouseButton1Click:Fire(); assert(not window._popup)
local jsonData, disk = nil, {}
services.HttpService = { JSONEncode = function(_, data) jsonData = data; return "test-json" end,
    JSONDecode = function(_, text) assert(text == "test-json"); return jsonData end }
assert(not window:DecodeConfig("bad")); assert(not window:SavePresetFile("../escape"))
makefolder = function(name) assert(name == "NeverloseUI") end
isfolder = function() return false end
writefile = function(path, text) disk[path] = text end
readfile = function(path) assert(disk[path], "missing"); return disk[path] end
assert(window:SavePresetFile("Safe-1")); slider:Set(0, true)
assert(window:LoadPresetFile("Safe-1", true) and slider:Get() == before)
local folderExists = false
makefolder = function(name) assert(name == "NeverloseUI"); folderExists = true end
isfolder = function() return folderExists end
listfiles = function() local result = {}; for path in pairs(disk) do table.insert(result, path) end; return result end
isfile = function(path) return disk[path] ~= nil end
delfile = function(path) disk[path] = nil end
local persistent1 = Library:CreateWindow({ Blur = false })
local persistentSection = persistent1:CreateTab({ Name = "Persistence" }):CreateSection({ Name = "Test" })
local persistedToggle = persistentSection:Toggle({ Flag = "persisted", Default = true })
assert(persistent1:SavePreset("Stored") and disk["NeverloseUI/Stored.json"])
local persistent2 = Library:CreateWindow({ Blur = false })
local persisted2 = persistent2:CreateTab({ Name = "Persistence" }):CreateSection({ Name = "Test" }):Toggle({ Flag = "persisted", Default = false })
assert(table.find(persistent2:ListPresets(), "Stored"))
assert(persistent2:LoadPreset("Stored", true) and persisted2:Get() == true)
assert(persistent2:DeletePreset("Stored") and not disk["NeverloseUI/Stored.json"])
assert(not persistent2:SavePreset("../escape"))
persistent1:Destroy(); persistent2:Destroy()
makefolder, isfolder, writefile, readfile, listfiles, isfile, delfile = nil, nil, nil, nil, nil, nil, nil
-- Bound values override flags while controls/presets retain their base values.
local vPress = { KeyCode = Enum.KeyCode.V, UserInputType = Enum.UserInputType.Keyboard }
local bPress = { KeyCode = Enum.KeyCode.B, UserInputType = Enum.UserInputType.Keyboard }
slider:Set(2, true)
local firstBinding = window:CreateBinding({ Target = "s", Key = Enum.KeyCode.V, Mode = "Toggle", Value = 6 })
local secondBinding = window:CreateBinding({ Target = "s", Key = Enum.KeyCode.B, Mode = "Hold", Value = 8 })
assert(window:GetEffective("s") == 2 and window.Flags.s == 2)
input.InputBegan:Fire(vPress, false); assert(firstBinding:IsActive() and slider:Get() == 2 and window.Flags.s == 6)
input.InputBegan:Fire(vPress, false); assert(firstBinding:IsActive())
input.InputBegan:Fire(bPress, false); assert(secondBinding:IsActive() and window.Flags.s == 8)
slider:Set(4, true); assert(slider:Get() == 4 and window.Flags.s == 8)
assert(window:ExportConfig().values.s.value == 4)
input.InputEnded:Fire(bPress); assert(not secondBinding:IsActive() and window.Flags.s == 6)
input.InputEnded:Fire(vPress); input.InputBegan:Fire(vPress, false); assert(not firstBinding:IsActive() and window.Flags.s == 4)
input.InputEnded:Fire(vPress)
local falseBinding = window:CreateBinding({ Target = "t", Key = Enum.KeyCode.N, Value = false, Mode = "Hold" })
toggle:Set(true, true)
local nPress = { KeyCode = Enum.KeyCode.N, UserInputType = Enum.UserInputType.Keyboard }
input.InputBegan:Fire(nPress, false); assert(toggle:Get() == true and window.Flags.t == false)
input.WindowFocusReleased:Fire(); assert(not falseBinding:IsActive() and window.Flags.t == true)
assert(not firstBinding:SetValue(100) and firstBinding:GetValue() == 6)
local savedBindings = window:ExportConfig(); assert(#savedBindings.bindings == 3)
local brokenBindings = window:ExportConfig(); brokenBindings.bindings[1].value = { type = "number", value = 999 }
assert(not window:ImportConfig(brokenBindings, true) and #window:GetBindings() == 3)
assert(window:ImportConfig(savedBindings, true)); assert(not firstBinding:SetKey(Enum.KeyCode.A))
local restored = window:GetBindings("s"); assert(#restored == 2 and restored[1]:GetKey() == Enum.KeyCode.V)
input.InputBegan:Fire(vPress, false); assert(window.Flags.s == 6)
input.WindowFocusReleased:Fire(); assert(window.Flags.s == 4 and not restored[1]:IsActive())
local arrayValue = { "Feet" }
local multiBinding = window:CreateBinding({ Target = "multi", Key = Enum.KeyCode.J, Mode = "Hold", Value = arrayValue })
arrayValue[1] = "Legs"
local jPress = { KeyCode = Enum.KeyCode.J, UserInputType = Enum.UserInputType.Keyboard }
input.InputBegan:Fire(jPress, false); assert(window.Flags.multi[1] == "Feet" and #multi:Get() == 0)
window.Flags.multi[1] = "bad"; assert(window:GetEffective("multi")[1] == "Feet")
input.InputEnded:Fire(jPress); assert(#window.Flags.multi == 0)
local colorBinding = window:CreateBinding({ Target = "tint", Key = Enum.KeyCode.K, Mode = "Hold", Value = Color3.fromRGB(255, 0, 0) })
local kPress = { KeyCode = Enum.KeyCode.K, UserInputType = Enum.UserInputType.Keyboard }
input.InputBegan:Fire(kPress, false); assert(window.Flags.tint.R == 1 and math.floor(color:Get().R * 255 + 0.5) == 60)
input.InputEnded:Fire(kPress); assert(math.floor(window.Flags.tint.R * 255 + 0.5) == 60)
dropdown:Set("E", true)
local nilBinding = window:CreateBinding({ Target = "d", Key = Enum.KeyCode.L, Mode = "Hold", ValueIsNil = true })
local lPress = { KeyCode = Enum.KeyCode.L, UserInputType = Enum.UserInputType.Keyboard }
input.InputBegan:Fire(lPress, false); assert(dropdown:Get() == "E" and window.Flags.d == nil)
input.InputEnded:Fire(lPress); assert(window.Flags.d == "E")
for _, binding in ipairs(window:GetBindings()) do binding:Destroy(true) end
assert(#window:GetBindings() == 0)
sliderRow.InputBegan:Fire({ UserInputType = Enum.UserInputType.MouseButton2 })
assert(window._popup and window._popup.frame.Name == "BindingEditor")
local editor = window._popup.frame
local addBinding = editor:FindFirstChild("BindingAdd")
local bindingKey = editor:FindFirstChild("BindingKey")
local bindingMode = editor:FindFirstChild("BindingMode")
local bindingValue = editor:FindFirstChild("BindingValue")
assert(addBinding and bindingKey and bindingMode and bindingValue)
addBinding.MouseButton1Click:Fire(); assert(#window:GetBindings("s") == 1)
bindingValue.Text = "8"; bindingValue.FocusLost:Fire(); assert(window:GetBindings("s")[1]:GetValue() == 8)
bindingValue.Text = "300"; bindingValue.FocusLost:Fire(); assert(window:GetBindings("s")[1]:GetValue() == 8)
bindingMode.MouseButton1Click:Fire(); assert(window:GetBindings("s")[1]:GetMode() == "Hold")
bindingKey.MouseButton1Click:Fire(); assert(window._capturingKey)
input.WindowFocusReleased:Fire(); assert(not window._capturingKey and bindingKey.Text == "None")
bindingKey.MouseButton1Click:Fire(); assert(window._capturingKey)
input.InputBegan:Fire({ KeyCode = Enum.KeyCode.W, UserInputType = Enum.UserInputType.Keyboard }, false)
assert(not window._capturingKey and window:GetBindings("s")[1]:GetKey() == Enum.KeyCode.W)
window._closePopup()
local wPress = { KeyCode = Enum.KeyCode.W, UserInputType = Enum.UserInputType.Keyboard }
input.InputBegan:Fire(wPress, false); assert(window.Flags.s == 8 and slider:Get() == 4)
input.InputEnded:Fire(wPress); assert(window.Flags.s == 4)
window:OpenBindingEditor("s", sliderRow); editor = window._popup.frame
editor:FindFirstChild("BindingRemove").MouseButton1Click:Fire(); assert(#window:GetBindings("s") == 0)
window._closePopup()
-- Visibility and disabled state remain independent of the search filter.
local toggleRow = section._entries[1].object
local toggleHit = toggleRow:FindFirstChild("ToggleRowHit")
assert(toggleHit and toggle:IsEnabled() and toggle:IsVisible())
toggle:Set(false, true); toggle:SetEnabled(false)
assert(not toggle:IsEnabled() and toggleRow:FindFirstChild("DisabledMask").Visible)
toggleHit.MouseButton1Click:Fire(); assert(toggle:Get() == false)
toggle:Set(true, true); assert(toggle:Get() == true)
toggle:SetEnabled(true); toggleHit.MouseButton1Click:Fire(); assert(toggle:Get() == false)
slider:SetVisible(false); assert(not slider:IsVisible() and not sliderRow.Visible)
search.Text = "slider"; assert(not sliderRow.Visible)
search.Text = ""; assert(not sliderRow.Visible)
slider:SetVisible(true); assert(slider:IsVisible() and sliderRow.Visible)
slider:SetEnabled(false); sliderValue.Text = "10"; sliderValue.FocusLost:Fire(); assert(slider:Get() == 4)
slider:SetEnabled(true)
dropdown:SetEnabled(false); trigger.MouseButton1Click:Fire(); assert(not window._popup)
dropdown:SetEnabled(true)
color:SetEnabled(false); standaloneSwatch.MouseButton1Click:Fire(); assert(not window._popup)
color:SetEnabled(true)
modalKey:SetEnabled(false); input.InputBegan:Fire(press, false); assert(not modalKey:IsActive())
modalKey:SetEnabled(true)
local keyButton = keyRow:FindFirstChild("KeybindButton"); keyButton.MouseButton1Click:Fire(); assert(window._capturingKey)
modalKey:SetVisible(false); assert(not window._capturingKey and not keyRow.Visible)
modalKey:SetVisible(true); keyButton.MouseButton1Click:Fire(); assert(window._capturingKey)
input.WindowFocusReleased:Fire(); assert(not window._capturingKey and keyButton.Text == "X")
keyButton.MouseButton1Click:Fire(); assert(window._capturingKey)
window:SetVisible(false); assert(not window._capturingKey and keyButton.Text == "X")
window:SetVisible(true)
input.InputBegan:Fire({ KeyCode = Enum.KeyCode.RightShift }, false); assert(window.Gui.Enabled == false)
input.InputBegan:Fire({ KeyCode = Enum.KeyCode.RightShift }, false); assert(window.Gui.Enabled == true)
window:Destroy(); window:Destroy()
input.InputBegan:Fire({ KeyCode = Enum.KeyCode.G }, false); assert(hits == 2)
assert(window.Gui._destroyed and window.Blur._destroyed and window._blurGlass._destroyed and externalBlur.Enabled and not externalBlur._destroyed)
for _, piece in ipairs(window._blurPieces) do assert(piece.part._destroyed) end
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
local tooltipSection = noBlurTab:CreateSection({ Name = "Description" })
tooltipSection:Toggle({ Name = "With help", Flag = "help", Description = "A useful description." })
local tipRow = tooltipSection._entries[#tooltipSection._entries].object
tipRow.MouseEnter:Fire(); assert(not noBlurWindow._tooltip)
flushDelayed(); assert(noBlurWindow._tooltip and noBlurWindow._tooltip.frame.Name == "DescriptionTooltip")
runService.RenderStepped:Fire()
local oldTip = noBlurWindow._tooltip.frame
tipRow.MouseLeave:Fire(); assert(not noBlurWindow._tooltip and oldTip._destroyed)
tipRow.MouseEnter:Fire(); tipRow.MouseLeave:Fire(); flushDelayed(); assert(not noBlurWindow._tooltip)
tipRow.MouseEnter:Fire(); noBlurWindow:SetVisible(false); flushDelayed(); assert(not noBlurWindow._tooltip)
noBlurWindow:SetVisible(true)
local transitionGroup = noBlurWindow.Root:FindFirstChild("PageTransition")
assert(transitionGroup and transitionGroup:IsA("CanvasGroup"))
local nextTab = noBlurWindow:CreateTab({ Name = "Next" })
local thirdTab = noBlurWindow:CreateTab({ Name = "Third" })
tweenService.deferred = true; tweenService.pending = {}
nextTab:Select(); assert(noBlurTab._page.Visible and not nextTab._page.Visible)
local firstTween = noBlurWindow._pageTween
thirdTab:Select(); assert(firstTween.cancelled and noBlurTab._page.Visible)
local outgoing = noBlurWindow._pageTween; assert(outgoing ~= firstTween and outgoing.object == transitionGroup)
firstTween:Finish(); assert(noBlurTab._page.Visible and not thirdTab._page.Visible)
outgoing:Finish(); assert(not noBlurTab._page.Visible and thirdTab._page.Visible and transitionGroup.GroupTransparency == 1)
local incoming = noBlurWindow._pageTween; assert(incoming and incoming ~= outgoing)
incoming:Finish(); assert(transitionGroup.GroupTransparency == 0 and transitionGroup.Position.Y.Offset == 55 and not noBlurWindow._pageTween)
nextTab:Select(); local interrupted = noBlurWindow._pageTween
thirdTab:Select(); assert(interrupted.cancelled and thirdTab._page.Visible)
local reverse = noBlurWindow._pageTween; assert(reverse.properties.GroupTransparency == 0)
reverse:Finish(); assert(not noBlurWindow._pageTween and thirdTab._page.Visible)
tweenService.deferred = false; tweenService.pending = {}
noBlurWindow:Destroy()
do
nativeBlurSupported = true
local liveWindow = Library:CreateWindow({ BlurIntensity = 1 })
assert(liveWindow.BlurMode == "Acrylic")
liveWindow:Destroy()
runService.studio = true
local nativeWindow = Library:CreateWindow({ BlurIntensity = 0.5 })
assert(nativeWindow.BlurMode == "Native" and nativeWindow.Blur:IsA("UIBlur") and nativeWindow.Blur.Parent == nativeWindow.Root)
assert(nativeWindow.Blur.Strength == Enum.UIBlurStrength.Medium and #nativeWindow._blurPieces == 0)
nativeWindow:SetVisible(false); assert(not nativeWindow.Blur.Enabled)
nativeWindow:SetVisible(true); assert(nativeWindow.Blur.Enabled)
nativeWindow:Destroy(); assert(nativeWindow.Blur._destroyed)
runService.studio = false
local forcedNative = Library:CreateWindow({ BlurMode = "Native" })
assert(forcedNative.BlurMode == "Native")
forcedNative:Destroy()
local forcedAcrylic = Library:CreateWindow({ BlurMode = "Acrylic" })
assert(forcedAcrylic.BlurMode == "Acrylic" and forcedAcrylic.Blur:IsA("DepthOfFieldEffect"))
forcedAcrylic:Destroy()
nativeBlurSupported = false
end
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
-- Include every text object constructed while opening controls, popups and the
-- actual example, not just navigation labels. This also catches a later write
-- to the legacy Font property overriding the configured FontFace.
local checkedFonts = 0
for _, object in ipairs(instances) do
    if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
        local family = object.FontFace and object.FontFace.Family
        local weight = object.FontFace and object.FontFace.Weight
        if family == "rbxassetid://12187371840" then
            -- Silkscreen: the pixel ESP preview labels (SmallFonts-style).
            assert(weight == Enum.FontWeight.Bold, "wrong ESP font weight for " .. (object.Name or object._class))
        else
            assert(family == "rbxassetid://12187370747", "wrong font for " .. (object.Name or object._class))
            assert(weight == Enum.FontWeight.Medium or weight == Enum.FontWeight.SemiBold)
        end
        checkedFonts = checkedFonts + 1
    end
end
assert(checkedFonts > 50)
do
    -- merge.lua is the generated standalone build; it must always compile.
    assert(loadfile("merge.lua"), "merge.lua failed to compile")
end
print("Smoke tests passed")
