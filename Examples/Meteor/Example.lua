--[[
    Copyright (c) 2026 IdkRandomUsernameok
    Licensed under the PolyForm Strict License 1.0.0.
    https://raw.githubusercontent.com/IdkRandomUsernameok/PublicLibraries/refs/heads/main/LICENSE.md
]]

-- I recommend using the DemoWindow to see all the features, this is a snippet example of it being used
-- I also don't recommend reading this as how to setup your menu

local Meteor = loadstring(game:HttpGet("https://raw.githubusercontent.com/IdkRandomUsernameok/PublicLibraries/refs/heads/main/Libraries/Meteor.lua"))()
local Lp = game:GetService("Players").LocalPlayer
local Lighting = game:GetService("Lighting")
local Runservice = game:GetService("RunService")

local Env = _G
if type(getgenv) == "function" then
local Ok, Result = pcall(getgenv)
if Ok and type(Result) == "table" then Env = Result end
end

if type(Env.__meteor_custom_demo_cleanup) == "function" then
pcall(Env.__meteor_custom_demo_cleanup)
end

Meteor.Init(nil, nil, { DefaultTabs = false })

local Speed = Meteor.State(false)
local Walkspeed = Meteor.State(24)
local Jump = Meteor.State(false)
local Jumppower = Meteor.State(75)
local Fullbright = Meteor.State(false)

local Hum
local Oldspeed
local Oldjump
local Oldusejump
local Oldbrightness
local Oldclock
local Oldfog
local Speedactive = false
local Jumpactive = false
local Brightactive = false

local Fps = 0
local Elapsed = 0
local Frames = 0

local Connection = Runservice.Heartbeat:Connect(function(Dt)
Frames += 1
Elapsed += Dt
if Elapsed >= 1 then
Fps = math.floor(Frames / Elapsed + 0.5)
Frames = 0
Elapsed = 0
end
local Char = Lp.Character
local Current = Char and Char:FindFirstChildOfClass("Humanoid")

if Current ~= Hum then
if Hum and Hum.Parent then
if Speedactive then Hum.WalkSpeed = Oldspeed end
if Jumpactive then
Hum.UseJumpPower = Oldusejump
Hum.JumpPower = Oldjump
end
end
Hum = Current
Speedactive = false
Jumpactive = false
end

if Hum then
if Speed.value then
if not Speedactive then Oldspeed = Hum.WalkSpeed end
Speedactive = true
Hum.WalkSpeed = Walkspeed.value
elseif Speedactive then
Hum.WalkSpeed = Oldspeed
Speedactive = false
end

if Jump.value then
if not Jumpactive then
Oldusejump = Hum.UseJumpPower
Oldjump = Hum.JumpPower
end
Jumpactive = true
Hum.UseJumpPower = true
Hum.JumpPower = Jumppower.value
elseif Jumpactive then
Hum.UseJumpPower = Oldusejump
Hum.JumpPower = Oldjump
Jumpactive = false
end
end

if Fullbright.value then
if not Brightactive then
Oldbrightness = Lighting.Brightness
Oldclock = Lighting.ClockTime
Oldfog = Lighting.FogEnd
end
Brightactive = true
Lighting.Brightness = 2
Lighting.ClockTime = 14
Lighting.FogEnd = 100000
elseif Brightactive then
Lighting.Brightness = Oldbrightness
Lighting.ClockTime = Oldclock
Lighting.FogEnd = Oldfog
Brightactive = false
end
end)

pcall(function()
Env.__meteor_custom_demo_cleanup = function()
Connection:Disconnect()
if Hum and Hum.Parent then
if Speedactive then Hum.WalkSpeed = Oldspeed end
if Jumpactive then
Hum.UseJumpPower = Oldusejump
Hum.JumpPower = Oldjump
end
end
if Brightactive then
Lighting.Brightness = Oldbrightness
Lighting.ClockTime = Oldclock
Lighting.FogEnd = Oldfog
end
end
end)

