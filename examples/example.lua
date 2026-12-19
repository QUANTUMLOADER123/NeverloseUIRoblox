-- The controls below are a UI demonstration, not working game features.
-- Update BRANCH if you publish this library on a different branch.
local BRANCH = "arena/786749f4-neverloseuiroblox"
local BASE = "https://raw.githubusercontent.com/QUANTUMLOADER123/NeverloseUIRoblox/refs/heads/" .. BRANCH
local Library = loadstring(game:HttpGet(BASE .. "/src/neverlose.lua"))()

local Window = Library:CreateWindow({
    Title = "Neverlose",
    Subtitle = "Fling Things and People",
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
-- Click the preset name to open the list, or the save icon to save the current preset.
-- File storage depends on executor support.
-- Optional executor file persistence (only call when desired):
-- Window:SavePresetFile("MyPreset")
-- Window:LoadPresetFile("MyPreset")
local function changed(name)
    return function(value) print(name, value) end
end

-- Top-level Rage fields follow RageSpecs in the source archive. Detail
-- popups (Limiters, Hit Chance, Anti-Aim, etc.) are not implemented here.
local Rage = Window:CreateTab({ Name = "Rage", Icon = "crosshair", Category = "AIMBOT" })
local Main = Rage:CreateSection({ Name = "Main", Side = "Left" })
Main:Toggle({ Name = "Enabled", Flag = "rage_enabled", Default = false, Callback = changed("Enabled") })
Main:Toggle({ Name = "Silent Aim", Flag = "silent_aim", Default = true, Callback = changed("Silent Aim") })
Main:Toggle({ Name = "Automatic Fire", Flag = "automatic_fire", Default = true, Callback = changed("Automatic Fire") })
Main:Toggle({ Name = "Limiters", Flag = "limiters", Default = false, Callback = changed("Limiters") })
Main:Toggle({ Name = "Refine Shot", Flag = "refine_shot", Default = true, Callback = changed("Refine Shot") })
Main:Slider({ Name = "Field of View", Flag = "fov", Min = 0, Max = 180, Step = 0.01, Default = 180, Suffix = "°", Callback = changed("FOV") })

local Selection = Rage:CreateSection({ Name = "Selection", Side = "Left" })
Selection:MultiDropdown({ Name = "Hitboxes", Flag = "hitboxes", Items = { "Head", "Chest", "Stomach", "Arms", "Legs", "Feet" }, Default = { "Head", "Chest", "Stomach", "Arms", "Legs", "Feet" } })
Selection:Slider({ Name = "Extrapolation", Flag = "extrapolation", Min = 0, Max = 100, Default = 50, Suffix = "%", Callback = changed("Extrapolation") })
Selection:Slider({ Name = "Hit Chance", Flag = "hit_chance", Min = 0, Max = 100, Default = 65, Suffix = "%", Callback = changed("Hit Chance") })
Selection:Slider({ Name = "Min Damage", Flag = "min_damage", Min = 1, Max = 101, Default = 10, Callback = changed("Min Damage") })
Selection:Toggle({ Name = "Quick Stop", Flag = "quick_stop", Default = false, Callback = changed("Quick Stop") })
Selection:Toggle({ Name = "Quick Scope", Flag = "quick_scope", Default = false, Callback = changed("Quick Scope") })

local Other = Rage:CreateSection({ Name = "Other", Side = "Right" })
Other:Dropdown({ Name = "History", Flag = "history", Items = { "Low", "Medium", "High", "Maximum" }, Default = "High", Callback = changed("History") })
Other:MultiDropdown({ Name = "Delay Shot", Flag = "delay", Items = { "Damage", "Hit Chance" }, Default = { "Damage", "Hit Chance" } })
Other:Dropdown({ Name = "Remove Spread", Flag = "spread", Items = { "Off", "Seed Check", "Full" }, Default = "Off", Callback = changed("Remove Spread") })
Other:Toggle({ Name = "Duck Peek Assist", Flag = "duck", Default = false, Callback = changed("Duck Peek Assist") })
Other:Toggle({ Name = "Quick Peek Assist", Flag = "peek", Default = false, Callback = changed("Quick Peek Assist") })
Other:Toggle({ Name = "Double Precision", Flag = "double_precision", Default = false, Callback = changed("Double Precision") })
Other:Toggle({ Name = "Double Tap", Flag = "double_tap", Default = false, Callback = changed("Double Tap") })

local AntiAim = Rage:CreateSection({ Name = "Anti-Aim", Side = "Right" })
AntiAim:Toggle({ Name = "Enabled", Flag = "anti_aim", Default = false, Callback = changed("Anti-Aim") })
AntiAim:Dropdown({ Name = "Leg Movement", Flag = "movement", Items = { "Off", "Sliding", "Walking" }, Default = "Off", Callback = changed("Movement") })
-- The original Pitch, Yaw and Mouse Override rows open detailed popups;
-- they are intentionally omitted until those popups are ported.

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
local modes = { "Disabled", "Shaded", "Solid", "Glow", "Glow Outline", "Iridescent", "Water Flow", "Glossy" }
EnemyModel:Dropdown({ Name = "Player", Flag = "model_player", Items = modes, Color = Color3.fromRGB(145, 175, 255), ColorFlag = "model_player_color", Callback = changed("Player") })
EnemyModel:Dropdown({ Name = "Behind Walls", Flag = "model_walls", Items = modes, Color = Color3.fromRGB(77, 235, 228), ColorFlag = "model_walls_color", Callback = changed("Behind Walls") })
EnemyModel:Dropdown({ Name = "On Shot", Flag = "model_shot", Items = modes, Default = "Glow", Color = Color3.fromRGB(208, 227, 221), ColorFlag = "model_shot_color", Callback = changed("On Shot") })
EnemyModel:Dropdown({ Name = "History", Flag = "model_history", Items = modes, Color = Color3.fromRGB(180, 180, 180), ColorFlag = "model_history_color", Callback = changed("History") })
EnemyModel:Dropdown({ Name = "Ragdolls", Flag = "model_ragdoll", Items = modes, Color = Color3.fromRGB(150, 150, 180), ColorFlag = "model_ragdoll_color", Callback = changed("Ragdolls") })
EnemyModel:Toggle({ Name = "Kill Effect", Flag = "kill_effect", Default = false, Color = Color3.fromRGB(255, 45, 81), ColorFlag = "kill_effect_color", Callback = changed("Kill Effect") })
EnemyModel:Toggle({ Name = "Glow", Flag = "glow", Default = true, Color = Color3.fromRGB(204, 191, 236), ColorFlag = "glow_color", Callback = changed("Glow") })

-- 3DModel: a groupbox panel with any model inside (a player character or any
-- model on the map). Model takes an Instance or a name string.
PlayersPage["3DModel"]({ Title = "Enemies", Model = game:GetService("Players").LocalPlayer, ESP = true, Side = "Right" })
-- 2DPlayer: a groupbox panel with the player's avatar, by nickname.
PlayersPage["2DPlayer"]({ Title = "Player", Player = game:GetService("Players").LocalPlayer.Name, Side = "Right", Height = 210 })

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
-- Settings showcase: "..." buttons and Popper rows open the settings popup;
-- an element with a colorpicker keeps its settings inside the picker popup.
Demo:Popper({ Name = "World ESP", Description = "Arrow row opens the settings popup",
    Settings = {
        { Type = "Toggle", Name = "Grenade Trajectory", Flag = "world_grenade", Default = true },
        { Type = "Toggle", Name = "Grenade Proximity Warnings", Flag = "world_warn", Default = true },
    } })
Demo:Toggle({ Name = "Bomb Timer", Flag = "bomb_timer", Default = true, Callback = changed("Bomb timer"),
    Settings = {
        { Type = "Toggle", Name = "Icon", Flag = "bomb_icon", Default = true },
        { Type = "Toggle", Name = "Text", Flag = "bomb_text", Default = true },
        { Type = "Slider", Name = "Duration", Flag = "bomb_duration", Min = 0, Max = 15, Step = 1, Default = 1, Suffix = "t" },
        { Type = "Multi", Name = "Flags", Flag = "bomb_flags", Options = { "Icon", "Text", "Progress Bar" }, Default = { "Text" } },
    } })
Demo:Dropdown({ Name = "Hitsound", Flag = "hitsound", Items = { "Off", "Bell", "Metallic" }, Default = "Off", Callback = changed("Hitsound"),
    Settings = {
        { Type = "Slider", Name = "Volume", Flag = "hitsound_volume", Min = 0, Max = 100, Default = 50, Suffix = "%" },
        { Type = "Combo", Name = "Mode", Flag = "hitsound_mode", Options = { "Normal", "Spatial" }, Default = "Normal" },
    } })
Demo:Colorpicker({ Name = "Tracer Color", Flag = "tracer_color", Default = Color3.fromRGB(79, 125, 255), Alpha = 1, AlphaFlag = "tracer_alpha",
    Callback = changed("Tracer color"),
    Settings = {
        { Type = "Slider", Name = "Thickness", Flag = "tracer_thickness", Min = 1, Max = 10, Default = 2 },
        { Type = "Toggle", Name = "Fade", Flag = "tracer_fade", Default = false },
    } })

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
