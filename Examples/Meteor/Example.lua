-- I recommend using the DemoWindow to see all the features, this is a snippet example of it being used

local meteor = loadstring(game:HttpGet("https://raw.githubusercontent.com/IdkRandomUsernameok/PublicLibraries/refs/heads/main/Libraries/Meteor.lua"))()
local lp = game:GetService("Players").LocalPlayer
local lighting = game:GetService("Lighting")
local runservice = game:GetService("RunService")

local env = _G
if type(getgenv) == "function" then
local ok, result = pcall(getgenv)
if ok and type(result) == "table" then env = result end
end

if type(env.__meteor_custom_demo_cleanup) == "function" then
pcall(env.__meteor_custom_demo_cleanup)
end

meteor.Init()

local speed = meteor.State(false)
local walkspeed = meteor.State(24)
local jump = meteor.State(false)
local jumppower = meteor.State(75)
local fullbright = meteor.State(false)

local hum
local oldspeed
local oldjump
local oldusejump
local oldbrightness
local oldclock
local oldfog
local speedactive = false
local jumpactive = false
local brightactive = false

local fps = 0
local elapsed = 0
local frames = 0

local connection = runservice.Heartbeat:Connect(function(dt)
frames += 1
elapsed += dt
if elapsed >= 1 then
fps = math.floor(frames / elapsed + 0.5)
frames = 0
elapsed = 0
end
local char = lp.Character
local current = char and char:FindFirstChildOfClass("Humanoid")

if current ~= hum then
if hum and hum.Parent then
if speedactive then hum.WalkSpeed = oldspeed end
if jumpactive then
hum.UseJumpPower = oldusejump
hum.JumpPower = oldjump
end
end
hum = current
speedactive = false
jumpactive = false
end

if hum then
if speed.value then
if not speedactive then oldspeed = hum.WalkSpeed end
speedactive = true
hum.WalkSpeed = walkspeed.value
elseif speedactive then
hum.WalkSpeed = oldspeed
speedactive = false
end

if jump.value then
if not jumpactive then
oldusejump = hum.UseJumpPower
oldjump = hum.JumpPower
end
jumpactive = true
hum.UseJumpPower = true
hum.JumpPower = jumppower.value
elseif jumpactive then
hum.UseJumpPower = oldusejump
hum.JumpPower = oldjump
jumpactive = false
end
end

if fullbright.value then
if not brightactive then
oldbrightness = lighting.Brightness
oldclock = lighting.ClockTime
oldfog = lighting.FogEnd
end
brightactive = true
lighting.Brightness = 2
lighting.ClockTime = 14
lighting.FogEnd = 100000
elseif brightactive then
lighting.Brightness = oldbrightness
lighting.ClockTime = oldclock
lighting.FogEnd = oldfog
brightactive = false
end
end)

pcall(function()
env.__meteor_custom_demo_cleanup = function()
connection:Disconnect()
if hum and hum.Parent then
if speedactive then hum.WalkSpeed = oldspeed end
if jumpactive then
hum.UseJumpPower = oldusejump
hum.JumpPower = oldjump
end
end
if brightactive then
lighting.Brightness = oldbrightness
lighting.ClockTime = oldclock
lighting.FogEnd = oldfog
end
end
end)

local theme = meteor.State("Meteor", "@Custom.GUI.Theme")
local scale = meteor.State(1, "@Custom.GUI.Scale")
local hidehud = meteor.State(false, "@Custom.GUI.HideHUD")
local showtooltips = meteor.State(true, "@Custom.Config.Tooltips")
local mobilebutton = meteor.State("Auto", "@Custom.Config.MobileButton")
local watermark = meteor.State(true, "@Custom.HUD.Watermark")
local showfps = meteor.State(true, "@Custom.HUD.FPS")
local showmodules = meteor.State(true, "@Custom.HUD.Modules")
local hudscale = meteor.State(1, "@Custom.HUD.Scale")
local profile = meteor.State("")
local friend = meteor.State("")
local profiles = {}

theme:onChange(function(value)
meteor.SetTheme(value)
end)
scale:onChange(function(value)
task.defer(function() meteor.UpdateGlobalConfig({ Scale = value }) end)
end)
hidehud:onChange(function(value)
meteor.UpdateGlobalConfig({ HideHud = value })
end)
showtooltips:onChange(function(value)
meteor.UpdateGlobalConfig({ ShowTooltips = value })
end)
mobilebutton:onChange(function(value)
meteor.UpdateGlobalConfig({ ShowMobileButton = if value == "Always" then true elseif value == "Never" then false else "Auto" })
end)
hudscale:onChange(function(value)
meteor.UpdateGlobalConfig({ HudScale = value })
end)

task.spawn(function()
profiles = meteor.GetProfiles()
end)

