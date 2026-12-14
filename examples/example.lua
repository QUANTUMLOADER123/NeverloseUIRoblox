-- Publish this branch (or merge it into main) before using the URL below.
-- Change BRANCH if you publish the library to a different branch.
local BRANCH = "arena/786749f4-neverloseuiroblox"
local BASE = "https://raw.githubusercontent.com/QUANTUMLOADER123/NeverloseUIRoblox/refs/heads/" .. BRANCH
local Library = loadstring(game:HttpGet(BASE .. "/src/neverlose.lua"))()

local Window = Library:CreateWindow({
    Title = "NEVERLOSE",
    Subtitle = "ROBLOX  /  UI LIBRARY",
    Footer = "●  LOCAL USER",
    Keybind = Enum.KeyCode.RightShift,
})

local Main = Window:CreateTab({ Name = "Main", Icon = "◈", Category = "GENERAL", Description = "GENERAL  /  MAIN" })
local General = Main:CreateSection({ Name = "General", Side = "Left" })
General:Label("Example controls")
local enabled = General:Toggle({ Name = "Enabled", Flag = "enabled", Default = true, Callback = function(value)
    print("Enabled:", value)
end })
General:Slider({ Name = "Amount", Flag = "amount", Min = 0, Max = 100, Step = 1, Default = 45, Suffix = "%", Callback = function(value)
    print("Amount:", value)
end })
General:Dropdown({ Name = "Mode", Flag = "mode", Items = { "Default", "Alternative", "Custom" }, Default = "Default", Callback = function(value)
    print("Mode:", value)
end })

local Actions = Main:CreateSection({ Name = "Actions", Side = "Right" })
Actions:Textbox({ Name = "Profile name", Flag = "profile", Placeholder = "Enter a name", Default = "Default", Callback = function(value)
    print("Profile:", value)
end })
Actions:Keybind({ Name = "Action key", Flag = "action_key", Default = Enum.KeyCode.F, Callback = function(key)
    print("Pressed:", key.Name)
end, Changed = function(key)
    print("Bound:", key.Name)
end })
Actions:Button({ Name = "Toggle enabled", Callback = function()
    enabled:Set(not enabled:Get())
end })

local Visuals = Window:CreateTab({ Name = "Visuals", Icon = "◇", Category = "DISPLAY", Description = "DISPLAY  /  VISUALS" })
local Preview = Visuals:CreateSection({ Name = "Preview", Side = 1 })
Preview:Label("Add your own controls here.")
Preview:Toggle({ Name = "Show preview", Flag = "preview", Default = false, Callback = function(value)
    print("Preview:", value)
end })
local Settings = Window:CreateTab({ Name = "Settings", Icon = "⚙", Category = "SYSTEM" })
local Menu = Settings:CreateSection({ Name = "Menu", Side = 1 })
Menu:Label("Right Shift opens / hides the menu.")
Menu:Button({ Name = "Unload interface", Callback = function() Window:Destroy() end })
