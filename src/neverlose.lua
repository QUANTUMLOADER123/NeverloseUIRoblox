-- Neverlose-style UI library for Roblox / Luau.
-- The library only creates a user interface; it does not implement game features.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Library = { Version = "1.0.0", Flags = {} }
local theme = {
    background = Color3.fromRGB(11, 16, 25),
    sidebar = Color3.fromRGB(13, 20, 31),
    panel = Color3.fromRGB(17, 25, 37),
    control = Color3.fromRGB(25, 35, 49),
    border = Color3.fromRGB(33, 47, 63),
    accent = Color3.fromRGB(0, 187, 241),
    text = Color3.fromRGB(218, 228, 237),
    muted = Color3.fromRGB(111, 128, 144),
}

local childOrder = setmetatable({}, { __mode = "k" })
local function create(class, properties, parent)
    local object = Instance.new(class)
    for key, value in pairs(properties or {}) do
        object[key] = value
    end
    if parent and object:IsA("GuiObject") and (not properties or properties.LayoutOrder == nil) then
        childOrder[parent] = (childOrder[parent] or 0) + 1
        object.LayoutOrder = childOrder[parent]
    end
    object.Parent = parent
    return object
end

local function corner(object, radius)
    create("UICorner", { CornerRadius = UDim.new(0, radius or 3) }, object)
end

local function stroke(object, color)
    create("UIStroke", { Color = color or theme.border, Thickness = 1 }, object)
end

local function padding(object, top, right, bottom, left)
    create("UIPadding", {
        PaddingTop = UDim.new(0, top), PaddingRight = UDim.new(0, right),
        PaddingBottom = UDim.new(0, bottom), PaddingLeft = UDim.new(0, left),
    }, object)
end

local function list(object, gap)
    return create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, gap or 0),
    }, object)
end

