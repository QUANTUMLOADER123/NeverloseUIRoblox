-- The controls below are a UI demonstration, not working game features.
-- Update BRANCH if you publish this library on a different branch.
local BRANCH = "arena/786749f4-neverloseuiroblox"
local BASE = "https://raw.githubusercontent.com/QUANTUMLOADER123/NeverloseUIRoblox/refs/heads/" .. BRANCH
local Library = loadstring(game:HttpGet(BASE .. "/src/neverlose.lua"))()

local Window = Library:CreateWindow({
    Title = "Neverlose",
    Subtitle = "Counter-Strike 2",
    Profile = "Unnamed",
    ShowClose = false,
    Scope = "Global",
    ShowScope = false,
    SearchCollapsed = true,
    Accent = Color3.fromRGB(49, 110, 255),
    Footer = "Lifetime",
    Blur = true,
    BlurIntensity = 1,
    Keybind = Enum.KeyCode.RightShift,
})
-- Right-click any flagged control to add a Toggle/Hold binding for its value.
-- Click the profile control to save/load presets. File storage depends on executor support.
-- Optional executor file persistence (only call when desired):
-- Window:SavePresetFile("MyPreset")
-- Window:LoadPresetFile("MyPreset")
local function changed(name)
    return function(value) print(name, value) end
end

-- This page mirrors the layout of the provided Rage screenshot.
local Rage = Window:CreateTab({ Name = "Rage", Icon = "crosshair", Category = "AIMBOT" })
local Main = Rage:CreateSection({ Name = "Main", Side = "Left" })
Main:Toggle({ Name = "Enabled", Flag = "rage_enabled", Default = true, Description = "Enable or disable this setting.", Callback = changed("Enabled") })
Main:Toggle({ Name = "Silent Aim", Flag = "silent_aim", Default = true, Callback = changed("Silent Aim") })
Main:Toggle({ Name = "Automatic Fire", Flag = "automatic_fire", Default = true, Callback = changed("Automatic Fire") })
Main:Toggle({ Name = "Aim Through Walls", Flag = "through_walls", Default = false, Callback = changed("Aim Through Walls") })
Main:Toggle({ Name = "Refine Shot", Flag = "refine_shot", Default = true, Callback = changed("Refine Shot") })
Main:Slider({ Name = "Field of View", Flag = "fov", Min = 0, Max = 180, Default = 180, Suffix = "°", Callback = changed("FOV") })

local Selection = Rage:CreateSection({ Name = "Selection", Side = "Left" })
Selection:Dropdown({ Name = "Prefer", Flag = "prefer", Items = { "Damage", "Accuracy", "Safety" }, Default = "Damage", Callback = changed("Prefer") })
Selection:MultiDropdown({ Name = "Hitboxes", Flag = "hitboxes", Items = { "Head", "Chest", "Stomach" }, Default = { "Head" }, Callback = function(values) print("Hitboxes", table.concat(values, ", ")) end })
Selection:Slider({ Name = "Hit Chance", Flag = "hit_chance", Min = 0, Max = 100, Default = 45, Suffix = "%", Callback = changed("Hit Chance") })
Selection:Slider({ Name = "Min Damage", Flag = "min_damage", Min = 0, Max = 100, Default = 25, Callback = changed("Min Damage") })
Selection:Toggle({ Name = "Quick Stop", Flag = "quick_stop", Default = true, Callback = changed("Quick Stop") })
Selection:Toggle({ Name = "Quick Scope", Flag = "quick_scope", Default = true, Callback = changed("Quick Scope") })

local Other = Rage:CreateSection({ Name = "Other", Side = "Right" })
Other:Dropdown({ Name = "History", Flag = "history", Items = { "High", "Low", "Off" }, Default = "High", Callback = changed("History") })
Other:Dropdown({ Name = "Delay Shot", Flag = "delay", Items = { "Disabled", "Damage", "Hit Chance" }, Default = "Damage", Callback = changed("Delay Shot") })
Other:Dropdown({ Name = "Remove Spread", Flag = "spread", Items = { "Off", "On" }, Default = "Off", Callback = changed("Remove Spread") })
Other:Toggle({ Name = "Duck Peek Assist", Flag = "duck", Default = false, Callback = changed("Duck Peek Assist") })
Other:Toggle({ Name = "Quick Peek Assist", Flag = "peek", Default = false, Callback = changed("Quick Peek Assist") })
Other:Toggle({ Name = "Double Tap", Flag = "double_tap", Default = false, Callback = changed("Double Tap") })