local Theme = Meteor.State("Meteor", "@Custom.GUI.Theme")
local Scale = Meteor.State(1, "@Custom.GUI.Scale")
local Hidehud = Meteor.State(false, "@Custom.GUI.HideHUD")
local Showtooltips = Meteor.State(true, "@Custom.Config.Tooltips")
local Mobilebutton = Meteor.State("Auto", "@Custom.Config.MobileButton")
local Watermark = Meteor.State(true, "@Custom.HUD.Watermark")
local Showfps = Meteor.State(true, "@Custom.HUD.FPS")
local Showmodules = Meteor.State(true, "@Custom.HUD.Modules")
local Hudscale = Meteor.State(1, "@Custom.HUD.Scale")
local Profile = Meteor.State("")
local Friend = Meteor.State("")
local Profiles = {}

Theme:OnChange(function(Value)
Meteor.SetTheme(Value)
end)
Scale:OnChange(function(Value)
task.defer(function() Meteor.UpdateGlobalConfig({ Scale = Value }) end)
end)
Hidehud:OnChange(function(Value)
Meteor.UpdateGlobalConfig({ HideHud = Value })
end)
Showtooltips:OnChange(function(Value)
Meteor.UpdateGlobalConfig({ ShowTooltips = Value })
end)
Mobilebutton:OnChange(function(Value)
Meteor.UpdateGlobalConfig({ ShowMobileButton = if Value == "Always" then true elseif Value == "Never" then false else "Auto" })
end)
Hudscale:OnChange(function(Value)
Meteor.UpdateGlobalConfig({ HudScale = Value })
end)

task.spawn(function()
Profiles = Meteor.GetProfiles()
end)

