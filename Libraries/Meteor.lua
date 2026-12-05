--[[
    Copyright (c) 2026 IdkRandomUsernameok
    Licensed under the PolyForm Strict License 1.0.0.
    https://raw.githubusercontent.com/IdkRandomUsernameok/PublicLibraries/refs/heads/main/LICENSE.md
]]

--[[
    
    [ Documentation ]

Init Example:
local Meteor = loadstring(game:HttpGet("https://raw.githubusercontent.com/IdkRandomUsernameok/PublicLibraries/refs/heads/main/Libraries/Meteor.lua"))()
Meteor.Init()
Meteor.SetOpen(true)

Init creates the Modules, Config, GUI, HUD, Friends and Profiles tabs by default.
Only one tab is selected at a time. Default module settings are displayed inline and
expanded. Left-click a module to toggle it; right-click or hold to open its settings
screen. Many preset modules describe Minecraft features and are settings-only; they
do not implement those features in Roblox.

Choose or remove default tabs and change module display before calling Init:
Meteor.Init(nil, nil, {
DefaultTabs = true,
Tabs = { Modules = true, Config = true, GUI = false, HUD = true, Friends = false, Profiles = true },
InlineModuleSettings = true,
})
Set any tab to false to hide it. Omitted tabs remain visible. Set a tab to a string to rename it, e.g. Tabs = { GUI = "Appearance" }.
Set DefaultTabs = false
to remove ALL preset top buttons and build your own. Set InlineModuleSettings = false
for compact modules with settings available by right-click or hold. These options
are read when widgets are created; choose them before Init. Init's first parameter is
an optional GUI parent; its second is an optional cycle signal (false for manual cycles).
Call Init once per loaded instance. Re-executing and initializing shuts down the prior
instance. The bundled default demo is already connected: do not connect ShowDemoWindow
again unless DefaultTabs is false.

MAKE CUSTOM TOP BUTTONS, WINDOWS, MODULES AND SETTINGS
local Meteor = loadstring(game:HttpGet("https://raw.githubusercontent.com/IdkRandomUsernameok/PublicLibraries/refs/heads/main/Libraries/Meteor.lua"))()
Meteor.Init(nil, nil, { DefaultTabs = false, InlineModuleSettings = true })
local Enabled = Meteor.State(false)
local Speed = Meteor.State(16)
local Mode = Meteor.State("Normal")
local EnabledOption = Meteor.State(true)
local Message = Meteor.State("hello")
local Color = Meteor.State(Color3.fromRGB(255, 255, 255))
local Bind = Meteor.State(Enum.KeyCode.Unknown)
local Selected = Meteor.State({})

Meteor:Connect(function()
Meteor.Tab({ "Movement" })
Meteor.Window({ "Movement", 320 })
local Module = Meteor.Module({ "Speed", "Example module", "16" }, { IsEnabled = Enabled })
Meteor.Group({ "General" })
Meteor.Slider({ "Speed", 1, 0, 100, 0, "Walk speed" }, { number = Speed })
Meteor.Checkbox({ "Example", "Example toggle" }, { IsChecked = EnabledOption })
Meteor.Dropdown({ "Mode", { "Normal", "Fast" } }, { value = Mode })
Meteor.InputText({ "Message", "Type here" }, { text = Message })
Meteor.ColorPicker({ "Color", false }, { color = Color })
Meteor.Keybind({ "Key" }, { key = Bind })
Meteor.List({ "Choices", { "One", "Two" } }, { selected = Selected })
Meteor.End()
Meteor.End()
Meteor.End()
Meteor.End()

Meteor.Tab({ "My Settings" })
Meteor.Window({ "Options", 400, nil, nil, true })
Meteor.Group({ "General" })
Meteor.Text({ "Settings can go directly inside a window or group too." })
Meteor.Slider({ "Speed", 1, 0, 100, 0 }, { number = Speed })
if Meteor.Button({ "Print" }).clicked() then print(Speed.value) end
Meteor.End()
Meteor.End()
Meteor.End()
end)
Meteor.SetOpen(true)

The module itself does not perform gameplay actions. Read Enabled.value and Speed.value
from your own logic and clean up connections and changed properties on re-execution.
Call Meteor.End() once for each Tab, Window, Module, Group, or SameLine opened. State
keys are case-sensitive. Meteor.State accepts an optional profile path as its second
argument. State methods are :set(value), :get(), :reset(), and :OnChange(callback).
A widget's event functions are called with dot syntax, e.g. Button.clicked().

WIDGETS AND ARGUMENTS
Tab({Text}) opens a top button and page.
Window({Title, Width, Position, Icon, Centered, MaxHeight, NoPadding, Padding}) creates a window.
Module({Text, Description, Info}, {IsEnabled, keybind, ToggleOnRelease, ChatFeedback, IsFavorite}) creates a toggleable module.
Group({Text, DefaultCollapsed}, {IsOpened}) creates a collapsible section.
SameLine({Spacing, Alignment}) lays out child widgets horizontally; alignment may be Left, Center, Right, or SpaceBetween.
Text({Text, Color, Title}) displays text; Separator({Text}) displays a separator.
Button({Text, ConfirmText, Width, Tooltip}), Plus({Tooltip, Confirm}), and Minus({Tooltip, Confirm}) expose .clicked().
Checkbox({Text, Tooltip}, {IsChecked}) is a boolean setting.
Slider({Text, Increment, Min, Max, Decimals, Tooltip, SliderMin, SliderMax, NoSlider}, {number}) is a number setting.
InputText({Text, Placeholder, Tooltip}, {text}) edits text.
Dropdown({Text, Options, Tooltip}, {value}) selects one option.
Keybind({Text, Tooltip}, {key}) edits an Enum.KeyCode or Enum.UserInputType.
ColorPicker({Text, UseAlpha, Tooltip}, {color, transparency, rainbow}) edits color.
List({Text, Options, Tooltip}, {selected}) edits an array of selected items.
SearchWindow({Position, Icon}) and FavoritesWindow({Position, Icon}) add module search and favorites windows.
HudText({Name, Text, Anchor, Offset}, {position}) displays HUD text.
ActiveModules({Name, Sort, ColorMode, ShowInfo, ShowKeybind, FlatColor, Anchor, Offset, RainbowSpeed, RainbowSpread, Background}) displays enabled modules.
Image({Image, Size}) displays an image. Meteor.SetHudEditing(true) opens the HUD editor.
Use Meteor.PushId(uniqueValue) and Meteor.PopId() around repeated widgets in loops.
Meteor.Args and Meteor.Events expose available named arguments and event names.

DEFAULT PAGES
Modules: categories, module toggles and settings, search and favorites.
Config: behavior and client settings. GUI: theme, scale, colors and layout.
HUD: HUD elements and editor. Friends: whitelist. Profiles: create, save, load and delete.
Profiles use executor filesystem functions when available; otherwise storage is in memory.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local GuiService = game:GetService("GuiService")
local TextChatService = game:GetService("TextChatService")

local Lp = Players.LocalPlayer

local Meteor = {}

local Internal = (function(Meteor)

local Internal = {}

Internal.Version = "26.2-35"

Internal.Started = false
Internal.Shutdown = false
Internal.CycleTick = 0
Internal.DeltaTime = 0

Internal.GlobalRefreshRequested = false

Internal.WidgetClasses = {}
Internal.VDOM = {}
Internal.LastVDOM = {}
Internal.Stack = {}
Internal.RootInstance = nil
Internal.Layers = {}
Internal.RootWidget = {
ID = "R",
type = "Root",
Instance = nil,
LastCycleTick = 0,
_order = 0,
}

Internal.RootConfig = {}
Internal.Config = Internal.RootConfig
Internal.ConfigStack = {}

Internal.UsedIDs = {}
Internal.PushedIds = {}
Internal.NextWidgetId = nil

Internal.States = {}

Internal.ConnectedFunctions = {}
Internal.PostCycleCallbacks = {}
Internal.Connections = {}
Internal.LastError = nil

Internal.Open = false
Internal.Modules = {}
Internal.Tabs = {}
Internal.SelectedTab = nil
Internal.ScreenStack = {}
Internal.Popup = nil
Internal.Drag = nil
Internal.CaptureKey = nil
Internal.TooltipTarget = nil
Internal.DirtyTables = {}
Internal.DirtyWindows = {}
Internal.NoConfigDepth = 0
Internal.HudEditing = false

local StateClass = {}
StateClass.__index = StateClass

function StateClass:get()
return self.value
end

function StateClass:set(NewValue2, Force)

local Same = NewValue2 == self.value
if Same and Force ~= true then

return self.value
end
self.value = NewValue2
self.LastChangeTick = Internal.CycleTick
for v, Widget in self.ConnectedWidgets do
if Widget.LastCycleTick ~= -1 then
Internal.WidgetClasses[Widget.type].UpdateState(Widget)
end
end
for v, Callback in self.ConnectedFunctions do
Callback(NewValue2)
end
if self.ConfigPath ~= nil then
Internal.ConfigDirty = true
end
return self.value
end

function StateClass:OnChange(Callback)
local ConnectionIndex = #self.ConnectedFunctions + 1
self.ConnectedFunctions[ConnectionIndex] = Callback
return function()
self.ConnectedFunctions[ConnectionIndex] = nil
end
end

function StateClass:changed()
return self.LastChangeTick + 1 == Internal.CycleTick
end

function StateClass:reset()
local Default = self.default
if type(Default) == "table" then
Default = Internal.DeepCopy(Default)
end
return self:set(Default, true)
end

Internal.StateClass = StateClass

function Internal.NewState(InitialValue)
local Default = InitialValue
if type(Default) == "table" then
Default = Internal.DeepCopy(Default)
end
return setmetatable({
value = InitialValue,
default = Default,
ConnectedWidgets = {},
ConnectedFunctions = {},
LastChangeTick = 0,
}, StateClass)
end

function Internal.Cycle(Dt)
if Meteor.Disabled or Internal.Shutdown then
return
end
Internal.DeltaTime = Dt

if Internal.GlobalRefreshRequested then

Internal.GlobalRefreshRequested = false
for v, Widget in Internal.VDOM do
if Widget ~= Internal.RootWidget then
Internal.DiscardWidget(Widget)
end
end
Internal.VDOM = { R = Internal.RootWidget }
end

if Internal.TickAutosave then
Internal.TickAutosave(Dt or 0)
end

Internal.CycleTick += 1
Internal.RootWidget.LastCycleTick = Internal.CycleTick
Internal.RootWidget._order = 0
Internal.LastVDOM = Internal.VDOM
Internal.VDOM = { R = Internal.RootWidget }
table.clear(Internal.UsedIDs)
Internal.Stack = { Internal.RootWidget }
Internal.NoConfigDepth = 0
Internal.Config = Internal.RootConfig
table.clear(Internal.ConfigStack)

local Errored = false
for v, Callback in Internal.ConnectedFunctions do
local Success, Result = xpcall(Callback, debug.traceback)
if not Success then
Errored = true
if Result ~= Internal.LastError then
Internal.LastError = Result
do end
end
end
if #Internal.Stack ~= 1 then
if not Success then

elseif #Internal.Stack > 1 then
do end
end
Internal.Stack = { Internal.RootWidget }
end
if #Internal.PushedIds ~= 0 then
if Success then
do end
end
table.clear(Internal.PushedIds)
end
Internal.NoConfigDepth = 0
end
if not Errored then
Internal.LastError = nil
end

for Id, Widget in Internal.LastVDOM do
if Widget.LastCycleTick ~= Internal.CycleTick and Widget.LastCycleTick ~= -1 then
if Errored then

Internal.VDOM[Id] = Widget
else
Internal.DiscardWidget(Widget)
end
end
end

for v, Callback in Internal.PostCycleCallbacks do
local Success, Result = pcall(Callback)
if not Success then
do end
end
end
end

function Internal.WidgetConstructor(Type, WidgetClass)
WidgetClass.HasState = WidgetClass.HasState == true
WidgetClass.HasChildren = WidgetClass.HasChildren == true
WidgetClass.Args = WidgetClass.Args or {}
WidgetClass.Events = WidgetClass.Events or {}
WidgetClass.Update = WidgetClass.Update or Internal.NoOp
WidgetClass.Discard = WidgetClass.Discard or function(Widget)
Widget.Instance:Destroy()
end
if WidgetClass.HasState then
assert(WidgetClass.GenerateState, `widget {Type} has state but no GenerateState`)
assert(WidgetClass.UpdateState, `widget {Type} has state but no UpdateState`)
else
WidgetClass.UpdateState = WidgetClass.UpdateState or Internal.NoOp
end
if WidgetClass.HasChildren then
assert(WidgetClass.ChildAdded, `widget {Type} has children but no ChildAdded`)
end
Internal.WidgetClasses[Type] = WidgetClass
Meteor.Args[Type] = WidgetClass.Args

if Type ~= "Root" then
Meteor[Type] = function(Arguments, States)
return Internal.Insert(Type, Arguments, States)
end
end

local ArgNames = {}
for Name in WidgetClass.Args do
table.insert(ArgNames, Name)
end
WidgetClass._argNames = ArgNames

local EventNames = {}
for Name in WidgetClass.Events do
table.insert(EventNames, Name)
end
Meteor.Events[Type] = EventNames
end

function Internal.NoOp() end

function Internal.Insert(WidgetType, Args, States)
local Id = Internal.GetID(3)
local WidgetClass = Internal.WidgetClasses[WidgetType]
local ParentWidget = Internal.Stack[#Internal.Stack]

if Args ~= nil and type(Args) ~= "table" then
error(`[Meteor] arguments to Meteor.{WidgetType} must be a table, got {typeof(Args)}.`, 3)
end
Args = Args or {}
local Arguments = {}
for Name, Index in WidgetClass.Args do
local Value3 = Args[Index]
if Value3 == nil then
Value3 = Args[Name]
end
Arguments[Name] = Value3
end

local Widget = Internal.LastVDOM[Id]
if Widget == Internal.RootWidget then
Widget = nil
end
if Widget ~= nil and (Widget.type ~= WidgetType or Widget.ParentWidget ~= ParentWidget or Widget.LastCycleTick == -1) then
if Widget.LastCycleTick ~= -1 then
Internal.DiscardWidget(Widget)
end
Widget = nil
end

if Widget == nil then
Widget = Internal.GenNewWidget(WidgetType, Arguments, States, Id, ParentWidget)
else
if WidgetClass.HasState and States then
local StateChanged = false
for StateName, State in States do
if Widget.state[StateName] ~= State then
if Widget.state[StateName] then
Widget.state[StateName].ConnectedWidgets[Id] = nil
end
Widget.state[StateName] = State
State.ConnectedWidgets[Id] = Widget
StateChanged = true
end
end
if StateChanged then
WidgetClass.UpdateState(Widget)
end
end
if not Internal.DeepCompare(Widget.arguments, Arguments) then
Widget.arguments = Arguments
WidgetClass.Update(Widget)
end
end

Widget.LastCycleTick = Internal.CycleTick
Internal.VDOM[Id] = Widget

ParentWidget._order = (ParentWidget._order or 0) + 1
local Instance2 = Widget.Instance
if Instance2 and Instance2.LayoutOrder ~= ParentWidget._order then
Instance2.LayoutOrder = ParentWidget._order
end

if WidgetClass.HasState and Internal.NoConfigDepth == 0 then
Internal.RegisterWidgetConfig(Widget)
end
if WidgetClass.OnInsert then
WidgetClass.OnInsert(Widget)
end
if WidgetClass.HasChildren then
Widget._order = 0
table.insert(Internal.Stack, Widget)
end

return Widget
end

function Internal.GenNewWidget(WidgetType, Arguments, States, Id, ParentWidget)
local WidgetClass = Internal.WidgetClasses[WidgetType]

local Widget = {}
Widget.ID = Id
Widget.type = WidgetType
Widget.ParentWidget = ParentWidget
Widget.arguments = Arguments
Widget.LastCycleTick = Internal.CycleTick
Widget.Config = Internal.Config
Widget._connections = {}

for EventName, Event in WidgetClass.Events do
Event.Init(Widget)
Widget[EventName] = function()
return Event.Get(Widget)
end
end

if WidgetClass.HasState then
Widget.state = {}
if States then
for StateName, State in States do
Widget.state[StateName] = State
State.ConnectedWidgets[Id] = Widget
end
end
end

Widget.Instance = WidgetClass.Generate(Widget)
local ParentInstance
if WidgetClass.Layer then

ParentInstance = Internal.Layers[WidgetClass.Layer]
else
local ParentClass = Internal.WidgetClasses[ParentWidget.type]
ParentInstance = ParentClass.ChildAdded(ParentWidget, Widget)
end
if Widget.Instance.Parent == nil then
Widget.Instance.Parent = ParentInstance
end

if WidgetClass.HasState then
WidgetClass.GenerateState(Widget)
WidgetClass.Update(Widget)
WidgetClass.UpdateState(Widget)
else
WidgetClass.Update(Widget)
end

return Widget
end

function Internal.DiscardWidget(WidgetToDiscard)
if WidgetToDiscard.LastCycleTick == -1 then
return
end
WidgetToDiscard.LastCycleTick = -1
local WidgetClass = Internal.WidgetClasses[WidgetToDiscard.type]
WidgetClass.Discard(WidgetToDiscard)
if WidgetToDiscard.state then
for v, State in WidgetToDiscard.state do
State.ConnectedWidgets[WidgetToDiscard.ID] = nil
end
end
for v, Connection in WidgetToDiscard._connections do
Connection:Disconnect()
end
table.clear(WidgetToDiscard._connections)
end

function Internal.WidgetState(Widget, StateName, InitialValue)
local Id = Widget.ID .. StateName
local State = Internal.States[Id]
if State == nil then
State = Internal.NewState(InitialValue)
Internal.States[Id] = State
end
State.ConnectedWidgets[Widget.ID] = Widget
return State
end

function Internal.DefaultStates(Widget, Defaults)
for StateName, InitialValue in Defaults do
if Widget.state[StateName] == nil then
Widget.state[StateName] = Internal.WidgetState(Widget, StateName, InitialValue)
end
end
end

function Internal.GetID(LevelsToIgnore)
if Internal.NextWidgetId then
local Id = Internal.NextWidgetId
Internal.NextWidgetId = nil
return Id
end

local I = 1 + (LevelsToIgnore or 1)
local Id = ""
local LevelInfo = debug.info(I, "l")
while LevelInfo ~= -1 and LevelInfo ~= nil do
Id ..= "+" .. LevelInfo
I += 1
LevelInfo = debug.info(I, "l")
end

local Pushed = if #Internal.PushedIds == 0 then "" else ":" .. table.concat(Internal.PushedIds, "\\")
local Key = Id .. Pushed
local Discriminator = (Internal.UsedIDs[Key] or 0) + 1
Internal.UsedIDs[Key] = Discriminator
return Id .. ":" .. Discriminator .. Pushed
end

function Internal.DeepCompare(T1, T2)
if T1 == T2 then
return true
end
if type(T1) ~= "table" or type(T2) ~= "table" then
return false
end
for Key, Value1 in T1 do
local Value2 = T2[Key]
if type(Value1) == "table" then
if not Internal.DeepCompare(Value1, Value2) then
return false
end
elseif Value1 ~= Value2 then
return false
end
end
for Key in T2 do
if T1[Key] == nil then
return false
end
end
return true
end

function Internal.DeepCopy(T)
local TType = typeof(T)
if TType ~= "table" then
return T
end
local Copy = {}
for Key, Value3 in T do
if typeof(Value3) == "table" then
Copy[Key] = Internal.DeepCopy(Value3)
else
Copy[Key] = Value3
end
end
return Copy
end

Internal.Themed = {}

function Internal.SweepThemed()
for Instance2 in Internal.Themed do
if Instance2.Parent == nil then
Internal.Themed[Instance2] = nil
end
end
end

function Internal.Theme(Instance2, Properties)
local Entry = Internal.Themed[Instance2]
if Entry == nil then
Entry = {}
Internal.Themed[Instance2] = Entry
end
for Property, Key in Properties do
Entry[Property] = Key
local Value3 = Internal.Config[Key]
if Value3 ~= nil then
Instance2[Property] = Value3
end
end
return Instance2
end

function Internal.ApplyTheme()
Internal.SweepThemed()
for Instance2, Entry in Internal.Themed do
for Property, Key in Entry do
local Value3 = Internal.RootConfig[Key]
if Value3 ~= nil then
Instance2[Property] = Value3
end
end
end
Internal.ApplyScale()
end

function Internal.ApplyScale()
local Layers = Internal.Layers
if Layers.Gui == nil then
return
end
local Scale = math.max(Internal.RootConfig.Scale or 1, 0.1)
Layers.GuiScale.Scale = Scale
Layers.Gui.Size = UDim2.fromScale(1 / Scale, 1 / Scale)
local HudScale = math.max(Internal.RootConfig.HudScale or 1, 0.1)
Layers.HudScale.Scale = HudScale
Layers.Hud.Size = UDim2.fromScale(1 / HudScale, 1 / HudScale)
end

function Internal.IsLiveConfigKey(Key)
return string.find(Key, "Color$") ~= nil
or string.find(Key, "Transparency$") ~= nil
or Key == "Scale"
or Key == "HudScale"
or Key == "TextFont"
or Key == "TitleFont"
or Key == "ToggleKey"
or Key == "ShowTooltips"
or Key == "ModulesHelpText"
or Key == "HideHud"
or Key == "ShowMobileButton"
end

local Widgets = {}
Internal.WidgetUtility = Widgets

function Widgets.New(ClassName, Properties, Children)
local Instance2 = Instance.new(ClassName)
local Parent = nil
if Properties then
for Property, Value3 in Properties do
if Property == "Parent" then
Parent = Value3
else
Instance2[Property] = Value3
end
end
end
if Children then
for v, Child in Children do
Child.Parent = Instance2
end
end
if Parent then
Instance2.Parent = Parent
end
return Instance2
end

function Widgets.Frame(Properties)
local Frame = Widgets.New("Frame", Properties)
if Properties == nil or Properties.BorderSizePixel == nil then
Frame.BorderSizePixel = 0
end
if Properties == nil or Properties.BackgroundTransparency == nil then
Frame.BackgroundTransparency = 1
end
return Frame
end

function Widgets.Button(Properties)
local Button2 = Widgets.New("TextButton", Properties)
Button2.AutoButtonColor = false
Button2.BorderSizePixel = 0
if Properties == nil or Properties.Text == nil then
Button2.Text = ""
end
if Properties == nil or Properties.BackgroundTransparency == nil then
Button2.BackgroundTransparency = 1
end
return Button2
end

function Widgets.Label(Properties, Title2)
local Label2 = Widgets.New("TextLabel", Properties)
Label2.BackgroundTransparency = 1
Label2.BorderSizePixel = 0
Label2.RichText = Properties and Properties.RichText or false
Internal.Theme(Label2, {
Font = if Title2 then "TitleFont" else "TextFont",
TextSize = if Title2 then "TitleTextSize" else "TextSize",
})
if Properties == nil or Properties.TextColor3 == nil then
Internal.Theme(Label2, { TextColor3 = if Title2 then "TitleTextColor" else "TextColor" })
end
return Label2
end

function Widgets.UIListLayout(Parent, FillDirection, Padding)
return Widgets.New("UIListLayout", {
FillDirection = FillDirection or Enum.FillDirection.Vertical,
SortOrder = Enum.SortOrder.LayoutOrder,
Padding = UDim.new(0, Padding or 0),
Parent = Parent,
})
end

function Widgets.UIPadding(Parent, Left2, Right2, Top, Bottom2)
return Widgets.New("UIPadding", {
PaddingLeft = UDim.new(0, Left2 or 0),
PaddingRight = UDim.new(0, Right2 or Left2 or 0),
PaddingTop = UDim.new(0, Top or Left2 or 0),
PaddingBottom = UDim.new(0, Bottom2 or Top or Left2 or 0),
Parent = Parent,
})
end

function Widgets.TextWidth(Text2, Title2)
local Config = Internal.Config
local Size = if Title2 then Config.TitleTextSize else Config.TextSize
local Font = if Title2 then Config.TitleFont else Config.TextFont
local Ok, Bounds = pcall(TextService.GetTextSize, TextService, Text2, Size, Font, Vector2.new(10000, 10000))
if Ok then
return Bounds.X
end
return #Text2 * Size * 0.6
end

function Widgets.Tween(Instance2, Time, Properties, Style)
local Tween = TweenService:Create(Instance2, TweenInfo.new(Time, Style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), Properties)
Tween:Play()
return Tween
end

function Widgets.Connect(Widget, Signal, Callback)
local Connection = Signal:Connect(Callback)
table.insert(Widget._connections, Connection)
return Connection
end

function Widgets.IsClick(Input)
return Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch
end

function Widgets.Pointer(Input)
if Input == nil or Input.UserInputType ~= Enum.UserInputType.Touch then
return UserInputService:GetMouseLocation()
end
local Inset = GuiService:GetGuiInset()
return Vector2.new(Input.Position.X, Input.Position.Y) + Inset
end

function Widgets.Scale()
return math.max(Internal.RootConfig.Scale or 1, 0.1)
end

function Widgets.ToLocal(Absolute)
local Gui2 = Internal.Layers.Gui
return (Absolute - Gui2.AbsolutePosition) / Widgets.Scale()
end

function Widgets.Box(Parent, Transparent)
local Background2 = Widgets.Frame({
Name = "Background",
Position = UDim2.fromOffset(2, 2),
Size = UDim2.new(1, -4, 1, -4),
BackgroundTransparency = 0,
ZIndex = 0,
Parent = Parent,
})
Internal.Theme(Background2, { BackgroundColor3 = "BackgroundColor", BackgroundTransparency = "BackgroundTransparency" })
local Stroke = Widgets.New("UIStroke", {
Name = "Outline",
Thickness = 2,
ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
LineJoinMode = Enum.LineJoinMode.Miter,
Parent = Background2,
})
Internal.Theme(Stroke, { Color = "OutlineColor" })
if Transparent then
Background2.BackgroundTransparency = 1
end
return Background2, Stroke
end

function Widgets.SetBoxState(Background2, Stroke, Pressed, Hovered)
local Config = Internal.RootConfig
if Pressed then
Background2.BackgroundColor3 = Config.BackgroundPressedColor
Stroke.Color = Config.OutlinePressedColor
elseif Hovered then
Background2.BackgroundColor3 = Config.BackgroundHoveredColor
Stroke.Color = Config.OutlineHoveredColor
else
Background2.BackgroundColor3 = Config.BackgroundColor
Stroke.Color = Config.OutlineColor
end
end

function Widgets.Pressable(Widget, GuiObject, OnChanged)
local Hovered, Pressed = false, false
local function Changed()
OnChanged(Pressed, Hovered)
end
local Connect = if Widget then function(Signal, Fn)
return Widgets.Connect(Widget, Signal, Fn)
end else function(Signal, Fn)
return Signal:Connect(Fn)
end
Connect(GuiObject.MouseEnter, function()
Hovered = true
Changed()
end)
Connect(GuiObject.MouseLeave, function()
Hovered = false
Pressed = false
Changed()
end)
Connect(GuiObject.InputBegan, function(Input)
if Widgets.IsClick(Input) then
Pressed = true
Changed()
end
end)
Connect(GuiObject.InputEnded, function(Input)
if Widgets.IsClick(Input) then
Pressed = false
if Input.UserInputType == Enum.UserInputType.Touch then
Hovered = false
end
Changed()
end
end)
end

function Widgets.BeginDrag(Input, OnMove, OnEnd)
Internal.Drag = {
start = Widgets.Pointer(Input),
OnMove = OnMove,
OnEnd = OnEnd,
touch = Input.UserInputType == Enum.UserInputType.Touch,
}
end

function Widgets.Tooltip(Widget, GuiObject, GetText)
local Connect = if Widget then function(Signal, Fn)
return Widgets.Connect(Widget, Signal, Fn)
end else function(Signal, Fn)
return Signal:Connect(Fn)
end
Connect(GuiObject.MouseEnter, function()
Internal.TooltipTarget = { object = GuiObject, GetText = GetText, time = os.clock() }
end)
Connect(GuiObject.MouseLeave, function()
if Internal.TooltipTarget and Internal.TooltipTarget.object == GuiObject then
Internal.TooltipTarget = nil
end
end)
end

function Widgets.NameToTitle(Name)
if string.find(Name, "-") == nil and string.find(Name, "%u") ~= nil then
return Name
end
local Parts = {}
for Part in string.gmatch(Name, "[^%-]+") do
table.insert(Parts, string.upper(string.sub(Part, 1, 1)) .. string.sub(Part, 2))
end
return table.concat(Parts, " ")
end

function Widgets.KeyName(Key)
if Key == nil or Key == Enum.KeyCode.Unknown then
return "None"
end
if Key == Enum.UserInputType.MouseButton2 then
return "Mouse Right"
elseif Key == Enum.UserInputType.MouseButton3 then
return "Mouse Middle"
end
local Name = Key.Name
Name = string.gsub(Name, "(%l)(%u)", "%1 %2")
Name = string.gsub(Name, "(%a)(%d)", "%1 %2")
return Name
end

function Widgets.InputToKey(Input)
local InputType = Input.UserInputType
if InputType == Enum.UserInputType.Keyboard or string.find(InputType.Name, "Gamepad") then
if Input.KeyCode ~= Enum.KeyCode.Unknown then
return Input.KeyCode
end
elseif InputType == Enum.UserInputType.MouseButton2 or InputType == Enum.UserInputType.MouseButton3 then
return InputType
end
return nil
end

function Widgets.ColorToHex(Color)
return string.format("#%02X%02X%02X", math.round(Color.R * 255), math.round(Color.G * 255), math.round(Color.B * 255))
end

function Widgets.FormatNumber(Value3, Decimals)
if Decimals == nil or Decimals <= 0 then
return tostring(math.round(Value3))
end
local Text2 = string.format(`%.{Decimals}f`, Value3)
return Text2
end

function Widgets.FindAncestor(Widget, Types)
local Parent = Widget.ParentWidget
while Parent ~= nil do
if Types[Parent.type] then
return Parent
end
Parent = Parent.ParentWidget
end
return nil
end

return Internal
end)(Meteor)

local Widgets = Internal.WidgetUtility

Meteor.Internal = Internal
Meteor.Version = Internal.Version
Meteor.Disabled = false
Meteor.Args = {}
Meteor.Events = {}
Meteor.WidgetConstructor = Internal.WidgetConstructor

local function Rgb(R, G, B)
return Color3.fromRGB(R, G, B)
end

local function Alpha(A)
return 1 - A / 255
end

Meteor.TemplateConfig = {
ColorMeteor = {

AccentColor = Rgb(145, 61, 226),
CheckboxColor = Rgb(145, 61, 226),
PlusColor = Rgb(50, 255, 50),
MinusColor = Rgb(255, 50, 50),
FavoriteColor = Rgb(250, 215, 0),

TextColor = Rgb(255, 255, 255),
TextSecondaryColor = Rgb(150, 150, 150),
TextHighlightColor = Rgb(45, 125, 245),
TextHighlightTransparency = Alpha(100),
TitleTextColor = Rgb(255, 255, 255),
LoggedInColor = Rgb(45, 225, 45),
PlaceholderColor = Rgb(255, 255, 255),
PlaceholderTransparency = Alpha(20) * 0.75,

BackgroundColor = Rgb(20, 20, 20),
BackgroundHoveredColor = Rgb(30, 30, 30),
BackgroundPressedColor = Rgb(40, 40, 40),
BackgroundTransparency = Alpha(200),
ModuleBackgroundColor = Rgb(50, 50, 50),

OutlineColor = Rgb(0, 0, 0),
OutlineHoveredColor = Rgb(10, 10, 10),
OutlinePressedColor = Rgb(20, 20, 20),

SeparatorTextColor = Rgb(255, 255, 255),
SeparatorCenterColor = Rgb(255, 255, 255),
SeparatorEdgesColor = Rgb(225, 225, 225),
SeparatorEdgesTransparency = Alpha(150),

ScrollbarColor = Rgb(30, 30, 30),
ScrollbarHoveredColor = Rgb(40, 40, 40),
ScrollbarPressedColor = Rgb(50, 50, 50),
ScrollbarTransparency = Alpha(200),

SliderHandleColor = Rgb(130, 0, 255),
SliderHandleHoveredColor = Rgb(140, 30, 255),
SliderHandlePressedColor = Rgb(150, 60, 255),
SliderLeftColor = Rgb(100, 35, 170),
SliderRightColor = Rgb(50, 50, 50),

OverlayColor = Rgb(0, 0, 0),
OverlayTransparency = 0.55,

HudTextColor = Rgb(255, 255, 255),
HudSecondaryColor = Rgb(175, 175, 175),
HudPositiveColor = Rgb(25, 225, 25),
HudNegativeColor = Rgb(225, 25, 25),
FriendColor = Rgb(0, 255, 180),
},

ColorMidnight = {
AccentColor = Rgb(45, 95, 220),
CheckboxColor = Rgb(45, 95, 220),
TextColor = Rgb(225, 232, 248),
TextSecondaryColor = Rgb(140, 155, 185),
TitleTextColor = Rgb(255, 255, 255),
PlaceholderColor = Rgb(255, 255, 255),
PlaceholderTransparency = Alpha(20) * 0.75,
BackgroundColor = Rgb(8, 12, 26),
BackgroundHoveredColor = Rgb(16, 24, 48),
BackgroundPressedColor = Rgb(24, 36, 70),
BackgroundTransparency = Alpha(228),
ModuleBackgroundColor = Rgb(48, 74, 150),
OutlineColor = Rgb(20, 34, 64),
OutlineHoveredColor = Rgb(30, 50, 92),
OutlinePressedColor = Rgb(40, 66, 120),
SeparatorTextColor = Rgb(210, 222, 245),
SeparatorCenterColor = Rgb(90, 120, 186),
SeparatorEdgesColor = Rgb(60, 84, 140),
SeparatorEdgesTransparency = Alpha(150),
ScrollbarColor = Rgb(18, 28, 56),
ScrollbarHoveredColor = Rgb(28, 42, 80),
ScrollbarPressedColor = Rgb(38, 56, 104),
ScrollbarTransparency = Alpha(200),
SliderHandleColor = Rgb(60, 120, 245),
SliderHandleHoveredColor = Rgb(85, 145, 255),
SliderHandlePressedColor = Rgb(110, 170, 255),
SliderLeftColor = Rgb(36, 78, 176),
SliderRightColor = Rgb(24, 36, 70),
OverlayColor = Rgb(0, 4, 16),
OverlayTransparency = 0.6,
},
ColorCrimson = {
AccentColor = Rgb(200, 30, 48),
CheckboxColor = Rgb(200, 30, 48),
TextColor = Rgb(248, 228, 230),
TextSecondaryColor = Rgb(178, 132, 138),
TitleTextColor = Rgb(255, 255, 255),
PlaceholderColor = Rgb(255, 255, 255),
PlaceholderTransparency = Alpha(20) * 0.75,
BackgroundColor = Rgb(24, 8, 10),
BackgroundHoveredColor = Rgb(38, 14, 18),
BackgroundPressedColor = Rgb(56, 20, 26),
BackgroundTransparency = Alpha(232),
ModuleBackgroundColor = Rgb(140, 26, 38),
OutlineColor = Rgb(46, 12, 16),
OutlineHoveredColor = Rgb(70, 20, 26),
OutlinePressedColor = Rgb(94, 28, 36),
SeparatorTextColor = Rgb(245, 220, 222),
SeparatorCenterColor = Rgb(200, 60, 74),
SeparatorEdgesColor = Rgb(140, 38, 50),
SeparatorEdgesTransparency = Alpha(150),
ScrollbarColor = Rgb(40, 12, 16),
ScrollbarHoveredColor = Rgb(58, 18, 24),
ScrollbarPressedColor = Rgb(78, 26, 34),
ScrollbarTransparency = Alpha(200),
SliderHandleColor = Rgb(225, 45, 62),
SliderHandleHoveredColor = Rgb(240, 70, 86),
SliderHandlePressedColor = Rgb(252, 100, 115),
SliderLeftColor = Rgb(150, 26, 38),
SliderRightColor = Rgb(56, 20, 26),
OverlayColor = Rgb(12, 0, 2),
OverlayTransparency = 0.6,
},
ColorEmerald = {
AccentColor = Rgb(26, 170, 96),
CheckboxColor = Rgb(26, 170, 96),
TextColor = Rgb(228, 248, 236),
TextSecondaryColor = Rgb(130, 176, 150),
TitleTextColor = Rgb(255, 255, 255),
PlaceholderColor = Rgb(255, 255, 255),
PlaceholderTransparency = Alpha(20) * 0.75,
BackgroundColor = Rgb(8, 22, 16),
BackgroundHoveredColor = Rgb(14, 36, 26),
BackgroundPressedColor = Rgb(20, 52, 38),
BackgroundTransparency = Alpha(228),
ModuleBackgroundColor = Rgb(24, 112, 72),
OutlineColor = Rgb(14, 44, 32),
OutlineHoveredColor = Rgb(20, 62, 46),
OutlinePressedColor = Rgb(28, 82, 60),
SeparatorTextColor = Rgb(214, 244, 228),
SeparatorCenterColor = Rgb(60, 190, 130),
SeparatorEdgesColor = Rgb(40, 130, 92),
SeparatorEdgesTransparency = Alpha(150),
ScrollbarColor = Rgb(14, 38, 28),
ScrollbarHoveredColor = Rgb(20, 52, 38),
ScrollbarPressedColor = Rgb(28, 68, 50),
ScrollbarTransparency = Alpha(200),
SliderHandleColor = Rgb(30, 200, 120),
SliderHandleHoveredColor = Rgb(50, 220, 140),
SliderHandlePressedColor = Rgb(76, 238, 162),
SliderLeftColor = Rgb(22, 132, 86),
SliderRightColor = Rgb(20, 52, 38),
OverlayColor = Rgb(0, 12, 6),
OverlayTransparency = 0.6,
},
DarkFull = {
AccentColor = Rgb(88, 88, 96),
CheckboxColor = Rgb(140, 140, 150),
PlusColor = Rgb(50, 255, 50),
MinusColor = Rgb(255, 50, 50),
FavoriteColor = Rgb(250, 215, 0),
TextColor = Rgb(222, 222, 226),
TextSecondaryColor = Rgb(120, 120, 126),
TitleTextColor = Rgb(240, 240, 244),
PlaceholderColor = Rgb(255, 255, 255),
PlaceholderTransparency = Alpha(20) * 0.75,
BackgroundColor = Rgb(6, 6, 7),
BackgroundHoveredColor = Rgb(16, 16, 18),
BackgroundPressedColor = Rgb(26, 26, 30),
BackgroundTransparency = Alpha(248),
ModuleBackgroundColor = Rgb(56, 56, 62),
OutlineColor = Rgb(26, 26, 30),
OutlineHoveredColor = Rgb(38, 38, 44),
OutlinePressedColor = Rgb(52, 52, 60),
SeparatorTextColor = Rgb(200, 200, 206),
SeparatorCenterColor = Rgb(80, 80, 88),
SeparatorEdgesColor = Rgb(50, 50, 56),
SeparatorEdgesTransparency = Alpha(150),
ScrollbarColor = Rgb(20, 20, 24),
ScrollbarHoveredColor = Rgb(30, 30, 34),
ScrollbarPressedColor = Rgb(42, 42, 48),
ScrollbarTransparency = Alpha(200),
SliderHandleColor = Rgb(110, 110, 120),
SliderHandleHoveredColor = Rgb(134, 134, 146),
SliderHandlePressedColor = Rgb(160, 160, 172),
SliderLeftColor = Rgb(72, 72, 80),
SliderRightColor = Rgb(26, 26, 30),
OverlayColor = Rgb(0, 0, 0),
OverlayTransparency = 0.78,
},
ColorOcean = {
AccentColor = Rgb(0, 138, 152),
CheckboxColor = Rgb(0, 138, 152),
TextColor = Rgb(222, 244, 248),
TextSecondaryColor = Rgb(120, 170, 180),
TitleTextColor = Rgb(255, 255, 255),
PlaceholderColor = Rgb(255, 255, 255),
PlaceholderTransparency = Alpha(20) * 0.75,
BackgroundColor = Rgb(6, 22, 28),
BackgroundHoveredColor = Rgb(12, 34, 42),
BackgroundPressedColor = Rgb(18, 48, 58),
BackgroundTransparency = Alpha(230),
ModuleBackgroundColor = Rgb(0, 88, 100),
OutlineColor = Rgb(10, 40, 50),
OutlineHoveredColor = Rgb(16, 56, 68),
OutlinePressedColor = Rgb(22, 74, 88),
SeparatorTextColor = Rgb(206, 240, 246),
SeparatorCenterColor = Rgb(40, 168, 184),
SeparatorEdgesColor = Rgb(24, 116, 130),
SeparatorEdgesTransparency = Alpha(150),
ScrollbarColor = Rgb(10, 32, 40),
ScrollbarHoveredColor = Rgb(16, 46, 56),
ScrollbarPressedColor = Rgb(22, 60, 72),
ScrollbarTransparency = Alpha(200),
SliderHandleColor = Rgb(0, 186, 204),
SliderHandleHoveredColor = Rgb(26, 208, 226),
SliderHandlePressedColor = Rgb(56, 228, 244),
SliderLeftColor = Rgb(0, 116, 130),
SliderRightColor = Rgb(14, 42, 52),
OverlayColor = Rgb(0, 10, 14),
OverlayTransparency = 0.6,
},
ColorAmber = {
AccentColor = Rgb(214, 138, 12),
CheckboxColor = Rgb(214, 138, 12),
TextColor = Rgb(250, 240, 220),
TextSecondaryColor = Rgb(178, 152, 104),
TitleTextColor = Rgb(255, 252, 240),
PlaceholderColor = Rgb(255, 255, 255),
PlaceholderTransparency = Alpha(20) * 0.75,
BackgroundColor = Rgb(24, 18, 6),
BackgroundHoveredColor = Rgb(38, 28, 10),
BackgroundPressedColor = Rgb(54, 40, 14),
BackgroundTransparency = Alpha(234),
ModuleBackgroundColor = Rgb(150, 96, 8),
OutlineColor = Rgb(48, 36, 10),
OutlineHoveredColor = Rgb(70, 52, 14),
OutlinePressedColor = Rgb(94, 70, 20),
SeparatorTextColor = Rgb(248, 236, 210),
SeparatorCenterColor = Rgb(224, 158, 40),
SeparatorEdgesColor = Rgb(150, 104, 26),
SeparatorEdgesTransparency = Alpha(150),
ScrollbarColor = Rgb(38, 28, 8),
ScrollbarHoveredColor = Rgb(54, 40, 12),
ScrollbarPressedColor = Rgb(72, 54, 18),
ScrollbarTransparency = Alpha(200),
SliderHandleColor = Rgb(240, 168, 24),
SliderHandleHoveredColor = Rgb(252, 190, 54),
SliderHandlePressedColor = Rgb(255, 210, 90),
SliderLeftColor = Rgb(166, 112, 12),
SliderRightColor = Rgb(52, 38, 12),
OverlayColor = Rgb(12, 8, 0),
OverlayTransparency = 0.6,
},
ColorRose = {
AccentColor = Rgb(206, 58, 138),
CheckboxColor = Rgb(206, 58, 138),
TextColor = Rgb(250, 228, 240),
TextSecondaryColor = Rgb(184, 130, 160),
TitleTextColor = Rgb(255, 255, 255),
PlaceholderColor = Rgb(255, 255, 255),
PlaceholderTransparency = Alpha(20) * 0.75,
BackgroundColor = Rgb(24, 8, 18),
BackgroundHoveredColor = Rgb(38, 14, 28),
BackgroundPressedColor = Rgb(56, 20, 42),
BackgroundTransparency = Alpha(232),
ModuleBackgroundColor = Rgb(140, 36, 92),
OutlineColor = Rgb(48, 12, 34),
OutlineHoveredColor = Rgb(70, 20, 50),
OutlinePressedColor = Rgb(94, 28, 66),
SeparatorTextColor = Rgb(248, 222, 238),
SeparatorCenterColor = Rgb(224, 88, 164),
SeparatorEdgesColor = Rgb(150, 56, 110),
SeparatorEdgesTransparency = Alpha(150),
ScrollbarColor = Rgb(38, 12, 28),
ScrollbarHoveredColor = Rgb(56, 18, 40),
ScrollbarPressedColor = Rgb(76, 26, 56),
ScrollbarTransparency = Alpha(200),
SliderHandleColor = Rgb(232, 80, 158),
SliderHandleHoveredColor = Rgb(246, 106, 178),
SliderHandlePressedColor = Rgb(255, 138, 200),
SliderLeftColor = Rgb(158, 40, 108),
SliderRightColor = Rgb(56, 20, 42),
OverlayColor = Rgb(12, 0, 8),
OverlayTransparency = 0.6,
},
ColorGlass = {
AccentColor = Rgb(96, 158, 226),
CheckboxColor = Rgb(96, 158, 226),
TextColor = Rgb(238, 246, 255),
TextSecondaryColor = Rgb(150, 178, 210),
TitleTextColor = Rgb(255, 255, 255),
PlaceholderColor = Rgb(255, 255, 255),
PlaceholderTransparency = Alpha(20) * 0.6,
BackgroundColor = Rgb(18, 30, 48),
BackgroundHoveredColor = Rgb(28, 46, 72),
BackgroundPressedColor = Rgb(38, 62, 96),
BackgroundTransparency = Alpha(150),
ModuleBackgroundColor = Rgb(62, 104, 158),
OutlineColor = Rgb(84, 128, 178),
OutlineHoveredColor = Rgb(106, 152, 202),
OutlinePressedColor = Rgb(128, 176, 228),
SeparatorTextColor = Rgb(222, 238, 255),
SeparatorCenterColor = Rgb(150, 190, 235),
SeparatorEdgesColor = Rgb(104, 150, 200),
SeparatorEdgesTransparency = Alpha(190),
ScrollbarColor = Rgb(38, 58, 86),
ScrollbarHoveredColor = Rgb(52, 78, 112),
ScrollbarPressedColor = Rgb(66, 98, 140),
ScrollbarTransparency = Alpha(180),
SliderHandleColor = Rgb(140, 192, 242),
SliderHandleHoveredColor = Rgb(164, 208, 250),
SliderHandlePressedColor = Rgb(188, 222, 255),
SliderLeftColor = Rgb(72, 124, 186),
SliderRightColor = Rgb(36, 54, 82),
OverlayColor = Rgb(4, 10, 20),
OverlayTransparency = 0.4,
},
ColorLavender = {
AccentColor = Rgb(146, 112, 224),
CheckboxColor = Rgb(146, 112, 224),
TextColor = Rgb(240, 236, 250),
TextSecondaryColor = Rgb(162, 150, 188),
TitleTextColor = Rgb(255, 255, 255),
PlaceholderColor = Rgb(255, 255, 255),
PlaceholderTransparency = Alpha(20) * 0.75,
BackgroundColor = Rgb(20, 16, 30),
BackgroundHoveredColor = Rgb(30, 24, 44),
BackgroundPressedColor = Rgb(42, 34, 62),
BackgroundTransparency = Alpha(234),
ModuleBackgroundColor = Rgb(92, 68, 150),
OutlineColor = Rgb(44, 34, 66),
OutlineHoveredColor = Rgb(64, 50, 94),
OutlinePressedColor = Rgb(86, 68, 124),
SeparatorTextColor = Rgb(238, 232, 250),
SeparatorCenterColor = Rgb(168, 136, 236),
SeparatorEdgesColor = Rgb(112, 88, 170),
SeparatorEdgesTransparency = Alpha(150),
ScrollbarColor = Rgb(32, 26, 46),
ScrollbarHoveredColor = Rgb(46, 38, 66),
ScrollbarPressedColor = Rgb(62, 50, 88),
ScrollbarTransparency = Alpha(200),
SliderHandleColor = Rgb(166, 132, 240),
SliderHandleHoveredColor = Rgb(188, 158, 250),
SliderHandlePressedColor = Rgb(208, 184, 255),
SliderLeftColor = Rgb(108, 82, 168),
SliderRightColor = Rgb(40, 32, 58),
OverlayColor = Rgb(8, 4, 16),
OverlayTransparency = 0.6,
},
ColorSlate = {
AccentColor = Rgb(112, 128, 150),
CheckboxColor = Rgb(112, 128, 150),
TextColor = Rgb(226, 232, 240),
TextSecondaryColor = Rgb(138, 150, 166),
TitleTextColor = Rgb(255, 255, 255),
PlaceholderColor = Rgb(255, 255, 255),
PlaceholderTransparency = Alpha(20) * 0.75,
BackgroundColor = Rgb(16, 20, 26),
BackgroundHoveredColor = Rgb(26, 32, 42),
BackgroundPressedColor = Rgb(36, 46, 60),
BackgroundTransparency = Alpha(240),
ModuleBackgroundColor = Rgb(76, 92, 112),
OutlineColor = Rgb(32, 40, 52),
OutlineHoveredColor = Rgb(46, 58, 74),
OutlinePressedColor = Rgb(62, 78, 98),
SeparatorTextColor = Rgb(216, 224, 234),
SeparatorCenterColor = Rgb(120, 138, 160),
SeparatorEdgesColor = Rgb(78, 92, 110),
SeparatorEdgesTransparency = Alpha(150),
ScrollbarColor = Rgb(24, 30, 40),
ScrollbarHoveredColor = Rgb(34, 44, 58),
ScrollbarPressedColor = Rgb(46, 60, 78),
ScrollbarTransparency = Alpha(200),
SliderHandleColor = Rgb(130, 148, 172),
SliderHandleHoveredColor = Rgb(152, 170, 194),
SliderHandlePressedColor = Rgb(176, 194, 216),
SliderLeftColor = Rgb(82, 98, 118),
SliderRightColor = Rgb(30, 38, 48),
OverlayColor = Rgb(0, 2, 6),
OverlayTransparency = 0.66,
},
ColorNeon = {
AccentColor = Rgb(0, 220, 190),
CheckboxColor = Rgb(0, 220, 190),
TextColor = Rgb(226, 255, 250),
TextSecondaryColor = Rgb(120, 190, 180),
TitleTextColor = Rgb(255, 255, 255),
PlaceholderColor = Rgb(255, 255, 255),
PlaceholderTransparency = Alpha(20) * 0.7,
BackgroundColor = Rgb(4, 16, 20),
BackgroundHoveredColor = Rgb(8, 28, 34),
BackgroundPressedColor = Rgb(12, 42, 50),
BackgroundTransparency = Alpha(224),
ModuleBackgroundColor = Rgb(0, 150, 140),
OutlineColor = Rgb(0, 210, 190),
OutlineHoveredColor = Rgb(40, 235, 210),
OutlinePressedColor = Rgb(80, 250, 226),
SeparatorTextColor = Rgb(190, 255, 246),
SeparatorCenterColor = Rgb(0, 230, 200),
SeparatorEdgesColor = Rgb(0, 140, 130),
SeparatorEdgesTransparency = Alpha(120),
ScrollbarColor = Rgb(6, 32, 38),
ScrollbarHoveredColor = Rgb(10, 48, 56),
ScrollbarPressedColor = Rgb(16, 64, 74),
ScrollbarTransparency = Alpha(190),
SliderHandleColor = Rgb(0, 240, 210),
SliderHandleHoveredColor = Rgb(40, 252, 226),
SliderHandlePressedColor = Rgb(90, 255, 238),
SliderLeftColor = Rgb(0, 160, 148),
SliderRightColor = Rgb(10, 34, 40),
OverlayColor = Rgb(0, 6, 8),
OverlayTransparency = 0.6,
},
ColorMonochrome = {
AccentColor = Rgb(245, 245, 245),
CheckboxColor = Rgb(245, 245, 245),
PlusColor = Rgb(160, 160, 160),
MinusColor = Rgb(160, 160, 160),
FavoriteColor = Rgb(255, 255, 255),
TextColor = Rgb(20, 20, 20),
TextSecondaryColor = Rgb(90, 90, 90),
TitleTextColor = Rgb(20, 20, 20),
LoggedInColor = Rgb(60, 60, 60),
PlaceholderColor = Rgb(60, 60, 60),
PlaceholderTransparency = Alpha(30),
BackgroundColor = Rgb(235, 235, 235),
BackgroundHoveredColor = Rgb(218, 218, 218),
BackgroundPressedColor = Rgb(200, 200, 200),
BackgroundTransparency = Alpha(245),
ModuleBackgroundColor = Rgb(120, 120, 120),
OutlineColor = Rgb(160, 160, 160),
OutlineHoveredColor = Rgb(130, 130, 130),
OutlinePressedColor = Rgb(100, 100, 100),
SeparatorTextColor = Rgb(20, 20, 20),
SeparatorCenterColor = Rgb(120, 120, 120),
SeparatorEdgesColor = Rgb(170, 170, 170),
SeparatorEdgesTransparency = Alpha(60),
ScrollbarColor = Rgb(215, 215, 215),
ScrollbarHoveredColor = Rgb(195, 195, 195),
ScrollbarPressedColor = Rgb(175, 175, 175),
ScrollbarTransparency = Alpha(245),
SliderHandleColor = Rgb(60, 60, 60),
SliderHandleHoveredColor = Rgb(40, 40, 40),
SliderHandlePressedColor = Rgb(20, 20, 20),
SliderLeftColor = Rgb(90, 90, 90),
SliderRightColor = Rgb(200, 200, 200),
OverlayColor = Rgb(255, 255, 255),
OverlayTransparency = 0.5,
},
ColorVoid = {
AccentColor = Rgb(126, 40, 240),
CheckboxColor = Rgb(126, 40, 240),
TextColor = Rgb(232, 224, 250),
TextSecondaryColor = Rgb(148, 132, 176),
TitleTextColor = Rgb(255, 255, 255),
PlaceholderColor = Rgb(255, 255, 255),
PlaceholderTransparency = Alpha(20) * 0.75,
BackgroundColor = Rgb(8, 4, 16),
BackgroundHoveredColor = Rgb(16, 8, 30),
BackgroundPressedColor = Rgb(26, 12, 48),
BackgroundTransparency = Alpha(240),
ModuleBackgroundColor = Rgb(84, 28, 158),
OutlineColor = Rgb(48, 16, 88),
OutlineHoveredColor = Rgb(70, 24, 128),
OutlinePressedColor = Rgb(94, 32, 168),
SeparatorTextColor = Rgb(226, 214, 250),
SeparatorCenterColor = Rgb(140, 60, 250),
SeparatorEdgesColor = Rgb(84, 36, 160),
SeparatorEdgesTransparency = Alpha(140),
ScrollbarColor = Rgb(18, 8, 32),
ScrollbarHoveredColor = Rgb(28, 14, 50),
ScrollbarPressedColor = Rgb(40, 20, 70),
ScrollbarTransparency = Alpha(200),
SliderHandleColor = Rgb(146, 60, 255),
SliderHandleHoveredColor = Rgb(168, 96, 255),
SliderHandlePressedColor = Rgb(192, 132, 255),
SliderLeftColor = Rgb(96, 34, 190),
SliderRightColor = Rgb(22, 10, 40),
OverlayColor = Rgb(2, 0, 8),
OverlayTransparency = 0.72,
},
SizeDefault = {
Scale = 1,
HudScale = 1,
TextSize = 15,
TitleTextSize = 17,
Pad = 4,
WindowPadding = 8,
Spacing = 3,
ModuleScreenWidth = 460,
WindowScreenWidth = 460,
CategoryMinWidth = 110,
},

UtilityDefault = {
TextFont = Enum.Font.RobotoMono,
TitleFont = Enum.Font.RobotoMono,
ModuleAlignment = "Center",
CategoryIcons = false,
ModulesHelpText = true,
HideHud = false,
ShowTooltips = true,
ToggleKey = Enum.KeyCode.Semicolon,
ShowMobileButton = "Auto",
DisplayOrder = 100,
ChatFeedback = true,
ModuleSearchCount = 8,
RainbowSpeed = 0.5,
},
}

Meteor.ThemeList = {
Meteor = Meteor.TemplateConfig.ColorMeteor,
Midnight = Meteor.TemplateConfig.ColorMidnight,
Crimson = Meteor.TemplateConfig.ColorCrimson,
Emerald = Meteor.TemplateConfig.ColorEmerald,
Dark = Meteor.TemplateConfig.DarkFull,
Ocean = Meteor.TemplateConfig.ColorOcean,
Amber = Meteor.TemplateConfig.ColorAmber,
Rose = Meteor.TemplateConfig.ColorRose,
Glass = Meteor.TemplateConfig.ColorGlass,
Lavender = Meteor.TemplateConfig.ColorLavender,
Slate = Meteor.TemplateConfig.ColorSlate,
Neon = Meteor.TemplateConfig.ColorNeon,
Mono = Meteor.TemplateConfig.ColorMonochrome,
Void = Meteor.TemplateConfig.ColorVoid,
}
Meteor.ThemeOrder = { "Meteor", "Midnight", "Crimson", "Emerald", "Ocean", "Amber", "Rose", "Lavender", "Slate", "Void", "Dark", "Glass", "Neon", "Mono" }

for v, Template in { Meteor.TemplateConfig.ColorMeteor, Meteor.TemplateConfig.SizeDefault, Meteor.TemplateConfig.UtilityDefault } do
for Key, Value3 in Template do
Internal.RootConfig[Key] = Value3
end
end

function Meteor.UpdateGlobalConfig(DeltaStyle)
local NeedsRefresh = false
for Key, Value3 in DeltaStyle do

local Current = Internal.RootConfig[Key]
local Same = Current == Value3
if not Same and typeof(Current) == "EnumItem" and typeof(Value3) == "EnumItem" then
Same = tostring(Current.EnumType) == tostring(Value3.EnumType) and Current.Name == Value3.Name
end
if not Same then
Internal.RootConfig[Key] = Value3
if not Internal.IsLiveConfigKey(Key) then
NeedsRefresh = true
end
end
end
if Internal.Started then
Internal.ApplyTheme()
Internal.UpdateVisibility()
if NeedsRefresh then
Meteor.ForceRefresh()
end
end
end

function Meteor.PushConfig(DeltaStyle)
local NewConfig = setmetatable(table.clone(DeltaStyle), { __index = Internal.Config })
table.insert(Internal.ConfigStack, Internal.Config)
Internal.Config = NewConfig
end

function Meteor.PopConfig()
Internal.Config = table.remove(Internal.ConfigStack) or Internal.RootConfig
end

function Meteor.SetTheme(Theme2)
local Palette = if type(Theme2) == "string" then Meteor.ThemeList[Theme2] else Theme2
if Palette == nil then
do end
return
end

local Merged = table.clone(Meteor.TemplateConfig.ColorMeteor)
for Key, Value3 in Palette do
Merged[Key] = Value3
end
Meteor.UpdateGlobalConfig(Merged)
if Internal.SyncThemeStates then
Internal.SyncThemeStates()
end
if type(Theme2) == "string" and Internal.ThemeNameState then
Internal.ThemeNameState:set(Theme2)
end
end

function Meteor.ForceRefresh()
Internal.GlobalRefreshRequested = true
end

function Internal.GuiParent()
if type(gethui) == "function" then
local Ok, Container = pcall(gethui)
if Ok and typeof(Container) == "Instance" then
return Container
end
end
local Ok, CoreGui = pcall(function()
return game:GetService("CoreGui")
end)
if Ok and CoreGui then
local Protected = true
pcall(function()
local Probe = Instance.new("Folder")
Probe.Parent = CoreGui
Probe:Destroy()
end)
if Protected then
return CoreGui
end
end
return Lp:WaitForChild("PlayerGui")
end

function Internal.GenerateRootInstance(ParentInstance)
local Config = Internal.RootConfig
local Layers = Internal.Layers

local ScreenGui = Widgets.New("ScreenGui", {
Name = "Meteor",
ResetOnSpawn = false,
IgnoreGuiInset = true,
ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
DisplayOrder = Config.DisplayOrder,
})
Layers.ScreenGui = ScreenGui

local Hud = Widgets.Frame({ Name = "Hud", Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = ScreenGui })
Layers.Hud = Hud
Layers.HudScale = Widgets.New("UIScale", { Parent = Hud })

local Gui = Widgets.Frame({ Name = "Gui", Size = UDim2.fromScale(1, 1), ZIndex = 2, Visible = false, Parent = ScreenGui })
Layers.Gui = Gui
Layers.GuiScale = Widgets.New("UIScale", { Parent = Gui })

local Overlay = Widgets.Button({
Name = "Overlay",
Size = UDim2.fromScale(1, 1),
BackgroundTransparency = 0,
Modal = true,
ZIndex = 1,
Parent = Gui,
})
Internal.Theme(Overlay, { BackgroundColor3 = "OverlayColor", BackgroundTransparency = "OverlayTransparency" })
Layers.Overlay = Overlay

Layers.Pages = Widgets.Frame({ Name = "Pages", Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = Gui })
Layers.Free = Widgets.Frame({ Name = "Free", Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = Gui })

local FreeLoose = Widgets.Frame({
Name = "Loose",
AnchorPoint = Vector2.new(0, 1),
Position = UDim2.new(0, 4, 1, -4),
Size = UDim2.fromOffset(0, 0),
AutomaticSize = Enum.AutomaticSize.XY,
Parent = Layers.Free,
})
Widgets.UIListLayout(FreeLoose, Enum.FillDirection.Vertical, 2)
Layers.FreeLoose = FreeLoose

local TopBar = Widgets.Frame({
Name = "TopBar",
AnchorPoint = Vector2.new(0.5, 0),
Position = UDim2.fromScale(0.5, 0),
Size = UDim2.fromOffset(0, 0),
AutomaticSize = Enum.AutomaticSize.XY,
ZIndex = 4,
Parent = Gui,
})
Widgets.UIListLayout(TopBar, Enum.FillDirection.Horizontal, 0)
Layers.TopBar = TopBar

local Screens = Widgets.Frame({ Name = "Screens", Size = UDim2.fromScale(1, 1), ZIndex = 10, Visible = false, Parent = Gui })
Layers.Screens = Screens
local ScreenBlocker = Widgets.Button({ Name = "Blocker", Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = Screens })
ScreenBlocker.MouseButton1Click:Connect(function()
Internal.PopScreen()
end)
ScreenBlocker.MouseButton2Click:Connect(function()
Internal.PopScreen()
end)

local Popups = Widgets.Frame({ Name = "Popups", Size = UDim2.fromScale(1, 1), ZIndex = 20, Parent = Gui })
Layers.Popups = Popups
local PopupBlocker = Widgets.Button({ Name = "Blocker", Size = UDim2.fromScale(1, 1), ZIndex = 1, Visible = false, Parent = Popups })
PopupBlocker.MouseButton1Click:Connect(function()
Internal.ClosePopup()
end)
PopupBlocker.MouseButton2Click:Connect(function()
Internal.ClosePopup()
end)
Layers.PopupBlocker = PopupBlocker

local HudEditorBar = Widgets.Frame({
Name = "HudEditor",
AnchorPoint = Vector2.new(0.5, 0),
Position = UDim2.new(0.5, 0, 0, 4),
Size = UDim2.fromOffset(0, 0),
AutomaticSize = Enum.AutomaticSize.XY,
ZIndex = 25,
Visible = false,
Parent = Gui,
})
Widgets.UIListLayout(HudEditorBar, Enum.FillDirection.Horizontal, 4)
Layers.HudEditorBar = HudEditorBar

local TooltipLayer = Widgets.Frame({ Name = "Tooltip", Size = UDim2.fromScale(1, 1), ZIndex = 30, Parent = Gui })
local Tooltip = Widgets.Label({
Name = "Tooltip",
Size = UDim2.fromOffset(0, 0),
AutomaticSize = Enum.AutomaticSize.XY,
BackgroundTransparency = 0,
Visible = false,
TextXAlignment = Enum.TextXAlignment.Left,
TextWrapped = false,
ZIndex = 1,
Parent = TooltipLayer,
})
Tooltip.BackgroundTransparency = 0
Internal.Theme(Tooltip, { BackgroundColor3 = "BackgroundColor" })
Widgets.UIPadding(Tooltip, 4, 4, 4, 4)
Widgets.New("UISizeConstraint", { MaxSize = Vector2.new(360, math.huge), Parent = Tooltip })
Layers.Tooltip = Tooltip

local Notifications = Widgets.Frame({
Name = "Notifications",
AnchorPoint = Vector2.new(1, 1),
Position = UDim2.new(1, -8, 1, -8),
Size = UDim2.fromOffset(280, 0),
AutomaticSize = Enum.AutomaticSize.Y,
ZIndex = 40,
Parent = ScreenGui,
})
local NotificationLayout = Widgets.UIListLayout(Notifications, Enum.FillDirection.Vertical, 4)
NotificationLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
Layers.Notifications = Notifications

local MobileButton = Widgets.Button({
Name = "MobileButton",
Position = UDim2.fromOffset(8, 64),
Size = UDim2.fromOffset(40, 40),
BackgroundTransparency = 0,
Text = "M",
ZIndex = 45,
Parent = ScreenGui,
})
Internal.Theme(MobileButton, { BackgroundColor3 = "AccentColor", TextColor3 = "TitleTextColor", Font = "TitleFont" })
MobileButton.TextSize = 22
Widgets.New("UICorner", { CornerRadius = UDim.new(0, 6), Parent = MobileButton })
local MobileStroke = Widgets.New("UIStroke", { Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = MobileButton })
Internal.Theme(MobileStroke, { Color = "OutlineColor" })
local MobileDragged = false
MobileButton.InputBegan:Connect(function(Input)
if Widgets.IsClick(Input) then
MobileDragged = false
local StartPosition = MobileButton.Position
Widgets.BeginDrag(Input, function(Delta2)
if Delta2.Magnitude > 6 then
MobileDragged = true
end
if MobileDragged then
MobileButton.Position = UDim2.fromOffset(StartPosition.X.Offset + Delta2.X, StartPosition.Y.Offset + Delta2.Y)
end
end)
end
end)
MobileButton.Activated:Connect(function()
if not MobileDragged then
Meteor.Toggle()
end
end)
Layers.MobileButton = MobileButton

ScreenGui.Parent = ParentInstance
Internal.RootInstance = ScreenGui
Internal.ApplyScale()
return ScreenGui
end

Internal.WidgetConstructor("Root", {
HasState = false,
HasChildren = true,
Args = {},
Events = {},
Generate = function()
return Internal.Layers.Free
end,
Update = function() end,
Discard = function() end,
ChildAdded = function(ThisWidget, ChildWidget)
local ChildType = ChildWidget.type
if ChildType == "Tab" then
return Internal.Layers.Pages
elseif ChildType == "Window" or ChildType == "SearchWindow" or ChildType == "FavoritesWindow" then
return Internal.Layers.Free
end
return Internal.Layers.FreeLoose
end,
})

function Internal.UpdateVisibility()
local Layers = Internal.Layers
if Layers.Gui == nil then
return
end
local Config = Internal.RootConfig
local ScreenOpen = #Internal.ScreenStack > 0
local Editing = Internal.HudEditing

Layers.Gui.Visible = Internal.Open
Layers.Screens.Visible = ScreenOpen and not Editing
Layers.Pages.Visible = not ScreenOpen and not Editing
Layers.Free.Visible = not ScreenOpen and not Editing
Layers.TopBar.Visible = not ScreenOpen and not Editing
Layers.HudEditorBar.Visible = Editing
Layers.Overlay.BackgroundTransparency = if Editing then 1 else Config.OverlayTransparency

local HudVisible = Internal.HudActive ~= false
if Internal.Open and Config.HideHud and not Editing then
HudVisible = false
end
Layers.Hud.Visible = HudVisible
Layers.Hud.ZIndex = if Editing then 26 else 1

local ShowMobile = Config.ShowMobileButton
if ShowMobile == "Auto" then
ShowMobile = UserInputService.TouchEnabled
end
Layers.MobileButton.Visible = ShowMobile == true
end

function Internal.WindowFrame(Title2, Width, Options2)
Options2 = Options2 or {}
local Config = Internal.Config
local HeaderHeight = Config.TitleTextSize + Config.Pad * 2

local Window = Widgets.Frame({
Name = "Window",
Size = UDim2.fromOffset(Width, 0),
AutomaticSize = Enum.AutomaticSize.Y,
})
Widgets.UIListLayout(Window, Enum.FillDirection.Vertical, 0)

local Header = Widgets.Button({
Name = "Header",
Size = UDim2.new(1, 0, 0, HeaderHeight),
BackgroundTransparency = 0,
LayoutOrder = 1,
Parent = Window,
})
Internal.Theme(Header, { BackgroundColor3 = "AccentColor" })

local Icon = Widgets.Label({
Name = "Icon",
Size = UDim2.new(0, HeaderHeight, 1, 0),
Text = Options2.Icon or "",
Visible = Options2.Icon ~= nil and Options2.Icon ~= "",
Parent = Header,
}, true)

local Title = Widgets.Label({
Name = "Title",
Size = UDim2.new(1, -HeaderHeight * 2, 1, 0),
Position = UDim2.fromOffset(HeaderHeight, 0),
Text = Title2,
TextTruncate = Enum.TextTruncate.AtEnd,
Parent = Header,
}, true)

local Triangle = Widgets.Label({
Name = "Triangle",
AnchorPoint = Vector2.new(1, 0),
Position = UDim2.fromScale(1, 0),
Size = UDim2.new(0, HeaderHeight, 1, 0),
Text = ">",
Visible = Options2.Triangle ~= false,
Parent = Header,
})
Triangle.Font = Enum.Font.GothamBold
Triangle.TextSize = Config.TextSize - 3
Internal.Themed[Triangle].Font = nil
Internal.Themed[Triangle].TextSize = nil

local Padding = Options2.Padding or Config.WindowPadding
local Body = Widgets.New("ScrollingFrame", {
Name = "Body",
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.None,
AutomaticCanvasSize = Enum.AutomaticSize.None,
CanvasSize = UDim2.new(0, 0, 0, 0),
ScrollingEnabled = true,
ScrollingDirection = Enum.ScrollingDirection.Y,
ScrollBarThickness = 4,
ElasticBehavior = Enum.ElasticBehavior.Never,
BorderSizePixel = 0,
BackgroundTransparency = 0,
LayoutOrder = 2,
Parent = Window,
})
Internal.Theme(Body, {
BackgroundColor3 = "BackgroundColor",
BackgroundTransparency = "BackgroundTransparency",
ScrollBarImageColor3 = "ScrollbarPressedColor",
})
local SizeConstraint = Widgets.New("UISizeConstraint", {
MaxSize = Vector2.new(math.huge, Options2.MaxHeight or 600),
Parent = Body,
})
Widgets.UIPadding(Body, Padding, Padding, Padding, Padding)
local BodyLayout = Widgets.UIListLayout(Body, Enum.FillDirection.Vertical, Options2.Spacing or Config.Spacing)
local function UpdateBodySize()
local ContentSize = BodyLayout.AbsoluteContentSize
if typeof(ContentSize) ~= "Vector2" then return end
local ContentHeight = math.max(0, ContentSize.Y / math.max(Widgets.Scale(), 0.1) + Padding * 2)
local MaxHeight = math.min(SizeConstraint.MaxSize.Y, Internal.MaxWindowHeight(80))
Body.CanvasSize = UDim2.fromOffset(0, ContentHeight)
Body.Size = UDim2.new(1, 0, 0, math.min(ContentHeight, MaxHeight))
end
BodyLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(UpdateBodySize)
SizeConstraint:GetPropertyChangedSignal("MaxSize"):Connect(UpdateBodySize)
UpdateBodySize()

return {
Window = Window,
Header = Header,
Icon = Icon,
Title = Title,
Triangle = Triangle,
Body = Body,
SizeConstraint = SizeConstraint,
HeaderHeight = HeaderHeight,
}
end

function Internal.MaxWindowHeight(Offset)
local Camera = workspace.CurrentCamera
local Viewport = if Camera then Camera.ViewportSize else Vector2.new(1280, 720)
return math.max(120, Viewport.Y / math.max(Internal.RootConfig.Scale, 0.1) - (Offset or 80))
end

function Internal.MakeScreenDraggable(Frame, Handle2)
Handle2 = Handle2 or Frame:FindFirstChild("Header")
if Handle2 == nil then
return
end
Handle2.InputBegan:Connect(function(Input)
if not Widgets.IsClick(Input) then
return
end

local Pointer = Widgets.Pointer(Input)
local Absolute = Handle2.AbsolutePosition
if Pointer.X >= Absolute.X + Handle2.AbsoluteSize.X - Handle2.AbsoluteSize.Y * 2.2 then
return
end
Frame.ZIndex = Internal.NextZ()
if Internal.Layers.Gui == nil then
return
end
local Start = Widgets.ToLocal(Frame.AbsolutePosition)
local Dragged = false
Widgets.BeginDrag(Input, function(Delta2)
if Delta2.Magnitude > 3 then
Dragged = true
end
if Dragged then
local Scale = Widgets.Scale()
local Gui2 = Internal.Layers.Gui
local GuiSize = Gui2.AbsoluteSize / Scale
if GuiSize.X <= 0 then
local Camera = workspace.CurrentCamera
GuiSize = (if Camera then Camera.ViewportSize else Vector2.new(1280, 720)) / Scale
end
local Position = Start + Delta2 / Scale
Frame.AnchorPoint = Vector2.new(0, 0)
Frame.Position = UDim2.fromOffset(
math.clamp(Position.X, 0, math.max(0, GuiSize.X - Frame.AbsoluteSize.X / Scale)),
math.clamp(Position.Y, 0, math.max(0, GuiSize.Y - Frame.AbsoluteSize.Y / Scale))
)
end
end)
end)
end

function Internal.PushScreen(Frame, OnClose)
local Stack = Internal.ScreenStack
local Top = Stack[#Stack]
if Top then
Top.frame.Visible = false
end
Internal.ClosePopup()
Frame.AnchorPoint = Vector2.new(0.5, 0.5)
Frame.Position = UDim2.fromScale(0.5, 0.5)
Frame.ZIndex = 2
Frame.Visible = true
Frame.Parent = Internal.Layers.Screens
Internal.MakeScreenDraggable(Frame)
table.insert(Stack, { frame = Frame, OnClose = OnClose })
Internal.TooltipTarget = nil
Internal.UpdateVisibility()
end

function Internal.PopScreen()
local Entry = table.remove(Internal.ScreenStack)
if Entry == nil then
return
end
Internal.ClosePopup()
Entry.frame.Parent = nil
if Entry.OnClose then
Entry.OnClose()
end
local Top = Internal.ScreenStack[#Internal.ScreenStack]
if Top then
Top.frame.Visible = true
end
Internal.TooltipTarget = nil
Internal.UpdateVisibility()
end

function Internal.CloseScreens()
while #Internal.ScreenStack > 0 do
Internal.PopScreen()
end
end

function Internal.OpenPopup(Frame, OnClose)
Internal.ClosePopup()
Internal.Popup = { frame = Frame, OnClose = OnClose }
Frame.ZIndex = 2
Frame.Parent = Internal.Layers.Popups
Internal.Layers.PopupBlocker.Visible = true
end

function Internal.ClosePopup()
local Popup = Internal.Popup
if Popup == nil then
return
end
Internal.Popup = nil
Internal.Layers.PopupBlocker.Visible = false
if Popup.OnClose then
Popup.OnClose()
end
if Popup.frame.Parent == Internal.Layers.Popups then
Popup.frame.Parent = nil
end
end

table.insert(Internal.PostCycleCallbacks, function()
if Internal.CycleTick % 600 == 0 then
Internal.SweepThemed()
end
end)

table.insert(Internal.PostCycleCallbacks, function()
local Layers = Internal.Layers
local Tooltip2 = Layers.Tooltip
if Tooltip2 == nil then
return
end
local Target = Internal.TooltipTarget
local Show = false
if Target and Internal.Open and Internal.RootConfig.ShowTooltips and Internal.Drag == nil then
if Target.object.Parent == nil or not Target.object.Visible then
Internal.TooltipTarget = nil
elseif os.clock() - Target.time > 0.5 then
local Text2 = Target.GetText()
if Text2 ~= nil and Text2 ~= "" then
Show = true
if Tooltip2.Text ~= Text2 then
Tooltip2.Text = Text2
end
local Position = Widgets.ToLocal(UserInputService:GetMouseLocation()) + Vector2.new(12, 12)
local GuiSize = Layers.Gui.AbsoluteSize / Widgets.Scale()
local Size = Tooltip2.AbsoluteSize / Widgets.Scale()
Position = Vector2.new(math.min(Position.X, GuiSize.X - Size.X - 4), math.min(Position.Y, GuiSize.Y - Size.Y - 4))
Tooltip2.Position = UDim2.fromOffset(Position.X, Position.Y)
end
end
end
if Tooltip2.Visible ~= Show then
Tooltip2.Visible = Show
end
end)

function Meteor.Notify(Title2, Text2, Duration)
local Layers = Internal.Layers
if Layers.Notifications == nil then
return
end
local Config = Internal.RootConfig
local Toast = Widgets.Frame({
Name = "Toast",
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
BackgroundTransparency = 0,
Parent = Layers.Notifications,
})
Internal.Theme(Toast, { BackgroundColor3 = "BackgroundColor" })
local Strip2 = Widgets.Frame({ Size = UDim2.new(0, 2, 1, 0), BackgroundTransparency = 0, Parent = Toast })
Internal.Theme(Strip2, { BackgroundColor3 = "AccentColor" })
Widgets.UIPadding(Toast, 8, 6, 5, 5)
Widgets.UIListLayout(Toast, Enum.FillDirection.Vertical, 1)
Widgets.Label({ Size = UDim2.new(1, 0, 0, Config.TitleTextSize + 2), Text = Title2, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, Parent = Toast }, true)
if Text2 and Text2 ~= "" then
local Body2 = Widgets.Label({
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
Text = Text2,
TextWrapped = true,
TextXAlignment = Enum.TextXAlignment.Left,
LayoutOrder = 2,
Parent = Toast,
})
Internal.Theme(Body2, { TextColor3 = "TextSecondaryColor" })
end
task.delay(Duration or 4, function()
Toast:Destroy()
end)
end

function Meteor.ChatInfo(Message)
local Accent = Widgets.ColorToHex(Internal.RootConfig.AccentColor)
local Prefix = `<font color="#AAAAAA">[</font><font color="{Accent}">Meteor</font><font color="#AAAAAA">]</font> `
local Success = pcall(function()
if TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService then
error("legacy chat")
end
local Channels = TextChatService:FindFirstChild("TextChannels")
local General = Channels and Channels:FindFirstChild("RBXGeneral")
if General == nil then
error("no channel")
end
General:DisplaySystemMessage(Prefix .. `<font color="#AAAAAA">{Message}</font>`)
end)
if not Success then
local Plain = string.gsub(Message, "<[^>]+>", "")
Meteor.Notify("Meteor", Plain, 3)
end
end

function Meteor.SetOpen(Open)
Open = Open == true
if Internal.Open == Open then
return
end
Internal.Open = Open
if not Open then
Internal.ClosePopup()
Internal.CloseScreens()
Internal.HudEditing = false
Internal.CaptureKey = nil
Internal.TooltipTarget = nil
Internal.Drag = nil
local Focused = UserInputService:GetFocusedTextBox()
if Focused and Focused:IsDescendantOf(Internal.RootInstance) then
Focused:ReleaseFocus()
end
end
Internal.UpdateVisibility()
end

function Meteor.GetScreenGui()
return Internal.RootInstance
end

function Meteor.Toggle()
Meteor.SetOpen(not Internal.Open)
end

function Meteor.IsOpen()
return Internal.Open
end

function Internal.OnInputBegan(Input, GameProcessed2)

if Internal.CaptureKey then
local Key = Widgets.InputToKey(Input)
if Key then
local Callback = Internal.CaptureKey
Internal.CaptureKey = nil
Callback(Key)
end
return
end

local Key = Widgets.InputToKey(Input)
if Key == nil then
return
end

if UserInputService:GetFocusedTextBox() ~= nil then
return
end

if Key == Internal.RootConfig.ToggleKey then
Meteor.Toggle()
return
end

if Internal.Open then
if Key == Enum.KeyCode.Backspace and #Internal.ScreenStack > 0 then
Internal.PopScreen()
end

return
end
if GameProcessed2 and Input.UserInputType == Enum.UserInputType.Keyboard then
return
end

for v, Module in Internal.Modules do
local State = Module.state
if State.keybind.value == Key then
Internal.ToggleModule(Module, true)
end
end

end

function Internal.OnInputEnded(Input, GameProcessed)
if Internal.Drag and Widgets.IsClick(Input) then
local Drag = Internal.Drag
Internal.Drag = nil
if Drag.OnEnd then
Drag.OnEnd()
end
end

local Key = Widgets.InputToKey(Input)
if Key == nil or Internal.Open or UserInputService:GetFocusedTextBox() ~= nil then
return
end
for v, Module in Internal.Modules do
local State = Module.state
if State.ToggleOnRelease.value and State.keybind.value == Key then
Internal.ToggleModule(Module, true)
end
end
end

function Internal.OnInputChanged(Input)
local Drag = Internal.Drag
if Drag == nil then
return
end
local InputType = Input.UserInputType
if InputType == Enum.UserInputType.MouseMovement and not Drag.touch or InputType == Enum.UserInputType.Touch and Drag.touch then
local Position = Widgets.Pointer(Input)
Drag.OnMove(Position - Drag.start, Position)
end
end

function Meteor.Init(ParentInstance, EventConnection)
assert(RunService:IsClient(), "[Meteor] can only be initialised from a LocalScript.")
if Internal.Started then
error("[Meteor] Meteor.Init can only be called once.", 2)
end
Internal.Started = true
Internal.Shutdown = false

if ParentInstance == nil then
ParentInstance = Internal.GuiParent()
end
Internal.GenerateRootInstance(ParentInstance)
Internal.RootWidget.Instance = Internal.Layers.Free
Internal.SelectedTab = Internal.NewState(nil)

table.insert(Internal.Connections, UserInputService.InputBegan:Connect(Internal.OnInputBegan))
table.insert(Internal.Connections, UserInputService.InputEnded:Connect(Internal.OnInputEnded))
table.insert(Internal.Connections, UserInputService.InputChanged:Connect(Internal.OnInputChanged))

for v, Initialise in Internal.Systems do
Initialise()
end

Internal.UpdateVisibility()

if EventConnection == false then

elseif typeof(EventConnection) == "function" then
task.spawn(function()
while not Internal.Shutdown do
Internal.Cycle(EventConnection())
end
end)
else
local Signal = EventConnection or RunService.Heartbeat
table.insert(Internal.Connections, Signal:Connect(function(Dt)
Internal.Cycle(Dt or 0)
end))
end

return Meteor
end

Internal.Systems = {}

function Meteor.Shutdown()
if Internal.SaveNow then
pcall(Internal.SaveNow)
end
Internal.Shutdown = true
Internal.Started = false
for v, Connection in Internal.Connections do
Connection:Disconnect()
end
table.clear(Internal.Connections)
for v, Widget in Internal.VDOM do
if Widget ~= Internal.RootWidget then
Internal.DiscardWidget(Widget)
end
end
if Internal.RootInstance then
Internal.RootInstance:Destroy()
end
Internal.RootInstance = nil
end

function Meteor:Connect(Callback)
if Internal.Started == false then
do end
end
local ConnectionIndex = #Internal.ConnectedFunctions + 1
Internal.ConnectedFunctions[ConnectionIndex] = Callback
return function()
Internal.ConnectedFunctions[ConnectionIndex] = nil
end
end

function Meteor.End()
local Stack = Internal.Stack
if #Stack <= 1 then
error("[Meteor] Too many calls to Meteor.End().", 2)
end
local Widget = Stack[#Stack]
local WidgetClass = Internal.WidgetClasses[Widget.type]
if WidgetClass.OnEnd then
WidgetClass.OnEnd(Widget)
end
Stack[#Stack] = nil
end

function Meteor.PushId(Id)
table.insert(Internal.PushedIds, tostring(Id))
end

function Meteor.PopId()
table.remove(Internal.PushedIds)
end

function Meteor.SetNextWidgetID(Id)
Internal.NextWidgetId = tostring(Id)
end

function Meteor.State(InitialValue, ConfigPath)
local Id = Internal.GetID(2)
local State = Internal.States[Id]
if State == nil then
State = Internal.NewState(InitialValue)
Internal.States[Id] = State
end
if ConfigPath ~= nil then
Meteor.RegisterConfig(ConfigPath, State)
end
return State
end

function Meteor.WeakState(InitialValue)
local Id = Internal.GetID(2)
local State = Internal.States[Id]
if State then
if InitialValue ~= State.value then
State:set(InitialValue)
end
return State
end
State = Internal.NewState(InitialValue)
Internal.States[Id] = State
return State
end

function Meteor.ComputedState(FirstState, OnChangeCallback)
local Id = Internal.GetID(2)
local State = Internal.States[Id]
if State then
return State
end
State = Internal.NewState(OnChangeCallback(FirstState.value))
Internal.States[Id] = State
FirstState:OnChange(function(NewValue2)
State:set(OnChangeCallback(NewValue2))
end)
return State
end

local function RowHeight(Config)
Config = Config or Internal.Config
return Config.TextSize + Config.Pad * 2
end
Internal.RowHeight = RowHeight

local function NextZ()
Internal.ZCounter = (Internal.ZCounter or 10) + 1
return Internal.ZCounter
end
Internal.NextZ = NextZ

function Internal.BuildButton(Parent, Text2, OnClick, Options2)
Options2 = Options2 or {}
local Config = Internal.Config
local Height = Options2.height or RowHeight(Config)
local Inline = Options2.inline == true or Options2.width ~= nil

local Button = Widgets.Button({
Name = "Button",
Size = if Options2.width then UDim2.fromOffset(Options2.width, Height) elseif Inline then UDim2.fromOffset(0, Height) else UDim2.new(1, 0, 0, Height),
AutomaticSize = if Inline and Options2.width == nil then Enum.AutomaticSize.X else Enum.AutomaticSize.None,
LayoutOrder = Options2.LayoutOrder or 0,
Parent = Parent,
})
local Background2, Stroke = Widgets.Box(Button)
local Padding = Config.Pad + 2
Widgets.UIPadding(Button, Padding, Padding, 0, 0)
local Label = Widgets.Label({
Name = "Label",
Size = if Inline and Options2.width == nil then UDim2.fromScale(0, 1) else UDim2.fromScale(1, 1),
AutomaticSize = if Inline and Options2.width == nil then Enum.AutomaticSize.X else Enum.AutomaticSize.None,
Text = Text2,
TextTruncate = Enum.TextTruncate.AtEnd,
ZIndex = 1,
Parent = Button,
})

Background2.Position = UDim2.fromOffset(2 - Padding, 2)
Background2.Size = UDim2.new(1, Padding * 2 - 4, 1, -4)

Widgets.Pressable(nil, Button, function(Pressed, Hovered)
Widgets.SetBoxState(Background2, Stroke, Pressed, Hovered)
end)
if OnClick then
Button.MouseButton1Click:Connect(OnClick)
end
if Options2.tooltip then
Widgets.Tooltip(nil, Button, function()
return Options2.tooltip
end)
end
return {
Instance = Button,
Label = Label,
set = function(NewText)
Label.Text = NewText
end,
}
end

function Internal.BuildPlusMinus(Parent, Kind, OnClick, Size)
local Config = Internal.Config
Size = Size or RowHeight(Config)
local Button = Widgets.Button({ Name = Kind, Size = UDim2.fromOffset(Size, Size), Parent = Parent })
local Background2, Stroke = Widgets.Box(Button)
local Pad = Config.Pad + 2
local ColorKey = if Kind == "Plus" then "PlusColor" else "MinusColor"
local Horizontal = Widgets.Frame({
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.fromScale(0.5, 0.5),
Size = UDim2.new(1, -Pad * 2, 0, 3),
BackgroundTransparency = 0,
ZIndex = 1,
Parent = Button,
})
Internal.Theme(Horizontal, { BackgroundColor3 = ColorKey })
if Kind == "Plus" then
local Vertical = Horizontal:Clone()
Vertical.Size = UDim2.new(0, 3, 1, -Pad * 2)
Vertical.Parent = Button
Internal.Theme(Vertical, { BackgroundColor3 = ColorKey })
end
Widgets.Pressable(nil, Button, function(Pressed, Hovered)
Widgets.SetBoxState(Background2, Stroke, Pressed, Hovered)
end)
if OnClick then
Button.MouseButton1Click:Connect(OnClick)
end
return Button
end

function Internal.BuildCheckbox(Parent, OnToggle, Size)
local Config = Internal.Config
Size = Size or RowHeight(Config)
local Box = Widgets.Button({ Name = "Checkbox", Size = UDim2.fromOffset(Size, Size), Parent = Parent })
local Background2, Stroke = Widgets.Box(Box)
local Check = Widgets.Frame({
Name = "Check",
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.fromScale(0.5, 0.5),
Size = UDim2.fromOffset(0, 0),
BackgroundTransparency = 0,
ZIndex = 1,
Parent = Box,
})
Internal.Theme(Check, { BackgroundColor3 = "CheckboxColor" })
Widgets.Pressable(nil, Box, function(Pressed, Hovered)
Widgets.SetBoxState(Background2, Stroke, Pressed, Hovered)
end)
if OnToggle then
Box.MouseButton1Click:Connect(OnToggle)
end
local CheckSize = (Size - 2) / 1.75
local Current = nil
return {
Instance = Box,
update = function(Checked)
if Checked == Current then
return
end
local Target = if Checked then UDim2.fromOffset(CheckSize, CheckSize) else UDim2.fromOffset(0, 0)
if Current == nil then
Check.Size = Target
else
Widgets.Tween(Check, 1 / 14, { Size = Target }, Enum.EasingStyle.Linear)
end
Current = Checked
end,
}
end

function Internal.BuildTextBox(Parent, Options2)
Options2 = Options2 or {}
local Config = Internal.Config
local Height = Options2.height or RowHeight(Config)
local Holder = Widgets.Frame({
Name = "TextBox",
Size = Options2.size or UDim2.new(1, 0, 0, Height),
LayoutOrder = Options2.LayoutOrder or 0,
Parent = Parent,
})
local Background2 = Widgets.Box(Holder)
local TextBox = Widgets.New("TextBox", {
Name = "Input",
Position = UDim2.fromOffset(Config.Pad + 2, 0),
Size = UDim2.new(1, -(Config.Pad + 2) * 2, 1, 0),
BackgroundTransparency = 1,
ClearTextOnFocus = false,
Text = Options2.text or "",
PlaceholderText = Options2.placeholder or "",
TextXAlignment = Enum.TextXAlignment.Left,
ClipsDescendants = true,
MultiLine = Options2.MultiLine == true,
TextWrapped = Options2.MultiLine == true,
TextEditable = Options2.editable ~= false,
ZIndex = 1,
Parent = Holder,
})
if Options2.MultiLine then
TextBox.TextYAlignment = Enum.TextYAlignment.Top
TextBox.Position = UDim2.fromOffset(Config.Pad + 2, Config.Pad + 2)
TextBox.Size = UDim2.new(1, -(Config.Pad + 2) * 2, 1, -(Config.Pad + 2) * 2)
end
Internal.Theme(TextBox, { Font = "TextFont", TextSize = "TextSize", TextColor3 = "TextColor", PlaceholderColor3 = "TextSecondaryColor" })
TextBox.Focused:Connect(function()
Background2.BackgroundColor3 = Internal.RootConfig.BackgroundHoveredColor
end)
TextBox.FocusLost:Connect(function(EnterPressed)
Background2.BackgroundColor3 = Internal.RootConfig.BackgroundColor
if Options2.OnSubmit then
Options2.OnSubmit(TextBox.Text, EnterPressed)
end
end)
if Options2.OnChanged then
TextBox:GetPropertyChangedSignal("Text"):Connect(function()
Options2.OnChanged(TextBox.Text)
end)
end
return { Instance = Holder, TextBox = TextBox }
end

function Internal.BuildSlider(Parent, Options2)
local Config = Internal.Config
local Height = Options2.height or RowHeight(Config)
local HandleSize = Config.TextSize
local Track = Widgets.Button({
Name = "Slider",
Size = Options2.size or UDim2.new(1, 0, 0, Height),
Position = Options2.position or UDim2.new(),
Parent = Parent,
})
local Bar = Widgets.Frame({
Name = "Bar",
AnchorPoint = Vector2.new(0, 0.5),
Position = UDim2.new(0, HandleSize / 2, 0.5, 0),
Size = UDim2.new(1, -HandleSize, 0, 3),
Parent = Track,
})
local Left = Widgets.Frame({ Name = "Left", Size = UDim2.fromScale(0, 1), BackgroundTransparency = 0, Parent = Bar })
Internal.Theme(Left, { BackgroundColor3 = "SliderLeftColor" })
local Right = Widgets.Frame({ Name = "Right", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, Parent = Bar })
Internal.Theme(Right, { BackgroundColor3 = "SliderRightColor" })
local Handle = Widgets.Frame({
Name = "Handle",
AnchorPoint = Vector2.new(0, 0.5),
Size = UDim2.fromOffset(HandleSize, HandleSize),
BackgroundTransparency = 0,
ZIndex = 2,
Parent = Track,
})
Internal.Theme(Handle, { BackgroundColor3 = "SliderHandleColor" })
Widgets.New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Handle })

local Hovered, Dragging = false, false
local function PaintHandle()
local C = Internal.RootConfig
Handle.BackgroundColor3 = if Dragging then C.SliderHandlePressedColor elseif Hovered then C.SliderHandleHoveredColor else C.SliderHandleColor
end
Track.MouseEnter:Connect(function()
Hovered = true
PaintHandle()
end)
Track.MouseLeave:Connect(function()
Hovered = false
PaintHandle()
end)

local function SetFraction(Fraction)
Fraction = math.clamp(Fraction, 0, 1)
Left.Size = UDim2.fromScale(Fraction, 1)
Right.Position = UDim2.fromScale(Fraction, 0)
Right.Size = UDim2.fromScale(1 - Fraction, 1)
Handle.Position = UDim2.new(Fraction, -HandleSize * Fraction, 0.5, 0)
end

local function FractionAt(Pointer)
local Scale = Widgets.Scale()
local Start = Track.AbsolutePosition.X + HandleSize * Scale / 2
local Width = Track.AbsoluteSize.X - HandleSize * Scale
if Width <= 0 then
return 0
end
return math.clamp((Pointer.X - Start) / Width, 0, 1)
end

Track.InputBegan:Connect(function(Input)
if not Widgets.IsClick(Input) then
return
end
Dragging = true
PaintHandle()
Options2.OnFraction(FractionAt(Widgets.Pointer(Input)), false)
Widgets.BeginDrag(Input, function(Delta, Position)
Options2.OnFraction(FractionAt(Position), false)
end, function()
Dragging = false
PaintHandle()
Options2.OnFraction(nil, true)
end)
end)

return { Instance = Track, SetFraction = SetFraction }
end

function Internal.BuildSliderEdit(Parent, Options2)
local Config = Internal.Config
local Height = RowHeight(Config)
local Holder = Widgets.Frame({ Name = "SliderEdit", Size = Options2.size or UDim2.new(1, 0, 0, Height), LayoutOrder = Options2.LayoutOrder or 0, Parent = Parent })
local EditWidth = Options2.EditWidth or 64

local Current = Options2.value or 0
local function Format(Value3)
return Widgets.FormatNumber(Value3, Options2.decimals)
end

local function Round(Value3)
local Increment = Options2.increment
if Increment and Increment > 0 then
Value3 = math.round(Value3 / Increment) * Increment
end
local Decimals = Options2.decimals or 0
local Power = 10 ^ Decimals
return math.round(Value3 * Power) / Power
end

local Edit = Internal.BuildTextBox(Holder, {
size = UDim2.new(0, EditWidth, 1, 0),
text = Format(Current),
OnSubmit = function(Text2)
local Number = tonumber(Text2)
if Number then
Number = math.clamp(Round(Number), Options2.min or -math.huge, Options2.max or math.huge)
Options2.OnChange(Number)
end
end,
})
Edit.TextBox.TextXAlignment = Enum.TextXAlignment.Center

local Slider
if Options2.NoSlider ~= true then
Slider = Internal.BuildSlider(Holder, {
position = UDim2.fromOffset(EditWidth + 4, 0),
size = UDim2.new(1, -(EditWidth + 4), 1, 0),
OnFraction = function(Fraction, Released)
if Fraction == nil then
if Released and Options2.OnRelease then
Options2.OnRelease(Current)
end
return
end
local SliderMin = Options2.SliderMin or Options2.min or 0
local SliderMax = Options2.SliderMax or Options2.max or 10
local Value3 = Round(SliderMin + Fraction * (SliderMax - SliderMin))
Value3 = math.clamp(Value3, Options2.min or -math.huge, Options2.max or math.huge)
if Value3 ~= Current then
Options2.OnChange(Value3)
end
end,
})
else
Edit.Instance.Size = UDim2.fromScale(1, 1)
end

return {
Instance = Holder,
TextBox = Edit.TextBox,
update = function(Value3)
Current = Value3
if not Edit.TextBox:IsFocused() then
Edit.TextBox.Text = Format(Value3)
end
if Slider then
local SliderMin = Options2.SliderMin or Options2.min or 0
local SliderMax = Options2.SliderMax or Options2.max or 10
local Fraction = if SliderMax == SliderMin then 0 else (Value3 - SliderMin) / (SliderMax - SliderMin)
Slider.SetFraction(Fraction)
end
end,
}
end

function Internal.BuildSeparator(Parent, Text2, LayoutOrder)
local Config = Internal.Config
local Height = if Text2 then Config.TextSize + 2 else 6
local Separator = Widgets.Frame({ Name = "Separator", Size = UDim2.new(1, 0, 0, Height), LayoutOrder = LayoutOrder or 0, Parent = Parent })

local function Line2(Name, FromEdge)
local Line = Widgets.Frame({
Name = Name,
AnchorPoint = Vector2.new(if FromEdge == "Left" then 0 else 1, 0.5),
Position = UDim2.fromScale(if FromEdge == "Left" then 0 else 1, 0.5),
Size = UDim2.new(0.5, 0, 0, 1),
BackgroundTransparency = 0,
Parent = Separator,
})
Internal.Theme(Line, { BackgroundColor3 = "SeparatorCenterColor" })
local Edges = Internal.RootConfig.SeparatorEdgesTransparency
Widgets.New("UIGradient", {
Transparency = if FromEdge == "Left" then NumberSequence.new(Edges, 0) else NumberSequence.new(0, Edges),
Parent = Line,
})
return Line
end
local LeftLine = Line2("Left", "Left")
local RightLine = Line2("Right", "Right")

local Label = Widgets.Label({
Name = "Text",
AnchorPoint = Vector2.new(0.5, 0),
Position = UDim2.fromScale(0.5, 0),
Size = UDim2.fromScale(0, 1),
AutomaticSize = Enum.AutomaticSize.X,
Text = Text2 or "",
Visible = Text2 ~= nil,
Parent = Separator,
})
Internal.Theme(Label, { TextColor3 = "SeparatorTextColor" })

local function Set(NewText)
Label.Text = NewText or ""
Label.Visible = NewText ~= nil and NewText ~= ""
Separator.Size = UDim2.new(1, 0, 0, if Label.Visible then Config.TextSize + 2 else 6)
local Half = if Label.Visible then Widgets.TextWidth(NewText) / 2 + 4 else 0
LeftLine.Size = UDim2.new(0.5, -Half, 0, 1)
RightLine.Size = UDim2.new(0.5, -Half, 0, 1)
end
Set(Text2)
return { Instance = Separator, set = Set }
end

function Internal.BuildSection(Parent, Title2, Expanded, OnToggle, LayoutOrder)
local Config = Internal.Config
local Section = Widgets.Frame({
Name = "Section",
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
LayoutOrder = LayoutOrder or 0,
Parent = Parent,
})
Widgets.UIListLayout(Section, Enum.FillDirection.Vertical, Config.Spacing)

local HeaderHeight = Config.TextSize + 4
local Header = Widgets.Button({ Name = "Header", Size = UDim2.new(1, 0, 0, HeaderHeight), LayoutOrder = 1, Parent = Section })
local SeparatorHolder = Widgets.Frame({ Size = UDim2.new(1, -HeaderHeight, 1, 0), Parent = Header })
local Separator2 = Internal.BuildSeparator(SeparatorHolder, Title2)
Separator2.Instance.AnchorPoint = Vector2.new(0, 0.5)
Separator2.Instance.Position = UDim2.fromScale(0, 0.5)
local Triangle = Widgets.Label({
Name = "Triangle",
AnchorPoint = Vector2.new(1, 0),
Position = UDim2.fromScale(1, 0),
Size = UDim2.new(0, HeaderHeight, 1, 0),
Text = ">",
Parent = Header,
})
Triangle.Font = Enum.Font.GothamBold
Triangle.TextSize = Config.TextSize - 4
Internal.Themed[Triangle].Font = nil
Internal.Themed[Triangle].TextSize = nil

local Content = Widgets.Frame({
Name = "Content",
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
LayoutOrder = 2,
Parent = Section,
})
Widgets.UIListLayout(Content, Enum.FillDirection.Vertical, Config.Spacing)

local function SetExpanded(Value3, Animate)
Content.Visible = Value3

local Rotation = if Value3 then 90 else 0
if Animate then
Widgets.Tween(Triangle, 1 / 14, { Rotation = Rotation }, Enum.EasingStyle.Linear)
else
Triangle.Rotation = Rotation
end
end
SetExpanded(Expanded, false)
Header.MouseButton1Click:Connect(function()
OnToggle()
end)

return { Instance = Section, Content = Content, SetExpanded = SetExpanded, SetTitle = Separator2.set }
end

function Internal.BuildQuad(Parent, Size)
local Quad = Widgets.Frame({
Name = "Quad",
Size = UDim2.fromOffset(Size, Size),
BackgroundTransparency = 0,
Parent = Parent,
})
local Stroke = Widgets.New("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = Quad })
Internal.Theme(Stroke, { Color = "OutlineColor" })
return Quad
end

function Internal.SettingRow(Widget, Options2)
Options2 = Options2 or {}
local Config = Widget.Config
local Height = RowHeight(Config)
local Inline = Widget.ParentWidget and Widget.ParentWidget.type == "SameLine"

local Row = Widgets.Frame({
Name = Widget.type,
Size = if Inline then UDim2.fromOffset(0, Height) else UDim2.new(1, 0, 0, Height),
AutomaticSize = if Inline then Enum.AutomaticSize.X else Enum.AutomaticSize.None,
})
local Label = Widgets.Label({
Name = "Label",
Size = UDim2.new(0, 0, 1, 0),
TextXAlignment = Enum.TextXAlignment.Left,
TextTruncate = Enum.TextTruncate.AtEnd,
Parent = Row,
})
Widgets.Tooltip(Widget, Label, function()
return Widget.arguments.Tooltip
end)
local Content = Widgets.Frame({ Name = "Content", Size = UDim2.new(1, 0, 1, 0), Parent = Row })

local Reset
local ResetWidth = 0
if Options2.reset ~= false then
ResetWidth = if Inline then Height + 4 else 46
Reset = Widgets.Button({
Name = "Reset",
AnchorPoint = Vector2.new(1, 0),
Position = UDim2.fromScale(1, 0),
Size = UDim2.fromOffset(ResetWidth, Height),
Parent = Row,
})
local Background2, Stroke = Widgets.Box(Reset)
local Icon2 = Widgets.Label({ Size = UDim2.fromScale(1, 1), Text = if Inline then "R" else "Reset", ZIndex = 1, Parent = Reset })
Icon2.TextSize = Config.TextSize - 3
Internal.Themed[Icon2].TextSize = nil
Icon2.Font = Enum.Font.GothamBold
Internal.Themed[Icon2].Font = nil
Widgets.Pressable(Widget, Reset, function(Pressed, Hovered)
Widgets.SetBoxState(Background2, Stroke, Pressed, Hovered)
end)
Widgets.Tooltip(Widget, Reset, function()
return "Reset"
end)
Widgets.Connect(Widget, Reset.MouseButton1Click, function()
if Options2.OnReset then
Options2.OnReset()
else
for v, State in Widget.state do
State:reset()
end
end
end)
end

if Inline then
Widgets.UIListLayout(Row, Enum.FillDirection.Horizontal, 4).VerticalAlignment = Enum.VerticalAlignment.Center
Label.AutomaticSize = Enum.AutomaticSize.X
if Options2.fill then

Content.Size = UDim2.new(1, 0, 1, 0)
else
Content.Size = UDim2.new(0, Options2.InlineWidth or Height, 1, 0)
end
Content.LayoutOrder = 2
if Reset then
Reset.LayoutOrder = 3
end
end

local Row2 = { Instance = Row, Label = Label, Content = Content, Reset = Reset, inline = Inline }

function Row2.SetLabel(Text2)
Label.Text = Text2 or ""
Label.Visible = Text2 ~= nil and Text2 ~= ""
Widget._labelWidth = if Label.Visible then Widgets.TextWidth(Text2) + 10 else 0
if not Inline then
Internal.DirtyTables[Widget.ParentWidget] = true
end
end

function Row2.SetLabelWidth(Width)
if Inline then
return
end
local Available2 = Row.AbsoluteSize.X / math.max(Widgets.Scale(), 0.1)
if Available2 > 0 then Width = math.min(Width, math.max(0, Available2 * 0.48)) end
Label.Size = UDim2.new(0, Width, 1, 0)
Content.Position = UDim2.fromOffset(Width, 0)
Content.Size = UDim2.new(1, -(Width + ResetWidth), 1, 0)
end

local ParentWidget = Widget.ParentWidget
ParentWidget._labelRows = ParentWidget._labelRows or {}
ParentWidget._labelRows[Widget.ID] = Widget
Widget._row = Row2
Row2.SetLabelWidth(0)
return Row2
end

table.insert(Internal.PostCycleCallbacks, function()
if next(Internal.DirtyTables) == nil then
return
end
for ParentWidget in Internal.DirtyTables do
local Rows = ParentWidget._labelRows
if Rows then
local Width = 0
for Id, Child in Rows do
if Child.LastCycleTick == -1 then
Rows[Id] = nil
else
Width = math.max(Width, Child._labelWidth or 0)
end
end
for v, Child in Rows do
Child._row.SetLabelWidth(Width)
end
end
end
table.clear(Internal.DirtyTables)
end)

function Internal.DiscardRow(Widget)
local ParentWidget = Widget.ParentWidget
if ParentWidget and ParentWidget._labelRows then
ParentWidget._labelRows[Widget.ID] = nil
Internal.DirtyTables[ParentWidget] = true
end
Widget.Instance:Destroy()
end

local Events = {}
Internal.EVENTS = Events

function Events.tick(Field)
return {
Init = function() end,
Get = function(Widget)
return Widget[Field] == Internal.CycleTick
end,
}
end

function Events.hover(GetInstance)
return {
Init = function(Widget)
Widget.IsHoveredEvent = false
task.defer(function()
local Instance2 = GetInstance(Widget)
if Instance2 == nil or Widget.LastCycleTick == -1 then
return
end
Widgets.Connect(Widget, Instance2.MouseEnter, function()
Widget.IsHoveredEvent = true
end)
Widgets.Connect(Widget, Instance2.MouseLeave, function()
Widget.IsHoveredEvent = false
end)
end)
end,
Get = function(Widget)
return Widget.IsHoveredEvent
end,
}
end

local function MarkChanged(Widget, Field)
Widget[Field] = Internal.CycleTick + 1
end
Internal.MarkChanged = MarkChanged

local function SettingConfigPaths(StateName)
return function(Widget)
local Scope = Internal.ScopeOf(Widget)
local Text2 = Widget.arguments.Text
if Scope == nil or Text2 == nil then
return nil
end
return { [StateName] = Scope .. "." .. Text2 }
end
end

Internal.WidgetConstructor("Text", {
HasState = false,
HasChildren = false,
Args = { Text = 1, Color = 2, Title = 3 },
Events = {
hovered = Events.hover(function(Widget)
return Widget.Instance
end),
},
Generate = function(Widget)
local Inline = Widget.ParentWidget.type == "SameLine"
local Text = Widgets.Label({
Name = "Text",
Size = if Inline then UDim2.fromOffset(0, RowHeight(Widget.Config)) else UDim2.new(1, 0, 0, 0),
AutomaticSize = if Inline then Enum.AutomaticSize.X else Enum.AutomaticSize.Y,
TextWrapped = not Inline,
RichText = true,
TextXAlignment = Enum.TextXAlignment.Left,
})
return Text
end,
Update = function(Widget)
local Text = Widget.Instance
local Arguments = Widget.arguments
Text.Text = if Arguments.Text == nil then "" else tostring(Arguments.Text)
local Entry = Internal.Themed[Text]
if typeof(Arguments.Color) == "Color3" then
Entry.TextColor3 = nil
Text.TextColor3 = Arguments.Color
else
Internal.Theme(Text, { TextColor3 = if Arguments.Color == "Secondary" then "TextSecondaryColor" else "TextColor" })
end
local Title2 = Arguments.Title == true
Internal.Theme(Text, { TextSize = if Title2 then "TitleTextSize" else "TextSize", Font = if Title2 then "TitleFont" else "TextFont" })
end,
})

Internal.WidgetConstructor("Separator", {
HasState = false,
HasChildren = false,
Args = { Text = 1 },
Generate = function(Widget)
local Separator2 = Internal.BuildSeparator(nil, Widget.arguments.Text)
Widget._separator = Separator2
return Separator2.Instance
end,
Update = function(Widget)
Widget._separator.set(Widget.arguments.Text)
end,
})

Internal.WidgetConstructor("Button", {
HasState = false,
HasChildren = false,
Args = { Text = 1, ConfirmText = 2, Width = 3, Tooltip = 4 },
Events = {
clicked = Events.tick("lastClickedTick"),
RightClicked = Events.tick("lastRightClickedTick"),
hovered = Events.hover(function(Widget)
return Widget.Instance
end),
},
Generate = function(Widget)
local Arguments = Widget.arguments
local Inline = Widget.ParentWidget.type == "SameLine"
local Button2 = Internal.BuildButton(nil, Arguments.Text or "", nil, {
inline = Inline,
width = Arguments.Width,
})
Widget._button = Button2
Widget._confirming = false
Widgets.Connect(Widget, Button2.Instance.MouseButton1Click, function()
local ConfirmText = Widget.arguments.ConfirmText
if ConfirmText and not Widget._confirming then
Widget._confirming = true
Button2.set(ConfirmText)
return
end
Widget._confirming = false
Button2.set(Widget.arguments.Text or "")
MarkChanged(Widget, "lastClickedTick")
end)
Widgets.Connect(Widget, Button2.Instance.MouseButton2Click, function()
MarkChanged(Widget, "lastRightClickedTick")
end)
Widgets.Connect(Widget, Button2.Instance.MouseLeave, function()
if Widget._confirming then
Widget._confirming = false
Button2.set(Widget.arguments.Text or "")
end
end)
Widgets.Tooltip(Widget, Button2.Instance, function()
return Widget.arguments.Tooltip
end)
return Button2.Instance
end,
Update = function(Widget)
local Arguments = Widget.arguments
if not Widget._confirming then
Widget._button.set(Arguments.Text or "")
end
if Arguments.Width then
Widget.Instance.Size = UDim2.fromOffset(Arguments.Width, Widget.Instance.Size.Y.Offset)
Widget.Instance.AutomaticSize = Enum.AutomaticSize.None
end
end,
})

local function PlusMinusClass(Kind)
return {
HasState = false,
HasChildren = false,
Args = { Tooltip = 1, Confirm = 2 },
Events = {
clicked = Events.tick("lastClickedTick"),
},
Generate = function(Widget)
local Button = Internal.BuildPlusMinus(nil, Kind)
Widgets.Connect(Widget, Button.MouseButton1Click, function()

if Widget.arguments.Confirm and not Widget._confirming then
Widget._confirming = true
Button.BackgroundTransparency = 0
Button.BackgroundColor3 = Internal.RootConfig.MinusColor
return
end
Widget._confirming = false
Button.BackgroundTransparency = 1
MarkChanged(Widget, "lastClickedTick")
end)
Widgets.Connect(Widget, Button.MouseLeave, function()
Widget._confirming = false
Button.BackgroundTransparency = 1
end)
Widgets.Tooltip(Widget, Button, function()
return Widget.arguments.Tooltip
end)
return Button
end,
}
end

Internal.WidgetConstructor("Plus", PlusMinusClass("Plus"))

Internal.WidgetConstructor("Minus", PlusMinusClass("Minus"))

Internal.WidgetConstructor("SameLine", {
HasState = false,
HasChildren = true,
Args = { Spacing = 1, Alignment = 2 },
Generate = function(Widget)
local Nested = Widget.ParentWidget.type == "SameLine"
local SameLine = Widgets.Frame({
Name = "SameLine",
Size = if Nested then UDim2.fromOffset(0, 0) else UDim2.new(1, 0, 0, 0),
AutomaticSize = if Nested then Enum.AutomaticSize.XY else Enum.AutomaticSize.Y,
})
local Layout = Widgets.UIListLayout(SameLine, Enum.FillDirection.Horizontal, Widget.Config.Spacing)
Layout.VerticalAlignment = Enum.VerticalAlignment.Center
Widget._layout = Layout
return SameLine
end,
Update = function(Widget)
local Arguments = Widget.arguments
local Layout = Widget._layout
Layout.Padding = UDim.new(0, Arguments.Spacing or 4)
local Alignment = Arguments.Alignment or "Left"
if Alignment == "SpaceBetween" then

Layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
pcall(function()
(Layout :: any).HorizontalFlex = Enum.UIFlexAlignment.SpaceBetween
end)
else
Layout.HorizontalAlignment = Enum.HorizontalAlignment[Alignment]
end
end,
ChildAdded = function(Widget)
return Widget.Instance
end,
})

Internal.WidgetConstructor("Group", {
HasState = true,
HasChildren = true,
Args = { Text = 1, DefaultCollapsed = 2 },
Events = {
opened = Events.tick("lastOpenedTick"),
closed = Events.tick("lastClosedTick"),
},
Generate = function(Widget)
local Section2 = Internal.BuildSection(nil, Widget.arguments.Text or "", true, function()
local State = Widget.state.IsOpened
State:set(not State.value)
end)
Widget._section = Section2
return Section2.Instance
end,
Update = function(Widget)
Widget._section.SetTitle(Widget.arguments.Text or "")
end,
GenerateState = function(Widget)
Internal.DefaultStates(Widget, { IsOpened = Widget.arguments.DefaultCollapsed ~= true })
end,
UpdateState = function(Widget)
local Opened = Widget.state.IsOpened.value
if Widget._lastOpened ~= nil and Widget._lastOpened ~= Opened then
MarkChanged(Widget, if Opened then "lastOpenedTick" else "lastClosedTick")
end
Widget._section.SetExpanded(Opened, Widget._lastOpened ~= nil)
Widget._lastOpened = Opened
end,
ChildAdded = function(Widget)
return Widget._section.Content
end,
ConfigPaths = function(Widget)
local Scope = Internal.ScopeOf(Widget)
if Scope == nil or Widget.arguments.Text == nil then
return nil
end
return { IsOpened = Scope .. ".@Group." .. Widget.arguments.Text }
end,
})

Internal.WidgetConstructor("Checkbox", {
HasState = true,
HasChildren = false,
Args = { Text = 1, Tooltip = 2 },
Events = {
checked = Events.tick("lastCheckedTick"),
unchecked = Events.tick("lastUncheckedTick"),
toggled = Events.tick("lastToggledTick"),
},
Generate = function(Widget)
local Row2 = Internal.SettingRow(Widget)
Widget._checkbox = Internal.BuildCheckbox(Row2.Content, function()
local State = Widget.state.IsChecked
State:set(not State.value)
end)
return Row2.Instance
end,
Update = function(Widget)
Widget._row.SetLabel(Widget.arguments.Text)
end,
GenerateState = function(Widget)
Internal.DefaultStates(Widget, { IsChecked = false })
end,
UpdateState = function(Widget)
local Checked = Widget.state.IsChecked.value == true
if Widget._lastChecked ~= nil and Widget._lastChecked ~= Checked then
MarkChanged(Widget, if Checked then "lastCheckedTick" else "lastUncheckedTick")
MarkChanged(Widget, "lastToggledTick")
end
Widget._lastChecked = Checked
Widget._checkbox.update(Checked)
end,
Discard = Internal.DiscardRow,
ConfigPaths = SettingConfigPaths("IsChecked"),
})

local SliderClass = {
HasState = true,
HasChildren = false,
Args = { Text = 1, Increment = 2, Min = 3, Max = 4, Decimals = 5, Tooltip = 6, SliderMin = 7, SliderMax = 8, NoSlider = 9 },
Events = {
NumberChanged = Events.tick("lastNumberChangedTick"),
released = Events.tick("lastReleasedTick"),
},
Generate = function(Widget)
local Row2 = Internal.SettingRow(Widget, { InlineWidth = 180 })
Widget._rowContent = Row2.Content
return Row2.Instance
end,
Update = function(Widget)
local Arguments = Widget.arguments
Widget._row.SetLabel(Arguments.Text)
if Widget._edit then
Widget._edit.Instance:Destroy()
end
local Decimals = Arguments.Decimals
if Decimals == nil then
local Increment = Arguments.Increment
Decimals = if Increment and Increment > 0 and Increment % 1 == 0 then 0 else 3
end
Widget._edit = Internal.BuildSliderEdit(Widget._rowContent, {
size = UDim2.fromScale(1, 1),
min = Arguments.Min,
max = Arguments.Max,
SliderMin = Arguments.SliderMin,
SliderMax = Arguments.SliderMax,
increment = Arguments.Increment,
decimals = Decimals,
NoSlider = Arguments.NoSlider,
OnChange = function(Value3)
Widget.state.number:set(Value3)
end,
OnRelease = function()
MarkChanged(Widget, "lastReleasedTick")
end,
})
if Widget.state and Widget.state.number then
Widget._edit.update(Widget.state.number.value)
end
end,
GenerateState = function(Widget)
local Arguments = Widget.arguments
Internal.DefaultStates(Widget, { number = Arguments.Min or Arguments.SliderMin or 0 })
end,
UpdateState = function(Widget)
local Value3 = Widget.state.number.value
if Widget._lastNumber ~= nil and Widget._lastNumber ~= Value3 then
MarkChanged(Widget, "lastNumberChangedTick")
end
Widget._lastNumber = Value3
if Widget._edit then
Widget._edit.update(Value3)
end
end,
Discard = Internal.DiscardRow,
ConfigPaths = SettingConfigPaths("number"),
}
Internal.WidgetConstructor("Slider", SliderClass)

Internal.WidgetConstructor("InputText", {
HasState = true,
HasChildren = false,
Args = { Text = 1, Placeholder = 2, Tooltip = 3 },
Events = {
TextChanged = Events.tick("lastTextChangedTick"),
},
Generate = function(Widget)
local Row2 = Internal.SettingRow(Widget, { InlineWidth = 150 })
local Box2 = Internal.BuildTextBox(Row2.Content, {
size = UDim2.fromScale(1, 1),
OnSubmit = function(Text2)
Widget.state.text:set(Text2)
end,
})
Widget._textBox = Box2.TextBox
return Row2.Instance
end,
Update = function(Widget)
Widget._row.SetLabel(Widget.arguments.Text)
Widget._textBox.PlaceholderText = Widget.arguments.Placeholder or ""
end,
GenerateState = function(Widget)
Internal.DefaultStates(Widget, { text = "" })
end,
UpdateState = function(Widget)
local Text2 = tostring(Widget.state.text.value or "")
if Widget._lastText ~= nil and Widget._lastText ~= Text2 then
MarkChanged(Widget, "lastTextChangedTick")
end
Widget._lastText = Text2
if Widget._textBox.Text ~= Text2 then
Widget._textBox.Text = Text2
end
end,
Discard = Internal.DiscardRow,
ConfigPaths = SettingConfigPaths("text"),
})

Internal.WidgetConstructor("Dropdown", {
HasState = true,
HasChildren = false,
Args = { Text = 1, Options = 2, Tooltip = 3 },
Events = {
ValueChanged = Events.tick("lastValueChangedTick"),
},
Generate = function(Widget)
local Config = Widget.Config

local Labelled = Widget.arguments.Text ~= nil and Widget.arguments.Text ~= ""
local Row2 = Internal.SettingRow(Widget, { InlineWidth = 140, fill = Labelled, reset = false })
local Button = Widgets.Button({ Name = "Dropdown", Size = UDim2.fromScale(0, 1), Parent = Row2.Content })
if Labelled then

Row2.Label.Size = UDim2.new(1, 0, 1, 0)
Button.Size = UDim2.new(1, 0, 1, 0)
end
local Background2, Stroke = Widgets.Box(Button)
local Value = Widgets.Label({
Name = "Value",
Size = UDim2.new(1, -RowHeight(Config), 1, 0),
Position = UDim2.fromOffset(Config.Pad, 0),
TextTruncate = Enum.TextTruncate.AtEnd,
ZIndex = 1,
Parent = Button,
})
local Triangle = Widgets.Label({
AnchorPoint = Vector2.new(1, 0),
Position = UDim2.new(1, -Config.Pad, 0, 0),
Size = UDim2.new(0, Config.TextSize, 1, 0),
Text = ">",
ZIndex = 1,
Parent = Button,
})
Triangle.Font = Enum.Font.GothamBold
Triangle.TextSize = Config.TextSize - 4
Internal.Themed[Triangle].Font = nil
Internal.Themed[Triangle].TextSize = nil
Widgets.Pressable(Widget, Button, function(Pressed, Hovered)
Widgets.SetBoxState(Background2, Stroke, Pressed or Widget._expanded, Hovered)
end)
Widgets.Connect(Widget, Button.MouseButton1Click, function()
Internal.OpenDropdown(Widget, Button)
end)
Widget._valueLabel = Value
Widget._dropdownButton = Button
return Row2.Instance
end,
Update = function(Widget)
local Arguments = Widget.arguments
Widget._row.SetLabel(Arguments.Text)
local Config = Widget.Config
local Widest = 0
for v, Option in Arguments.Options or {} do
Widest = math.max(Widest, Widgets.TextWidth(tostring(Option)))
end

local Width = Config.Pad + Widest + Config.Pad + Config.TextSize + Config.Pad + 4
Widget._dropdownButton.Size = UDim2.new(0, Width, 1, 0)
if Widget._row.inline then
Widget._row.Content.Size = UDim2.new(0, Width, 1, 0)
end
end,
GenerateState = function(Widget)
local Options2 = Widget.arguments.Options or {}
Internal.DefaultStates(Widget, { value = Options2[1] or "" })
end,
UpdateState = function(Widget)
local Value3 = Widget.state.value.value
if Widget._lastValue ~= nil and Widget._lastValue ~= Value3 then
MarkChanged(Widget, "lastValueChangedTick")
end
Widget._lastValue = Value3
Widget._valueLabel.Text = tostring(Value3)
end,
Discard = function(Widget)
if Widget._expanded then
Internal.ClosePopup()
end
Internal.DiscardRow(Widget)
end,
ConfigPaths = SettingConfigPaths("value"),
})

function Internal.OpenDropdown(Widget, Button)
local Config = Internal.RootConfig
local Scale = Widgets.Scale()
local Position = Widgets.ToLocal(Button.AbsolutePosition + Vector2.new(0, Button.AbsoluteSize.Y))
local Width = Button.AbsoluteSize.X / Scale
local Height = RowHeight(Config)

local Root = Widgets.Frame({
Name = "DropdownRoot",
Position = UDim2.fromOffset(Position.X, Position.Y),
Size = UDim2.fromOffset(Width, 0),
AutomaticSize = Enum.AutomaticSize.Y,
BackgroundTransparency = 0,
ClipsDescendants = true,
})
Internal.Theme(Root, { BackgroundColor3 = "OutlineColor" })
Widgets.UIPadding(Root, 2, 2, 0, 2)
Widgets.UIListLayout(Root, Enum.FillDirection.Vertical, 0)

local BackgroundTransparency = 1 - math.min(1, (1 - Config.BackgroundTransparency) * 1.5)
for Index, Option in Widget.arguments.Options or {} do
local Value = Widgets.Button({
Name = "Value",
Size = UDim2.new(1, 0, 0, Height),
BackgroundTransparency = BackgroundTransparency,
BackgroundColor3 = Config.BackgroundColor,
LayoutOrder = Index,
Parent = Root,
})
local Label2 = Widgets.Label({ Size = UDim2.fromScale(1, 1), Text = tostring(Option), Parent = Value })
if Option == Widget.state.value.value then
Internal.Theme(Label2, { TextColor3 = "AccentColor" })
end
Widgets.Pressable(nil, Value, function(Pressed, Hovered)
Value.BackgroundColor3 = if Pressed then Config.BackgroundPressedColor elseif Hovered then Config.BackgroundHoveredColor else Config.BackgroundColor
end)
Value.MouseButton1Click:Connect(function()
Widget.state.value:set(Option)
Internal.ClosePopup()
end)
end

local GuiHeight = Internal.Layers.Gui.AbsoluteSize.Y / Scale
local ListHeight = #(Widget.arguments.Options or {}) * Height + 2
if Position.Y + ListHeight > GuiHeight then
Root.Position = UDim2.fromOffset(Position.X, math.max(0, Position.Y - Button.AbsoluteSize.Y / Scale - ListHeight))
end

Widget._expanded = true
Internal.OpenPopup(Root, function()
Widget._expanded = false
end)
end

Internal.WidgetConstructor("Keybind", {
HasState = true,
HasChildren = false,
Args = { Text = 1, Tooltip = 2 },
Events = {
KeyChanged = Events.tick("lastKeyChangedTick"),
},
Generate = function(Widget)
local Row2 = Internal.SettingRow(Widget, { InlineWidth = 120 })
local Button2 = Internal.BuildButton(Row2.Content, "None", function()
Widget._listening = true
Widget._button.set("...")
Internal.CaptureKey = function(Key)
Widget._listening = false
if Key == Enum.KeyCode.Backspace or Key == Enum.KeyCode.Delete or Key == Enum.KeyCode.Escape then
Key = Enum.KeyCode.Unknown
end
if Widget.LastCycleTick ~= -1 then
Widget.state.key:set(Key)
Widget._button.set(Widgets.KeyName(Widget.state.key.value))
end
end
end)
Button2.Instance.Size = UDim2.fromScale(1, 1)
Widget._button = Button2
return Row2.Instance
end,
Update = function(Widget)
Widget._row.SetLabel(Widget.arguments.Text)
end,
GenerateState = function(Widget)
Internal.DefaultStates(Widget, { key = Enum.KeyCode.Unknown })
end,
UpdateState = function(Widget)
local Key = Widget.state.key.value
if Widget._lastKey ~= nil and Widget._lastKey ~= Key then
MarkChanged(Widget, "lastKeyChangedTick")
end
Widget._lastKey = Key
if not Widget._listening then
Widget._button.set(Widgets.KeyName(Key))
end
end,
Discard = function(Widget)
if Widget._listening then
Internal.CaptureKey = nil
end
Internal.DiscardRow(Widget)
end,
ConfigPaths = SettingConfigPaths("key"),
})

Internal.RainbowPairs = setmetatable({}, { __mode = "k" })

table.insert(Internal.PostCycleCallbacks, function()
local Speed = Internal.RootConfig.RainbowSpeed or 0.5
local Dt = Internal.DeltaTime
for ColorState, RainbowState in Internal.RainbowPairs do
if RainbowState.value == true then
local H, S, V = ColorState.value:ToHSV()
if S < 0.05 then
S = 1
end
if V < 0.05 then
V = 1
end
H = (H + Dt * Speed * 0.25) % 1
ColorState:set(Color3.fromHSV(H, S, V))
end
end
end)

local Huesequence = ColorSequence.new({
ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
ColorSequenceKeypoint.new(1 / 6, Color3.fromRGB(255, 255, 0)),
ColorSequenceKeypoint.new(2 / 6, Color3.fromRGB(0, 255, 0)),
ColorSequenceKeypoint.new(3 / 6, Color3.fromRGB(0, 255, 255)),
ColorSequenceKeypoint.new(4 / 6, Color3.fromRGB(0, 0, 255)),
ColorSequenceKeypoint.new(5 / 6, Color3.fromRGB(255, 0, 255)),
ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
})

local function ScreenLine(Parent, LabelText, LabelWidth, LayoutOrder)
local Config = Internal.Config
local Line = Widgets.Frame({ Name = LabelText, Size = UDim2.new(1, 0, 0, RowHeight(Config)), LayoutOrder = LayoutOrder or 0, Parent = Parent })
Widgets.Label({ Size = UDim2.new(0, LabelWidth, 1, 0), Text = LabelText, TextXAlignment = Enum.TextXAlignment.Left, Parent = Line })
local Content = Widgets.Frame({ Position = UDim2.fromOffset(LabelWidth, 0), Size = UDim2.new(1, -LabelWidth, 1, 0), Parent = Line })
return Line, Content
end
Internal.ScreenLine = ScreenLine

function Internal.OpenColorScreen(Title2, ColorState, TransparencyState, RainbowState, UseAlpha)
local Config = Internal.RootConfig
local Height = RowHeight(Config)
local Parts = Internal.WindowFrame(Title2, 380, { Triangle = false, MaxHeight = Internal.MaxWindowHeight(40) })
local Body = Parts.Body

local H, S, V = ColorState.value:ToHSV()
local Refreshing = false
local Controls = {}

local Display = Internal.BuildQuad(Body, Height)
Display.Size = UDim2.new(1, 0, 0, Height)
Display.LayoutOrder = 1

local Brightness = Widgets.Button({ Name = "Brightness", Size = UDim2.new(1, 0, 0, 110), BackgroundTransparency = 0, LayoutOrder = 2, Parent = Body })
local White = Widgets.Frame({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1), Parent = Brightness })
Widgets.New("UIGradient", { Transparency = NumberSequence.new(0, 1), Parent = White })
local Black = Widgets.Frame({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 2, Parent = Brightness })
Widgets.New("UIGradient", { Transparency = NumberSequence.new(1, 0), Rotation = 90, Parent = Black })
local Cursor = Widgets.Frame({
AnchorPoint = Vector2.new(0.5, 0.5),
Size = UDim2.fromOffset(8, 8),
BackgroundTransparency = 1,
ZIndex = 3,
Parent = Brightness,
})
Widgets.New("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Cursor })
Widgets.New("UIStroke", { Thickness = 2, Color = Color3.new(1, 1, 1), Parent = Cursor })

local Hue = Widgets.Button({ Name = "Hue", Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = 3, Parent = Body })
Widgets.New("UIGradient", { Color = Huesequence, Parent = Hue })
local HueCursor = Widgets.Frame({
AnchorPoint = Vector2.new(0.5, 0.5),
Size = UDim2.new(0, 3, 1, 4),
BackgroundTransparency = 0,
BackgroundColor3 = Color3.new(1, 1, 1),
ZIndex = 2,
Parent = Hue,
})
Widgets.New("UIStroke", { Thickness = 1, Color = Color3.new(0, 0, 0), Parent = HueCursor })

local function Refresh()
local Color = ColorState.value

if Color3.fromHSV(H, S, V) ~= Color then
local Nh, Ns, Nv = Color:ToHSV()
if Nv > 0.001 then
S = Ns
if Ns > 0.001 then
H = Nh
end
end
V = Nv
end
local Transparency = if TransparencyState then TransparencyState.value else 0
Display.BackgroundColor3 = Color
Display.BackgroundTransparency = Transparency
Brightness.BackgroundColor3 = Color3.fromHSV(H, 1, 1)
Cursor.Position = UDim2.fromScale(S, 1 - V)
HueCursor.Position = UDim2.fromScale(H, 0.5)
Refreshing = true
Controls.R.update(math.round(Color.R * 255))
Controls.G.update(math.round(Color.G * 255))
Controls.B.update(math.round(Color.B * 255))
if Controls.A then
Controls.A.update(math.round((1 - Transparency) * 255))
end
if not Controls.Hex.TextBox:IsFocused() then
Controls.Hex.TextBox.Text = Widgets.ColorToHex(Color)
end
if Controls.Rainbow then
Controls.Rainbow.update(RainbowState.value == true)
end
Refreshing = false
end

local function SetHSV()
ColorState:set(Color3.fromHSV(H, S, V))
Refresh()
end

local function DragArea(Area, OnPointer)
Area.InputBegan:Connect(function(Input)
if not Widgets.IsClick(Input) then
return
end
OnPointer(Widgets.Pointer(Input))
Widgets.BeginDrag(Input, function(Delta, Position)
OnPointer(Position)
end)
end)
end
DragArea(Brightness, function(Pointer)
local Relative = (Pointer - Brightness.AbsolutePosition) / Brightness.AbsoluteSize
S = math.clamp(Relative.X, 0, 1)
V = 1 - math.clamp(Relative.Y, 0, 1)
SetHSV()
end)
DragArea(Hue, function(Pointer)
H = math.clamp((Pointer.X - Hue.AbsolutePosition.X) / Hue.AbsoluteSize.X, 0, 0.999)
SetHSV()
end)

local Channels = { "R", "G", "B" }
if UseAlpha and TransparencyState then
table.insert(Channels, "A")
end
for Index, Channel in Channels do
local v, Content = ScreenLine(Body, Channel .. ":", 28, 3 + Index)
Controls[Channel] = Internal.BuildSliderEdit(Content, {
size = UDim2.fromScale(1, 1),
min = 0,
max = 255,
increment = 1,
decimals = 0,
OnChange = function(Value3)
if Refreshing then
return
end
if Channel == "A" then
TransparencyState:set(1 - Value3 / 255)
else
local Color = ColorState.value
local R, G, B = math.round(Color.R * 255), math.round(Color.G * 255), math.round(Color.B * 255)
if Channel == "R" then
R = Value3
elseif Channel == "G" then
G = Value3
else
B = Value3
end
ColorState:set(Color3.fromRGB(R, G, B))
end
Refresh()
end,
})
end

local v, HexContent = ScreenLine(Body, "Hex:", 48, 8)
Controls.Hex = Internal.BuildTextBox(HexContent, {
size = UDim2.fromScale(1, 1),
OnSubmit = function(Text2)
local Ok, Color = pcall(Color3.fromHex, Text2)
if Ok and Color then
ColorState:set(Color)
end
Refresh()
end,
})

if RainbowState then
local RainbowLine = Widgets.Frame({ Name = "Rainbow", Size = UDim2.new(1, 0, 0, Height), LayoutOrder = 9, Parent = Body })
Widgets.Label({ Size = UDim2.new(1, -Height, 1, 0), Text = "Rainbow: ", TextXAlignment = Enum.TextXAlignment.Left, Parent = RainbowLine })
Controls.Rainbow = Internal.BuildCheckbox(RainbowLine, function()
RainbowState:set(not RainbowState.value)
Refresh()
end)
Controls.Rainbow.Instance.AnchorPoint = Vector2.new(1, 0)
Controls.Rainbow.Instance.Position = UDim2.fromScale(1, 0)
end

local Bottom = Widgets.Frame({ Name = "Bottom", Size = UDim2.new(1, 0, 0, Height), LayoutOrder = 10, Parent = Body })
local Back = Internal.BuildButton(Bottom, "Back", function()
Internal.PopScreen()
end)
Back.Instance.Size = UDim2.new(1, -(Height + 4), 1, 0)
local Reset2 = Internal.BuildButton(Bottom, "Reset", function()
ColorState:reset()
if TransparencyState then
TransparencyState:reset()
end
if RainbowState then
RainbowState:reset()
end
Refresh()
end, { width = Height, tooltip = "Reset" })
Reset2.Instance.AnchorPoint = Vector2.new(1, 0)
Reset2.Instance.Position = UDim2.fromScale(1, 0)
Reset2.Label.Font = Enum.Font.GothamBold
Internal.Themed[Reset2.Label].Font = nil

Refresh()
local Disconnects = {
ColorState:OnChange(Refresh),
}
if TransparencyState then
table.insert(Disconnects, TransparencyState:OnChange(Refresh))
end
Internal.PushScreen(Parts.Window, function()
for v, Disconnect in Disconnects do
Disconnect()
end
Parts.Window:Destroy()
end)
end

Internal.WidgetConstructor("ColorPicker", {
HasState = true,
HasChildren = false,
Args = { Text = 1, UseAlpha = 2, Tooltip = 3 },
Events = {
ColorChanged = Events.tick("lastColorChangedTick"),
},
Generate = function(Widget)
local Config = Widget.Config
local Height = RowHeight(Config)
local Row2 = Internal.SettingRow(Widget, { InlineWidth = Height * 2 + 6 })
local Layout = Widgets.UIListLayout(Row2.Content, Enum.FillDirection.Horizontal, 4)
Layout.VerticalAlignment = Enum.VerticalAlignment.Center
Widget._quad = Internal.BuildQuad(Row2.Content, Height - 6)
local Edit = Internal.BuildButton(Row2.Content, "Edit", function()
local State = Widget.state
Internal.OpenColorScreen(Widget.arguments.Text or "Color", State.color, State.transparency, State.rainbow, Widget.arguments.UseAlpha == true)
end, { width = 38, tooltip = "Edit" })
Edit.Label.Font = Enum.Font.GothamBold
Internal.Themed[Edit.Label].Font = nil
Edit.Instance.LayoutOrder = 2
return Row2.Instance
end,
Update = function(Widget)
Widget._row.SetLabel(Widget.arguments.Text)
end,
GenerateState = function(Widget)
Internal.DefaultStates(Widget, { color = Color3.new(1, 1, 1), transparency = 0, rainbow = false })
Internal.RainbowPairs[Widget.state.color] = Widget.state.rainbow
end,
UpdateState = function(Widget)
local Color = Widget.state.color.value
if Widget._lastColor ~= nil and Widget._lastColor ~= Color then
MarkChanged(Widget, "lastColorChangedTick")
end
Widget._lastColor = Color
Widget._quad.BackgroundColor3 = Color
Widget._quad.BackgroundTransparency = if Widget.arguments.UseAlpha then Widget.state.transparency.value else 0
end,
Discard = Internal.DiscardRow,
ConfigPaths = function(Widget)
local Scope = Internal.ScopeOf(Widget)
local Text2 = Widget.arguments.Text
if Scope == nil or Text2 == nil then
return nil
end
local Path = Scope .. "." .. Text2
return { color = Path, transparency = Path .. ".@Alpha", rainbow = Path .. ".@Rainbow" }
end,
})

function Internal.OpenListScreen(Title2, Options2, SelectedState)
local Config = Internal.RootConfig
local Height = RowHeight(Config)
local Parts = Internal.WindowFrame(Title2, 560, { Triangle = false, MaxHeight = Internal.MaxWindowHeight(40) })
local Body = Parts.Body
local Filter = ""

local FilterBox = Internal.BuildTextBox(Body, { placeholder = "Search...", LayoutOrder = 1 })

local Columns = Widgets.Frame({ Name = "Columns", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = Body })
local function Column2(Position)
local Column = Widgets.New("ScrollingFrame", {
Position = Position,
Size = UDim2.new(0.5, -4, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
AutomaticCanvasSize = Enum.AutomaticSize.Y,
CanvasSize = UDim2.new(),
ScrollBarThickness = 3,
BackgroundTransparency = 1,
BorderSizePixel = 0,
ElasticBehavior = Enum.ElasticBehavior.Never,
Parent = Columns,
})
Widgets.New("UISizeConstraint", { MaxSize = Vector2.new(math.huge, Internal.MaxWindowHeight(200)), Parent = Column })
Widgets.UIListLayout(Column, Enum.FillDirection.Vertical, 2)
return Column
end
local Available = Column2(UDim2.new())
local Selected = Column2(UDim2.new(0.5, 4, 0, 0))
local Divider = Widgets.Frame({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundTransparency = 0, Parent = Columns })
Internal.Theme(Divider, { BackgroundColor3 = "SeparatorCenterColor", BackgroundTransparency = "SeparatorEdgesTransparency" })

local function Rebuild()
for v, Column2 in { Available, Selected } do
for v, Child in Column2:GetChildren() do
if Child:IsA("GuiObject") then
Child:Destroy()
end
end
end
local SelectedSet = {}
for v, Value3 in SelectedState.value do
SelectedSet[Value3] = true
end
local LowerFilter = string.lower(Filter)
for Index, Option in Options2 do
local Name = tostring(Option)
if LowerFilter == "" or string.find(string.lower(Name), LowerFilter, 1, true) then
local IsSelected = SelectedSet[Option] == true
local Line = Widgets.Frame({ Size = UDim2.new(1, -6, 0, Height), LayoutOrder = Index, Parent = if IsSelected then Selected else Available })
Widgets.Label({ Size = UDim2.new(1, -Height, 1, 0), Text = Name, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = Line })
local Button2 = Internal.BuildPlusMinus(Line, if IsSelected then "Minus" else "Plus", function()
local NewSelection = {}
for v, Value3 in SelectedState.value do
if Value3 ~= Option then
table.insert(NewSelection, Value3)
end
end
if not IsSelected then
table.insert(NewSelection, Option)
end
SelectedState:set(NewSelection)
end)
Button2.AnchorPoint = Vector2.new(1, 0)
Button2.Position = UDim2.fromScale(1, 0)
end
end
end

FilterBox.TextBox:GetPropertyChangedSignal("Text"):Connect(function()
Filter = FilterBox.TextBox.Text
Rebuild()
end)

local Back = Internal.BuildButton(Body, "Back", function()
Internal.PopScreen()
end, { LayoutOrder = 3 })
Back.Instance.LayoutOrder = 3

Rebuild()
local Disconnect = SelectedState:OnChange(Rebuild)
Internal.PushScreen(Parts.Window, function()
Disconnect()
Parts.Window:Destroy()
end)
end

Internal.WidgetConstructor("List", {
HasState = true,
HasChildren = false,
Args = { Text = 1, Options = 2, Tooltip = 3 },
Events = {
SelectionChanged = Events.tick("lastSelectionChangedTick"),
},
Generate = function(Widget)
local Row2 = Internal.SettingRow(Widget, { InlineWidth = 150 })
local Layout = Widgets.UIListLayout(Row2.Content, Enum.FillDirection.Horizontal, 6)
Layout.VerticalAlignment = Enum.VerticalAlignment.Center
Internal.BuildButton(Row2.Content, "Select", function()
Internal.OpenListScreen(Widget.arguments.Text or "Select", Widget.arguments.Options or {}, Widget.state.selected)
end, { inline = true })
local Count = Widgets.Label({ Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, Parent = Row2.Content })
Internal.Theme(Count, { TextColor3 = "TextSecondaryColor" })
Widget._count = Count
return Row2.Instance
end,
Update = function(Widget)
Widget._row.SetLabel(Widget.arguments.Text)
end,
GenerateState = function(Widget)
Internal.DefaultStates(Widget, { selected = {} })
end,
UpdateState = function(Widget)
local Selected2 = Widget.state.selected.value
if Widget._lastSelected ~= nil and Widget._lastSelected ~= Selected2 then
MarkChanged(Widget, "lastSelectionChangedTick")
end
Widget._lastSelected = Selected2
Widget._count.Text = `{#Selected2} selected`
end,
Discard = Internal.DiscardRow,
ConfigPaths = SettingConfigPaths("selected"),
})

function Meteor.IsSelected(State, Value3)
return table.find(State.value, Value3) ~= nil
end

Internal.CreateCounter = 0
Internal.ModulesVersion = 0
Internal.FavoritesDirty = true
Internal.AutoPlaceDirty = false

local function NextCreateOrder()
Internal.CreateCounter += 1
return Internal.CreateCounter
end

function Internal.ScopeOf(Widget)
local Groups = nil
local Parent = Widget.ParentWidget
while Parent ~= nil do
if Parent.type == "Group" and Parent.arguments.Text then
Groups = if Groups then Parent.arguments.Text .. "." .. Groups else Parent.arguments.Text
elseif Parent.type == "Module" then
return if Groups then Parent._title .. "." .. Groups else Parent._title
elseif Parent.type == "Window" then
return if Groups then Parent.arguments.Title .. "." .. Groups else Parent.arguments.Title
end
Parent = Parent.ParentWidget
end
return nil
end

local function WindowConfigPaths(Widget)
local Title2 = Widget._windowId
if Title2 == nil then
return nil
end
return {
position = "@Window." .. Title2 .. ".Position",
IsOpened = "@Window." .. Title2 .. ".Expanded",
}
end

local function ClampWindow(Widget, Position)
local Scale = Widgets.Scale()
local Gui2 = Internal.Layers.Gui
local GuiSize = Gui2.AbsoluteSize / Scale
if GuiSize.X <= 0 then
local Camera = workspace.CurrentCamera
GuiSize = (if Camera then Camera.ViewportSize else Vector2.new(1280, 720)) / Scale
end
local Width = Widget._width or 150
local HeaderHeight = Widget._parts.HeaderHeight
return Vector2.new(math.clamp(Position.X, 0, math.max(0, GuiSize.X - Width)), math.clamp(Position.Y, 0, math.max(0, GuiSize.Y - HeaderHeight)))
end

local function ApplyWindowPosition(Widget)
local Window = Widget._parts.Window
if Widget._centered and Widget.state.position.value == nil then
Window.AnchorPoint = Vector2.new(0.5, 0.5)
Window.Position = UDim2.fromScale(0.5, 0.5)
return
end
Window.AnchorPoint = Vector2.new(0, 0)
local Position = Widget.state.position.value or Widget._position
if Position then
Position = ClampWindow(Widget, Position)
Widget._position = Position
Window.Position = UDim2.fromOffset(Position.X, Position.Y)
end
end

local function ApplyWindowExpanded(Widget, Animate)
local Expanded = Widget.state.IsOpened.value ~= false
local Parts = Widget._parts
Parts.Body.Visible = Expanded

local Rotation = if Expanded then 90 else 0
if Animate then
Widgets.Tween(Parts.Triangle, 1 / 14, { Rotation = Rotation }, Enum.EasingStyle.Linear)
else
Parts.Triangle.Rotation = Rotation
end
if Widget._lastExpanded ~= nil and Widget._lastExpanded ~= Expanded then
MarkChanged(Widget, if Expanded then "lastOpenedTick" else "lastClosedTick")
end
Widget._lastExpanded = Expanded
end

local function SetupWindowBehaviour(Widget)
local Parts = Widget._parts
local Header = Parts.Header
local function Toggle()
local State = Widget.state.IsOpened
State:set(State.value == false)
end
Widgets.Connect(Widget, Header.InputBegan, function(Input)
if Input.UserInputType == Enum.UserInputType.MouseButton2 then
Toggle()
return
end
if not Widgets.IsClick(Input) then
return
end
Parts.Window.ZIndex = Internal.NextZ()
local Absolute = Parts.Window.AbsolutePosition
local Start = Widgets.ToLocal(Absolute)
local Dragged = false
Widgets.BeginDrag(Input, function(Delta2)
if Widget._centered or Widget.LastCycleTick == -1 then
return
end
if Delta2.Magnitude > 3 then
Dragged = true
end
if Dragged then
local Position = ClampWindow(Widget, Start + Delta2 / Widgets.Scale())
Widget._position = Position
Parts.Window.AnchorPoint = Vector2.new(0, 0)
Parts.Window.Position = UDim2.fromOffset(Position.X, Position.Y)
end
end, function()
if Widget.LastCycleTick == -1 then
return
end
if Dragged then
Widget.state.position:set(Widget._position)
else
Toggle()
end
end)
end)
end

local function WindowGenerateState(Widget)
Internal.DefaultStates(Widget, { IsOpened = true, position = Widget.arguments.Position or false })

if Widget.state.position.value == false then
Widget.state.position.value = nil
Widget.state.position.default = nil
end
end

local function WindowUpdateState(Widget)
if Widget.state.position.value == nil and not Widget._centered then
Internal.AutoPlaceDirty = true
end
ApplyWindowPosition(Widget)
ApplyWindowExpanded(Widget, Widget._lastExpanded ~= nil)
end

local function WindowDiscard(Widget)
Widget._parts.Window:Destroy()
Internal.DirtyWindows[Widget] = nil
end

local WindowEvents = {
opened = Events.tick("lastOpenedTick"),
closed = Events.tick("lastClosedTick"),
hovered = Events.hover(function(Widget)
return Widget._parts.Window
end),
}

Internal.WidgetConstructor("Window", {
HasState = true,
HasChildren = true,
Args = { Title = 1, Width = 2, Position = 3, Icon = 4, Centered = 5, MaxHeight = 6, NoPadding = 7, Padding = 8 },
Events = WindowEvents,
Generate = function(Widget)
local Arguments = Widget.arguments
local Config = Widget.Config
local NoPadding = Arguments.NoPadding
if NoPadding == nil then
NoPadding = Arguments.Width == nil and not Arguments.Centered
end
Widget._noPadding = NoPadding
Widget._centered = Arguments.Centered == true
Widget._width = Arguments.Width or Config.CategoryMinWidth
Widget._rowWidths = {}
Widget._windowId = Arguments.Title
Widget._createOrder = NextCreateOrder()
Widget._isWindow = true
local Parts = Internal.WindowFrame(Arguments.Title or "", Widget._width, {
Padding = if NoPadding then 0 else Arguments.Padding,
Spacing = if NoPadding then 0 else nil,
ScrollBar = not NoPadding,
Icon = Arguments.Icon,
MaxHeight = Arguments.MaxHeight or Internal.MaxWindowHeight(if Widget._centered then 60 else 80),
})
Widget._parts = Parts
Parts.Window.ZIndex = Internal.NextZ()
SetupWindowBehaviour(Widget)
return Parts.Window
end,
Update = function(Widget)
local Arguments = Widget.arguments
local Config = Internal.RootConfig
local Parts = Widget._parts
Parts.Title.Text = Arguments.Title or ""
local ShowIcon = Config.CategoryIcons and Arguments.Icon ~= nil and Arguments.Icon ~= ""
Parts.Icon.Text = Arguments.Icon or ""
Parts.Icon.Visible = ShowIcon
if Arguments.Width then
Widget._width = Arguments.Width
Parts.Window.Size = UDim2.fromOffset(Arguments.Width, 0)
else
Internal.DirtyWindows[Widget] = true
end
if Arguments.MaxHeight then
Parts.SizeConstraint.MaxSize = Vector2.new(math.huge, Arguments.MaxHeight)
end
end,
GenerateState = WindowGenerateState,
UpdateState = WindowUpdateState,
ChildAdded = function(Widget)
return Widget._parts.Body
end,
Discard = WindowDiscard,
ConfigPaths = WindowConfigPaths,
})

table.insert(Internal.PostCycleCallbacks, function()
local Scale = Widgets.Scale()
for Widget in Internal.DirtyWindows do
Internal.DirtyWindows[Widget] = nil
if Widget.LastCycleTick ~= -1 and Widget.arguments.Width == nil then
local Config = Internal.RootConfig
local Width = Config.CategoryMinWidth
for v, RowWidth in Widget._rowWidths do
Width = math.max(Width, RowWidth)
end
if Widget._parts.Icon.Visible then
Width += Widget._parts.HeaderHeight
end
Width += Widget._parts.HeaderHeight
if Width ~= Widget._width or Widget._parts.Window.Size.X.Offset ~= Width then
Widget._width = Width
Widget._parts.Window.Size = UDim2.fromOffset(Width, 0)
Internal.AutoPlaceDirty = true
end
end
end

if not Internal.AutoPlaceDirty then
return
end
Internal.AutoPlaceDirty = false
local Groups = {}
for v, Widget in Internal.VDOM do
if Widget._isWindow and not Widget._centered and Widget.LastCycleTick ~= -1 then
local Parent = Widget._parts.Window.Parent
if Parent then
Groups[Parent] = Groups[Parent] or {}
table.insert(Groups[Parent], Widget)
end
end
end
local GuiSize = Internal.Layers.Gui.AbsoluteSize / Scale
if GuiSize.X <= 0 then
local Camera = workspace.CurrentCamera
GuiSize = (if Camera then Camera.ViewportSize else Vector2.new(1280, 720)) / Scale
end
local TopBarHeight = math.max(Internal.Layers.TopBar.AbsoluteSize.Y / Scale, RowHeight(Internal.RootConfig))
for v, List in Groups do
table.sort(List, function(A, B)
return A._createOrder < B._createOrder
end)
local Pad = 4
local X, Y = Pad, TopBarHeight + Pad
for v, Widget in List do
local Width = Widget._width or 150
if Widget.state.position.value == nil then
Widget._position = Vector2.new(X, Y)
Widget._parts.Window.Position = UDim2.fromOffset(X, Y)
end
X += Width + Pad
end
local Parent = List[1] and List[1]._parts.Window.Parent
if Parent and Parent:IsA("ScrollingFrame") then
Parent.CanvasSize = UDim2.fromOffset(math.max(GuiSize.X, X), 0)
end
end
end)

Internal.WidgetConstructor("Tab", {
HasState = true,
HasChildren = true,
Args = { Text = 1 },
Events = {
selected = Events.tick("lastSelectedTick"),
unselected = Events.tick("lastUnselectedTick"),
IsSelected = {
Init = function() end,
Get = function(Widget)
return Internal.SelectedTab.value == Widget.arguments.Text
end,
},
},
Generate = function(Widget)
local Config = Widget.Config
Widget._createOrder = NextCreateOrder()
local Page = Widgets.New("ScrollingFrame", {
Name = "Tab", Size = UDim2.fromScale(1, 1), Visible = false,
BackgroundTransparency = 1, BorderSizePixel = 0,
ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 6,
CanvasSize = UDim2.new(0, 0, 0, 0),
})
local Loose = Widgets.Frame({
Name = "Loose",
AnchorPoint = Vector2.new(0, 1),
Position = UDim2.new(0, 4, 1, -4),
Size = UDim2.fromOffset(0, 0),
AutomaticSize = Enum.AutomaticSize.XY,
Parent = Page,
})
Widgets.UIListLayout(Loose, Enum.FillDirection.Vertical, 2)
Widget._loose = Loose

local Pad = Config.Pad + 2
local Button = Widgets.Button({
Name = "TabButton",
Size = UDim2.fromOffset(0, Config.TextSize + Pad * 2),
AutomaticSize = Enum.AutomaticSize.X,
BackgroundTransparency = 0,
LayoutOrder = Widget._createOrder,
Parent = Internal.Layers.TopBar,
})
Internal.Theme(Button, { BackgroundColor3 = "BackgroundColor", BackgroundTransparency = "BackgroundTransparency" })
Widgets.UIPadding(Button, Pad, Pad, 0, 0)
local Label = Widgets.Label({ Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, Parent = Button })
Widget._tabButton = Button
Widget._tabLabel = Label
local Hovered, Pressed = false, false
local function Paint()
local C = Internal.RootConfig
local Selected2 = Internal.SelectedTab.value == Widget.arguments.Text
Button.BackgroundColor3 = if Pressed or Selected2 then C.BackgroundPressedColor elseif Hovered then C.BackgroundHoveredColor else C.BackgroundColor
end
Widget._paint = Paint
Widgets.Pressable(Widget, Button, function(IsPressed, IsHovered)
Pressed, Hovered = IsPressed, IsHovered
Paint()
end)
Widgets.Connect(Widget, Button.MouseButton1Click, function()
Internal.ClosePopup()
Internal.SelectedTab:set(Widget.arguments.Text)
end)
return Page
end,
Update = function(Widget)
Widget._tabLabel.Text = Widget.arguments.Text or ""
end,
GenerateState = function(Widget)
local SelectedTab = Internal.SelectedTab
Widget.state.selected = SelectedTab
SelectedTab.ConnectedWidgets[Widget.ID] = Widget
Internal.Tabs[Widget.ID] = Widget
if SelectedTab.value == nil then
SelectedTab.value = Widget.arguments.Text
end
end,
UpdateState = function(Widget)
local Selected2 = Internal.SelectedTab.value == Widget.arguments.Text
if Widget._lastSelected ~= nil and Widget._lastSelected ~= Selected2 then
MarkChanged(Widget, if Selected2 then "lastSelectedTick" else "lastUnselectedTick")
end
Widget._lastSelected = Selected2
Widget.Instance.Visible = Selected2
Widget._paint()
end,
ChildAdded = function(Widget, ChildWidget)
local ChildType = ChildWidget.type
if ChildType == "Window" or ChildType == "SearchWindow" or ChildType == "FavoritesWindow" then
return Widget.Instance
end
return Widget._loose
end,
Discard = function(Widget)
Internal.Tabs[Widget.ID] = nil
Widget._tabButton:Destroy()
Widget.Instance:Destroy()
if Internal.SelectedTab.value == Widget.arguments.Text then

local First = nil
for v, Tab in Internal.Tabs do
if First == nil or Tab._createOrder < First._createOrder then
First = Tab
end
end
Internal.SelectedTab.value = if First then First.arguments.Text else nil
if First then
Internal.SelectedTab:set(First.arguments.Text, true)
end
end
end,
})

function Meteor.SelectTab(Name)
Internal.SelectedTab:set(Name)
end

function Internal.BuildModuleRow(ModuleWidget2, Parent)
local Config = Internal.Config
local Height = RowHeight(Config)
local Pad = Config.Pad
local Row = Widgets.Button({ Name = "Module", Size = UDim2.new(1, 0, 0, Height), Parent = Parent })
local Background = Widgets.Frame({ Name = "Background", Size = UDim2.fromScale(0, 1), BackgroundTransparency = 0, ZIndex = 1, Parent = Row })
Internal.Theme(Background, { BackgroundColor3 = "ModuleBackgroundColor" })
local Strip = Widgets.Frame({
Name = "Strip",
AnchorPoint = Vector2.new(0, 1),
Position = UDim2.fromScale(0, 1),
Size = UDim2.new(0, 2, 0, 0),
BackgroundTransparency = 0,
ZIndex = 2,
Parent = Row,
})
Internal.Theme(Strip, { BackgroundColor3 = "AccentColor" })
local Title = Widgets.Label({
Name = "Title",
Position = UDim2.fromOffset(Pad, 0),
Size = UDim2.new(1, -Pad * 2, 1, 0),
Text = ModuleWidget2._title,
TextXAlignment = Enum.TextXAlignment[Config.ModuleAlignment] or Enum.TextXAlignment.Center,
TextTruncate = Enum.TextTruncate.AtEnd,
ZIndex = 3,
Parent = Row,
})

local Row2 = { Instance = Row, Title = Title }
local Hovered = false
local LastBackground, LastStrip = nil, nil

function Row2.refresh(Animate)
local Active = ModuleWidget2.state ~= nil and ModuleWidget2.state.IsEnabled ~= nil and ModuleWidget2.state.IsEnabled.value == true
local BackgroundTarget = if Active or Hovered then 1 else 0
local StripTarget = if Active then 1 else 0
if BackgroundTarget ~= LastBackground then
if Animate and LastBackground ~= nil then
Widgets.Tween(Background, 0.25, { Size = UDim2.fromScale(BackgroundTarget, 1) }, Enum.EasingStyle.Linear)
else
Background.Size = UDim2.fromScale(BackgroundTarget, 1)
end
LastBackground = BackgroundTarget
end
if StripTarget ~= LastStrip then
if Animate and LastStrip ~= nil then
Widgets.Tween(Strip, 1 / 6, { Size = UDim2.new(0, 2, StripTarget, 0) }, Enum.EasingStyle.Linear)
else
Strip.Size = UDim2.new(0, 2, StripTarget, 0)
end
LastStrip = StripTarget
end
end

function Row2.destroy()
local Index = table.find(ModuleWidget2._rows, Row2)
if Index then
table.remove(ModuleWidget2._rows, Index)
end
Row:Destroy()
end

Row.MouseEnter:Connect(function()
Hovered = true
Row2.refresh(true)
end)
Row.MouseLeave:Connect(function()
Hovered = false
Row2.refresh(true)
end)
local SuppressClick = false
Row.MouseButton1Click:Connect(function()
if SuppressClick then
SuppressClick = false
return
end
if ModuleWidget2.LastCycleTick ~= -1 then
Internal.ToggleModule(ModuleWidget2, false)
end
end)
Row.MouseButton2Click:Connect(function()
Internal.OpenModuleScreen(ModuleWidget2)
end)
Row.TouchLongPress:Connect(function(Positions, State)
if State == Enum.UserInputState.Begin then
SuppressClick = true
Internal.OpenModuleScreen(ModuleWidget2)
end
end)
Widgets.Tooltip(nil, Row, function()
return ModuleWidget2.arguments.Description
end)

table.insert(ModuleWidget2._rows, Row2)
Row2.refresh(false)
return Row2
end

function Internal.ToggleModule(ModuleWidget2, FromKeybind)
local State = ModuleWidget2.state.IsEnabled
State:set(not State.value)
if FromKeybind and ModuleWidget2.state.ChatFeedback.value and Internal.RootConfig.ChatFeedback then
local OnOff = if State.value then `<font color="#55FF55">on</font>` else `<font color="#FF5555">off</font>`
Meteor.ChatInfo(`Toggled <font color="#FFFFFF">{ModuleWidget2._title}</font> {OnOff}.`)
end
end

function Internal.OpenModuleScreen(ModuleWidget2)
if ModuleWidget2.LastCycleTick == -1 or ModuleWidget2._screenOpen then
return
end
local Config = Internal.RootConfig
local Parts = ModuleWidget2._screenParts
if Parts == nil then
Parts = Internal.WindowFrame(ModuleWidget2._title, Config.ModuleScreenWidth, {
Triangle = false,
MaxHeight = Internal.MaxWindowHeight(40),
})

local Star = Widgets.Button({
Name = "Favorite",
Size = UDim2.new(0, Parts.HeaderHeight, 1, 0),
Text = "*",
Font = Enum.Font.GothamBold,
TextSize = Config.TitleTextSize + 3,
Parent = Parts.Header,
})
Star.MouseButton1Click:Connect(function()
local State = ModuleWidget2.state.IsFavorite
State:set(not State.value)
end)
Widgets.Tooltip(nil, Star, function()
return "Favorite"
end)
ModuleWidget2._star = Star

local Close = Widgets.Button({
Name = "Close",
AnchorPoint = Vector2.new(1, 0),
Position = UDim2.fromScale(1, 0),
Size = UDim2.new(0, Parts.HeaderHeight, 1, 0),
Text = "X",
Font = Enum.Font.GothamBold,
TextSize = Config.TextSize,
Parent = Parts.Header,
})
Internal.Theme(Close, { TextColor3 = "TitleTextColor" })
Close.MouseButton1Click:Connect(function()
Internal.PopScreen()
end)

local Description = Widgets.Label({
Name = "Description",
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
Text = ModuleWidget2.arguments.Description or "",
TextWrapped = true,
TextXAlignment = Enum.TextXAlignment.Left,
LayoutOrder = 1,
Parent = Parts.Body,
})
ModuleWidget2._description = Description
ModuleWidget2._screenParts = Parts
end
ModuleWidget2._settings.Parent = Parts.Body
Internal.RefreshModuleStar(ModuleWidget2)
ModuleWidget2._screenOpen = true
MarkChanged(ModuleWidget2, "lastOpenedTick")
Internal.PushScreen(Parts.Window, function()
ModuleWidget2._screenOpen = false
if ModuleWidget2._inlineSettings then ModuleWidget2._settings.Parent = ModuleWidget2._inlineSettings end
MarkChanged(ModuleWidget2, "lastClosedTick")
end)
end

function Internal.RefreshModuleStar(ModuleWidget2)
local Star = ModuleWidget2._star
if Star then
local Favorite = ModuleWidget2.state.IsFavorite.value == true
Star.TextColor3 = if Favorite then Internal.RootConfig.FavoriteColor else Internal.RootConfig.TitleTextColor
Star.TextTransparency = if Favorite then 0 else 0.4
end
end

local function ReportModuleWidth(Widget)
local Window2 = Widgets.FindAncestor(Widget, { Window = true })
if Window2 then
local Config = Internal.RootConfig
Window2._rowWidths[Widget.ID] = Widgets.TextWidth(Widget._title) + Config.Pad * 2 + 8
Internal.DirtyWindows[Window2] = true
end
Widget._window = Window2
end

Internal.WidgetConstructor("Module", {
HasState = true,
HasChildren = true,
Args = { Text = 1, Description = 2, Info = 3 },
Events = {
enabled = Events.tick("lastEnabledTick"),
disabled = Events.tick("lastDisabledTick"),
toggled = Events.tick("lastToggledTick"),
opened = Events.tick("lastOpenedTick"),
closed = Events.tick("lastClosedTick"),
IsScreenOpen = {
Init = function() end,
Get = function(Widget)
return Widget._screenOpen == true
end,
},
IsActive = {
Init = function() end,
Get = function(Widget)
return Widget.state.IsEnabled.value == true
end,
},
},
Generate = function(Widget)
local Config = Widget.Config
Widget._title = Widgets.NameToTitle(Widget.arguments.Text or "Module")
Widget._rows = {}
Widget._settingTitles = {}
Widget._createOrder = NextCreateOrder()
local Row2 = Internal.BuildModuleRow(Widget, nil)
Widget._mainRow = Row2
local Inline = Meteor.Options and Meteor.Options.InlineModuleSettings ~= false
local Holder2
if Inline then
Holder2 = Widgets.Frame({ Name = "ModuleWithSettings", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
Widgets.UIListLayout(Holder2, Enum.FillDirection.Vertical, 0)
Row2.Instance.LayoutOrder = 1
Row2.Instance.Parent = Holder2
end
local Settings = Widgets.Frame({
Name = "Settings",
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
LayoutOrder = 3,
})
Widgets.UIListLayout(Settings, Enum.FillDirection.Vertical, Config.Spacing)
Widget._settings = Settings
Widget._inlineSettings = Holder2
if Holder2 then
Settings.LayoutOrder = 2
Settings.Parent = Holder2
end
Internal.Modules[Widget.ID] = Widget
Internal.ModulesVersion += 1
Internal.FavoritesDirty = true
return Holder2 or Row2.Instance
end,
Update = function(Widget)
local Arguments = Widget.arguments
local Title2 = Widgets.NameToTitle(Arguments.Text or "Module")
if Title2 ~= Widget._title then
Widget._title = Title2
Internal.ModulesVersion += 1
end
for v, Row2 in Widget._rows do
Row2.Title.Text = Title2
end
local Parts = Widget._screenParts
if Parts then
Parts.Title.Text = Title2
Widget._description.Text = Arguments.Description or ""
end
ReportModuleWidth(Widget)
end,
GenerateState = function(Widget)
Internal.DefaultStates(Widget, {
IsEnabled = false,
keybind = Enum.KeyCode.Unknown,
ToggleOnRelease = false,
ChatFeedback = true,
IsFavorite = false,
})
end,
UpdateState = function(Widget)
local Enabled = Widget.state.IsEnabled.value == true
if Widget._lastEnabled ~= nil and Widget._lastEnabled ~= Enabled then
MarkChanged(Widget, if Enabled then "lastEnabledTick" else "lastDisabledTick")
MarkChanged(Widget, "lastToggledTick")
end
local Animate = Widget._lastEnabled ~= nil
Widget._lastEnabled = Enabled
for v, Row2 in Widget._rows do
Row2.refresh(Animate)
end
local Favorite = Widget.state.IsFavorite.value == true
if Widget._lastFavorite ~= Favorite then
Widget._lastFavorite = Favorite
Internal.FavoritesDirty = true
Internal.RefreshModuleStar(Widget)
end
end,
ChildAdded = function(Widget)
return Widget._settings
end,
OnEnd = function(Widget)
if not Widget._screenOpen and not Widget._inlineSettings then
return
end
local State = Widget.state
Meteor.PushId(Widget.ID)
Internal.NoConfigDepth += 1
Meteor.Group({ "Bind" })
Meteor.Keybind({ "Bind" }, { key = State.keybind })
Meteor.Checkbox({ "Toggle on bind release" }, { IsChecked = State.ToggleOnRelease })
Meteor.Checkbox({ "Chat Feedback" }, { IsChecked = State.ChatFeedback })
Meteor.End()
Meteor.Separator()
Meteor.Checkbox({ "Active" }, { IsChecked = State.IsEnabled })
Meteor.SameLine({ 4, "Right" })
if Meteor.Button({ "Copy config", nil, nil, "Copy this module's settings" }).clicked() then
Internal.OpenTextScreen(`Copy {Widget._title}`, Meteor.ExportConfig(Widget._title), nil)
end
if Meteor.Button({ "Paste config", nil, nil, "Paste settings copied from this module" }).clicked() then
Internal.OpenTextScreen(`Paste {Widget._title}`, "", function(Text2)
return Meteor.ImportConfig(Text2, Widget._title)
end)
end
Meteor.End()
Internal.NoConfigDepth -= 1
Meteor.PopId()
end,
Discard = function(Widget)
Internal.Modules[Widget.ID] = nil
Internal.ModulesVersion += 1
Internal.FavoritesDirty = true
for Index = #Widget._rows, 1, -1 do
Widget._rows[Index].destroy()
end
local Window2 = Widget._window
if Window2 then
Window2._rowWidths[Widget.ID] = nil
Internal.DirtyWindows[Window2] = true
end
local Parts = Widget._screenParts
if Parts then
local Stack = Internal.ScreenStack
for Index, Entry in Stack do
if Entry.frame == Parts.Window then
if Index == #Stack then
Internal.PopScreen()
else
table.remove(Stack, Index)
end
break
end
end
Parts.Window:Destroy()
end
Widget._settings:Destroy()
if Widget._inlineSettings then Widget._inlineSettings:Destroy() end
end,
ConfigPaths = function(Widget)
local Title2 = Widget._title
return {
IsEnabled = Title2 .. ".@Active",
keybind = Title2 .. ".@Bind",
ToggleOnRelease = Title2 .. ".@ToggleOnBindRelease",
ChatFeedback = Title2 .. ".@ChatFeedback",
IsFavorite = Title2 .. ".@Favorite",
}
end,
})

function Meteor.GetModule(Name)
local Title2 = Widgets.NameToTitle(Name)
for v, ModuleWidget2 in Internal.Modules do
if ModuleWidget2._title == Title2 then
return ModuleWidget2
end
end
return nil
end

function Meteor.IsModuleActive(Name)
local ModuleWidget2 = Meteor.GetModule(Name)
return ModuleWidget2 ~= nil and ModuleWidget2.state.IsEnabled.value == true
end

function Meteor.ToggleModule(Name, Value3)
local ModuleWidget2 = Meteor.GetModule(Name)
if ModuleWidget2 == nil then
return
end
if Value3 == nil then
Internal.ToggleModule(ModuleWidget2, false)
else
ModuleWidget2.state.IsEnabled:set(Value3 == true)
end
end

function Meteor.GetActiveModules()
local Active = {}
for v, ModuleWidget2 in Internal.Modules do
if ModuleWidget2.state.IsEnabled.value then
table.insert(Active, ModuleWidget2)
end
end
table.sort(Active, function(A, B)
return A._title < B._title
end)
return Active
end

function Internal.OpenTextScreen(Title2, Text2, OnApply)
local Config = Internal.RootConfig
local Parts = Internal.WindowFrame(Title2, 460, { Triangle = false, MaxHeight = Internal.MaxWindowHeight(40) })
local Hint = Widgets.Label({
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
TextWrapped = true,
TextXAlignment = Enum.TextXAlignment.Left,
Text = if OnApply then "Paste a config below (Ctrl+V), then press Apply." else "Click the box, press Ctrl+A then Ctrl+C to copy.",
LayoutOrder = 1,
Parent = Parts.Body,
})
Internal.Theme(Hint, { TextColor3 = "TextSecondaryColor" })
local Box2 = Internal.BuildTextBox(Parts.Body, {
size = UDim2.new(1, 0, 0, 180),
text = Text2,
MultiLine = true,
LayoutOrder = 2,
})
Box2.TextBox.TextSize = Config.TextSize - 2
Internal.Themed[Box2.TextBox].TextSize = nil
local Bottom = Widgets.Frame({ Size = UDim2.new(1, 0, 0, RowHeight(Config)), LayoutOrder = 3, Parent = Parts.Body })
local Layout = Widgets.UIListLayout(Bottom, Enum.FillDirection.Horizontal, 4)
Layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
if OnApply then
Internal.BuildButton(Bottom, "Apply", function()
local Ok, Message = OnApply(Box2.TextBox.Text)
if Ok then
Meteor.Notify("Config", Message or "Config applied.", 3)
Internal.PopScreen()
else
Meteor.Notify("Config", Message or "That is not a valid config.", 4)
end
end, { inline = true })
end
Internal.BuildButton(Bottom, "Back", function()
Internal.PopScreen()
end, { inline = true })
Internal.PushScreen(Parts.Window, function()
Parts.Window:Destroy()
end)
end

local function ClearRows(Widget)
for v, Row2 in Widget._mirrorRows or {} do
Row2.destroy()
end
Widget._mirrorRows = {}
for v, Section2 in Widget._sections or {} do
Section2:Destroy()
end
Widget._sections = {}
end

local function MirrorSection(Widget, Title2, Modules, LayoutOrder)
local Section2
Section2 = Internal.BuildSection(Widget._results, Title2, true, function()
Section2.expanded = not Section2.expanded
Section2.SetExpanded(Section2.expanded, true)
end, LayoutOrder)
Section2.expanded = true
Section2.Content:FindFirstChildOfClass("UIListLayout").Padding = UDim.new(0, 0)
table.insert(Widget._sections, Section2.Instance)
for Index, ModuleWidget2 in Modules do
local Row2 = Internal.BuildModuleRow(ModuleWidget2, Section2.Content)
Row2.Instance.LayoutOrder = Index
table.insert(Widget._mirrorRows, Row2)
end
end

local function FuzzyScore(Title2, Query)
local LowerTitle = string.lower(Title2)
local Found = string.find(LowerTitle, Query, 1, true)
if Found then
return Found
end

local Position, Gaps = 0, 0
for Index = 1, #Query do
local Char = string.sub(Query, Index, Index)
local NextPosition = string.find(LowerTitle, Char, Position + 1, true)
if NextPosition == nil then
return nil
end
Gaps += NextPosition - Position - 1
Position = NextPosition
end
return 100 + Gaps
end

Internal.WidgetConstructor("SearchWindow", {
HasState = true,
HasChildren = false,
Args = { Position = 1, Icon = 2 },
Events = WindowEvents,
Generate = function(Widget)
Widget._windowId = "Search"
Widget._width = 170
Widget._createOrder = NextCreateOrder()
Widget._isWindow = true
local Parts = Internal.WindowFrame("Search", Widget._width, {
Padding = 0,
Spacing = 0,
ScrollBar = false,
Icon = Widget.arguments.Icon or "",
MaxHeight = Internal.MaxWindowHeight(100),
})
Widget._parts = Parts
Parts.Window.ZIndex = Internal.NextZ()
local Box2 = Internal.BuildTextBox(Parts.Body, {
placeholder = "Search...",
LayoutOrder = 1,
OnChanged = function(Text2)
Widget.state.text:set(Text2)
end,
})
Internal.SearchBox = Box2.TextBox
local Results = Widgets.Frame({ Name = "Results", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = Parts.Body })
Widgets.UIListLayout(Results, Enum.FillDirection.Vertical, 0)
Widget._results = Results
Widget._searchBox = Box2.TextBox
SetupWindowBehaviour(Widget)
return Parts.Window
end,
Update = function(Widget)
local Parts = Widget._parts
Parts.Icon.Visible = Internal.RootConfig.CategoryIcons
end,
GenerateState = function(Widget)
WindowGenerateState(Widget)
Internal.DefaultStates(Widget, { text = "" })
end,
UpdateState = function(Widget)
WindowUpdateState(Widget)
if Widget._searchBox.Text ~= Widget.state.text.value then
Widget._searchBox.Text = Widget.state.text.value
end
Widget._builtVersion = nil
end,
OnInsert = function(Widget)
local Text2 = Widget.state.text.value
if Widget._builtVersion == Internal.ModulesVersion and Widget._builtText == Text2 then
return
end
Widget._builtVersion = Internal.ModulesVersion
Widget._builtText = Text2
ClearRows(Widget)
if Text2 == "" then
return
end
local Query = string.lower(Text2)
local Limit = Internal.RootConfig.ModuleSearchCount or 8

local TitleMatches = {}
local SettingMatches = {}
for v, ModuleWidget2 in Internal.Modules do
local Score = FuzzyScore(ModuleWidget2._title, Query)
if Score then
table.insert(TitleMatches, { ModuleWidget = ModuleWidget2, score = Score })
end
for SettingTitle in ModuleWidget2._settingTitles do
if string.find(string.lower(SettingTitle), Query, 1, true) then
table.insert(SettingMatches, ModuleWidget2)
break
end
end
end
table.sort(TitleMatches, function(A, B)
if A.score == B.score then
return A.ModuleWidget._title < B.ModuleWidget._title
end
return A.score < B.score
end)
table.sort(SettingMatches, function(A, B)
return A._title < B._title
end)

local Modules = {}
for Index = 1, math.min(Limit, #TitleMatches) do
table.insert(Modules, TitleMatches[Index].ModuleWidget)
end
local Settings2 = {}
for Index = 1, math.min(Limit, #SettingMatches) do
table.insert(Settings2, SettingMatches[Index])
end
if #Modules > 0 then
MirrorSection(Widget, "Modules", Modules, 1)
end
if #Settings2 > 0 then
MirrorSection(Widget, "Settings", Settings2, 2)
end
end,
Discard = function(Widget)
ClearRows(Widget)
if Internal.SearchBox == Widget._searchBox then
Internal.SearchBox = nil
end
WindowDiscard(Widget)
end,
ConfigPaths = WindowConfigPaths,
})

Internal.WidgetConstructor("FavoritesWindow", {
HasState = true,
HasChildren = false,
Args = { Position = 1, Icon = 2 },
Events = WindowEvents,
Generate = function(Widget)
Widget._windowId = "Favorites"
Widget._width = Internal.Config.CategoryMinWidth
Widget._createOrder = NextCreateOrder()
Widget._isWindow = true
local Parts = Internal.WindowFrame("Favorites", Widget._width, {
Padding = 0,
Spacing = 0,
ScrollBar = false,
Icon = Widget.arguments.Icon or "",
MaxHeight = Internal.MaxWindowHeight(100),
})
Widget._parts = Parts
Parts.Window.ZIndex = Internal.NextZ()
Widget._mirrorRows = {}
Widget._sections = {}
SetupWindowBehaviour(Widget)
return Parts.Window
end,
Update = function(Widget)
Widget._parts.Icon.Visible = Internal.RootConfig.CategoryIcons
end,
GenerateState = WindowGenerateState,
UpdateState = WindowUpdateState,
OnInsert = function(Widget)
if not Internal.FavoritesDirty and Widget._built then
return
end
Internal.FavoritesDirty = false
Widget._built = true
for v, Row2 in Widget._mirrorRows do
Row2.destroy()
end
Widget._mirrorRows = {}
local Favorites = {}
for v, ModuleWidget2 in Internal.Modules do
if ModuleWidget2.state.IsFavorite.value then
table.insert(Favorites, ModuleWidget2)
end
end
table.sort(Favorites, function(A, B)
return string.lower(A._title) < string.lower(B._title)
end)
local Config = Internal.RootConfig
local Width = Config.CategoryMinWidth
for Index, ModuleWidget2 in Favorites do
local Row2 = Internal.BuildModuleRow(ModuleWidget2, Widget._parts.Body)
Row2.Instance.LayoutOrder = Index
table.insert(Widget._mirrorRows, Row2)
Width = math.max(Width, Widgets.TextWidth(ModuleWidget2._title) + Config.Pad * 2 + 8)
end
Width += Widget._parts.HeaderHeight
Widget._width = Width
Widget._parts.Window.Size = UDim2.fromOffset(Width, 0)
Widget._parts.Window.Visible = #Favorites > 0
Internal.AutoPlaceDirty = true
end,
Discard = function(Widget)
for v, Row2 in Widget._mirrorRows do
Row2.destroy()
end
WindowDiscard(Widget)
end,
ConfigPaths = WindowConfigPaths,
})

Internal.ConfigRegistry = {}
Internal.PendingConfig = {}
Internal.ConfigDirty = false

function Internal.Serialize(Value3)
local ValueType = typeof(Value3)
if ValueType == "number" then
if Value3 ~= Value3 or Value3 == math.huge or Value3 == -math.huge then
return nil
end
return Value3
elseif ValueType == "string" or ValueType == "boolean" then
return Value3
elseif ValueType == "Color3" then
return { __type = "Color3", r = Value3.R, g = Value3.G, b = Value3.B }
elseif ValueType == "Vector2" then
return { __type = "Vector2", x = Value3.X, y = Value3.Y }
elseif ValueType == "Vector3" then
return { __type = "Vector3", x = Value3.X, y = Value3.Y, z = Value3.Z }
elseif ValueType == "EnumItem" then
return { __type = "EnumItem", enum = tostring(Value3.EnumType), name = Value3.Name }
elseif ValueType == "table" then
local Copy = {}
for Key, Item in Value3 do
Copy[Key] = Internal.Serialize(Item)
end
return Copy
end
return nil
end

function Internal.Deserialize(Value3)
if type(Value3) ~= "table" then
return Value3
end
local ValueType = Value3.__type
if ValueType == "Color3" then
return Color3.new(Value3.r, Value3.g, Value3.b)
elseif ValueType == "Vector2" then
return Vector2.new(Value3.x, Value3.y)
elseif ValueType == "Vector3" then
return Vector3.new(Value3.x, Value3.y, Value3.z)
elseif ValueType == "EnumItem" then

local EnumName = string.gsub(tostring(Value3.enum), "^Enum%.", "")
local Ok, Item = pcall(function()
return (Enum :: any)[EnumName][Value3.name]
end)
if Ok then
return Item
end
elseif ValueType == nil and Value3.Name ~= nil and Value3.EnumType ~= nil then

local EnumName = string.gsub(tostring(Value3.EnumType), "^Enum%.", "")
local Ok, Item = pcall(function()
return (Enum :: any)[EnumName][tostring(Value3.Name)]
end)
if Ok and Item ~= nil then
return Item
end
elseif ValueType == nil and type(Value3.Name) == "string" and Value3.Name ~= "" and next(Value3, next(Value3)) == nil then

local Ok, Item = pcall(function()
return (Enum :: any).KeyCode[Value3.Name]
end)
if Ok then
return Item
end
end
local Copy = {}
for Key, Item in Value3 do
Copy[Key] = Internal.Deserialize(Item)
end
return Copy
end

function Meteor.RegisterConfig(Path, State)
local Registry = Internal.ConfigRegistry
if Registry[Path] == State then
return State
end
Registry[Path] = State
State.ConfigPath = Path
local Pending = Internal.PendingConfig[Path]
if Pending ~= nil then
Internal.PendingConfig[Path] = nil
local Ok, Value3 = pcall(Internal.Deserialize, Pending)
if Ok and Value3 ~= nil then
State:set(Value3, true)
end
end
return State
end

function Internal.RegisterWidgetConfig(Widget)
local WidgetClass = Internal.WidgetClasses[Widget.type]
local GetPaths = WidgetClass.ConfigPaths
if GetPaths == nil then
return
end
if Widget._configArgs ~= Widget.arguments then
Widget._configArgs = Widget.arguments
Widget._configPaths = GetPaths(Widget)

local Text2 = Widget.arguments.Text
if Text2 and Widget.type ~= "Module" and Widget.type ~= "Group" then
local ModuleWidget2 = Widgets.FindAncestor(Widget, { Module = true })
if ModuleWidget2 then
ModuleWidget2._settingTitles[Text2] = true
end
end
end
local Paths = Widget._configPaths
if Paths then
for StateName, Path in Paths do
local State = Widget.state[StateName]
if State then
Meteor.RegisterConfig(Path, State)
end
end
end
end

local function StartsWith(Text2, Prefix)
return string.sub(Text2, 1, #Prefix) == Prefix
end

function Meteor.ExportConfig(Prefix)
local Values = {}
local FullPrefix = if Prefix then Prefix .. "." else nil
for Path, State in Internal.ConfigRegistry do
if FullPrefix == nil or StartsWith(Path, FullPrefix) then
local Serialized = Internal.Serialize(State.value)
if Serialized ~= nil then
Values[Path] = Serialized
end
end
end

for Path, Serialized in Internal.PendingConfig do
if Values[Path] == nil and (FullPrefix == nil or StartsWith(Path, FullPrefix)) then
Values[Path] = Serialized
end
end
return HttpService:JSONEncode({ meteor = Meteor.Version, name = Prefix, values = Values })
end

function Meteor.ImportConfig(Json, Prefix)
local Ok, Data = pcall(HttpService.JSONDecode, HttpService, Json)
if not Ok or type(Data) ~= "table" or type(Data.values) ~= "table" then
return false, "That is not a valid Meteor config."
end
if Prefix and Data.name ~= nil and Data.name ~= Prefix then
return false, `This config is for "{Data.name}", not "{Prefix}".`
end
local FullPrefix = if Prefix then Prefix .. "." else nil
local Count = 0
for Path, Serialized in Data.values do
if type(Path) == "string" and (FullPrefix == nil or StartsWith(Path, FullPrefix)) then
local State = Internal.ConfigRegistry[Path]
if State then
local Success, Value3 = pcall(Internal.Deserialize, Serialized)
if Success and Value3 ~= nil then
State:set(Value3, true)
Count += 1
end
else
Internal.PendingConfig[Path] = Serialized
Count += 1
end
end
end
return true, `Loaded {Count} settings.`
end

function Meteor.ResetConfig(Prefix)
local FullPrefix = if Prefix then Prefix .. "." else nil
for Path, State in Internal.ConfigRegistry do
if FullPrefix == nil or StartsWith(Path, FullPrefix) then
State:reset()
end
end
end

function Meteor.ResetLayout()
for Path, State in Internal.ConfigRegistry do
if StartsWith(Path, "@Window.") then
State:reset()
end
end
for Path in Internal.PendingConfig do
if StartsWith(Path, "@Window.") then
Internal.PendingConfig[Path] = nil
end
end
Internal.AutoPlaceDirty = true
end

local SaveFolder = "meteorclient"
local function CanWrite()
return type(writefile) == "function" and type(readfile) == "function"
end
local function ProfilePath(Name)
return SaveFolder .. "/" .. Name .. ".json"
end
local MemoryStorage = { _profiles = {}, persistent = CanWrite() }
function MemoryStorage:Save(Name, Data)
self._profiles[Name] = Data
if CanWrite() then
if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(SaveFolder) then
pcall(makefolder, SaveFolder)
end
local Written = pcall(writefile, ProfilePath(Name), Data)
if not Written then
pcall(writefile, "MeteorClient-" .. Name .. ".json", Data)
end
end
return true
end
function MemoryStorage:Load(Name)
if CanWrite() then
local Ok, Data = pcall(readfile, ProfilePath(Name))
if Ok and type(Data) == "string" then
return Data
end
local Ok2, Data2 = pcall(readfile, "MeteorClient-" .. Name .. ".json")
if Ok2 and type(Data2) == "string" then
return Data2
end
end
return self._profiles[Name]
end
function MemoryStorage:List()
local Names, Seen = {}, {}
for Name in self._profiles do
Names[#Names + 1] = Name
Seen[Name] = true
end
if CanWrite() and type(listfiles) == "function" then
for v, File in listfiles(SaveFolder) do
local Name = string.match(File, "([^/\\]+)%.json$")
if Name and not Seen[Name] then
Names[#Names + 1] = Name
Seen[Name] = true
end
end
end
return Names
end
function MemoryStorage:Delete(Name)
self._profiles[Name] = nil
if CanWrite() and type(delfile) == "function" then
pcall(delfile, ProfilePath(Name))
end
return true
end

function Meteor.SetStorage(Adapter)
Internal.Storage = Adapter
end

function Internal.GetStorage()
if Internal.Storage then
return Internal.Storage
end
Internal.Storage = MemoryStorage
return Internal.Storage
end

local Autosave = "__autosave"

local function ValidProfileName(Name)
return type(Name) == "string" and #Name > 0 and #Name <= 40 and Name ~= Autosave
end

function Meteor.SaveProfile(Name)
if not ValidProfileName(Name) then
return false, "Invalid profile name."
end
local Storage = Internal.GetStorage()
local Ok, Result = pcall(Storage.Save, Storage, Name, Meteor.ExportConfig())
if not Ok or Result == false then
return false, if Ok then "Save failed." else tostring(Result)
end
Internal.ProfilesDirty = true
return true
end

function Meteor.LoadProfile(Name)
local Storage = Internal.GetStorage()
local Ok, Data = pcall(Storage.Load, Storage, Name)
if not Ok then
return false, tostring(Data)
end
if type(Data) ~= "string" then
return false, "Profile not found."
end
return Meteor.ImportConfig(Data)
end

function Meteor.DeleteProfile(Name)
local Storage = Internal.GetStorage()
local Ok, Result = pcall(Storage.Delete, Storage, Name)
if Ok and Result ~= false then
Internal.ProfilesDirty = true
return true
end
return false
end

function Meteor.GetProfiles()
local Storage = Internal.GetStorage()
local Ok, Names = pcall(Storage.List, Storage)
if not Ok or type(Names) ~= "table" then
return {}
end
local List = {}
for v, Name in Names do
if Name ~= Autosave then
table.insert(List, Name)
end
end
table.sort(List)
return List
end

function Meteor.IsStoragePersistent()
return Internal.GetStorage().persistent == true
end

function Internal.SaveNow()
local Storage = Internal.GetStorage()
Internal.ConfigDirty = false
return pcall(Storage.Save, Storage, Autosave, Meteor.ExportConfig())
end

function Meteor.Save()
task.spawn(Internal.SaveNow)
end

Internal.Autosave = Internal.NewState(true)
Internal.AutosaveInterval = Internal.NewState(15)

function Internal.LoadAutosave()
local Storage = Internal.GetStorage()
local Ok, Data = pcall(Storage.Load, Storage, Autosave)
if Ok and type(Data) == "string" then
Meteor.ImportConfig(Data)
end
Internal.ConfigLoaded = true
Internal.ConfigDirty = false
end

Internal.AutosaveElapsed = 0
function Internal.TickAutosave(Dt)
if not Internal.ConfigLoaded then
Internal.LoadAutosave()
return
end
Internal.AutosaveElapsed += Dt
if Internal.AutosaveElapsed < Internal.AutosaveInterval.value then
return
end
Internal.AutosaveElapsed = 0
if Internal.ConfigDirty and Internal.Autosave.value then
Internal.SaveNow()
end
end

table.insert(Internal.Systems, function()
task.spawn(Internal.LoadAutosave)
end)

Internal.Whitelist = Internal.NewState({})
Meteor.RegisterConfig("@Whitelist", Internal.Whitelist)

Internal.WhitelistEnabled = Internal.NewState({})
Meteor.RegisterConfig("@Whitelist.Features", Internal.WhitelistEnabled)

local function EntryKey(Entry)
return string.lower(tostring(Entry))
end

local function CleanEntryName(Name)
Name = tostring(Name)
Name = string.gsub(Name, "^%s+", "")
Name = string.gsub(Name, "%s+$", "")
return Name
end

function Meteor.GetWhitelist()
return Internal.Whitelist.value
end

function Meteor.IsWhitelisted(Target, Feature)
if Feature ~= nil and Internal.WhitelistEnabled.value[Feature] == false then
return false
end
local Name, Id2
if typeof(Target) == "Instance" then
Name = Target.Name
Id2 = (pcall(function()
return Target.UserId
end) and Target.UserId) or nil
elseif typeof(Target) == "number" then
Id2 = Target
else
Name = tostring(Target)
end
local LowerName = if Name then string.lower(Name) else nil
for v, Entry in Internal.Whitelist.value do
if LowerName and Entry.name and string.lower(Entry.name) == LowerName then
return true
end
if Id2 and Entry.id and Entry.id == Id2 then
return true
end
end
return false
end

function Meteor.AddWhitelist(Name)
Name = CleanEntryName(Name)
if Name == "" or Meteor.IsWhitelisted(Name) then
return false
end
local List = table.clone(Internal.Whitelist.value)
if tonumber(Name) then
table.insert(List, { name = "User " .. Name, id = tonumber(Name) })
else
table.insert(List, { name = Name })
end
Internal.Whitelist:set(List)
local EntryName = Name
if tonumber(Name) == nil then
task.spawn(function()
local Ok, UserId = pcall(Players.GetUserIdFromNameAsync, Players, EntryName)
if Ok and UserId then
local Updated = {}
for v, Item in Internal.Whitelist.value do
if string.lower(Item.name) == string.lower(EntryName) then
table.insert(Updated, { name = Item.name, id = UserId })
else
table.insert(Updated, Item)
end
end
Internal.Whitelist:set(Updated)
end
end)
end
return true
end

function Meteor.RemoveWhitelist(Name)
local Key = EntryKey(Name)
local List = {}
for v, Entry in Internal.Whitelist.value do
local Matches = string.lower(Entry.name) == Key or (tonumber(Name) and Entry.id == tonumber(Name))
if not Matches then
table.insert(List, Entry)
end
end
Internal.Whitelist:set(List)
end

function Meteor.SetWhitelistEnabled(Feature, Enabled)
local Current = table.clone(Internal.WhitelistEnabled.value)
Current[Feature] = Enabled == true
Internal.WhitelistEnabled:set(Current)
end

function Meteor.IsWhitelistEnabled(Feature)
return Internal.WhitelistEnabled.value[Feature] ~= false
end

function Meteor.GetFriends()
return Meteor.GetWhitelist()
end

function Meteor.IsFriend(Player)
return Meteor.IsWhitelisted(Player)
end

function Meteor.AddFriend(Name)
return Meteor.AddWhitelist(Name)
end

function Meteor.RemoveFriend(Name)
return Meteor.RemoveWhitelist(Name)
end

function Meteor.SendChat(Message)
task.spawn(function()
pcall(function()
local Channels = TextChatService:FindFirstChild("TextChannels")
local General = Channels and Channels:FindFirstChild("RBXGeneral")
if General then
General:SendAsync(Message)
end
end)
end)
end

Internal.HudActiveState = Internal.NewState(true)
Meteor.RegisterConfig("@Hud.Active", Internal.HudActiveState)
Internal.HudActiveState:OnChange(function(Value3)
Internal.HudActive = Value3
Internal.UpdateVisibility()
end)

function Meteor.SetHudEditing(Editing)
Internal.HudEditing = Editing == true
if Editing then
Internal.ClosePopup()
Internal.CloseScreens()
end
Internal.UpdateVisibility()
for v, Widget in Internal.VDOM do
if Widget._isHud then
Widget._editOutline.Visible = Internal.HudEditing
end
end
end

table.insert(Internal.Systems, function()
Internal.HudActive = Internal.HudActiveState.value
local Bar2 = Internal.Layers.HudEditorBar
local Hint = Widgets.Label({
Size = UDim2.fromOffset(0, RowHeight(Internal.RootConfig)),
AutomaticSize = Enum.AutomaticSize.X,
BackgroundTransparency = 0,
Text = "  Drag elements to move them  ",
LayoutOrder = 1,
Parent = Bar2,
})
Hint.BackgroundTransparency = 0
Internal.Theme(Hint, { BackgroundColor3 = "BackgroundColor", BackgroundTransparency = "BackgroundTransparency" })
Internal.BuildButton(Bar2, "Done", function()
Meteor.SetHudEditing(false)
end, { inline = true }).Instance.LayoutOrder = 2
end)

local function HudSize()
local Hud2 = Internal.Layers.Hud
local Scale = math.max(Internal.RootConfig.HudScale or 1, 0.1)
local Size = Hud2.AbsoluteSize / Scale
if Size.X <= 0 then
local Camera = workspace.CurrentCamera
Size = (if Camera then Camera.ViewportSize else Vector2.new(1280, 720)) / Scale
end
return Size, Scale
end

local function ApplyHudPosition(Widget)
local Holder = Widget.Instance
local Position = Widget.state.position.value
local AnchorX, AnchorY = Position[1], Position[2]
Holder.AnchorPoint = Vector2.new(AnchorX, AnchorY)
Holder.Position = UDim2.new(AnchorX, Position[3], AnchorY, Position[4])
if Widget._onAlign then
Widget._onAlign(AnchorX)
end
end

local function SetupHudElement(Widget, Holder)
Widget._isHud = true
local Outline = Widgets.Frame({
Name = "EditOutline",
Position = UDim2.fromOffset(-2, -2),
Size = UDim2.new(1, 4, 1, 4),
Visible = Internal.HudEditing,
ZIndex = 0,
BackgroundTransparency = 0.85,
Parent = Holder,
})
Internal.Theme(Outline, { BackgroundColor3 = "AccentColor" })
local Stroke = Widgets.New("UIStroke", { Thickness = 1, Parent = Outline })
Internal.Theme(Stroke, { Color = "AccentColor" })
Widget._editOutline = Outline

Widgets.Connect(Widget, Holder.InputBegan, function(Input)
if not Internal.HudEditing or not Widgets.IsClick(Input) then
return
end
local Size, Scale = HudSize()
local Hud2 = Internal.Layers.Hud
local Start = (Holder.AbsolutePosition - Hud2.AbsolutePosition) / Scale
local ElementSize = Holder.AbsoluteSize / Scale
local TopLeft = Start
Widgets.BeginDrag(Input, function(Delta2)
TopLeft = Vector2.new(
math.clamp(Start.X + Delta2.X / Scale, 0, math.max(0, Size.X - ElementSize.X)),
math.clamp(Start.Y + Delta2.Y / Scale, 0, math.max(0, Size.Y - ElementSize.Y))
)
Holder.AnchorPoint = Vector2.zero
Holder.Position = UDim2.fromOffset(TopLeft.X, TopLeft.Y)
end, function()
local Center = TopLeft + ElementSize / 2
local AnchorX = if Center.X < Size.X / 3 then 0 elseif Center.X > Size.X * 2 / 3 then 1 else 0.5
local AnchorY = if Center.Y < Size.Y / 3 then 0 elseif Center.Y > Size.Y * 2 / 3 then 1 else 0.5
local OffsetX = TopLeft.X + AnchorX * ElementSize.X - AnchorX * Size.X
local OffsetY = TopLeft.Y + AnchorY * ElementSize.Y - AnchorY * Size.Y
Widget.state.position:set({ AnchorX, AnchorY, math.round(OffsetX), math.round(OffsetY) })
end)
end)
end

local function HudGenerateState(Widget, DefaultAnchor, DefaultOffset)
local Anchor = Widget.arguments.Anchor or DefaultAnchor or Vector2.new(0, 0)
local Offset = Widget.arguments.Offset or DefaultOffset or Vector2.new(4, 4)
Internal.DefaultStates(Widget, { position = { Anchor.X, Anchor.Y, Offset.X, Offset.Y } })
end

local function HudConfigPaths(Widget)
local Name = Widget.arguments.Name
if Name == nil then
return nil
end
return { position = "@Hud." .. Name .. ".Position" }
end

Internal.WidgetConstructor("HudText", {
HasState = true,
HasChildren = false,
Layer = "Hud",
Args = { Name = 1, Text = 2, Anchor = 3, Offset = 4 },
Generate = function(Widget)
local Holder = Widgets.Frame({ Name = "HudText", Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY })
local Label = Widgets.Label({
Size = UDim2.fromOffset(0, 0),
AutomaticSize = Enum.AutomaticSize.XY,
RichText = true,
TextStrokeTransparency = 0.75,
TextXAlignment = Enum.TextXAlignment.Left,
ZIndex = 1,
Parent = Holder,
})
Internal.Theme(Label, { TextColor3 = "HudTextColor" })
Widget._label = Label
Widget._onAlign = function(AnchorX)
Label.TextXAlignment = if AnchorX == 1 then Enum.TextXAlignment.Right elseif AnchorX == 0.5 then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
end
SetupHudElement(Widget, Holder)
return Holder
end,
Update = function(Widget)
Widget._label.Text = tostring(Widget.arguments.Text or "")
end,
GenerateState = function(Widget)
HudGenerateState(Widget)
end,
UpdateState = ApplyHudPosition,
ConfigPaths = HudConfigPaths,
})

function Meteor.HudColor(Index)
local Config = Internal.RootConfig
local Color = if Index == 1 then Config.HudSecondaryColor elseif Index == 2 then Config.HudPositiveColor elseif Index == 3 then Config.HudNegativeColor else Config.HudTextColor
return `<font color="{Widgets.ColorToHex(Color)}">`
end

local function StableHue(Text2)
local Hash = 0
for Index = 1, #Text2 do
Hash = (Hash * 31 + string.byte(Text2, Index)) % 1000003
end
return (Hash % 360) / 360
end

Internal.WidgetConstructor("ActiveModules", {
HasState = true,
HasChildren = false,
Layer = "Hud",
Args = { Name = 1, Sort = 2, ColorMode = 3, ShowInfo = 4, ShowKeybind = 5, FlatColor = 6, Anchor = 7, Offset = 8, RainbowSpeed = 9, RainbowSpread = 10, Background = 11 },
Generate = function(Widget)
local Holder = Widgets.Frame({ Name = "ActiveModules", Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY })
local Layout = Widgets.UIListLayout(Holder, Enum.FillDirection.Vertical, 0)
Widget._layout = Layout
Widget._lines = {}
Widget._onAlign = function(AnchorX)
Layout.HorizontalAlignment = if AnchorX == 1 then Enum.HorizontalAlignment.Right elseif AnchorX == 0.5 then Enum.HorizontalAlignment.Center else Enum.HorizontalAlignment.Left
Widget._signature = nil
end
SetupHudElement(Widget, Holder)
return Holder
end,
Update = function(Widget)
Widget._signature = nil
end,
GenerateState = function(Widget)
HudGenerateState(Widget, Vector2.new(1, 0), Vector2.new(-4, 4))
end,
UpdateState = ApplyHudPosition,
OnInsert = function(Widget)
local Arguments = Widget.arguments
local Config = Internal.RootConfig
local ShowInfo = Arguments.ShowInfo ~= false
local ShowKeybind = Arguments.ShowKeybind == true
local Secondary = Widgets.ColorToHex(Config.HudSecondaryColor)

local Entries = {}
for v, ModuleWidget2 in Internal.Modules do
if ModuleWidget2.state.IsEnabled.value then
local Text2 = ModuleWidget2._title
local Plain = Text2
local Info2 = ModuleWidget2.arguments.Info
if ShowInfo and Info2 ~= nil and Info2 ~= "" then
Text2 ..= ` <font color="{Secondary}">{Info2}</font>`
Plain ..= " " .. Info2
end
local Key = ModuleWidget2.state.keybind.value
if ShowKeybind and Key ~= Enum.KeyCode.Unknown then
local KeyName = Widgets.KeyName(Key)
Text2 ..= ` <font color="{Secondary}">[{KeyName}]</font>`
Plain ..= ` [{KeyName}]`
end
table.insert(Entries, { title = ModuleWidget2._title, text = Text2, plain = Plain })
end
end
if #Entries == 0 and Internal.HudEditing then
table.insert(Entries, { title = "Active Modules", text = "Active Modules", plain = "Active Modules" })
end

local Sort = Arguments.Sort or "Biggest"
if Sort == "Alphabetical" then
table.sort(Entries, function(A, B)
return A.plain < B.plain
end)
else
for v, Entry in Entries do
Entry.width = Widgets.TextWidth(Entry.plain)
end
table.sort(Entries, function(A, B)
if A.width == B.width then
return A.plain < B.plain
end
if Sort == "Smallest" then
return A.width < B.width
end
return A.width > B.width
end)
end

local SignatureParts = {}
for v, Entry in Entries do
table.insert(SignatureParts, Entry.text)
end
local Signature = table.concat(SignatureParts, "\n")
if Signature ~= Widget._signature then
Widget._signature = Signature
for v, Line2 in Widget._lines do
Line2:Destroy()
end
table.clear(Widget._lines)
local AnchorX = Widget.state.position.value[1]
for Index, Entry in Entries do
local Line = Widgets.Label({
Name = "Line",
Size = UDim2.fromOffset(0, Config.TextSize + 2),
AutomaticSize = Enum.AutomaticSize.X,
RichText = true,
Text = Entry.text,
TextStrokeTransparency = 0.75,
TextXAlignment = if AnchorX == 1 then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left,
LayoutOrder = Index,
BackgroundTransparency = if Arguments.Background then 0.8 else 1,
BackgroundColor3 = Color3.fromRGB(25, 25, 25),
ZIndex = 1,
Parent = Widget.Instance,
})
Line.BackgroundTransparency = if Arguments.Background then 0.8 else 1
Internal.Themed[Line].TextColor3 = nil
Line:SetAttribute("Title", Entry.title)
table.insert(Widget._lines, Line)
end
end

local ColorMode = Arguments.ColorMode or "Rainbow"
local Speed = Arguments.RainbowSpeed or 0.05
local Spread = Arguments.RainbowSpread or 0.01
local Base = (os.clock() * Speed * 2) % 1
for Index, Line in Widget._lines do
if ColorMode == "Flat" then
Line.TextColor3 = Arguments.FlatColor or Color3.fromRGB(225, 25, 25)
elseif ColorMode == "Random" then
Line.TextColor3 = Color3.fromHSV(StableHue(Line:GetAttribute("Title") or ""), 0.8, 1)
else
Line.TextColor3 = Color3.fromHSV((Base + Index * Spread * 5) % 1, 1, 1)
end
end
end,
ConfigPaths = HudConfigPaths,
})

Internal.WidgetConstructor("Image", {
HasState = false,
HasChildren = false,
Args = { Image = 1, Size = 2 },
Generate = function()
return Widgets.New("ImageLabel", { Name = "Image", BackgroundTransparency = 1, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Fit })
end,
Update = function(Widget)
local Arguments = Widget.arguments
local Size = Arguments.Size or RowHeight(Widget.Config)
if type(Size) == "number" then
Size = Vector2.new(Size, Size)
end
Widget.Instance.Size = UDim2.fromOffset(Size.X, Size.Y)
Widget.Instance.Image = Arguments.Image or ""
end,
})

function Meteor.PushNoSave()
Internal.NoConfigDepth += 1
end

function Meteor.PopNoSave()
Internal.NoConfigDepth = math.max(0, Internal.NoConfigDepth - 1)
end

Meteor.NameToTitle = Widgets.NameToTitle
Meteor.KeyName = Widgets.KeyName

Meteor.SliderNum = Meteor.Slider
Meteor.Combo = Meteor.Dropdown
Meteor.InputColor4 = Meteor.ColorPicker
Meteor.SeparatorText = Meteor.Separator

Meteor.ShowDemoWindow = (function(Meteor)
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local Lp = Players.LocalPlayer
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Internal = Meteor.Internal
local Categories = {
{ Name = "Combat", Modules = {
{ "anchor-aura", "Automatically places and breaks Respawn Anchors to harm entities." },
{ "anti-anchor", "Automatically prevents Anchor Aura by placing a slab on your head." },
{ "anti-anvil", "Automatically prevents Auto Anvil by placing between you and the anvil." },
{ "anti-bed", "Places string to prevent beds being placed on you." },
{ "arrow-dodge", "Tries to dodge arrows coming at you." },
{ "attribute-swap", "Swaps to a target slot when you attack." },
{ "auto-anvil", "Automatically places anvils above players to destroy helmets." },
{ "auto-armor", "Automatically equips armor." },
{ "auto-city", "Automatically mine blocks next to someone's feet." },
{ "auto-exp", "Automatically repairs your armor and tools in pvp." },
{ "auto-log", "Automatically disconnects you when certain requirements are met." },
{ "auto-totem", "Automatically equips a totem in your offhand." },
{ "auto-trap", "Traps people in a box to prevent them from moving." },
{ "auto-weapon", "Finds the best weapon to use in your hotbar." },
{ "auto-web", "Automatically places webs on other players." },
{ "bed-aura", "Automatically places and explodes beds in the Nether and End." },
{ "bow-aimbot", "Automatically aims your bow for you." },
{ "bow-spam", "Spams bows and crossbows." },
{ "burrow", "Attempts to clip you into a block." },
{ "criticals", "Performs critical attacks when you hit your target." },
{ "crystal-aura", "Automatically places and attacks crystals." },
{ "hitboxes", "Expands an entity's hitboxes." },
{ "hole-filler", "Fills holes with specified blocks." },
{ "kill-aura", "Attacks specified entities around you." },
{ "offhand", "Allows you to hold specified items in your offhand." },
{ "quiver", "Shoots arrows at yourself." },
{ "self-anvil", "Automatically places an anvil on you to prevent other players from going into your hole." },
{ "self-trap", "Places blocks above your head." },
{ "self-web", "Automatically places webs on you." },
{ "surround", "Surrounds you in blocks to prevent massive crystal damage." },
} },
{ Name = "Player", Modules = {
{ "air-place", "Places a block where your crosshair is pointing at." },
{ "anti-afk", "Performs different actions to prevent getting kicked while AFK." },
{ "anti-hunger", "Reduces (does NOT remove) hunger consumption." },
{ "auto-clicker", "Automatically clicks." },
{ "auto-eat", "Automatically eats food." },
{ "auto-fish", "Automatically fishes for you." },
{ "auto-gap", "Automatically eats Gaps or E-Gaps." },
{ "auto-mend", "Automatically replaces items in your offhand with mending when fully repaired." },
{ "auto-replenish", "Automatically refills items in your hotbar, main hand, or offhand." },
{ "auto-respawn", "Automatically respawns after death." },
{ "auto-tool", "Automatically switches to the most effective tool when performing an action." },
{ "break-delay", "Changes the delay between breaking blocks." },
{ "chest-swap", "Automatically swaps between a chestplate and an elytra." },
{ "exp-thrower", "Automatically throws XP bottles from your hotbar." },
{ "fake-player", "Spawns a client-side fake player for testing usages. No need to be active." },
{ "fast-use", "Allows you to use items at very high speeds." },
{ "ghost-hand", "Opens containers through walls." },
{ "instant-rebreak", "Instantly re-breaks blocks in the same position." },
{ "liquid-interact", "Allows you to interact with liquids." },
{ "middle-click-extra", "Perform various actions when you middle click." },
{ "multitask", "Lets you use items and attack at the same time." },
{ "name-protect", "Hide player names and skins." },
{ "no-interact", "Blocks interactions with certain types of inputs." },
{ "no-mining-trace", "Allows you to mine blocks through entities." },
{ "no-rotate", "Attempts to block rotations sent from server to client." },
{ "no-status-effects", "Blocks specified status effects." },
{ "portals", "Allows you to use GUIs normally while in a Nether Portal." },
{ "potion-saver", "Stops potion effects ticking when you stand still." },
{ "reach", "Gives you super long arms." },
{ "rotation", "Changes/locks your yaw and pitch." },
{ "speed-mine", "Allows you to quickly mine blocks." },
} },
{ Name = "Movement", Modules = {
{ "air-jump", "Lets you jump in the air." },
{ "anchor", "Helps you get into holes by stopping your movement completely over a hole." },
{ "anti-void", "Attempts to prevent you from falling into the void." },
{ "auto-jump", "Automatically jumps." },
{ "auto-walk", "Automatically walks forward." },
{ "auto-wasp", "Wasps for you. Unable to traverse around blocks, assumes a clear straight line to the target." },
{ "blink", "Allows you to essentially teleport while suspending motion updates." },
{ "click-tp", "Teleports you to the block you click on." },
{ "elytra-boost", "Boosts your elytra as if you used a firework." },
{ "elytra-fly", "Gives you more control over your elytra." },
{ "entity-control", "Lets you control rideable entities without a saddle." },
{ "fast-climb", "Allows you to climb faster." },
{ "flight", "FLYYYY! No Fall is recommended with this module." },
{ "gui-move", "Allows you to perform various actions while in GUIs." },
{ "high-jump", "Makes you jump higher than normal." },
{ "jesus", "Walk on liquids and powder snow like Jesus." },
{ "long-jump", "Allows you to jump further than normal." },
{ "no-fall", "Attempts to prevent you from taking fall damage." },
{ "no-slow", "Allows you to move normally when using objects that will slow you." },
{ "parkour", "Automatically jumps at the edges of blocks." },
{ "reverse-step", "Allows you to fall down blocks at a greater speed." },
{ "safe-walk", "Prevents you from walking off blocks." },
{ "scaffold", "Automatically places blocks under you." },
{ "slippy", "Changes the base friction level of blocks." },
{ "speed", "Modifies your movement speed when moving on the ground." },
{ "spider", "Allows you to climb walls like a spider." },
{ "sprint", "Automatically sprints." },
{ "step", "Allows you to walk up full blocks instantly." },
{ "trident-boost", "Boosts you when using riptide with a trident." },
{ "velocity", "Prevents you from being moved by external forces." },
} },
{ Name = "Render", Modules = {
{ "better-tab", "Various improvements to the tab list." },
{ "better-tooltips", "Displays more useful tooltips for certain items." },
{ "block-esp", "Renders specified blocks through walls." },
{ "block-selection", "Modifies how your block selection is rendered." },
{ "blur", "Blurs background when in GUI screens." },
{ "boss-stack", "Stacks boss bars to make your HUD less cluttered." },
{ "breadcrumbs", "Displays a trail behind where you have walked." },
{ "break-indicators", "Renders the progress of a block being broken." },
{ "camera-tweaks", "Allows modification of the third person camera." },
{ "chams", "Tweaks rendering of entities." },
{ "city-esp", "Displays blocks that can be broken in order to city another player." },
{ "entity-owner", "Displays the name of the player who owns the entity you're looking at." },
{ "esp", "Renders entities through walls." },
{ "free-look", "Allows more rotation options in third person." },
{ "freecam", "Allows the camera to move away from the player." },
{ "fullbright", "Lights up your world!" },
{ "hand-view", "Alters the way items are rendered in your hands." },
{ "hole-esp", "Displays holes that you will take less damage in." },
{ "item-highlight", "Highlights selected items when in guis" },
{ "item-physics", "Applies physics to items on the ground." },
{ "light-overlay", "Shows blocks where mobs can spawn." },
{ "logout-spots", "Displays a box where another player has logged out at." },
{ "marker", "Renders shapes. Useful for large scale projects" },
{ "nametags", "Displays customizable nametags above players, items and other entities." },
{ "no-render", "Disables certain animations or overlays from rendering." },
{ "pop-chams", "Renders a ghost where players pop totem." },
{ "storage-esp", "Renders all specified storage blocks." },
{ "time-changer", "Makes you able to set a custom time." },
{ "tracers", "Displays tracer lines to specified entities." },
{ "trail", "Renders a customizable trail behind your player." },
{ "trajectories", "Predicts the trajectory of throwable items." },
{ "tunnel-esp", "Highlights tunnels." },
{ "void-esp", "Renders holes in bedrock layers that lead to the void." },
{ "wall-hack", "Makes blocks translucent." },
{ "waypoints", "Allows you to create waypoints." },
{ "weather-changer", "Allows you to override the world's current weather." },
{ "xray", "Only renders specified blocks. Good for mining." },
{ "zoom", "Zooms your view." },
} },
{ Name = "World", Modules = {
{ "ambience", "Change the color of various pieces of the environment." },
{ "auto-breed", "Automatically breeds specified animals." },
{ "auto-brewer", "Automatically brews the specified potion." },
{ "auto-mount", "Automatically mounts entities." },
{ "auto-nametag", "Automatically uses nametags on entities without a nametag. WILL nametag ALL entities in the specified distance." },
{ "auto-shearer", "Automatically shears sheep." },
{ "auto-sign", "Automatically writes signs. The first sign's text will be used." },
{ "auto-smelter", "Automatically smelts items from your inventory" },
{ "build-height", "Allows you to interact with objects at the build limit." },
{ "collisions", "Adds collision boxes to certain blocks/areas." },
{ "echest-farmer", "Places and breaks EChests to farm obsidian." },
{ "enderman-look", "Either looks at all Endermen or prevents you from looking at Endermen." },
{ "excavator", "Excavate a selection area." },
{ "flamethrower", "Ignites every alive piece of food." },
{ "highway-builder", "Automatically builds highways." },
{ "infinity-miner", "Allows you to essentially mine forever by mining repair blocks when the durability gets low. Needs a mending pickaxe." },
{ "liquid-filler", "Places blocks inside of liquid source blocks within range of you." },
{ "no-ghost-blocks", "Attempts to prevent ghost blocks arising." },
{ "nuker", "Breaks blocks around you." },
{ "packet-mine", "Sends packets to mine blocks without the mining animation." },
{ "spawn-proofer", "Automatically spawnproofs unlit areas." },
{ "stash-finder", "Searches loaded chunks for storage blocks. Saves to <your minecraft folder>/meteor-client" },
{ "timer", "Changes the speed of everything in your game." },
{ "vein-miner", "Mines all nearby blocks with this type" },
} },
{ Name = "Misc", Modules = {
{ "anti-packet-kick", "Attempts to prevent you from being disconnected by large packets." },
{ "auto-reconnect", "Automatically reconnects when disconnected from a server." },
{ "better-beacons", "Select effects unaffected by beacon level." },
{ "better-chat", "Improves your chat experience in various ways." },
{ "book-bot", "Automatically writes in books." },
{ "discord-presence", "Displays Meteor as your presence on Discord." },
{ "inventory-tweaks", "Various inventory related utilities." },
{ "message-aura", "Sends a specified message to any player that enters render distance." },
{ "notebot", "Plays noteblock nicely" },
{ "notifier", "Notifies you of different events." },
{ "packet-canceller", "Allows you to cancel certain packets." },
{ "packet-logger", "Allows you to log certain packets." },
{ "server-spoof", "Spoof client brand, resource pack and channels." },
{ "sound-blocker", "Cancels out selected sounds." },
{ "spam", "Spams specified messages in chat." },
{ "swarm", "Allows you to control multiple instances of Meteor from one central host." },
} },
}
local Settings = {
["air-jump"] = {
{ "General", {
{ "bool", "maintain-level", "Maintains your current Y level when holding the jump key.", false },
} },
},
["air-place"] = {
{ "General", {
{ "bool", "render", "Renders a block overlay where the obsidian will be placed.", true },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The color of the sides of the blocks being rendered.", 204, 0, 0, 10 },
{ "color", "line-color", "The color of the lines of the blocks being rendered.", 204, 0, 0, 255 },
} },
{ "Range", {
{ "bool", "custom-range", "Use custom range for air place.", false },
{ "double", "range", "Custom range to place at.", 5, 0, nil, 0, 6, 3 },
} },
},
["ambience"] = {
{ "Sky", {
{ "bool", "end-sky", "Makes the sky like the end.", false },
{ "bool", "custom-sky-color", "Whether the sky color should be changed.", false },
{ "color", "overworld-sky-color", "The color of the overworld sky.", 0, 125, 255, 255 },
{ "color", "nether-sky-color", "The color of the nether sky.", 102, 0, 0, 255 },
{ "color", "end-sky-color", "The color of the end sky.", 65, 30, 90, 255 },
{ "bool", "custom-cloud-color", "Whether the clouds color should be changed.", false },
{ "color", "cloud-color", "The color of the clouds.", 102, 0, 0, 255 },
{ "bool", "custom-lightning-color", "Whether the lightning color should be changed.", false },
{ "color", "lightning-color", "The color of the lightning.", 102, 0, 0, 255 },
} },
{ "World", {
{ "bool", "custom-grass-color", "Whether the grass color should be changed.", false },
{ "color", "grass-color", "The color of the grass.", 102, 0, 0, 255 },
{ "bool", "custom-foliage-color", "Whether the foliage color should be changed.", false },
{ "color", "foliage-color", "The color of the foliage.", 102, 0, 0, 255 },
{ "bool", "custom-water-color", "Whether the water color should be changed.", false },
{ "color", "water-color", "The color of the water.", 102, 0, 0, 255 },
{ "bool", "custom-lava-color", "Whether the lava color should be changed.", false },
{ "color", "lava-color", "The color of the lava.", 102, 0, 0, 255 },
{ "bool", "custom-fog-color", "Whether the fog color should be changed.", false },
{ "color", "fog-color", "The color of the fog.", 102, 0, 0, 255 },
} },
},
["anchor"] = {
{ "General", {
{ "int", "max-height", "The maximum height Anchor will work at.", 10, 0, 255, 0, 20, 0 },
{ "int", "min-pitch", "The minimum pitch at which anchor will work.", 0, -90, 90, -90, 90, 0 },
{ "bool", "cancel-jump-in-hole", "Prevents you from jumping when Anchor is active and Min Pitch is met.", false },
{ "bool", "pull", "The pull strength of Anchor.", false },
{ "double", "pull-speed", "How fast to pull towards the hole in blocks per second.", 0.3, 0, nil, 0, 5, 3 },
} },
},
["anchor-aura"] = {
{ "General", {
{ "double", "target-range", "Range in which to target players.", 10, 0, nil, 0, 16, 3 },
{ "enum", "target-priority", "How to select the player to target.", { "LowestDistance", "HighestDistance", "LowestHealth", "HighestHealth", "ClosestAngle" }, "LowestHealth" },
{ "double", "min-damage", "The minimum damage to inflict on your target.", 7, 0, nil, 0, 36, 3 },
{ "double", "max-self-damage", "The maximum damage to inflict on yourself.", 7, 0, nil, 0, 36, 3 },
{ "bool", "anti-suicide", "Will not place and break anchors if they will kill you.", true },
{ "bool", "swap-back", "Switches to your previous slot after using anchors.", true },
{ "bool", "rotate", "Rotates server-side towards the anchors being placed/broken.", true },
} },
{ "Place", {
{ "bool", "place", "Allows Anchor Aura to place anchors.", true },
{ "int", "place-delay", "The tick delay between placing anchors.", 5, 0, 10, 0, 10, 0 },
{ "double", "place-range", "The range at which anchors can be placed.", 4, 0, 6, 0, 6, 3 },
{ "double", "walls-range", "Range in which to place anchors when behind blocks.", 4, 0, 6, 0, 6, 3 },
{ "bool", "air-place", "Allows Anchor Aura to place anchors in the air.", true },
} },
{ "Break", {
{ "int", "charge-delay", "The tick delay it takes to charge anchors.", 1, 0, 10, 0, 10, 0 },
{ "int", "break-delay", "The tick delay it takes to break anchors.", 1, 0, 10, 0, 10, 0 },
{ "double", "break-range", "Range in which to break anchors.", 4.5, 0, nil, 0, 6, 3 },
{ "double", "walls-range", "Range in which to break anchors when behind blocks.", 4.5, 0, nil, 0, 6, 3 },
} },
{ "Pause", {
{ "bool", "pause-on-use", "Pauses while using an item.", true },
{ "bool", "pause-on-mine", "Pauses while mining blocks.", true },
{ "bool", "pause-on-CA", "Pauses while Crystal Aura is placing.", true },
} },
{ "Render", {
{ "bool", "swing", "Whether to swing your hand client-side.", true },
{ "bool", "render", "Renders the block where it is placing an anchor.", true },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The side color for positions to be placed.", 15, 255, 211, 41 },
{ "color", "line-color", "The line color for positions to be placed.", 15, 255, 211, 255 },
} },
},
["anti-afk"] = {
{ "Actions", {
{ "bool", "jump", "Jump randomly.", true },
{ "bool", "swing", "Swings your hand.", false },
{ "bool", "sneak", "Sneaks and unsneaks quickly.", false },
{ "int", "sneak-time", "How many ticks to stay sneaked.", 5, 1, nil, 1, 10, 0 },
{ "bool", "strafe", "Strafe right and left.", false },
{ "bool", "spin", "Spins the player in place.", true },
{ "enum", "spin-mode", "The method of rotating.", { "Server", "Client" }, "Server" },
{ "int", "speed", "The speed to spin you.", 7, nil, nil, 0, 10, 0 },
{ "int", "pitch", "The pitch to send to the server.", 0, -90, 90, -90, 90, 0 },
{ "bool", "switch-hotbar", "Randomly switches active hotbar slots to avoid AFK detection.", false },
{ "int", "switch-delay", "The delay between hotbar switches in seconds.", 5, 1, nil, 1, 30, 0 },
{ "bool", "random-slot", "Switches to a completely random slot instead of sequential.", true },
} },
{ "Messages", {
{ "bool", "send-messages", "Sends messages to prevent getting kicked for AFK.", false },
{ "bool", "random", "Selects a random message from your message list.", false },
{ "int", "delay", "The delay between specified messages in seconds.", 15, 0, nil, 0, 30, 0 },
{ "text", "messages", "The messages to choose from.", "Meteor on top! | Meteor on crack!" },
} },
},
["anti-anchor"] = {
{ "General", {
{ "bool", "rotate", "Makes you rotate when placing.", true },
{ "bool", "swing", "Swings your hand when placing.", true },
} },
},
["anti-anvil"] = {
{ "General", {
{ "bool", "swing", "Swings your hand client-side when placing.", true },
{ "bool", "rotate", "Makes you rotate when placing.", true },
} },
},
["anti-bed"] = {
{ "General", {
{ "bool", "place-string-top", "Places string above you.", false },
{ "bool", "place-string-middle", "Places string in your upper hitbox.", true },
{ "bool", "place-string-bottom", "Places string at your feet.", false },
{ "bool", "only-in-hole", "Only functions when you are standing in a hole.", true },
} },
},
["anti-hunger"] = {
{ "General", {
{ "bool", "sprint", "Spoofs sprinting packets.", true },
{ "bool", "on-ground", "Spoofs the onGround flag.", true },
} },
},
["anti-packet-kick"] = {
{ "General", {
{ "bool", "catch-exceptions", "Drops corrupted packets.", false },
{ "bool", "log-exceptions", "Logs caught exceptions.", true },
} },
},
["anti-void"] = {
{ "General", {
{ "enum", "mode", "The method to prevent you from falling into the void.", { "Flight", "Jump" }, "Jump" },
} },
},
["arrow-dodge"] = {
{ "Movement", {
{ "enum", "move-type", "The way you are moved by this module.", { "Velocity", "Packet" }, "Velocity" },
{ "double", "move-speed", "How fast should you be when dodging arrow.", 1, 0.01, nil, 0.01, 5, 3 },
{ "double", "distance-check", "How far should an arrow be from the player to be considered not hitting.", 1, 0.01, nil, 0.01, 5, 3 },
} },
{ "General", {
{ "bool", "ground-check", "Tries to prevent you from falling to your death.", true },
{ "bool", "all-projectiles", "Dodge all projectiles, not only arrows.", false },
{ "bool", "ignore-own", "Ignore your own projectiles.", true },
{ "int", "simulation-steps", "How many steps to simulate projectiles. Zero for no limit.", 500, nil, nil, 0, 5000, 0 },
} },
},
["attribute-swap"] = {
{ "General", {
{ "enum", "mode", "The mode to use.", { "Simple", "Smart" }, "Simple" },
{ "int", "target-slot", "Hotbar slot to swap to (1-9).", 1, 1, 9, 1, 9, 0 },
{ "bool", "swap-on-miss", "Whether to swap on a missed attack. Useful for quickly lunging with spears.", false },
{ "bool", "swap-back", "Swap back to the original slot after a delay.", true },
{ "int", "swap-back-delay", "Delay in ticks before swapping back.", 2, 0, 100, 0, 20, 0 },
} },
{ "Swapping Options", {
{ "bool", "shield-breaker", "Automatically swaps to an axe if the target is blocking.", true },
{ "bool", "durability-saver", "Swaps to a non-damageable item to save durability on the main weapon.", true },
{ "bool", "sword-swapping", "Enables smart swapping for sword enchantments.", true },
{ "bool", "mace-swapping", "Enables smart swapping for mace enchantments.", true },
{ "bool", "spear-swapping", "Enables smart swapping for spear enchantments.", true },
{ "bool", "other-swapping", "Enables smart swapping for other enchantments like Impaling.", true },
} },
{ "Sword Enchants", {
{ "bool", "fire-aspect", "Swaps to an item with Fire Aspect to set the target on fire, if target isn't already on fire", true },
{ "bool", "looting", "Swaps to an item with Looting for better drops or more experience. Only prefers for mobs (but fire aspect is priority)", true },
{ "bool", "sharpness", "Swaps to an item with Sharpness for increased damage against all entities.", true },
{ "bool", "smite", "Swaps to an item with Smite for increased damage against undead mobs.", true },
{ "bool", "bane-of-arthropods", "Swaps to an item with Bane of Arthropods for increased damage against arthropods.", true },
{ "bool", "sweeping-edge", "Swaps to an item with Sweeping Edge for increased sweeping attack damage.", true },
} },
{ "Mace Enchants", {
{ "bool", "regular-mace", "Swaps to a regular Mace when falling if no better option is available.", true },
{ "bool", "density", "Swaps to a Mace with Density to deal increased damage when falling.", true },
{ "bool", "breach", "Swaps to a Mace with Breach to reduce the target's armor effectiveness.", true },
{ "bool", "wind-burst", "Swaps to a Mace with Wind Burst to launch up when hitting while falling.", true },
} },
{ "Other Enchants", {
{ "bool", "impaling", "Swaps to an item with Impaling for increased damage against aquatic mobs.", true },
} },
{ "Spear Enchants", {
{ "bool", "lunge", "Swaps to a spear with Lunge for traveling.", true },
{ "bool", "hitbox", "Swaps to a spear for extended reach when target is far.", true },
{ "bool", "exclude-lunge-from-hitbox", "Don't use lunge-enchanted spears for hitbox extension.", true },
} },
{ "Weapon Options", {
{ "bool", "only-on-weapon", "Only swaps when holding a selected weapon in hand.", false },
{ "bool", "sword", "Works while holding a sword.", true },
{ "bool", "axe", "Works while holding an axe.", true },
{ "bool", "pickaxe", "Works while holding a pickaxe.", true },
{ "bool", "shovel", "Works while holding a shovel.", true },
{ "bool", "hoe", "Works while holding a hoe.", true },
{ "bool", "mace", "Works while holding a mace.", true },
{ "bool", "spear", "Works while holding a spear.", true },
{ "bool", "trident", "Works while holding a trident.", true },
} },
},
["auto-anvil"] = {
{ "General", {
{ "double", "target-range", "The radius in which players get targeted.", 4, 0, nil, 0, 5, 3 },
{ "enum", "target-priority", "How to select the player to target.", { "LowestDistance", "HighestDistance", "LowestHealth", "HighestHealth", "ClosestAngle" }, "LowestHealth" },
{ "int", "height", "The height to place anvils at.", 2, 0, 5, 0, 5, 0 },
{ "int", "delay", "The delay in between anvil placements.", 10, 0, nil, 0, 50, 0 },
{ "bool", "place-at-feet", "Automatically places a button or pressure plate at the targets feet to break the anvils.", true },
{ "bool", "multi-place", "Places multiple anvils at once.", true },
{ "bool", "toggle-on-break", "Toggles when the target's helmet slot is empty.", false },
{ "bool", "rotate", "Automatically rotates towards the position anvils/pressure plates/buttons are placed.", true },
} },
},
["auto-armor"] = {
{ "General", {
{ "enum", "preferred-protection", "Which type of protection to prefer.", { "Protection", "BlastProtection", "FireProtection", "ProjectileProtection" }, "Protection" },
{ "int", "swap-delay", "The delay between equipping armor pieces.", 1, 0, nil, 0, 5, 0 },
{ "list", "avoided-enchantments", "Enchantments that should be avoided.", "ENCHANTMENTS", { "Binding Curse", "Frost Walker" } },
{ "bool", "blast-prot-leggings", "Uses blast protection for leggings regardless of preferred protection.", true },
{ "bool", "anti-break", "Takes off armor if it is about to break.", false },
{ "bool", "ignore-elytra", "Will not replace your elytra if you have it equipped.", true },
} },
},
["auto-breed"] = {
{ "General", {
{ "list", "entities", "Entities to breed.", "ENTITIES", { "Horse", "Donkey", "Cow", "Mooshroom", "Sheep", "Pig", "Chicken", "Wolf", "Cat", "Ocelot", "Rabbit", "Llama", "Turtle", "Panda", "Fox", "Bee", "Strider", "Hoglin" } },
{ "double", "range", "How far away the animals can be to be bred.", 4.5, 0, nil, 0, 10, 3 },
{ "enum", "hand-for-breeding", "The hand to use for breeding.", { "MAIN_HAND" }, "MAIN_HAND" },
{ "enum", "mob-age-filter", "Determines the age of the mobs to target (baby, adult, or both).", { "Baby", "Adult", "Both" }, "Adult" },
{ "bool", "continuous-breeding", "Whether to feed the same animal again after a certain time period.", false },
{ "int", "breeding-interval", "Determines how often the same animal is fed in ticks.", 6600, 1, nil, 1, 24000, 0 },
} },
},
["auto-brewer"] = {
{ "General", {
{ "list", "potion", "The type of potion to brew.", "EFFECTS", {  } },
} },
},
["auto-city"] = {
{ "General", {
{ "double", "target-range", "The radius in which players get targeted.", 5.5, 0, nil, 0, 7, 3 },
{ "double", "break-range", "How close a block must be to you to be considered.", 4.5, 0, nil, 0, 6, 3 },
{ "enum", "switch-mode", "How to switch to a pickaxe.", { "Normal", "Silent" }, "Normal" },
{ "bool", "support", "If there is no block below a city block it will place one before mining.", true },
{ "double", "place-range", "How far away to try and place a block.", 4.5, 0, nil, 0, 6, 3 },
{ "bool", "rotate", "Automatically rotates you towards the city block.", true },
{ "bool", "chat-info", "Whether the module should send messages in chat.", true },
} },
{ "Render", {
{ "bool", "swing-hand", "Whether to render your hand swinging.", false },
{ "bool", "render-block", "Whether to render the block being broken.", true },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The side color of the rendering.", 225, 0, 0, 75 },
{ "color", "line-color", "The line color of the rendering.", 225, 0, 0, 255 },
} },
},
["auto-clicker"] = {
{ "General", {
{ "bool", "while-in-screens", "Whether to click while a screen is open.", true },
{ "enum", "mode-left", "The method of clicking for left clicks.", { "Disabled", "Hold", "Press" }, "Press" },
{ "int", "delay-left", "The amount of delay between left clicks in ticks.", 2, 0, nil, 0, 60, 0 },
{ "enum", "mode-right", "The method of clicking for right clicks.", { "Disabled", "Hold", "Press" }, "Press" },
{ "int", "delay-right", "The amount of delay between right clicks in ticks.", 2, 0, nil, 0, 60, 0 },
} },
},
["auto-eat"] = {
{ "General", {
{ "list", "blacklist", "Which items to not eat.", "ITEMS", { "Enchanted Golden Apple", "Golden Apple", "Chorus Fruit", "Poisonous Potato", "Pufferfish", "Chicken", "Rotten Flesh", "Spider Eye", "Suspicious Stew" } },
{ "bool", "pause-auras", "Pauses all auras when eating.", true },
{ "bool", "pause-baritone", "Pause baritone when eating.", true },
{ "bool", "search-inventory", "Search the full inventory for food, not only the hotbar.", false },
{ "enum", "food-priority", "Which aspect of the food to prioritise selecting for.", { "Combined", "Hunger", "Saturation" }, "Saturation" },
} },
{ "Threshold", {
{ "enum", "threshold-mode", "The threshold mode to trigger auto eat.\n'Both' == health AND hunger, 'Any' == health OR hunger", { "Health", "Hunger", "Any", "Both" }, "Any" },
{ "double", "health-threshold", "The level of health you eat at.", 10, 1, 19, 1, 19, 3 },
{ "int", "hunger-threshold", "The level of hunger you eat at.", 16, 1, 19, 1, 19, 0 },
} },
},
["auto-exp"] = {
{ "General", {
{ "enum", "mode", "Which items to repair.", { "Armor", "Hands", "Both" }, "Both" },
{ "bool", "replenish", "Automatically replenishes exp into a selected hotbar slot.", true },
{ "bool", "only-on-ground", "Only throw when the player is on the ground.", false },
{ "int", "exp-slot", "The slot to replenish exp into.", 6, 1, 9, 1, 9, 0 },
{ "int", "min-threshold", "The minimum durability percentage that an item needs to fall to, to be repaired.", 30, 1, 100, 1, 100, 0 },
{ "int", "max-threshold", "The maximum durability percentage to repair items to.", 80, 1, 100, 1, 100, 0 },
} },
},
["auto-fish"] = {
{ "General", {
{ "bool", "auto-switch", "Automatically switch to a fishing rod.", true },
{ "bool", "anti-break", "Avoid using rods that would break if they were cast.", true },
{ "bool", "auto-cast", "Automatically cast the fishing rod.", true },
{ "int", "cast-delay", "How long to wait between recasts if the bobber fails to land in water.", 14, 1, nil, 1, 60, 0 },
{ "int", "cast-delay-variance", "Maximum amount of randomness added to cast delay.", 0, 0, nil, 0, 30, 0 },
{ "int", "catch-delay", "How long to wait after hooking a fish to reel it in.", 6, 1, nil, 1, 20, 0 },
{ "int", "catch-delay-variance", "Maximum amount of randomness added to catch delay.", 0, 0, nil, 0, 10, 0 },
} },
},
["auto-gap"] = {
{ "General", {
{ "bool", "allow-egap", "Allow eating E-Gaps over Gaps if found.", true },
{ "bool", "always", "If it should always eat.", false },
{ "bool", "pause-auras", "Pauses all auras when eating.", true },
{ "bool", "pause-baritone", "Pause baritone when eating.", true },
} },
{ "Potions", {
{ "bool", "before-expiry", "If it should eat before potion effects expire.", false },
{ "int", "expiry-threshold", "Time in ticks before the potion effect expires to start eating.", 60, 0, nil, 0, 200, 0 },
{ "bool", "potions-regeneration", "If it should eat when Regeneration runs out.", false },
{ "bool", "potions-fire-resistance", "If it should eat when Fire Resistance runs out. Requires E-Gaps.", true },
{ "bool", "potions-absorption", "If it should eat when Absorption runs out. Requires E-Gaps.", false },
} },
{ "Health", {
{ "bool", "health-enabled", "If it should eat when health drops below threshold.", true },
{ "int", "health-threshold", "Health threshold to eat at. Includes absorption.", 20, 0, nil, 0, 40, 0 },
} },
},
["auto-jump"] = {
{ "General", {
{ "enum", "mode", "The method of jumping.", { "Jump", "LowHop" }, "Jump" },
{ "enum", "jump-if", "Jump if.", { "Sprinting", "Walking", "Always" }, "Always" },
{ "double", "velocity-height", "The distance that velocity mode moves you.", 0.25, 0, nil, 0, 2, 3 },
} },
},
["auto-log"] = {
{ "General", {
{ "int", "health", "Automatically disconnects when health is lower or equal to this value. Set to 0 to disable.", 6, 0, 19, 0, 19, 0 },
{ "bool", "predict-incoming-damage", "Disconnects when it detects you're about to take enough damage to set you under the 'health' setting.", true },
{ "int", "totem-pops", "Disconnects when you have popped this many totems. Set to 0 to disable.", 0, 0, nil, 0, 10, 0 },
{ "bool", "only-trusted", "Disconnects when a player not on your friends list appears in render distance.", false },
{ "bool", "32K", "Disconnects when a player near you can instantly kill you.", false },
{ "bool", "smart-toggle", "Disables Auto Log after a low-health logout. WILL re-enable once you heal.", false },
{ "bool", "toggle-off", "Disables Auto Log after usage.", true },
{ "bool", "toggle-auto-reconnect", "Whether to disable Auto Reconnect after a logout.", true },
} },
{ "Entities", {
{ "list", "entities", "Disconnects when a specified entity is present within a specified range.", "ENTITIES", { "End Crystal" } },
{ "bool", "use-total-count", "Toggle between counting the total number of all selected entities or each entity individually.", true },
{ "int", "combined-entity-threshold", "The minimum total number of selected entities that must be near you before disconnection occurs.", 10, 1, nil, 1, 32, 0 },
{ "int", "individual-entity-threshold", "The minimum number of entities individually that must be near you before disconnection occurs.", 2, 1, nil, 1, 16, 0 },
{ "int", "range", "How close an entity has to be to you before you disconnect.", 5, 1, nil, 1, 16, 0 },
} },
},
["auto-mend"] = {
{ "General", {
{ "list", "blacklist", "Item blacklist.", "ITEMS", {  } },
{ "bool", "force", "Replaces item in offhand even if there is some other non-repairable item.", false },
{ "bool", "auto-disable", "Automatically disables when there are no more items to repair.", true },
} },
},
["auto-mount"] = {
{ "General", {
{ "bool", "check-saddle", "Checks if the entity contains a saddle before mounting.", false },
{ "bool", "rotate", "Faces the entity you mount.", true },
{ "list", "entities", "Rideable entities.", "ENTITIES", {  } },
} },
},
["auto-nametag"] = {
{ "General", {
{ "list", "entities", "Which entities to nametag.", "ENTITIES", {  } },
{ "double", "range", "The maximum range an entity can be to be nametagged.", 5, 0, nil, 0, 6, 3 },
{ "enum", "priority", "Priority sort", { "LowestDistance", "HighestDistance", "LowestHealth", "HighestHealth", "ClosestAngle" }, "LowestDistance" },
{ "bool", "renametag", "Allows already nametagged entities to be renamed.", true },
{ "bool", "rotate", "Automatically faces towards the mob being nametagged.", true },
} },
},
["auto-reconnect"] = {
{ "General", {
{ "double", "delay", "The amount of seconds to wait before reconnecting to the server.", 3.5, 0, nil, 0, 10, 1 },
{ "bool", "hide-buttons", "Will hide the buttons related to Auto Reconnect.", false },
} },
},
["auto-replenish"] = {
{ "General", {
{ "int", "min-count", "Replenish a slot when it reaches this item count.", 8, 1, nil, 1, 63, 0 },
{ "int", "delay", "How long in ticks to wait between replenishing your hotbar.", 1, 0, nil, 0, 10, 0 },
{ "bool", "offhand", "Whether or not to replenish items in your offhand.", true },
{ "bool", "unstackable", "Replenish unstackable items.", true },
{ "bool", "same-enchants", "Only replace unstackables with items that have the same enchants.", true },
{ "bool", "search-hotbar", "Combine stacks in your hotbar/offhand as a last resort.", false },
{ "list", "excluded-items", "Items that won't be replenished.", "ITEMS", {  } },
} },
},
["auto-shearer"] = {
{ "General", {
{ "double", "distance", "The maximum distance the sheep have to be to be sheared.", 5.0, 0.0, nil, 0, 10, 3 },
{ "bool", "anti-break", "Prevents shears from being broken.", false },
{ "bool", "rotate", "Automatically faces towards the animal being sheared.", true },
} },
},
["auto-sign"] = {
{ "General", {
{ "int", "delay", "The tick delay between sign update packets.", 10, 0, 100, 0, 100, 0 },
} },
},
["auto-smelter"] = {
{ "General", {
{ "list", "fuel-items", "Items to use as fuel", "ITEMS", { "Coal", "Charcoal" } },
{ "int", "fuel-items-per-refill", "How many fuel items to put into the furnace each time it refills", 64, 1, 64, 1, 16, 0 },
{ "list", "smeltable-items", "Items to smelt", "ITEMS", { "Iron Ore", "Gold Ore", "Copper Ore", "Raw Iron", "Raw Copper", "Raw Gold" } },
{ "bool", "disable-when-out-of-items", "Disable the module when you run out of items", true },
{ "bool", "auto-close", "", false },
} },
},
["auto-tool"] = {
{ "General", {
{ "enum", "prefer", "Either to prefer Silk Touch, Fortune, or none.", { "None", "Fortune", "SilkTouch" }, "Fortune" },
{ "bool", "silk-touch-for-ender-chest", "Mines Ender Chests only with the Silk Touch enchantment.", true },
{ "bool", "fortune-for-ores-and-crops", "Mines Ores and crops only with the Fortune enchantment.", false },
{ "bool", "anti-break", "Stops you from breaking your tool.", false },
{ "int", "anti-break-percentage", "The durability percentage to stop using a tool.", 10, 1, 100, 1, 100, 0 },
{ "bool", "switch-back", "Switches your hand to whatever was selected when releasing your attack key.", false },
} },
{ "Whitelist", {
{ "enum", "list-mode", "Selection mode.", { "Whitelist", "Blacklist", "None" }, "Blacklist" },
{ "list", "whitelist", "The tools you want to use.", "ITEMS", {  } },
{ "list", "blacklist", "The tools you don't want to use.", "ITEMS", {  } },
} },
},
["auto-totem"] = {
{ "General", {
{ "enum", "mode", "Determines when to hold a totem, strict will always hold.", { "Smart", "Strict" }, "Smart" },
{ "int", "delay", "The ticks between slot movements.", 0, 0, nil, 0, 10, 0 },
{ "int", "health", "The health to hold a totem at.", 10, 0, 36, 0, 36, 0 },
{ "bool", "elytra", "Will always hold a totem when flying with elytra.", true },
{ "bool", "fall", "Will hold a totem when fall damage could kill you.", true },
{ "bool", "explosion", "Will hold a totem when explosion damage could kill you.", true },
} },
},
["auto-trap"] = {
{ "General", {
{ "list", "whitelist", "Which blocks to use.", "BLOCKS", { "Obsidian", "Crying Obsidian" } },
{ "double", "place-range", "The range at which blocks can be placed.", 4, 0, nil, 0, 6, 3 },
{ "double", "walls-range", "Range in which to place when behind blocks.", 4, 0, nil, 0, 6, 3 },
{ "enum", "target-priority", "How to select the player to target.", { "LowestDistance", "HighestDistance", "LowestHealth", "HighestHealth", "ClosestAngle" }, "LowestHealth" },
{ "double", "target-range", "The maximum distance to target players.", 3, 0, nil, 0, 10, 3 },
{ "int", "place-delay", "How many ticks between block placements.", 1, nil, nil, 0, 10, 0 },
{ "int", "blocks-per-tick", "How many blocks to place in one tick.", 1, 1, nil, 1, 10, 0 },
{ "enum", "top-blocks", "Which blocks to place on the top half of the target.", { "Full", "Top", "Face", "None" }, "Full" },
{ "enum", "bottom-blocks", "Which blocks to place on the bottom half of the target.", { "Single", "Platform", "Full", "None" }, "Platform" },
{ "bool", "self-toggle", "Turns off after placing all blocks.", true },
{ "bool", "rotate", "Rotates towards blocks when placing.", true },
} },
{ "Render", {
{ "bool", "render", "Renders an overlay where blocks will be placed.", true },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The side color of the target block rendering.", 197, 137, 232, 10 },
{ "color", "line-color", "The line color of the target block rendering.", 197, 137, 232, 255 },
{ "color", "next-side-color", "The side color of the next block to be placed.", 227, 196, 245, 10 },
{ "color", "next-line-color", "The line color of the next block to be placed.", 5, 139, 221, 255 },
} },
},
["auto-walk"] = {
{ "General", {
{ "enum", "mode", "Walking mode.", { "Simple", "Smart" }, "Smart" },
{ "enum", "simple-direction", "The direction to walk in simple mode.", { "Forwards", "Backwards", "Left", "Right" }, "Forwards" },
{ "bool", "disable-on-input", "Disable module on manual movement input", false },
{ "bool", "disable-on-y-change", "Disable module if player moves vertically", false },
{ "bool", "no-unloaded-chunks", "Do not allow movement into unloaded chunks", true },
} },
},
["auto-wasp"] = {
{ "General", {
{ "double", "horizontal-speed", "Horizontal elytra speed.", 2.0, nil, nil, 0, 10, 3 },
{ "double", "vertical-speed", "Vertical elytra speed.", 3.0, nil, nil, 0, 10, 3 },
{ "bool", "avoid-landing", "Will try to avoid landing if your target is on the ground.", true },
{ "bool", "predict-movement", "Tries to predict the targets position according to their movement.", true },
{ "bool", "only-friends", "Will only follow friends.", false },
{ "enum", "action-on-target-loss", "What to do if you lose the target.", { "TOGGLE", "CHOOSE_NEW_TARGET", "DISCONNECT" }, "TOGGLE" },
} },
},
["auto-weapon"] = {
{ "General", {
{ "enum", "weapon", "What type of weapon to use.", { "Sword", "Axe" }, "Sword" },
{ "int", "threshold", "If the non-preferred weapon produces this much damage this will favor it over your preferred weapon.", 4, nil, nil, 0, 10, 0 },
{ "bool", "anti-break", "Prevents you from breaking your weapon.", false },
} },
},
["auto-web"] = {
{ "General", {
{ "double", "place-range", "The range at which webs can be placed.", 4, 0, nil, 0, 6, 3 },
{ "double", "walls-range", "Range in which to place webs when behind blocks.", 4, 0, nil, 0, 6, 3 },
{ "enum", "target-priority", "How to filter targets within range.", { "LowestDistance", "HighestDistance", "LowestHealth", "HighestHealth", "ClosestAngle" }, "LowestDistance" },
{ "double", "target-range", "The maximum distance to target players.", 10, 0, nil, 0, 30, 3 },
{ "bool", "predict-movement", "Predict target movement to account for ping.", true },
{ "double", "ticks-to-predict", "How many ticks ahead we should predict for.", 10, 1, nil, 1, 30, 3 },
{ "bool", "doubles", "Places webs in the target's upper hitbox as well as the lower hitbox.", false },
{ "bool", "rotate", "Rotates towards the webs when placing.", true },
} },
{ "Render", {
{ "bool", "render", "Renders an overlay where webs are placed.", true },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The side color of the placed web rendering.", 239, 231, 244, 31 },
{ "color", "line-color", "The line color of the placed web rendering.", 255, 255, 255, 255 },
} },
},
["bed-aura"] = {
{ "General", {
{ "int", "delay", "The delay between placing beds in ticks.", 9, 0, nil, 0, 20, 0 },
{ "bool", "strict-direction", "Only places beds in the direction you are facing.", false },
} },
{ "Targeting", {
{ "double", "target-range", "The range at which players can be targeted.", 4, 0, nil, 0, 5, 3 },
{ "enum", "target-priority", "How to filter targets within range.", { "LowestDistance", "HighestDistance", "LowestHealth", "HighestHealth", "ClosestAngle" }, "LowestHealth" },
{ "double", "min-damage", "The minimum damage to inflict on your target.", 7, 0, 36, 0, 36, 3 },
{ "double", "max-self-damage", "The maximum damage to inflict on yourself.", 7, 0, 36, 0, 36, 3 },
{ "bool", "anti-suicide", "Will not place and break beds if they will kill you.", true },
} },
{ "Inventory", {
{ "bool", "auto-move", "Moves beds into a selected hotbar slot.", false },
{ "int", "auto-move-slot", "The slot auto move moves beds to.", 9, 1, 9, 1, 9, 0 },
{ "bool", "auto-switch", "Switches to and from beds automatically.", true },
} },
{ "Pause", {
{ "bool", "pause-on-eat", "Pauses while eating.", true },
{ "bool", "pause-on-drink", "Pauses while drinking.", true },
{ "bool", "pause-on-mine", "Pauses while mining.", true },
} },
{ "Render", {
{ "bool", "swing", "Whether to swing hand client-side.", true },
{ "bool", "render", "Renders the block where it is placing a bed.", true },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The side color for positions to be placed.", 15, 255, 211, 75 },
{ "color", "line-color", "The line color for positions to be placed.", 15, 255, 211, 255 },
} },
},
["better-chat"] = {
{ "General", {
{ "bool", "annoy", "Makes your messages aNnOyInG.", false },
{ "bool", "fancy-chat", "Makes your messages fancy.", false },
{ "bool", "timestamps", "Adds client-side time stamps to the beginning of chat messages.", false },
{ "bool", "show-seconds", "Shows seconds in the chat message timestamps", false },
{ "bool", "player-heads", "Displays player heads next to their messages.", true },
{ "bool", "coords-protection", "Prevents you from sending messages in chat that may contain coordinates.", true },
{ "bool", "keep-history", "Prevents the chat history from being cleared when disconnecting.", true },
} },
{ "Filter", {
{ "bool", "anti-spam", "Blocks duplicate messages from filling your chat.", true },
{ "int", "depth", "How many messages to filter.", 20, 1, nil, 1, 10, 0 },
{ "bool", "anti-clear", "Prevents servers from clearing chat.", true },
{ "bool", "filter-regex", "Filter out chat messages that match the regex filter.", false },
{ "text", "regex-filter", "Regex filter used for filtering chat messages.", "" },
} },
{ "Longer Chat", {
{ "bool", "infinite-chat-box", "Lets you type infinitely long messages.", true },
{ "bool", "longer-chat-history", "Extends chat length.", true },
{ "int", "extra-lines", "The amount of extra chat lines.", 1000, 0, nil, 0, 1000, 0 },
} },
{ "Prefix", {
{ "bool", "prefix", "Adds a prefix to your chat messages.", false },
{ "bool", "random", "Uses a random number as your prefix.", false },
{ "text", "text", "The text to add as your prefix.", "> " },
{ "bool", "small-caps", "Uses small caps in the prefix.", false },
} },
{ "Suffix", {
{ "bool", "suffix", "Adds a suffix to your chat messages.", false },
{ "bool", "random", "Uses a random number as your suffix.", false },
{ "text", "text", "The text to add as your suffix.", " | meteor on crack!" },
{ "bool", "small-caps", "Uses small caps in the suffix.", true },
} },
},
["better-tab"] = {
{ "General", {
{ "int", "tablist-size", "How many players in total to display in the tablist.", 100, 1, nil, 1, 1000, 0 },
{ "int", "column-height", "How many players to display in each column.", 20, 1, nil, 1, 1000, 0 },
{ "bool", "highlight-self", "Highlights yourself in the tablist.", true },
{ "color", "self-color", "The color to highlight your name with.", 250, 130, 30, 255 },
{ "bool", "highlight-friends", "Highlights friends in the tablist.", true },
{ "bool", "accurate-latency", "Shows latency as a number in the tablist.", true },
{ "bool", "gamemode", "Display gamemode next to the nick.", false },
} },
},
["better-tooltips"] = {
{ "General", {
{ "enum", "display-when", "When to display previews.", { "Keybind", "Always" }, "Keybind" },
{ "key", "keybind", "The bind for keybind mode." },
{ "bool", "open-contents", "Opens a GUI window with the inventory of the storage block or book when you click the item.", true },
{ "key", "keybind", "Key to open contents (containers, books, etc.) when pressed on items." },
{ "bool", "pause-in-creative", "Pauses middle click open while the player is in creative mode.", true },
} },
{ "Previews", {
{ "bool", "containers", "Shows a preview of a containers when hovering over it in an inventory.", true },
{ "bool", "compact-shulker-tooltip", "Compacts the lines of the shulker tooltip.", true },
{ "bool", "echests", "Shows a preview of your echest when hovering over it in an inventory.", true },
{ "bool", "maps", "Shows a preview of a map when hovering over it in an inventory.", true },
{ "double", "map-scale", "The scale of the map preview.", 1, 0.001, nil, 0.001, 1, 3 },
{ "bool", "books", "Shows contents of a book when hovering over it in an inventory.", true },
{ "bool", "banners", "Shows banners' patterns when hovering over it in an inventory. Also works with shields.", true },
{ "bool", "entities-in-buckets", "Shows entities in buckets when hovering over it in an inventory.", true },
{ "bool", "bundles", "Shows a preview of bundle contents when hovering over it in an inventory.", true },
{ "bool", "food-info", "Shows hunger and saturation values for food items.", true },
} },
{ "Other", {
{ "bool", "byte-size", "Displays an item's size in bytes in the tooltip.", true },
{ "enum", "byte-size-format", "The format by which to display the item's byte size.", { "Bytes", "Kilobytes", "Megabytes", "Dynamic" }, "Dynamic" },
{ "bool", "status-effects", "Adds list of status effects to tooltips of food items.", true },
} },
{ "Hide Flags", {
{ "bool", "tooltip", "Show the tooltip when it's hidden.", false },
{ "bool", "tooltip-components", "Shows tooltip components when they're hidden - e.g. enchantments, attributes, lore, etc.", false },
} },
},
["blink"] = {
{ "General", {
{ "bool", "render-original", "Renders your player model at the original position.", true },
{ "int", "pulse-delay", "After the duration in ticks has elapsed, send all packets and start blinking again. 0 to disable.", 0, 0, nil, 0, 60, 0 },
{ "key", "cancel-blink", "Cancels sending packets and sends you back to your original position." },
} },
},
["block-esp"] = {
{ "General", {
{ "list", "blocks", "Blocks to search for.", "BLOCKS", {  } },
{ "bool", "tracers", "Render tracer lines.", false },
} },
},
["block-selection"] = {
{ "General", {
{ "bool", "advanced", "Shows a more advanced outline on different types of shape blocks.", true },
{ "bool", "single-side", "Only renders the side you are looking at.", false },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The side color.", 255, 255, 255, 50 },
{ "color", "line-color", "The line color.", 255, 255, 255, 255 },
{ "bool", "hide-when-inside-block", "Hide selection when inside target block.", true },
} },
},
["blur"] = {
{ "General", {
{ "int", "strength", "How strong the blur should be.", 5, 1, 20, 1, 20, 0 },
{ "int", "fade-time", "How long the fade will last in milliseconds.", 100, 0, nil, 0, 500, 0 },
} },
{ "Screens", {
{ "bool", "meteor", "Applies blur to Meteor screens.", true },
{ "bool", "inventories", "Applies blur to inventory screens.", true },
{ "bool", "chat", "Applies blur when in chat.", false },
{ "bool", "other", "Applies blur to all other screen types.", true },
} },
},
["book-bot"] = {
{ "General", {
{ "enum", "mode", "What kind of text to write.", { "File", "Random" }, "Random" },
{ "enum", "random-type", "What kind of random to use.", { "Ascii", "Utf8", "PaperMC" }, "Utf8" },
{ "int", "pages", "The number of pages to write per book.", 50, 1, 100, 1, 100, 0 },
{ "int", "characters", "How many characters to write per page.", 128, 1, 1024, 1, 1024, 0 },
{ "int", "delay", "The amount of delay between writing books.", 20, 1, nil, 1, 200, 0 },
{ "bool", "sign", "Whether to sign the book.", true },
{ "text", "name", "The name you want to give your books.", "Meteor on Crack!" },
{ "bool", "append-count", "Whether to append the number of the book to the title.", true },
{ "bool", "word-wrap", "Prevents words from being cut in the middle of lines.", true },
} },
},
["boss-stack"] = {
{ "General", {
{ "bool", "stack", "Stacks boss bars and adds a counter to the text.", true },
{ "bool", "hide-name", "Hides the names of boss bars.", false },
{ "double", "bar-spacing", "The spacing reduction between each boss bar.", 10, 0, nil, 0, 10, 3 },
} },
},
["bow-aimbot"] = {
{ "General", {
{ "double", "range", "The maximum range the entity can be to aim at it.", 20, 0, 100, 0, 100, 3 },
{ "list", "entities", "Entities to attack.", "ENTITIES", {  } },
{ "enum", "priority", "What type of entities to target.", { "LowestDistance", "HighestDistance", "LowestHealth", "HighestHealth", "ClosestAngle" }, "LowestHealth" },
{ "bool", "babies", "Whether or not to attack baby variants of the entity.", true },
{ "bool", "nametagged", "Whether or not to attack mobs with a name tag.", false },
{ "bool", "pause-on-combat", "Freezes Baritone temporarily until you released the bow.", false },
} },
},
["bow-spam"] = {
{ "General", {
{ "int", "charge", "How long to charge the bow before releasing in ticks.", 5, 4, 20, 4, 20, 0 },
{ "bool", "when-holding-right-click", "Works only when holding right click.", false },
} },
{ "Crossbows", {
{ "bool", "spam-crossbows", "Whether to spam loaded crossbows; takes priority over charging bows.", true },
{ "int", "crossbow-delay", "Delay between shooting crossbows in ticks.", 10, 0, nil, 0, 20, 0 },
{ "bool", "search-inventory", "Whether to search your inventory to find loaded crossbows.", true },
} },
},
["breadcrumbs"] = {
{ "General", {
{ "color", "color", "The color of the Breadcrumbs trail.", 225, 25, 25, 255 },
{ "int", "max-sections", "The maximum number of sections.", 1000, 1, nil, 1, 5000, 0 },
{ "double", "section-length", "The section length in blocks.", 0.5, 0, nil, 0, 1, 3 },
} },
},
["break-delay"] = {
{ "General", {
{ "int", "cooldown", "Block break cooldown in ticks.", 0, 0, nil, 0, 5, 0 },
{ "bool", "no-insta-break", "Prevents you from misbreaking blocks if you can instantly break them.", false },
} },
},
["break-indicators"] = {
{ "General", {
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "bool", "packet-mine", "Whether or not to render blocks being packet mined.", true },
{ "color", "start-side-color", "The side color for the non-broken block.", 25, 252, 25, 150 },
{ "color", "start-line-color", "The line color for the non-broken block.", 25, 252, 25, 150 },
{ "color", "end-side-color", "The side color for the fully-broken block.", 255, 25, 25, 150 },
{ "color", "end-line-color", "The line color for the fully-broken block.", 255, 25, 25, 150 },
} },
},
["burrow"] = {
{ "General", {
{ "enum", "block-to-use", "The block to use for Burrow.", { "EChest", "Obsidian", "Anvil", "Held" }, "EChest" },
{ "bool", "instant", "Jumps with packets rather than vanilla jump.", true },
{ "bool", "automatic", "Automatically burrows on activate rather than waiting for jump.", true },
{ "double", "trigger-height", "How high you have to jump before a rubberband is triggered.", 1.12, 0.01, 1.4, 0.01, 1.4, 3 },
{ "double", "rubberband-height", "How far to attempt to cause rubberband.", 12, nil, nil, -30, 30, 3 },
{ "double", "timer", "Timer override.", 1, 0.01, nil, 0.01, 10, 3 },
{ "bool", "only-in-holes", "Stops you from burrowing when not in a hole.", false },
{ "bool", "center", "Centers you to the middle of the block before burrowing.", true },
{ "bool", "rotate", "Faces the block you place server-side.", true },
} },
},
["camera-tweaks"] = {
{ "General", {
{ "bool", "clip", "Allows the camera to clip through blocks.", true },
{ "double", "camera-distance", "The distance the third person camera is from the player.", 4, 0, nil, 0, 10, 3 },
} },
{ "Scrolling", {
{ "bool", "scrolling", "Allows you to scroll to change camera distance.", true },
{ "key", "bind", "Binds camera distance scrolling to a key." },
{ "double", "sensitivity", "Sensitivity of the scroll wheel when changing the cameras distance.", 1, 0.01, nil, 0.01, 10, 3 },
} },
},
["chams"] = {
{ "Through Walls", {
{ "list", "entities", "Select entities to show through walls.", "ENTITIES", {  } },
{ "enum", "shader", "Renders a shader over of the entities.", { "Image", "None" }, "Image" },
{ "color", "color", "The color that the shader is drawn with.", 255, 255, 255, 150 },
{ "bool", "ignore-self", "Ignores yourself drawing the player.", true },
} },
{ "Players", {
{ "bool", "players", "Enables model tweaks for players.", false },
{ "bool", "ignore-self", "Ignores yourself when tweaking player models.", false },
{ "bool", "texture", "Enables player model textures.", false },
{ "color", "color", "The color of player models.", 198, 135, 254, 150 },
{ "double", "scale", "Players scale.", 1.0, 0.0, nil, 0, 10, 3 },
} },
{ "Crystals", {
{ "bool", "crystals", "Enables model tweaks for end crystals.", false },
{ "double", "scale", "Crystal scale.", 0.6, 0, nil, 0, 10, 3 },
{ "double", "bounce", "How high crystals bounce.", 0.6, 0.0, nil, 0, 10, 3 },
{ "double", "rotation-speed", "Multiplies the rotation speed of the crystal.", 0.3, 0, nil, 0, 10, 3 },
{ "bool", "texture", "Whether to render crystal model textures.", true },
{ "color", "crystal-color", "The color of the of the crystal.", 198, 135, 254, 255 },
} },
{ "Hand", {
{ "bool", "enabled", "Enables tweaks of hand rendering.", false },
{ "bool", "texture", "Whether to render hand textures.", false },
{ "color", "hand-color", "The color of your hand.", 198, 135, 254, 150 },
} },
},
["chest-swap"] = {
{ "General", {
{ "enum", "chestplate", "Which type of chestplate to swap to.", { "Diamond", "Netherite", "PreferDiamond", "PreferNetherite" }, "PreferNetherite" },
{ "bool", "stay-on", "Stays on and activates when you turn it off.", false },
{ "bool", "close-inventory", "Sends inventory close after swap.", true },
} },
},
["city-esp"] = {
{ "Render", {
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The side color of the rendering.", 225, 0, 0, 75 },
{ "color", "line-color", "The line color of the rendering.", 225, 0, 0, 255 },
} },
},
["collisions"] = {
{ "General", {
{ "list", "blocks", "What blocks should be added collision box.", "BLOCKS", {  } },
{ "bool", "magma", "Prevents you from walking over magma blocks.", false },
{ "bool", "unloaded-chunks", "Stops you from going into unloaded chunks.", false },
{ "bool", "ignore-border", "Removes world border collision.", false },
} },
},
["criticals"] = {
{ "General", {
{ "enum", "mode", "The mode on how Criticals will function.", { "None", "Packet", "UpdatedNCP", "OldNCP", "Jump", "MiniJump" }, "Packet" },
{ "bool", "only-killaura", "Only performs crits when using killaura.", false },
} },
{ "Mace", {
{ "bool", "smash-attack", "Will always perform smash attacks when using a mace.", true },
{ "double", "additional-height", "The amount of additional height to spoof. More height means more damage.", 0.0, 0, nil, 0, 100, 3 },
} },
},
["crystal-aura"] = {
{ "General", {
{ "double", "target-range", "Range in which to target players.", 10, 0, nil, 0, 16, 3 },
{ "bool", "predict-movement", "Predicts target movement.", false },
{ "double", "min-damage", "Minimum damage the crystal needs to deal to your target.", 6, 0, nil, 0, 10, 3 },
{ "double", "max-damage", "Maximum damage crystals can deal to yourself.", 6, 0, 36, 0, 36, 3 },
{ "bool", "anti-suicide", "Will not place and break crystals if they will kill you.", true },
{ "bool", "ignore-nakeds", "Ignore players with no items.", false },
{ "bool", "rotate", "Rotates server-side towards the crystals being hit/placed.", true },
{ "enum", "yaw-steps-mode", "When to run the yaw steps check.", { "Break", "All" }, "Break" },
{ "double", "yaw-steps", "Maximum number of degrees its allowed to rotate in one tick.", 180, 1, 180, 1, 10, 3 },
{ "list", "entities", "Entities to attack.", "ENTITIES", { "Player", "Warden", "Wither" } },
} },
{ "Switch", {
{ "enum", "auto-switch", "Switches to crystals in your hotbar once a target is found.", { "Normal", "Silent", "None" }, "Normal" },
{ "int", "switch-delay", "The delay in ticks to wait to break a crystal after switching hotbar slot.", 0, 0, nil, 0, 10, 0 },
{ "bool", "no-gap-switch", "Won't auto switch if you're holding a gapple.", true },
{ "bool", "no-bow-switch", "Won't auto switch if you're holding a bow.", true },
{ "bool", "anti-weakness", "Switches to tools with so you can break crystals with the weakness effect.", true },
} },
{ "Place", {
{ "bool", "place", "If the CA should place crystals.", true },
{ "int", "place-delay", "The delay in ticks to wait to place a crystal after it's exploded.", 0, 0, nil, 0, 20, 0 },
{ "double", "place-range", "Range in which to place crystals.", 4.5, 0, nil, 0, 6, 3 },
{ "double", "walls-range", "Range in which to place crystals when behind blocks.", 4.5, 0, nil, 0, 6, 3 },
{ "bool", "1.12-placement", "Uses 1.12 crystal placement.", false },
{ "enum", "support", "Places a support block in air if no other position have been found.", { "Disabled", "Accurate", "Fast" }, "Disabled" },
{ "int", "support-delay", "Delay in ticks after placing support block.", 1, 0, nil, 0, 10, 0 },
} },
{ "Face Place", {
{ "bool", "face-place", "Will face-place when target is below a certain health or armor durability threshold.", true },
{ "double", "face-place-health", "The health the target has to be at to start face placing.", 8, 1, nil, 1, 36, 3 },
{ "double", "face-place-durability", "The durability threshold percentage to be able to face-place.", 2, 1, nil, 1, 100, 3 },
{ "bool", "face-place-missing-armor", "Automatically starts face placing when a target misses a piece of armor.", false },
{ "key", "force-face-place", "Starts face place when this button is pressed." },
} },
{ "Break", {
{ "bool", "break", "If the CA should break crystals.", true },
{ "int", "break-delay", "The delay in ticks to wait to break a crystal after it's placed.", 0, 0, nil, 0, 20, 0 },
{ "bool", "smart-delay", "Only breaks crystals when the target can receive damage.", false },
{ "double", "break-range", "Range in which to break crystals.", 4.5, 0, nil, 0, 6, 3 },
{ "double", "walls-range", "Range in which to break crystals when behind blocks.", 4.5, 0, nil, 0, 6, 3 },
{ "bool", "only-own", "Only breaks own crystals.", false },
{ "int", "break-attempts", "How many times to hit a crystal before stopping to target it.", 2, nil, nil, 1, 5, 0 },
{ "int", "ticks-existed", "Amount of ticks a crystal needs to have lived for it to be attacked by CrystalAura.", 0, 0, nil, 0, 10, 0 },
{ "int", "attack-frequency", "Maximum hits to do per second.", 25, 1, nil, 1, 30, 0 },
{ "bool", "fast-break", "Ignores break delay and tries to break the crystal as soon as it's spawned in the world.", true },
} },
{ "Pause", {
{ "enum", "pause-on-use", "Which processes should be paused while using an item.", { "Both", "Place", "Break", "None" }, "Place" },
{ "enum", "pause-on-mine", "Which processes should be paused while mining a block.", { "Both", "Place", "Break", "None" }, "None" },
{ "bool", "pause-on-lag", "Whether to pause if the server is not responding.", true },
{ "list", "pause-modules", "Pauses while any of the selected modules are active.", "MODULES", {  } },
{ "double", "pause-health", "Pauses when you go below a certain health.", 5, 0, 36, 0, 36, 3 },
} },
{ "Render", {
{ "enum", "swing-mode", "How to swing when placing.", { "Offhand", "Mainhand", "None", "Both" }, "Both" },
{ "enum", "render-mode", "The mode to render in.", { "Normal", "Smooth", "Fading", "Gradient", "None" }, "Normal" },
{ "bool", "render-place", "Renders a block overlay over the block the crystals are being placed on.", true },
{ "int", "place-time", "How long to render placements.", 10, 0, nil, 0, 20, 0 },
{ "bool", "render-break", "Renders a block overlay over the block the crystals are broken on.", false },
{ "int", "break-time", "How long to render breaking for.", 13, 0, nil, 0, 20, 0 },
{ "int", "smoothness", "How smoothly the render should move around.", 10, 0, nil, 0, 20, 0 },
{ "double", "height", "How tall the gradient should be.", 0.7, 0, nil, 0, 1, 3 },
{ "int", "render-time", "How long to render placements.", 10, 0, nil, 0, 20, 0 },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The side color of the block overlay.", 255, 255, 255, 45 },
{ "color", "line-color", "The line color of the block overlay.", 255, 255, 255, 255 },
{ "bool", "damage", "Renders crystal damage text in the block overlay.", true },
{ "color", "damage-color", "The color of the damage text.", 255, 255, 255, 255 },
{ "double", "damage-scale", "How big the damage text should be.", 1.25, 1, nil, 1, 4, 3 },
} },
},
["discord-presence"] = {
{ "Line 1", {
{ "text", "line-1-messages", "Messages used for the first line.", "{player} | {server}" },
{ "int", "line-1-update-delay", "How fast to update the first line in ticks.", 200, 10, nil, 10, 200, 0 },
{ "enum", "line-1-select-mode", "How to select messages for the first line.", { "Random", "Sequential" }, "Sequential" },
} },
{ "Line 2", {
{ "text", "line-2-messages", "Messages used for the second line.", "Meteor on Crack! | {round(server.tps, 1)} TPS | Playing on {server.difficulty} difficulty. | {server.player_count} Players online" },
{ "int", "line-2-update-delay", "How fast to update the second line in ticks.", 60, 10, nil, 10, 200, 0 },
{ "enum", "line-2-select-mode", "How to select messages for the second line.", { "Random", "Sequential" }, "Sequential" },
} },
},
["echest-farmer"] = {
{ "General", {
{ "bool", "self-toggle", "Disables when you reach the desired amount of obsidian.", false },
{ "bool", "ignore-existing", "Ignores existing obsidian in your inventory and mines the total target amount.", true },
{ "int", "amount", "The amount of obsidian to farm.", 64, 8, 512, 8, 128, 0 },
} },
{ "Render", {
{ "bool", "swing-hand", "Swing hand client-side.", true },
{ "bool", "render", "Renders a block overlay where the obsidian will be placed.", true },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The color of the sides of the blocks being rendered.", 204, 0, 0, 50 },
{ "color", "line-color", "The color of the lines of the blocks being rendered.", 204, 0, 0, 255 },
} },
},
["elytra-boost"] = {
{ "General", {
{ "bool", "anti-consume", "Prevents fireworks from being consumed when using Elytra Boost.", true },
{ "int", "firework-duration", "The duration of the firework.", 0, 0, 255, 0, 255, 0 },
{ "bool", "play-sound", "Plays the firework sound when a boost is triggered.", true },
{ "key", "keybind", "The keybind to boost." },
} },
},
["elytra-fly"] = {
{ "General", {
{ "enum", "mode", "The mode of flying.", { "Vanilla", "Packet", "Pitch40", "Bounce" }, "Vanilla" },
{ "bool", "auto-take-off", "Automatically takes off when you hold jump without needing to double jump.", false },
{ "double", "fall-multiplier", "Controls how fast will you go down naturally.", 0.01, 0, nil, 0, 10, 3 },
{ "double", "horizontal-speed", "How fast you go forward and backward.", 1, 0, nil, 0, 10, 3 },
{ "double", "vertical-speed", "How fast you go up and down.", 1, 0, nil, 0, 10, 3 },
{ "bool", "acceleration", "", false },
{ "double", "acceleration-step", "", 1, 0.1, 5, 0.1, 5, 3 },
{ "double", "acceleration-start", "", 0, 0.1, nil, 0.1, 10, 3 },
{ "bool", "stop-in-water", "Stops flying in water.", true },
{ "bool", "no-unloaded-chunks", "Stops you from going into unloaded chunks.", true },
{ "bool", "auto-hover", "Automatically hover .3 blocks off ground when holding shift.", false },
{ "bool", "no-crash", "Stops you from going into walls.", false },
{ "int", "crash-look-ahead", "Distance to look ahead when flying.", 5, 1, 15, 1, 10, 0 },
{ "bool", "insta-drop", "Makes you drop out of flight instantly.", false },
{ "double", "pitch40-lower-bounds", "The bottom height boundary for pitch40. You must be at least 40 blocks above this boundary when starting the module.\nAfter descending below this boundary you will start pitching upwards.", 180, -128, nil, 0, 360, 3 },
{ "double", "pitch40-upper-bounds", "The upper height boundary for pitch40. You must be above this boundary when starting the module.\nWhen ascending above this boundary, if you are not already, you will start pitching downwards.", 220, -128, nil, 0, 360, 3 },
{ "double", "pitch40-rotate-speed-up", "The speed for pitch rotation upwards (degrees per tick).", 5.45, 1, nil, 1, 20, 3 },
{ "double", "pitch40-rotate-speed-down", "The speed for pitch rotation downwards (degrees per tick).", 0.9, 0.5, nil, 0.5, 2, 3 },
{ "bool", "auto-jump", "Automatically jumps for you.", true },
{ "enum", "yaw-lock", "Whether to enable yaw lock or not", { "Smart", "Simple", "None" }, "Smart" },
{ "double", "yaw", "The yaw angle to look at when using simple rotation lock in bounce mode.", 0, 0, 360, 0, 360, 3 },
{ "bool", "pitch-lock", "Whether to lock your pitch angle.", true },
{ "double", "pitch", "The pitch angle to look at when using the bounce mode.", 85, 0, 90, 0, 90, 3 },
{ "bool", "restart", "Restarts flying with the elytra when rubberbanding.", true },
{ "int", "restart-delay", "How many ticks to wait before restarting the elytra again after rubberbanding.", 7, 0, nil, 0, 20, 0 },
{ "bool", "sprint-constantly", "Sprints all the time. If turned off, it will only sprint when the player is touching the ground.", true },
{ "bool", "manual-takeoff", "Does not automatically take off.", false },
} },
{ "Inventory", {
{ "bool", "elytra-replace", "Replaces broken elytra with a new elytra.", false },
{ "int", "replace-durability", "The durability threshold your elytra will be replaced at.", 2, nil, nil, 1, 500, 0 },
{ "enum", "chest-swap", "Enables ChestSwap when toggling this module.", { "Always", "Never", "WaitForGround" }, "Never" },
{ "bool", "replenish-fireworks", "Moves fireworks into a selected hotbar slot.", false },
{ "int", "replenish-slot", "The slot auto move moves fireworks to.", 9, 1, 9, 1, 9, 0 },
} },
{ "Autopilot", {
{ "bool", "auto-pilot", "Moves forward while elytra flying.", false },
{ "bool", "use-fireworks", "Uses firework rockets every second of your choice.", false },
{ "double", "firework-delay", "The delay in seconds in between using fireworks if \\\"Use Fireworks\\\" is enabled.", 8, 1, nil, 1, 20, 3 },
{ "double", "minimum-height", "The minimum height for autopilot.", 120, -128, nil, 0, 260, 3 },
} },
},
["enderman-look"] = {
{ "General", {
{ "enum", "look-mode", "How this module behaves.", { "At", "Away" }, "Away" },
{ "bool", "stun-hostiles", "Automatically stares at hostile endermen to stun them in place.", true },
} },
},
["entity-control"] = {
{ "Control", {
{ "list", "entities", "Target entities.", "ENTITIES", {  } },
{ "bool", "spoof-saddle*", "Lets you control rideable entities without them being saddled. Only works on older server versions.", false },
{ "bool", "max-jump", "Sets jump power to maximum.", true },
{ "bool", "lock-yaw", "Locks the Entity's yaw.", true },
{ "bool", "cancel-server-packets", "Cancels incoming vehicle move packets. WILL desync you from the server if you make an invalid movement.", false },
} },
{ "Speed", {
{ "bool", "speed", "Makes you go faster horizontally when riding entities.", false },
{ "double", "horizontal-speed", "Horizontal speed in blocks per second.", 10, 0, nil, 0, 50, 3 },
{ "bool", "only-on-ground", "Use speed only when standing on a block.", false },
{ "bool", "in-water", "Use speed when in water.", true },
} },
{ "Flight", {
{ "bool", "fly", "Allows you to fly with entities.", false },
{ "double", "vertical-speed", "Vertical speed in blocks per second.", 6, 0, nil, 0, 20, 3 },
{ "double", "fall-speed", "How fast you will fall in blocks per second. Set to a small value to prevent fly kicks.", 0, 0, nil, 0, 10, 3 },
{ "bool", "anti-fly-kick", "Whether to prevent the server from kicking you for flying.", true },
{ "int", "delay", "The amount of delay, in ticks, between flying down a bit and return to original position", 40, 1, nil, 1, 80, 0 },
} },
},
["entity-owner"] = {
{ "General", {
{ "double", "scale", "The scale of the text.", 1, 0, nil, 0, 10, 3 },
} },
},
["esp"] = {
{ "General", {
{ "enum", "mode", "Rendering mode.", { "Box", "Wireframe", "2D", "Shader", "Glow" }, "Shader" },
{ "bool", "highlight-target", "highlights the currently targeted entity differently", false },
{ "bool", "target-hitbox", "draw the hitbox of the target entity", true },
{ "int", "outline-width", "The width of the shader outline.", 2, 1, 10, 1, 5, 0 },
{ "double", "glow-multiplier", "Multiplier for glow effect", 3.5, 0, nil, 0, 10, 3 },
{ "bool", "ignore-self", "Ignores yourself drawing the shader.", true },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "double", "fill-opacity", "The opacity of the shape fill.", 0.3, 0, 1, 0, 1, 3 },
{ "double", "fade-distance", "The distance from an entity where the color begins to fade.", 3, 0, nil, 0, 12, 3 },
{ "list", "entities", "Select specific entities.", "ENTITIES", { "Player" } },
{ "enum", "whitelist-mode", "How the Friends whitelist affects ESP.", { "Off", "Only", "Ignore" }, "Off" },
} },
{ "Colors", {
{ "enum", "color-mode", "Determines the colors used for entities.", { "EntityType", "Distance", "Health" }, "EntityType" },
{ "bool", "show-friend-colors", "Whether or not to override the distance/health color of friends with the friend color.", true },
{ "color", "non-living-entity-color", "The color used for non living entities such as dropped items.", 25, 25, 25, 255 },
{ "color", "players-color", "The other player's color.", 255, 255, 255, 255 },
{ "color", "animals-color", "The animal's color.", 25, 255, 25, 255 },
{ "color", "water-animals-color", "The water animal's color.", 25, 25, 255, 255 },
{ "color", "monsters-color", "The monster's color.", 255, 25, 25, 255 },
{ "color", "ambient-color", "The ambient's color.", 25, 25, 25, 255 },
{ "color", "misc-color", "The misc color.", 175, 175, 175, 255 },
{ "color", "target-color", "The target color.", 200, 200, 200, 255 },
{ "color", "target-hitbox-color", "The target hitbox color.", 100, 200, 200, 255 },
} },
},
["excavator"] = {
{ "General", {
{ "key", "selection-bind", "Bind to draw selection." },
{ "bool", "log-selection", "Logs the selection coordinates to the chat.", true },
{ "bool", "keep-active", "Keep the module active after finishing the excavation.", false },
} },
{ "Rendering", {
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The side color.", 255, 255, 255, 50 },
{ "color", "line-color", "The line color.", 255, 255, 255, 255 },
} },
},
["fake-player"] = {
{ "General", {
{ "text", "name", "The name of the fake player.", "seasnail8169" },
{ "bool", "copy-inv", "Copies your inventory to the fake player.", true },
{ "int", "health", "The fake player's default health.", 20, 1, nil, 1, 100, 0 },
} },
},
["fast-climb"] = {
{ "General", {
{ "bool", "timer-mode", "Use timer.", false },
{ "double", "climb-speed", "Your climb speed.", 0.2872, 0.0, nil, 0, 10, 3 },
{ "double", "timer", "The timer value for Timer.", 1.436, 1, nil, 1, 10, 3 },
} },
},
["fast-use"] = {
{ "General", {
{ "enum", "mode", "Which items to fast use.", { "All", "Some" }, "All" },
{ "list", "items", "Which items should fast place work on in \\\"Some\\\" mode.", "ITEMS", {  } },
{ "bool", "blocks", "Fast-places blocks if the mode is \\\"Some\\\" mode.", false },
{ "int", "cooldown", "Fast-use cooldown in ticks.", 0, 0, nil, 0, 4, 0 },
} },
},
["flamethrower"] = {
{ "General", {
{ "double", "distance", "The maximum distance the animal has to be to be roasted.", 5.0, 0.0, nil, 0, 10, 3 },
{ "bool", "anti-break", "Prevents flint and steel from being broken.", false },
{ "bool", "put-out-fire", "Tries to put out the fire when animal is low health, so the items don't burn.", true },
{ "bool", "target-babies", "If checked babies will also be killed.", false },
{ "int", "tick-interval", "", 5, nil, nil, 0, 10, 0 },
{ "bool", "rotate", "Automatically faces towards the animal roasted.", true },
{ "list", "entities", "Entities to cook.", "ENTITIES", { "Pig", "Cow", "Sheep", "Chicken", "Rabbit" } },
} },
},
["flight"] = {
{ "General", {
{ "enum", "mode", "The mode for Flight.", { "Abilities", "Velocity" }, "Abilities" },
{ "double", "speed", "Your speed when flying.", 0.1, 0.0, nil, 0, 10, 3 },
{ "bool", "vertical-speed-match", "Matches your vertical speed to your horizontal speed, otherwise uses vanilla ratio.", false },
{ "bool", "no-sneak", "Prevents you from sneaking while flying.", false },
} },
{ "Anti Kick", {
{ "enum", "mode", "The mode for anti kick.", { "Normal", "Packet", "None" }, "Packet" },
{ "int", "delay", "The amount of delay, in ticks, between flying down a bit and return to original position", 20, 1, nil, 1, 200, 0 },
{ "int", "off-time", "The amount of delay, in ticks, to fly down a bit to reset floating ticks.", 1, 1, nil, 1, 20, 0 },
} },
},
["free-look"] = {
{ "General", {
{ "enum", "mode", "Which entity to rotate.", { "Player", "Camera" }, "Player" },
{ "bool", "toggle-perspective", "Changes your perspective on toggle.", true },
{ "double", "camera-sensitivity", "How fast the camera moves in camera mode.", 8, 0, nil, 0, 10, 3 },
} },
{ "Arrows", {
{ "bool", "arrows-control-opposite", "Allows you to control the other entities rotation with the arrow keys.", true },
{ "double", "arrow-speed", "Rotation speed with arrow keys.", 4, 0, nil, 0, 10, 3 },
} },
},
["freecam"] = {
{ "General", {
{ "double", "speed", "Your speed while in freecam.", 1.0, 0.0, nil, 0, 10, 3 },
{ "double", "speed-scroll-sensitivity", "Allows you to change speed value using scroll wheel. 0 to disable.", 0, 0, nil, 0, 2, 3 },
{ "bool", "stay-sneaking", "If you are sneaking when you enter freecam, whether your player should remain sneaking.", true },
{ "bool", "toggle-on-damage", "Disables freecam when you take damage.", false },
{ "bool", "toggle-on-death", "Disables freecam when you die.", false },
{ "bool", "toggle-on-log", "Disables freecam when you disconnect from a server.", true },
{ "bool", "reload-chunks", "Disables cave culling.", true },
{ "bool", "show-hands", "Whether or not to render your hands in freecam.", true },
{ "bool", "rotate", "Rotates to the block or entity you are looking at.", false },
{ "bool", "static", "Disables settings that move the view.", true },
} },
{ "Pathing", {
{ "bool", "click-to-path", "Sets a pathfinding goal to any block/entity you click at.", false },
{ "bool", "double-click", "Require two clicks to start pathing.", false },
} },
},
["fullbright"] = {
{ "General", {
{ "enum", "mode", "The mode to use for Fullbright.", { "Gamma", "Potion", "Luminance" }, "Gamma" },
{ "enum", "light-type", "Which type of light to use for Luminance mode.", { "BLOCK" }, "BLOCK" },
{ "int", "minimum-light-level", "Minimum light level when using Luminance mode.", 8, 0, 15, 0, 15, 0 },
} },
},
["gui-move"] = {
{ "General", {
{ "enum", "guis", "Which GUIs to move in.", { "GUI", "Inventory", "Both" }, "Inventory" },
{ "bool", "jump", "Allows you to jump while in GUIs.", true },
{ "bool", "sneak", "Allows you to sneak while in GUIs.", true },
{ "bool", "sprint", "Allows you to sprint while in GUIs.", true },
{ "bool", "arrows-rotate", "Allows you to use your arrow keys to rotate while in GUIs.", true },
{ "double", "rotate-speed", "Rotation speed while in GUIs.", 4, 0, nil, 0, 10, 3 },
} },
},
["hand-view"] = {
{ "General", {
{ "bool", "server-rotations", "Makes your hands follow your serverside rotations.", false },
{ "bool", "old-animations", "Changes hit animations to those like 1.8", false },
{ "bool", "skip-swapping-animation", "Whether or not to skip the item swapping animation", false },
{ "bool", "disable-eating-animation", "Disables the eating animation. Potentially desirable if it goes offscreen.", false },
{ "bool", "sword-slash", "Replaces the sword swing animation with the offhand idle animation.", false },
{ "enum", "swing-mode", "Modifies your client & server hand swinging.", { "Offhand", "Mainhand", "None" }, "None" },
{ "double", "swing-speed", "The swing speed of your hands.", 6, 0, 20, 0, 20, 3 },
{ "double", "main-hand-progress", "The swing progress of your main hand.", 0, 0, 1, 0, 1, 3 },
{ "double", "off-hand-progress", "The swing progress of your off hand.", 0, 0, 1, 0, 1, 3 },
} },
},
["high-jump"] = {
{ "General", {
{ "double", "jump-multiplier", "Jump height multiplier.", 1, 0, nil, 0, 10, 3 },
} },
},
["highway-builder"] = {
{ "General", {
{ "int", "width", "Width of the highway.", 4, 1, 5, 1, 5, 0 },
{ "int", "height", "Height of the highway.", 3, 2, 5, 2, 5, 0 },
{ "enum", "floor", "What floor placement mode to use.", { "Replace", "PlaceMissing" }, "Replace" },
{ "bool", "railings", "Builds railings next to the highway.", true },
{ "bool", "corner-support-block", "Places a support block underneath the railings, to prevent air placing.", true },
{ "bool", "mine-above-railings", "Mines blocks above railings.", true },
{ "enum", "rotation", "Mode of rotation.", { "None", "Mine", "Place", "Both" }, "Both" },
{ "bool", "disconnect-on-toggle", "Automatically disconnects when the module is turned off, for example for not having enough blocks.", false },
{ "bool", "pause-on-lag", "Pauses the current process while the server stops responding.", true },
{ "bool", "destroy-crystal-traps", "Use a bow to defuse crystal traps safely from a distance. An infinity bow is recommended.", true },
} },
{ "Digging", {
{ "bool", "double-mine", "Whether to double mine blocks when applicable (normal mine and packet mine simultaneously).", true },
{ "bool", "fast-break", "Whether to finish breaking blocks faster than normal while double mining.", true },
{ "bool", "dont-break-tools", "Don't break tools.", false },
{ "int", "durability-percentage", "The durability percentage at which to stop using a tool.", 2, 1, 100, 1, 100, 0 },
{ "int", "save-pickaxes", "How many pickaxes to ensure are saved. Hitting this number in your inventory will trigger a restock or the module toggling off.", 1, 0, 36, 0, 36, 0 },
{ "int", "break-delay", "The delay between breaking blocks.", 0, 0, nil, 0, 10, 0 },
{ "int", "blocks-per-tick", "The maximum amount of blocks that can be mined in a tick. Only applies to blocks instantly breakable.", 1, 1, 100, 1, 25, 0 },
} },
{ "Paving", {
{ "list", "blocks-to-place", "Blocks it is allowed to place.", "BLOCKS", { "Obsidian" } },
{ "double", "place-range", "The maximum distance at which you can place blocks.", 4.5, nil, nil, 0, 5.5, 3 },
{ "int", "place-delay", "The delay between placing blocks.", 0, 0, nil, 0, 10, 0 },
{ "int", "placements-per-tick", "The maximum amount of blocks that can be placed in a tick.", 1, 1, nil, 1, 10, 0 },
} },
{ "Inventory", {
{ "list", "trash-items", "Items that are considered trash and can be thrown out.", "ITEMS", { "Netherrack", "Quartz", "Gold Nugget", "Golden Sword", "Glowstone Dust", "Glowstone", "Blackstone", "Basalt", "Ghast Tear", "Soul Sand", "Soul Soil", "Rotten Flesh", "Magma Block" } },
{ "int", "inventory-delay", "Delay in ticks on inventory interactions.", 3, 0, nil, 0, 10, 0 },
{ "bool", "eject-useless-shulkers", "Whether you should eject useless shulkers. Warning - will throw out any shulkers that don't contain blocks to place, pickaxes, or food. Be careful with your kits.", true },
{ "bool", "search-ender-chest", "Searches your ender chest to find items to use. Be careful with this one, especially if you let it search through shulkers.", false },
{ "bool", "search-shulkers", "Searches through shulkers to find items to use.", true },
{ "int", "minimum-empty-slots", "The minimum amount of empty slots you want left after mining obsidian.", 3, 0, nil, 0, 9, 0 },
{ "bool", "mine-ender-chests", "Mines ender chests for obsidian.", true },
{ "enum", "echest-blockade-type", "What blockade type to use (the structure placed when mining echests).", { "Full", "Partial", "Shulker" }, "Full" },
{ "int", "save-ender-chests", "How many ender chests to ensure are saved. Hitting this number in your inventory will trigger a restock or the module toggling off.", 2, 0, 64, 0, 64, 0 },
{ "bool", "instantly-rebreak-echests", "Whether or not to use the instant rebreak exploit to break echests.", false },
{ "int", "rebreak-delay", "Delay between rebreak attempts.", 0, nil, nil, 0, 20, 0 },
} },
{ "Render Digging", {
{ "bool", "render-blocks-to-mine", "Render blocks to be mined.", true },
{ "enum", "blocks-to-mine-shape-mode", "How the blocks to be mined are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "blocks-to-mine-side-color", "Color of blocks to be mined.", 225, 25, 25, 25 },
{ "color", "blocks-to-mine-line-color", "Color of blocks to be mined.", 225, 25, 25, 255 },
} },
{ "Render Paving", {
{ "bool", "render-blocks-to-place", "Render blocks to be placed.", true },
{ "enum", "blocks-to-place-shape-mode", "How the blocks to be placed are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "blocks-to-place-side-color", "Color of blocks to be placed.", 25, 25, 225, 25 },
{ "color", "blocks-to-place-line-color", "Color of blocks to be placed.", 25, 25, 225, 255 },
} },
},
["hitboxes"] = {
{ "General", {
{ "list", "entities", "Which entities to target.", "ENTITIES", { "Player" } },
{ "double", "expand", "How much to expand the hitbox of the entity.", 0.5, nil, nil, 0, 10, 3 },
{ "bool", "ignore-friends", "Doesn't expand the hitboxes of friends.", true },
} },
{ "Weapon Options", {
{ "bool", "only-on-weapon", "Only modifies hitbox when holding a weapon in hand.", false },
{ "bool", "sword", "Enable when holding a sword.", true },
{ "bool", "axe", "Enable when holding an axe.", true },
{ "bool", "pickaxe", "Enable when holding a pickaxe.", true },
{ "bool", "shovel", "Enable when holding a shovel.", true },
{ "bool", "hoe", "Enable when holding a hoe.", true },
{ "bool", "mace", "Enable when holding a mace.", true },
{ "bool", "spear", "Enable when holding a spear.", true },
{ "bool", "trident", "Enable when holding a trident.", true },
} },
},
["hole-esp"] = {
{ "General", {
{ "int", "horizontal-radius", "Horizontal radius in which to search for holes.", 10, 0, nil, 0, 32, 0 },
{ "int", "vertical-radius", "Vertical radius in which to search for holes.", 5, 0, nil, 0, 32, 0 },
{ "int", "min-height", "Minimum hole height required to be rendered.", 3, 1, nil, 1, 10, 0 },
{ "bool", "doubles", "Highlights double holes that can be stood across.", true },
{ "bool", "ignore-own", "Ignores rendering the hole you are currently standing in.", false },
{ "bool", "webs", "Whether to show holes that have webs inside of them.", false },
} },
{ "Render", {
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "double", "height", "The height of rendering.", 0.2, 0, nil, 0, 10, 3 },
{ "bool", "top-quad", "Whether to render a quad at the top of the hole.", true },
{ "bool", "bottom-quad", "Whether to render a quad at the bottom of the hole.", false },
{ "color", "bedrock-top", "The top color for holes that are completely bedrock.", 100, 255, 0, 200 },
{ "color", "bedrock-bottom", "The bottom color for holes that are completely bedrock.", 100, 255, 0, 0 },
{ "color", "obsidian-top", "The top color for holes that are completely obsidian.", 255, 0, 0, 200 },
{ "color", "obsidian-bottom", "The bottom color for holes that are completely obsidian.", 255, 0, 0, 0 },
{ "color", "mixed-top", "The top color for holes that have mixed bedrock and obsidian.", 255, 127, 0, 200 },
{ "color", "mixed-bottom", "The bottom color for holes that have mixed bedrock and obsidian.", 255, 127, 0, 0 },
} },
},
["hole-filler"] = {
{ "General", {
{ "list", "blocks", "Which blocks can be used to fill holes.", "BLOCKS", { "Obsidian", "Crying Obsidian", "Netherite Block", "Respawn Anchor", "Cobweb" } },
{ "int", "search-radius", "Horizontal radius in which to search for holes.", 5, 0, nil, 0, 6, 0 },
{ "double", "place-range", "How far away from the player you can place a block.", 4.5, 0, nil, 0, 6, 3 },
{ "double", "walls-range", "How far away from the player you can place a block behind walls.", 4.5, 0, nil, 0, 6, 3 },
{ "bool", "doubles", "Fills double holes.", true },
{ "bool", "rotate", "Automatically rotates towards the holes being filled.", false },
{ "int", "place-delay", "The ticks delay between placement.", 1, 0, nil, 0, 10, 0 },
{ "int", "blocks-per-tick", "How many blocks to place in one tick.", 3, 1, nil, 1, 10, 0 },
} },
{ "Smart", {
{ "bool", "smart", "Take more factors into account before filling a hole.", true },
{ "key", "force-fill", "Fills all holes around you regardless of target checks." },
{ "bool", "predict-movement", "Predict target movement to account for ping.", true },
{ "double", "ticks-to-predict", "How many ticks ahead we should predict for.", 10, 1, nil, 1, 30, 3 },
{ "bool", "ignore-safe", "Ignore players in safe holes.", true },
{ "bool", "only-moving", "Ignore players if they're standing still.", true },
{ "double", "target-range", "How far away to target players.", 7, 0, nil, 1, 10, 3 },
{ "double", "feet-range", "How far from a hole a player's feet must be to fill it.", 1.5, 0, nil, 0, 4, 3 },
} },
{ "Render", {
{ "bool", "swing", "Swing the player's hand when placing.", true },
{ "bool", "render", "Renders an overlay where blocks will be placed.", true },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The side color of the target block rendering.", 197, 137, 232, 10 },
{ "color", "line-color", "The line color of the target block rendering.", 197, 137, 232, 255 },
{ "color", "next-side-color", "The side color of the next block to be placed.", 227, 196, 245, 10 },
{ "color", "next-line-color", "The line color of the next block to be placed.", 5, 139, 221, 255 },
} },
},
["infinity-miner"] = {
{ "General", {
{ "list", "target-blocks", "The target blocks to mine.", "BLOCKS", { "Diamond Ore", "Deepslate Diamond Ore" } },
{ "list", "target-items", "The target items to collect.", "ITEMS", { "Diamond" } },
{ "list", "repair-blocks", "The repair blocks to mine.", "BLOCKS", { "Coal Ore", "Redstone Ore", "Nether Quartz Ore" } },
{ "double", "repair-threshold", "The durability percentage at which to start repairing.", 20, 1, 99, 1, 99, 3 },
{ "double", "mine-threshold", "The durability percentage at which to start mining.", 70, 1, 99, 1, 99, 3 },
} },
{ "When Full", {
{ "bool", "walk-home", "Will walk 'home' when your inventory is full.", false },
{ "bool", "log-out", "Logs out when your inventory is full. Will walk home FIRST if walk home is enabled.", false },
} },
},
["instant-rebreak"] = {
{ "General", {
{ "int", "delay", "The delay between break attempts.", 0, 0, nil, 0, 20, 0 },
{ "bool", "only-pick", "Only tries to mine the block if you are holding a pickaxe.", true },
{ "bool", "rotate", "Faces the block being mined server side.", true },
} },
{ "Render", {
{ "bool", "render", "Renders an overlay on the block being broken.", true },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The color of the sides of the blocks being rendered.", 204, 0, 0, 10 },
{ "color", "line-color", "The color of the lines of the blocks being rendered.", 204, 0, 0, 255 },
} },
},
["inventory-tweaks"] = {
{ "General", {
{ "bool", "mouse-drag-item-move", "Moving mouse over items while holding shift will transfer it to the other container.", true },
{ "bool", "xcarry", "Allows you to store four extra item stacks in your crafting grid.", true },
{ "bool", "uncap-bundle-scrolling", "Whether to uncap the bundle scrolling feature to let you select any item.", true },
{ "bool", "frame-input-handling", "Changes input handling to work every frame instead of every tick. A very minor effect but may\nmake inputs feel smoother, especially in laggy environments. Will flag anticheats that check packet order (Grim).", false },
} },
{ "Sorting", {
{ "bool", "sorting-enabled", "Automatically sorts stacks in inventory.", true },
{ "key", "sorting-key", "Key to trigger the sort." },
{ "int", "sorting-delay", "Delay in ticks between moving items when sorting.", 1, 0, nil, 0, 10, 0 },
{ "bool", "disable-in-creative", "Disables the inventory sorter when in creative mode.", true },
} },
{ "Anti Drop", {
{ "list", "anti-drop-items", "Items to prevent dropping. Doesn't work in creative inventory screen.", "ITEMS", {  } },
{ "bool", "item-frames", "Prevent anti-drop items from being placed in item frames or pots", true },
{ "key", "override-bind", "Hold this bind to temporarily bypass anti-drop" },
} },
{ "Auto Drop", {
{ "list", "auto-drop-items", "Items to drop.", "ITEMS", {  } },
{ "bool", "exclude-equipped", "Whether or not to drop items equipped in armor slots.", true },
{ "bool", "exclude-hotbar", "Whether or not to drop items from your hotbar.", false },
{ "bool", "only-full-stacks", "Only drops the items if the stack is full.", false },
} },
{ "Steal and Dump", {
{ "list", "steal-screens", "Select the screens to display buttons and auto steal.", "SCREENS", {  } },
{ "bool", "inventory-buttons", "Shows steal and dump buttons in container guis.", true },
{ "bool", "steal-drop", "Drop items to the ground instead of stealing them.", false },
{ "bool", "drop-backwards", "Drop items behind you.", false },
{ "enum", "dump-filter", "Dump mode.", { "Whitelist", "Blacklist", "None" }, "None" },
{ "list", "dump-items", "Items to dump.", "ITEMS", {  } },
{ "enum", "steal-filter", "Steal mode.", { "Whitelist", "Blacklist", "None" }, "None" },
{ "list", "steal-items", "Items to steal.", "ITEMS", {  } },
} },
{ "Auto Steal", {
{ "bool", "auto-steal", "Automatically removes all possible items when you open a container.", false },
{ "bool", "auto-dump", "Automatically dumps all possible items when you open a container.", false },
{ "int", "delay", "The minimum delay between stealing the next stack in milliseconds.", 20, nil, nil, 0, 1000, 0 },
{ "int", "initial-delay", "The initial delay before stealing in milliseconds. 0 to use normal delay instead.", 50, nil, nil, 0, 1000, 0 },
{ "int", "random", "Randomly adds a delay of up to the specified time in milliseconds.", 50, 0, nil, 0, 1000, 0 },
} },
},
["item-highlight"] = {
{ "General", {
{ "list", "items", "Items to highlight.", "ITEMS", {  } },
{ "color", "color", "The color to highlight the items with.", 225, 25, 255, 50 },
} },
},
["item-physics"] = {
{ "General", {
{ "bool", "random-rotation", "Adds a random rotation to every item.", true },
} },
},
["jesus"] = {
{ "General", {
{ "bool", "powder-snow", "Walk on powder snow.", true },
{ "bool", "ncp-bypass", "Whether to apply a bypass for NCP.", false },
{ "bool", "slow-down", "Further movement option to try bypassing NCP", false },
} },
{ "Water", {
{ "enum", "mode", "How to treat the water.", { "Solid", "Ignore" }, "Solid" },
{ "bool", "dip-if-burning", "Lets you go into the water when you are burning.", true },
{ "bool", "dip-on-sneak", "Lets you go into the water when your sneak key is held.", true },
{ "bool", "dip-on-fall", "Lets you go into the water when you fall over a certain height.", true },
{ "int", "dip-fall-height", "The fall height at which you will go into the water.", 4, 1, 255, 3, 20, 0 },
} },
{ "Lava", {
{ "enum", "mode", "How to treat the lava.", { "Solid", "Ignore" }, "Solid" },
{ "bool", "dip-if-resistant", "Lets you go into the lava if you have Fire Resistance effect.", true },
{ "bool", "dip-on-sneak", "Lets you go into the lava when your sneak key is held.", true },
{ "bool", "dip-on-fall", "Lets you go into the lava when you fall over a certain height.", true },
{ "int", "dip-fall-height", "The fall height at which you will go into the lava.", 4, 1, 255, 3, 20, 0 },
} },
},
["kill-aura"] = {
{ "General", {
{ "enum", "attack-when-holding", "Only attacks an entity when a specified item is in your hand.", { "Weapons", "All" }, "Weapons" },
{ "list", "selected-weapon-types", "Which types of weapons to attack with (if you select the diamond sword, any type of sword may be used to attack).", "ITEMS", { "Diamond Sword", "Diamond Axe", "Trident" } },
{ "enum", "rotate", "Determines when you should rotate towards the target.", { "Always", "OnHit", "None" }, "Always" },
{ "bool", "auto-switch", "Switches to an acceptable weapon when attacking the target.", false },
{ "bool", "swap-back", "Switches to your previous slot when done attacking the target.", false },
{ "enum", "shield-mode", "What to do when your target is blocking with a shield:\n- Ignore:   Don't attack them if they are blocking\n- Break:    Swap to an axe to disable the shield (Only if Auto Switch is enabled)\n- None:     Attack them as normal", { "Ignore", "Break", "None" }, "None" },
{ "bool", "only-on-click", "Only attacks when holding left click.", false },
{ "bool", "only-on-look", "Only attacks when looking at an entity.", false },
{ "bool", "pause-baritone", "Freezes Baritone temporarily until you are finished attacking the entity.", true },
} },
{ "Targeting", {
{ "list", "entities", "Entities to attack.", "ENTITIES", { "Player" } },
{ "enum", "priority", "How to filter targets within range.", { "LowestDistance", "HighestDistance", "LowestHealth", "HighestHealth", "ClosestAngle" }, "ClosestAngle" },
{ "int", "max-targets", "How many entities to target at once.", 1, 1, nil, 1, 5, 0 },
{ "double", "range", "The maximum range the entity can be to attack it.", 4.5, 0, nil, 0, 6, 3 },
{ "double", "walls-range", "The maximum range the entity can be attacked through walls.", 3.5, 0, nil, 0, 6, 3 },
{ "enum", "passive-mob-age-filter", "Determines the age of passive mobs to target (animals, villagers).", { "Baby", "Adult", "Both" }, "Adult" },
{ "enum", "hostile-mob-age-filter", "Determines the age of hostile mobs to target (zombies, piglins, hoglins, zoglins).", { "Baby", "Adult", "Both" }, "Both" },
{ "bool", "ignore-named", "Whether or not to attack mobs with a name.", false },
{ "bool", "ignore-passive", "Will only attack sometimes passive mobs if they are targeting you.", true },
{ "bool", "ignore-tamed", "Will avoid attacking mobs you tamed.", false },
} },
{ "Timing", {
{ "bool", "pause-on-lag", "Pauses if the server is lagging.", true },
{ "bool", "pause-on-use", "Does not attack while using an item.", false },
{ "bool", "pause-on-CA", "Does not attack while CA is placing.", true },
{ "bool", "TPS-sync", "Tries to sync attack delay with the server's TPS.", true },
{ "bool", "custom-delay", "Use a custom delay instead of the vanilla cooldown.", false },
{ "int", "hit-delay", "How fast you hit the entity in ticks.", 11, 0, nil, 0, 60, 0 },
{ "int", "switch-delay", "How many ticks to wait before hitting an entity after switching hotbar slots.", 0, 0, nil, 0, 10, 0 },
} },
},
["light-overlay"] = {
{ "General", {
{ "int", "horizontal-range", "Horizontal range in blocks.", 8, 0, nil, 0, 10, 0 },
{ "int", "vertical-range", "Vertical range in blocks.", 4, 0, nil, 0, 10, 0 },
{ "bool", "see-through-blocks", "Allows you to see the lines through blocks.", false },
{ "int", "light-level", "Which light levels to render. Old spawning light: 7.", 0, 0, nil, 0, 15, 0 },
} },
{ "Colors", {
{ "color", "color", "Color of places where mobs can currently spawn.", 225, 25, 25, 255 },
{ "color", "potential-color", "Color of places where mobs can potentially spawn (eg at night).", 225, 225, 25, 255 },
} },
},
["liquid-filler"] = {
{ "General", {
{ "enum", "place-in", "What type of liquids to place in.", { "Both", "Water", "Lava" }, "Both" },
{ "enum", "shape", "The shape of placing algorithm.", { "Sphere", "UniformCube" }, "Sphere" },
{ "double", "place-range", "The range at which blocks can be placed.", 4.5, 0, nil, 0, 6, 3 },
{ "double", "walls-range", "Range in which to place when behind blocks.", 4.5, 0, nil, 0, 6, 3 },
{ "int", "delay", "Delay between actions in ticks.", 0, 0, nil, 0, 10, 0 },
{ "int", "max-blocks-per-tick", "Maximum blocks to try to place per tick.", 1, 1, nil, 1, 10, 0 },
{ "enum", "sort-mode", "The blocks you want to place first.", { "None", "Closest", "Furthest", "TopDown", "BottomUp" }, "Furthest" },
{ "bool", "rotate", "Automatically rotates towards the space targeted for filling.", true },
} },
{ "Whitelist", {
{ "enum", "list-mode", "Selection mode.", { "Whitelist", "Blacklist", "None" }, "Whitelist" },
{ "list", "whitelist", "The allowed blocks that it will use to fill up the liquid.", "BLOCKS", { "Dirt", "Cobblestone", "Stone", "Netherrack", "Diorite", "Granite", "Andesite" } },
{ "list", "blacklist", "The denied blocks that it not will use to fill up the liquid.", "BLOCKS", {  } },
} },
},
["logout-spots"] = {
{ "General", {
{ "double", "scale", "The scale.", 1, 0, nil, 0, 10, 3 },
{ "bool", "full-height", "Displays the height as the player's full height.", true },
} },
{ "Render", {
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The side color.", 255, 0, 255, 55 },
{ "color", "line-color", "The line color.", 255, 0, 255, 255 },
{ "color", "name-color", "The name color.", 255, 255, 255, 255 },
{ "color", "name-background-color", "The name background color.", 0, 0, 0, 75 },
} },
},
["long-jump"] = {
{ "General", {
{ "enum", "mode", "The method of jumping.", { "Vanilla", "Burst", "Glide" }, "Vanilla" },
{ "double", "vanilla-boost-factor", "The amount by which to boost the jump.", 1.261, 0, nil, 0, 5, 3 },
{ "double", "burst-initial-speed", "The initial speed of the runup.", 6, 0, nil, 0, 20, 3 },
{ "double", "burst-boost-factor", "The amount by which to boost the jump.", 2.149, 0, nil, 0, 20, 3 },
{ "bool", "only-on-ground", "Only performs the jump if you are on the ground.", true },
{ "bool", "on-jump", "Whether the player needs to jump first or not.", false },
{ "double", "glide-multiplier", "The amount by to multiply the glide velocity.", 1, 0, nil, 0, 5, 3 },
{ "double", "timer", "Timer override.", 1, 0.01, nil, 0.01, 10, 3 },
{ "bool", "auto-disable", "Automatically disabled the module after jumping.", true },
{ "bool", "disable-on-rubberband", "Disables the module when you get lagged back.", true },
} },
},
["message-aura"] = {
{ "General", {
{ "text", "message", "The specified message sent to the player.", "Meteor on Crack!" },
{ "bool", "ignore-friends", "Will not send any messages to people friended.", false },
} },
},
["middle-click-extra"] = {
{ "General", {
{ "enum", "mode", "Which item to use when you middle click.", { "Pearl", "XP", "Rocket", "WindCharge", "Bow", "Gap", "EGap", "Chorus", "AddFriend" }, "Pearl" },
{ "bool", "send-message", "Sends a message when you add a player as a friend.", false },
{ "text", "message-to-send", "Message to send when you add a player as a friend (use %player for the player's name)", "/msg %player I just friended you on Meteor." },
{ "bool", "quick-swap", "Allows you to use items in your inventory by simulating hotbar key presses. May get flagged by anticheats.", false },
{ "bool", "swap-back", "Swap back to your original slot when you finish using an item.", false },
{ "bool", "disable-in-creative", "Middle click action is disabled in Creative mode.", true },
{ "bool", "notify", "Notifies you when you do not have the specified item in your hotbar.", true },
} },
},
["multitask"] = {
{ "General", {
{ "bool", "attacking-entities", "Lets you attack entities while using an item.", true },
} },
},
["name-protect"] = {
{ "General", {
{ "bool", "name-protect", "Hides your name client-side.", true },
{ "text", "name", "Name to be replaced with.", "seasnail" },
{ "bool", "skin-protect", "Make players become Steves.", true },
} },
},
["nametags"] = {
{ "General", {
{ "list", "entities", "Select entities to draw nametags on.", "ENTITIES", { "Player", "Item" } },
{ "double", "scale", "The scale of the nametag.", 1.1, 0.1, nil, 0.1, 10, 3 },
{ "bool", "ignore-self", "Ignore yourself when in third person or freecam.", true },
{ "bool", "ignore-friends", "Ignore rendering nametags for friends.", false },
{ "bool", "ignore-bots", "Only render non-bot nametags.", true },
{ "bool", "culling", "Only render a certain number of nametags at a certain distance.", false },
{ "double", "culling-range", "Only render nametags within this distance of your player.", 20, 0, nil, 0, 200, 3 },
{ "int", "culling-count", "Only render this many nametags.", 50, 1, nil, 1, 100, 0 },
} },
{ "Players", {
{ "bool", "health", "Shows the player's health.", true },
{ "bool", "use-display-name", "Uses the players server display name instead of their account name.", false },
{ "bool", "gamemode", "Shows the player's GameMode.", false },
{ "bool", "distance", "Shows the distance between you and the player.", false },
{ "bool", "ping", "Shows the player's ping.", true },
{ "bool", "items", "Displays armor and hand items above the name tags.", true },
{ "double", "item-spacing", "The spacing between items.", 2, 0, 10, 0, 10, 3 },
{ "bool", "ignore-empty-slots", "Doesn't add spacing where an empty item stack would be.", true },
{ "enum", "durability", "Displays item durability as either a total, percentage, or neither.", { "None", "Total", "Percentage" }, "None" },
{ "bool", "display-enchants", "Displays item enchantments on the items.", false },
{ "list", "shown-enchantments", "The enchantments that are shown on nametags.", "ENCHANTMENTS", { "Protection", "Blast Protection", "Fire Protection", "Projectile Protection" } },
{ "enum", "enchantment-position", "Where the enchantments are rendered.", { "Above", "OnTop" }, "Above" },
{ "int", "enchant-name-length", "The length enchantment names are trimmed to.", 3, 1, 5, 1, 5, 0 },
{ "double", "enchant-text-scale", "The scale of the enchantment text.", 1, 0.1, 2, 0.1, 2, 3 },
} },
{ "Items", {
{ "bool", "show-count", "Displays the number of items in the stack.", true },
} },
{ "Render", {
{ "color", "background-color", "The color of the nametag background.", 0, 0, 0, 75 },
{ "color", "name-color", "The color of the nametag names.", 255, 255, 255, 255 },
{ "color", "ping-color", "The color of the nametag ping.", 20, 170, 170, 255 },
{ "color", "gamemode-color", "The color of the nametag gamemode.", 232, 185, 35, 255 },
{ "enum", "distance-color-mode", "The mode to color the nametag distance with.", { "Gradient", "Flat" }, "Gradient" },
{ "color", "distance-color", "The color of the nametag distance.", 150, 150, 150, 255 },
} },
},
["no-fall"] = {
{ "General", {
{ "enum", "mode", "The way you are saved from fall damage.", { "Packet", "NoGround", "AirPlace", "Place" }, "Packet" },
{ "bool", "reset-on-disable", "Sends reset packets when disabling No Ground.", true },
{ "enum", "placed-item", "Which block to place.", { "Bucket", "PowderSnow", "HayBale", "Cobweb", "SlimeBlock" }, "Bucket" },
{ "enum", "air-place-mode", "Whether place mode places before you die or before you take damage.", { "BeforeDamage", "BeforeDeath" }, "BeforeDeath" },
{ "bool", "rotate", "Rotates toward placement and bucket pickup targets.", true },
{ "bool", "anchor", "Centers the player and reduces movement when using bucket or air place mode.", true },
{ "bool", "anti-bounce", "Disables bouncing on slime-block and bed upon landing.", true },
{ "bool", "pause-on-mace", "Pauses NoFall when using a mace.", true },
} },
},
["no-ghost-blocks"] = {
{ "General", {
{ "bool", "breaking", "Whether to apply for block breaking actions.", true },
{ "bool", "placing", "Whether to apply for block placement actions.", true },
} },
},
["no-interact"] = {
{ "Blocks", {
{ "list", "block-mine", "Cancels block mining.", "BLOCKS", {  } },
{ "enum", "block-mine-mode", "List mode to use for block mine.", { "Whitelist", "Blacklist", "None" }, "Blacklist" },
{ "list", "block-interact", "Cancels block interaction.", "BLOCKS", {  } },
{ "enum", "block-interact-mode", "List mode to use for block interact.", { "Whitelist", "Blacklist", "None" }, "Blacklist" },
{ "enum", "block-interact-hand", "Cancels block interaction if performed by this hand.", { "Mainhand", "Offhand", "Both", "None" }, "None" },
} },
{ "Entities", {
{ "list", "entity-hit", "Cancel entity hitting.", "ENTITIES", {  } },
{ "enum", "entity-hit-mode", "List mode to use for entity hit.", { "Whitelist", "Blacklist", "None" }, "Blacklist" },
{ "list", "entity-interact", "Cancel entity interaction.", "ENTITIES", {  } },
{ "enum", "entity-interact-mode", "List mode to use for entity interact.", { "Whitelist", "Blacklist", "None" }, "Blacklist" },
{ "enum", "entity-interact-hand", "Cancels entity interaction if performed by this hand.", { "Mainhand", "Offhand", "Both", "None" }, "None" },
{ "enum", "friends", "Friends cancel mode.", { "Hit", "Interact", "Both", "None" }, "None" },
{ "enum", "babies", "Baby entity cancel mode.", { "Hit", "Interact", "Both", "None" }, "None" },
{ "enum", "nametagged", "Nametagged entity cancel mode.", { "Hit", "Interact", "Both", "None" }, "None" },
} },
},
["no-mining-trace"] = {
{ "General", {
{ "list", "blacklisted-entities", "Entities you will interact with as normal.", "ENTITIES", {  } },
{ "bool", "only-when-holding-a-pickaxe", "Whether or not to work only when holding a pickaxe.", true },
} },
},
["no-render"] = {
{ "Overlay", {
{ "bool", "portal-overlay", "Disables rendering of the nether portal overlay.", false },
{ "bool", "spyglass-overlay", "Disables rendering of the spyglass overlay.", false },
{ "bool", "nausea", "Disables rendering of the nausea overlay.", false },
{ "bool", "pumpkin-overlay", "Disables rendering of the pumpkin head overlay", false },
{ "bool", "powdered-snow-overlay", "Disables rendering of the powdered snow overlay.", false },
{ "bool", "fire-overlay", "Disables rendering of the fire overlay.", false },
{ "bool", "liquid-overlay", "Disables rendering of the liquid overlay.", false },
{ "bool", "in-wall-overlay", "Disables rendering of the overlay when inside blocks.", false },
{ "bool", "vignette", "Disables rendering of the vignette overlay.", false },
{ "bool", "gui-background", "Disables rendering of the GUI background overlay.", false },
{ "bool", "totem-animation", "Disables rendering of the totem animation when you pop a totem.", false },
{ "bool", "eating-particles", "Disables rendering of eating particles.", false },
{ "bool", "enchantment-glint", "Disables rending of the enchantment glint.", false },
} },
{ "HUD", {
{ "bool", "boss-bar", "Disable rendering of boss bars.", false },
{ "bool", "scoreboard", "Disable rendering of the scoreboard.", false },
{ "bool", "crosshair", "Disables rendering of the crosshair.", false },
{ "bool", "title", "Disables rendering of the title.", false },
{ "bool", "held-item-name", "Disables rendering of the held item name.", false },
{ "bool", "obfuscation", "Disables obfuscation styling of characters.", false },
{ "bool", "potion-icons", "Disables rendering of status effect icons.", false },
{ "bool", "message-signature-indicator", "Disables chat message signature indicator on the left of the message.", false },
} },
{ "World", {
{ "bool", "weather", "Disables rendering of weather.", false },
{ "bool", "world-border", "Disables rendering of the world border.", false },
{ "bool", "blindness", "Disables rendering of blindness.", false },
{ "bool", "darkness", "Disables rendering of darkness.", false },
{ "bool", "fog", "Disables rendering of fog.", false },
{ "bool", "enchantment-table-book", "Disables rendering of books above enchanting tables.", false },
{ "bool", "sign-text", "Disables rendering of text on signs.", false },
{ "bool", "block-break-overlay", "Disables rendering of block-break overlay.", false },
{ "bool", "beacon-beams", "Disables rendering of beacon beams.", false },
{ "bool", "falling-blocks", "Disables rendering of falling blocks.", false },
{ "bool", "cave-culling", "Disables Minecraft's cave culling algorithm.", false },
{ "bool", "map-markers", "Disables markers on maps.", false },
{ "bool", "map-contents", "Disable rendering of maps.", false },
{ "enum", "banners", "Changes rendering of banners.", { "Everything", "Pillar", "None" }, "Everything" },
{ "bool", "firework-explosions", "Disables rendering of firework explosions.", false },
{ "list", "particles", "Particles to not render.", "PARTICLES", {  } },
{ "bool", "barrier-invisibility", "Disables barriers being invisible when not holding one.", false },
{ "bool", "texture-rotations", "Changes texture rotations and model offsets to use a constant value instead of the block position.", false },
{ "list", "block-entities", "Block entities (chest, shulker block, etc.) to not render.", "BLOCKS", {  } },
} },
{ "Entity", {
{ "list", "entities", "Disables rendering of selected entities.", "ENTITIES", {  } },
{ "bool", "drop-spawn-packets", "WARNING! Drops all spawn packets of entities selected in the above list.", false },
{ "bool", "armor", "Disables rendering of armor on entities.", false },
{ "bool", "invisibility", "Shows invisible entities.", false },
{ "bool", "glowing", "Disables rendering of the glowing effect", false },
{ "bool", "spawner-entities", "Disables rendering of spinning mobs inside of mob spawners", false },
{ "bool", "dead-entities", "Disables rendering of dead entities", false },
{ "bool", "nametags", "Disables rendering of entity nametags", false },
} },
},
["no-slow"] = {
{ "General", {
{ "bool", "items", "Whether or not using items will slow you.", true },
{ "enum", "web", "Whether or not cobwebs will not slow you down.", { "Vanilla", "Timer", "None" }, "Vanilla" },
{ "double", "web-timer", "The timer value for WebMode Timer.", 10, 1, nil, 1, 10, 3 },
{ "bool", "honey-block", "Whether or not honey blocks will not slow you down.", true },
{ "bool", "soul-sand", "Whether or not soul sand will not slow you down.", true },
{ "bool", "slime-block", "Whether or not slime blocks will not slow you down.", true },
{ "bool", "berry-bush", "Whether or not berry bushes will not slow you down.", true },
{ "bool", "air-strict", "Will attempt to bypass anti-cheats like 2b2t's. Only works while in air.", false },
{ "bool", "fluid-drag", "Whether or not fluid drag will not slow you down.", false },
{ "bool", "sneaking", "Whether or not sneaking will not slow you down.", false },
{ "bool", "hunger", "Whether or not hunger will not slow you down.", false },
{ "bool", "slowness", "Whether or not slowness will not slow you down.", false },
} },
},
["no-status-effects"] = {
{ "General", {
{ "list", "blocked-effects", "Effects to block.", "EFFECTS", {  } },
} },
},
["notebot"] = {
{ "General", {
{ "int", "tick-delay", "The delay when loading a song.", 1, 1, nil, 1, 20, 0 },
{ "int", "concurrent-tune-blocks", "How many noteblocks can be tuned at the same time. On Paper it is recommended to set it to 1 to avoid bugs.", 1, 1, nil, 1, 20, 0 },
{ "enum", "mode", "Select mode of notebot", { "AnyInstrument", "ExactInstruments" }, "ExactInstruments" },
{ "enum", "instrument-detect-mode", "Select an instrument detect mode. Can be useful when server has a plugin that modifies noteblock state (e.g ItemsAdder) but noteblock can still play the right note", { "BlockState", "BelowBlock" }, "BlockState" },
{ "bool", "polyphonic", "Whether or not to allow multiple notes to be played at the same time", true },
{ "bool", "auto-rotate", "Should client look at note block when it wants to hit it", true },
{ "bool", "auto-play", "Auto plays random songs", false },
{ "bool", "transpose-out-of-range", "Transposes out of range notes", false },
{ "bool", "swing-arm", "Should swing arm on hit", true },
{ "int", "check-noteblocks-again-delay", "How much delay should be between end of tuning and checking again", 10, 1, nil, 1, 20, 0 },
} },
{ "Render", {
{ "bool", "render-text", "Whether or not to render the text above noteblocks.", true },
{ "bool", "render-boxes", "Whether or not to render the outline around the noteblocks.", true },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "untuned-side-color", "The color of the sides of the untuned blocks being rendered.", 204, 0, 0, 10 },
{ "color", "untuned-line-color", "The color of the lines of the untuned blocks being rendered.", 204, 0, 0, 255 },
{ "color", "tuned-side-color", "The color of the sides of the tuned blocks being rendered.", 0, 204, 0, 10 },
{ "color", "tuned-line-color", "The color of the lines of the tuned blocks being rendered.", 0, 204, 0, 255 },
{ "color", "hit-side-color", "The color of the sides being rendered on noteblock tune hit.", 255, 153, 0, 10 },
{ "color", "hit-line-color", "The color of the lines being rendered on noteblock tune hit.", 255, 153, 0, 255 },
{ "color", "scanned-noteblock-side-color", "The color of the sides of the scanned noteblocks being rendered.", 255, 255, 0, 30 },
{ "color", "scanned-noteblock-line-color", "The color of the lines of the scanned noteblocks being rendered.", 255, 255, 0, 255 },
{ "double", "note-text-scale", "The scale.", 1.5, 0, nil, 0, 10, 3 },
{ "bool", "show-scanned-noteblocks", "Show scanned Noteblocks", false },
} },
},
["notifier"] = {
{ "Totem Pops", {
{ "bool", "totem-pops", "Notifies you when a player pops a totem.", true },
{ "bool", "distance-check", "Limits the distance in which the pops are recognized.", false },
{ "int", "player-radius", "The radius in which to log totem pops.", 30, 1, 100, 1, 50, 0 },
{ "bool", "ignore-own", "Ignores your own totem pops.", false },
{ "bool", "ignore-friends", "Ignores friends totem pops.", false },
{ "bool", "ignore-others", "Ignores other players totem pops.", false },
} },
{ "Visual Range", {
{ "bool", "visual-range", "Notifies you when an entity enters your render distance.", false },
{ "enum", "event", "When to log the entities.", { "Spawn", "Despawn", "Both" }, "Both" },
{ "list", "entities", "Which entities to notify about.", "ENTITIES", { "Player" } },
{ "enum", "whitelist-mode", "How the Friends whitelist affects notifications.", { "Off", "Only", "Ignore" }, "Off" },
{ "bool", "ignore-fake-players", "Ignores fake players.", true },
{ "bool", "sound", "Emits a sound effect on enter / leave", true },
} },
{ "Pearl", {
{ "bool", "pearl", "Notifies you when a player is teleported using an ender pearl.", true },
{ "bool", "ignore-own", "Ignores your own pearls.", false },
{ "bool", "ignore-friends", "Ignores friends pearls.", false },
} },
{ "Joins/Leaves", {
{ "enum", "player-joins-leaves", "How to handle player join/leave notifications.", { "None", "Joins", "Leaves", "Both" }, "None" },
{ "int", "notification-delay", "How long to wait in ticks before posting the next join/leave notification in your chat.", 0, 0, 1000, 0, 100, 0 },
{ "bool", "simple-notifications", "Display join/leave notifications without a prefix, to reduce chat clutter.", true },
} },
},
["nuker"] = {
{ "General", {
{ "enum", "shape", "The shape of nuking algorithm.", { "Cube", "UniformCube", "Sphere" }, "Sphere" },
{ "enum", "mode", "The way the blocks are broken.", { "All", "Flatten", "Smash" }, "Flatten" },
{ "double", "range", "The break range.", 4, 0, nil, 0, 10, 3 },
{ "int", "up", "The break range.", 1, 0, nil, 0, 10, 0 },
{ "int", "down", "The break range.", 1, 0, nil, 0, 10, 0 },
{ "int", "left", "The break range.", 1, 0, nil, 0, 10, 0 },
{ "int", "right", "The break range.", 1, 0, nil, 0, 10, 0 },
{ "int", "forward", "The break range.", 1, 0, nil, 0, 10, 0 },
{ "int", "back", "The break range.", 1, 0, nil, 0, 10, 0 },
{ "double", "walls-range", "Range in which to break when behind blocks.", 4.0, 0, nil, 0, 6, 3 },
{ "int", "delay", "Delay in ticks between breaking blocks.", 0, nil, nil, 0, 10, 0 },
{ "int", "max-blocks-per-tick", "Maximum blocks to try to break per tick. Useful when insta mining.", 1, 1, nil, 1, 10, 0 },
{ "enum", "sort-mode", "The blocks you want to mine first.", { "None", "Closest", "Furthest", "TopDown" }, "Closest" },
{ "bool", "packet-mine", "Attempt to instamine everything at once.", false },
{ "bool", "only-suitable-tools", "Only mines when using an appropriate for the block.", false },
{ "bool", "interact", "Interacts with the block instead of mining.", false },
{ "bool", "rotate", "Rotates server-side to the block being mined.", true },
} },
{ "Whitelist", {
{ "enum", "list-mode", "Selection mode.", { "Whitelist", "Blacklist", "None" }, "Blacklist" },
{ "list", "blacklist", "The blocks you don't want to mine.", "BLOCKS", {  } },
{ "list", "whitelist", "The blocks you want to mine.", "BLOCKS", {  } },
{ "key", "select-block-bind", "Adds targeted block to list when this button is pressed." },
} },
{ "Render", {
{ "bool", "swing", "Whether to swing hand client-side.", true },
{ "bool", "bounding-box", "Enable rendering bounding box for Cube and Uniform Cube.", true },
{ "enum", "nuke-box-mode", "How the shape for the bounding box is rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The side color of the bounding box.", 16, 106, 144, 100 },
{ "color", "line-color", "The line color of the bounding box.", 16, 106, 144, 255 },
{ "bool", "broken-blocks", "Enable rendering bounding box for Cube and Uniform Cube.", true },
{ "enum", "nuke-block-mode", "How the shapes for broken blocks are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The side color of the target block rendering.", 255, 0, 0, 80 },
{ "color", "line-color", "The line color of the target block rendering.", 255, 0, 0, 255 },
} },
},
["offhand"] = {
{ "Combat", {
{ "int", "item-switch-delay", "The delay in ticks between slot movements.", 0, 0, nil, 0, 20, 0 },
{ "enum", "item", "Which item to hold in your offhand.", { "EGap", "Gap", "Crystal", "Totem", "Shield", "Potion" }, "Crystal" },
{ "bool", "hotbar", "Whether to use items from your hotbar.", false },
{ "bool", "right-gapple", "Will switch to a gapple when holding right click.(DO NOT USE WITH POTION ON)", false },
{ "bool", "sword-gapple", "Will switch to a gapple when holding a sword and right click.", false },
{ "bool", "always-gap-on-sword", "Holds an Enchanted Golden Apple when you are holding a sword.", false },
{ "bool", "always-pot-on-sword", "Will switch to a potion when holding a sword", false },
{ "bool", "sword-pot", "Will switch to a potion when holding a sword and right click.", false },
} },
{ "Totem", {
{ "double", "min-health", "Will hold a totem when below this amount of health.", 10, 0, 36, 0, 36, 3 },
{ "bool", "elytra", "Will always hold a totem while flying with an elytra.", false },
{ "bool", "falling", "Will hold a totem if fall damage could kill you.", false },
{ "bool", "explosion", "Will hold a totem when explosion damage could kill you.", true },
} },
},
["packet-canceller"] = {
{ "General", {
{ "list", "S2C-packets", "Server-to-client packets to cancel.", "PACKETS", {  } },
{ "list", "C2S-packets", "Client-to-server packets to cancel.", "PACKETS", {  } },
} },
},
["packet-logger"] = {
{ "General", {
{ "list", "S2C-packets", "Server-to-client packets to log.", "PACKETS", {  } },
{ "list", "C2S-packets", "Client-to-server packets to log.", "PACKETS", {  } },
} },
{ "Output", {
{ "bool", "show-timestamp", "Show timestamp for each logged packet.", true },
{ "bool", "show-packet-data", "Show the packet's toString() data for debugging.", false },
{ "bool", "show-count", "Show how many times each packet type has been logged.", true },
{ "bool", "show-summary", "Show final packet count summary when module is deactivated.", true },
{ "bool", "log-to-chat", "Log packets to chat.", true },
{ "bool", "log-to-file", "Save packet logs to a file in the meteor-client folder.", false },
{ "int", "flush-interval", "How often to flush logs to disk (in seconds).", 1, 1, nil, 1, 10, 0 },
{ "int", "max-file-size-mb", "Maximum size per log file in MB. Creates new file when exceeded.", 10, 1, nil, 1, 100, 0 },
{ "int", "max-total-logs-mb", "Maximum total disk space for all packet logs in MB. Deletes oldest when exceeded.", 50, 1, nil, 1, 500, 0 },
} },
},
["packet-mine"] = {
{ "General", {
{ "int", "delay", "Delay between mining blocks in ticks.", 1, 0, nil, 0, 10, 0 },
{ "bool", "rotate", "Sends rotation packets to the server when mining.", true },
{ "bool", "auto-switch", "Automatically switches to the best tool when the block is ready to be mined instantly.", false },
{ "bool", "not-on-use", "Won't auto switch if you're using an item.", true },
{ "bool", "obscure-breaking-progress", "Spams abort breaking packets to obscure the block mining progress from other players. Does not hide it perfectly.", false },
} },
{ "Render", {
{ "bool", "render", "Whether or not to render the block being mined.", true },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "ready-side-color", "The color of the sides of the blocks that can be broken.", 0, 204, 0, 10 },
{ "color", "ready-line-color", "The color of the lines of the blocks that can be broken.", 0, 204, 0, 255 },
{ "color", "side-color", "The color of the sides of the blocks being rendered.", 204, 0, 0, 10 },
{ "color", "line-color", "The color of the lines of the blocks being rendered.", 204, 0, 0, 255 },
} },
},
["parkour"] = {
{ "General", {
{ "double", "edge-distance", "How far from the edge should you jump.", 0.001, 0.001, 0.1, 0.001, 0.1, 3 },
} },
},
["pop-chams"] = {
{ "General", {
{ "bool", "only-one", "Only allow one ghost per player.", false },
{ "double", "render-time", "How long the ghost is rendered in seconds.", 1, 0.1, nil, 0.1, 6, 3 },
{ "double", "y-modifier", "How much should the Y position of the ghost change per second.", 0.75, nil, nil, -4, 4, 3 },
{ "double", "scale-modifier", "How much should the scale of the ghost change per second.", -0.25, nil, nil, -4, 4, 3 },
{ "bool", "fade-out", "Fades out the color.", true },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The side color.", 255, 255, 255, 25 },
{ "color", "line-color", "The line color.", 255, 255, 255, 127 },
} },
},
["potion-saver"] = {
{ "General", {
{ "list", "effects", "The effects to preserve.", "EFFECTS", {  } },
{ "bool", "only-when-stationary", "Only freezes effects when you aren't moving.", false },
} },
},
["quiver"] = {
{ "General", {
{ "list", "effects", "Which effects to shoot you with.", "EFFECTS", { "Strength" } },
{ "int", "cooldown", "How many ticks between shooting effects (19 minimum for NCP).", 10, 0, 40, 0, 40, 0 },
{ "bool", "check-effects", "Won't shoot you with effects you already have.", true },
{ "bool", "silent-bow", "Takes a bow from your inventory to quiver.", true },
{ "bool", "chat-info", "Sends info about quiver checks in chat.", false },
} },
{ "Safety", {
{ "bool", "only-in-holes", "Only quiver when you're in a hole.", true },
{ "bool", "only-on-ground", "Only quiver when you're on the ground.", true },
{ "double", "min-health", "How much health you must have to quiver.", 10, 0, 36, 0, 36, 3 },
} },
},
["reach"] = {
{ "General", {
{ "double", "extra-block-reach", "The distance to add to your block reach.", 0, nil, nil, 0, 1, 3 },
{ "double", "extra-entity-reach", "The distance to add to your entity reach.", 0, nil, nil, 0, 1, 3 },
} },
},
["reverse-step"] = {
{ "General", {
{ "double", "fall-speed", "How fast to fall in blocks per second.", 3, 0, nil, 0, 10, 3 },
{ "double", "fall-distance", "The maximum fall distance this setting will activate at.", 3, 0, nil, 0, 10, 3 },
{ "bool", "vehicles", "Whether or not reverse step should affect vehicles.", false },
} },
},
["rotation"] = {
{ "Yaw", {
{ "enum", "yaw-lock-mode", "The way in which your yaw is locked.", { "Smart", "Simple", "None" }, "Simple" },
{ "double", "yaw-angle", "Yaw angle in degrees.", 0, nil, 360, 0, 360, 3 },
} },
{ "Pitch", {
{ "enum", "pitch-lock-mode", "The way in which your pitch is locked.", { "Smart", "Simple", "None" }, "Simple" },
{ "double", "pitch-angle", "Pitch angle in degrees.", 0, -90, 90, -90, 90, 3 },
} },
},
["safe-walk"] = {
{ "General", {
{ "int", "minimum-fall-distance", "The minimum number of blocks you are expected to fall before the module activates.", 1, 1, nil, 1, 10, 0 },
{ "bool", "sneak", "Sneak when approaching edge of block.", false },
{ "bool", "safe-sneak", "Prevent you from falling if sneak doesn't trigger correctly.", true },
{ "bool", "sneak-on-sprint", "Sneak even when sprinting at the block edge.", true },
{ "double", "edge-distance", "Distance offset before reaching an edge.", 0.3, nil, nil, 0.0, 0.3, 2 },
} },
{ "Render", {
{ "bool", "render", "Render edge distance helper.", false },
{ "bool", "render-player-box", "Render player box helper.", false },
} },
},
["scaffold"] = {
{ "General", {
{ "list", "blocks", "Selected blocks.", "BLOCKS", {  } },
{ "enum", "blocks-filter", "How to use the block list setting", { "Whitelist", "Blacklist", "None" }, "Blacklist" },
{ "bool", "fast-tower", "Whether or not to scaffold upwards faster.", false },
{ "double", "tower-speed", "The speed at which to tower.", 0.5, 0, nil, 0, 1, 3 },
{ "bool", "while-moving", "Allows you to tower while moving.", false },
{ "bool", "only-on-click", "Only places blocks when holding right click.", false },
{ "bool", "swing", "Renders your client-side swing.", false },
{ "bool", "auto-switch", "Automatically swaps to a block before placing.", true },
{ "bool", "rotate", "Rotates towards the blocks being placed.", true },
{ "bool", "air-place", "Allow air place. This also allows you to modify scaffold radius.", false },
{ "double", "ahead-distance", "How far ahead to place blocks.", 0, 0, nil, 0, 1, 3 },
{ "double", "closest-block-range", "How far can scaffold place blocks when you are in air.", 4, 0, nil, 0, 8, 3 },
{ "double", "radius", "Scaffold radius.", 0, 0, 6, 0, 6, 3 },
{ "int", "blocks-per-tick", "How many blocks to place in one tick.", 3, 1, nil, 1, 10, 0 },
} },
{ "Render", {
{ "bool", "render", "Whether to render blocks that have been placed.", true },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The side color of the target block rendering.", 197, 137, 232, 10 },
{ "color", "line-color", "The line color of the target block rendering.", 197, 137, 232, 255 },
} },
},
["self-trap"] = {
{ "General", {
{ "list", "whitelist", "Which blocks to use.", "BLOCKS", { "Obsidian", "Netherite Block" } },
{ "enum", "top-mode", "Which positions to place on your top half.", { "AntiFacePlace", "Full", "Top", "None" }, "Top" },
{ "enum", "bottom-mode", "Which positions to place on your bottom half.", { "Single", "None" }, "None" },
{ "int", "place-delay", "How many ticks between block placements.", 1, nil, nil, 0, 10, 0 },
{ "bool", "center", "Centers you on the block you are standing on before placing.", true },
{ "bool", "turn-off", "Turns off after placing.", true },
{ "bool", "rotate", "Sends rotation packets to the server when placing.", true },
} },
{ "Render", {
{ "bool", "render", "Renders a block overlay where the blocks will be placed.", true },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The color of the sides of the blocks being rendered.", 204, 0, 0, 10 },
{ "color", "line-color", "The color of the lines of the blocks being rendered.", 204, 0, 0, 255 },
} },
},
["self-web"] = {
{ "General", {
{ "enum", "mode", "The mode to use for selfweb.", { "Normal", "Smart" }, "Normal" },
{ "int", "range", "How far away the player has to be from you to place webs. Requires Mode to Smart.", 3, 1, nil, 1, 7, 0 },
{ "bool", "double-place", "Places webs in your upper hitbox as well.", false },
{ "bool", "auto-toggle", "Toggles off after placing the webs.", true },
{ "bool", "rotate", "Forces you to rotate downwards when placing webs.", true },
} },
},
["server-spoof"] = {
{ "General", {
{ "bool", "spoof-brand", "Whether or not to spoof the brand.", true },
{ "text", "brand", "Specify the brand that will be send to the server.", "vanilla" },
{ "bool", "resource-pack", "Spoof accepting server resource pack.", false },
{ "bool", "block-channels", "Whether or not to block some channels.", true },
{ "text", "channels", "If the channel contains the keyword, this outgoing channel will be blocked.", "fabric | minecraft:register" },
} },
},
["slippy"] = {
{ "General", {
{ "double", "friction", "The base friction level.", 1, 0.01, 1.1, 0.01, 1.1, 3 },
{ "enum", "list-mode", "The mode to select blocks.", { "Whitelist", "Blacklist", "None" }, "Blacklist" },
{ "list", "ignored-blocks", "Decide which blocks not to slip on", "BLOCKS", {  } },
{ "list", "allowed-blocks", "Decide which blocks to slip on", "BLOCKS", {  } },
} },
},
["sound-blocker"] = {
{ "General", {
{ "list", "sounds", "Sounds to block.", "SOUNDS", {  } },
} },
},
["spam"] = {
{ "General", {
{ "text", "messages", "Messages to use for spam.", "Meteor on Crack!" },
{ "int", "delay", "The delay between specified messages in ticks.", 20, 0, nil, 0, 200, 0 },
{ "bool", "disable-on-leave", "Disables spam when you leave a server.", true },
{ "bool", "disable-on-disconnect", "Disables spam when you are disconnected from a server.", true },
{ "bool", "randomise", "Selects a random message from your spam message list.", false },
{ "bool", "auto-split-messages", "Automatically split up large messages after a certain length", false },
{ "int", "split-length", "The length after which to split messages in chat", 256, 1, nil, 1, 256, 0 },
{ "int", "split-delay", "The delay between split messages in ticks.", 20, 0, nil, 0, 200, 0 },
{ "bool", "bypass", "Add random text at the end of the message to try to bypass anti spams.", false },
{ "bool", "include-uppercase-characters", "Whether the bypass text should include uppercase characters.", true },
{ "int", "length", "Number of characters used to bypass anti spam.", 16, nil, nil, 1, 256, 0 },
} },
},
["spawn-proofer"] = {
{ "General", {
{ "int", "place-delay", "The tick delay between placing blocks.", 1, 0, 10, 0, 10, 0 },
{ "double", "place-range", "How far away from the player you can place a block.", 4.5, 0, nil, 0, 6, 3 },
{ "double", "walls-range", "How far away from the player you can place a block behind walls.", 4.5, 0, nil, 0, 6, 3 },
{ "int", "blocks-per-tick", "How many blocks to place in one tick.", 1, 1, nil, 1, 10, 0 },
{ "int", "light-level", "Light levels to spawn proof. Old spawning light: 7.", 0, 0, nil, 0, 15, 0 },
{ "list", "blocks", "Block to use for spawn proofing.", "BLOCKS", { "Torch", "Stone Button", "Stone Slab" } },
{ "enum", "mode", "Which spawn types should be spawn proofed.", { "Always", "Potential", "Both" }, "Both" },
{ "bool", "rotate", "Rotates towards the blocks being placed.", true },
} },
},
["speed"] = {
{ "General", {
{ "enum", "mode", "The method of applying speed.", { "Strafe", "Vanilla" }, "Vanilla" },
{ "double", "vanilla-speed", "The speed in blocks per second.", 5.6, 0, nil, 0, 20, 3 },
{ "double", "strafe-speed", "The speed.", 1.6, 0, nil, 0, 3, 3 },
{ "bool", "speed-limit", "Limits your speed on servers with very strict anticheats.", false },
{ "double", "timer", "Timer override.", 1, 0.01, nil, 0.01, 10, 3 },
{ "bool", "in-liquids", "Uses speed when in lava or water.", false },
{ "bool", "when-sneaking", "Uses speed when sneaking.", false },
{ "bool", "only-on-ground", "Uses speed only when standing on a block.", false },
} },
},
["speed-mine"] = {
{ "General", {
{ "enum", "mode", "", { "Normal", "Haste", "Damage" }, "Damage" },
{ "list", "blocks", "Selected blocks.", "BLOCKS", {  } },
{ "enum", "blocks-filter", "How to use the blocks setting.", { "Whitelist", "Blacklist", "None" }, "Blacklist" },
{ "double", "modifier", "Mining speed modifier. An additional value of 0.2 is equivalent to one haste level (1.2 = haste 1).", 1.4, 0, nil, 0, 10, 3 },
{ "int", "haste-amplifier", "What value of haste to give you. Above 2 not recommended.", 2, 1, nil, 1, 10, 0 },
{ "bool", "instamine", "Whether or not to instantly mine blocks under certain conditions.", true },
{ "bool", "grim-bypass", "Bypasses Grim's fastbreak check, working as of 2.3.58", false },
} },
},
["spider"] = {
{ "General", {
{ "double", "climb-speed", "The speed you go up blocks.", 0.2, 0.0, nil, 0, 10, 3 },
} },
},
["sprint"] = {
{ "General", {
{ "enum", "sprint-mode", "What mode of sprinting.", { "Strict", "Rage" }, "Strict" },
{ "bool", "keep-sprint", "Whether to keep sprinting after attacking.", false },
{ "bool", "unsprint-on-hit", "Whether to stop sprinting before attacking, to ensure you get crits and sweep attacks.", false },
{ "bool", "unsprint-in-water", "Whether to stop sprinting when in water.", true },
{ "bool", "sprint-while-stationary", "Sprint even when not moving.", false },
} },
},
["stash-finder"] = {
{ "General", {
{ "list", "storage-blocks", "Select the storage blocks to search for.", "STORAGE", {  } },
{ "int", "minimum-storage-count", "The minimum amount of storage blocks in a chunk to record the chunk.", 4, 1, nil, 1, 10, 0 },
{ "list", "blacklisted-support-blocks", "Blocks that prevent counting a storage block entity when it sits on them.", "BLOCKS", {  } },
{ "int", "minimum-distance", "The minimum distance you must be from spawn to record a certain chunk.", 0, 0, nil, 0, 10000, 0 },
{ "bool", "notifications", "Sends Minecraft notifications when new stashes are found.", true },
{ "enum", "notification-mode", "The mode to use for notifications.", { "Chat", "Toast", "Both" }, "Both" },
} },
{ "Render", {
{ "bool", "render-tracer", "Renders a tracer to the last found stash.", true },
{ "color", "tracer-color", "Color of the stash tracer.", 255, 215, 0, 255 },
{ "int", "tracer-hide-at-distance", "Hide the trace when you are this close to the stash.", 16, 1, nil, 1, 50, 0 },
{ "int", "tracer-max-distance", "Hide the trace when you are farther than this distance from the stash.", 2000, 10, nil, 50, 10000, 0 },
{ "bool", "render-chunk-column", "Renders a vertical column at the center of traced chunks.", false },
{ "color", "chunk-column-color", "Color of the stash tracer column.", 255, 215, 0, 100 },
{ "key", "clear-traces-bind", "Keybind to clear all stash traces." },
} },
},
["step"] = {
{ "General", {
{ "double", "height", "Step height.", 1.25, 0, nil, 0, 10, 3 },
{ "enum", "active-when", "Step is active when you meet these requirements.", { "Always", "Sneaking", "NotSneaking" }, "Always" },
{ "bool", "safe-step", "Doesn't let you step out of a hole if you are low on health or there is a crystal nearby.", false },
{ "int", "step-health", "The health you stop being able to step at.", 5, 1, 36, 1, 36, 0 },
} },
},
["storage-esp"] = {
{ "General", {
{ "enum", "mode", "Rendering mode.", { "Box", "Shader" }, "Shader" },
{ "list", "storage-blocks", "Select the storage blocks to display.", "STORAGE", {  } },
{ "bool", "tracers", "Draws tracers to storage blocks.", false },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "int", "fill-opacity", "The opacity of the shape fill.", 50, 0, 255, 0, 255, 0 },
{ "int", "width", "The width of the shader outline.", 1, 1, 10, 1, 5, 0 },
{ "double", "glow-multiplier", "Multiplier for glow effect", 3.5, 0, nil, 0, 10, 3 },
{ "color", "chest", "The color of chests.", 255, 160, 0, 255 },
{ "color", "trapped-chest", "The color of trapped chests.", 255, 0, 0, 255 },
{ "color", "barrel", "The color of barrels.", 255, 160, 0, 255 },
{ "color", "shulker", "The color of Shulker Boxes.", 255, 160, 0, 255 },
{ "color", "ender-chest", "The color of Ender Chests.", 120, 0, 255, 255 },
{ "color", "other", "The color of furnaces, dispensers, droppers and hoppers.", 140, 140, 140, 255 },
{ "double", "fade-distance", "The distance at which the color will fade.", 6, 0, nil, 0, 12, 3 },
} },
{ "Opened Rendering", {
{ "bool", "hide-opened", "Hides opened containers.", false },
{ "color", "opened-color", "Optional setting to change colors of opened chests, as opposed to not rendering. Disabled at zero opacity.", 203, 90, 203, 0 },
} },
},
["surround"] = {
{ "General", {
{ "list", "blocks", "What blocks to use for surround.", "BLOCKS", { "Obsidian", "Crying Obsidian", "Netherite Block" } },
{ "int", "delay", "Delay, in ticks, between block placements.", 0, 0, nil, 0, 10, 0 },
{ "int", "blocks-per-tick", "How many blocks to place in one tick.", 1, 1, nil, 1, 10, 0 },
{ "enum", "center", "Teleports you to the center of the block.", { "Never", "OnActivate", "Incomplete", "Always" }, "Incomplete" },
{ "bool", "double-height", "Places obsidian on top of the original surround blocks to prevent people from face-placing you.", false },
{ "bool", "only-on-ground", "Works only when you are standing on blocks.", true },
{ "bool", "air-place", "Allows Surround to place blocks in the air.", true },
{ "bool", "toggle-modules", "Turn off other modules when surround is activated.", false },
{ "bool", "toggle-back-on", "Turn the other modules back on when surround is deactivated.", false },
{ "list", "modules", "Which modules to disable on activation.", "MODULES", {  } },
{ "bool", "rotate", "Automatically faces towards the obsidian being placed.", true },
{ "bool", "protect", "Attempts to break crystals around surround positions to prevent surround break.", true },
} },
{ "Toggles", {
{ "bool", "toggle-on-y-change", "Automatically disables when your y level changes (step, jumping, etc).", true },
{ "bool", "toggle-on-complete", "Toggles off when all blocks are placed.", false },
{ "bool", "toggle-on-death", "Toggles off when you die.", true },
} },
{ "Render", {
{ "bool", "swing", "Render your hand swinging when placing surround blocks.", true },
{ "bool", "render", "Renders a block overlay where the obsidian will be placed.", true },
{ "bool", "below", "Renders the block below you.", false },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "safe-side-color", "The side color for safe blocks.", 13, 255, 0, 0 },
{ "color", "safe-line-color", "The line color for safe blocks.", 13, 255, 0, 0 },
{ "color", "normal-side-color", "The side color for normal blocks.", 0, 255, 238, 12 },
{ "color", "normal-line-color", "The line color for normal blocks.", 0, 255, 238, 100 },
{ "color", "unsafe-side-color", "The side color for unsafe blocks.", 204, 0, 0, 12 },
{ "color", "unsafe-line-color", "The line color for unsafe blocks.", 204, 0, 0, 100 },
} },
},
["swarm"] = {
{ "General", {
{ "enum", "mode", "What type of client to run.", { "Host", "Worker" }, "Host" },
{ "text", "ip", "The IP address of the host server.", "localhost" },
{ "int", "port", "The port used for connections.", 6969, 1, 65535, 1, 10, 0 },
} },
},
["time-changer"] = {
{ "General", {
{ "double", "time", "The specified time to be set.", 0, nil, nil, -20000, 20000, 3 },
} },
},
["timer"] = {
{ "General", {
{ "double", "multiplier", "The timer multiplier amount.", 1, 0.1, nil, 0.1, 10, 3 },
} },
},
["tracers"] = {
{ "General", {
{ "list", "entities", "Select specific entities.", "ENTITIES", { "Player" } },
{ "bool", "ignore-self", "Doesn't draw tracers to yourself when in third person or freecam.", false },
{ "bool", "ignore-friends", "Doesn't draw tracers to friends.", false },
{ "bool", "show-invisible", "Shows invisible entities.", true },
} },
{ "Appearance", {
{ "enum", "style", "What display mode should be used", { "Lines", "Offscreen" }, "Lines" },
{ "enum", "target", "What part of the entity to target.", { "Head", "Body", "Feet" }, "Body" },
{ "bool", "stem", "Draw a line through the center of the tracer target.", true },
{ "int", "max-distance", "Maximum distance for tracers to show.", 256, 0, nil, 0, 256, 0 },
{ "int", "distance-offscreen", "Offscreen's distance from center.", 200, 0, nil, 0, 500, 0 },
{ "int", "size-offscreen", "Offscreen's size.", 10, 2, nil, 2, 50, 0 },
{ "bool", "blink-offscreen", "Make offscreen Blink.", true },
{ "double", "blink-offscreen-speed", "Offscreen's blink speed.", 4, 1, nil, 1, 15, 3 },
} },
{ "Colors", {
{ "bool", "distance-colors", "Changes the color of tracers depending on distance.", false },
{ "bool", "show-friend-colors", "Whether or not to override the distance color of friends with the friend color.", true },
{ "color", "players-colors", "The player's color.", 205, 205, 205, 127 },
{ "color", "animals-color", "The animal's color.", 145, 255, 145, 127 },
{ "color", "water-animals-color", "The water animal's color.", 145, 145, 255, 127 },
{ "color", "monsters-color", "The monster's color.", 255, 145, 145, 127 },
{ "color", "ambient-color", "The ambient color.", 75, 75, 75, 127 },
{ "color", "misc-color", "The misc color.", 145, 145, 145, 127 },
} },
},
["trail"] = {
{ "General", {
{ "list", "particles", "Particles to draw.", "PARTICLES", {  } },
{ "bool", "pause-when-stationary", "Whether or not to add particles when you are not moving.", true },
} },
},
["trajectories"] = {
{ "General", {
{ "list", "items", "Items to display trajectories for.", "ITEMS", {  } },
{ "bool", "other-players", "Calculates trajectories for other players.", true },
{ "bool", "fired-projectiles", "Calculates trajectories for already fired projectiles.", false },
{ "bool", "ignore-wither-skulls", "Whether to ignore fired wither skulls.", false },
{ "bool", "accurate", "Whether or not to calculate more accurate.", false },
{ "int", "simulation-steps", "How many steps to simulate projectiles. Zero for no limit", 500, nil, nil, 0, 5000, 0 },
} },
{ "Render", {
{ "int", "ignore-rendering-first-ticks", "Ignores rendering the first given ticks, to make the rest of the path more visible.", 3, 0, nil, 0, 10, 0 },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The side color.", 255, 150, 0, 35 },
{ "color", "line-color", "The line color.", 255, 150, 0, 255 },
{ "bool", "render-position-boxes", "Renders the actual position the projectile will be at each tick along it's trajectory.", false },
{ "double", "position-box-size", "The size of the box drawn at the simulated positions.", 0.02, nil, nil, 0.01, 0.1, 3 },
{ "color", "position-side-color", "The side color.", 255, 150, 0, 35 },
{ "color", "position-line-color", "The line color.", 255, 150, 0, 255 },
} },
},
["trident-boost"] = {
{ "General", {
{ "double", "boost", "How much your velocity is multiplied by when using riptide.", 2, 0.1, nil, 1, 10, 3 },
{ "bool", "out-of-water", "Whether riptide should work out of water", true },
} },
},
["tunnel-esp"] = {
{ "General", {
{ "double", "height", "Height of the rendered box.", 0.1, nil, nil, 0, 2, 3 },
{ "bool", "connected", "If neighbouring holes should be connected.", true },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The side color.", 255, 175, 25, 50 },
{ "color", "line-color", "The line color.", 255, 175, 25, 255 },
} },
},
["vein-miner"] = {
{ "General", {
{ "list", "blocks", "Which blocks to select.", "BLOCKS", { "Stone", "Dirt", "Grass Block" } },
{ "enum", "mode", "Selection mode.", { "Whitelist", "Blacklist", "None" }, "Blacklist" },
{ "int", "depth", "Amount of iterations used to scan for similar blocks.", 3, 1, nil, 1, 15, 0 },
{ "int", "delay", "Delay between mining blocks.", 0, 0, nil, 0, 20, 0 },
{ "bool", "rotate", "Sends rotation packets to the server when mining.", true },
} },
{ "Render", {
{ "bool", "swing-hand", "Swing hand client-side.", true },
{ "bool", "render", "Whether or not to render the block being mined.", true },
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "side-color", "The color of the sides of the blocks being rendered.", 204, 0, 0, 10 },
{ "color", "line-color", "The color of the lines of the blocks being rendered.", 204, 0, 0, 255 },
} },
},
["velocity"] = {
{ "General", {
{ "bool", "knockback", "Modifies the amount of knockback you take from attacks.", true },
{ "double", "knockback-horizontal", "How much horizontal knockback you will take.", 0, nil, nil, 0, 1, 3 },
{ "double", "knockback-vertical", "How much vertical knockback you will take.", 0, nil, nil, 0, 1, 3 },
{ "bool", "explosions", "Modifies your knockback from explosions.", true },
{ "double", "explosions-horizontal", "How much velocity you will take from explosions horizontally.", 0, nil, nil, 0, 1, 3 },
{ "double", "explosions-vertical", "How much velocity you will take from explosions vertically.", 0, nil, nil, 0, 1, 3 },
{ "bool", "liquids", "Modifies the amount you are pushed by flowing liquids.", true },
{ "double", "liquids-horizontal", "How much velocity you will take from liquids horizontally.", 0, nil, nil, 0, 1, 3 },
{ "double", "liquids-vertical", "How much velocity you will take from liquids vertically.", 0, nil, nil, 0, 1, 3 },
{ "bool", "entity-push", "Modifies the amount you are pushed by entities.", true },
{ "double", "entity-push-amount", "How much you will be pushed.", 0, nil, nil, 0, 1, 3 },
{ "bool", "blocks", "Prevents you from being pushed out of blocks.", true },
{ "bool", "sinking", "Prevents you from sinking in liquids.", false },
{ "bool", "fishing", "Prevents you from being pulled by fishing rods.", false },
} },
},
["void-esp"] = {
{ "General", {
{ "bool", "air-only", "Checks bedrock only for air blocks.", false },
{ "int", "horizontal-radius", "Horizontal radius in which to search for holes.", 64, 0, nil, 0, 256, 0 },
{ "int", "hole-height", "The minimum hole height to be rendered.", 1, 1, nil, 1, 5, 0 },
{ "bool", "nether-roof", "Check for holes in nether roof.", true },
} },
{ "Render", {
{ "enum", "shape-mode", "How the shapes are rendered.", { "Lines", "Sides", "Both" }, "Both" },
{ "color", "fill-color", "The color that fills holes in the void.", 225, 25, 25, 50 },
{ "color", "line-color", "The color to draw lines of holes to the void.", 225, 25, 255, 255 },
} },
},
["wall-hack"] = {
{ "General", {
{ "int", "opacity", "The opacity for rendered blocks.", 0, 0, 255, 0, 255, 0 },
{ "list", "blocks", "What blocks should be targeted for Wall Hack.", "BLOCKS", {  } },
{ "bool", "occlude-chunks", "Whether caves should occlude underground (may look wonky when on).", false },
} },
},
["waypoints"] = {
{ "General", {
{ "int", "text-render-distance", "Maximum distance from the center of the screen at which text will be rendered.", 100, 0, nil, 0, 200, 0 },
{ "int", "waypoint-fade-distance", "The distance to a waypoint at which it begins to start fading.", 20, 0, nil, 0, 100, 0 },
} },
{ "Death Position", {
{ "int", "max-death-positions", "The amount of death positions to save, 0 to disable", 0, 0, nil, 0, 20, 0 },
{ "bool", "chat", "Send a chat message with your position once you die", false },
} },
},
["weather-changer"] = {
{ "General", {
{ "double", "rain-level", "The specified rain level to be set.", 0, nil, nil, 0, 1, 3 },
{ "double", "thunder-level", "The specified thunder level to be set.", 0, nil, nil, 0, 1, 3 },
} },
},
["xray"] = {
{ "General", {
{ "list", "whitelist", "Which blocks to show x-rayed.", "BLOCKS", {  } },
{ "int", "opacity", "The opacity for all other blocks.", 25, 0, 255, 0, 255, 0 },
{ "enum", "fluid-opacity", "Which fluids should use xray opacity.", { "None", "Water", "Lava", "Both" }, "Both" },
{ "bool", "exposed-only", "Show only exposed ores.", false },
} },
},
["zoom"] = {
{ "General", {
{ "double", "zoom", "How much to zoom.", 6, 1, nil, 1, 10, 3 },
{ "double", "scroll-sensitivity", "Allows you to change zoom value using scroll wheel. 0 to disable.", 1, 0, nil, 0, 10, 3 },
{ "bool", "smooth", "Smooth transition.", true },
{ "bool", "cinematic", "Enables cinematic camera.", false },
{ "bool", "hide-HUD", "Whether or not to hide the Minecraft HUD.", false },
{ "bool", "show-hands", "Whether or not to render your hands.", false },
} },
},
}
local Options = {
BLOCKS = { "Stone", "Granite", "Diorite", "Andesite", "Deepslate", "Dirt", "Grass Block", "Cobblestone", "Oak Planks", "Sand", "Gravel", "Gold Ore", "Iron Ore", "Coal Ore", "Diamond Ore", "Emerald Ore", "Lapis Ore", "Redstone Ore", "Ancient Debris", "Obsidian", "Crying Obsidian", "Bedrock", "Netherrack", "Glowstone", "Ender Chest", "Chest", "Barrel", "Shulker Box", "Furnace", "Crafting Table", "Anvil", "Respawn Anchor", "Netherite Block", "Diamond Block", "Iron Block", "Cobweb", "Torch", "TNT", "Spawner" },
STORAGE = { "Chest", "Trapped Chest", "Barrel", "Shulker Box", "Ender Chest", "Furnace", "Blast Furnace", "Smoker", "Dispenser", "Dropper", "Hopper", "Brewing Stand", "Crafter" },
ITEMS = { "Wooden Sword", "Stone Sword", "Iron Sword", "Golden Sword", "Diamond Sword", "Netherite Sword", "Wooden Axe", "Stone Axe", "Iron Axe", "Diamond Axe", "Netherite Axe", "Mace", "Trident", "Bow", "Crossbow", "Shield", "Totem Of Undying", "Golden Apple", "Enchanted Golden Apple", "Ender Pearl", "Experience Bottle", "End Crystal", "Obsidian", "Elytra", "Firework Rocket", "Cooked Beef", "Bread", "Golden Carrot", "Chorus Fruit", "Rotten Flesh", "Spider Eye", "Poisonous Potato", "Pufferfish", "Suspicious Stew" },
ENTITIES = { "Player", "Zombie", "Skeleton", "Creeper", "Spider", "Enderman", "Witch", "Slime", "Blaze", "Ghast", "Piglin", "Piglin Brute", "Hoglin", "Wither Skeleton", "Wither", "Warden", "Ender Dragon", "Cow", "Pig", "Sheep", "Chicken", "Horse", "Wolf", "Cat", "Villager", "Iron Golem", "Item", "Arrow", "Ender Pearl", "Experience Orb", "End Crystal", "Armor Stand", "Boat", "Minecart" },
EFFECTS = { "Speed", "Slowness", "Haste", "Mining Fatigue", "Strength", "Instant Health", "Instant Damage", "Jump Boost", "Nausea", "Regeneration", "Resistance", "Fire Resistance", "Water Breathing", "Invisibility", "Blindness", "Night Vision", "Hunger", "Weakness", "Poison", "Wither", "Health Boost", "Absorption", "Saturation", "Glowing", "Levitation", "Luck", "Slow Falling", "Darkness" },
SOUNDS = { "Ambient Cave", "Block Note Block Harp", "Entity Experience Orb Pickup", "Entity Generic Explode", "Entity Player Levelup", "Entity Totem Use", "Item Totem Use", "Ui Button Click", "Weather Rain", "Entity Lightning Bolt Thunder" },
PACKETS = { "Player Move", "Player Action", "Player Interact Entity", "Player Interact Block", "Hand Swing", "Chat Message", "Keep Alive", "Close Handled Screen", "Click Slot", "Update Selected Slot" },
PARTICLES = { "Explosion", "Explosion Emitter", "Firework", "Totem Of Undying", "Campfire Cosy Smoke", "Ash", "Smoke", "Large Smoke", "Lava", "Dust", "Effect", "Portal" },
ENCHANTMENTS = { "Protection", "Fire Protection", "Feather Falling", "Blast Protection", "Projectile Protection", "Thorns", "Sharpness", "Smite", "Knockback", "Fire Aspect", "Looting", "Efficiency", "Silk Touch", "Unbreaking", "Fortune", "Power", "Punch", "Flame", "Infinity", "Mending", "Binding Curse", "Vanishing Curse", "Frost Walker" },
SCREENS = { "Inventory", "Generic Container", "Crafting", "Furnace", "Anvil", "Beacon", "Brewing Stand", "Enchantment", "Grindstone", "Hopper", "Loom", "Merchant", "Shulker Box", "Smithing", "Stonecutter" },
}
local ExtraOptions = {
BLOCKS = { "Andesite", "Coal Ore", "Cobblestone", "Cobweb", "Crying Obsidian", "Deepslate Diamond Ore", "Diamond Ore", "Diorite", "Dirt", "Granite", "Grass Block", "Nether Quartz Ore", "Netherite Block", "Netherrack", "Obsidian", "Redstone Ore", "Respawn Anchor", "Stone", "Stone Button", "Stone Slab", "Torch" },
EFFECTS = { "Strength" },
ENCHANTMENTS = { "Binding Curse", "Blast Protection", "Fire Protection", "Frost Walker", "Projectile Protection", "Protection" },
ENTITIES = { "Bee", "Cat", "Chicken", "Cow", "Donkey", "End Crystal", "Fox", "Hoglin", "Horse", "Item", "Llama", "Mooshroom", "Ocelot", "Panda", "Pig", "Player", "Rabbit", "Sheep", "Strider", "Turtle", "Warden", "Wither", "Wolf" },
ITEMS = { "Basalt", "Blackstone", "Charcoal", "Chicken", "Chorus Fruit", "Coal", "Copper Ore", "Diamond", "Diamond Axe", "Diamond Sword", "Enchanted Golden Apple", "Ghast Tear", "Glowstone", "Glowstone Dust", "Gold Nugget", "Gold Ore", "Golden Apple", "Golden Sword", "Iron Ore", "Magma Block", "Netherrack", "Poisonous Potato", "Pufferfish", "Quartz", "Raw Copper", "Raw Gold", "Raw Iron", "Rotten Flesh", "Soul Sand", "Soul Soil", "Spider Eye", "Suspicious Stew", "Trident" },
}
for SetName, Extra in ExtraOptions do
local List = Options[SetName] or {}
Options[SetName] = List
for v, Value3 in Extra do
if table.find(List, Value3) == nil then
table.insert(List, Value3)
end
end
table.sort(List)
end
local Icons = { Combat = "C", Player = "P", Movement = "M", Render = "R", World = "W", Misc = "X" }
local Functional = {
["speed"] = true,
["flight"] = true,
["high-jump"] = true,
["fullbright"] = true,
["zoom"] = true,
["time-changer"] = true,
["esp"] = true,
["notifier"] = true,
}
local Fonts = { "RobotoMono", "Code", "BuilderSans", "Gotham", "SourceSans", "Arial", "Ubuntu", "Montserrat", "Nunito", "Arimo" }
local WhitelistFeatures = {
{ key = "esp", title = "ESP Whitelist", description = "Only draw ESP on whitelisted players." },
{ key = "tracers", title = "Tracers Whitelist", description = "Only draw tracers to whitelisted players." },
{ key = "nametags", title = "Nametags Whitelist", description = "Only draw nametags for whitelisted players." },
{ key = "notifier", title = "Notifier Whitelist", description = "Only notify about whitelisted players." },
}
local Theme = {
{ "Colors", {
{ "Accent Color", "AccentColor", nil, "Main color of the GUI." },
{ "Checkbox Color", "CheckboxColor", nil, "Color of checkbox." },
{ "Plus Color", "PlusColor", nil, "Color of plus button." },
{ "Minus Color", "MinusColor", nil, "Color of minus button." },
{ "Favorite Color", "FavoriteColor", nil, "Color of checked favorite button." },
} },
{ "Text", {
{ "Text Color", "TextColor", nil, "Color of text." },
{ "Text Secondary Text Color", "TextSecondaryColor", nil, "Color of secondary text." },
{ "Text Highlight Color", "TextHighlightColor", "TextHighlightTransparency", "Color of text highlighting." },
{ "Title Text Color", "TitleTextColor", nil, "Color of title text." },
{ "Logged In Text Color", "LoggedInColor", nil, "Color of logged in account name." },
{ "Placeholder Color", "PlaceholderColor", "PlaceholderTransparency", "Color of placeholder text." },
} },
{ "Background", {
{ "Background Color", "BackgroundColor", "BackgroundTransparency", "Color of background." },
{ "Hovered Background Color", "BackgroundHoveredColor", nil, "Color of background when hovered." },
{ "Pressed Background Color", "BackgroundPressedColor", nil, "Color of background when pressed." },
{ "Module Background Color", "ModuleBackgroundColor", nil, "Color of module background when active." },
} },
{ "Outline", {
{ "Outline Color", "OutlineColor", nil, "Color of outline." },
{ "Hovered Outline Color", "OutlineHoveredColor", nil, "Color of outline when hovered." },
{ "Pressed Outline Color", "OutlinePressedColor", nil, "Color of outline when pressed." },
} },
{ "Separator", {
{ "Separator Text Color", "SeparatorTextColor", nil, "Color of separator text" },
{ "Separator Center Color", "SeparatorCenterColor", nil, "Center color of separators." },
{ "Separator Edges Color", "SeparatorEdgesColor", "SeparatorEdgesTransparency", "Color of separator edges." },
} },
{ "Scrollbar", {
{ "Scrollbar Color", "ScrollbarColor", "ScrollbarTransparency", "Color of Scrollbar." },
{ "Hovered Scrollbar Color", "ScrollbarHoveredColor", nil, "Color of Scrollbar when hovered." },
{ "Pressed Scrollbar Color", "ScrollbarPressedColor", nil, "Color of Scrollbar when pressed." },
} },
{ "Slider", {
{ "Slider Handle Color", "SliderHandleColor", nil, "Color of slider-handle." },
{ "Hovered Slider Handle Color", "SliderHandleHoveredColor", nil, "Color of slider-handle when hovered." },
{ "Pressed Slider Handle Color", "SliderHandlePressedColor", nil, "Color of slider-handle when pressed." },
{ "Slider Left Color", "SliderLeftColor", nil, "Color of slider left part." },
{ "Slider Right Color", "SliderRightColor", nil, "Color of slider right part." },
} },
}
local Demo = nil
local Title2 = Meteor.NameToTitle
local function IsOn(Name)
local ModuleWidget = Demo.modules[Title2(Name)]
return ModuleWidget ~= nil and ModuleWidget.LastCycleTick ~= -1 and ModuleWidget.state.IsEnabled.value == true
end
local function Value3(Name, Group, SettingTitle, Default)
local Values = Demo.values[Title2(Name)]
local State = Values and Values[Group .. "/" .. SettingTitle]
if State == nil or State.value == nil then
return Default
end
return State.value
end
local function GetCharacter()
local Char = Lp.Character
local Hum = Char and Char:FindFirstChildOfClass("Humanoid")
local Root2 = Char and Char:FindFirstChild("HumanoidRootPart")
return Char, Hum, Root2
end
local Info = {
["speed"] = function()
return Value3("speed", "General", "Mode")
end,
["flight"] = function()
return Value3("flight", "General", "Mode")
end,
["fullbright"] = function()
return Value3("fullbright", "General", "Mode")
end,
["zoom"] = function()
local Zoom = Value3("zoom", "General", "Zoom")
return if Zoom then string.format("%.1fx", Zoom) else nil
end,
["esp"] = function()
return Value3("esp", "General", "Mode")
end,
["timer"] = function()
local Multiplier = Value3("timer", "General", "Multiplier")
return if Multiplier then string.format("%.2f", Multiplier) else nil
end,
}
local Memory = {}
local function RestoreSpeed()
local Saved = Memory.speed
Memory.speed = nil
if Saved and Saved.humanoid.Parent then
Saved.humanoid.WalkSpeed = Saved.WalkSpeed
end
end
local function RestoreJump()
local Saved = Memory.jump
Memory.jump = nil
if Saved and Saved.humanoid.Parent then
Saved.humanoid.JumpPower = Saved.JumpPower
Saved.humanoid.JumpHeight = Saved.JumpHeight
end
end
local function ClearEsp()
if Memory.esp then
for v, Highlight in Memory.esp do
Highlight:Destroy()
end
end
Memory.esp = nil
end
local function Step(DeltaTime)
local v, Hum, Root2 = GetCharacter()
local Camera = workspace.CurrentCamera
if IsOn("speed") and Hum then
local Saved = Memory.speed
if Saved == nil or Saved.humanoid ~= Hum then
RestoreSpeed()
Saved = { humanoid = Hum, WalkSpeed = Hum.WalkSpeed }
Memory.speed = Saved
end
local Factor
if Value3("speed", "General", "Mode") == "Strafe" then
Factor = Value3("speed", "General", "Strafe Speed", 1.6) * 1.5
else
Factor = Value3("speed", "General", "Vanilla Speed", 5.6) / 4.317
end
Hum.WalkSpeed = Saved.WalkSpeed * Factor
elseif Memory.speed then
RestoreSpeed()
end
if IsOn("high-jump") and Hum then
local Saved = Memory.jump
if Saved == nil or Saved.humanoid ~= Hum then
RestoreJump()
Saved = { humanoid = Hum, JumpPower = Hum.JumpPower, JumpHeight = Hum.JumpHeight }
Memory.jump = Saved
end
local Multiplier = Value3("high-jump", "General", "Jump Multiplier", 1)
Hum.JumpPower = Saved.JumpPower * Multiplier
Hum.JumpHeight = Saved.JumpHeight * Multiplier * Multiplier
elseif Memory.jump then
RestoreJump()
end
if IsOn("flight") and Hum and Root2 then
local Speed = Value3("flight", "General", "Speed", 0.1) * 500
local Move = Hum.MoveDirection * Speed
local VerticalSpeed = if Value3("flight", "General", "Vertical Speed Match", false) then Speed else Speed * 0.6
local Vertical = workspace.Gravity * DeltaTime * 0.5
if UserInputService:GetFocusedTextBox() == nil then
if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
Vertical += VerticalSpeed
end
if not Value3("flight", "General", "No Sneak", false) and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
Vertical -= VerticalSpeed
end
end
Root2.AssemblyLinearVelocity = Vector3.new(Move.X, Vertical, Move.Z)
end
if IsOn("fullbright") then
if Memory.fullbright == nil then
Memory.fullbright = {
Ambient = Lighting.Ambient,
OutdoorAmbient = Lighting.OutdoorAmbient,
Brightness = Lighting.Brightness,
GlobalShadows = Lighting.GlobalShadows,
FogEnd = Lighting.FogEnd,
}
end
local Level = 1
if Value3("fullbright", "General", "Mode") == "Luminance" then
Level = math.clamp(Value3("fullbright", "General", "Minimum Light Level", 8) / 15, 0, 1)
end
Lighting.Ambient = Color3.new(Level, Level, Level)
Lighting.OutdoorAmbient = Color3.new(Level, Level, Level)
Lighting.Brightness = 1 + Level
Lighting.GlobalShadows = false
Lighting.FogEnd = 100000
elseif Memory.fullbright then
for Property, Saved in Memory.fullbright do
(Lighting :: any)[Property] = Saved
end
Memory.fullbright = nil
end
if IsOn("time-changer") then
if Memory.time == nil then
Memory.time = Lighting.ClockTime
end
Lighting.ClockTime = ((Value3("time-changer", "General", "Time", 0) / 1000) + 6) % 24
elseif Memory.time then
Lighting.ClockTime = Memory.time
Memory.time = nil
end
if Camera then
if IsOn("zoom") then
if Memory.zoom == nil then
Memory.zoom = Camera.FieldOfView
end
local Target = Memory.zoom / math.max(Value3("zoom", "General", "Zoom", 6), 1)
if Value3("zoom", "General", "Smooth", true) then
Camera.FieldOfView += (Target - Camera.FieldOfView) * math.min(1, DeltaTime * 10)
else
Camera.FieldOfView = Target
end
elseif Memory.zoom then
Camera.FieldOfView = Memory.zoom
Memory.zoom = nil
end
end
if IsOn("esp") then
Memory.esp = Memory.esp or {}
local Seen = {}
local FillOpacity = Value3("esp", "General", "Fill Opacity", 0.3)
local ShapeMode = Value3("esp", "General", "Shape Mode", "Both")
local IgnoreSelf = Value3("esp", "General", "Ignore Self", true)
local PlayersColor = Value3("esp", "Colors", "Players Color", Color3.new(1, 1, 1))
local FriendColors = Value3("esp", "Colors", "Show Friend Colors", true)
local FriendColor = Internal.RootConfig.FriendColor
local WhitelistMode = Value3("esp", "General", "Whitelist Mode", "Off")
local function WhitelistAllows(Player)
if WhitelistMode == "Off" then
return true
end
local Listed = Meteor.IsWhitelisted(Player)
if WhitelistMode == "Only" then
return Listed
end
return not Listed
end
for v, Player in Players:GetPlayers() do
local Char = Player.Character
if Char and (Player ~= Lp or not IgnoreSelf) and WhitelistAllows(Player) then
local Highlight = Memory.esp[Player]
if Highlight == nil or Highlight.Parent ~= Char then
if Highlight then
Highlight:Destroy()
end
Highlight = Instance.new("Highlight")
Highlight.Name = "MeteorESP"
Highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
Highlight.Adornee = Char
Highlight.Parent = Char
Memory.esp[Player] = Highlight
end
local Color = if FriendColors and Meteor.IsFriend(Player) then FriendColor else PlayersColor
Highlight.FillColor = Color
Highlight.OutlineColor = Color
Highlight.FillTransparency = if ShapeMode == "Lines" then 1 else 1 - FillOpacity
Highlight.OutlineTransparency = if ShapeMode == "Sides" then 1 else 0
Seen[Player] = true
end
end
for Player, Highlight in Memory.esp do
if not Seen[Player] then
Highlight:Destroy()
Memory.esp[Player] = nil
end
end
elseif Memory.esp then
ClearEsp()
end
if Demo.PendingScale and Internal.Drag == nil then
Meteor.UpdateGlobalConfig({ Scale = Demo.PendingScale })
Demo.PendingScale = nil
end
local Stats = Demo.stats
Stats.frames += 1
Stats.elapsed += DeltaTime
if Stats.elapsed >= 0.5 then
Stats.fps = math.round(Stats.frames / Stats.elapsed)
Stats.frames = 0
Stats.elapsed = 0
Stats.tps = math.round(workspace:GetRealPhysicsFPS() * 10) / 10
Stats.ping = math.round(Lp:GetNetworkPing() * 1000)
end
Stats.speed = if Root2 then Vector3.new(Root2.AssemblyLinearVelocity.X, 0, Root2.AssemblyLinearVelocity.Z).Magnitude else 0
if Camera then
local Position = Camera.CFrame.Position
local Look = Camera.CFrame.LookVector
Stats.position = Vector3.new(math.floor(Position.X), math.floor(Position.Y), math.floor(Position.Z))
Stats.yaw = math.deg(math.atan2(-Look.X, Look.Z))
Stats.pitch = -math.deg(math.asin(math.clamp(Look.Y, -1, 1)))
end
end
local function Notify(Message)
Meteor.ChatInfo(Message)
end
local function OnPlayerJoinLeave(Player, Joined)
if not IsOn("notifier") or Player == Lp then
return
end
local Mode = Value3("notifier", "Joins/Leaves", "Player Joins Leaves", "None")
if Mode == "Both" or (Joined and Mode == "Joins") or (not Joined and Mode == "Leaves") then
local Verb = if Joined then `<font color="#55FF55">joined</font>` else `<font color="#FF5555">left</font>`
Notify(`<font color="#FFFFFF">{Player.Name}</font> {Verb} the game.`)
end
end
local function OnVisualRange(Player, Spawned)
if not IsOn("notifier") or Player == Lp or not Value3("notifier", "Visual Range", "Visual Range", false) then
return
end
local Event = Value3("notifier", "Visual Range", "Event", "Both")
if Event ~= "Both" and (Event == "Spawn") ~= Spawned then
return
end
local WhitelistMode = Value3("notifier", "Visual Range", "Whitelist Mode", "Off")
if WhitelistMode == "Only" and not Meteor.IsWhitelisted(Player) then
return
elseif WhitelistMode == "Ignore" and Meteor.IsWhitelisted(Player) then
return
end
Notify(`<font color="#FFFFFF">{Player.Name}</font> has {if Spawned then "entered" else "left"} your visual range.`)
end
Internal.ProfilesDirty = true
local function RefreshProfiles(Force)
if Demo == nil then
return
end
if not Force and not Internal.ProfilesDirty then
return
end
Internal.ProfilesDirty = false
Demo.ProfilesLoading = false
Demo.profiles = Meteor.GetProfiles()
end
local function SetupDemo()
Demo = {
values = {},
modules = {},
profiles = {},
ProfilesLoading = false,
stats = { frames = 0, elapsed = 0, fps = 0, tps = 0, ping = 0, speed = 0, position = Vector3.zero, yaw = 0, pitch = 0 },
}
local ModuleTitles = {}
for v, Category in Categories do
for v, Entry in Category.Modules do
table.insert(ModuleTitles, Title2(Entry[1]))
end
end
table.sort(ModuleTitles)
Options.MODULES = ModuleTitles
local Config = {
CustomFont = Meteor.State(true),
font = Meteor.State("RobotoMono"),
RainbowSpeed = Meteor.State(0.5),
FriendColor = Meteor.State(Internal.RootConfig.FriendColor),
HiddenModules = Meteor.State({}),
ModuleSearchCount = Meteor.State(8),
ChatFeedback = Meteor.State(true),
ShowTooltips = Meteor.State(true),
OpenGui = Meteor.State(Enum.KeyCode.Semicolon),
MobileButton = Meteor.State("Auto"),
}
Demo.config = Config
local function ApplyFont()
local Font = Enum.Font.SourceSans
if Config.CustomFont.value then
local Ok, Custom = pcall(function()
return (Enum.Font :: any)[Config.font.value]
end)
Font = if Ok and Custom then Custom else Enum.Font.RobotoMono
end
Meteor.UpdateGlobalConfig({ TextFont = Font, TitleFont = Font })
end
Config.CustomFont:OnChange(ApplyFont)
Config.font:OnChange(ApplyFont)
Config.RainbowSpeed:OnChange(function(Speed)
Meteor.UpdateGlobalConfig({ RainbowSpeed = Speed })
end)
Config.FriendColor:OnChange(function(Color)
Meteor.UpdateGlobalConfig({ FriendColor = Color })
end)
Config.ModuleSearchCount:OnChange(function(Count)
Meteor.UpdateGlobalConfig({ ModuleSearchCount = Count })
end)
Config.ChatFeedback:OnChange(function(Enabled)
Meteor.UpdateGlobalConfig({ ChatFeedback = Enabled })
end)
Config.ShowTooltips:OnChange(function(Enabled)
Meteor.UpdateGlobalConfig({ ShowTooltips = Enabled })
end)
Config.OpenGui:OnChange(function(Key)
Meteor.UpdateGlobalConfig({ ToggleKey = Key })
end)
Config.MobileButton:OnChange(function(Mode)
Meteor.UpdateGlobalConfig({ ShowMobileButton = if Mode == "Always" then true elseif Mode == "Never" then false else "Auto" })
end)
local Gui2 = {
ThemeName = Meteor.State("Meteor"),
scale = Meteor.State(1),
ModuleAlignment = Meteor.State("Center"),
CategoryIcons = Meteor.State(false),
ModulesHelpText = Meteor.State(true),
HideHud = Meteor.State(false),
}
Demo.gui = Gui2
Gui2.ThemeName:OnChange(function(Name)
Meteor.SetTheme(Name)
end)
Gui2.scale:OnChange(function(Scale)
Demo.PendingScale = Scale
end)
Gui2.ModuleAlignment:OnChange(function(Alignment)
Meteor.UpdateGlobalConfig({ ModuleAlignment = Alignment })
end)
Gui2.CategoryIcons:OnChange(function(Enabled)
Meteor.UpdateGlobalConfig({ CategoryIcons = Enabled })
end)
Gui2.ModulesHelpText:OnChange(function(Enabled)
Meteor.UpdateGlobalConfig({ ModulesHelpText = Enabled })
end)
Gui2.HideHud:OnChange(function(Enabled)
Meteor.UpdateGlobalConfig({ HideHud = Enabled })
end)
Demo.theme = {}
for v, Group in Theme do
for v, Entry in Group[2] do
for Index = 2, 3 do
local Key = Entry[Index]
if Key and Demo.theme[Key] == nil then
local State = Internal.NewState(Meteor.TemplateConfig.ColorMeteor[Key])
State:OnChange(function(NewValue)
Meteor.UpdateGlobalConfig({ [Key] = NewValue })
end)
Demo.theme[Key] = State
end
end
end
end
Internal.SyncThemeStates = function()
for Key, State in Demo.theme do
local Current = Internal.RootConfig[Key]
if State.value ~= Current then
State:set(Current)
end
end
end
Internal.ThemeNameState = Gui2.ThemeName
local Hud2 = {
TextScale = Meteor.State(1),
watermark = Meteor.State(true),
fps = Meteor.State(true),
tps = Meteor.State(true),
ping = Meteor.State(true),
speed = Meteor.State(true),
ActiveModules = Meteor.State(true),
position = Meteor.State(true),
rotation = Meteor.State(true),
sort = Meteor.State("Biggest"),
ModuleInfo = Meteor.State(true),
ShowKeybind = Meteor.State(false),
ColorMode = Meteor.State("Rainbow"),
FlatColor = Meteor.State(Color3.fromRGB(225, 25, 25)),
RainbowSpeed = Meteor.State(0.05),
RainbowSpread = Meteor.State(0.01),
background = Meteor.State(false),
}
Demo.hud = Hud2
Hud2.TextScale:OnChange(function(Scale)
Meteor.UpdateGlobalConfig({ HudScale = Scale })
end)
Demo.whitelist = {}
for v, Feature in WhitelistFeatures do
local State = Meteor.State(Meteor.IsWhitelistEnabled(Feature.key))
Meteor.RegisterConfig("@Whitelist.Feature." .. Feature.key, State)
State:OnChange(function(Enabled)
Meteor.SetWhitelistEnabled(Feature.key, Enabled)
end)
Demo.whitelist[Feature.key] = State
end
Demo.forms = {
FriendName = Meteor.State(""),
ProfileName = Meteor.State(""),
}
table.insert(Internal.Connections, RunService.RenderStepped:Connect(function(DeltaTime)
local Ok, Result = pcall(Step, DeltaTime)
if not Ok and Result ~= Demo.LastError then
Demo.LastError = Result
warn("[Meteor demo] " .. tostring(Result))
end
end))
local function WatchCharacter(Player)
if Player == Lp then
return
end
table.insert(Internal.Connections, Player.CharacterAdded:Connect(function()
OnVisualRange(Player, true)
end))
table.insert(Internal.Connections, Player.CharacterRemoving:Connect(function()
OnVisualRange(Player, false)
end))
end
for v, Player in Players:GetPlayers() do
WatchCharacter(Player)
end
table.insert(Internal.Connections, Players.PlayerAdded:Connect(function(Player)
OnPlayerJoinLeave(Player, true)
WatchCharacter(Player)
end))
table.insert(Internal.Connections, Players.PlayerRemoving:Connect(function(Player)
OnPlayerJoinLeave(Player, false)
end))
RefreshProfiles()
Demo.profiles = Meteor.GetProfiles()
end
local function RenderSetting(Spec)
local Kind, Name, Description2 = Spec[1], Spec[2], Spec[3]
local SettingTitle = Title2(Name)
Meteor.PushId(Name)
local State
if Kind == "bool" then
State = Meteor.State(Spec[4])
Meteor.Checkbox({ SettingTitle, Description2 }, { IsChecked = State })
elseif Kind == "int" or Kind == "double" then
State = Meteor.State(Spec[4])
local Increment = if Kind == "int" then 1 else 0
Meteor.Slider({ SettingTitle, Increment, Spec[5], Spec[6], Spec[9], Description2, Spec[7], Spec[8] }, { number = State })
elseif Kind == "enum" then
State = Meteor.State(Spec[5])
Meteor.Dropdown({ SettingTitle, Spec[4], Description2 }, { value = State })
elseif Kind == "color" then
State = Meteor.State(Color3.fromRGB(Spec[4], Spec[5], Spec[6]))
local Transparency = Meteor.State(1 - Spec[7] / 255)
Meteor.ColorPicker({ SettingTitle, true, Description2 }, { color = State, transparency = Transparency })
elseif Kind == "text" then
State = Meteor.State(Spec[4])
Meteor.InputText({ SettingTitle, nil, Description2 }, { text = State })
elseif Kind == "key" then
State = Meteor.State(Enum.KeyCode.Unknown)
Meteor.Keybind({ SettingTitle, Description2 }, { key = State })
elseif Kind == "list" then
State = Meteor.State(table.clone(Spec[5]))
Meteor.List({ SettingTitle, Options[Spec[4]] or Spec[5], Description2 }, { selected = State })
end
Meteor.PopId()
return SettingTitle, State
end
local function RenderModule(Entry, Hidden)
local Name, Description2 = Entry[1], Entry[2]
local ModuleTitle = Title2(Name)
if Hidden[ModuleTitle] then
return
end
Meteor.PushId(Name)
local Info2 = Info[Name]
local ModuleWidget = Meteor.Module({ Name, Description2, if Info2 then Info2() else nil })
Demo.modules[ModuleTitle] = ModuleWidget
local Spec = Settings[Name]
if Spec then
if ModuleWidget._demoSearchTitles == nil then
ModuleWidget._demoSearchTitles = true
for v, Group in Spec do
for v, Setting in Group[2] do
ModuleWidget._settingTitles[Title2(Setting[2])] = true
end
end
end
if Functional[Name] or ModuleWidget.IsScreenOpen() or (Meteor.Options and Meteor.Options.InlineModuleSettings ~= false) then
local Values = Demo.values[ModuleTitle]
if Values == nil then
Values = {}
Demo.values[ModuleTitle] = Values
end
for v, Group in Spec do
Meteor.PushId(Group[1])
Meteor.Group({ Group[1] })
for v, Setting in Group[2] do
local SettingTitle, State = RenderSetting(Setting)
Values[Group[1] .. "/" .. SettingTitle] = State
end
Meteor.End()
Meteor.PopId()
end
end
end
Meteor.End()
Meteor.PopId()
end
local function ModulesTab()
local Hidden = {}
for v, ModuleTitle in Demo.config.HiddenModules.value do
Hidden[ModuleTitle] = true
end
for v, Category in Categories do
Meteor.PushId(Category.Name)
Meteor.Window({ Category.Name, if Meteor.Options and Meteor.Options.InlineModuleSettings ~= false then 300 else nil, nil, Icons[Category.Name] })
for v, Entry in Category.Modules do
RenderModule(Entry, Hidden)
end
Meteor.End()
Meteor.PopId()
end
Meteor.SearchWindow({ nil, "S" })
Meteor.FavoritesWindow({ nil, "F" })
if Internal.RootConfig.ModulesHelpText then
Meteor.Text({ "Left click - Toggle module" })
Meteor.Text({ "Right click - Open module settings" })
if UserInputService.TouchEnabled then
Meteor.Text({ "Hold - Open module settings" })
end
end
end
local function ConfigTab()
local Config = Demo.config
Meteor.Window({ "Config", 470, nil, nil, true })
Meteor.Group({ "Visual" })
Meteor.Checkbox({ "Custom Font", "Use a custom font." }, { IsChecked = Config.CustomFont })
if Config.CustomFont.value then
Meteor.Dropdown({ "Font", Fonts, "Custom font to use." }, { value = Config.font })
end
Meteor.Slider({ "Rainbow Speed", 0, 0, nil, 3, "The global rainbow speed.", 0, 5 }, { number = Config.RainbowSpeed })
Meteor.ColorPicker({ "Friend Color", false, "The color used to show friends." }, { color = Config.FriendColor })
Meteor.End()
Meteor.Group({ "Modules" })
Meteor.List({ "Hidden Modules", Options.MODULES, "Prevent these modules from being rendered as options in the clickgui." }, { selected = Config.HiddenModules })
Meteor.Slider({ "Module Search Count", 1, 1, 20, 0, "Amount of modules and settings to be shown in the module search bar.", 1, 12 }, { number = Config.ModuleSearchCount })
Meteor.End()
Meteor.Group({ "Chat" })
Meteor.Checkbox({ "Chat Feedback", "Sends chat feedback when meteor performs certain actions." }, { IsChecked = Config.ChatFeedback })
Meteor.End()
Meteor.Group({ "Misc" })
Meteor.Keybind({ "Open GUI", "The key that opens and closes the click GUI." }, { key = Config.OpenGui })
Meteor.Dropdown({ "Mobile Button", { "Auto", "Always", "Never" }, "Shows a button that opens the GUI, for touch screens." }, { value = Config.MobileButton })
Meteor.Checkbox({ "Tooltips", "Shows setting descriptions when hovering them." }, { IsChecked = Config.ShowTooltips })
Meteor.Checkbox({ "Autosave", "Saves your config automatically." }, { IsChecked = Internal.Autosave })
Meteor.Slider({ "Autosave Interval", 1, 5, 600, 0, "Seconds between autosaves.", 5, 120 }, { number = Internal.AutosaveInterval })
Meteor.End()
Meteor.End()
end
local function GuiTab()
local Gui2 = Demo.gui
Meteor.Window({ "GUI", 520, nil, nil, true })
Meteor.PushNoSave()
Meteor.SameLine({ 4 })
Meteor.Text({ "Theme:" })
Meteor.Dropdown({ nil, Meteor.ThemeOrder }, { value = Gui2.ThemeName })
Meteor.End()
Meteor.SameLine({ 4 })
if Meteor.Button({ "Reset Layout" }).clicked() then
Meteor.ResetLayout()
end
if Meteor.Button({ "Reset Colors" }).clicked() then
for v, State in Demo.theme do
State:reset()
end
Gui2.ThemeName:set("Meteor")
end
if Meteor.Button({ "Copy", nil, nil, "Copy config" }).clicked() then
Internal.OpenTextScreen("Copy GUI", Meteor.ExportConfig("GUI"), nil)
end
if Meteor.Button({ "Paste", nil, nil, "Paste config" }).clicked() then
Internal.OpenTextScreen("Paste GUI", "", function(Text2)
return Meteor.ImportConfig(Text2, "GUI")
end)
end
Meteor.End()
Meteor.PopNoSave()
Meteor.Group({ "General" })
Meteor.Slider({ "Scale", 0, 0.1, nil, 3, "Scale of the GUI.", 0.1, 4 }, { number = Gui2.scale })
Meteor.Dropdown({ "Module Alignment", { "Left", "Center", "Right" }, "How module titles are aligned." }, { value = Gui2.ModuleAlignment })
Meteor.Checkbox({ "Category Icons", "Adds item icons to module categories." }, { IsChecked = Gui2.CategoryIcons })
Meteor.Checkbox({ "Modules Help Text", "Toggle help text in the modules screen." }, { IsChecked = Gui2.ModulesHelpText })
Meteor.Checkbox({ "Hide HUD", "Hide HUD when in GUI." }, { IsChecked = Gui2.HideHud })
Meteor.End()
for v, Group in Theme do
Meteor.PushId(Group[1])
Meteor.Group({ Group[1] })
for v, Entry in Group[2] do
Meteor.PushId(Entry[2])
local Transparency = if Entry[3] then Demo.theme[Entry[3]] else nil
Meteor.ColorPicker({ Entry[1], Entry[3] ~= nil, Entry[4] }, { color = Demo.theme[Entry[2]], transparency = Transparency })
Meteor.PopId()
end
Meteor.End()
Meteor.PopId()
end
Meteor.End()
end
local function HudTab()
local Hud2 = Demo.hud
Meteor.Window({ "HUD", 470, nil, nil, true })
Meteor.Group({ "General" })
Meteor.Slider({ "Text Scale", 0, 0.5, 3, 2, "Scale of the HUD.", 0.5, 3 }, { number = Hud2.TextScale })
Meteor.End()
Meteor.Group({ "Elements" })
Meteor.Checkbox({ "Watermark", "Displays the Meteor watermark." }, { IsChecked = Hud2.watermark })
Meteor.Checkbox({ "FPS", "Displays your frames per second." }, { IsChecked = Hud2.fps })
Meteor.Checkbox({ "TPS", "Displays the physics ticks per second." }, { IsChecked = Hud2.tps })
Meteor.Checkbox({ "Ping", "Displays your ping." }, { IsChecked = Hud2.ping })
Meteor.Checkbox({ "Speed", "Displays your horizontal speed." }, { IsChecked = Hud2.speed })
Meteor.Checkbox({ "Position", "Displays your camera position." }, { IsChecked = Hud2.position })
Meteor.Checkbox({ "Rotation", "Displays your camera direction." }, { IsChecked = Hud2.rotation })
Meteor.Checkbox({ "Active Modules", "Displays your active modules." }, { IsChecked = Hud2.ActiveModules })
Meteor.End()
if Hud2.ActiveModules.value then
Meteor.Group({ "Active Modules" })
Meteor.Dropdown({ "Sort", { "Alphabetical", "Biggest", "Smallest" }, "How to sort active modules." }, { value = Hud2.sort })
Meteor.Checkbox({ "Module Info", "Shows info from the module next to the name in the active modules list." }, { IsChecked = Hud2.ModuleInfo })
Meteor.Checkbox({ "Show Keybind", "Shows the module's keybind next to its name." }, { IsChecked = Hud2.ShowKeybind })
Meteor.Checkbox({ "Background", "Displays background." }, { IsChecked = Hud2.background })
Meteor.Dropdown({ "Color Mode", { "Flat", "Random", "Rainbow" }, "What color to use for active modules." }, { value = Hud2.ColorMode })
if Hud2.ColorMode.value == "Flat" then
Meteor.ColorPicker({ "Flat Color", false, "Color for flat color mode." }, { color = Hud2.FlatColor })
elseif Hud2.ColorMode.value == "Rainbow" then
Meteor.Slider({ "Rainbow Speed", 0, 0, nil, 3, "Rainbow speed of rainbow color mode.", 0, 0.1 }, { number = Hud2.RainbowSpeed })
Meteor.Slider({ "Rainbow Spread", 0, 0.001, 0.05, 3, "Rainbow spread of rainbow color mode.", 0.001, 0.05 }, { number = Hud2.RainbowSpread })
end
Meteor.End()
end
Meteor.Separator()
if Meteor.Button({ "Edit" }).clicked() then
Meteor.SetHudEditing(true)
end
Meteor.SameLine({ 4 })
if Meteor.Button({ "Clear", "Confirm" }).clicked() then
for Key, State in Hud2 do
if typeof(State.value) == "boolean" and Key ~= "ModuleInfo" and Key ~= "ShowKeybind" and Key ~= "background" then
State:set(false)
end
end
end
if Meteor.Button({ "Reset to default elements", "Confirm" }).clicked() then
for v, State in Hud2 do
State:reset()
end
Meteor.ResetConfig("@Hud")
end
Meteor.End()
Meteor.Separator()
Meteor.Checkbox({ "Active" }, { IsChecked = Internal.HudActiveState })
Meteor.End()
end
local function FriendsTab()
local Forms = Demo.forms
Meteor.Window({ "Friends", 420, nil, nil, true })
Meteor.Group({ "Whitelist" })
for v, Friend in Meteor.GetWhitelist() do
Meteor.PushId(Friend.name)
Meteor.SameLine({ 6, "SpaceBetween" })
Meteor.SameLine({ 6 })
Meteor.Image({ if Friend.id then `rbxthumb://type=AvatarHeadShot&id={Friend.id}&w=48&h=48` else "", 32 })
Meteor.Text({ Friend.name })
Meteor.End()
if Meteor.Minus({ "Remove" }).clicked() then
Meteor.RemoveWhitelist(Friend.name)
end
Meteor.End()
Meteor.PopId()
end
if #Meteor.GetWhitelist() == 0 then
Meteor.Text({ "No entries yet.", "Secondary" })
end
Meteor.End()
Meteor.PushNoSave()
Meteor.SameLine({ 4 })
Meteor.InputText({ nil, "Username or user id" }, { text = Forms.FriendName })
if Meteor.Plus({ "Add" }).clicked() then
if Meteor.AddWhitelist(Forms.FriendName.value) then
Forms.FriendName:set("")
end
end
Meteor.End()
Meteor.PopNoSave()
Meteor.Group({ "Features" })
for v, Feature in WhitelistFeatures do
Meteor.Checkbox({ Feature.title, Feature.description }, { IsChecked = Demo.whitelist[Feature.key] })
end
Meteor.End()
Meteor.End()
end
local function ProfilesTab()
local Forms = Demo.forms
RefreshProfiles()
Meteor.Window({ "Profiles", 470, nil, nil, true })
for v, Name in Demo.profiles do
Meteor.PushId(Name)
Meteor.SameLine({ 4, "SpaceBetween" })
Meteor.Text({ Name })
Meteor.SameLine({ 4 })
if Meteor.Button({ "Save", "Confirm" }).clicked() then
task.spawn(function()
local Ok, Message = Meteor.SaveProfile(Name)
RefreshProfiles(true)
Meteor.Notify("Profiles", if Ok then `Saved "{Name}".` else Message, 3)
end)
end
if Meteor.Button({ "Load" }).clicked() then
task.spawn(function()
local Ok, Message = Meteor.LoadProfile(Name)
RefreshProfiles(true)
Meteor.Notify("Profiles", if Ok then `Loaded "{Name}". {Message or ""}` else Message, 3)
end)
end
if Meteor.Button({ "Export" }).clicked() then
task.spawn(function()
local Storage = Internal.GetStorage()
local Ok, Data = pcall(Storage.Load, Storage, Name)
if Ok and type(Data) == "string" then
Internal.OpenTextScreen(`Export {Name}`, Data, nil)
end
end)
end
if Meteor.Minus({ "Delete", true }).clicked() then
task.spawn(function()
Meteor.DeleteProfile(Name)
RefreshProfiles(true)
end)
end
Meteor.End()
Meteor.End()
Meteor.PopId()
end
if #Demo.profiles == 0 then
Meteor.Text({ if Demo.ProfilesLoading then "Loading..." else "No profiles yet.", "Secondary" })
end
Meteor.Separator()
Meteor.PushNoSave()
Meteor.SameLine({ 4 })
Meteor.InputText({ nil, "Profile name" }, { text = Forms.ProfileName })
if Meteor.Button({ "Create", nil, nil, "Create new profile" }).clicked() then
local Name = Forms.ProfileName.value
task.spawn(function()
local Ok, Message = Meteor.SaveProfile(Name)
if Ok then
Forms.ProfileName:set("")
end
RefreshProfiles(true)
Meteor.Notify("Profiles", if Ok then `Created "{Name}".` else Message, 3)
end)
end
if Meteor.Button({ "Import", nil, nil, "Import profile" }).clicked() then
Internal.OpenTextScreen("Import Profile", "", function(Text2)
return Meteor.ImportConfig(Text2)
end)
end
Meteor.End()
Meteor.PopNoSave()
Meteor.End()
end
local function HudElements()
local Hud2 = Demo.hud
local Stats = Demo.stats
local Grey = Meteor.HudColor(1)
local LineHeight = Internal.RootConfig.TextSize + 2
local Y = 4
if Hud2.watermark.value then
Meteor.HudText({ "Watermark", `Meteor Client {Grey}{Meteor.Version}</font>`, Vector2.new(0, 0), Vector2.new(4, Y) })
end
Y += LineHeight
if Hud2.fps.value then
Meteor.HudText({ "FPS", `FPS: {Grey}{Stats.fps}</font>`, Vector2.new(0, 0), Vector2.new(4, Y) })
end
Y += LineHeight
if Hud2.tps.value then
Meteor.HudText({ "TPS", `TPS: {Grey}{Stats.tps}</font>`, Vector2.new(0, 0), Vector2.new(4, Y) })
end
Y += LineHeight
if Hud2.ping.value then
Meteor.HudText({ "Ping", `Ping: {Grey}{Stats.ping}</font>`, Vector2.new(0, 0), Vector2.new(4, Y) })
end
Y += LineHeight
if Hud2.speed.value then
Meteor.HudText({ "Speed", `Speed: {Grey}{string.format("%.1f", Stats.speed)}</font>`, Vector2.new(0, 0), Vector2.new(4, Y) })
end
if Hud2.ActiveModules.value then
Meteor.ActiveModules({
"Active Modules",
Hud2.sort.value,
Hud2.ColorMode.value,
Hud2.ModuleInfo.value,
Hud2.ShowKeybind.value,
Hud2.FlatColor.value,
Vector2.new(1, 0),
Vector2.new(-4, 4),
Hud2.RainbowSpeed.value,
Hud2.RainbowSpread.value,
Hud2.background.value,
})
end
if Hud2.position.value then
local Position = Stats.position
Meteor.HudText({ "Position", `Pos: {Grey}{Position.X}, {Position.Y}, {Position.Z}</font>`, Vector2.new(1, 1), Vector2.new(-4, -4) })
end
if Hud2.rotation.value then
local Yaw = Stats.yaw
local Direction = if Yaw >= -45 and Yaw < 45 then "South +Z" elseif Yaw >= 45 and Yaw < 135 then "West -X" elseif Yaw >= -135 and Yaw < -45 then "East +X" else "North -Z"
Meteor.HudText({ "Rotation", `{Direction} {Grey}({string.format("%.1f", Yaw)}, {string.format("%.1f", Stats.pitch)})</font>`, Vector2.new(1, 1), Vector2.new(-4, -4 - LineHeight) })
end
end
return function()
if Demo == nil then
SetupDemo()
end
if not Meteor.Options or not Meteor.Options.Tabs or Meteor.Options.Tabs.Modules ~= false then
Meteor.Tab({ if Meteor.Options and Meteor.Options.Tabs and type(Meteor.Options.Tabs.Modules) == "string" then Meteor.Options.Tabs.Modules else "Modules" })
ModulesTab()
Meteor.End()
end
if not Meteor.Options or not Meteor.Options.Tabs or Meteor.Options.Tabs.Config ~= false then
Meteor.Tab({ if Meteor.Options and Meteor.Options.Tabs and type(Meteor.Options.Tabs.Config) == "string" then Meteor.Options.Tabs.Config else "Config" })
ConfigTab()
Meteor.End()
end
if not Meteor.Options or not Meteor.Options.Tabs or Meteor.Options.Tabs.GUI ~= false then
Meteor.Tab({ if Meteor.Options and Meteor.Options.Tabs and type(Meteor.Options.Tabs.GUI) == "string" then Meteor.Options.Tabs.GUI else "GUI" })
GuiTab()
Meteor.End()
end
if not Meteor.Options or not Meteor.Options.Tabs or Meteor.Options.Tabs.HUD ~= false then
Meteor.Tab({ if Meteor.Options and Meteor.Options.Tabs and type(Meteor.Options.Tabs.HUD) == "string" then Meteor.Options.Tabs.HUD else "HUD" })
HudTab()
Meteor.End()
end
if not Meteor.Options or not Meteor.Options.Tabs or Meteor.Options.Tabs.Friends ~= false then
Meteor.Tab({ if Meteor.Options and Meteor.Options.Tabs and type(Meteor.Options.Tabs.Friends) == "string" then Meteor.Options.Tabs.Friends else "Friends" })
FriendsTab()
Meteor.End()
end
if not Meteor.Options or not Meteor.Options.Tabs or Meteor.Options.Tabs.Profiles ~= false then
Meteor.Tab({ if Meteor.Options and Meteor.Options.Tabs and type(Meteor.Options.Tabs.Profiles) == "string" then Meteor.Options.Tabs.Profiles else "Profiles" })
ProfilesTab()
Meteor.End()
end
HudElements()
end
end)(Meteor)

local Oldconnect = Meteor.Connect
local Demodisconnect
function Meteor:Connect(Callback)
if Callback == Meteor.ShowDemoWindow then
if Demodisconnect then return function() end end
Demodisconnect = Oldconnect(self, Callback)
return function()
if Demodisconnect then
local Disconnect = Demodisconnect
Demodisconnect = nil
Disconnect()
end
end
end
return Oldconnect(self, Callback)
end

local Oldinit = Meteor.Init
function Meteor.Init(Parent, Event, Options2)
Meteor.Options = Options2 or {}
local Env = _G
if type(getgenv) == "function" then
local Ok, Result = pcall(getgenv)
if Ok and type(Result) == "table" then Env = Result end
end
local Old = Env.__meteor_demo_instance
if Old and Old ~= Meteor and Old.Internal and (Old.Internal["_started"] or Old.Internal.Started) then
pcall(Old.Shutdown)
end
local Result = Oldinit(Parent, Event)
if Meteor.Options.DefaultTabs ~= false then
Meteor:Connect(Meteor.ShowDemoWindow)
end
pcall(function() Env.__meteor_demo_instance = Meteor end)
return Result
end

return Meteor