local AntiAim = Rage:CreateSection({ Name = "Anti-Aim", Side = "Right" })
AntiAim:Toggle({ Name = "Enabled", Flag = "anti_aim", Default = true, Callback = changed("Anti-Aim") })
AntiAim:Toggle({ Name = "Suppress Breathing Animations", Flag = "breathing", Default = true, Callback = changed("Breathing") })
AntiAim:Dropdown({ Name = "Leg Movement", Flag = "movement", Items = { "Off", "Sliding", "Walking" }, Default = "Sliding", Callback = changed("Movement") })
AntiAim:Dropdown({ Name = "Pitch", Flag = "pitch", Items = { "Default", "Down", "Up" }, Default = "Default", Callback = changed("Pitch") })
AntiAim:Dropdown({ Name = "Yaw", Flag = "yaw", Items = { "Default", "Backward", "Static" }, Default = "Default", Callback = changed("Yaw") })

local Legit = Window:CreateTab({ Name = "Legit", Icon = "mouse" })
local LegitMain = Legit:CreateSection({ Name = "Main", Side = "Left" })
LegitMain:Toggle({ Name = "Enabled", Flag = "legit", Callback = changed("Legit Enabled") })
local Aim = Legit:CreateSection({ Name = "Aimbot", Side = "Left" })
Aim:Toggle({ Name = "Enabled", Flag = "legit_aim", Callback = changed("Aimbot") })
Aim:Dropdown({ Name = "Activation", Flag = "activation", Items = { "On Attack", "On Key", "Always" }, Callback = changed("Activation") })
Aim:Dropdown({ Name = "Hitboxes", Flag = "legit_hitbox", Items = { "Head", "Chest", "Stomach" }, Callback = changed("Hitboxes") })
Aim:Slider({ Name = "Field of View", Flag = "legit_fov", Min = 0, Max = 180, Default = 20, Suffix = "°", Callback = changed("FOV") })
Aim:Slider({ Name = "Smoothing", Flag = "smoothing", Min = 0, Max = 100, Default = 50, Suffix = "%", Callback = changed("Smoothing") })
Aim:Toggle({ Name = "Quick Scope", Flag = "legit_scope", Callback = changed("Quick Scope") })
local Trigger = Legit:CreateSection({ Name = "Triggerbot", Side = "Right" })
Trigger:Toggle({ Name = "Enabled", Flag = "trigger", Callback = changed("Triggerbot") })
Trigger:Slider({ Name = "Hit Chance", Flag = "trigger_chance", Min = 0, Max = 100, Default = 80, Suffix = "%", Callback = changed("Hit Chance") })
Trigger:Slider({ Name = "Reaction Time", Flag = "reaction", Min = 0, Max = 500, Default = 0, Suffix = "ms", Callback = changed("Reaction") })

local Visuals = Window:CreateTab({ Name = "Visuals", Icon = "image", Category = "COMMON" })
local PlayersPage = Visuals:CreateSubTab({ Name = "Players", Icon = "user" })
local Enemy = PlayersPage:CreateSection({ Name = "Enemy", Side = "Left" })
Enemy:Toggle({ Name = "Enabled", Flag = "players_enabled", Default = false, Callback = changed("Players") })
Enemy:Toggle({ Name = "Offscreen Arrow", Flag = "offscreen", Default = false,
    Color = Color3.fromRGB(245, 245, 245), ColorFlag = "offscreen_color", Callback = changed("Offscreen Arrow") })
Enemy:Toggle({ Name = "Sounds", Flag = "sounds", Default = false,
    Color = Color3.fromRGB(255, 76, 132), ColorFlag = "sounds_color", Callback = changed("Sounds") })