local function label(parent, text, size, color)
    return create("TextLabel", {
        BackgroundTransparency = 1, Size = size, Text = tostring(text or ""),
        TextColor3 = color or theme.text, TextSize = 13,
        Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, parent)
end

local function button(parent, text, size)
    local object = create("TextButton", {
        AutoButtonColor = false, BackgroundColor3 = theme.control,
        BorderSizePixel = 0, Size = size, Text = text or "", TextColor3 = theme.text,
        TextSize = 12, Font = Enum.Font.Gotham, ClipsDescendants = true,
    }, parent)
    corner(object, 3)
    return object
end

local function callback(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, err = pcall(fn, ...)
    if not ok then warn("[Neverlose UI] callback: " .. tostring(err)) end
end

local function parentGui(gui)
    -- gethui is optional; try CoreGui if it is absent or unusable.
    if type(gethui) == "function" then
        local ok, parent = pcall(gethui)
        if ok and parent then
            local success = pcall(function() gui.Parent = parent end)
            if success then return end
        end
    end
    local success = pcall(function() gui.Parent = game:GetService("CoreGui") end)
    if success then return end
    local player = Players.LocalPlayer
    assert(player, "Neverlose UI needs a LocalPlayer or access to CoreGui")
    gui.Parent = player:WaitForChild("PlayerGui")
end

local function bind(window, signal, fn)
    local connection = signal:Connect(fn)
    table.insert(window._connections, connection)
    return connection
end

local function fitCanvas(window, frame, layout)
    local function update()
        frame.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 4)
    end
    bind(window, layout:GetPropertyChangedSignal("AbsoluteContentSize"), update)
    update()
end

local function inputName(key)
    if typeof(key) == "EnumItem" then return key.Name end
    return "None"
end

local function setFlag(window, flag, value)
    if flag then
        window.Flags[flag] = value
        Library.Flags[flag] = value
    end
end

function Library:CreateWindow(options)
    options = options or {}
    local window = { Flags = {}, _connections = {}, _tabs = {}, _destroyed = false }
    local menuKey = options.Keybind or Enum.KeyCode.RightShift
    local gui = create("ScreenGui", {
        Name = "NeverloseUI", ResetOnSpawn = false, IgnoreGuiInset = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 100,
    })
    parentGui(gui)
    window.Gui = gui

    local root = create("Frame", {
        Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(780, 560),
        BackgroundColor3 = theme.background, BorderSizePixel = 0, Active = true,
    }, gui)
    window.Root = root
    corner(root, 5)
    stroke(root, Color3.fromRGB(41, 56, 70))
    -- Keep the fixed desktop design usable on smaller viewports.
    local scale = create("UIScale", { Scale = 1 }, root)
    local function updateScale()
        local camera = workspace.CurrentCamera
        if camera then
            local viewport = camera.ViewportSize
            scale.Scale = math.min(1, math.max(0.35, math.min((viewport.X - 20) / 780, (viewport.Y - 20) / 560)))
        end
    end
    updateScale()
    local camera = workspace.CurrentCamera
    if camera then bind(window, camera:GetPropertyChangedSignal("ViewportSize"), updateScale) end
    bind(window, workspace:GetPropertyChangedSignal("CurrentCamera"), function()
        camera = workspace.CurrentCamera
        if camera then bind(window, camera:GetPropertyChangedSignal("ViewportSize"), updateScale) end
        updateScale()
    end)

    local sidebar = create("Frame", {
        Size = UDim2.new(0, 174, 1, 0), BackgroundColor3 = theme.sidebar, BorderSizePixel = 0,
    }, root)
    corner(sidebar, 5)
    create("Frame", { Position = UDim2.new(1, -6, 0, 0), Size = UDim2.new(0, 6, 1, 0), BackgroundColor3 = theme.sidebar, BorderSizePixel = 0 }, sidebar)
    create("Frame", { Position = UDim2.new(1, -1, 0, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = theme.border, BorderSizePixel = 0 }, sidebar)
    local brand = label(sidebar, options.Title or "NEVERLOSE", UDim2.new(1, -32, 0, 27), theme.text)
    brand.Position = UDim2.fromOffset(17, 18)
    brand.Font = Enum.Font.GothamBold
    brand.TextSize = 16
    local subbrand = label(sidebar, options.Subtitle or "PRIVATE BUILD", UDim2.new(1, -32, 0, 16), theme.muted)
    subbrand.Position = UDim2.fromOffset(18, 44)
    subbrand.TextSize = 10
    create("Frame", { Position = UDim2.fromOffset(17, 76), Size = UDim2.new(1, -34, 0, 1), BackgroundColor3 = theme.border, BorderSizePixel = 0 }, sidebar)
    local nav = create("ScrollingFrame", {
        Position = UDim2.fromOffset(10, 91), Size = UDim2.new(1, -20, 1, -154),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2,
        ScrollBarImageColor3 = theme.accent, CanvasSize = UDim2.new(),
    }, sidebar)
    local navLayout = list(nav, 3)
    fitCanvas(window, nav, navLayout)
    local footer = label(sidebar, options.Footer or "●  ONLINE", UDim2.new(1, -34, 0, 30), theme.muted)
    footer.Position = UDim2.new(0, 17, 1, -42)
    footer.TextSize = 10

    local header = create("Frame", {
        Position = UDim2.fromOffset(174, 0), Size = UDim2.new(1, -174, 0, 72),
        BackgroundTransparency = 1, Active = true,
    }, root)
    local title = label(header, "", UDim2.new(1, -90, 0, 24), theme.text)
    title.Position = UDim2.fromOffset(25, 17)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 16
    local subtitle = label(header, "CONFIGURATION  /  SETTINGS", UDim2.new(1, -90, 0, 18), theme.muted)
    subtitle.Position = UDim2.fromOffset(25, 40)
    subtitle.TextSize = 10
    local close = button(header, "×", UDim2.fromOffset(27, 27))
    close.Position = UDim2.new(1, -44, 0, 21)
    close.TextSize = 20
    close.TextColor3 = theme.muted
    create("Frame", { Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = theme.border, BorderSizePixel = 0 }, header)
    local pages = create("Frame", { Position = UDim2.fromOffset(174, 72), Size = UDim2.new(1, -174, 1, -72), BackgroundTransparency = 1 }, root)

    function window:SetVisible(visible)
        if not self._destroyed then gui.Enabled = not not visible end
    end
    function window:Toggle()
        if not self._destroyed then self:SetVisible(not gui.Enabled) end
    end
    function window:Destroy()
        if self._destroyed then return end
        self._destroyed = true
        for _, connection in ipairs(self._connections) do connection:Disconnect() end
        gui:Destroy()
    end
    bind(window, close.MouseButton1Click, function() window:SetVisible(false) end)
    bind(window, UserInputService.InputBegan, function(input, processed)
        if not processed and not window._capturingKey and input.KeyCode == menuKey then window:Toggle() end
    end)
    -- Drag from the header, with mouse or touch.
    local dragging, dragStart, startPosition, dragInput
    bind(window, header.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging, dragStart, startPosition = true, input.Position, root.Position
            dragInput = input
        end
    end)
    bind(window, UserInputService.InputEnded, function(input)
        if input == dragInput then dragging = false end
    end)
    bind(window, UserInputService.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input == dragInput) then
            local delta = input.Position - dragStart
            root.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
        end
    end)

    function window:CreateTab(tabOptions)
        tabOptions = tabOptions or {}
        local tab = { _window = self, Name = tabOptions.Name or "Tab", _sections = {} }
        if tabOptions.Category then
            local category = label(nav, string.upper(tabOptions.Category), UDim2.new(1, -12, 0, 25), theme.muted)
            category.TextSize = 10
            padding(category, 5, 0, 0, 8)
        end
        local navButton = button(nav, "", UDim2.new(1, 0, 0, 34))
        navButton.BackgroundTransparency = 1
        local indicator = create("Frame", { Size = UDim2.new(0, 2, 0, 18), Position = UDim2.new(0, 0, 0.5, -9), BackgroundColor3 = theme.accent, BorderSizePixel = 0, Visible = false }, navButton)
        local navIcon = label(navButton, tabOptions.Icon or "◇", UDim2.fromOffset(24, 34), theme.muted)
        navIcon.Position = UDim2.fromOffset(9, 0)
        navIcon.TextSize = 15
        navIcon.TextXAlignment = Enum.TextXAlignment.Center
        local navText = label(navButton, tab.Name, UDim2.new(1, -45, 1, 0), theme.muted)
        navText.Position = UDim2.fromOffset(40, 0)
        navText.TextSize = 12
        local page = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, pages)
        local columns = {}
        for i = 1, 2 do
            local column = create("ScrollingFrame", {
                Position = UDim2.new((i - 1) * 0.5, i == 1 and 20 or 5, 0, 19),
                Size = UDim2.new(0.5, -25, 1, -38), BackgroundTransparency = 1,
                BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = theme.accent,
                CanvasSize = UDim2.new(),
            }, page)
            local layout = list(column, 14)
            fitCanvas(window, column, layout)
            columns[i] = column
        end
        tab._page, tab._button, tab._indicator, tab._navText, tab._navIcon = page, navButton, indicator, navText, navIcon
        function tab:Select()
            for _, other in ipairs(window._tabs) do
                local selected = other == self
                other._page.Visible = selected
                other._button.BackgroundTransparency = selected and 0 or 1
                other._indicator.Visible = selected
                other._navText.TextColor3 = selected and theme.text or theme.muted
                other._navIcon.TextColor3 = selected and theme.accent or theme.muted
            end
            title.Text = self.Name
            subtitle.Text = tabOptions.Description or "CONFIGURATION  /  SETTINGS"
        end
        bind(window, navButton.MouseButton1Click, function() tab:Select() end)
        table.insert(window._tabs, tab)
        if #window._tabs == 1 then tab:Select() end

        function tab:CreateSection(sectionOptions)
            sectionOptions = sectionOptions or {}
            local section = { _window = window }
            local side = sectionOptions.Side
            local column = columns[(side == "Right" or side == "right" or side == 2) and 2 or 1]
            local panel = create("Frame", {
                Size = UDim2.new(1, -2, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = theme.panel, BorderSizePixel = 0,
            }, column)
            corner(panel, 4)
            stroke(panel)
            padding(panel, 13, 13, 14, 13)
            list(panel, 10)
            local sectionTitle = label(panel, sectionOptions.Name or "Section", UDim2.new(1, 0, 0, 20), theme.text)
            sectionTitle.Font = Enum.Font.GothamBold
            sectionTitle.TextSize = 12
            create("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = theme.border, BorderSizePixel = 0 }, panel)
            local function row(height)
                return create("Frame", { Size = UDim2.new(1, 0, 0, height), BackgroundTransparency = 1 }, panel)
            end
            local function control(flag, initial, render, fn)
                local value = initial
                local result = {}
                function result:Get() return value end
                function result:Set(nextValue, silent)
                    value = nextValue
                    setFlag(window, flag, value)
                    render(value)
                    if not silent then callback(fn, value) end
                end
                result:Set(initial, true)
                return result
            end
            function section:Label(text)
                return label(panel, text, UDim2.new(1, 0, 0, 20), theme.muted)
            end
            function section:Button(opts)
                opts = opts or {}
                local action = button(panel, opts.Name or "Button", UDim2.new(1, 0, 0, 30))
                stroke(action)
                bind(window, action.MouseButton1Click, function() callback(opts.Callback) end)
                return action
            end
            function section:Toggle(opts)
                opts = opts or {}
                local container = row(25)
                local name = label(container, opts.Name or "Toggle", UDim2.new(1, -45, 1, 0))
                local track = button(container, "", UDim2.fromOffset(31, 16))
                track.Position = UDim2.new(1, -31, 0.5, -8)
                track:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 8)
                local knob = create("Frame", { Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = theme.text, BorderSizePixel = 0 }, track)
                corner(knob, 6)
                local item = control(opts.Flag, not not opts.Default, function(value)
                    track.BackgroundColor3 = value and theme.accent or theme.control
                    knob.Position = UDim2.fromOffset(value and 17 or 2, 2)
                    name.TextColor3 = value and theme.text or theme.muted
                end, opts.Callback)
                local originalSet = item.Set
                function item:Set(value, silent) originalSet(self, not not value, silent) end
                bind(window, track.MouseButton1Click, function() item:Set(not item:Get()) end)
                return item
            end
            function section:Slider(opts)
                opts = opts or {}
                local min, max = tonumber(opts.Min) or 0, tonumber(opts.Max) or 100
                assert(max > min, "Slider Max must be greater than Min")
                local step = tonumber(opts.Step) or 1
                assert(step > 0, "Slider Step must be positive")
                local container = row(45)
                local name = label(container, opts.Name or "Slider", UDim2.new(1, -65, 0, 20))
                local valueText = label(container, "", UDim2.fromOffset(65, 20), theme.accent)
                valueText.Position = UDim2.new(1, -65, 0, 0)
                valueText.TextXAlignment = Enum.TextXAlignment.Right
                local bar = button(container, "", UDim2.new(1, 0, 0, 6))
                bar.Position = UDim2.fromOffset(0, 29)
                local fill = create("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = theme.accent, BorderSizePixel = 0 }, bar)
                corner(fill, 3)
                local item = control(opts.Flag, min, function(value)
                    fill.Size = UDim2.fromScale((value - min) / (max - min), 1)
                    valueText.Text = tostring(value) .. (opts.Suffix or "")
                end, opts.Callback)
                local originalSet = item.Set
                function item:Set(value, silent)
                    value = tonumber(value) or min
                    value = math.clamp(min + math.floor((value - min) / step + 0.5) * step, min, max)
                    value = math.floor(value * 1000000 + 0.5) / 1000000
                    originalSet(self, value, silent)
                end
                item:Set(opts.Default or min, true)
                local sliding = false
                local function update(input)
                    if bar.AbsoluteSize.X <= 0 then return end
                    local ratio = math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
                    item:Set(min + ratio * (max - min))
                end
                bind(window, bar.InputBegan, function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then sliding = input; update(input) end
                end)
                bind(window, UserInputService.InputChanged, function(input)
                    if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input == sliding) then update(input) end
                end)
                bind(window, UserInputService.InputEnded, function(input) if input == sliding then sliding = false end end)
                return item
            end
            function section:Dropdown(opts)
                opts = opts or {}
                local items = opts.Items or {}
                local container = create("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, panel)
                list(container, 5)
                label(container, opts.Name or "Dropdown", UDim2.new(1, 0, 0, 19))
                local selectButton = button(container, "", UDim2.new(1, 0, 0, 29))
                stroke(selectButton)
                local selectedLabel = label(selectButton, "", UDim2.new(1, -30, 1, 0))
                selectedLabel.Position = UDim2.fromOffset(9, 0)
                selectedLabel.TextSize = 12
                local arrow = label(selectButton, "⌄", UDim2.fromOffset(20, 29), theme.muted)
                arrow.Position = UDim2.new(1, -22, 0, 0)
                arrow.TextXAlignment = Enum.TextXAlignment.Center
                local choices = create("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false }, container)
                list(choices, 2)
                local item = control(opts.Flag, nil, function(value) selectedLabel.Text = value and tostring(value) or "Select..." end, opts.Callback)
                local originalSet = item.Set
                function item:Set(value, silent)
                    if value ~= nil and not table.find(items, value) then return end
                    originalSet(self, value, silent)
                end
                local function rebuild()
                    for _, child in ipairs(choices:GetChildren()) do if child:IsA("TextButton") then child:Destroy() end end
                    for _, value in ipairs(items) do
                        local option = button(choices, tostring(value), UDim2.new(1, 0, 0, 25))
                        option.TextXAlignment = Enum.TextXAlignment.Left
                        padding(option, 0, 5, 0, 9)
                        bind(window, option.MouseButton1Click, function()
                            item:Set(value)
                            choices.Visible = false
                            arrow.Text = "⌄"
                        end)
                    end
                end
                function item:Refresh(newItems, default)
                    assert(type(newItems) == "table", "Dropdown items must be a table")
                    items = newItems
                    rebuild()
                    if default ~= nil and table.find(items, default) then self:Set(default)
                    elseif not table.find(items, self:Get()) then self:Set(nil) end
                end
                rebuild()
                item:Set(opts.Default ~= nil and opts.Default or items[1], true)
                bind(window, selectButton.MouseButton1Click, function()
                    choices.Visible = not choices.Visible
                    arrow.Text = choices.Visible and "⌃" or "⌄"
                end)
                return item
            end
            function section:Textbox(opts)
                opts = opts or {}
                local container = row(53)
                label(container, opts.Name or "Textbox", UDim2.new(1, 0, 0, 19))
                local box = create("TextBox", {
                    Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 0, 29),
                    BackgroundColor3 = theme.control, BorderSizePixel = 0, TextColor3 = theme.text,
                    PlaceholderColor3 = theme.muted, PlaceholderText = opts.Placeholder or "Enter text...",
                    Text = "", TextSize = 12, Font = Enum.Font.Gotham, ClearTextOnFocus = false,
                    TextXAlignment = Enum.TextXAlignment.Left,
                }, container)
                corner(box, 3); stroke(box); padding(box, 0, 8, 0, 8)
                local item = control(opts.Flag, tostring(opts.Default or ""), function(value) box.Text = tostring(value) end, opts.Callback)
                local originalSet = item.Set
                function item:Set(value, silent) originalSet(self, tostring(value or ""), silent) end
                bind(window, box.FocusLost, function() item:Set(box.Text) end)
                return item
            end
            function section:Keybind(opts)
                opts = opts or {}
                local container = row(27)
                label(container, opts.Name or "Keybind", UDim2.new(1, -85, 1, 0))
                local keyButton = button(container, "", UDim2.fromOffset(80, 25))
                keyButton.Position = UDim2.new(1, -80, 0, 1)
                stroke(keyButton)
                local item = control(opts.Flag, opts.Default or Enum.KeyCode.Unknown, function(value) keyButton.Text = "[ " .. inputName(value) .. " ]" end, opts.Changed)
                local originalSet = item.Set
                function item:Set(value, silent)
                    if typeof(value) ~= "EnumItem" or value.EnumType ~= Enum.KeyCode then return end
                    originalSet(self, value, silent)
                end
                local capturing = false
                bind(window, keyButton.MouseButton1Click, function()
                    if window._capturingKey then return end
                    capturing = true
                    window._capturingKey = true
                    keyButton.Text = "[ ... ]"
                end)
                bind(window, UserInputService.InputBegan, function(input, processed)
                    if capturing then
                        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
                        capturing = false
                        window._capturingKey = false
                        window._lastCapturedInput = input
                        task.defer(function()
                            if window._lastCapturedInput == input then window._lastCapturedInput = nil end
                        end)
                        if input.KeyCode == Enum.KeyCode.Escape then item:Set(Enum.KeyCode.Unknown)
                        else item:Set(input.KeyCode) end
                    elseif not processed and not window._capturingKey and window._lastCapturedInput ~= input and input.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode == item:Get() then
                        callback(opts.Callback, input.KeyCode)
                    end
                end)
                return item
            end
            table.insert(self._sections, section)
            return section
        end
        return tab
    end
    return window
end

return Library