Meteor:Connect(function()
Meteor.Tab({ "Modules" })

Meteor.Window({ "Movement" })
Meteor.Module({ "Speed", "Changes your character's walk speed locally." }, { IsEnabled = Speed })
Meteor.Group({ "General" })
Meteor.Slider({ "Walk Speed", 1, 0, 100, 0 }, { number = Walkspeed })
Meteor.End()
Meteor.End()

Meteor.Module({ "High Jump", "Changes your character's jump power locally." }, { IsEnabled = Jump })
Meteor.Group({ "General" })
Meteor.Slider({ "Jump Power", 1, 0, 150, 0 }, { number = Jumppower })
Meteor.End()
Meteor.End()
Meteor.End()

Meteor.Window({ "Visual" })
Meteor.Module({ "Fullbright", "Brightens the local environment." }, { IsEnabled = Fullbright })
Meteor.End()
Meteor.End()

Meteor.SearchWindow({ nil, "S" })
Meteor.FavoritesWindow({ nil, "F" })
Meteor.Text({ "Left click - Toggle module" })
Meteor.Text({ "Right click or hold - Module settings" })
Meteor.End()

Meteor.Tab({ "Config" })
Meteor.Window({ "Config", 470, nil, nil, true })
Meteor.Group({ "General" })
Meteor.Checkbox({ "Tooltips" }, { IsChecked = Showtooltips })
Meteor.Dropdown({ "Mobile Button", { "Auto", "Always", "Never" } }, { value = Mobilebutton })
Meteor.End()
Meteor.End()
Meteor.End()

Meteor.Tab({ "GUI" })
Meteor.Window({ "GUI", 470, nil, nil, true })
Meteor.Group({ "Appearance" })
Meteor.Dropdown({ "Theme", Meteor.ThemeOrder }, { value = Theme })
Meteor.Slider({ "Scale", 0, 0.5, 2, 2 }, { number = Scale })
Meteor.Checkbox({ "Hide HUD while open" }, { IsChecked = Hidehud })
Meteor.End()
if Meteor.Button({ "Reset Layout" }).clicked() then Meteor.ResetLayout() end
Meteor.End()
Meteor.End()

Meteor.Tab({ "HUD" })
Meteor.Window({ "HUD", 470, nil, nil, true })
Meteor.Group({ "Elements" })
Meteor.Checkbox({ "Watermark" }, { IsChecked = Watermark })
Meteor.Checkbox({ "FPS" }, { IsChecked = Showfps })
Meteor.Checkbox({ "Active Modules" }, { IsChecked = Showmodules })
Meteor.Slider({ "Text Scale", 0, 0.5, 3, 2 }, { number = Hudscale })
Meteor.End()
if Meteor.Button({ "Edit HUD" }).clicked() then Meteor.SetHudEditing(true) end
Meteor.End()
Meteor.End()

Meteor.Tab({ "Friends" })
Meteor.Window({ "Friends", 420, nil, nil, true })
Meteor.Group({ "Friends" })
for V2, V in Meteor.GetFriends() do
Meteor.PushId(V.name)
Meteor.SameLine({ 4 })
Meteor.Text({ V.name })
if Meteor.Button({ "Remove" }).clicked() then Meteor.RemoveFriend(V.name) end
Meteor.End()
Meteor.PopId()
end
if #Meteor.GetFriends() == 0 then Meteor.Text({ "No friends yet.", "Secondary" }) end
Meteor.End()
Meteor.PushNoSave()
Meteor.SameLine({ 4 })
Meteor.InputText({ nil, "Username or user id" }, { text = Friend })
if Meteor.Button({ "Add" }).clicked() then
local Name = Friend.value
task.spawn(function()
if Meteor.AddFriend(Name) then Friend:set("") end
end)
end
Meteor.End()
Meteor.PopNoSave()
Meteor.End()
Meteor.End()

Meteor.Tab({ "Profiles" })
Meteor.Window({ "Profiles", 470, nil, nil, true })
for V2, V in Profiles do
Meteor.PushId(V)
Meteor.SameLine({ 4 })
Meteor.Text({ V })
if Meteor.Button({ "Save" }).clicked() then
task.spawn(function()
local Ok, Message = Meteor.SaveProfile(V)
Meteor.Notify("Profiles", if Ok then "Saved " .. V else tostring(Message), 3)
Profiles = Meteor.GetProfiles()
end)
end
if Meteor.Button({ "Load" }).clicked() then
task.spawn(function()
local Ok, Message = Meteor.LoadProfile(V)
Meteor.Notify("Profiles", if Ok then "Loaded " .. V else tostring(Message), 3)
end)
end
if Meteor.Button({ "Delete", "Confirm" }).clicked() then
task.spawn(function()
Meteor.DeleteProfile(V)
Profiles = Meteor.GetProfiles()
end)
end
Meteor.End()
Meteor.PopId()
end
if #Profiles == 0 then Meteor.Text({ "No profiles yet.", "Secondary" }) end
Meteor.PushNoSave()
Meteor.SameLine({ 4 })
Meteor.InputText({ nil, "Profile name" }, { text = Profile })
if Meteor.Button({ "Create" }).clicked() then
local Name = Profile.value
task.spawn(function()
local Ok, Message = Meteor.SaveProfile(Name)
if Ok then Profile:set("") end
Meteor.Notify("Profiles", if Ok then "Created " .. Name else tostring(Message), 3)
Profiles = Meteor.GetProfiles()
end)
end
Meteor.End()
Meteor.PopNoSave()
Meteor.End()
Meteor.End()

if Watermark.value then
Meteor.HudText({ "Watermark", "Meteor Custom Demo", Vector2.new(0, 0), Vector2.new(4, 4) })
end
if Showfps.value then
Meteor.HudText({ "FPS", "FPS: " .. Fps, Vector2.new(0, 0), Vector2.new(4, 24) })
end
if Showmodules.value then Meteor.ActiveModules({ "Active Modules" }) end
end)

Meteor.SetOpen(true)
