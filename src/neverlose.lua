-- Neverlose CS2-style UI library. This module only creates interface elements.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Library = { Version = "2.0.0", Flags = {} }
local theme = {
    background = Color3.fromRGB(8, 12, 18),
    sidebar = Color3.fromRGB(7, 12, 19),
    panel = Color3.fromRGB(15, 17, 25),
    control = Color3.fromRGB(23, 25, 37),
    border = Color3.fromRGB(29, 33, 43),
    separator = Color3.fromRGB(27, 29, 38),
    accent = Color3.fromRGB(76, 119, 255),
    text = Color3.fromRGB(226, 229, 235),
    muted = Color3.fromRGB(124, 132, 144),
    dim = Color3.fromRGB(85, 93, 104),
}

local childOrder = setmetatable({}, { __mode = "k" })
local function create(class, properties, parent)
    local object = Instance.new(class)
    for key, value in pairs(properties or {}) do object[key] = value end
    if parent and object:IsA("GuiObject") and (not properties or properties.LayoutOrder == nil) then
        childOrder[parent] = (childOrder[parent] or 0) + 1
        object.LayoutOrder = childOrder[parent]
    end
    object.Parent = parent
    return object
end
local function corner(object, radius)
    return create("UICorner", { CornerRadius = UDim.new(0, radius or 4) }, object)
end
local function stroke(object, color)
    return create("UIStroke", { Color = color or theme.border, Thickness = 1 }, object)
end
local function padding(object, top, right, bottom, left)
    create("UIPadding", { PaddingTop = UDim.new(0, top), PaddingRight = UDim.new(0, right),
        PaddingBottom = UDim.new(0, bottom), PaddingLeft = UDim.new(0, left) }, object)
end
local function list(object, gap)
    return create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, gap or 0) }, object)