meteor:Connect(function()
meteor.Tab({ "Modules" })

meteor.Window({ "Movement" })
meteor.Module({ "Speed", "Changes your character's walk speed locally." }, { isEnabled = speed })
meteor.Group({ "General" })
meteor.Slider({ "Walk Speed", 1, 0, 100, 0 }, { number = walkspeed })
meteor.End()
meteor.End()

meteor.Module({ "High Jump", "Changes your character's jump power locally." }, { isEnabled = jump })
meteor.Group({ "General" })
meteor.Slider({ "Jump Power", 1, 0, 150, 0 }, { number = jumppower })
meteor.End()
meteor.End()
meteor.End()

meteor.Window({ "Visual" })
meteor.Module({ "Fullbright", "Brightens the local environment." }, { isEnabled = fullbright })
meteor.End()
meteor.End()

meteor.SearchWindow({ nil, "S" })
meteor.FavoritesWindow({ nil, "F" })
meteor.Text({ "Left click - Toggle module" })
meteor.Text({ "Right click or hold - Module settings" })
meteor.End()

meteor.Tab({ "Config" })
meteor.Window({ "Config", 470, nil, nil, true })
meteor.Group({ "General" })
meteor.Checkbox({ "Tooltips" }, { isChecked = showtooltips })
meteor.Dropdown({ "Mobile Button", { "Auto", "Always", "Never" } }, { value = mobilebutton })
meteor.End()
meteor.End()
meteor.End()

meteor.Tab({ "GUI" })
meteor.Window({ "GUI", 470, nil, nil, true })
meteor.Group({ "Appearance" })
meteor.Dropdown({ "Theme", meteor.ThemeOrder }, { value = theme })
meteor.Slider({ "Scale", 0, 0.5, 2, 2 }, { number = scale })
meteor.Checkbox({ "Hide HUD while open" }, { isChecked = hidehud })
meteor.End()
if meteor.Button({ "Reset Layout" }).clicked() then meteor.ResetLayout() end
meteor.End()
meteor.End()

meteor.Tab({ "HUD" })
meteor.Window({ "HUD", 470, nil, nil, true })
meteor.Group({ "Elements" })
meteor.Checkbox({ "Watermark" }, { isChecked = watermark })
meteor.Checkbox({ "FPS" }, { isChecked = showfps })
meteor.Checkbox({ "Active Modules" }, { isChecked = showmodules })
meteor.Slider({ "Text Scale", 0, 0.5, 3, 2 }, { number = hudscale })
meteor.End()
if meteor.Button({ "Edit HUD" }).clicked() then meteor.SetHudEditing(true) end
meteor.End()
meteor.End()

meteor.Tab({ "Friends" })
meteor.Window({ "Friends", 420, nil, nil, true })
meteor.Group({ "Friends" })
for _, v in meteor.GetFriends() do
meteor.PushId(v.name)
meteor.SameLine({ 4 })
meteor.Text({ v.name })
if meteor.Button({ "Remove" }).clicked() then meteor.RemoveFriend(v.name) end
meteor.End()
meteor.PopId()
end
if #meteor.GetFriends() == 0 then meteor.Text({ "No friends yet.", "Secondary" }) end
meteor.End()
meteor.PushNoSave()
meteor.SameLine({ 4 })
meteor.InputText({ nil, "Username or user id" }, { text = friend })
if meteor.Button({ "Add" }).clicked() then
local name = friend.value
task.spawn(function()
if meteor.AddFriend(name) then friend:set("") end
end)
end
meteor.End()
meteor.PopNoSave()
meteor.End()
meteor.End()

meteor.Tab({ "Profiles" })
meteor.Window({ "Profiles", 470, nil, nil, true })
for _, v in profiles do
meteor.PushId(v)
meteor.SameLine({ 4 })
meteor.Text({ v })
if meteor.Button({ "Save" }).clicked() then
task.spawn(function()
local ok, message = meteor.SaveProfile(v)
meteor.Notify("Profiles", if ok then "Saved " .. v else tostring(message), 3)
profiles = meteor.GetProfiles()
end)
end
if meteor.Button({ "Load" }).clicked() then
task.spawn(function()
local ok, message = meteor.LoadProfile(v)
meteor.Notify("Profiles", if ok then "Loaded " .. v else tostring(message), 3)
end)
end
if meteor.Button({ "Delete", "Confirm" }).clicked() then
task.spawn(function()
meteor.DeleteProfile(v)
profiles = meteor.GetProfiles()
end)
end
meteor.End()
meteor.PopId()
end
if #profiles == 0 then meteor.Text({ "No profiles yet.", "Secondary" }) end
meteor.PushNoSave()
meteor.SameLine({ 4 })
meteor.InputText({ nil, "Profile name" }, { text = profile })
if meteor.Button({ "Create" }).clicked() then
local name = profile.value
task.spawn(function()
local ok, message = meteor.SaveProfile(name)
if ok then profile:set("") end
meteor.Notify("Profiles", if ok then "Created " .. name else tostring(message), 3)
profiles = meteor.GetProfiles()
end)
end
meteor.End()
meteor.PopNoSave()
meteor.End()
meteor.End()

if watermark.value then
meteor.HudText({ "Watermark", "Meteor Custom Demo", Vector2.new(0, 0), Vector2.new(4, 4) })
end
if showfps.value then
meteor.HudText({ "FPS", "FPS: " .. fps, Vector2.new(0, 0), Vector2.new(4, 24) })
end
if showmodules.value then meteor.ActiveModules({ "Active Modules" }) end
end)

meteor.SetOpen(true)