local EnemyModel = PlayersPage:CreateSection({ Name = "Enemy Model", Side = "Left" })
local modes = { "Disabled", "Default", "Flat", "Wireframe", "Glow" }
EnemyModel:Dropdown({ Name = "Player", Flag = "model_player", Items = modes, Color = Color3.fromRGB(145, 175, 255), ColorFlag = "model_player_color", Callback = changed("Player") })
EnemyModel:Dropdown({ Name = "Behind Walls", Flag = "model_walls", Items = modes, Color = Color3.fromRGB(77, 235, 228), ColorFlag = "model_walls_color", Callback = changed("Behind Walls") })
EnemyModel:Dropdown({ Name = "On Shot", Flag = "model_shot", Items = modes, Default = "Glow", Color = Color3.fromRGB(208, 227, 221), ColorFlag = "model_shot_color", Callback = changed("On Shot") })
EnemyModel:Dropdown({ Name = "History", Flag = "model_history", Items = modes, Color = Color3.fromRGB(180, 180, 180), ColorFlag = "model_history_color", Callback = changed("History") })
EnemyModel:Dropdown({ Name = "Ragdolls", Flag = "model_ragdoll", Items = modes, Color = Color3.fromRGB(150, 150, 180), ColorFlag = "model_ragdoll_color", Callback = changed("Ragdolls") })
EnemyModel:Toggle({ Name = "Kill Effect", Flag = "kill_effect", Default = false, Color = Color3.fromRGB(255, 45, 81), ColorFlag = "kill_effect_color", Callback = changed("Kill Effect") })
EnemyModel:Toggle({ Name = "Glow", Flag = "glow", Default = true, Color = Color3.fromRGB(204, 191, 236), ColorFlag = "glow_color", Callback = changed("Glow") })

-- The viewport is a private copy of the local Roblox avatar, not a CS2 model.
PlayersPage:CreatePreview({ Title = "Enemies", Name = "Neverlose", ESPBox = true, Side = "Right" })

local World = Visuals:CreateSubTab({ Name = "World", Icon = "globe" })
local View = World:CreateSection({ Name = "View", Side = "Left" })
View:Toggle({ Name = "Enabled", Flag = "world_enabled", Callback = changed("World") })
View:Colorpicker({ Name = "Accent Color", Flag = "visual_color", Default = Color3.fromRGB(76, 119, 255), Alpha = 1, AlphaFlag = "visual_opacity", AlphaCallback = changed("Color opacity"), Callback = changed("Color") })
View:Slider({ Name = "Opacity", Flag = "opacity", Min = 0, Max = 100, Default = 80, Suffix = "%", Callback = changed("Opacity") })
local Demo = World:CreateSection({ Name = "Controls", Side = "Right" })
Demo:Textbox({ Name = "Profile name", Flag = "profile", Default = "Default", Callback = function(value) Window:SetProfile(value) end })
Demo:Keybind({ Name = "Action key", Flag = "action_key", Default = Enum.KeyCode.F, Mode = "Toggle", ActiveFlag = "action_active",
    Callback = function(key, active) print("Action", key, active) end, Changed = changed("Key changed") })
Demo:Button({ Name = "Print flags", Callback = function() for name, value in pairs(Window.Flags) do print(name, value) end end })

local Inventory = Window:CreateTab({ Name = "Inventory", Icon = "layers" })
Inventory:CreateSection({ Name = "Inventory", Side = "Left" }):Label("Your controls go here")
local Misc = Window:CreateTab({ Name = "Miscellaneous", Icon = "sliders-horizontal" })
local Menu = Misc:CreateSection({ Name = "Menu", Side = "Left" })
Menu:Label("Right Shift opens or hides the menu")
Menu:Button({ Name = "Unload interface", Callback = function() Window:Destroy() end })
local Extensions = Window:CreateTab({ Name = "Extensions", Icon = "puzzle", Category = "EXTENSIONS" })
Extensions:CreateSection({ Name = "Extensions", Side = "Left" }):Label("Add your own scripts here")

-- Open the Players page shown in the reference by default.
PlayersPage:Select()
