-- The controls below are a UI demonstration, not working game features.
-- Update BRANCH if you publish this library on a different branch.
local BRANCH = "arena/786749f4-neverloseuiroblox"
local BASE = "https://raw.githubusercontent.com/QUANTUMLOADER123/NeverloseUIRoblox/refs/heads/" .. BRANCH
local Library = loadstring(game:HttpGet(BASE .. "/src/neverlose.lua"))()

local Window = Library:CreateWindow({
    Title = "Neverlose",
    Subtitle = "Counter-Strike 2",
    Profile = "Default",
    Scope = "Global",
    Footer = "Lifetime",
    Blur = true,
    BlurIntensity = 1,
    Keybind = Enum.KeyCode.RightShift,
})
local function changed(name)
    return function(value) print(name, value) end
end

-- This page mirrors the layout of the provided Rage screenshot.
local Rage = Window:CreateTab({ Name = "Rage", Icon = "crosshair", Category = "AIMBOT" })
local Main = Rage:CreateSection({ Name = "Main", Side = "Left" })
Main:Toggle({ Name = "Enabled", Flag = "rage_enabled", Default = true, Callback = changed("Enabled") })
Main:Toggle({ Name = "Silent Aim", Flag = "silent_aim", Default = true, Callback = changed("Silent Aim") })
Main:Toggle({ Name = "Automatic Fire", Flag = "automatic_fire", Default = true, Callback = changed("Automatic Fire") })
Main:Toggle({ Name = "Aim Through Walls", Flag = "through_walls", Default = false, Callback = changed("Aim Through Walls") })
Main:Toggle({ Name = "Refine Shot", Flag = "refine_shot", Default = true, Callback = changed("Refine Shot") })
Main:Slider({ Name = "Field of View", Flag = "fov", Min = 0, Max = 180, Default = 180, Suffix = "°", Callback = changed("FOV") })

local Selection = Rage:CreateSection({ Name = "Selection", Side = "Left" })
Selection:Dropdown({ Name = "Prefer", Flag = "prefer", Items = { "Damage", "Accuracy", "Safety" }, Default = "Damage", Callback = changed("Prefer") })
Selection:Dropdown({ Name = "Hitboxes", Flag = "hitboxes", Items = { "Head", "Chest", "Stomach" }, Default = "Head", Callback = changed("Hitboxes") })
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
local Display = Visuals:CreateSection({ Name = "View", Side = "Left" })
Display:Toggle({ Name = "Enabled", Flag = "visuals", Callback = changed("Visuals") })
Display:Colorpicker({ Name = "Accent Color", Flag = "visual_color", Default = Color3.fromRGB(76, 119, 255), Callback = changed("Color") })
Display:Slider({ Name = "Opacity", Flag = "opacity", Min = 0, Max = 100, Default = 80, Suffix = "%", Callback = changed("Opacity") })
local Demo = Visuals:CreateSection({ Name = "Controls", Side = "Right" })
Demo:Textbox({ Name = "Profile name", Flag = "profile", Default = "Default", Callback = function(value) Window:SetProfile(value) end })
Demo:Keybind({ Name = "Action key", Flag = "action_key", Default = Enum.KeyCode.F, Callback = changed("Key pressed"), Changed = changed("Key changed") })
Demo:Button({ Name = "Print flags", Callback = function() for name, value in pairs(Window.Flags) do print(name, value) end end })

local Inventory = Window:CreateTab({ Name = "Inventory", Icon = "layers" })
Inventory:CreateSection({ Name = "Inventory", Side = "Left" }):Label("Your controls go here")
local Misc = Window:CreateTab({ Name = "Miscellaneous", Icon = "sliders-horizontal" })
local Menu = Misc:CreateSection({ Name = "Menu", Side = "Left" })
Menu:Label("Right Shift opens or hides the menu")
Menu:Button({ Name = "Unload interface", Callback = function() Window:Destroy() end })
local Extensions = Window:CreateTab({ Name = "Extensions", Icon = "puzzle", Category = "EXTENSIONS" })
Extensions:CreateSection({ Name = "Extensions", Side = "Left" }):Label("Add your own scripts here")