end
local function label(parent, text, size, color)
    return create("TextLabel", { BackgroundTransparency = 1, Size = size, Text = tostring(text or ""),
        TextColor3 = color or theme.text, TextSize = 13, Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, parent)
end
local function button(parent, text, size, color)
    local object = create("TextButton", { AutoButtonColor = false, BackgroundColor3 = color or theme.control,
        BorderSizePixel = 0, Size = size, Text = text or "", TextColor3 = theme.text,
        TextSize = 12, Font = Enum.Font.Gotham }, parent)
    corner(object, 4)
    return object
end
local function callback(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, err = pcall(fn, ...)
    if not ok then warn("[Neverlose UI] callback: " .. tostring(err)) end
end
local function parentGui(gui)
    if type(gethui) == "function" then
        local ok, parent = pcall(gethui)
        if ok and parent and pcall(function() gui.Parent = parent end) then return end
    end
    if pcall(function() gui.Parent = game:GetService("CoreGui") end) then return end
    local player = Players.LocalPlayer
    assert(player, "Neverlose UI needs a LocalPlayer or access to CoreGui")
    gui.Parent = player:WaitForChild("PlayerGui")
end
local function bind(window, signal, fn)
    local connection = signal:Connect(fn)
    table.insert(window._connections, connection)
    return connection
end
local function inputName(key)
    if typeof(key) == "EnumItem" and key ~= Enum.KeyCode.Unknown then return key.Name end
    return "None"
end
local function setFlag(window, flag, value)
    if flag then window.Flags[flag] = value; Library.Flags[flag] = value end
end

function Library:CreateWindow(options)
    options = options or {}
    local window = { Flags = {}, _connections = {}, _tabs = {}, _sections = {}, _destroyed = false }
    local menuKey = options.Keybind or Enum.KeyCode.RightShift
    local gui = create("ScreenGui", { Name = "NeverloseUI", ResetOnSpawn = false, IgnoreGuiInset = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 100 })
    parentGui(gui)
    window.Gui = gui
    local root = create("Frame", { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(820, 630),
        BackgroundColor3 = theme.background, BorderSizePixel = 0, Active = true }, gui)
    window.Root = root
    corner(root, 14); stroke(root)
    local scale = create("UIScale", { Scale = 1 }, root)
    local function updateScale()
        local camera = workspace.CurrentCamera
        if camera then
            local viewport = camera.ViewportSize
            scale.Scale = math.min(1, math.max(0.25, math.min((viewport.X - 20) / 820, (viewport.Y - 20) / 630)))
        end
    end
    updateScale()
    local cameraConnection
    local function observeCamera()
        if cameraConnection then cameraConnection:Disconnect() end
        local camera = workspace.CurrentCamera
        if camera then cameraConnection = bind(window, camera:GetPropertyChangedSignal("ViewportSize"), updateScale) end
        updateScale()
    end
    observeCamera()
    bind(window, workspace:GetPropertyChangedSignal("CurrentCamera"), observeCamera)

    -- Sidebar and identity block.
    local sidebar = create("Frame", { Size = UDim2.new(0, 174, 1, 0), BackgroundColor3 = theme.sidebar, BorderSizePixel = 0 }, root)
    corner(sidebar, 14)
    create("Frame", { Position = UDim2.new(1, -14, 0, 0), Size = UDim2.new(0, 14, 1, 0), BackgroundColor3 = theme.sidebar, BorderSizePixel = 0 }, sidebar)
    create("Frame", { Position = UDim2.new(1, -1, 0, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = theme.border, BorderSizePixel = 0 }, sidebar)
    local logo = create("Frame", { Position = UDim2.fromOffset(13, 14), Size = UDim2.fromOffset(37, 37), BackgroundColor3 = Color3.fromRGB(9, 25, 44), BorderSizePixel = 0 }, sidebar)
    corner(logo, 7)
    local logoText = label(logo, options.LogoText or "NL", UDim2.fromScale(1, 1), Color3.fromRGB(225, 242, 255))
    logoText.TextXAlignment = Enum.TextXAlignment.Center; logoText.Font = Enum.Font.GothamBold; logoText.TextSize = 15
    local brand = label(sidebar, options.Title or "Neverlose", UDim2.new(1, -67, 0, 21), theme.text)
    brand.Position = UDim2.fromOffset(60, 14); brand.Font = Enum.Font.GothamBold; brand.TextSize = 14
    local subbrand = label(sidebar, options.Subtitle or "Counter-Strike 2", UDim2.new(1, -67, 0, 14), theme.dim)
    subbrand.Position = UDim2.fromOffset(60, 34); subbrand.TextSize = 9
    create("Frame", { Position = UDim2.fromOffset(13, 65), Size = UDim2.new(1, -26, 0, 1), BackgroundColor3 = theme.separator, BorderSizePixel = 0 }, sidebar)
    local nav = create("ScrollingFrame", { Position = UDim2.fromOffset(10, 73), Size = UDim2.new(1, -20, 1, -142),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = theme.dim, CanvasSize = UDim2.new() }, sidebar)
    local navLayout = list(nav, 3)
    local function updateNav() nav.CanvasSize = UDim2.fromOffset(0, navLayout.AbsoluteContentSize.Y + 4) end
    bind(window, navLayout:GetPropertyChangedSignal("AbsoluteContentSize"), updateNav); updateNav()
    create("Frame", { Position = UDim2.new(0, 13, 1, -60), Size = UDim2.new(1, -26, 0, 1), BackgroundColor3 = theme.separator, BorderSizePixel = 0 }, sidebar)
    local avatar = create("Frame", { Position = UDim2.new(0, 14, 1, -50), Size = UDim2.fromOffset(34, 34), BackgroundColor3 = Color3.fromRGB(17, 34, 62), BorderSizePixel = 0 }, sidebar)
    corner(avatar, 17)
    local avatarText = label(avatar, options.AvatarText or "NL", UDim2.fromScale(1, 1), theme.accent)
    avatarText.TextXAlignment = Enum.TextXAlignment.Center; avatarText.Font = Enum.Font.GothamBold; avatarText.TextSize = 11
    local user = label(sidebar, options.User or (Players.LocalPlayer and Players.LocalPlayer.Name) or "User", UDim2.new(1, -75, 0, 19))
    user.Position = UDim2.new(0, 57, 1, -51); user.TextSize = 12
    local footer = label(sidebar, options.Footer or "Lifetime", UDim2.new(1, -75, 0, 15), theme.dim)
    footer.Position = UDim2.new(0, 57, 1, -33); footer.TextSize = 10
    local userArrow = label(sidebar, "›", UDim2.fromOffset(16, 30), theme.text)
    userArrow.Position = UDim2.new(1, -25, 1, -48); userArrow.TextSize = 19

    -- Compact profile bar. Search filters controls in every tab.
    local header = create("Frame", { Position = UDim2.fromOffset(174, 0), Size = UDim2.new(1, -174, 0, 61), BackgroundTransparency = 1, Active = true }, root)
    local profile = create("Frame", { Position = UDim2.fromOffset(16, 14), Size = UDim2.fromOffset(172, 32), BackgroundColor3 = theme.background, BorderSizePixel = 0 }, header)
    corner(profile, 5); stroke(profile)
    local saveIcon = label(profile, "▣", UDim2.fromOffset(33, 32), theme.text); saveIcon.TextXAlignment = Enum.TextXAlignment.Center; saveIcon.TextSize = 15
    create("Frame", { Position = UDim2.fromOffset(33, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = theme.border, BorderSizePixel = 0 }, profile)
    local profileText = label(profile, options.Profile or "Default", UDim2.new(1, -55, 1, 0), theme.text)
    profileText.Position = UDim2.fromOffset(43, 0); profileText.TextSize = 12
    local profileArrow = label(profile, "⌄", UDim2.fromOffset(17, 32), theme.muted); profileArrow.Position = UDim2.new(1, -20, 0, 0)
    local scope = label(header, options.Scope or "Global  ⌄", UDim2.fromOffset(78, 32), theme.muted)
    scope.Position = UDim2.fromOffset(199, 14); scope.TextXAlignment = Enum.TextXAlignment.Center; scope.TextSize = 11
    scope.BackgroundTransparency = 0; scope.BackgroundColor3 = theme.background; corner(scope, 5); stroke(scope)
    local search = create("TextBox", { Position = UDim2.new(1, -169, 0, 15), Size = UDim2.fromOffset(145, 30),
        BackgroundColor3 = theme.background, BorderSizePixel = 0, TextColor3 = theme.text, PlaceholderColor3 = theme.muted,
        PlaceholderText = "⌕  Search", Text = "", TextSize = 12, Font = Enum.Font.Gotham, ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left }, header)
    corner(search, 5); padding(search, 0, 6, 0, 8)
    local close = button(header, "×", UDim2.fromOffset(21, 25), theme.background)
    close.Position = UDim2.new(1, -23, 0, 17); close.TextColor3 = theme.muted; close.TextSize = 17
    create("Frame", { Position = UDim2.new(0, 16, 1, -1), Size = UDim2.new(1, -32, 0, 1), BackgroundColor3 = theme.separator, BorderSizePixel = 0 }, header)
    local pages = create("Frame", { Position = UDim2.fromOffset(174, 61), Size = UDim2.new(1, -174, 1, -61), BackgroundTransparency = 1 }, root)
    function window:SetVisible(visible) if not self._destroyed then gui.Enabled = not not visible end end
    function window:Toggle() if not self._destroyed then self:SetVisible(not gui.Enabled) end end
    function window:Destroy()
        if self._destroyed then return end
        self._destroyed = true
        for _, connection in ipairs(self._connections) do connection:Disconnect() end
        gui:Destroy()
    end
    function window:SetProfile(name) profileText.Text = tostring(name or "Default") end
    bind(window, close.MouseButton1Click, function() window:SetVisible(false) end)
    bind(window, UserInputService.InputBegan, function(input, processed)
        if not processed and not window._capturingKey and input.KeyCode == menuKey then window:Toggle() end
    end)
    local dragging, dragStart, startPosition, dragInput
    bind(window, header.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging, dragStart, startPosition, dragInput = true, input.Position, root.Position, input
        end
    end)
    bind(window, UserInputService.InputEnded, function(input) if input == dragInput then dragging = false end end)
    bind(window, UserInputService.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input == dragInput) then
            local delta = input.Position - dragStart
            root.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
        end
    end)
    local function applySearch()
        local query = string.lower(search.Text)
        for _, section in ipairs(window._sections) do
            local any = false
            for _, entry in ipairs(section._entries) do
                local visible = query == "" or string.find(string.lower(entry.name), query, 1, true) ~= nil
                entry.object.Visible = visible
                any = any or visible
            end
            section._wrapper.Visible = query == "" or any
        end
    end
    bind(window, search:GetPropertyChangedSignal("Text"), applySearch)

    function window:CreateTab(tabOptions)
        tabOptions = tabOptions or {}
        local tab = { _window = self, Name = tabOptions.Name or "Tab", _sections = {} }
        if tabOptions.Category then
            local category = label(nav, string.upper(tabOptions.Category), UDim2.new(1, -10, 0, 24), theme.dim)
            category.TextSize = 9; padding(category, 7, 0, 0, 8)
        end
        local navButton = button(nav, "", UDim2.new(1, 0, 0, 31), Color3.fromRGB(27, 35, 47))
        navButton.BackgroundTransparency = 1; navButton:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 6)
        local navIcon = label(navButton, tabOptions.Icon or "◇", UDim2.fromOffset(25, 31), theme.muted)
        navIcon.Position = UDim2.fromOffset(7, 0); navIcon.TextSize = 14; navIcon.TextXAlignment = Enum.TextXAlignment.Center
        local navText = label(navButton, tab.Name, UDim2.new(1, -43, 1, 0), theme.muted)
        navText.Position = UDim2.fromOffset(39, 0); navText.TextSize = 12
        local page = create("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false,
            BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = theme.dim, CanvasSize = UDim2.new() }, pages)
        local columns, layouts = {}, {}
        for i = 1, 2 do
            local column = create("Frame", { Position = UDim2.new((i - 1) * 0.5, i == 1 and 16 or 5, 0, 13),
                Size = UDim2.new(0.5, -21, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, page)
            columns[i] = column; layouts[i] = list(column, 12)
        end
        local function updateCanvas()
            page.CanvasSize = UDim2.fromOffset(0, math.max(layouts[1].AbsoluteContentSize.Y, layouts[2].AbsoluteContentSize.Y) + 28)
        end
        for _, layout in ipairs(layouts) do bind(window, layout:GetPropertyChangedSignal("AbsoluteContentSize"), updateCanvas) end
        updateCanvas()
        tab._page, tab._button, tab._navText, tab._navIcon = page, navButton, navText, navIcon
        function tab:Select()
            for _, other in ipairs(window._tabs) do
                local selected = other == self
                other._page.Visible = selected; other._button.BackgroundTransparency = selected and 0 or 1
                other._navText.TextColor3 = selected and theme.text or theme.muted
                other._navIcon.TextColor3 = selected and theme.accent or theme.muted
            end
        end
        bind(window, navButton.MouseButton1Click, function() tab:Select() end)
        table.insert(window._tabs, tab)
        if #window._tabs == 1 then tab:Select() end

        function tab:CreateSection(sectionOptions)
            sectionOptions = sectionOptions or {}
            local side = sectionOptions.Side
            local column = columns[(side == "Right" or side == "right" or side == 2) and 2 or 1]
            local section = { _window = window, _entries = {} }
            local wrapper = create("Frame", { Size = UDim2.new(1, -2, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, column)
            section._wrapper = wrapper
            list(wrapper, 0)
            local sectionTitle = label(wrapper, string.upper(sectionOptions.Name or "Section"), UDim2.new(1, 0, 0, 21), theme.dim)
            sectionTitle.TextSize = 10; padding(sectionTitle, 0, 0, 0, 13)
            local panel = create("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = theme.panel, BorderSizePixel = 0 }, wrapper)
            corner(panel, 11); stroke(panel); padding(panel, 3, 11, 3, 11); list(panel, 0)
            local function register(object, name)
                table.insert(section._entries, { object = object, name = tostring(name or "") })
                if search.Text ~= "" then applySearch() end
                return object
            end
            local function row(parent, height)
                local object = create("Frame", { Size = UDim2.new(1, 0, 0, height or 36), BackgroundTransparency = 1 }, parent or panel)
                create("Frame", { Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = theme.separator, BorderSizePixel = 0 }, object)
                return object
            end
            local function control(flag, initial, render, fn)
                local value = initial
                local result = {}
                function result:Get() return value end
                function result:Set(nextValue, silent)
                    value = nextValue; setFlag(window, flag, value); render(value)
                    if not silent then callback(fn, value) end
                end
                result:Set(initial, true)
                return result
            end
            function section:Label(text)
                local container = register(row(nil, 36), text)
                return label(container, text, UDim2.fromScale(1, 1), theme.text)
            end
            function section:Button(opts)
                opts = opts or {}
                local container = register(row(nil, 38), opts.Name or "Button")
                local action = button(container, opts.Name or "Button", UDim2.new(1, 0, 0, 29), theme.control)
                action.Position = UDim2.fromOffset(0, 4)
                bind(window, action.MouseButton1Click, function() callback(opts.Callback) end)
                return action
            end
            function section:Toggle(opts)
                opts = opts or {}
                local container = register(row(), opts.Name or "Toggle")
                label(container, opts.Name or "Toggle", UDim2.new(1, -47, 1, 0))
                local track = button(container, "", UDim2.fromOffset(32, 18), Color3.fromRGB(4, 10, 16))
                track.Position = UDim2.new(1, -32, 0.5, -9); track:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 9)
                local knob = create("Frame", { Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = theme.muted, BorderSizePixel = 0 }, track)
                corner(knob, 7)
                local item = control(opts.Flag, not not opts.Default, function(value)
                    track.BackgroundColor3 = value and theme.accent or Color3.fromRGB(4, 10, 16)
                    knob.Position = UDim2.fromOffset(value and 16 or 2, 2)
                    knob.BackgroundColor3 = value and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(128, 141, 152)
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
                local step = tonumber(opts.Step) or 1; assert(step > 0, "Slider Step must be positive")
                local container = register(row(), opts.Name or "Slider")
                label(container, opts.Name or "Slider", UDim2.new(1, -145, 1, 0))
                local valueText = label(container, "", UDim2.fromOffset(46, 22), theme.text)
                valueText.Position = UDim2.new(1, -46, 0.5, -11); valueText.TextXAlignment = Enum.TextXAlignment.Center
                valueText.TextSize = 11; valueText.BackgroundTransparency = 0; valueText.BackgroundColor3 = theme.control; corner(valueText, 5)
                local hit = button(container, "", UDim2.fromOffset(83, 24), theme.panel)
                hit.Position = UDim2.new(1, -140, 0.5, -12)
                local bar = create("Frame", { Position = UDim2.new(0, 0, 0.5, -2), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = Color3.fromRGB(28, 33, 44), BorderSizePixel = 0 }, hit)
                corner(bar, 2)
                local fill = create("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = theme.accent, BorderSizePixel = 0 }, bar); corner(fill, 2)
                local knob = create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0 }, bar); corner(knob, 6)
                local item = control(opts.Flag, min, function(value)
                    local ratio = (value - min) / (max - min); fill.Size = UDim2.fromScale(ratio, 1); knob.Position = UDim2.fromScale(ratio, 0.5)
                    valueText.Text = tostring(value) .. (opts.Suffix or "")
                end, opts.Callback)
                local originalSet = item.Set
                function item:Set(value, silent)
                    value = tonumber(value) or min
                    value = math.clamp(min + math.floor((value - min) / step + 0.5) * step, min, max)
                    originalSet(self, math.floor(value * 1000000 + 0.5) / 1000000, silent)
                end
                item:Set(opts.Default or min, true)
                local sliding = false
                local function update(input)
                    if bar.AbsoluteSize.X <= 0 then return end
                    item:Set(min + math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1) * (max - min))
                end
                bind(window, hit.InputBegan, function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then sliding = input; update(input) end
                end)
                bind(window, UserInputService.InputChanged, function(input) if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input == sliding) then update(input) end end)
                bind(window, UserInputService.InputEnded, function(input) if input == sliding then sliding = false end end)
                return item
            end
            function section:Dropdown(opts)
                opts = opts or {}
                local items = opts.Items or {}
                local group = register(create("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, panel), opts.Name or "Dropdown")
                list(group, 0)
                local container = row(group)
                label(container, opts.Name or "Dropdown", UDim2.new(1, -132, 1, 0))
                local selectButton = button(container, "", UDim2.fromOffset(125, 24), theme.control)
                selectButton.Position = UDim2.new(1, -125, 0.5, -12)
                local selectedLabel = label(selectButton, "", UDim2.new(1, -25, 1, 0), theme.text)
                selectedLabel.Position = UDim2.fromOffset(7, 0); selectedLabel.TextSize = 11
                local arrow = label(selectButton, "⌄", UDim2.fromOffset(19, 24), theme.muted)
                arrow.Position = UDim2.new(1, -19, 0, 0); arrow.TextXAlignment = Enum.TextXAlignment.Center
                local choices = create("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false }, group)
                padding(choices, 2, 0, 4, 0); list(choices, 2)
                local item = control(opts.Flag, nil, function(value) selectedLabel.Text = value and tostring(value) or "Select" end, opts.Callback)
                local originalSet = item.Set
                function item:Set(value, silent)
                    if value ~= nil and not table.find(items, value) then return end
                    originalSet(self, value, silent)
                end
                local optionConnections = {}
                local function rebuild()
                    for _, connection in ipairs(optionConnections) do connection:Disconnect() end
                    optionConnections = {}
                    for _, child in ipairs(choices:GetChildren()) do if child:IsA("TextButton") then child:Destroy() end end
                    for _, value in ipairs(items) do
                        local option = button(choices, tostring(value), UDim2.new(1, 0, 0, 27), theme.control)
                        option.TextXAlignment = Enum.TextXAlignment.Left; padding(option, 0, 5, 0, 9)
                        table.insert(optionConnections, bind(window, option.MouseButton1Click, function()
                            item:Set(value); choices.Visible = false; arrow.Text = "⌄"
                        end))
                    end
                end
                function item:Refresh(newItems, default)
                    assert(type(newItems) == "table", "Dropdown items must be a table")
                    items = newItems; rebuild()
                    if default ~= nil and table.find(items, default) then self:Set(default)
                    elseif not table.find(items, self:Get()) then self:Set(nil) end
                end
                rebuild(); item:Set(opts.Default ~= nil and opts.Default or items[1], true)
                bind(window, selectButton.MouseButton1Click, function() choices.Visible = not choices.Visible; arrow.Text = choices.Visible and "⌃" or "⌄" end)
                return item
            end
            function section:Textbox(opts)
                opts = opts or {}
                local container = register(row(), opts.Name or "Textbox")
                label(container, opts.Name or "Textbox", UDim2.new(1, -132, 1, 0))
                local box = create("TextBox", { Position = UDim2.new(1, -125, 0.5, -12), Size = UDim2.fromOffset(125, 24),
                    BackgroundColor3 = theme.control, BorderSizePixel = 0, TextColor3 = theme.text, PlaceholderColor3 = theme.muted,
                    PlaceholderText = opts.Placeholder or "Enter text...", Text = "", TextSize = 11, Font = Enum.Font.Gotham,
                    ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left }, container)
                corner(box, 4); padding(box, 0, 7, 0, 7)
                local item = control(opts.Flag, tostring(opts.Default or ""), function(value) box.Text = tostring(value) end, opts.Callback)
                local originalSet = item.Set
                function item:Set(value, silent) originalSet(self, tostring(value or ""), silent) end
                bind(window, box.FocusLost, function() item:Set(box.Text) end)
                return item
            end
            function section:Colorpicker(opts)
                opts = opts or {}
                local group = register(create("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, panel), opts.Name or "Color")
                list(group, 0)
                local container = row(group)
                label(container, opts.Name or "Color", UDim2.new(1, -45, 1, 0))
                local swatch = button(container, "", UDim2.fromOffset(20, 20))
                swatch.Position = UDim2.new(1, -22, 0.5, -10)
                swatch:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 10)
                local inputs = create("Frame", { Size = UDim2.new(1, 0, 0, 35), BackgroundTransparency = 1, Visible = false }, group)
                local boxes = {}
                for i, component in ipairs({ "R", "G", "B" }) do
                    local box = create("TextBox", { Position = UDim2.new((i - 1) / 3, i == 1 and 0 or 3, 0, 2),
                        Size = UDim2.new(1 / 3, -4, 0, 26), BackgroundColor3 = theme.control, BorderSizePixel = 0,
                        TextColor3 = theme.text, PlaceholderColor3 = theme.muted, PlaceholderText = component,
                        Text = "", TextSize = 11, Font = Enum.Font.Gotham, ClearTextOnFocus = false }, inputs)
                    corner(box, 4); boxes[i] = box
                end
                local item = control(opts.Flag, opts.Default or Color3.fromRGB(255, 255, 255), function(value)
                    swatch.BackgroundColor3 = value
                    boxes[1].Text = tostring(math.floor(value.R * 255 + 0.5))
                    boxes[2].Text = tostring(math.floor(value.G * 255 + 0.5))
                    boxes[3].Text = tostring(math.floor(value.B * 255 + 0.5))
                end, opts.Callback)
                local originalSet = item.Set
                function item:Set(value, silent)
                    if typeof(value) ~= "Color3" then return end
                    originalSet(self, value, silent)
                end
                for _, box in ipairs(boxes) do
                    bind(window, box.FocusLost, function()
                        local current = item:Get()
                        local r = math.clamp(tonumber(boxes[1].Text) or current.R * 255, 0, 255)
                        local g = math.clamp(tonumber(boxes[2].Text) or current.G * 255, 0, 255)
                        local b = math.clamp(tonumber(boxes[3].Text) or current.B * 255, 0, 255)
                        item:Set(Color3.fromRGB(r, g, b))
                    end)
                end
                bind(window, swatch.MouseButton1Click, function() inputs.Visible = not inputs.Visible end)
                return item
            end
            function section:Keybind(opts)
                opts = opts or {}
                local container = register(row(), opts.Name or "Keybind")
                label(container, opts.Name or "Keybind", UDim2.new(1, -85, 1, 0))
                local keyButton = button(container, "", UDim2.fromOffset(70, 24), theme.control)
                keyButton.Position = UDim2.new(1, -70, 0.5, -12)
                local item = control(opts.Flag, opts.Default or Enum.KeyCode.Unknown, function(value) keyButton.Text = inputName(value) end, opts.Changed)
                local originalSet = item.Set
                function item:Set(value, silent)
                    if typeof(value) ~= "EnumItem" or value.EnumType ~= Enum.KeyCode then return end
                    originalSet(self, value, silent)
                end
                local capturing = false
                bind(window, keyButton.MouseButton1Click, function()
                    if window._capturingKey then return end
                    capturing = true; window._capturingKey = true; keyButton.Text = "..."
                end)
                bind(window, UserInputService.InputBegan, function(input, processed)
                    if capturing then
                        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
                        capturing = false; window._capturingKey = false; window._lastCapturedInput = input
                        task.defer(function() if window._lastCapturedInput == input then window._lastCapturedInput = nil end end)
                        if input.KeyCode == Enum.KeyCode.Escape then item:Set(Enum.KeyCode.Unknown) else item:Set(input.KeyCode) end
                    elseif not processed and not window._capturingKey and window._lastCapturedInput ~= input and input.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode == item:Get() then
                        callback(opts.Callback, input.KeyCode)
                    end
                end)
                return item
            end
            table.insert(self._sections, section); table.insert(window._sections, section)
            if search.Text ~= "" then applySearch() end
            return section
        end
        return tab
    end
    return window
end

return Library
