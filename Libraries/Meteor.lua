--[[
    Copyright (c) 2026 IdkRandomUsernameok
    Licensed under the PolyForm Strict License 1.0.0.
    https://raw.githubusercontent.com/IdkRandomUsernameok/PublicLibraries/refs/heads/main/LICENSE.md
]]

--[=[
@class Meteor
Meteor UI library and demo window.
]=]

local players = game:GetService("Players")
local runservice = game:GetService("RunService")
local userinputservice = game:GetService("UserInputService")
local tweenservice = game:GetService("TweenService")
local httpservice = game:GetService("HttpService")
local textservice = game:GetService("TextService")
local guiservice = game:GetService("GuiService")
local textchatservice = game:GetService("TextChatService")

local lp = players.LocalPlayer

local meteor = {}

local internal = (function(meteor)
--[=[
@class Internal
An internal class within Meteor containing all the backend data and functions for Meteor to operate.
It is recommended that you don't generally interact with Internal unless you understand what you are doing.
]=]
local internal = {}







internal._version = "26.2-35"

internal._started = false
internal._shutdown = false
internal._cycleTick = 0
internal._deltaTime = 0


internal._globalRefreshRequested = false


internal._widgetClasses = {}
internal._VDOM = {}
internal._lastVDOM = {}
internal._stack = {}
internal._rootInstance = nil
internal._layers = {}
internal._rootWidget = {
ID = "R",
type = "Root",
Instance = nil,
lastCycleTick = 0,
_order = 0,
}


internal._rootConfig = {}
internal._config = internal._rootConfig
internal._configStack = {}


internal._usedIDs = {}
internal._pushedIds = {}
internal._nextWidgetId = nil


internal._states = {}


internal._connectedFunctions = {}
internal._postCycleCallbacks = {}
internal._connections = {}
internal._lastError = nil


internal._open = false
internal._modules = {}
internal._tabs = {}
internal._selectedTab = nil
internal._screenStack = {}
internal._popup = nil
internal._drag = nil
internal._captureKey = nil
internal._tooltipTarget = nil
internal._dirtyTables = {}
internal._dirtyWindows = {}
internal._noConfigDepth = 0
internal._hudEditing = false







--[=[
@class State
This class wraps a value in getters and setters, its main purpose is to allow primatives to be passed as objects.
Constructors for this class are available in Meteor.

```lua
local state = Meteor.State(0) -- we initialise the state with a value of 0

-- these are equivalent. Ideally you should use `:get()` and ignore `.value`.
print(state:get())
print(state.value)

state:set(state:get() + 1) -- increments the state by getting the current value and adding 1.

state:onChange(function(newValue)
print(`The value of the state is now: {newValue}`)
end)
```

A state given a config path (`Meteor.State(0, "My Module.Value")`) is saved in profiles.
]=]
local stateclass = {}
stateclass.__index = stateclass

--[=[
@within State
@method get<T>
@return T

Returns the states current value.
]=]
function stateclass:get()
return self.value
end

--[=[
@within State
@method set<T>
@param newValue T
@param force boolean? -- force an update to all connections
@return T

Allows the caller to assign the state object a new value, and returns the new value.
]=]
function stateclass:set(newvalue2, force)

local same = newvalue2 == self.value
if same and force ~= true then

return self.value
end
self.value = newvalue2
self.lastChangeTick = internal._cycleTick
for _, widget in self.ConnectedWidgets do
if widget.lastCycleTick ~= -1 then
internal._widgetClasses[widget.type].UpdateState(widget)
end
end
for _, callback in self.ConnectedFunctions do
callback(newvalue2)
end
if self.ConfigPath ~= nil then
internal._configDirty = true
end
return self.value
end

--[=[
@within State
@method onChange<T>
@param callback (newValue: T) -> ()
@return () -> ()

Allows the caller to connect a callback which is called when the states value is changed.
Returns a function which disconnects the callback.
]=]
function stateclass:onChange(callback)
local connectionindex = #self.ConnectedFunctions + 1
self.ConnectedFunctions[connectionindex] = callback
return function()
self.ConnectedFunctions[connectionindex] = nil
end
end

--[=[
@within State
@method changed<T>
@return boolean

Returns true if the state was changed on this frame.
]=]
function stateclass:changed()
return self.lastChangeTick + 1 == internal._cycleTick
end

--[=[
@within State
@method reset<T>
@return T

Sets the state back to the value it was created with.
]=]
function stateclass:reset()
local default = self.default
if type(default) == "table" then
default = internal._deepCopy(default)
end
return self:set(default, true)
end

internal.StateClass = stateclass

function internal._newState(initialvalue)
local default = initialvalue
if type(default) == "table" then
default = internal._deepCopy(default)
end
return setmetatable({
value = initialvalue,
default = default,
ConnectedWidgets = {},
ConnectedFunctions = {},
lastChangeTick = 0,
}, stateclass)
end







--[=[
@within Internal
@function _cycle

Called every frame to handle all of the widget management. Any previous frame data is ammended and everything updates.
]=]
function internal._cycle(dt)
if meteor.Disabled or internal._shutdown then
return
end
internal._deltaTime = dt

if internal._globalRefreshRequested then

internal._globalRefreshRequested = false
for _, widget in internal._VDOM do
if widget ~= internal._rootWidget then
internal._DiscardWidget(widget)
end
end
internal._VDOM = { R = internal._rootWidget }
end

if internal._tickAutosave then
internal._tickAutosave(dt or 0)
end

internal._cycleTick += 1
internal._rootWidget.lastCycleTick = internal._cycleTick
internal._rootWidget._order = 0
internal._lastVDOM = internal._VDOM
internal._VDOM = { R = internal._rootWidget }
table.clear(internal._usedIDs)
internal._stack = { internal._rootWidget }
internal._noConfigDepth = 0
internal._config = internal._rootConfig
table.clear(internal._configStack)

local errored = false
for _, callback in internal._connectedFunctions do
local success, result = xpcall(callback, debug.traceback)
if not success then
errored = true
if result ~= internal._lastError then
internal._lastError = result
warn("[Meteor] error in connected function:\n" .. tostring(result))
end
end
if #internal._stack ~= 1 then
if not success then

elseif #internal._stack > 1 then
warn(`[Meteor] Too few Meteor.End() calls: {#internal._stack - 1} container(s) left open.`)
end
internal._stack = { internal._rootWidget }
end
if #internal._pushedIds ~= 0 then
if success then
warn("[Meteor] Meteor.PushId() was called without a matching Meteor.PopId().")
end
table.clear(internal._pushedIds)
end
internal._noConfigDepth = 0
end
if not errored then
internal._lastError = nil
end


for id2, widget in internal._lastVDOM do
if widget.lastCycleTick ~= internal._cycleTick and widget.lastCycleTick ~= -1 then
if errored then

internal._VDOM[id2] = widget
else
internal._DiscardWidget(widget)
end
end
end

for _, callback in internal._postCycleCallbacks do
local success, result = pcall(callback)
if not success then
warn("[Meteor] post cycle error: " .. tostring(result))
end
end
end

--[=[
@within Internal
@function WidgetConstructor
@param type string -- name used to denote the widget class.
@param widgetClass table -- table of methods for the new widget.

For each widget, a widget class is created which handles all the operations of a widget. This removes the class nature
of widgets, and simplifies the available functions which can be applied to any widget. The widgets themselves are
dumb tables containing all the data but no methods to handle any of the data apart from events.

Required keys: `Generate`, `Update`, `Discard`.
Required for widgets with children: `ChildAdded`.
Required for widgets with state: `GenerateState`, `UpdateState`.
]=]
function internal.WidgetConstructor(type2, widgetclass)
widgetclass.hasState = widgetclass.hasState == true
widgetclass.hasChildren = widgetclass.hasChildren == true
widgetclass.Args = widgetclass.Args or {}
widgetclass.Events = widgetclass.Events or {}
widgetclass.Update = widgetclass.Update or internal._NoOp
widgetclass.Discard = widgetclass.Discard or function(widget)
widget.Instance:Destroy()
end
if widgetclass.hasState then
assert(widgetclass.GenerateState, `widget {type2} has state but no GenerateState`)
assert(widgetclass.UpdateState, `widget {type2} has state but no UpdateState`)
else
widgetclass.UpdateState = widgetclass.UpdateState or internal._NoOp
end
if widgetclass.hasChildren then
assert(widgetclass.ChildAdded, `widget {type2} has children but no ChildAdded`)
end
internal._widgetClasses[type2] = widgetclass
meteor.Args[type2] = widgetclass.Args


if type2 ~= "Root" then
meteor[type2] = function(arguments, states)
return internal._Insert(type2, arguments, states)
end
end

local argnames = {}
for name in widgetclass.Args do
table.insert(argnames, name)
end
widgetclass._argNames = argnames

local eventnames = {}
for name in widgetclass.Events do
table.insert(eventnames, name)
end
meteor.Events[type2] = eventnames
end

function internal._NoOp() end

--[=[
@within Internal
@function _Insert
@param widgetType string -- name of widget class.
@param arguments { [string]: number } -- arguments of the widget.
@param states { [string]: States }? -- states of the widget.
@return Widget -- the widget.

Every widget is created through _Insert. An ID is generated based on the line of the calling code and is used to
find the previous frame widget if it exists. If no widget exists, a new one is created.
]=]
function internal._Insert(widgettype, args, states)
local id2 = internal._getID(3)
local widgetclass = internal._widgetClasses[widgettype]
local parentwidget = internal._stack[#internal._stack]

if args ~= nil and type(args) ~= "table" then
error(`[Meteor] arguments to Meteor.{widgettype} must be a table, got {typeof(args)}.`, 3)
end
args = args or {}
local arguments = {}
for name, index in widgetclass.Args do
local value = args[index]
if value == nil then
value = args[name]
end
arguments[name] = value
end

local widget = internal._lastVDOM[id2]
if widget == internal._rootWidget then
widget = nil
end
if widget ~= nil and (widget.type ~= widgettype or widget.parentWidget ~= parentwidget or widget.lastCycleTick == -1) then
if widget.lastCycleTick ~= -1 then
internal._DiscardWidget(widget)
end
widget = nil
end

if widget == nil then
widget = internal._GenNewWidget(widgettype, arguments, states, id2, parentwidget)
else
if widgetclass.hasState and states then
local statechanged = false
for statename, state in states do
if widget.state[statename] ~= state then
if widget.state[statename] then
widget.state[statename].ConnectedWidgets[id2] = nil
end
widget.state[statename] = state
state.ConnectedWidgets[id2] = widget
statechanged = true
end
end
if statechanged then
widgetclass.UpdateState(widget)
end
end
if not internal._deepCompare(widget.arguments, arguments) then
widget.arguments = arguments
widgetclass.Update(widget)
end
end

widget.lastCycleTick = internal._cycleTick
internal._VDOM[id2] = widget

parentwidget._order = (parentwidget._order or 0) + 1
local instance = widget.Instance
if instance and instance.LayoutOrder ~= parentwidget._order then
instance.LayoutOrder = parentwidget._order
end

if widgetclass.hasState and internal._noConfigDepth == 0 then
internal._registerWidgetConfig(widget)
end
if widgetclass.OnInsert then
widgetclass.OnInsert(widget)
end
if widgetclass.hasChildren then
widget._order = 0
table.insert(internal._stack, widget)
end

return widget
end

--[=[
@within Internal
@function _GenNewWidget
@param widgetType string
@param arguments { [string]: any } -- arguments of the widget.
@param states { [string]: State<any> }? -- states of the widget.
@param ID ID -- id of the new widget. Determined in `Internal._Insert`
@return Widget -- the newly created widget.

All widgets are created as tables with properties. The widget class contains the functions to create the UI instances and
update the widget or change state.
]=]
function internal._GenNewWidget(widgettype, arguments, states, id2, parentwidget)
local widgetclass = internal._widgetClasses[widgettype]

local widget = {}
widget.ID = id2
widget.type = widgettype
widget.parentWidget = parentwidget
widget.arguments = arguments
widget.lastCycleTick = internal._cycleTick
widget.Config = internal._config
widget._connections = {}

for eventname, event in widgetclass.Events do
event.Init(widget)
widget[eventname] = function()
return event.Get(widget)
end
end

if widgetclass.hasState then
widget.state = {}
if states then
for statename, state in states do
widget.state[statename] = state
state.ConnectedWidgets[id2] = widget
end
end
end

widget.Instance = widgetclass.Generate(widget)
local parentinstance
if widgetclass.Layer then

parentinstance = internal._layers[widgetclass.Layer]
else
local parentclass = internal._widgetClasses[parentwidget.type]
parentinstance = parentclass.ChildAdded(parentwidget, widget)
end
if widget.Instance.Parent == nil then
widget.Instance.Parent = parentinstance
end

if widgetclass.hasState then
widgetclass.GenerateState(widget)
widgetclass.Update(widget)
widgetclass.UpdateState(widget)
else
widgetclass.Update(widget)
end

return widget
end

--[=[
@within Internal
@function _DiscardWidget
@param widgetToDiscard Widget

Destroys the widget instance and updates any parent. This happens if the widget was not called in the
previous frame. There is no code which needs to update any widget tables since they are already reset
at the start before discarding happens.
]=]
function internal._DiscardWidget(widgettodiscard)
if widgettodiscard.lastCycleTick == -1 then
return
end
widgettodiscard.lastCycleTick = -1
local widgetclass = internal._widgetClasses[widgettodiscard.type]
widgetclass.Discard(widgettodiscard)
if widgettodiscard.state then
for _, state in widgettodiscard.state do
state.ConnectedWidgets[widgettodiscard.ID] = nil
end
end
for _, connection in widgettodiscard._connections do
connection:Disconnect()
end
table.clear(widgettodiscard._connections)
end

--[=[
@within Internal
@function _widgetState
@param thisWidget Widget -- widget the state belongs to.
@param stateName string
@param initialValue any
@return State<any> -- the state for the widget.

Connects the state to the widget. If no state exists then a new one is created. Called for every state in every
widget if the user does not provide a state.
]=]
function internal._widgetState(widget, statename, initialvalue)
local id2 = widget.ID .. statename
local state = internal._states[id2]
if state == nil then
state = internal._newState(initialvalue)
internal._states[id2] = state
end
state.ConnectedWidgets[widget.ID] = widget
return state
end

--[=[
@within Internal
@function _defaultStates

Helper used in GenerateState; fills in every state the user did not provide.
]=]
function internal._defaultStates(widget, defaults)
for statename, initialvalue in defaults do
if widget.state[statename] == nil then
widget.state[statename] = internal._widgetState(widget, statename, initialvalue)
end
end
end

--[=[
@within Internal
@function _getID
@param levelsToIgnore number -- used to skip over internal calls to `_getID`.
@return ID

Generates a unique ID for each widget which is based on the line that the widget is
created from. This ensures that the function is heuristic and always returns the same
id for the same widget.
]=]
function internal._getID(levelstoignore)
if internal._nextWidgetId then
local id2 = internal._nextWidgetId
internal._nextWidgetId = nil
return id2
end

local i = 1 + (levelstoignore or 1)
local id2 = ""
local levelinfo = debug.info(i, "l")
while levelinfo ~= -1 and levelinfo ~= nil do
id2 ..= "+" .. levelinfo
i += 1
levelinfo = debug.info(i, "l")
end



local pushed = if #internal._pushedIds == 0 then "" else ":" .. table.concat(internal._pushedIds, "\\")
local key = id2 .. pushed
local discriminator = (internal._usedIDs[key] or 0) + 1
internal._usedIDs[key] = discriminator
return id2 .. ":" .. discriminator .. pushed
end

function internal._deepCompare(t1, t2)
if t1 == t2 then
return true
end
if type(t1) ~= "table" or type(t2) ~= "table" then
return false
end
for key, value1 in t1 do
local value2 = t2[key]
if type(value1) == "table" then
if not internal._deepCompare(value1, value2) then
return false
end
elseif value1 ~= value2 then
return false
end
end
for key in t2 do
if t1[key] == nil then
return false
end
end
return true
end



function internal._deepCopy(t)
local ttype = typeof(t)
if ttype ~= "table" then
return t
end
local copy = {}
for key, value in t do
if typeof(value) == "table" then
copy[key] = internal._deepCopy(value)
else
copy[key] = value
end
end
return copy
end











internal._themed = {}

function internal._sweepThemed()
for instance in internal._themed do
if instance.Parent == nil then
internal._themed[instance] = nil
end
end
end

function internal._theme(instance, properties)
local entry = internal._themed[instance]
if entry == nil then
entry = {}
internal._themed[instance] = entry
end
for property, key in properties do
entry[property] = key
local value = internal._config[key]
if value ~= nil then
instance[property] = value
end
end
return instance
end

function internal._applyTheme()
internal._sweepThemed()
for instance, entry in internal._themed do
for property, key in entry do
local value = internal._rootConfig[key]
if value ~= nil then
instance[property] = value
end
end
end
internal._applyScale()
end

function internal._applyScale()
local layers = internal._layers
if layers.Gui == nil then
return
end
local scale = math.max(internal._rootConfig.Scale or 1, 0.1)
layers.GuiScale.Scale = scale
layers.Gui.Size = UDim2.fromScale(1 / scale, 1 / scale)
local hudscale = math.max(internal._rootConfig.HudScale or 1, 0.1)
layers.HudScale.Scale = hudscale
layers.Hud.Size = UDim2.fromScale(1 / hudscale, 1 / hudscale)
end


function internal._isLiveConfigKey(key)
return string.find(key, "Color$") ~= nil
or string.find(key, "Transparency$") ~= nil
or key == "Scale"
or key == "HudScale"
or key == "TextFont"
or key == "TitleFont"
or key == "ToggleKey"
or key == "ShowTooltips"
or key == "ModulesHelpText"
or key == "HideHud"
or key == "ShowMobileButton"
end







local widgets = {}
internal._widgetUtility = widgets

function widgets.new(classname, properties, children)
local instance = Instance.new(classname)
local parent = nil
if properties then
for property, value in properties do
if property == "Parent" then
parent = value
else
instance[property] = value
end
end
end
if children then
for _, child in children do
child.Parent = instance
end
end
if parent then
instance.Parent = parent
end
return instance
end

function widgets.frame(properties)
local frame = widgets.new("Frame", properties)
if properties == nil or properties.BorderSizePixel == nil then
frame.BorderSizePixel = 0
end
if properties == nil or properties.BackgroundTransparency == nil then
frame.BackgroundTransparency = 1
end
return frame
end

function widgets.button(properties)
local button = widgets.new("TextButton", properties)
button.AutoButtonColor = false
button.BorderSizePixel = 0
if properties == nil or properties.Text == nil then
button.Text = ""
end
if properties == nil or properties.BackgroundTransparency == nil then
button.BackgroundTransparency = 1
end
return button
end

function widgets.label(properties, title)
local label = widgets.new("TextLabel", properties)
label.BackgroundTransparency = 1
label.BorderSizePixel = 0
label.RichText = properties and properties.RichText or false
internal._theme(label, {
Font = if title then "TitleFont" else "TextFont",
TextSize = if title then "TitleTextSize" else "TextSize",
})
if properties == nil or properties.TextColor3 == nil then
internal._theme(label, { TextColor3 = if title then "TitleTextColor" else "TextColor" })
end
return label
end

function widgets.UIListLayout(parent, filldirection, padding)
return widgets.new("UIListLayout", {
FillDirection = filldirection or Enum.FillDirection.Vertical,
SortOrder = Enum.SortOrder.LayoutOrder,
Padding = UDim.new(0, padding or 0),
Parent = parent,
})
end

function widgets.UIPadding(parent, left, right, top, bottom)
return widgets.new("UIPadding", {
PaddingLeft = UDim.new(0, left or 0),
PaddingRight = UDim.new(0, right or left or 0),
PaddingTop = UDim.new(0, top or left or 0),
PaddingBottom = UDim.new(0, bottom or top or left or 0),
Parent = parent,
})
end

function widgets.textWidth(text, title)
local config = internal._config
local size = if title then config.TitleTextSize else config.TextSize
local font = if title then config.TitleFont else config.TextFont
local ok, bounds = pcall(textservice.GetTextSize, textservice, text, size, font, Vector2.new(10000, 10000))
if ok then
return bounds.X
end
return #text * size * 0.6
end

function widgets.tween(instance, time, properties, style)
local tween = tweenservice:Create(instance, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties)
tween:Play()
return tween
end

function widgets.connect(widget, signal, callback)
local connection = signal:Connect(callback)
table.insert(widget._connections, connection)
return connection
end

function widgets.isClick(input)
return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end


function widgets.pointer(input)
if input == nil or input.UserInputType ~= Enum.UserInputType.Touch then
return userinputservice:GetMouseLocation()
end
local inset = guiservice:GetGuiInset()
return Vector2.new(input.Position.X, input.Position.Y) + inset
end

function widgets.scale()
return math.max(internal._rootConfig.Scale or 1, 0.1)
end

function widgets.toLocal(absolute)
local gui = internal._layers.Gui
return (absolute - gui.AbsolutePosition) / widgets.scale()
end



function widgets.box(parent, transparent)
local background = widgets.frame({
Name = "Background",
Position = UDim2.fromOffset(2, 2),
Size = UDim2.new(1, -4, 1, -4),
BackgroundTransparency = 0,
ZIndex = 0,
Parent = parent,
})
internal._theme(background, { BackgroundColor3 = "BackgroundColor", BackgroundTransparency = "BackgroundTransparency" })
local stroke = widgets.new("UIStroke", {
Name = "Outline",
Thickness = 2,
ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
LineJoinMode = Enum.LineJoinMode.Miter,
Parent = background,
})
internal._theme(stroke, { Color = "OutlineColor" })
if transparent then
background.BackgroundTransparency = 1
end
return background, stroke
end

function widgets.setBoxState(background, stroke, pressed, hovered)
local config = internal._rootConfig
if pressed then
background.BackgroundColor3 = config.BackgroundPressedColor
stroke.Color = config.OutlinePressedColor
elseif hovered then
background.BackgroundColor3 = config.BackgroundHoveredColor
stroke.Color = config.OutlineHoveredColor
else
background.BackgroundColor3 = config.BackgroundColor
stroke.Color = config.OutlineColor
end
end


function widgets.pressable(widget, guiobject, onchanged)
local hovered, pressed = false, false
local function changed()
onchanged(pressed, hovered)
end
local connect = if widget then function(signal, fn)
return widgets.connect(widget, signal, fn)
end else function(signal, fn)
return signal:Connect(fn)
end
connect(guiobject.MouseEnter, function()
hovered = true
changed()
end)
connect(guiobject.MouseLeave, function()
hovered = false
pressed = false
changed()
end)
connect(guiobject.InputBegan, function(input)
if widgets.isClick(input) then
pressed = true
changed()
end
end)
connect(guiobject.InputEnded, function(input)
if widgets.isClick(input) then
pressed = false
if input.UserInputType == Enum.UserInputType.Touch then
hovered = false
end
changed()
end
end)
end


function widgets.beginDrag(input, onmove, onend)
internal._drag = {
start = widgets.pointer(input),
onMove = onmove,
onEnd = onend,
touch = input.UserInputType == Enum.UserInputType.Touch,
}
end

function widgets.tooltip(widget, guiobject, gettext)
local connect = if widget then function(signal, fn)
return widgets.connect(widget, signal, fn)
end else function(signal, fn)
return signal:Connect(fn)
end
connect(guiobject.MouseEnter, function()
internal._tooltipTarget = { object = guiobject, getText = gettext, time = os.clock() }
end)
connect(guiobject.MouseLeave, function()
if internal._tooltipTarget and internal._tooltipTarget.object == guiobject then
internal._tooltipTarget = nil
end
end)
end


function widgets.nameToTitle(name)
if string.find(name, "-") == nil and string.find(name, "%u") ~= nil then
return name
end
local parts = {}
for part in string.gmatch(name, "[^%-]+") do
table.insert(parts, string.upper(string.sub(part, 1, 1)) .. string.sub(part, 2))
end
return table.concat(parts, " ")
end

function widgets.keyName(key)
if key == nil or key == Enum.KeyCode.Unknown then
return "None"
end
if key == Enum.UserInputType.MouseButton2 then
return "Mouse Right"
elseif key == Enum.UserInputType.MouseButton3 then
return "Mouse Middle"
end
local name = key.Name
name = string.gsub(name, "(%l)(%u)", "%1 %2")
name = string.gsub(name, "(%a)(%d)", "%1 %2")
return name
end

function widgets.inputToKey(input)
local inputtype = input.UserInputType
if inputtype == Enum.UserInputType.Keyboard or string.find(inputtype.Name, "Gamepad") then
if input.KeyCode ~= Enum.KeyCode.Unknown then
return input.KeyCode
end
elseif inputtype == Enum.UserInputType.MouseButton2 or inputtype == Enum.UserInputType.MouseButton3 then
return inputtype
end
return nil
end

function widgets.colorToHex(color)
return string.format("#%02X%02X%02X", math.round(color.R * 255), math.round(color.G * 255), math.round(color.B * 255))
end

function widgets.formatNumber(value, decimals)
if decimals == nil or decimals <= 0 then
return tostring(math.round(value))
end
local text = string.format(`%.{decimals}f`, value)
return text
end


function widgets.findAncestor(widget, types)
local parent = widget.parentWidget
while parent ~= nil do
if types[parent.type] then
return parent
end
parent = parent.parentWidget
end
return nil
end

return internal
end)(meteor)

local widgets = internal._widgetUtility







meteor.Internal = internal
meteor.Version = internal._version
meteor.Disabled = false
meteor.Args = {}
meteor.Events = {}
meteor.WidgetConstructor = internal.WidgetConstructor







local function rgb(r, g, b)
return Color3.fromRGB(r, g, b)
end


local function alpha(a)
return 1 - a / 255
end

--[=[
@within Meteor
@prop TemplateConfig { [string]: { [string]: any } }

All of the colour, size and utility defaults used by Meteor. The `colorMeteor` table is a 1:1 copy of
`MeteorGuiTheme.java` from Meteor Client 26.2.

```lua
Meteor.UpdateGlobalConfig(Meteor.TemplateConfig.colorMidnight) -- swap every colour
Meteor.UpdateGlobalConfig({ AccentColor = Color3.fromRGB(255, 120, 0) }) -- or just one
```
]=]
meteor.TemplateConfig = {
colorMeteor = {

AccentColor = rgb(145, 61, 226),
CheckboxColor = rgb(145, 61, 226),
PlusColor = rgb(50, 255, 50),
MinusColor = rgb(255, 50, 50),
FavoriteColor = rgb(250, 215, 0),


TextColor = rgb(255, 255, 255),
TextSecondaryColor = rgb(150, 150, 150),
TextHighlightColor = rgb(45, 125, 245),
TextHighlightTransparency = alpha(100),
TitleTextColor = rgb(255, 255, 255),
LoggedInColor = rgb(45, 225, 45),
PlaceholderColor = rgb(255, 255, 255),
PlaceholderTransparency = alpha(20) * 0.75,


BackgroundColor = rgb(20, 20, 20),
BackgroundHoveredColor = rgb(30, 30, 30),
BackgroundPressedColor = rgb(40, 40, 40),
BackgroundTransparency = alpha(200),
ModuleBackgroundColor = rgb(50, 50, 50),


OutlineColor = rgb(0, 0, 0),
OutlineHoveredColor = rgb(10, 10, 10),
OutlinePressedColor = rgb(20, 20, 20),


SeparatorTextColor = rgb(255, 255, 255),
SeparatorCenterColor = rgb(255, 255, 255),
SeparatorEdgesColor = rgb(225, 225, 225),
SeparatorEdgesTransparency = alpha(150),


ScrollbarColor = rgb(30, 30, 30),
ScrollbarHoveredColor = rgb(40, 40, 40),
ScrollbarPressedColor = rgb(50, 50, 50),
ScrollbarTransparency = alpha(200),


SliderHandleColor = rgb(130, 0, 255),
SliderHandleHoveredColor = rgb(140, 30, 255),
SliderHandlePressedColor = rgb(150, 60, 255),
SliderLeftColor = rgb(100, 35, 170),
SliderRightColor = rgb(50, 50, 50),


OverlayColor = rgb(0, 0, 0),
OverlayTransparency = 0.55,


HudTextColor = rgb(255, 255, 255),
HudSecondaryColor = rgb(175, 175, 175),
HudPositiveColor = rgb(25, 225, 25),
HudNegativeColor = rgb(225, 25, 25),
FriendColor = rgb(0, 255, 180),
},


colorMidnight = {
AccentColor = rgb(45, 95, 220),
CheckboxColor = rgb(45, 95, 220),
TextColor = rgb(225, 232, 248),
TextSecondaryColor = rgb(140, 155, 185),
TitleTextColor = rgb(255, 255, 255),
PlaceholderColor = rgb(255, 255, 255),
PlaceholderTransparency = alpha(20) * 0.75,
BackgroundColor = rgb(8, 12, 26),
BackgroundHoveredColor = rgb(16, 24, 48),
BackgroundPressedColor = rgb(24, 36, 70),
BackgroundTransparency = alpha(228),
ModuleBackgroundColor = rgb(48, 74, 150),
OutlineColor = rgb(20, 34, 64),
OutlineHoveredColor = rgb(30, 50, 92),
OutlinePressedColor = rgb(40, 66, 120),
SeparatorTextColor = rgb(210, 222, 245),
SeparatorCenterColor = rgb(90, 120, 186),
SeparatorEdgesColor = rgb(60, 84, 140),
SeparatorEdgesTransparency = alpha(150),
ScrollbarColor = rgb(18, 28, 56),
ScrollbarHoveredColor = rgb(28, 42, 80),
ScrollbarPressedColor = rgb(38, 56, 104),
ScrollbarTransparency = alpha(200),
SliderHandleColor = rgb(60, 120, 245),
SliderHandleHoveredColor = rgb(85, 145, 255),
SliderHandlePressedColor = rgb(110, 170, 255),
SliderLeftColor = rgb(36, 78, 176),
SliderRightColor = rgb(24, 36, 70),
OverlayColor = rgb(0, 4, 16),
OverlayTransparency = 0.6,
},
colorCrimson = {
AccentColor = rgb(200, 30, 48),
CheckboxColor = rgb(200, 30, 48),
TextColor = rgb(248, 228, 230),
TextSecondaryColor = rgb(178, 132, 138),
TitleTextColor = rgb(255, 255, 255),
PlaceholderColor = rgb(255, 255, 255),
PlaceholderTransparency = alpha(20) * 0.75,
BackgroundColor = rgb(24, 8, 10),
BackgroundHoveredColor = rgb(38, 14, 18),
BackgroundPressedColor = rgb(56, 20, 26),
BackgroundTransparency = alpha(232),
ModuleBackgroundColor = rgb(140, 26, 38),
OutlineColor = rgb(46, 12, 16),
OutlineHoveredColor = rgb(70, 20, 26),
OutlinePressedColor = rgb(94, 28, 36),
SeparatorTextColor = rgb(245, 220, 222),
SeparatorCenterColor = rgb(200, 60, 74),
SeparatorEdgesColor = rgb(140, 38, 50),
SeparatorEdgesTransparency = alpha(150),
ScrollbarColor = rgb(40, 12, 16),
ScrollbarHoveredColor = rgb(58, 18, 24),
ScrollbarPressedColor = rgb(78, 26, 34),
ScrollbarTransparency = alpha(200),
SliderHandleColor = rgb(225, 45, 62),
SliderHandleHoveredColor = rgb(240, 70, 86),
SliderHandlePressedColor = rgb(252, 100, 115),
SliderLeftColor = rgb(150, 26, 38),
SliderRightColor = rgb(56, 20, 26),
OverlayColor = rgb(12, 0, 2),
OverlayTransparency = 0.6,
},
colorEmerald = {
AccentColor = rgb(26, 170, 96),
CheckboxColor = rgb(26, 170, 96),
TextColor = rgb(228, 248, 236),
TextSecondaryColor = rgb(130, 176, 150),
TitleTextColor = rgb(255, 255, 255),
PlaceholderColor = rgb(255, 255, 255),
PlaceholderTransparency = alpha(20) * 0.75,
BackgroundColor = rgb(8, 22, 16),
BackgroundHoveredColor = rgb(14, 36, 26),
BackgroundPressedColor = rgb(20, 52, 38),
BackgroundTransparency = alpha(228),
ModuleBackgroundColor = rgb(24, 112, 72),
OutlineColor = rgb(14, 44, 32),
OutlineHoveredColor = rgb(20, 62, 46),
OutlinePressedColor = rgb(28, 82, 60),
SeparatorTextColor = rgb(214, 244, 228),
SeparatorCenterColor = rgb(60, 190, 130),
SeparatorEdgesColor = rgb(40, 130, 92),
SeparatorEdgesTransparency = alpha(150),
ScrollbarColor = rgb(14, 38, 28),
ScrollbarHoveredColor = rgb(20, 52, 38),
ScrollbarPressedColor = rgb(28, 68, 50),
ScrollbarTransparency = alpha(200),
SliderHandleColor = rgb(30, 200, 120),
SliderHandleHoveredColor = rgb(50, 220, 140),
SliderHandlePressedColor = rgb(76, 238, 162),
SliderLeftColor = rgb(22, 132, 86),
SliderRightColor = rgb(20, 52, 38),
OverlayColor = rgb(0, 12, 6),
OverlayTransparency = 0.6,
},
darkFull = {
AccentColor = rgb(88, 88, 96),
CheckboxColor = rgb(140, 140, 150),
PlusColor = rgb(50, 255, 50),
MinusColor = rgb(255, 50, 50),
FavoriteColor = rgb(250, 215, 0),
TextColor = rgb(222, 222, 226),
TextSecondaryColor = rgb(120, 120, 126),
TitleTextColor = rgb(240, 240, 244),
PlaceholderColor = rgb(255, 255, 255),
PlaceholderTransparency = alpha(20) * 0.75,
BackgroundColor = rgb(6, 6, 7),
BackgroundHoveredColor = rgb(16, 16, 18),
BackgroundPressedColor = rgb(26, 26, 30),
BackgroundTransparency = alpha(248),
ModuleBackgroundColor = rgb(56, 56, 62),
OutlineColor = rgb(26, 26, 30),
OutlineHoveredColor = rgb(38, 38, 44),
OutlinePressedColor = rgb(52, 52, 60),
SeparatorTextColor = rgb(200, 200, 206),
SeparatorCenterColor = rgb(80, 80, 88),
SeparatorEdgesColor = rgb(50, 50, 56),
SeparatorEdgesTransparency = alpha(150),
ScrollbarColor = rgb(20, 20, 24),
ScrollbarHoveredColor = rgb(30, 30, 34),
ScrollbarPressedColor = rgb(42, 42, 48),
ScrollbarTransparency = alpha(200),
SliderHandleColor = rgb(110, 110, 120),
SliderHandleHoveredColor = rgb(134, 134, 146),
SliderHandlePressedColor = rgb(160, 160, 172),
SliderLeftColor = rgb(72, 72, 80),
SliderRightColor = rgb(26, 26, 30),
OverlayColor = rgb(0, 0, 0),
OverlayTransparency = 0.78,
},
colorOcean = {
AccentColor = rgb(0, 138, 152),
CheckboxColor = rgb(0, 138, 152),
TextColor = rgb(222, 244, 248),
TextSecondaryColor = rgb(120, 170, 180),
TitleTextColor = rgb(255, 255, 255),
PlaceholderColor = rgb(255, 255, 255),
PlaceholderTransparency = alpha(20) * 0.75,
BackgroundColor = rgb(6, 22, 28),
BackgroundHoveredColor = rgb(12, 34, 42),
BackgroundPressedColor = rgb(18, 48, 58),
BackgroundTransparency = alpha(230),
ModuleBackgroundColor = rgb(0, 88, 100),
OutlineColor = rgb(10, 40, 50),
OutlineHoveredColor = rgb(16, 56, 68),
OutlinePressedColor = rgb(22, 74, 88),
SeparatorTextColor = rgb(206, 240, 246),
SeparatorCenterColor = rgb(40, 168, 184),
SeparatorEdgesColor = rgb(24, 116, 130),
SeparatorEdgesTransparency = alpha(150),
ScrollbarColor = rgb(10, 32, 40),
ScrollbarHoveredColor = rgb(16, 46, 56),
ScrollbarPressedColor = rgb(22, 60, 72),
ScrollbarTransparency = alpha(200),
SliderHandleColor = rgb(0, 186, 204),
SliderHandleHoveredColor = rgb(26, 208, 226),
SliderHandlePressedColor = rgb(56, 228, 244),
SliderLeftColor = rgb(0, 116, 130),
SliderRightColor = rgb(14, 42, 52),
OverlayColor = rgb(0, 10, 14),
OverlayTransparency = 0.6,
},
colorAmber = {
AccentColor = rgb(214, 138, 12),
CheckboxColor = rgb(214, 138, 12),
TextColor = rgb(250, 240, 220),
TextSecondaryColor = rgb(178, 152, 104),
TitleTextColor = rgb(255, 252, 240),
PlaceholderColor = rgb(255, 255, 255),
PlaceholderTransparency = alpha(20) * 0.75,
BackgroundColor = rgb(24, 18, 6),
BackgroundHoveredColor = rgb(38, 28, 10),
BackgroundPressedColor = rgb(54, 40, 14),
BackgroundTransparency = alpha(234),
ModuleBackgroundColor = rgb(150, 96, 8),
OutlineColor = rgb(48, 36, 10),
OutlineHoveredColor = rgb(70, 52, 14),
OutlinePressedColor = rgb(94, 70, 20),
SeparatorTextColor = rgb(248, 236, 210),
SeparatorCenterColor = rgb(224, 158, 40),
SeparatorEdgesColor = rgb(150, 104, 26),
SeparatorEdgesTransparency = alpha(150),
ScrollbarColor = rgb(38, 28, 8),
ScrollbarHoveredColor = rgb(54, 40, 12),
ScrollbarPressedColor = rgb(72, 54, 18),
ScrollbarTransparency = alpha(200),
SliderHandleColor = rgb(240, 168, 24),
SliderHandleHoveredColor = rgb(252, 190, 54),
SliderHandlePressedColor = rgb(255, 210, 90),
SliderLeftColor = rgb(166, 112, 12),
SliderRightColor = rgb(52, 38, 12),
OverlayColor = rgb(12, 8, 0),
OverlayTransparency = 0.6,
},
colorRose = {
AccentColor = rgb(206, 58, 138),
CheckboxColor = rgb(206, 58, 138),
TextColor = rgb(250, 228, 240),
TextSecondaryColor = rgb(184, 130, 160),
TitleTextColor = rgb(255, 255, 255),
PlaceholderColor = rgb(255, 255, 255),
PlaceholderTransparency = alpha(20) * 0.75,
BackgroundColor = rgb(24, 8, 18),
BackgroundHoveredColor = rgb(38, 14, 28),
BackgroundPressedColor = rgb(56, 20, 42),
BackgroundTransparency = alpha(232),
ModuleBackgroundColor = rgb(140, 36, 92),
OutlineColor = rgb(48, 12, 34),
OutlineHoveredColor = rgb(70, 20, 50),
OutlinePressedColor = rgb(94, 28, 66),
SeparatorTextColor = rgb(248, 222, 238),
SeparatorCenterColor = rgb(224, 88, 164),
SeparatorEdgesColor = rgb(150, 56, 110),
SeparatorEdgesTransparency = alpha(150),
ScrollbarColor = rgb(38, 12, 28),
ScrollbarHoveredColor = rgb(56, 18, 40),
ScrollbarPressedColor = rgb(76, 26, 56),
ScrollbarTransparency = alpha(200),
SliderHandleColor = rgb(232, 80, 158),
SliderHandleHoveredColor = rgb(246, 106, 178),
SliderHandlePressedColor = rgb(255, 138, 200),
SliderLeftColor = rgb(158, 40, 108),
SliderRightColor = rgb(56, 20, 42),
OverlayColor = rgb(12, 0, 8),
OverlayTransparency = 0.6,
},
colorGlass = {
AccentColor = rgb(96, 158, 226),
CheckboxColor = rgb(96, 158, 226),
TextColor = rgb(238, 246, 255),
TextSecondaryColor = rgb(150, 178, 210),
TitleTextColor = rgb(255, 255, 255),
PlaceholderColor = rgb(255, 255, 255),
PlaceholderTransparency = alpha(20) * 0.6,
BackgroundColor = rgb(18, 30, 48),
BackgroundHoveredColor = rgb(28, 46, 72),
BackgroundPressedColor = rgb(38, 62, 96),
BackgroundTransparency = alpha(150),
ModuleBackgroundColor = rgb(62, 104, 158),
OutlineColor = rgb(84, 128, 178),
OutlineHoveredColor = rgb(106, 152, 202),
OutlinePressedColor = rgb(128, 176, 228),
SeparatorTextColor = rgb(222, 238, 255),
SeparatorCenterColor = rgb(150, 190, 235),
SeparatorEdgesColor = rgb(104, 150, 200),
SeparatorEdgesTransparency = alpha(190),
ScrollbarColor = rgb(38, 58, 86),
ScrollbarHoveredColor = rgb(52, 78, 112),
ScrollbarPressedColor = rgb(66, 98, 140),
ScrollbarTransparency = alpha(180),
SliderHandleColor = rgb(140, 192, 242),
SliderHandleHoveredColor = rgb(164, 208, 250),
SliderHandlePressedColor = rgb(188, 222, 255),
SliderLeftColor = rgb(72, 124, 186),
SliderRightColor = rgb(36, 54, 82),
OverlayColor = rgb(4, 10, 20),
OverlayTransparency = 0.4,
},
colorLavender = {
AccentColor = rgb(146, 112, 224),
CheckboxColor = rgb(146, 112, 224),
TextColor = rgb(240, 236, 250),
TextSecondaryColor = rgb(162, 150, 188),
TitleTextColor = rgb(255, 255, 255),
PlaceholderColor = rgb(255, 255, 255),
PlaceholderTransparency = alpha(20) * 0.75,
BackgroundColor = rgb(20, 16, 30),
BackgroundHoveredColor = rgb(30, 24, 44),
BackgroundPressedColor = rgb(42, 34, 62),
BackgroundTransparency = alpha(234),
ModuleBackgroundColor = rgb(92, 68, 150),
OutlineColor = rgb(44, 34, 66),
OutlineHoveredColor = rgb(64, 50, 94),
OutlinePressedColor = rgb(86, 68, 124),
SeparatorTextColor = rgb(238, 232, 250),
SeparatorCenterColor = rgb(168, 136, 236),
SeparatorEdgesColor = rgb(112, 88, 170),
SeparatorEdgesTransparency = alpha(150),
ScrollbarColor = rgb(32, 26, 46),
ScrollbarHoveredColor = rgb(46, 38, 66),
ScrollbarPressedColor = rgb(62, 50, 88),
ScrollbarTransparency = alpha(200),
SliderHandleColor = rgb(166, 132, 240),
SliderHandleHoveredColor = rgb(188, 158, 250),
SliderHandlePressedColor = rgb(208, 184, 255),
SliderLeftColor = rgb(108, 82, 168),
SliderRightColor = rgb(40, 32, 58),
OverlayColor = rgb(8, 4, 16),
OverlayTransparency = 0.6,
},
colorSlate = {
AccentColor = rgb(112, 128, 150),
CheckboxColor = rgb(112, 128, 150),
TextColor = rgb(226, 232, 240),
TextSecondaryColor = rgb(138, 150, 166),
TitleTextColor = rgb(255, 255, 255),
PlaceholderColor = rgb(255, 255, 255),
PlaceholderTransparency = alpha(20) * 0.75,
BackgroundColor = rgb(16, 20, 26),
BackgroundHoveredColor = rgb(26, 32, 42),
BackgroundPressedColor = rgb(36, 46, 60),
BackgroundTransparency = alpha(240),
ModuleBackgroundColor = rgb(76, 92, 112),
OutlineColor = rgb(32, 40, 52),
OutlineHoveredColor = rgb(46, 58, 74),
OutlinePressedColor = rgb(62, 78, 98),
SeparatorTextColor = rgb(216, 224, 234),
SeparatorCenterColor = rgb(120, 138, 160),
SeparatorEdgesColor = rgb(78, 92, 110),
SeparatorEdgesTransparency = alpha(150),
ScrollbarColor = rgb(24, 30, 40),
ScrollbarHoveredColor = rgb(34, 44, 58),
ScrollbarPressedColor = rgb(46, 60, 78),
ScrollbarTransparency = alpha(200),
SliderHandleColor = rgb(130, 148, 172),
SliderHandleHoveredColor = rgb(152, 170, 194),
SliderHandlePressedColor = rgb(176, 194, 216),
SliderLeftColor = rgb(82, 98, 118),
SliderRightColor = rgb(30, 38, 48),
OverlayColor = rgb(0, 2, 6),
OverlayTransparency = 0.66,
},
colorNeon = {
AccentColor = rgb(0, 220, 190),
CheckboxColor = rgb(0, 220, 190),
TextColor = rgb(226, 255, 250),
TextSecondaryColor = rgb(120, 190, 180),
TitleTextColor = rgb(255, 255, 255),
PlaceholderColor = rgb(255, 255, 255),
PlaceholderTransparency = alpha(20) * 0.7,
BackgroundColor = rgb(4, 16, 20),
BackgroundHoveredColor = rgb(8, 28, 34),
BackgroundPressedColor = rgb(12, 42, 50),
BackgroundTransparency = alpha(224),
ModuleBackgroundColor = rgb(0, 150, 140),
OutlineColor = rgb(0, 210, 190),
OutlineHoveredColor = rgb(40, 235, 210),
OutlinePressedColor = rgb(80, 250, 226),
SeparatorTextColor = rgb(190, 255, 246),
SeparatorCenterColor = rgb(0, 230, 200),
SeparatorEdgesColor = rgb(0, 140, 130),
SeparatorEdgesTransparency = alpha(120),
ScrollbarColor = rgb(6, 32, 38),
ScrollbarHoveredColor = rgb(10, 48, 56),
ScrollbarPressedColor = rgb(16, 64, 74),
ScrollbarTransparency = alpha(190),
SliderHandleColor = rgb(0, 240, 210),
SliderHandleHoveredColor = rgb(40, 252, 226),
SliderHandlePressedColor = rgb(90, 255, 238),
SliderLeftColor = rgb(0, 160, 148),
SliderRightColor = rgb(10, 34, 40),
OverlayColor = rgb(0, 6, 8),
OverlayTransparency = 0.6,
},
colorMonochrome = {
AccentColor = rgb(245, 245, 245),
CheckboxColor = rgb(245, 245, 245),
PlusColor = rgb(160, 160, 160),
MinusColor = rgb(160, 160, 160),
FavoriteColor = rgb(255, 255, 255),
TextColor = rgb(20, 20, 20),
TextSecondaryColor = rgb(90, 90, 90),
TitleTextColor = rgb(20, 20, 20),
LoggedInColor = rgb(60, 60, 60),
PlaceholderColor = rgb(60, 60, 60),
PlaceholderTransparency = alpha(30),
BackgroundColor = rgb(235, 235, 235),
BackgroundHoveredColor = rgb(218, 218, 218),
BackgroundPressedColor = rgb(200, 200, 200),
BackgroundTransparency = alpha(245),
ModuleBackgroundColor = rgb(120, 120, 120),
OutlineColor = rgb(160, 160, 160),
OutlineHoveredColor = rgb(130, 130, 130),
OutlinePressedColor = rgb(100, 100, 100),
SeparatorTextColor = rgb(20, 20, 20),
SeparatorCenterColor = rgb(120, 120, 120),
SeparatorEdgesColor = rgb(170, 170, 170),
SeparatorEdgesTransparency = alpha(60),
ScrollbarColor = rgb(215, 215, 215),
ScrollbarHoveredColor = rgb(195, 195, 195),
ScrollbarPressedColor = rgb(175, 175, 175),
ScrollbarTransparency = alpha(245),
SliderHandleColor = rgb(60, 60, 60),
SliderHandleHoveredColor = rgb(40, 40, 40),
SliderHandlePressedColor = rgb(20, 20, 20),
SliderLeftColor = rgb(90, 90, 90),
SliderRightColor = rgb(200, 200, 200),
OverlayColor = rgb(255, 255, 255),
OverlayTransparency = 0.5,
},
colorVoid = {
AccentColor = rgb(126, 40, 240),
CheckboxColor = rgb(126, 40, 240),
TextColor = rgb(232, 224, 250),
TextSecondaryColor = rgb(148, 132, 176),
TitleTextColor = rgb(255, 255, 255),
PlaceholderColor = rgb(255, 255, 255),
PlaceholderTransparency = alpha(20) * 0.75,
BackgroundColor = rgb(8, 4, 16),
BackgroundHoveredColor = rgb(16, 8, 30),
BackgroundPressedColor = rgb(26, 12, 48),
BackgroundTransparency = alpha(240),
ModuleBackgroundColor = rgb(84, 28, 158),
OutlineColor = rgb(48, 16, 88),
OutlineHoveredColor = rgb(70, 24, 128),
OutlinePressedColor = rgb(94, 32, 168),
SeparatorTextColor = rgb(226, 214, 250),
SeparatorCenterColor = rgb(140, 60, 250),
SeparatorEdgesColor = rgb(84, 36, 160),
SeparatorEdgesTransparency = alpha(140),
ScrollbarColor = rgb(18, 8, 32),
ScrollbarHoveredColor = rgb(28, 14, 50),
ScrollbarPressedColor = rgb(40, 20, 70),
ScrollbarTransparency = alpha(200),
SliderHandleColor = rgb(146, 60, 255),
SliderHandleHoveredColor = rgb(168, 96, 255),
SliderHandlePressedColor = rgb(192, 132, 255),
SliderLeftColor = rgb(96, 34, 190),
SliderRightColor = rgb(22, 10, 40),
OverlayColor = rgb(2, 0, 8),
OverlayTransparency = 0.72,
},
sizeDefault = {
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

utilityDefault = {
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

--[=[
@within Meteor
@prop ThemeList { [string]: { [string]: any } }

Named colour themes usable with `Meteor.SetTheme`.
]=]
meteor.ThemeList = {
Meteor = meteor.TemplateConfig.colorMeteor,
Midnight = meteor.TemplateConfig.colorMidnight,
Crimson = meteor.TemplateConfig.colorCrimson,
Emerald = meteor.TemplateConfig.colorEmerald,
Dark = meteor.TemplateConfig.darkFull,
Ocean = meteor.TemplateConfig.colorOcean,
Amber = meteor.TemplateConfig.colorAmber,
Rose = meteor.TemplateConfig.colorRose,
Glass = meteor.TemplateConfig.colorGlass,
Lavender = meteor.TemplateConfig.colorLavender,
Slate = meteor.TemplateConfig.colorSlate,
Neon = meteor.TemplateConfig.colorNeon,
Mono = meteor.TemplateConfig.colorMonochrome,
Void = meteor.TemplateConfig.colorVoid,
}
meteor.ThemeOrder = { "Meteor", "Midnight", "Crimson", "Emerald", "Ocean", "Amber", "Rose", "Lavender", "Slate", "Void", "Dark", "Glass", "Neon", "Mono" }

for _, template in { meteor.TemplateConfig.colorMeteor, meteor.TemplateConfig.sizeDefault, meteor.TemplateConfig.utilityDefault } do
for key, value in template do
internal._rootConfig[key] = value
end
end

--[=[
@within Meteor
@function UpdateGlobalConfig
@param deltaStyle { [string]: any } -- a table containing the changes in style ex: `{ItemWidth = UDim.new(0, 100)}`

Customizes the configuration which **every** widget will inherit from.

Colour, transparency, font, scale and tooltip changes are applied live. Changes to sizes regenerate every widget
(states, positions and open screens are kept).
]=]
function meteor.UpdateGlobalConfig(deltastyle)
local needsrefresh = false
for key, value in deltastyle do


local current = internal._rootConfig[key]
local same = current == value
if not same and typeof(current) == "EnumItem" and typeof(value) == "EnumItem" then
same = tostring(current.EnumType) == tostring(value.EnumType) and current.Name == value.Name
end
if not same then
internal._rootConfig[key] = value
if not internal._isLiveConfigKey(key) then
needsrefresh = true
end
end
end
if internal._started then
internal._applyTheme()
internal._updateVisibility()
if needsrefresh then
meteor.ForceRefresh()
end
end
end

--[=[
@within Meteor
@function PushConfig
@param deltaStyle { [string]: any } -- a table containing the changes in style ex: `{TextSize = 20}`

Allows cascading of a style by allowing styles to be locally and hierarchically applied.

Each call to Meteor.PushConfig must be paired with a call to [Meteor.PopConfig].
Changes only affect widgets generated while the config is pushed.
]=]
function meteor.PushConfig(deltastyle)
local newconfig = setmetatable(table.clone(deltastyle), { __index = internal._config })
table.insert(internal._configStack, internal._config)
internal._config = newconfig
end

--[=[
@within Meteor
@function PopConfig

Ends a [Meteor.PushConfig] style.
]=]
function meteor.PopConfig()
internal._config = table.remove(internal._configStack) or internal._rootConfig
end

--[=[
@within Meteor
@function SetTheme
@param theme string | { [string]: any }

Applies a colour theme from `Meteor.ThemeList` (or a table of colours). The theme state shown in the GUI tab
is updated too, so the choice is saved with the profile.
]=]
function meteor.SetTheme(theme)
local palette = if type(theme) == "string" then meteor.ThemeList[theme] else theme
if palette == nil then
warn(`[Meteor] unknown theme "{theme}"`)
return
end

local merged = table.clone(meteor.TemplateConfig.colorMeteor)
for key, value in palette do
merged[key] = value
end
meteor.UpdateGlobalConfig(merged)
if internal._syncThemeStates then
internal._syncThemeStates()
end
if type(theme) == "string" and internal._themeNameState then
internal._themeNameState:set(theme)
end
end

--[=[
@within Meteor
@function ForceRefresh

Destroys and regenerates every widget on the next cycle.
]=]
function meteor.ForceRefresh()
internal._globalRefreshRequested = true
end









function internal._guiParent()
if type(gethui) == "function" then
local ok, container = pcall(gethui)
if ok and typeof(container) == "Instance" then
return container
end
end
local ok, coregui = pcall(function()
return game:GetService("CoreGui")
end)
if ok and coregui then
local protected = true
pcall(function()
local probe = Instance.new("Folder")
probe.Parent = coregui
probe:Destroy()
end)
if protected then
return coregui
end
end
return lp:WaitForChild("PlayerGui")
end

function internal._generateRootInstance(parentinstance)
local config = internal._rootConfig
local layers = internal._layers

local screengui = widgets.new("ScreenGui", {
Name = "Meteor",
ResetOnSpawn = false,
IgnoreGuiInset = true,
ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
DisplayOrder = config.DisplayOrder,
})
layers.ScreenGui = screengui


local hud2 = widgets.frame({ Name = "Hud", Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = screengui })
layers.Hud = hud2
layers.HudScale = widgets.new("UIScale", { Parent = hud2 })


local gui2 = widgets.frame({ Name = "Gui", Size = UDim2.fromScale(1, 1), ZIndex = 2, Visible = false, Parent = screengui })
layers.Gui = gui2
layers.GuiScale = widgets.new("UIScale", { Parent = gui2 })

local overlay = widgets.button({
Name = "Overlay",
Size = UDim2.fromScale(1, 1),
BackgroundTransparency = 0,
Modal = true,
ZIndex = 1,
Parent = gui2,
})
internal._theme(overlay, { BackgroundColor3 = "OverlayColor", BackgroundTransparency = "OverlayTransparency" })
layers.Overlay = overlay

layers.Pages = widgets.frame({ Name = "Pages", Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = gui2 })
layers.Free = widgets.frame({ Name = "Free", Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = gui2 })

local freeloose = widgets.frame({
Name = "Loose",
AnchorPoint = Vector2.new(0, 1),
Position = UDim2.new(0, 4, 1, -4),
Size = UDim2.fromOffset(0, 0),
AutomaticSize = Enum.AutomaticSize.XY,
Parent = layers.Free,
})
widgets.UIListLayout(freeloose, Enum.FillDirection.Vertical, 2)
layers.FreeLoose = freeloose

local topbar = widgets.frame({
Name = "TopBar",
AnchorPoint = Vector2.new(0.5, 0),
Position = UDim2.fromScale(0.5, 0),
Size = UDim2.fromOffset(0, 0),
AutomaticSize = Enum.AutomaticSize.XY,
ZIndex = 4,
Parent = gui2,
})
widgets.UIListLayout(topbar, Enum.FillDirection.Horizontal, 0)
layers.TopBar = topbar


local screens = widgets.frame({ Name = "Screens", Size = UDim2.fromScale(1, 1), ZIndex = 10, Visible = false, Parent = gui2 })
layers.Screens = screens
local screenblocker = widgets.button({ Name = "Blocker", Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = screens })
screenblocker.MouseButton1Click:Connect(function()
internal._popScreen()
end)
screenblocker.MouseButton2Click:Connect(function()
internal._popScreen()
end)


local popups = widgets.frame({ Name = "Popups", Size = UDim2.fromScale(1, 1), ZIndex = 20, Parent = gui2 })
layers.Popups = popups
local popupblocker = widgets.button({ Name = "Blocker", Size = UDim2.fromScale(1, 1), ZIndex = 1, Visible = false, Parent = popups })
popupblocker.MouseButton1Click:Connect(function()
internal._closePopup()
end)
popupblocker.MouseButton2Click:Connect(function()
internal._closePopup()
end)
layers.PopupBlocker = popupblocker


local hudeditorbar = widgets.frame({
Name = "HudEditor",
AnchorPoint = Vector2.new(0.5, 0),
Position = UDim2.new(0.5, 0, 0, 4),
Size = UDim2.fromOffset(0, 0),
AutomaticSize = Enum.AutomaticSize.XY,
ZIndex = 25,
Visible = false,
Parent = gui2,
})
widgets.UIListLayout(hudeditorbar, Enum.FillDirection.Horizontal, 4)
layers.HudEditorBar = hudeditorbar


local tooltiplayer = widgets.frame({ Name = "Tooltip", Size = UDim2.fromScale(1, 1), ZIndex = 30, Parent = gui2 })
local tooltip2 = widgets.label({
Name = "Tooltip",
Size = UDim2.fromOffset(0, 0),
AutomaticSize = Enum.AutomaticSize.XY,
BackgroundTransparency = 0,
Visible = false,
TextXAlignment = Enum.TextXAlignment.Left,
TextWrapped = false,
ZIndex = 1,
Parent = tooltiplayer,
})
tooltip2.BackgroundTransparency = 0
internal._theme(tooltip2, { BackgroundColor3 = "BackgroundColor" })
widgets.UIPadding(tooltip2, 4, 4, 4, 4)
widgets.new("UISizeConstraint", { MaxSize = Vector2.new(360, math.huge), Parent = tooltip2 })
layers.Tooltip = tooltip2


local notifications = widgets.frame({
Name = "Notifications",
AnchorPoint = Vector2.new(1, 1),
Position = UDim2.new(1, -8, 1, -8),
Size = UDim2.fromOffset(280, 0),
AutomaticSize = Enum.AutomaticSize.Y,
ZIndex = 40,
Parent = screengui,
})
local notificationlayout = widgets.UIListLayout(notifications, Enum.FillDirection.Vertical, 4)
notificationlayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
layers.Notifications = notifications


local mobilebutton = widgets.button({
Name = "MobileButton",
Position = UDim2.fromOffset(8, 64),
Size = UDim2.fromOffset(40, 40),
BackgroundTransparency = 0,
Text = "M",
ZIndex = 45,
Parent = screengui,
})
internal._theme(mobilebutton, { BackgroundColor3 = "AccentColor", TextColor3 = "TitleTextColor", Font = "TitleFont" })
mobilebutton.TextSize = 22
widgets.new("UICorner", { CornerRadius = UDim.new(0, 6), Parent = mobilebutton })
local mobilestroke = widgets.new("UIStroke", { Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = mobilebutton })
internal._theme(mobilestroke, { Color = "OutlineColor" })
local mobiledragged = false
mobilebutton.InputBegan:Connect(function(input)
if widgets.isClick(input) then
mobiledragged = false
local startposition = mobilebutton.Position
widgets.beginDrag(input, function(delta)
if delta.Magnitude > 6 then
mobiledragged = true
end
if mobiledragged then
mobilebutton.Position = UDim2.fromOffset(startposition.X.Offset + delta.X, startposition.Y.Offset + delta.Y)
end
end)
end
end)
mobilebutton.Activated:Connect(function()
if not mobiledragged then
meteor.Toggle()
end
end)
layers.MobileButton = mobilebutton

screengui.Parent = parentinstance
internal._rootInstance = screengui
internal._applyScale()
return screengui
end

internal.WidgetConstructor("Root", {
hasState = false,
hasChildren = true,
Args = {},
Events = {},
Generate = function()
return internal._layers.Free
end,
Update = function() end,
Discard = function() end,
ChildAdded = function(_thiswidget, childwidget)
local childtype = childwidget.type
if childtype == "Tab" then
return internal._layers.Pages
elseif childtype == "Window" or childtype == "SearchWindow" or childtype == "FavoritesWindow" then
return internal._layers.Free
end
return internal._layers.FreeLoose
end,
})

function internal._updateVisibility()
local layers = internal._layers
if layers.Gui == nil then
return
end
local config = internal._rootConfig
local screenopen = #internal._screenStack > 0
local editing = internal._hudEditing

layers.Gui.Visible = internal._open
layers.Screens.Visible = screenopen and not editing
layers.Pages.Visible = not screenopen and not editing
layers.Free.Visible = not screenopen and not editing
layers.TopBar.Visible = not screenopen and not editing
layers.HudEditorBar.Visible = editing
layers.Overlay.BackgroundTransparency = if editing then 1 else config.OverlayTransparency

local hudvisible = internal._hudActive ~= false
if internal._open and config.HideHud and not editing then
hudvisible = false
end
layers.Hud.Visible = hudvisible
layers.Hud.ZIndex = if editing then 26 else 1

local showmobile = config.ShowMobileButton
if showmobile == "Auto" then
showmobile = userinputservice.TouchEnabled
end
layers.MobileButton.Visible = showmobile == true
end








function internal._windowFrame(title, width, options)
options = options or {}
local config = internal._config
local headerheight = config.TitleTextSize + config.Pad * 2

local window2 = widgets.frame({
Name = "Window",
Size = UDim2.fromOffset(width, 0),
AutomaticSize = Enum.AutomaticSize.Y,
})
widgets.UIListLayout(window2, Enum.FillDirection.Vertical, 0)

local header = widgets.button({
Name = "Header",
Size = UDim2.new(1, 0, 0, headerheight),
BackgroundTransparency = 0,
LayoutOrder = 1,
Parent = window2,
})
internal._theme(header, { BackgroundColor3 = "AccentColor" })

local icon2 = widgets.label({
Name = "Icon",
Size = UDim2.new(0, headerheight, 1, 0),
Text = options.Icon or "",
Visible = options.Icon ~= nil and options.Icon ~= "",
Parent = header,
}, true)

local title2 = widgets.label({
Name = "Title",
Size = UDim2.new(1, -headerheight * 2, 1, 0),
Position = UDim2.fromOffset(headerheight, 0),
Text = title,
TextTruncate = Enum.TextTruncate.AtEnd,
Parent = header,
}, true)


local triangle = widgets.label({
Name = "Triangle",
AnchorPoint = Vector2.new(1, 0),
Position = UDim2.fromScale(1, 0),
Size = UDim2.new(0, headerheight, 1, 0),
Text = ">",
Visible = options.Triangle ~= false,
Parent = header,
})
triangle.Font = Enum.Font.GothamBold
triangle.TextSize = config.TextSize - 3
internal._themed[triangle].Font = nil
internal._themed[triangle].TextSize = nil

local padding = options.Padding or config.WindowPadding
local body2 = widgets.new("ScrollingFrame", {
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
Parent = window2,
})
internal._theme(body2, {
BackgroundColor3 = "BackgroundColor",
BackgroundTransparency = "BackgroundTransparency",
ScrollBarImageColor3 = "ScrollbarPressedColor",
})
local sizeconstraint = widgets.new("UISizeConstraint", {
MaxSize = Vector2.new(math.huge, options.MaxHeight or 600),
Parent = body2,
})
widgets.UIPadding(body2, padding, padding, padding, padding)
local bodylayout = widgets.UIListLayout(body2, Enum.FillDirection.Vertical, options.Spacing or config.Spacing)
local function updatebodysize()
local contentsize = bodylayout.AbsoluteContentSize
if typeof(contentsize) ~= "Vector2" then return end
local contentheight = math.max(0, contentsize.Y / math.max(widgets.scale(), 0.1) + padding * 2)
local maxheight = math.min(sizeconstraint.MaxSize.Y, internal._maxWindowHeight(80))
body2.CanvasSize = UDim2.fromOffset(0, contentheight)
body2.Size = UDim2.new(1, 0, 0, math.min(contentheight, maxheight))
end
bodylayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updatebodysize)
sizeconstraint:GetPropertyChangedSignal("MaxSize"):Connect(updatebodysize)
updatebodysize()

return {
Window = window2,
Header = header,
Icon = icon2,
Title = title2,
Triangle = triangle,
Body = body2,
SizeConstraint = sizeconstraint,
headerHeight = headerheight,
}
end

function internal._maxWindowHeight(offset)
local camera = workspace.CurrentCamera
local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
return math.max(120, viewport.Y / math.max(internal._rootConfig.Scale, 0.1) - (offset or 80))
end


function internal._makeScreenDraggable(frame, handle)
handle = handle or frame:FindFirstChild("Header")
if handle == nil then
return
end
handle.InputBegan:Connect(function(input)
if not widgets.isClick(input) then
return
end

local pointer = widgets.pointer(input)
local absolute = handle.AbsolutePosition
if pointer.X >= absolute.X + handle.AbsoluteSize.X - handle.AbsoluteSize.Y * 2.2 then
return
end
frame.ZIndex = internal._nextZ()
if internal._layers.Gui == nil then
return
end
local start = widgets.toLocal(frame.AbsolutePosition)
local dragged = false
widgets.beginDrag(input, function(delta)
if delta.Magnitude > 3 then
dragged = true
end
if dragged then
local scale = widgets.scale()
local gui = internal._layers.Gui
local guisize = gui.AbsoluteSize / scale
if guisize.X <= 0 then
local camera = workspace.CurrentCamera
guisize = (if camera then camera.ViewportSize else Vector2.new(1280, 720)) / scale
end
local position = start + delta / scale
frame.AnchorPoint = Vector2.new(0, 0)
frame.Position = UDim2.fromOffset(
math.clamp(position.X, 0, math.max(0, guisize.X - frame.AbsoluteSize.X / scale)),
math.clamp(position.Y, 0, math.max(0, guisize.Y - frame.AbsoluteSize.Y / scale))
)
end
end)
end)
end


function internal._pushScreen(frame, onclose)
local stack = internal._screenStack
local top = stack[#stack]
if top then
top.frame.Visible = false
end
internal._closePopup()
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.fromScale(0.5, 0.5)
frame.ZIndex = 2
frame.Visible = true
frame.Parent = internal._layers.Screens
internal._makeScreenDraggable(frame)
table.insert(stack, { frame = frame, onClose = onclose })
internal._tooltipTarget = nil
internal._updateVisibility()
end

function internal._popScreen()
local entry = table.remove(internal._screenStack)
if entry == nil then
return
end
internal._closePopup()
entry.frame.Parent = nil
if entry.onClose then
entry.onClose()
end
local top = internal._screenStack[#internal._screenStack]
if top then
top.frame.Visible = true
end
internal._tooltipTarget = nil
internal._updateVisibility()
end

function internal._closeScreens()
while #internal._screenStack > 0 do
internal._popScreen()
end
end

function internal._openPopup(frame, onclose)
internal._closePopup()
internal._popup = { frame = frame, onClose = onclose }
frame.ZIndex = 2
frame.Parent = internal._layers.Popups
internal._layers.PopupBlocker.Visible = true
end

function internal._closePopup()
local popup = internal._popup
if popup == nil then
return
end
internal._popup = nil
internal._layers.PopupBlocker.Visible = false
if popup.onClose then
popup.onClose()
end
if popup.frame.Parent == internal._layers.Popups then
popup.frame.Parent = nil
end
end

table.insert(internal._postCycleCallbacks, function()
if internal._cycleTick % 600 == 0 then
internal._sweepThemed()
end
end)

table.insert(internal._postCycleCallbacks, function()
local layers = internal._layers
local tooltip = layers.Tooltip
if tooltip == nil then
return
end
local target = internal._tooltipTarget
local show = false
if target and internal._open and internal._rootConfig.ShowTooltips and internal._drag == nil then
if target.object.Parent == nil or not target.object.Visible then
internal._tooltipTarget = nil
elseif os.clock() - target.time > 0.5 then
local text = target.getText()
if text ~= nil and text ~= "" then
show = true
if tooltip.Text ~= text then
tooltip.Text = text
end
local position = widgets.toLocal(userinputservice:GetMouseLocation()) + Vector2.new(12, 12)
local guisize = layers.Gui.AbsoluteSize / widgets.scale()
local size = tooltip.AbsoluteSize / widgets.scale()
position = Vector2.new(math.min(position.X, guisize.X - size.X - 4), math.min(position.Y, guisize.Y - size.Y - 4))
tooltip.Position = UDim2.fromOffset(position.X, position.Y)
end
end
end
if tooltip.Visible ~= show then
tooltip.Visible = show
end
end)

--[=[
@within Meteor
@function Notify
@param title string
@param text string?
@param duration number? -- seconds, default 4

Shows a small Meteor styled toast in the bottom right corner.
]=]
function meteor.Notify(title, text, duration)
local layers = internal._layers
if layers.Notifications == nil then
return
end
local config = internal._rootConfig
local toast = widgets.frame({
Name = "Toast",
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
BackgroundTransparency = 0,
Parent = layers.Notifications,
})
internal._theme(toast, { BackgroundColor3 = "BackgroundColor" })
local strip = widgets.frame({ Size = UDim2.new(0, 2, 1, 0), BackgroundTransparency = 0, Parent = toast })
internal._theme(strip, { BackgroundColor3 = "AccentColor" })
widgets.UIPadding(toast, 8, 6, 5, 5)
widgets.UIListLayout(toast, Enum.FillDirection.Vertical, 1)
widgets.label({ Size = UDim2.new(1, 0, 0, config.TitleTextSize + 2), Text = title, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, Parent = toast }, true)
if text and text ~= "" then
local body = widgets.label({
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
Text = text,
TextWrapped = true,
TextXAlignment = Enum.TextXAlignment.Left,
LayoutOrder = 2,
Parent = toast,
})
internal._theme(body, { TextColor3 = "TextSecondaryColor" })
end
task.delay(duration or 4, function()
toast:Destroy()
end)
end

--[=[
@within Meteor
@function ChatInfo
@param message string -- rich text

Sends a client-side chat message with the "[Meteor]" prefix (Meteor's ChatUtils.info). Falls back to a
notification when TextChatService is not in use.
]=]
function meteor.ChatInfo(message)
local accent = widgets.colorToHex(internal._rootConfig.AccentColor)
local prefix = `<font color="#AAAAAA">[</font><font color="{accent}">Meteor</font><font color="#AAAAAA">]</font> `
local success = pcall(function()
if textchatservice.ChatVersion ~= Enum.ChatVersion.TextChatService then
error("legacy chat")
end
local channels = textchatservice:FindFirstChild("TextChannels")
local general = channels and channels:FindFirstChild("RBXGeneral")
if general == nil then
error("no channel")
end
general:DisplaySystemMessage(prefix .. `<font color="#AAAAAA">{message}</font>`)
end)
if not success then
local plain = string.gsub(message, "<[^>]+>", "")
meteor.Notify("Meteor", plain, 3)
end
end







--[=[
@within Meteor
@function SetOpen
@param open boolean

Opens or closes the click GUI.
]=]
function meteor.SetOpen(open)
open = open == true
if internal._open == open then
return
end
internal._open = open
if not open then
internal._closePopup()
internal._closeScreens()
internal._hudEditing = false
internal._captureKey = nil
internal._tooltipTarget = nil
internal._drag = nil
local focused = userinputservice:GetFocusedTextBox()
if focused and focused:IsDescendantOf(internal._rootInstance) then
focused:ReleaseFocus()
end
end
internal._updateVisibility()
end

--[=[
@within Meteor
@function GetScreenGui
@return ScreenGui?
]=]
function meteor.GetScreenGui()
return internal._rootInstance
end

--[=[
@within Meteor
@function Toggle

Toggles the click GUI (bound to Right Shift by default).
]=]
function meteor.Toggle()
meteor.SetOpen(not internal._open)
end

--[=[
@within Meteor
@function IsOpen
@return boolean
]=]
function meteor.IsOpen()
return internal._open
end







function internal._onInputBegan(input, gameprocessed)

if internal._captureKey then
local key = widgets.inputToKey(input)
if key then
local callback = internal._captureKey
internal._captureKey = nil
callback(key)
end
return
end

local key = widgets.inputToKey(input)
if key == nil then
return
end


if userinputservice:GetFocusedTextBox() ~= nil then
return
end

if key == internal._rootConfig.ToggleKey then
meteor.Toggle()
return
end

if internal._open then
if key == Enum.KeyCode.Backspace and #internal._screenStack > 0 then
internal._popScreen()
end

return
end
if gameprocessed and input.UserInputType == Enum.UserInputType.Keyboard then
return
end

for _, module in internal._modules do
local state = module.state
if state.keybind.value == key then
internal._toggleModule(module, true)
end
end

end

function internal._onInputEnded(input, _gameprocessed)
if internal._drag and widgets.isClick(input) then
local drag = internal._drag
internal._drag = nil
if drag.onEnd then
drag.onEnd()
end
end

local key = widgets.inputToKey(input)
if key == nil or internal._open or userinputservice:GetFocusedTextBox() ~= nil then
return
end
for _, module in internal._modules do
local state = module.state
if state.toggleOnRelease.value and state.keybind.value == key then
internal._toggleModule(module, true)
end
end
end

function internal._onInputChanged(input)
local drag = internal._drag
if drag == nil then
return
end
local inputtype = input.UserInputType
if inputtype == Enum.UserInputType.MouseMovement and not drag.touch or inputtype == Enum.UserInputType.Touch and drag.touch then
local position = widgets.pointer(input)
drag.onMove(position - drag.start, position)
end
end







--[=[
@within Meteor
@function Init
@param parentInstance Instance? -- where Meteor will place its ScreenGui. Default is the local player's PlayerGui.
@param eventConnection (RBXScriptSignal | () -> number)? -- the event to cycle on. Default is RunService.Heartbeat.
@return Meteor

Initializes Meteor and begins rendering. Can only be called once.
See [Meteor.Shutdown] to stop Meteor, or [Meteor.Disabled] to temporarily disable it.

```lua
local Meteor = require(script.Meteor).Init()
```
]=]
function meteor.Init(parentinstance, eventconnection)
assert(runservice:IsClient(), "[Meteor] can only be initialised from a LocalScript.")
if internal._started then
error("[Meteor] Meteor.Init can only be called once.", 2)
end
internal._started = true
internal._shutdown = false

if parentinstance == nil then
parentinstance = internal._guiParent()
end
internal._generateRootInstance(parentinstance)
internal._rootWidget.Instance = internal._layers.Free
internal._selectedTab = internal._newState(nil)

table.insert(internal._connections, userinputservice.InputBegan:Connect(internal._onInputBegan))
table.insert(internal._connections, userinputservice.InputEnded:Connect(internal._onInputEnded))
table.insert(internal._connections, userinputservice.InputChanged:Connect(internal._onInputChanged))

for _, initialise in internal._systems do
initialise()
end

internal._updateVisibility()

if eventconnection == false then

elseif typeof(eventconnection) == "function" then
task.spawn(function()
while not internal._shutdown do
internal._cycle(eventconnection())
end
end)
else
local signal = eventconnection or runservice.Heartbeat
table.insert(internal._connections, signal:Connect(function(dt)
internal._cycle(dt or 0)
end))
end

return meteor
end


internal._systems = {}

--[=[
@within Meteor
@function Shutdown

Shuts Meteor down. This can only be called once, and Meteor cannot be started once shut down.
]=]
function meteor.Shutdown()
if internal._saveNow then
pcall(internal._saveNow)
end
internal._shutdown = true
internal._started = false
for _, connection in internal._connections do
connection:Disconnect()
end
table.clear(internal._connections)
for _, widget in internal._VDOM do
if widget ~= internal._rootWidget then
internal._DiscardWidget(widget)
end
end
if internal._rootInstance then
internal._rootInstance:Destroy()
end
internal._rootInstance = nil
end

--[=[
@within Meteor
@method Connect
@param callback () -> () -- the callback containg the Meteor code
@return () -> () -- call to disconnect it

Connects a function which will execute every Meteor cycle. [Meteor.Init] must be called before connecting.

A cycle is determined by the `eventConnection` passed to [Meteor.Init] (default to [RunService.Heartbeat]).

Multiple callbacks can be added to Meteor from many different scripts or modules.
]=]
function meteor:Connect(callback)
if internal._started == false then
warn("[Meteor] Meteor:Connect() was called before calling Meteor.Init(); always initialise Meteor first.")
end
local connectionindex = #internal._connectedFunctions + 1
internal._connectedFunctions[connectionindex] = callback
return function()
internal._connectedFunctions[connectionindex] = nil
end
end

--[=[
@within Meteor
@function End

Marks the end of any widgets which contain children. For example:
```lua
-- Widgets placed here **will not** be inside the window
Meteor.Window({"Window"})
-- Widgets placed here **will** be inside the window
Meteor.End()
-- Widgets placed here **will not** be inside the window
```

:::caution Caution: Error
Seeing the error `Callback has too few calls to Meteor.End()` or `Callback has too many calls to Meteor.End()`?
Using the wrong amount of `Meteor.End()` calls in your code will lead to an error.
:::
]=]
function meteor.End()
local stack = internal._stack
if #stack <= 1 then
error("[Meteor] Too many calls to Meteor.End().", 2)
end
local widget = stack[#stack]
local widgetclass = internal._widgetClasses[widget.type]
if widgetclass.OnEnd then
widgetclass.OnEnd(widget)
end
stack[#stack] = nil
end

--[=[
@within Meteor
@function PushId
@param id any

Pushes an id onto the id stack for all future widgets. Use [Meteor.PopId] to pop it off the stack.
Useful for widgets created inside loops or helper functions.
]=]
function meteor.PushId(id2)
table.insert(internal._pushedIds, tostring(id2))
end

--[=[
@within Meteor
@function PopId

Removes the most recent pushed id from the id stack.
]=]
function meteor.PopId()
table.remove(internal._pushedIds)
end

--[=[
@within Meteor
@function SetNextWidgetID
@param id any

Sets the id for the next widget.
]=]
function meteor.SetNextWidgetID(id2)
internal._nextWidgetId = tostring(id2)
end

--[=[
@within Meteor
@function State<T>
@param initialValue T
@param configPath string? -- when given, the state is saved in profiles under this path
@return State<T>

Constructs a new [State] object. Subsequent ID calls will return the same object.
]=]
function meteor.State(initialvalue, configpath)
local id2 = internal._getID(2)
local state = internal._states[id2]
if state == nil then
state = internal._newState(initialvalue)
internal._states[id2] = state
end
if configpath ~= nil then
meteor.RegisterConfig(configpath, state)
end
return state
end

--[=[
@within Meteor
@function WeakState<T>
@param initialValue T
@return State<T>

Constructs a new State object, but binds its value every frame to `initialValue`.
]=]
function meteor.WeakState(initialvalue)
local id2 = internal._getID(2)
local state = internal._states[id2]
if state then
if initialvalue ~= state.value then
state:set(initialvalue)
end
return state
end
state = internal._newState(initialvalue)
internal._states[id2] = state
return state
end

--[=[
@within Meteor
@function ComputedState<T, U>
@param firstState State<T>
@param onChangeCallback (firstValue: T) -> U
@return State<U>

Constructs a new State object which is updated whenever `firstState` changes.
]=]
function meteor.ComputedState(firststate, onchangecallback)
local id2 = internal._getID(2)
local state = internal._states[id2]
if state then
return state
end
state = internal._newState(onchangecallback(firststate.value))
internal._states[id2] = state
firststate:onChange(function(newvalue2)
state:set(onchangecallback(newvalue2))
end)
return state
end









local function rowheight(config)
config = config or internal._config
return config.TextSize + config.Pad * 2
end
internal._rowHeight = rowheight

local function nextz()
internal._zCounter = (internal._zCounter or 10) + 1
return internal._zCounter
end
internal._nextZ = nextz


function internal._buildButton(parent, text, onclick, options)
options = options or {}
local config = internal._config
local height = options.height or rowheight(config)
local inline = options.inline == true or options.width ~= nil

local button2 = widgets.button({
Name = "Button",
Size = if options.width then UDim2.fromOffset(options.width, height) elseif inline then UDim2.fromOffset(0, height) else UDim2.new(1, 0, 0, height),
AutomaticSize = if inline and options.width == nil then Enum.AutomaticSize.X else Enum.AutomaticSize.None,
LayoutOrder = options.layoutOrder or 0,
Parent = parent,
})
local background, stroke = widgets.box(button2)
local padding = config.Pad + 2
widgets.UIPadding(button2, padding, padding, 0, 0)
local label2 = widgets.label({
Name = "Label",
Size = if inline and options.width == nil then UDim2.fromScale(0, 1) else UDim2.fromScale(1, 1),
AutomaticSize = if inline and options.width == nil then Enum.AutomaticSize.X else Enum.AutomaticSize.None,
Text = text,
TextTruncate = Enum.TextTruncate.AtEnd,
ZIndex = 1,
Parent = button2,
})

background.Position = UDim2.fromOffset(2 - padding, 2)
background.Size = UDim2.new(1, padding * 2 - 4, 1, -4)

widgets.pressable(nil, button2, function(pressed, hovered)
widgets.setBoxState(background, stroke, pressed, hovered)
end)
if onclick then
button2.MouseButton1Click:Connect(onclick)
end
if options.tooltip then
widgets.tooltip(nil, button2, function()
return options.tooltip
end)
end
return {
Instance = button2,
Label = label2,
set = function(newtext)
label2.Text = newtext
end,
}
end


function internal._buildPlusMinus(parent, kind, onclick, size)
local config = internal._config
size = size or rowheight(config)
local button2 = widgets.button({ Name = kind, Size = UDim2.fromOffset(size, size), Parent = parent })
local background, stroke = widgets.box(button2)
local pad = config.Pad + 2
local colorkey = if kind == "Plus" then "PlusColor" else "MinusColor"
local horizontal = widgets.frame({
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.fromScale(0.5, 0.5),
Size = UDim2.new(1, -pad * 2, 0, 3),
BackgroundTransparency = 0,
ZIndex = 1,
Parent = button2,
})
internal._theme(horizontal, { BackgroundColor3 = colorkey })
if kind == "Plus" then
local vertical = horizontal:Clone()
vertical.Size = UDim2.new(0, 3, 1, -pad * 2)
vertical.Parent = button2
internal._theme(vertical, { BackgroundColor3 = colorkey })
end
widgets.pressable(nil, button2, function(pressed, hovered)
widgets.setBoxState(background, stroke, pressed, hovered)
end)
if onclick then
button2.MouseButton1Click:Connect(onclick)
end
return button2
end


function internal._buildCheckbox(parent, ontoggle, size)
local config = internal._config
size = size or rowheight(config)
local box2 = widgets.button({ Name = "Checkbox", Size = UDim2.fromOffset(size, size), Parent = parent })
local background, stroke = widgets.box(box2)
local check = widgets.frame({
Name = "Check",
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.fromScale(0.5, 0.5),
Size = UDim2.fromOffset(0, 0),
BackgroundTransparency = 0,
ZIndex = 1,
Parent = box2,
})
internal._theme(check, { BackgroundColor3 = "CheckboxColor" })
widgets.pressable(nil, box2, function(pressed, hovered)
widgets.setBoxState(background, stroke, pressed, hovered)
end)
if ontoggle then
box2.MouseButton1Click:Connect(ontoggle)
end
local checksize = (size - 2) / 1.75
local current = nil
return {
Instance = box2,
update = function(checked)
if checked == current then
return
end
local target = if checked then UDim2.fromOffset(checksize, checksize) else UDim2.fromOffset(0, 0)
if current == nil then
check.Size = target
else
widgets.tween(check, 1 / 14, { Size = target }, Enum.EasingStyle.Linear)
end
current = checked
end,
}
end


function internal._buildTextBox(parent, options)
options = options or {}
local config = internal._config
local height = options.height or rowheight(config)
local holder = widgets.frame({
Name = "TextBox",
Size = options.size or UDim2.new(1, 0, 0, height),
LayoutOrder = options.layoutOrder or 0,
Parent = parent,
})
local background = widgets.box(holder)
local textbox = widgets.new("TextBox", {
Name = "Input",
Position = UDim2.fromOffset(config.Pad + 2, 0),
Size = UDim2.new(1, -(config.Pad + 2) * 2, 1, 0),
BackgroundTransparency = 1,
ClearTextOnFocus = false,
Text = options.text or "",
PlaceholderText = options.placeholder or "",
TextXAlignment = Enum.TextXAlignment.Left,
ClipsDescendants = true,
MultiLine = options.multiLine == true,
TextWrapped = options.multiLine == true,
TextEditable = options.editable ~= false,
ZIndex = 1,
Parent = holder,
})
if options.multiLine then
textbox.TextYAlignment = Enum.TextYAlignment.Top
textbox.Position = UDim2.fromOffset(config.Pad + 2, config.Pad + 2)
textbox.Size = UDim2.new(1, -(config.Pad + 2) * 2, 1, -(config.Pad + 2) * 2)
end
internal._theme(textbox, { Font = "TextFont", TextSize = "TextSize", TextColor3 = "TextColor", PlaceholderColor3 = "TextSecondaryColor" })
textbox.Focused:Connect(function()
background.BackgroundColor3 = internal._rootConfig.BackgroundHoveredColor
end)
textbox.FocusLost:Connect(function(enterpressed)
background.BackgroundColor3 = internal._rootConfig.BackgroundColor
if options.onSubmit then
options.onSubmit(textbox.Text, enterpressed)
end
end)
if options.onChanged then
textbox:GetPropertyChangedSignal("Text"):Connect(function()
options.onChanged(textbox.Text)
end)
end
return { Instance = holder, TextBox = textbox }
end


function internal._buildSlider(parent, options)
local config = internal._config
local height = options.height or rowheight(config)
local handlesize = config.TextSize
local track = widgets.button({
Name = "Slider",
Size = options.size or UDim2.new(1, 0, 0, height),
Position = options.position or UDim2.new(),
Parent = parent,
})
local bar2 = widgets.frame({
Name = "Bar",
AnchorPoint = Vector2.new(0, 0.5),
Position = UDim2.new(0, handlesize / 2, 0.5, 0),
Size = UDim2.new(1, -handlesize, 0, 3),
Parent = track,
})
local left2 = widgets.frame({ Name = "Left", Size = UDim2.fromScale(0, 1), BackgroundTransparency = 0, Parent = bar2 })
internal._theme(left2, { BackgroundColor3 = "SliderLeftColor" })
local right2 = widgets.frame({ Name = "Right", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, Parent = bar2 })
internal._theme(right2, { BackgroundColor3 = "SliderRightColor" })
local handle2 = widgets.frame({
Name = "Handle",
AnchorPoint = Vector2.new(0, 0.5),
Size = UDim2.fromOffset(handlesize, handlesize),
BackgroundTransparency = 0,
ZIndex = 2,
Parent = track,
})
internal._theme(handle2, { BackgroundColor3 = "SliderHandleColor" })
widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = handle2 })

local hovered, dragging = false, false
local function painthandle()
local c = internal._rootConfig
handle2.BackgroundColor3 = if dragging then c.SliderHandlePressedColor elseif hovered then c.SliderHandleHoveredColor else c.SliderHandleColor
end
track.MouseEnter:Connect(function()
hovered = true
painthandle()
end)
track.MouseLeave:Connect(function()
hovered = false
painthandle()
end)

local function setfraction(fraction)
fraction = math.clamp(fraction, 0, 1)
left2.Size = UDim2.fromScale(fraction, 1)
right2.Position = UDim2.fromScale(fraction, 0)
right2.Size = UDim2.fromScale(1 - fraction, 1)
handle2.Position = UDim2.new(fraction, -handlesize * fraction, 0.5, 0)
end

local function fractionat(pointer)
local scale = widgets.scale()
local start = track.AbsolutePosition.X + handlesize * scale / 2
local width = track.AbsoluteSize.X - handlesize * scale
if width <= 0 then
return 0
end
return math.clamp((pointer.X - start) / width, 0, 1)
end

track.InputBegan:Connect(function(input)
if not widgets.isClick(input) then
return
end
dragging = true
painthandle()
options.onFraction(fractionat(widgets.pointer(input)), false)
widgets.beginDrag(input, function(_delta, position)
options.onFraction(fractionat(position), false)
end, function()
dragging = false
painthandle()
options.onFraction(nil, true)
end)
end)

return { Instance = track, setFraction = setfraction }
end


function internal._buildSliderEdit(parent, options)
local config = internal._config
local height = rowheight(config)
local holder = widgets.frame({ Name = "SliderEdit", Size = options.size or UDim2.new(1, 0, 0, height), LayoutOrder = options.layoutOrder or 0, Parent = parent })
local editwidth = options.editWidth or 64

local current = options.value or 0
local function format(value)
return widgets.formatNumber(value, options.decimals)
end

local function round(value)
local increment = options.increment
if increment and increment > 0 then
value = math.round(value / increment) * increment
end
local decimals = options.decimals or 0
local power = 10 ^ decimals
return math.round(value * power) / power
end

local edit = internal._buildTextBox(holder, {
size = UDim2.new(0, editwidth, 1, 0),
text = format(current),
onSubmit = function(text)
local number = tonumber(text)
if number then
number = math.clamp(round(number), options.min or -math.huge, options.max or math.huge)
options.onChange(number)
end
end,
})
edit.TextBox.TextXAlignment = Enum.TextXAlignment.Center

local slider
if options.noSlider ~= true then
slider = internal._buildSlider(holder, {
position = UDim2.fromOffset(editwidth + 4, 0),
size = UDim2.new(1, -(editwidth + 4), 1, 0),
onFraction = function(fraction, released)
if fraction == nil then
if released and options.onRelease then
options.onRelease(current)
end
return
end
local slidermin = options.sliderMin or options.min or 0
local slidermax = options.sliderMax or options.max or 10
local value = round(slidermin + fraction * (slidermax - slidermin))
value = math.clamp(value, options.min or -math.huge, options.max or math.huge)
if value ~= current then
options.onChange(value)
end
end,
})
else
edit.Instance.Size = UDim2.fromScale(1, 1)
end

return {
Instance = holder,
TextBox = edit.TextBox,
update = function(value)
current = value
if not edit.TextBox:IsFocused() then
edit.TextBox.Text = format(value)
end
if slider then
local slidermin = options.sliderMin or options.min or 0
local slidermax = options.sliderMax or options.max or 10
local fraction = if slidermax == slidermin then 0 else (value - slidermin) / (slidermax - slidermin)
slider.setFraction(fraction)
end
end,
}
end


function internal._buildSeparator(parent, text, layoutorder)
local config = internal._config
local height = if text then config.TextSize + 2 else 6
local separator2 = widgets.frame({ Name = "Separator", Size = UDim2.new(1, 0, 0, height), LayoutOrder = layoutorder or 0, Parent = parent })

local function line(name, fromedge)
local line2 = widgets.frame({
Name = name,
AnchorPoint = Vector2.new(if fromedge == "Left" then 0 else 1, 0.5),
Position = UDim2.fromScale(if fromedge == "Left" then 0 else 1, 0.5),
Size = UDim2.new(0.5, 0, 0, 1),
BackgroundTransparency = 0,
Parent = separator2,
})
internal._theme(line2, { BackgroundColor3 = "SeparatorCenterColor" })
local edges = internal._rootConfig.SeparatorEdgesTransparency
widgets.new("UIGradient", {
Transparency = if fromedge == "Left" then NumberSequence.new(edges, 0) else NumberSequence.new(0, edges),
Parent = line2,
})
return line2
end
local leftline = line("Left", "Left")
local rightline = line("Right", "Right")

local label2 = widgets.label({
Name = "Text",
AnchorPoint = Vector2.new(0.5, 0),
Position = UDim2.fromScale(0.5, 0),
Size = UDim2.fromScale(0, 1),
AutomaticSize = Enum.AutomaticSize.X,
Text = text or "",
Visible = text ~= nil,
Parent = separator2,
})
internal._theme(label2, { TextColor3 = "SeparatorTextColor" })

local function set(newtext)
label2.Text = newtext or ""
label2.Visible = newtext ~= nil and newtext ~= ""
separator2.Size = UDim2.new(1, 0, 0, if label2.Visible then config.TextSize + 2 else 6)
local half = if label2.Visible then widgets.textWidth(newtext) / 2 + 4 else 0
leftline.Size = UDim2.new(0.5, -half, 0, 1)
rightline.Size = UDim2.new(0.5, -half, 0, 1)
end
set(text)
return { Instance = separator2, set = set }
end


function internal._buildSection(parent, title, expanded, ontoggle, layoutorder)
local config = internal._config
local section2 = widgets.frame({
Name = "Section",
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
LayoutOrder = layoutorder or 0,
Parent = parent,
})
widgets.UIListLayout(section2, Enum.FillDirection.Vertical, config.Spacing)

local headerheight = config.TextSize + 4
local header = widgets.button({ Name = "Header", Size = UDim2.new(1, 0, 0, headerheight), LayoutOrder = 1, Parent = section2 })
local separatorholder = widgets.frame({ Size = UDim2.new(1, -headerheight, 1, 0), Parent = header })
local separator = internal._buildSeparator(separatorholder, title)
separator.Instance.AnchorPoint = Vector2.new(0, 0.5)
separator.Instance.Position = UDim2.fromScale(0, 0.5)
local triangle = widgets.label({
Name = "Triangle",
AnchorPoint = Vector2.new(1, 0),
Position = UDim2.fromScale(1, 0),
Size = UDim2.new(0, headerheight, 1, 0),
Text = ">",
Parent = header,
})
triangle.Font = Enum.Font.GothamBold
triangle.TextSize = config.TextSize - 4
internal._themed[triangle].Font = nil
internal._themed[triangle].TextSize = nil

local content = widgets.frame({
Name = "Content",
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
LayoutOrder = 2,
Parent = section2,
})
widgets.UIListLayout(content, Enum.FillDirection.Vertical, config.Spacing)

local function setexpanded(value, animate)
content.Visible = value

local rotation = if value then 90 else 0
if animate then
widgets.tween(triangle, 1 / 14, { Rotation = rotation }, Enum.EasingStyle.Linear)
else
triangle.Rotation = rotation
end
end
setexpanded(expanded, false)
header.MouseButton1Click:Connect(function()
ontoggle()
end)

return { Instance = section2, Content = content, setExpanded = setexpanded, setTitle = separator.set }
end


function internal._buildQuad(parent, size)
local quad = widgets.frame({
Name = "Quad",
Size = UDim2.fromOffset(size, size),
BackgroundTransparency = 0,
Parent = parent,
})
local stroke = widgets.new("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = quad })
internal._theme(stroke, { Color = "OutlineColor" })
return quad
end


function internal._settingRow(widget, options)
options = options or {}
local config = widget.Config
local height = rowheight(config)
local inline = widget.parentWidget and widget.parentWidget.type == "SameLine"

local row2 = widgets.frame({
Name = widget.type,
Size = if inline then UDim2.fromOffset(0, height) else UDim2.new(1, 0, 0, height),
AutomaticSize = if inline then Enum.AutomaticSize.X else Enum.AutomaticSize.None,
})
local label2 = widgets.label({
Name = "Label",
Size = UDim2.new(0, 0, 1, 0),
TextXAlignment = Enum.TextXAlignment.Left,
TextTruncate = Enum.TextTruncate.AtEnd,
Parent = row2,
})
widgets.tooltip(widget, label2, function()
return widget.arguments.Tooltip
end)
local content = widgets.frame({ Name = "Content", Size = UDim2.new(1, 0, 1, 0), Parent = row2 })

local reset2
local resetwidth = 0
if options.reset ~= false then
resetwidth = if inline then height + 4 else 46
reset2 = widgets.button({
Name = "Reset",
AnchorPoint = Vector2.new(1, 0),
Position = UDim2.fromScale(1, 0),
Size = UDim2.fromOffset(resetwidth, height),
Parent = row2,
})
local background, stroke = widgets.box(reset2)
local icon = widgets.label({ Size = UDim2.fromScale(1, 1), Text = if inline then "R" else "Reset", ZIndex = 1, Parent = reset2 })
icon.TextSize = config.TextSize - 3
internal._themed[icon].TextSize = nil
icon.Font = Enum.Font.GothamBold
internal._themed[icon].Font = nil
widgets.pressable(widget, reset2, function(pressed, hovered)
widgets.setBoxState(background, stroke, pressed, hovered)
end)
widgets.tooltip(widget, reset2, function()
return "Reset"
end)
widgets.connect(widget, reset2.MouseButton1Click, function()
if options.onReset then
options.onReset()
else
for _, state in widget.state do
state:reset()
end
end
end)
end

if inline then
widgets.UIListLayout(row2, Enum.FillDirection.Horizontal, 4).VerticalAlignment = Enum.VerticalAlignment.Center
label2.AutomaticSize = Enum.AutomaticSize.X
if options.fill then


content.Size = UDim2.new(1, 0, 1, 0)
else
content.Size = UDim2.new(0, options.inlineWidth or height, 1, 0)
end
content.LayoutOrder = 2
if reset2 then
reset2.LayoutOrder = 3
end
end

local row = { Instance = row2, Label = label2, Content = content, Reset = reset2, inline = inline }

function row.setLabel(text)
label2.Text = text or ""
label2.Visible = text ~= nil and text ~= ""
widget._labelWidth = if label2.Visible then widgets.textWidth(text) + 10 else 0
if not inline then
internal._dirtyTables[widget.parentWidget] = true
end
end

function row.setLabelWidth(width)
if inline then
return
end
label2.Size = UDim2.new(0, width, 1, 0)
content.Position = UDim2.fromOffset(width, 0)
content.Size = UDim2.new(1, -(width + resetwidth), 1, 0)
end


local parentwidget = widget.parentWidget
parentwidget._labelRows = parentwidget._labelRows or {}
parentwidget._labelRows[widget.ID] = widget
widget._row = row
row.setLabelWidth(0)
return row
end

table.insert(internal._postCycleCallbacks, function()
if next(internal._dirtyTables) == nil then
return
end
for parentwidget in internal._dirtyTables do
local rows = parentwidget._labelRows
if rows then
local width = 0
for id2, child in rows do
if child.lastCycleTick == -1 then
rows[id2] = nil
else
width = math.max(width, child._labelWidth or 0)
end
end
for _, child in rows do
child._row.setLabelWidth(width)
end
end
end
table.clear(internal._dirtyTables)
end)

function internal._discardRow(widget)
local parentwidget = widget.parentWidget
if parentwidget and parentwidget._labelRows then
parentwidget._labelRows[widget.ID] = nil
internal._dirtyTables[parentwidget] = true
end
widget.Instance:Destroy()
end


local events = {}
internal._EVENTS = events

function events.tick(field)
return {
Init = function() end,
Get = function(widget)
return widget[field] == internal._cycleTick
end,
}
end

function events.hover(getinstance)
return {
Init = function(widget)
widget.isHoveredEvent = false
task.defer(function()
local instance = getinstance(widget)
if instance == nil or widget.lastCycleTick == -1 then
return
end
widgets.connect(widget, instance.MouseEnter, function()
widget.isHoveredEvent = true
end)
widgets.connect(widget, instance.MouseLeave, function()
widget.isHoveredEvent = false
end)
end)
end,
Get = function(widget)
return widget.isHoveredEvent
end,
}
end

local function markchanged(widget, field)
widget[field] = internal._cycleTick + 1
end
internal._markChanged = markchanged







local function settingconfigpaths(statename)
return function(widget)
local scope = internal._scopeOf(widget)
local text = widget.arguments.Text
if scope == nil or text == nil then
return nil
end
return { [statename] = scope .. "." .. text }
end
end

--[=[
@class Text
A text label. Supports rich text.

```lua
Meteor.Text({"Hello, World"})
Meteor.Text({"Secondary text", "Secondary"}) -- uses the theme's secondary text colour
Meteor.Text({"Custom colour", Color3.fromRGB(255, 0, 0)})
```

hasChildren = false
hasState = false
Arguments = {
Text: string,
Color: (Color3 | "Secondary")?,
Title: boolean? -- uses the title font size
}
Events = { hovered: () -> boolean }
]=]
internal.WidgetConstructor("Text", {
hasState = false,
hasChildren = false,
Args = { Text = 1, Color = 2, Title = 3 },
Events = {
hovered = events.hover(function(widget)
return widget.Instance
end),
},
Generate = function(widget)
local inline = widget.parentWidget.type == "SameLine"
local text2 = widgets.label({
Name = "Text",
Size = if inline then UDim2.fromOffset(0, rowheight(widget.Config)) else UDim2.new(1, 0, 0, 0),
AutomaticSize = if inline then Enum.AutomaticSize.X else Enum.AutomaticSize.Y,
TextWrapped = not inline,
RichText = true,
TextXAlignment = Enum.TextXAlignment.Left,
})
return text2
end,
Update = function(widget)
local text2 = widget.Instance
local arguments = widget.arguments
text2.Text = if arguments.Text == nil then "" else tostring(arguments.Text)
local entry = internal._themed[text2]
if typeof(arguments.Color) == "Color3" then
entry.TextColor3 = nil
text2.TextColor3 = arguments.Color
else
internal._theme(text2, { TextColor3 = if arguments.Color == "Secondary" then "TextSecondaryColor" else "TextColor" })
end
local title = arguments.Title == true
internal._theme(text2, { TextSize = if title then "TitleTextSize" else "TextSize", Font = if title then "TitleFont" else "TextFont" })
end,
})

--[=[
@class Separator
A horizontal separator, optionally with text in the middle (WMeteorHorizontalSeparator).

Arguments = { Text: string? }
]=]
internal.WidgetConstructor("Separator", {
hasState = false,
hasChildren = false,
Args = { Text = 1 },
Generate = function(widget)
local separator = internal._buildSeparator(nil, widget.arguments.Text)
widget._separator = separator
return separator.Instance
end,
Update = function(widget)
widget._separator.set(widget.arguments.Text)
end,
})

--[=[
@class Button
A Meteor button. When `ConfirmText` is given the button behaves like WMeteorConfirmedButton: the first click
changes the text, the second click fires `clicked()`.

```lua
if Meteor.Button({"Save"}).clicked() then
print("saved")
end
```

Arguments = { Text: string, ConfirmText: string?, Width: number?, Tooltip: string? }
Events = { clicked: () -> boolean, rightClicked: () -> boolean, hovered: () -> boolean }
]=]
internal.WidgetConstructor("Button", {
hasState = false,
hasChildren = false,
Args = { Text = 1, ConfirmText = 2, Width = 3, Tooltip = 4 },
Events = {
clicked = events.tick("lastClickedTick"),
rightClicked = events.tick("lastRightClickedTick"),
hovered = events.hover(function(widget)
return widget.Instance
end),
},
Generate = function(widget)
local arguments = widget.arguments
local inline = widget.parentWidget.type == "SameLine"
local button = internal._buildButton(nil, arguments.Text or "", nil, {
inline = inline,
width = arguments.Width,
})
widget._button = button
widget._confirming = false
widgets.connect(widget, button.Instance.MouseButton1Click, function()
local confirmtext = widget.arguments.ConfirmText
if confirmtext and not widget._confirming then
widget._confirming = true
button.set(confirmtext)
return
end
widget._confirming = false
button.set(widget.arguments.Text or "")
markchanged(widget, "lastClickedTick")
end)
widgets.connect(widget, button.Instance.MouseButton2Click, function()
markchanged(widget, "lastRightClickedTick")
end)
widgets.connect(widget, button.Instance.MouseLeave, function()
if widget._confirming then
widget._confirming = false
button.set(widget.arguments.Text or "")
end
end)
widgets.tooltip(widget, button.Instance, function()
return widget.arguments.Tooltip
end)
return button.Instance
end,
Update = function(widget)
local arguments = widget.arguments
if not widget._confirming then
widget._button.set(arguments.Text or "")
end
if arguments.Width then
widget.Instance.Size = UDim2.fromOffset(arguments.Width, widget.Instance.Size.Y.Offset)
widget.Instance.AutomaticSize = Enum.AutomaticSize.None
end
end,
})

local function plusminusclass(kind)
return {
hasState = false,
hasChildren = false,
Args = { Tooltip = 1, Confirm = 2 },
Events = {
clicked = events.tick("lastClickedTick"),
},
Generate = function(widget)
local button2 = internal._buildPlusMinus(nil, kind)
widgets.connect(widget, button2.MouseButton1Click, function()

if widget.arguments.Confirm and not widget._confirming then
widget._confirming = true
button2.BackgroundTransparency = 0
button2.BackgroundColor3 = internal._rootConfig.MinusColor
return
end
widget._confirming = false
button2.BackgroundTransparency = 1
markchanged(widget, "lastClickedTick")
end)
widgets.connect(widget, button2.MouseLeave, function()
widget._confirming = false
button2.BackgroundTransparency = 1
end)
widgets.tooltip(widget, button2, function()
return widget.arguments.Tooltip
end)
return button2
end,
}
end

--[=[
@class Plus
The green "+" button (WMeteorPlus).
Events = { clicked: () -> boolean }
]=]
internal.WidgetConstructor("Plus", plusminusclass("Plus"))

--[=[
@class Minus
The red "-" button (WMeteorMinus). Pass `{nil, true}` for the confirmed variant.
Events = { clicked: () -> boolean }
]=]
internal.WidgetConstructor("Minus", plusminusclass("Minus"))

--[=[
@class SameLine
Places its children horizontally (WHorizontalList).

```lua
Meteor.SameLine()
Meteor.Button({"Save"})
Meteor.Button({"Load"})
Meteor.End()
```

hasChildren = true
Arguments = { Spacing: number?, Alignment: ("Left" | "Center" | "Right" | "SpaceBetween")? }
]=]
internal.WidgetConstructor("SameLine", {
hasState = false,
hasChildren = true,
Args = { Spacing = 1, Alignment = 2 },
Generate = function(widget)
local nested = widget.parentWidget.type == "SameLine"
local sameline = widgets.frame({
Name = "SameLine",
Size = if nested then UDim2.fromOffset(0, 0) else UDim2.new(1, 0, 0, 0),
AutomaticSize = if nested then Enum.AutomaticSize.XY else Enum.AutomaticSize.Y,
})
local layout = widgets.UIListLayout(sameline, Enum.FillDirection.Horizontal, widget.Config.Spacing)
layout.VerticalAlignment = Enum.VerticalAlignment.Center
widget._layout = layout
return sameline
end,
Update = function(widget)
local arguments = widget.arguments
local layout = widget._layout
layout.Padding = UDim.new(0, arguments.Spacing or 4)
local alignment = arguments.Alignment or "Left"
if alignment == "SpaceBetween" then

layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
pcall(function()
(layout :: any).HorizontalFlex = Enum.UIFlexAlignment.SpaceBetween
end)
else
layout.HorizontalAlignment = Enum.HorizontalAlignment[alignment]
end
end,
ChildAdded = function(widget)
return widget.Instance
end,
})

--[=[
@class Group
A collapsible section with a separator header (WMeteorSection). Meteor puts every setting group of a module
inside one of these.

```lua
Meteor.Group({"General"})
Meteor.Checkbox({"Rotate"})
Meteor.End()
```

hasChildren = true
hasState = true
Arguments = { Text: string, DefaultCollapsed: boolean? }
State = { isOpened: State<boolean>? }
Events = { opened: () -> boolean, closed: () -> boolean }
]=]
internal.WidgetConstructor("Group", {
hasState = true,
hasChildren = true,
Args = { Text = 1, DefaultCollapsed = 2 },
Events = {
opened = events.tick("lastOpenedTick"),
closed = events.tick("lastClosedTick"),
},
Generate = function(widget)
local section = internal._buildSection(nil, widget.arguments.Text or "", true, function()
local state = widget.state.isOpened
state:set(not state.value)
end)
widget._section = section
return section.Instance
end,
Update = function(widget)
widget._section.setTitle(widget.arguments.Text or "")
end,
GenerateState = function(widget)
internal._defaultStates(widget, { isOpened = widget.arguments.DefaultCollapsed ~= true })
end,
UpdateState = function(widget)
local opened = widget.state.isOpened.value
if widget._lastOpened ~= nil and widget._lastOpened ~= opened then
markchanged(widget, if opened then "lastOpenedTick" else "lastClosedTick")
end
widget._section.setExpanded(opened, widget._lastOpened ~= nil)
widget._lastOpened = opened
end,
ChildAdded = function(widget)
return widget._section.Content
end,
ConfigPaths = function(widget)
local scope = internal._scopeOf(widget)
if scope == nil or widget.arguments.Text == nil then
return nil
end
return { isOpened = scope .. ".@Group." .. widget.arguments.Text }
end,
})

--[=[
@class Checkbox
A setting row with a checkbox (BoolSetting).

```lua
local rotate = Meteor.Checkbox({"Rotate", "Faces the target."}, {isChecked = Meteor.State(true)})
if rotate.checked() then ... end
```

hasState = true
Arguments = { Text: string?, Tooltip: string? }
State = { isChecked: State<boolean>? }
Events = { checked: () -> boolean, unchecked: () -> boolean, toggled: () -> boolean }
]=]
internal.WidgetConstructor("Checkbox", {
hasState = true,
hasChildren = false,
Args = { Text = 1, Tooltip = 2 },
Events = {
checked = events.tick("lastCheckedTick"),
unchecked = events.tick("lastUncheckedTick"),
toggled = events.tick("lastToggledTick"),
},
Generate = function(widget)
local row = internal._settingRow(widget)
widget._checkbox = internal._buildCheckbox(row.Content, function()
local state = widget.state.isChecked
state:set(not state.value)
end)
return row.Instance
end,
Update = function(widget)
widget._row.setLabel(widget.arguments.Text)
end,
GenerateState = function(widget)
internal._defaultStates(widget, { isChecked = false })
end,
UpdateState = function(widget)
local checked = widget.state.isChecked.value == true
if widget._lastChecked ~= nil and widget._lastChecked ~= checked then
markchanged(widget, if checked then "lastCheckedTick" else "lastUncheckedTick")
markchanged(widget, "lastToggledTick")
end
widget._lastChecked = checked
widget._checkbox.update(checked)
end,
Discard = internal._discardRow,
ConfigPaths = settingconfigpaths("isChecked"),
})

--[=[
@class Slider
A setting row with a number box and a slider (DoubleSetting / IntSetting, WDoubleEdit).

```lua
Meteor.Slider({"Range", 0.1, 0, nil, 1, nil, 0, 6}, {number = Meteor.State(4.5)})
```

hasState = true
Arguments = {
Text: string?,
Increment: number? = 0, -- 0 means no snapping
Min: number?, -- hard minimum (default no limit)
Max: number?, -- hard maximum (default no limit)
Decimals: number? = 0 for whole numbers, 3 otherwise,
Tooltip: string?,
SliderMin: number?, -- slider range, defaults to Min / 0
SliderMax: number?, -- slider range, defaults to Max / 10
NoSlider: boolean?,
}
State = { number: State<number>? }
Events = { numberChanged: () -> boolean, released: () -> boolean }
]=]
local sliderclass = {
hasState = true,
hasChildren = false,
Args = { Text = 1, Increment = 2, Min = 3, Max = 4, Decimals = 5, Tooltip = 6, SliderMin = 7, SliderMax = 8, NoSlider = 9 },
Events = {
numberChanged = events.tick("lastNumberChangedTick"),
released = events.tick("lastReleasedTick"),
},
Generate = function(widget)
local row = internal._settingRow(widget, { inlineWidth = 180 })
widget._rowContent = row.Content
return row.Instance
end,
Update = function(widget)
local arguments = widget.arguments
widget._row.setLabel(arguments.Text)
if widget._edit then
widget._edit.Instance:Destroy()
end
local decimals = arguments.Decimals
if decimals == nil then
local increment = arguments.Increment
decimals = if increment and increment > 0 and increment % 1 == 0 then 0 else 3
end
widget._edit = internal._buildSliderEdit(widget._rowContent, {
size = UDim2.fromScale(1, 1),
min = arguments.Min,
max = arguments.Max,
sliderMin = arguments.SliderMin,
sliderMax = arguments.SliderMax,
increment = arguments.Increment,
decimals = decimals,
noSlider = arguments.NoSlider,
onChange = function(value)
widget.state.number:set(value)
end,
onRelease = function()
markchanged(widget, "lastReleasedTick")
end,
})
if widget.state and widget.state.number then
widget._edit.update(widget.state.number.value)
end
end,
GenerateState = function(widget)
local arguments = widget.arguments
internal._defaultStates(widget, { number = arguments.Min or arguments.SliderMin or 0 })
end,
UpdateState = function(widget)
local value = widget.state.number.value
if widget._lastNumber ~= nil and widget._lastNumber ~= value then
markchanged(widget, "lastNumberChangedTick")
end
widget._lastNumber = value
if widget._edit then
widget._edit.update(value)
end
end,
Discard = internal._discardRow,
ConfigPaths = settingconfigpaths("number"),
}
internal.WidgetConstructor("Slider", sliderclass)

--[=[
@class InputText
A setting row with a text box (StringSetting).

hasState = true
Arguments = { Text: string?, Placeholder: string?, Tooltip: string?, Wide: boolean? }
State = { text: State<string>? }
Events = { textChanged: () -> boolean }
]=]
internal.WidgetConstructor("InputText", {
hasState = true,
hasChildren = false,
Args = { Text = 1, Placeholder = 2, Tooltip = 3 },
Events = {
textChanged = events.tick("lastTextChangedTick"),
},
Generate = function(widget)
local row = internal._settingRow(widget, { inlineWidth = 150 })
local box = internal._buildTextBox(row.Content, {
size = UDim2.fromScale(1, 1),
onSubmit = function(text)
widget.state.text:set(text)
end,
})
widget._textBox = box.TextBox
return row.Instance
end,
Update = function(widget)
widget._row.setLabel(widget.arguments.Text)
widget._textBox.PlaceholderText = widget.arguments.Placeholder or ""
end,
GenerateState = function(widget)
internal._defaultStates(widget, { text = "" })
end,
UpdateState = function(widget)
local text = tostring(widget.state.text.value or "")
if widget._lastText ~= nil and widget._lastText ~= text then
markchanged(widget, "lastTextChangedTick")
end
widget._lastText = text
if widget._textBox.Text ~= text then
widget._textBox.Text = text
end
end,
Discard = internal._discardRow,
ConfigPaths = settingconfigpaths("text"),
})

--[=[
@class Dropdown
A setting row with a dropdown (EnumSetting / WMeteorDropdown).

```lua
Meteor.Dropdown({"Mode", {"Vanilla", "Strafe"}}, {value = Meteor.State("Vanilla")})
```

hasState = true
Arguments = { Text: string?, Options: {string}, Tooltip: string? }
State = { value: State<string>? }
Events = { valueChanged: () -> boolean }
]=]
internal.WidgetConstructor("Dropdown", {
hasState = true,
hasChildren = false,
Args = { Text = 1, Options = 2, Tooltip = 3 },
Events = {
valueChanged = events.tick("lastValueChangedTick"),
},
Generate = function(widget)
local config = widget.Config

local labelled = widget.arguments.Text ~= nil and widget.arguments.Text ~= ""
local row = internal._settingRow(widget, { inlineWidth = 140, fill = labelled, reset = false })
local button2 = widgets.button({ Name = "Dropdown", Size = UDim2.fromScale(0, 1), Parent = row.Content })
if labelled then


row.Label.Size = UDim2.new(1, 0, 1, 0)
button2.Size = UDim2.new(1, 0, 1, 0)
end
local background, stroke = widgets.box(button2)
local value3 = widgets.label({
Name = "Value",
Size = UDim2.new(1, -rowheight(config), 1, 0),
Position = UDim2.fromOffset(config.Pad, 0),
TextTruncate = Enum.TextTruncate.AtEnd,
ZIndex = 1,
Parent = button2,
})
local triangle = widgets.label({
AnchorPoint = Vector2.new(1, 0),
Position = UDim2.new(1, -config.Pad, 0, 0),
Size = UDim2.new(0, config.TextSize, 1, 0),
Text = ">",
ZIndex = 1,
Parent = button2,
})
triangle.Font = Enum.Font.GothamBold
triangle.TextSize = config.TextSize - 4
internal._themed[triangle].Font = nil
internal._themed[triangle].TextSize = nil
widgets.pressable(widget, button2, function(pressed, hovered)
widgets.setBoxState(background, stroke, pressed or widget._expanded, hovered)
end)
widgets.connect(widget, button2.MouseButton1Click, function()
internal._openDropdown(widget, button2)
end)
widget._valueLabel = value3
widget._dropdownButton = button2
return row.Instance
end,
Update = function(widget)
local arguments = widget.arguments
widget._row.setLabel(arguments.Text)
local config = widget.Config
local widest = 0
for _, option in arguments.Options or {} do
widest = math.max(widest, widgets.textWidth(tostring(option)))
end

local width = config.Pad + widest + config.Pad + config.TextSize + config.Pad + 4
widget._dropdownButton.Size = UDim2.new(0, width, 1, 0)
if widget._row.inline then
widget._row.Content.Size = UDim2.new(0, width, 1, 0)
end
end,
GenerateState = function(widget)
local options = widget.arguments.Options or {}
internal._defaultStates(widget, { value = options[1] or "" })
end,
UpdateState = function(widget)
local value = widget.state.value.value
if widget._lastValue ~= nil and widget._lastValue ~= value then
markchanged(widget, "lastValueChangedTick")
end
widget._lastValue = value
widget._valueLabel.Text = tostring(value)
end,
Discard = function(widget)
if widget._expanded then
internal._closePopup()
end
internal._discardRow(widget)
end,
ConfigPaths = settingconfigpaths("value"),
})

function internal._openDropdown(widget, button2)
local config = internal._rootConfig
local scale = widgets.scale()
local position = widgets.toLocal(button2.AbsolutePosition + Vector2.new(0, button2.AbsoluteSize.Y))
local width = button2.AbsoluteSize.X / scale
local height = rowheight(config)

local root2 = widgets.frame({
Name = "DropdownRoot",
Position = UDim2.fromOffset(position.X, position.Y),
Size = UDim2.fromOffset(width, 0),
AutomaticSize = Enum.AutomaticSize.Y,
BackgroundTransparency = 0,
ClipsDescendants = true,
})
internal._theme(root2, { BackgroundColor3 = "OutlineColor" })
widgets.UIPadding(root2, 2, 2, 0, 2)
widgets.UIListLayout(root2, Enum.FillDirection.Vertical, 0)


local backgroundtransparency = 1 - math.min(1, (1 - config.BackgroundTransparency) * 1.5)
for index, option in widget.arguments.Options or {} do
local value3 = widgets.button({
Name = "Value",
Size = UDim2.new(1, 0, 0, height),
BackgroundTransparency = backgroundtransparency,
BackgroundColor3 = config.BackgroundColor,
LayoutOrder = index,
Parent = root2,
})
local label = widgets.label({ Size = UDim2.fromScale(1, 1), Text = tostring(option), Parent = value3 })
if option == widget.state.value.value then
internal._theme(label, { TextColor3 = "AccentColor" })
end
widgets.pressable(nil, value3, function(pressed, hovered)
value3.BackgroundColor3 = if pressed then config.BackgroundPressedColor elseif hovered then config.BackgroundHoveredColor else config.BackgroundColor
end)
value3.MouseButton1Click:Connect(function()
widget.state.value:set(option)
internal._closePopup()
end)
end


local guiheight = internal._layers.Gui.AbsoluteSize.Y / scale
local listheight = #(widget.arguments.Options or {}) * height + 2
if position.Y + listheight > guiheight then
root2.Position = UDim2.fromOffset(position.X, math.max(0, position.Y - button2.AbsoluteSize.Y / scale - listheight))
end

widget._expanded = true
internal._openPopup(root2, function()
widget._expanded = false
end)
end

--[=[
@class Keybind
A setting row with a keybind button (KeybindSetting / WKeybind). Click it, then press a key.
Backspace, Delete or Escape clear the bind.

hasState = true
Arguments = { Text: string?, Tooltip: string? }
State = { key: State<Enum.KeyCode | Enum.UserInputType>? } -- Enum.KeyCode.Unknown means "None"
Events = { keyChanged: () -> boolean }
]=]
internal.WidgetConstructor("Keybind", {
hasState = true,
hasChildren = false,
Args = { Text = 1, Tooltip = 2 },
Events = {
keyChanged = events.tick("lastKeyChangedTick"),
},
Generate = function(widget)
local row = internal._settingRow(widget, { inlineWidth = 120 })
local button = internal._buildButton(row.Content, "None", function()
widget._listening = true
widget._button.set("...")
internal._captureKey = function(key)
widget._listening = false
if key == Enum.KeyCode.Backspace or key == Enum.KeyCode.Delete or key == Enum.KeyCode.Escape then
key = Enum.KeyCode.Unknown
end
if widget.lastCycleTick ~= -1 then
widget.state.key:set(key)
widget._button.set(widgets.keyName(widget.state.key.value))
end
end
end)
button.Instance.Size = UDim2.fromScale(1, 1)
widget._button = button
return row.Instance
end,
Update = function(widget)
widget._row.setLabel(widget.arguments.Text)
end,
GenerateState = function(widget)
internal._defaultStates(widget, { key = Enum.KeyCode.Unknown })
end,
UpdateState = function(widget)
local key = widget.state.key.value
if widget._lastKey ~= nil and widget._lastKey ~= key then
markchanged(widget, "lastKeyChangedTick")
end
widget._lastKey = key
if not widget._listening then
widget._button.set(widgets.keyName(key))
end
end,
Discard = function(widget)
if widget._listening then
internal._captureKey = nil
end
internal._discardRow(widget)
end,
ConfigPaths = settingconfigpaths("key"),
})








internal._rainbowPairs = setmetatable({}, { __mode = "k" })

table.insert(internal._postCycleCallbacks, function()
local speed = internal._rootConfig.RainbowSpeed or 0.5
local dt = internal._deltaTime
for colorstate, rainbowstate in internal._rainbowPairs do
if rainbowstate.value == true then
local h, s, v = colorstate.value:ToHSV()
if s < 0.05 then
s = 1
end
if v < 0.05 then
v = 1
end
h = (h + dt * speed * 0.25) % 1
colorstate:set(Color3.fromHSV(h, s, v))
end
end
end)

local hue_sequence = ColorSequence.new({
ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
ColorSequenceKeypoint.new(1 / 6, Color3.fromRGB(255, 255, 0)),
ColorSequenceKeypoint.new(2 / 6, Color3.fromRGB(0, 255, 0)),
ColorSequenceKeypoint.new(3 / 6, Color3.fromRGB(0, 255, 255)),
ColorSequenceKeypoint.new(4 / 6, Color3.fromRGB(0, 0, 255)),
ColorSequenceKeypoint.new(5 / 6, Color3.fromRGB(255, 0, 255)),
ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
})


local function screenline(parent, labeltext, labelwidth, layoutorder)
local config = internal._config
local line2 = widgets.frame({ Name = labeltext, Size = UDim2.new(1, 0, 0, rowheight(config)), LayoutOrder = layoutorder or 0, Parent = parent })
widgets.label({ Size = UDim2.new(0, labelwidth, 1, 0), Text = labeltext, TextXAlignment = Enum.TextXAlignment.Left, Parent = line2 })
local content = widgets.frame({ Position = UDim2.fromOffset(labelwidth, 0), Size = UDim2.new(1, -labelwidth, 1, 0), Parent = line2 })
return line2, content
end
internal._screenLine = screenline




function internal._openColorScreen(title, colorstate, transparencystate, rainbowstate, usealpha)
local config = internal._rootConfig
local height = rowheight(config)
local parts = internal._windowFrame(title, 380, { Triangle = false, MaxHeight = internal._maxWindowHeight(40) })
local body2 = parts.Body

local h, s, v = colorstate.value:ToHSV()
local refreshing = false
local controls = {}

local display = internal._buildQuad(body2, height)
display.Size = UDim2.new(1, 0, 0, height)
display.LayoutOrder = 1


local brightness = widgets.button({ Name = "Brightness", Size = UDim2.new(1, 0, 0, 110), BackgroundTransparency = 0, LayoutOrder = 2, Parent = body2 })
local white = widgets.frame({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1), Parent = brightness })
widgets.new("UIGradient", { Transparency = NumberSequence.new(0, 1), Parent = white })
local black = widgets.frame({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 2, Parent = brightness })
widgets.new("UIGradient", { Transparency = NumberSequence.new(1, 0), Rotation = 90, Parent = black })
local cursor = widgets.frame({
AnchorPoint = Vector2.new(0.5, 0.5),
Size = UDim2.fromOffset(8, 8),
BackgroundTransparency = 1,
ZIndex = 3,
Parent = brightness,
})
widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = cursor })
widgets.new("UIStroke", { Thickness = 2, Color = Color3.new(1, 1, 1), Parent = cursor })


local hue = widgets.button({ Name = "Hue", Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = 3, Parent = body2 })
widgets.new("UIGradient", { Color = hue_sequence, Parent = hue })
local huecursor = widgets.frame({
AnchorPoint = Vector2.new(0.5, 0.5),
Size = UDim2.new(0, 3, 1, 4),
BackgroundTransparency = 0,
BackgroundColor3 = Color3.new(1, 1, 1),
ZIndex = 2,
Parent = hue,
})
widgets.new("UIStroke", { Thickness = 1, Color = Color3.new(0, 0, 0), Parent = huecursor })

local function refresh()
local color = colorstate.value

if Color3.fromHSV(h, s, v) ~= color then
local nh, ns, nv = color:ToHSV()
if nv > 0.001 then
s = ns
if ns > 0.001 then
h = nh
end
end
v = nv
end
local transparency = if transparencystate then transparencystate.value else 0
display.BackgroundColor3 = color
display.BackgroundTransparency = transparency
brightness.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
cursor.Position = UDim2.fromScale(s, 1 - v)
huecursor.Position = UDim2.fromScale(h, 0.5)
refreshing = true
controls.R.update(math.round(color.R * 255))
controls.G.update(math.round(color.G * 255))
controls.B.update(math.round(color.B * 255))
if controls.A then
controls.A.update(math.round((1 - transparency) * 255))
end
if not controls.Hex.TextBox:IsFocused() then
controls.Hex.TextBox.Text = widgets.colorToHex(color)
end
if controls.Rainbow then
controls.Rainbow.update(rainbowstate.value == true)
end
refreshing = false
end

local function sethsv()
colorstate:set(Color3.fromHSV(h, s, v))
refresh()
end

local function dragarea(area, onpointer)
area.InputBegan:Connect(function(input)
if not widgets.isClick(input) then
return
end
onpointer(widgets.pointer(input))
widgets.beginDrag(input, function(_delta, position)
onpointer(position)
end)
end)
end
dragarea(brightness, function(pointer)
local relative = (pointer - brightness.AbsolutePosition) / brightness.AbsoluteSize
s = math.clamp(relative.X, 0, 1)
v = 1 - math.clamp(relative.Y, 0, 1)
sethsv()
end)
dragarea(hue, function(pointer)
h = math.clamp((pointer.X - hue.AbsolutePosition.X) / hue.AbsoluteSize.X, 0, 0.999)
sethsv()
end)


local channels = { "R", "G", "B" }
if usealpha and transparencystate then
table.insert(channels, "A")
end
for index, channel in channels do
local _, content = screenline(body2, channel .. ":", 28, 3 + index)
controls[channel] = internal._buildSliderEdit(content, {
size = UDim2.fromScale(1, 1),
min = 0,
max = 255,
increment = 1,
decimals = 0,
onChange = function(value)
if refreshing then
return
end
if channel == "A" then
transparencystate:set(1 - value / 255)
else
local color = colorstate.value
local r, g, b = math.round(color.R * 255), math.round(color.G * 255), math.round(color.B * 255)
if channel == "R" then
r = value
elseif channel == "G" then
g = value
else
b = value
end
colorstate:set(Color3.fromRGB(r, g, b))
end
refresh()
end,
})
end

local _, hexcontent = screenline(body2, "Hex:", 48, 8)
controls.Hex = internal._buildTextBox(hexcontent, {
size = UDim2.fromScale(1, 1),
onSubmit = function(text)
local ok, color = pcall(Color3.fromHex, text)
if ok and color then
colorstate:set(color)
end
refresh()
end,
})

if rainbowstate then
local rainbowline = widgets.frame({ Name = "Rainbow", Size = UDim2.new(1, 0, 0, height), LayoutOrder = 9, Parent = body2 })
widgets.label({ Size = UDim2.new(1, -height, 1, 0), Text = "Rainbow: ", TextXAlignment = Enum.TextXAlignment.Left, Parent = rainbowline })
controls.Rainbow = internal._buildCheckbox(rainbowline, function()
rainbowstate:set(not rainbowstate.value)
refresh()
end)
controls.Rainbow.Instance.AnchorPoint = Vector2.new(1, 0)
controls.Rainbow.Instance.Position = UDim2.fromScale(1, 0)
end

local bottom2 = widgets.frame({ Name = "Bottom", Size = UDim2.new(1, 0, 0, height), LayoutOrder = 10, Parent = body2 })
local back = internal._buildButton(bottom2, "Back", function()
internal._popScreen()
end)
back.Instance.Size = UDim2.new(1, -(height + 4), 1, 0)
local reset = internal._buildButton(bottom2, "Reset", function()
colorstate:reset()
if transparencystate then
transparencystate:reset()
end
if rainbowstate then
rainbowstate:reset()
end
refresh()
end, { width = height, tooltip = "Reset" })
reset.Instance.AnchorPoint = Vector2.new(1, 0)
reset.Instance.Position = UDim2.fromScale(1, 0)
reset.Label.Font = Enum.Font.GothamBold
internal._themed[reset.Label].Font = nil

refresh()
local disconnects = {
colorstate:onChange(refresh),
}
if transparencystate then
table.insert(disconnects, transparencystate:onChange(refresh))
end
internal._pushScreen(parts.Window, function()
for _, disconnect in disconnects do
disconnect()
end
parts.Window:Destroy()
end)
end

--[=[
@class ColorPicker
A setting row with a colour quad and an edit button which opens Meteor's colour screen (ColorSetting).

```lua
Meteor.ColorPicker({"Players Color", true}, {color = Meteor.State(Color3.new(1, 1, 1)), transparency = Meteor.State(0)})
```

hasState = true
Arguments = { Text: string?, UseAlpha: boolean?, Tooltip: string? }
State = { color: State<Color3>?, transparency: State<number>?, rainbow: State<boolean>? }
Events = { colorChanged: () -> boolean }
]=]
internal.WidgetConstructor("ColorPicker", {
hasState = true,
hasChildren = false,
Args = { Text = 1, UseAlpha = 2, Tooltip = 3 },
Events = {
colorChanged = events.tick("lastColorChangedTick"),
},
Generate = function(widget)
local config = widget.Config
local height = rowheight(config)
local row = internal._settingRow(widget, { inlineWidth = height * 2 + 6 })
local layout = widgets.UIListLayout(row.Content, Enum.FillDirection.Horizontal, 4)
layout.VerticalAlignment = Enum.VerticalAlignment.Center
widget._quad = internal._buildQuad(row.Content, height - 6)
local edit = internal._buildButton(row.Content, "Edit", function()
local state = widget.state
internal._openColorScreen(widget.arguments.Text or "Color", state.color, state.transparency, state.rainbow, widget.arguments.UseAlpha == true)
end, { width = 38, tooltip = "Edit" })
edit.Label.Font = Enum.Font.GothamBold
internal._themed[edit.Label].Font = nil
edit.Instance.LayoutOrder = 2
return row.Instance
end,
Update = function(widget)
widget._row.setLabel(widget.arguments.Text)
end,
GenerateState = function(widget)
internal._defaultStates(widget, { color = Color3.new(1, 1, 1), transparency = 0, rainbow = false })
internal._rainbowPairs[widget.state.color] = widget.state.rainbow
end,
UpdateState = function(widget)
local color = widget.state.color.value
if widget._lastColor ~= nil and widget._lastColor ~= color then
markchanged(widget, "lastColorChangedTick")
end
widget._lastColor = color
widget._quad.BackgroundColor3 = color
widget._quad.BackgroundTransparency = if widget.arguments.UseAlpha then widget.state.transparency.value else 0
end,
Discard = internal._discardRow,
ConfigPaths = function(widget)
local scope = internal._scopeOf(widget)
local text = widget.arguments.Text
if scope == nil or text == nil then
return nil
end
local path = scope .. "." .. text
return { color = path, transparency = path .. ".@Alpha", rainbow = path .. ".@Rainbow" }
end,
})




function internal._openListScreen(title, options, selectedstate)
local config = internal._rootConfig
local height = rowheight(config)
local parts = internal._windowFrame(title, 560, { Triangle = false, MaxHeight = internal._maxWindowHeight(40) })
local body2 = parts.Body
local filter = ""

local filterbox = internal._buildTextBox(body2, { placeholder = "Search...", layoutOrder = 1 })

local columns = widgets.frame({ Name = "Columns", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = body2 })
local function column(position)
local column2 = widgets.new("ScrollingFrame", {
Position = position,
Size = UDim2.new(0.5, -4, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
AutomaticCanvasSize = Enum.AutomaticSize.Y,
CanvasSize = UDim2.new(),
ScrollBarThickness = 3,
BackgroundTransparency = 1,
BorderSizePixel = 0,
ElasticBehavior = Enum.ElasticBehavior.Never,
Parent = columns,
})
widgets.new("UISizeConstraint", { MaxSize = Vector2.new(math.huge, internal._maxWindowHeight(200)), Parent = column2 })
widgets.UIListLayout(column2, Enum.FillDirection.Vertical, 2)
return column2
end
local available = column(UDim2.new())
local selected2 = column(UDim2.new(0.5, 4, 0, 0))
local divider = widgets.frame({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundTransparency = 0, Parent = columns })
internal._theme(divider, { BackgroundColor3 = "SeparatorCenterColor", BackgroundTransparency = "SeparatorEdgesTransparency" })

local function rebuild()
for _, column in { available, selected2 } do
for _, child in column:GetChildren() do
if child:IsA("GuiObject") then
child:Destroy()
end
end
end
local selectedset = {}
for _, value in selectedstate.value do
selectedset[value] = true
end
local lowerfilter = string.lower(filter)
for index, option in options do
local name = tostring(option)
if lowerfilter == "" or string.find(string.lower(name), lowerfilter, 1, true) then
local isselected = selectedset[option] == true
local line2 = widgets.frame({ Size = UDim2.new(1, -6, 0, height), LayoutOrder = index, Parent = if isselected then selected2 else available })
widgets.label({ Size = UDim2.new(1, -height, 1, 0), Text = name, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = line2 })
local button = internal._buildPlusMinus(line2, if isselected then "Minus" else "Plus", function()
local newselection = {}
for _, value in selectedstate.value do
if value ~= option then
table.insert(newselection, value)
end
end
if not isselected then
table.insert(newselection, option)
end
selectedstate:set(newselection)
end)
button.AnchorPoint = Vector2.new(1, 0)
button.Position = UDim2.fromScale(1, 0)
end
end
end

filterbox.TextBox:GetPropertyChangedSignal("Text"):Connect(function()
filter = filterbox.TextBox.Text
rebuild()
end)

local back = internal._buildButton(body2, "Back", function()
internal._popScreen()
end, { layoutOrder = 3 })
back.Instance.LayoutOrder = 3

rebuild()
local disconnect = selectedstate:onChange(rebuild)
internal._pushScreen(parts.Window, function()
disconnect()
parts.Window:Destroy()
end)
end

--[=[
@class List
A setting row with a "Select" button which opens a list editor (EntityTypeListSetting, BlockListSetting, ...).

```lua
Meteor.List({"Entities", {"Player", "Zombie", "Skeleton"}}, {selected = Meteor.State({"Player"})})
```

hasState = true
Arguments = { Text: string?, Options: {string}, Tooltip: string? }
State = { selected: State<{string}>? }
Events = { selectionChanged: () -> boolean }
]=]
internal.WidgetConstructor("List", {
hasState = true,
hasChildren = false,
Args = { Text = 1, Options = 2, Tooltip = 3 },
Events = {
selectionChanged = events.tick("lastSelectionChangedTick"),
},
Generate = function(widget)
local row = internal._settingRow(widget, { inlineWidth = 150 })
local layout = widgets.UIListLayout(row.Content, Enum.FillDirection.Horizontal, 6)
layout.VerticalAlignment = Enum.VerticalAlignment.Center
internal._buildButton(row.Content, "Select", function()
internal._openListScreen(widget.arguments.Text or "Select", widget.arguments.Options or {}, widget.state.selected)
end, { inline = true })
local count = widgets.label({ Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, Parent = row.Content })
internal._theme(count, { TextColor3 = "TextSecondaryColor" })
widget._count = count
return row.Instance
end,
Update = function(widget)
widget._row.setLabel(widget.arguments.Text)
end,
GenerateState = function(widget)
internal._defaultStates(widget, { selected = {} })
end,
UpdateState = function(widget)
local selected = widget.state.selected.value
if widget._lastSelected ~= nil and widget._lastSelected ~= selected then
markchanged(widget, "lastSelectionChangedTick")
end
widget._lastSelected = selected
widget._count.Text = `{#selected} selected`
end,
Discard = internal._discardRow,
ConfigPaths = settingconfigpaths("selected"),
})

--[=[
@within Meteor
@function IsSelected
@param state State<{string}>
@param value string
@return boolean

Helper for List states.
]=]
function meteor.IsSelected(state, value)
return table.find(state.value, value) ~= nil
end







internal._createCounter = 0
internal._modulesVersion = 0
internal._favoritesDirty = true
internal._autoPlaceDirty = false

local function nextcreateorder()
internal._createCounter += 1
return internal._createCounter
end



function internal._scopeOf(widget)
local groups = nil
local parent = widget.parentWidget
while parent ~= nil do
if parent.type == "Group" and parent.arguments.Text then
groups = if groups then parent.arguments.Text .. "." .. groups else parent.arguments.Text
elseif parent.type == "Module" then
return if groups then parent._title .. "." .. groups else parent._title
elseif parent.type == "Window" then
return if groups then parent.arguments.Title .. "." .. groups else parent.arguments.Title
end
parent = parent.parentWidget
end
return nil
end

local function windowconfigpaths(widget)
local title = widget._windowId
if title == nil then
return nil
end
return {
position = "@Window." .. title .. ".Position",
isOpened = "@Window." .. title .. ".Expanded",
}
end

local function clampwindow(widget, position)
local scale = widgets.scale()
local gui = internal._layers.Gui
local guisize = gui.AbsoluteSize / scale
if guisize.X <= 0 then
local camera = workspace.CurrentCamera
guisize = (if camera then camera.ViewportSize else Vector2.new(1280, 720)) / scale
end
local width = widget._width or 150
local headerheight = widget._parts.headerHeight
return Vector2.new(math.clamp(position.X, 0, math.max(0, guisize.X - width)), math.clamp(position.Y, 0, math.max(0, guisize.Y - headerheight)))
end

local function applywindowposition(widget)
local window2 = widget._parts.Window
if widget._centered and widget.state.position.value == nil then
window2.AnchorPoint = Vector2.new(0.5, 0.5)
window2.Position = UDim2.fromScale(0.5, 0.5)
return
end
window2.AnchorPoint = Vector2.new(0, 0)
local position = widget.state.position.value or widget._position
if position then
position = clampwindow(widget, position)
widget._position = position
window2.Position = UDim2.fromOffset(position.X, position.Y)
end
end

local function applywindowexpanded(widget, animate)
local expanded = widget.state.isOpened.value ~= false
local parts = widget._parts
parts.Body.Visible = expanded

local rotation = if expanded then 90 else 0
if animate then
widgets.tween(parts.Triangle, 1 / 14, { Rotation = rotation }, Enum.EasingStyle.Linear)
else
parts.Triangle.Rotation = rotation
end
if widget._lastExpanded ~= nil and widget._lastExpanded ~= expanded then
markchanged(widget, if expanded then "lastOpenedTick" else "lastClosedTick")
end
widget._lastExpanded = expanded
end


local function setupwindowbehaviour(widget)
local parts = widget._parts
local header = parts.Header
local function toggle()
local state = widget.state.isOpened
state:set(state.value == false)
end
widgets.connect(widget, header.InputBegan, function(input)
if input.UserInputType == Enum.UserInputType.MouseButton2 then
toggle()
return
end
if not widgets.isClick(input) then
return
end
parts.Window.ZIndex = internal._nextZ()
local absolute = parts.Window.AbsolutePosition
local start = widgets.toLocal(absolute)
local dragged = false
widgets.beginDrag(input, function(delta)
if widget._centered or widget.lastCycleTick == -1 then
return
end
if delta.Magnitude > 3 then
dragged = true
end
if dragged then
local position = clampwindow(widget, start + delta / widgets.scale())
widget._position = position
parts.Window.AnchorPoint = Vector2.new(0, 0)
parts.Window.Position = UDim2.fromOffset(position.X, position.Y)
end
end, function()
if widget.lastCycleTick == -1 then
return
end
if dragged then
widget.state.position:set(widget._position)
else
toggle()
end
end)
end)
end

local function windowgeneratestate(widget)
internal._defaultStates(widget, { isOpened = true, position = widget.arguments.Position or false })

if widget.state.position.value == false then
widget.state.position.value = nil
widget.state.position.default = nil
end
end

local function windowupdatestate(widget)
if widget.state.position.value == nil and not widget._centered then
internal._autoPlaceDirty = true
end
applywindowposition(widget)
applywindowexpanded(widget, widget._lastExpanded ~= nil)
end

local function windowdiscard(widget)
widget._parts.Window:Destroy()
internal._dirtyWindows[widget] = nil
end

local windowevents = {
opened = events.tick("lastOpenedTick"),
closed = events.tick("lastClosedTick"),
hovered = events.hover(function(widget)
return widget._parts.Window
end),
}

--[=[
@class Window
A Meteor window (WMeteorWindow). Category windows in the Modules tab are windows; so is the single centred
window of the Config / GUI / HUD / Friends / Profiles tabs.

Without `Width` the window sizes itself to its widest module, like Meteor's category windows.
Without `Position` it is laid out left to right next to the other windows (ModulesScreen.WCategoryController).

```lua
Meteor.Window({"Combat", nil, nil, "C"})
Meteor.Module({"Kill Aura"}) Meteor.End()
Meteor.End()

Meteor.Window({"Config", 460, nil, nil, true}) -- centred settings window
...
Meteor.End()
```

hasChildren = true
hasState = true
Arguments = {
Title: string,
Width: number?,
Position: Vector2?, -- default position
Icon: string?, -- shown when "Category Icons" is on
Centered: boolean?,
MaxHeight: number?,
NoPadding: boolean?, -- category windows have no padding or spacing
}
State = { isOpened: State<boolean>?, position: State<Vector2?>? }
Events = { opened: () -> boolean, closed: () -> boolean, hovered: () -> boolean }
]=]
internal.WidgetConstructor("Window", {
hasState = true,
hasChildren = true,
Args = { Title = 1, Width = 2, Position = 3, Icon = 4, Centered = 5, MaxHeight = 6, NoPadding = 7, Padding = 8 },
Events = windowevents,
Generate = function(widget)
local arguments = widget.arguments
local config = widget.Config
local nopadding = arguments.NoPadding
if nopadding == nil then
nopadding = arguments.Width == nil and not arguments.Centered
end
widget._noPadding = nopadding
widget._centered = arguments.Centered == true
widget._width = arguments.Width or config.CategoryMinWidth
widget._rowWidths = {}
widget._windowId = arguments.Title
widget._createOrder = nextcreateorder()
widget._isWindow = true
local parts = internal._windowFrame(arguments.Title or "", widget._width, {
Padding = if nopadding then 0 else arguments.Padding,
Spacing = if nopadding then 0 else nil,
ScrollBar = not nopadding,
Icon = arguments.Icon,
MaxHeight = arguments.MaxHeight or internal._maxWindowHeight(if widget._centered then 60 else 80),
})
widget._parts = parts
parts.Window.ZIndex = internal._nextZ()
setupwindowbehaviour(widget)
return parts.Window
end,
Update = function(widget)
local arguments = widget.arguments
local config = internal._rootConfig
local parts = widget._parts
parts.Title.Text = arguments.Title or ""
local showicon = config.CategoryIcons and arguments.Icon ~= nil and arguments.Icon ~= ""
parts.Icon.Text = arguments.Icon or ""
parts.Icon.Visible = showicon
if arguments.Width then
widget._width = arguments.Width
parts.Window.Size = UDim2.fromOffset(arguments.Width, 0)
else
internal._dirtyWindows[widget] = true
end
if arguments.MaxHeight then
parts.SizeConstraint.MaxSize = Vector2.new(math.huge, arguments.MaxHeight)
end
end,
GenerateState = windowgeneratestate,
UpdateState = windowupdatestate,
ChildAdded = function(widget)
return widget._parts.Body
end,
Discard = windowdiscard,
ConfigPaths = windowconfigpaths,
})


table.insert(internal._postCycleCallbacks, function()
local scale = widgets.scale()
for widget in internal._dirtyWindows do
internal._dirtyWindows[widget] = nil
if widget.lastCycleTick ~= -1 and widget.arguments.Width == nil then
local config = internal._rootConfig
local width = config.CategoryMinWidth
for _, rowwidth in widget._rowWidths do
width = math.max(width, rowwidth)
end
if widget._parts.Icon.Visible then
width += widget._parts.headerHeight
end
width += widget._parts.headerHeight
if width ~= widget._width or widget._parts.Window.Size.X.Offset ~= width then
widget._width = width
widget._parts.Window.Size = UDim2.fromOffset(width, 0)
internal._autoPlaceDirty = true
end
end
end

if not internal._autoPlaceDirty then
return
end
internal._autoPlaceDirty = false
local groups = {}
for _, widget in internal._VDOM do
if widget._isWindow and not widget._centered and widget.lastCycleTick ~= -1 then
local parent = widget._parts.Window.Parent
if parent then
groups[parent] = groups[parent] or {}
table.insert(groups[parent], widget)
end
end
end
local guisize = internal._layers.Gui.AbsoluteSize / scale
if guisize.X <= 0 then
local camera = workspace.CurrentCamera
guisize = (if camera then camera.ViewportSize else Vector2.new(1280, 720)) / scale
end
local topbarheight = math.max(internal._layers.TopBar.AbsoluteSize.Y / scale, rowheight(internal._rootConfig))
for _, list in groups do
table.sort(list, function(a, b)
return a._createOrder < b._createOrder
end)
local pad = 4
local x, y = pad, topbarheight + pad
for _, widget in list do
local width = widget._width or 150
if x + width > guisize.X then
x = pad
y += 40
end
if widget.state.position.value == nil then
widget._position = Vector2.new(x, y)
widget._parts.Window.Position = UDim2.fromOffset(x, y)
end
x += width + pad
end
end
end)

--[=[
@class Tab
A tab of the top bar (WMeteorTopBar). Only the selected tab's windows are shown.
The first tab declared is selected when the GUI opens for the first time.

```lua
Meteor.Tab({"Modules"})
Meteor.Window({"Combat"}) ... Meteor.End()
Meteor.Text({"Left click - Toggle module"}) -- non-window widgets are listed in the bottom left
Meteor.End()
```

hasChildren = true
Arguments = { Text: string }
Events = { selected: () -> boolean, unselected: () -> boolean, isSelected: () -> boolean }
]=]
internal.WidgetConstructor("Tab", {
hasState = true,
hasChildren = true,
Args = { Text = 1 },
Events = {
selected = events.tick("lastSelectedTick"),
unselected = events.tick("lastUnselectedTick"),
isSelected = {
Init = function() end,
Get = function(widget)
return internal._selectedTab.value == widget.arguments.Text
end,
},
},
Generate = function(widget)
local config = widget.Config
widget._createOrder = nextcreateorder()
local page = widgets.frame({ Name = "Tab", Size = UDim2.fromScale(1, 1), Visible = false })
local loose = widgets.frame({
Name = "Loose",
AnchorPoint = Vector2.new(0, 1),
Position = UDim2.new(0, 4, 1, -4),
Size = UDim2.fromOffset(0, 0),
AutomaticSize = Enum.AutomaticSize.XY,
Parent = page,
})
widgets.UIListLayout(loose, Enum.FillDirection.Vertical, 2)
widget._loose = loose

local pad = config.Pad + 2
local button2 = widgets.button({
Name = "TabButton",
Size = UDim2.fromOffset(0, config.TextSize + pad * 2),
AutomaticSize = Enum.AutomaticSize.X,
BackgroundTransparency = 0,
LayoutOrder = widget._createOrder,
Parent = internal._layers.TopBar,
})
internal._theme(button2, { BackgroundColor3 = "BackgroundColor", BackgroundTransparency = "BackgroundTransparency" })
widgets.UIPadding(button2, pad, pad, 0, 0)
local label2 = widgets.label({ Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, Parent = button2 })
widget._tabButton = button2
widget._tabLabel = label2
local hovered, pressed = false, false
local function paint()
local c = internal._rootConfig
local selected = internal._selectedTab.value == widget.arguments.Text
button2.BackgroundColor3 = if pressed or selected then c.BackgroundPressedColor elseif hovered then c.BackgroundHoveredColor else c.BackgroundColor
end
widget._paint = paint
widgets.pressable(widget, button2, function(ispressed, ishovered)
pressed, hovered = ispressed, ishovered
paint()
end)
widgets.connect(widget, button2.MouseButton1Click, function()
internal._closePopup()
internal._selectedTab:set(widget.arguments.Text)
end)
return page
end,
Update = function(widget)
widget._tabLabel.Text = widget.arguments.Text or ""
end,
GenerateState = function(widget)
local selectedtab = internal._selectedTab
widget.state.selected = selectedtab
selectedtab.ConnectedWidgets[widget.ID] = widget
internal._tabs[widget.ID] = widget
if selectedtab.value == nil then
selectedtab.value = widget.arguments.Text
end
end,
UpdateState = function(widget)
local selected = internal._selectedTab.value == widget.arguments.Text
if widget._lastSelected ~= nil and widget._lastSelected ~= selected then
markchanged(widget, if selected then "lastSelectedTick" else "lastUnselectedTick")
end
widget._lastSelected = selected
widget.Instance.Visible = selected
widget._paint()
end,
ChildAdded = function(widget, childwidget)
local childtype = childwidget.type
if childtype == "Window" or childtype == "SearchWindow" or childtype == "FavoritesWindow" then
return widget.Instance
end
return widget._loose
end,
Discard = function(widget)
internal._tabs[widget.ID] = nil
widget._tabButton:Destroy()
widget.Instance:Destroy()
if internal._selectedTab.value == widget.arguments.Text then

local first = nil
for _, tab in internal._tabs do
if first == nil or tab._createOrder < first._createOrder then
first = tab
end
end
internal._selectedTab.value = if first then first.arguments.Text else nil
if first then
internal._selectedTab:set(first.arguments.Text, true)
end
end
end,
})

--[=[
@within Meteor
@function SelectTab
@param name string
]=]
function meteor.SelectTab(name)
internal._selectedTab:set(name)
end





function internal._buildModuleRow(modulewidget2, parent)
local config = internal._config
local height = rowheight(config)
local pad = config.Pad
local row2 = widgets.button({ Name = "Module", Size = UDim2.new(1, 0, 0, height), Parent = parent })
local background2 = widgets.frame({ Name = "Background", Size = UDim2.fromScale(0, 1), BackgroundTransparency = 0, ZIndex = 1, Parent = row2 })
internal._theme(background2, { BackgroundColor3 = "ModuleBackgroundColor" })
local strip2 = widgets.frame({
Name = "Strip",
AnchorPoint = Vector2.new(0, 1),
Position = UDim2.fromScale(0, 1),
Size = UDim2.new(0, 2, 0, 0),
BackgroundTransparency = 0,
ZIndex = 2,
Parent = row2,
})
internal._theme(strip2, { BackgroundColor3 = "AccentColor" })
local title2 = widgets.label({
Name = "Title",
Position = UDim2.fromOffset(pad, 0),
Size = UDim2.new(1, -pad * 2, 1, 0),
Text = modulewidget2._title,
TextXAlignment = Enum.TextXAlignment[config.ModuleAlignment] or Enum.TextXAlignment.Center,
TextTruncate = Enum.TextTruncate.AtEnd,
ZIndex = 3,
Parent = row2,
})

local row = { Instance = row2, Title = title2 }
local hovered = false
local lastbackground, laststrip = nil, nil

function row.refresh(animate)
local active = modulewidget2.state ~= nil and modulewidget2.state.isEnabled ~= nil and modulewidget2.state.isEnabled.value == true
local backgroundtarget = if active or hovered then 1 else 0
local striptarget = if active then 1 else 0
if backgroundtarget ~= lastbackground then
if animate and lastbackground ~= nil then
widgets.tween(background2, 0.25, { Size = UDim2.fromScale(backgroundtarget, 1) }, Enum.EasingStyle.Linear)
else
background2.Size = UDim2.fromScale(backgroundtarget, 1)
end
lastbackground = backgroundtarget
end
if striptarget ~= laststrip then
if animate and laststrip ~= nil then
widgets.tween(strip2, 1 / 6, { Size = UDim2.new(0, 2, striptarget, 0) }, Enum.EasingStyle.Linear)
else
strip2.Size = UDim2.new(0, 2, striptarget, 0)
end
laststrip = striptarget
end
end

function row.destroy()
local index = table.find(modulewidget2._rows, row)
if index then
table.remove(modulewidget2._rows, index)
end
row2:Destroy()
end

row2.MouseEnter:Connect(function()
hovered = true
row.refresh(true)
end)
row2.MouseLeave:Connect(function()
hovered = false
row.refresh(true)
end)
local suppressclick = false
row2.MouseButton1Click:Connect(function()
if suppressclick then
suppressclick = false
return
end
if modulewidget2.lastCycleTick ~= -1 then
internal._toggleModule(modulewidget2, false)
end
end)
row2.MouseButton2Click:Connect(function()
internal._openModuleScreen(modulewidget2)
end)
row2.TouchLongPress:Connect(function(_positions, state)
if state == Enum.UserInputState.Begin then
suppressclick = true
internal._openModuleScreen(modulewidget2)
end
end)
widgets.tooltip(nil, row2, function()
return modulewidget2.arguments.Description
end)

table.insert(modulewidget2._rows, row)
row.refresh(false)
return row
end

function internal._toggleModule(modulewidget2, fromkeybind)
local state = modulewidget2.state.isEnabled
state:set(not state.value)
if fromkeybind and modulewidget2.state.chatFeedback.value and internal._rootConfig.ChatFeedback then
local onoff = if state.value then `<font color="#55FF55">on</font>` else `<font color="#FF5555">off</font>`
meteor.ChatInfo(`Toggled <font color="#FFFFFF">{modulewidget2._title}</font> {onoff}.`)
end
end


function internal._openModuleScreen(modulewidget2)
if modulewidget2.lastCycleTick == -1 or modulewidget2._screenOpen then
return
end
local config = internal._rootConfig
local parts = modulewidget2._screenParts
if parts == nil then
parts = internal._windowFrame(modulewidget2._title, config.ModuleScreenWidth, {
Triangle = false,
MaxHeight = internal._maxWindowHeight(40),
})

local star = widgets.button({
Name = "Favorite",
Size = UDim2.new(0, parts.headerHeight, 1, 0),
Text = "*",
Font = Enum.Font.GothamBold,
TextSize = config.TitleTextSize + 3,
Parent = parts.Header,
})
star.MouseButton1Click:Connect(function()
local state = modulewidget2.state.isFavorite
state:set(not state.value)
end)
widgets.tooltip(nil, star, function()
return "Favorite"
end)
modulewidget2._star = star


local close = widgets.button({
Name = "Close",
AnchorPoint = Vector2.new(1, 0),
Position = UDim2.fromScale(1, 0),
Size = UDim2.new(0, parts.headerHeight, 1, 0),
Text = "X",
Font = Enum.Font.GothamBold,
TextSize = config.TextSize,
Parent = parts.Header,
})
internal._theme(close, { TextColor3 = "TitleTextColor" })
close.MouseButton1Click:Connect(function()
internal._popScreen()
end)

local description2 = widgets.label({
Name = "Description",
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
Text = modulewidget2.arguments.Description or "",
TextWrapped = true,
TextXAlignment = Enum.TextXAlignment.Left,
LayoutOrder = 1,
Parent = parts.Body,
})
modulewidget2._description = description2
modulewidget2._settings.Parent = parts.Body
modulewidget2._screenParts = parts
end
internal._refreshModuleStar(modulewidget2)
modulewidget2._screenOpen = true
markchanged(modulewidget2, "lastOpenedTick")
internal._pushScreen(parts.Window, function()
modulewidget2._screenOpen = false
markchanged(modulewidget2, "lastClosedTick")
end)
end

function internal._refreshModuleStar(modulewidget2)
local star = modulewidget2._star
if star then
local favorite = modulewidget2.state.isFavorite.value == true
star.TextColor3 = if favorite then internal._rootConfig.FavoriteColor else internal._rootConfig.TitleTextColor
star.TextTransparency = if favorite then 0 else 0.4
end
end

local function reportmodulewidth(widget)
local window = widgets.findAncestor(widget, { Window = true })
if window then
local config = internal._rootConfig
window._rowWidths[widget.ID] = widgets.textWidth(widget._title) + config.Pad * 2 + 8
internal._dirtyWindows[window] = true
end
widget._window = window
end

--[=[
@class Module
A module (WMeteorModule): left click toggles it, right click (or a long press on touch) opens its settings screen.
Every widget declared inside the module is placed on its settings screen, followed by Meteor's "Bind" section
(bind, toggle on bind release, chat feedback), "Active" and copy / paste config.

```lua
local killAura = Meteor.Module({"Kill Aura", "Attacks specified entities around you."})
Meteor.Group({"General"})
Meteor.Dropdown({"Rotate", {"Always", "On Hit", "None"}})
Meteor.End()
Meteor.End()

if killAura.enabled() then print("enabled this frame") end
if killAura.state.isEnabled:get() then ... end
```

hasChildren = true
hasState = true
Arguments = {
Text: string, -- "Kill Aura" or Meteor's "kill-aura"
Description: string?,
Info: string?, -- shown next to the module in the Active Modules HUD
}
State = {
isEnabled: State<boolean>?,
keybind: State<Enum.KeyCode | Enum.UserInputType>?,
toggleOnRelease: State<boolean>?,
chatFeedback: State<boolean>?,
isFavorite: State<boolean>?,
}
Events = {
enabled: () -> boolean, disabled: () -> boolean, toggled: () -> boolean,
opened: () -> boolean, closed: () -> boolean, -- the settings screen
isScreenOpen: () -> boolean, -- declare expensive settings only while the screen is open
isActive: () -> boolean,
}
]=]
internal.WidgetConstructor("Module", {
hasState = true,
hasChildren = true,
Args = { Text = 1, Description = 2, Info = 3 },
Events = {
enabled = events.tick("lastEnabledTick"),
disabled = events.tick("lastDisabledTick"),
toggled = events.tick("lastToggledTick"),
opened = events.tick("lastOpenedTick"),
closed = events.tick("lastClosedTick"),
isScreenOpen = {
Init = function() end,
Get = function(widget)
return widget._screenOpen == true
end,
},
isActive = {
Init = function() end,
Get = function(widget)
return widget.state.isEnabled.value == true
end,
},
},
Generate = function(widget)
local config = widget.Config
widget._title = widgets.nameToTitle(widget.arguments.Text or "Module")
widget._rows = {}
widget._settingTitles = {}
widget._createOrder = nextcreateorder()
local row = internal._buildModuleRow(widget, nil)
widget._mainRow = row
local settings2 = widgets.frame({
Name = "Settings",
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
LayoutOrder = 3,
})
widgets.UIListLayout(settings2, Enum.FillDirection.Vertical, config.Spacing)
widget._settings = settings2
internal._modules[widget.ID] = widget
internal._modulesVersion += 1
internal._favoritesDirty = true
return row.Instance
end,
Update = function(widget)
local arguments = widget.arguments
local title = widgets.nameToTitle(arguments.Text or "Module")
if title ~= widget._title then
widget._title = title
internal._modulesVersion += 1
end
for _, row in widget._rows do
row.Title.Text = title
end
local parts = widget._screenParts
if parts then
parts.Title.Text = title
widget._description.Text = arguments.Description or ""
end
reportmodulewidth(widget)
end,
GenerateState = function(widget)
internal._defaultStates(widget, {
isEnabled = false,
keybind = Enum.KeyCode.Unknown,
toggleOnRelease = false,
chatFeedback = true,
isFavorite = false,
})
end,
UpdateState = function(widget)
local enabled = widget.state.isEnabled.value == true
if widget._lastEnabled ~= nil and widget._lastEnabled ~= enabled then
markchanged(widget, if enabled then "lastEnabledTick" else "lastDisabledTick")
markchanged(widget, "lastToggledTick")
end
local animate = widget._lastEnabled ~= nil
widget._lastEnabled = enabled
for _, row in widget._rows do
row.refresh(animate)
end
local favorite = widget.state.isFavorite.value == true
if widget._lastFavorite ~= favorite then
widget._lastFavorite = favorite
internal._favoritesDirty = true
internal._refreshModuleStar(widget)
end
end,
ChildAdded = function(widget)
return widget._settings
end,
OnEnd = function(widget)
if not widget._screenOpen then
return
end
local state = widget.state
meteor.PushId(widget.ID)
internal._noConfigDepth += 1
meteor.Group({ "Bind" })
meteor.Keybind({ "Bind" }, { key = state.keybind })
meteor.Checkbox({ "Toggle on bind release" }, { isChecked = state.toggleOnRelease })
meteor.Checkbox({ "Chat Feedback" }, { isChecked = state.chatFeedback })
meteor.End()
meteor.Separator()
meteor.Checkbox({ "Active" }, { isChecked = state.isEnabled })
meteor.SameLine({ 4, "Right" })
if meteor.Button({ "Copy config", nil, nil, "Copy this module's settings" }).clicked() then
internal._openTextScreen(`Copy {widget._title}`, meteor.ExportConfig(widget._title), nil)
end
if meteor.Button({ "Paste config", nil, nil, "Paste settings copied from this module" }).clicked() then
internal._openTextScreen(`Paste {widget._title}`, "", function(text)
return meteor.ImportConfig(text, widget._title)
end)
end
meteor.End()
internal._noConfigDepth -= 1
meteor.PopId()
end,
Discard = function(widget)
internal._modules[widget.ID] = nil
internal._modulesVersion += 1
internal._favoritesDirty = true
for index = #widget._rows, 1, -1 do
widget._rows[index].destroy()
end
local window = widget._window
if window then
window._rowWidths[widget.ID] = nil
internal._dirtyWindows[window] = true
end
local parts = widget._screenParts
if parts then
local stack = internal._screenStack
for index, entry in stack do
if entry.frame == parts.Window then
if index == #stack then
internal._popScreen()
else
table.remove(stack, index)
end
break
end
end
parts.Window:Destroy()
end
widget._settings:Destroy()
end,
ConfigPaths = function(widget)
local title = widget._title
return {
isEnabled = title .. ".@Active",
keybind = title .. ".@Bind",
toggleOnRelease = title .. ".@ToggleOnBindRelease",
chatFeedback = title .. ".@ChatFeedback",
isFavorite = title .. ".@Favorite",
}
end,
})

--[=[
@within Meteor
@function GetModule
@param name string -- title ("Kill Aura") or name ("kill-aura")
@return Module?
]=]
function meteor.GetModule(name)
local title = widgets.nameToTitle(name)
for _, modulewidget2 in internal._modules do
if modulewidget2._title == title then
return modulewidget2
end
end
return nil
end

--[=[
@within Meteor
@function IsModuleActive
@param name string
@return boolean
]=]
function meteor.IsModuleActive(name)
local modulewidget2 = meteor.GetModule(name)
return modulewidget2 ~= nil and modulewidget2.state.isEnabled.value == true
end

--[=[
@within Meteor
@function ToggleModule
@param name string
@param value boolean? -- force on / off
]=]
function meteor.ToggleModule(name, value)
local modulewidget2 = meteor.GetModule(name)
if modulewidget2 == nil then
return
end
if value == nil then
internal._toggleModule(modulewidget2, false)
else
modulewidget2.state.isEnabled:set(value == true)
end
end

--[=[
@within Meteor
@function GetActiveModules
@return { Module }
]=]
function meteor.GetActiveModules()
local active = {}
for _, modulewidget2 in internal._modules do
if modulewidget2.state.isEnabled.value then
table.insert(active, modulewidget2)
end
end
table.sort(active, function(a, b)
return a._title < b._title
end)
return active
end


function internal._openTextScreen(title, text, onapply)
local config = internal._rootConfig
local parts = internal._windowFrame(title, 460, { Triangle = false, MaxHeight = internal._maxWindowHeight(40) })
local hint = widgets.label({
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
TextWrapped = true,
TextXAlignment = Enum.TextXAlignment.Left,
Text = if onapply then "Paste a config below (Ctrl+V), then press Apply." else "Click the box, press Ctrl+A then Ctrl+C to copy.",
LayoutOrder = 1,
Parent = parts.Body,
})
internal._theme(hint, { TextColor3 = "TextSecondaryColor" })
local box = internal._buildTextBox(parts.Body, {
size = UDim2.new(1, 0, 0, 180),
text = text,
multiLine = true,
layoutOrder = 2,
})
box.TextBox.TextSize = config.TextSize - 2
internal._themed[box.TextBox].TextSize = nil
local bottom2 = widgets.frame({ Size = UDim2.new(1, 0, 0, rowheight(config)), LayoutOrder = 3, Parent = parts.Body })
local layout = widgets.UIListLayout(bottom2, Enum.FillDirection.Horizontal, 4)
layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
if onapply then
internal._buildButton(bottom2, "Apply", function()
local ok, message = onapply(box.TextBox.Text)
if ok then
meteor.Notify("Config", message or "Config applied.", 3)
internal._popScreen()
else
meteor.Notify("Config", message or "That is not a valid config.", 4)
end
end, { inline = true })
end
internal._buildButton(bottom2, "Back", function()
internal._popScreen()
end, { inline = true })
internal._pushScreen(parts.Window, function()
parts.Window:Destroy()
end)
end





local function clearrows(widget)
for _, row in widget._mirrorRows or {} do
row.destroy()
end
widget._mirrorRows = {}
for _, section in widget._sections or {} do
section:Destroy()
end
widget._sections = {}
end

local function mirrorsection(widget, title, modules, layoutorder)
local section
section = internal._buildSection(widget._results, title, true, function()
section.expanded = not section.expanded
section.setExpanded(section.expanded, true)
end, layoutorder)
section.expanded = true
section.Content:FindFirstChildOfClass("UIListLayout").Padding = UDim.new(0, 0)
table.insert(widget._sections, section.Instance)
for index, modulewidget2 in modules do
local row = internal._buildModuleRow(modulewidget2, section.Content)
row.Instance.LayoutOrder = index
table.insert(widget._mirrorRows, row)
end
end

local function fuzzyscore(title, query)
local lowertitle = string.lower(title)
local found = string.find(lowertitle, query, 1, true)
if found then
return found
end

local position, gaps = 0, 0
for index = 1, #query do
local char = string.sub(query, index, index)
local nextposition = string.find(lowertitle, char, position + 1, true)
if nextposition == nil then
return nil
end
gaps += nextposition - position - 1
position = nextposition
end
return 100 + gaps
end

--[=[
@class SearchWindow
Meteor's "Search" window: type to find modules by title, or by the title of one of their settings.

hasState = true
Arguments = { Position: Vector2? }
State = { text: State<string>?, isOpened: State<boolean>?, position: State<Vector2?>? }
]=]
internal.WidgetConstructor("SearchWindow", {
hasState = true,
hasChildren = false,
Args = { Position = 1, Icon = 2 },
Events = windowevents,
Generate = function(widget)
widget._windowId = "Search"
widget._width = 170
widget._createOrder = nextcreateorder()
widget._isWindow = true
local parts = internal._windowFrame("Search", widget._width, {
Padding = 0,
Spacing = 0,
ScrollBar = false,
Icon = widget.arguments.Icon or "",
MaxHeight = internal._maxWindowHeight(100),
})
widget._parts = parts
parts.Window.ZIndex = internal._nextZ()
local box = internal._buildTextBox(parts.Body, {
placeholder = "Search...",
layoutOrder = 1,
onChanged = function(text)
widget.state.text:set(text)
end,
})
internal._searchBox = box.TextBox
local results = widgets.frame({ Name = "Results", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = parts.Body })
widgets.UIListLayout(results, Enum.FillDirection.Vertical, 0)
widget._results = results
widget._searchBox = box.TextBox
setupwindowbehaviour(widget)
return parts.Window
end,
Update = function(widget)
local parts = widget._parts
parts.Icon.Visible = internal._rootConfig.CategoryIcons
end,
GenerateState = function(widget)
windowgeneratestate(widget)
internal._defaultStates(widget, { text = "" })
end,
UpdateState = function(widget)
windowupdatestate(widget)
if widget._searchBox.Text ~= widget.state.text.value then
widget._searchBox.Text = widget.state.text.value
end
widget._builtVersion = nil
end,
OnInsert = function(widget)
local text = widget.state.text.value
if widget._builtVersion == internal._modulesVersion and widget._builtText == text then
return
end
widget._builtVersion = internal._modulesVersion
widget._builtText = text
clearrows(widget)
if text == "" then
return
end
local query = string.lower(text)
local limit = internal._rootConfig.ModuleSearchCount or 8

local titlematches = {}
local settingmatches = {}
for _, modulewidget2 in internal._modules do
local score = fuzzyscore(modulewidget2._title, query)
if score then
table.insert(titlematches, { moduleWidget = modulewidget2, score = score })
end
for settingtitle in modulewidget2._settingTitles do
if string.find(string.lower(settingtitle), query, 1, true) then
table.insert(settingmatches, modulewidget2)
break
end
end
end
table.sort(titlematches, function(a, b)
if a.score == b.score then
return a.moduleWidget._title < b.moduleWidget._title
end
return a.score < b.score
end)
table.sort(settingmatches, function(a, b)
return a._title < b._title
end)

local modules = {}
for index = 1, math.min(limit, #titlematches) do
table.insert(modules, titlematches[index].moduleWidget)
end
local settings = {}
for index = 1, math.min(limit, #settingmatches) do
table.insert(settings, settingmatches[index])
end
if #modules > 0 then
mirrorsection(widget, "Modules", modules, 1)
end
if #settings > 0 then
mirrorsection(widget, "Settings", settings, 2)
end
end,
Discard = function(widget)
clearrows(widget)
if internal._searchBox == widget._searchBox then
internal._searchBox = nil
end
windowdiscard(widget)
end,
ConfigPaths = windowconfigpaths,
})

--[=[
@class FavoritesWindow
Meteor's "Favorites" window: lists the modules starred on their settings screen. Hidden while there are none.

hasState = true
Arguments = { Position: Vector2? }
]=]
internal.WidgetConstructor("FavoritesWindow", {
hasState = true,
hasChildren = false,
Args = { Position = 1, Icon = 2 },
Events = windowevents,
Generate = function(widget)
widget._windowId = "Favorites"
widget._width = internal._config.CategoryMinWidth
widget._createOrder = nextcreateorder()
widget._isWindow = true
local parts = internal._windowFrame("Favorites", widget._width, {
Padding = 0,
Spacing = 0,
ScrollBar = false,
Icon = widget.arguments.Icon or "",
MaxHeight = internal._maxWindowHeight(100),
})
widget._parts = parts
parts.Window.ZIndex = internal._nextZ()
widget._mirrorRows = {}
widget._sections = {}
setupwindowbehaviour(widget)
return parts.Window
end,
Update = function(widget)
widget._parts.Icon.Visible = internal._rootConfig.CategoryIcons
end,
GenerateState = windowgeneratestate,
UpdateState = windowupdatestate,
OnInsert = function(widget)
if not internal._favoritesDirty and widget._built then
return
end
internal._favoritesDirty = false
widget._built = true
for _, row in widget._mirrorRows do
row.destroy()
end
widget._mirrorRows = {}
local favorites = {}
for _, modulewidget2 in internal._modules do
if modulewidget2.state.isFavorite.value then
table.insert(favorites, modulewidget2)
end
end
table.sort(favorites, function(a, b)
return string.lower(a._title) < string.lower(b._title)
end)
local config = internal._rootConfig
local width = config.CategoryMinWidth
for index, modulewidget2 in favorites do
local row = internal._buildModuleRow(modulewidget2, widget._parts.Body)
row.Instance.LayoutOrder = index
table.insert(widget._mirrorRows, row)
width = math.max(width, widgets.textWidth(modulewidget2._title) + config.Pad * 2 + 8)
end
width += widget._parts.headerHeight
widget._width = width
widget._parts.Window.Size = UDim2.fromOffset(width, 0)
widget._parts.Window.Visible = #favorites > 0
internal._autoPlaceDirty = true
end,
Discard = function(widget)
for _, row in widget._mirrorRows do
row.destroy()
end
windowdiscard(widget)
end,
ConfigPaths = windowconfigpaths,
})









internal._configRegistry = {}
internal._pendingConfig = {}
internal._configDirty = false

function internal._serialize(value)
local valuetype = typeof(value)
if valuetype == "number" then
if value ~= value or value == math.huge or value == -math.huge then
return nil
end
return value
elseif valuetype == "string" or valuetype == "boolean" then
return value
elseif valuetype == "Color3" then
return { __type = "Color3", r = value.R, g = value.G, b = value.B }
elseif valuetype == "Vector2" then
return { __type = "Vector2", x = value.X, y = value.Y }
elseif valuetype == "Vector3" then
return { __type = "Vector3", x = value.X, y = value.Y, z = value.Z }
elseif valuetype == "EnumItem" then
return { __type = "EnumItem", enum = tostring(value.EnumType), name = value.Name }
elseif valuetype == "table" then
local copy = {}
for key, item in value do
copy[key] = internal._serialize(item)
end
return copy
end
return nil
end

function internal._deserialize(value)
if type(value) ~= "table" then
return value
end
local valuetype = value.__type
if valuetype == "Color3" then
return Color3.new(value.r, value.g, value.b)
elseif valuetype == "Vector2" then
return Vector2.new(value.x, value.y)
elseif valuetype == "Vector3" then
return Vector3.new(value.x, value.y, value.z)
elseif valuetype == "EnumItem" then

local enumname = string.gsub(tostring(value.enum), "^Enum%.", "")
local ok, item = pcall(function()
return (Enum :: any)[enumname][value.name]
end)
if ok then
return item
end
elseif valuetype == nil and value.Name ~= nil and value.EnumType ~= nil then

local enumname = string.gsub(tostring(value.EnumType), "^Enum%.", "")
local ok, item = pcall(function()
return (Enum :: any)[enumname][tostring(value.Name)]
end)
if ok and item ~= nil then
return item
end
elseif valuetype == nil and type(value.Name) == "string" and value.Name ~= "" and next(value, next(value)) == nil then

local ok, item = pcall(function()
return (Enum :: any).KeyCode[value.Name]
end)
if ok then
return item
end
end
local copy = {}
for key, item in value do
copy[key] = internal._deserialize(item)
end
return copy
end

--[=[
@within Meteor
@function RegisterConfig
@param path string
@param state State<any>
@return State<any>

Saves a state in profiles under the given path. A value loaded before the state was registered is applied now.
]=]
function meteor.RegisterConfig(path, state)
local registry = internal._configRegistry
if registry[path] == state then
return state
end
registry[path] = state
state.ConfigPath = path
local pending = internal._pendingConfig[path]
if pending ~= nil then
internal._pendingConfig[path] = nil
local ok, value = pcall(internal._deserialize, pending)
if ok and value ~= nil then
state:set(value, true)
end
end
return state
end

function internal._registerWidgetConfig(widget)
local widgetclass = internal._widgetClasses[widget.type]
local getpaths = widgetclass.ConfigPaths
if getpaths == nil then
return
end
if widget._configArgs ~= widget.arguments then
widget._configArgs = widget.arguments
widget._configPaths = getpaths(widget)

local text = widget.arguments.Text
if text and widget.type ~= "Module" and widget.type ~= "Group" then
local modulewidget2 = widgets.findAncestor(widget, { Module = true })
if modulewidget2 then
modulewidget2._settingTitles[text] = true
end
end
end
local paths = widget._configPaths
if paths then
for statename, path in paths do
local state = widget.state[statename]
if state then
meteor.RegisterConfig(path, state)
end
end
end
end

local function startswith(text, prefix)
return string.sub(text, 1, #prefix) == prefix
end

--[=[
@within Meteor
@function ExportConfig
@param prefix string? -- only export paths starting with "<prefix>." (e.g. a module title)
@return string -- JSON
]=]
function meteor.ExportConfig(prefix)
local values = {}
local fullprefix = if prefix then prefix .. "." else nil
for path, state in internal._configRegistry do
if fullprefix == nil or startswith(path, fullprefix) then
local serialized = internal._serialize(state.value)
if serialized ~= nil then
values[path] = serialized
end
end
end

for path, serialized in internal._pendingConfig do
if values[path] == nil and (fullprefix == nil or startswith(path, fullprefix)) then
values[path] = serialized
end
end
return httpservice:JSONEncode({ meteor = meteor.Version, name = prefix, values = values })
end

--[=[
@within Meteor
@function ImportConfig
@param json string
@param prefix string? -- only import paths starting with "<prefix>."
@return (boolean, string) -- success, message
]=]
function meteor.ImportConfig(json, prefix)
local ok, data = pcall(httpservice.JSONDecode, httpservice, json)
if not ok or type(data) ~= "table" or type(data.values) ~= "table" then
return false, "That is not a valid Meteor config."
end
if prefix and data.name ~= nil and data.name ~= prefix then
return false, `This config is for "{data.name}", not "{prefix}".`
end
local fullprefix = if prefix then prefix .. "." else nil
local count = 0
for path, serialized in data.values do
if type(path) == "string" and (fullprefix == nil or startswith(path, fullprefix)) then
local state = internal._configRegistry[path]
if state then
local success, value = pcall(internal._deserialize, serialized)
if success and value ~= nil then
state:set(value, true)
count += 1
end
else
internal._pendingConfig[path] = serialized
count += 1
end
end
end
return true, `Loaded {count} settings.`
end

--[=[
@within Meteor
@function ResetConfig
@param prefix string? -- reset only paths starting with "<prefix>."

Resets states to the value they were created with.
]=]
function meteor.ResetConfig(prefix)
local fullprefix = if prefix then prefix .. "." else nil
for path, state in internal._configRegistry do
if fullprefix == nil or startswith(path, fullprefix) then
state:reset()
end
end
end

--[=[
@within Meteor
@function ResetLayout

Moves every window back to its default position (GUI tab -> Reset Layout).
]=]
function meteor.ResetLayout()
for path, state in internal._configRegistry do
if startswith(path, "@Window.") then
state:reset()
end
end
for path in internal._pendingConfig do
if startswith(path, "@Window.") then
internal._pendingConfig[path] = nil
end
end
internal._autoPlaceDirty = true
end








local savefolder = "meteorclient"
local function canwrite()
return type(writefile) == "function" and type(readfile) == "function"
end
local function profilepath(name)
return savefolder .. "/" .. name .. ".json"
end
local memorystorage = { _profiles = {}, persistent = canwrite() }
function memorystorage:Save(name, data)
self._profiles[name] = data
if canwrite() then
if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(savefolder) then
pcall(makefolder, savefolder)
end
local written = pcall(writefile, profilepath(name), data)
if not written then
pcall(writefile, "MeteorClient-" .. name .. ".json", data)
end
end
return true
end
function memorystorage:Load(name)
if canwrite() then
local ok, data = pcall(readfile, profilepath(name))
if ok and type(data) == "string" then
return data
end
local ok2, data2 = pcall(readfile, "MeteorClient-" .. name .. ".json")
if ok2 and type(data2) == "string" then
return data2
end
end
return self._profiles[name]
end
function memorystorage:List()
local names, seen = {}, {}
for name in self._profiles do
names[#names + 1] = name
seen[name] = true
end
if canwrite() and type(listfiles) == "function" then
for _, file in listfiles(savefolder) do
local name = string.match(file, "([^/\\]+)%.json$")
if name and not seen[name] then
names[#names + 1] = name
seen[name] = true
end
end
end
return names
end
function memorystorage:Delete(name)
self._profiles[name] = nil
if canwrite() and type(delfile) == "function" then
pcall(delfile, profilepath(name))
end
return true
end


--[=[
@within Meteor
@function SetStorage
@param adapter { Save: (self, name, data) -> boolean, Load: (self, name) -> string?, List: (self) -> {string}, Delete: (self, name) -> boolean }
]=]
function meteor.SetStorage(adapter)
internal._storage = adapter
end

function internal._getStorage()
if internal._storage then
return internal._storage
end
internal._storage = memorystorage
return internal._storage
end

local autosave = "__autosave"

local function validprofilename(name)
return type(name) == "string" and #name > 0 and #name <= 40 and name ~= autosave
end

--[=[
@within Meteor
@function SaveProfile
@param name string
@return (boolean, string?) -- yields

Saves every config value to a profile (ProfilesTab -> Save).
]=]
function meteor.SaveProfile(name)
if not validprofilename(name) then
return false, "Invalid profile name."
end
local storage = internal._getStorage()
local ok, result = pcall(storage.Save, storage, name, meteor.ExportConfig())
if not ok or result == false then
return false, if ok then "Save failed." else tostring(result)
end
internal._profilesDirty = true
return true
end

--[=[
@within Meteor
@function LoadProfile
@param name string
@return (boolean, string?) -- yields
]=]
function meteor.LoadProfile(name)
local storage = internal._getStorage()
local ok, data = pcall(storage.Load, storage, name)
if not ok then
return false, tostring(data)
end
if type(data) ~= "string" then
return false, "Profile not found."
end
return meteor.ImportConfig(data)
end

--[=[
@within Meteor
@function DeleteProfile
@param name string
@return boolean -- yields
]=]
function meteor.DeleteProfile(name)
local storage = internal._getStorage()
local ok, result = pcall(storage.Delete, storage, name)
if ok and result ~= false then
internal._profilesDirty = true
return true
end
return false
end

--[=[
@within Meteor
@function GetProfiles
@return {string} -- yields
]=]
function meteor.GetProfiles()
local storage = internal._getStorage()
local ok, names = pcall(storage.List, storage)
if not ok or type(names) ~= "table" then
return {}
end
local list = {}
for _, name in names do
if name ~= autosave then
table.insert(list, name)
end
end
table.sort(list)
return list
end

--[=[
@within Meteor
@function IsStoragePersistent
@return boolean -- true when profiles survive rejoining
]=]
function meteor.IsStoragePersistent()
return internal._getStorage().persistent == true
end

function internal._saveNow()
local storage = internal._getStorage()
internal._configDirty = false
return pcall(storage.Save, storage, autosave, meteor.ExportConfig())
end

--[=[
@within Meteor
@function Save
Saves the current config right away (it is also autosaved).
]=]
function meteor.Save()
task.spawn(internal._saveNow)
end

internal._autosave = internal._newState(true)
internal._autosaveInterval = internal._newState(15)



function internal._loadAutosave()
local storage = internal._getStorage()
local ok, data = pcall(storage.Load, storage, autosave)
if ok and type(data) == "string" then
meteor.ImportConfig(data)
end
internal._configLoaded = true
internal._configDirty = false
end

internal._autosaveElapsed = 0
function internal._tickAutosave(dt)
if not internal._configLoaded then
internal._loadAutosave()
return
end
internal._autosaveElapsed += dt
if internal._autosaveElapsed < internal._autosaveInterval.value then
return
end
internal._autosaveElapsed = 0
if internal._configDirty and internal._autosave.value then
internal._saveNow()
end
end

table.insert(internal._systems, function()
task.spawn(internal._loadAutosave)
end)











internal._whitelist = internal._newState({})
meteor.RegisterConfig("@Whitelist", internal._whitelist)

internal._whitelistEnabled = internal._newState({})
meteor.RegisterConfig("@Whitelist.Features", internal._whitelistEnabled)

local function entrykey(entry)
return string.lower(tostring(entry))
end

local function cleanentryname(name)
name = tostring(name)
name = string.gsub(name, "^%s+", "")
name = string.gsub(name, "%s+$", "")
return name
end

--[=[
@within Meteor
@function GetWhitelist
@return { { name: string, id: number? } }

Every whitelist entry, in the order it was added. The Friends tab edits this list.
]=]
function meteor.GetWhitelist()
return internal._whitelist.value
end

--[=[
@within Meteor
@function IsWhitelisted
@param target Player | string | number
@param feature string? -- only return true when the whitelist is enabled for this feature
@return boolean
]=]
function meteor.IsWhitelisted(target, feature)
if feature ~= nil and internal._whitelistEnabled.value[feature] == false then
return false
end
local name, id
if typeof(target) == "Instance" then
name = target.Name
id = (pcall(function()
return target.UserId
end) and target.UserId) or nil
elseif typeof(target) == "number" then
id = target
else
name = tostring(target)
end
local lowername = if name then string.lower(name) else nil
for _, entry in internal._whitelist.value do
if lowername and entry.name and string.lower(entry.name) == lowername then
return true
end
if id and entry.id and entry.id == id then
return true
end
end
return false
end

--[=[
@within Meteor
@function AddWhitelist
@param name string | number
@return boolean -- false if the entry is already there
]=]
function meteor.AddWhitelist(name)
name = cleanentryname(name)
if name == "" or meteor.IsWhitelisted(name) then
return false
end
local list = table.clone(internal._whitelist.value)
if tonumber(name) then
table.insert(list, { name = "User " .. name, id = tonumber(name) })
else
table.insert(list, { name = name })
end
internal._whitelist:set(list)
local entryname = name
if tonumber(name) == nil then
task.spawn(function()
local ok, userid = pcall(players.GetUserIdFromNameAsync, players, entryname)
if ok and userid then
local updated = {}
for _, item in internal._whitelist.value do
if string.lower(item.name) == string.lower(entryname) then
table.insert(updated, { name = item.name, id = userid })
else
table.insert(updated, item)
end
end
internal._whitelist:set(updated)
end
end)
end
return true
end

--[=[
@within Meteor
@function RemoveWhitelist
@param name string | number
]=]
function meteor.RemoveWhitelist(name)
local key = entrykey(name)
local list = {}
for _, entry in internal._whitelist.value do
local matches = string.lower(entry.name) == key or (tonumber(name) and entry.id == tonumber(name))
if not matches then
table.insert(list, entry)
end
end
internal._whitelist:set(list)
end

--[=[
@within Meteor
@function SetWhitelistEnabled
@param feature string -- e.g. "esp", "tracers", "nametags"
@param enabled boolean -- true: only whitelisted targets are affected; false: never affect them
]=]
function meteor.SetWhitelistEnabled(feature, enabled)
local current = table.clone(internal._whitelistEnabled.value)
current[feature] = enabled == true
internal._whitelistEnabled:set(current)
end

--[=[
@within Meteor
@function IsWhitelistEnabled
@param feature string
@return boolean
]=]
function meteor.IsWhitelistEnabled(feature)
return internal._whitelistEnabled.value[feature] ~= false
end


function meteor.GetFriends()
return meteor.GetWhitelist()
end

function meteor.IsFriend(player)
return meteor.IsWhitelisted(player)
end

function meteor.AddFriend(name)
return meteor.AddWhitelist(name)
end

function meteor.RemoveFriend(name)
return meteor.RemoveWhitelist(name)
end







function meteor.SendChat(message)
task.spawn(function()
pcall(function()
local channels = textchatservice:FindFirstChild("TextChannels")
local general = channels and channels:FindFirstChild("RBXGeneral")
if general then
general:SendAsync(message)
end
end)
end)
end







internal._hudActiveState = internal._newState(true)
meteor.RegisterConfig("@Hud.Active", internal._hudActiveState)
internal._hudActiveState:onChange(function(value)
internal._hudActive = value
internal._updateVisibility()
end)

--[=[
@within Meteor
@function SetHudEditing
@param editing boolean

Opens the HUD editor (HUD tab -> Edit): the GUI is hidden and HUD elements can be dragged.
]=]
function meteor.SetHudEditing(editing)
internal._hudEditing = editing == true
if editing then
internal._closePopup()
internal._closeScreens()
end
internal._updateVisibility()
for _, widget in internal._VDOM do
if widget._isHud then
widget._editOutline.Visible = internal._hudEditing
end
end
end

table.insert(internal._systems, function()
internal._hudActive = internal._hudActiveState.value
local bar = internal._layers.HudEditorBar
local hint = widgets.label({
Size = UDim2.fromOffset(0, rowheight(internal._rootConfig)),
AutomaticSize = Enum.AutomaticSize.X,
BackgroundTransparency = 0,
Text = "  Drag elements to move them  ",
LayoutOrder = 1,
Parent = bar,
})
hint.BackgroundTransparency = 0
internal._theme(hint, { BackgroundColor3 = "BackgroundColor", BackgroundTransparency = "BackgroundTransparency" })
internal._buildButton(bar, "Done", function()
meteor.SetHudEditing(false)
end, { inline = true }).Instance.LayoutOrder = 2
end)

local function hudsize()
local hud = internal._layers.Hud
local scale = math.max(internal._rootConfig.HudScale or 1, 0.1)
local size = hud.AbsoluteSize / scale
if size.X <= 0 then
local camera = workspace.CurrentCamera
size = (if camera then camera.ViewportSize else Vector2.new(1280, 720)) / scale
end
return size, scale
end

local function applyhudposition(widget)
local holder = widget.Instance
local position = widget.state.position.value
local anchorx, anchory = position[1], position[2]
holder.AnchorPoint = Vector2.new(anchorx, anchory)
holder.Position = UDim2.new(anchorx, position[3], anchory, position[4])
if widget._onAlign then
widget._onAlign(anchorx)
end
end


local function setuphudelement(widget, holder)
widget._isHud = true
local outline = widgets.frame({
Name = "EditOutline",
Position = UDim2.fromOffset(-2, -2),
Size = UDim2.new(1, 4, 1, 4),
Visible = internal._hudEditing,
ZIndex = 0,
BackgroundTransparency = 0.85,
Parent = holder,
})
internal._theme(outline, { BackgroundColor3 = "AccentColor" })
local stroke = widgets.new("UIStroke", { Thickness = 1, Parent = outline })
internal._theme(stroke, { Color = "AccentColor" })
widget._editOutline = outline

widgets.connect(widget, holder.InputBegan, function(input)
if not internal._hudEditing or not widgets.isClick(input) then
return
end
local size, scale = hudsize()
local hud = internal._layers.Hud
local start = (holder.AbsolutePosition - hud.AbsolutePosition) / scale
local elementsize = holder.AbsoluteSize / scale
local topleft = start
widgets.beginDrag(input, function(delta)
topleft = Vector2.new(
math.clamp(start.X + delta.X / scale, 0, math.max(0, size.X - elementsize.X)),
math.clamp(start.Y + delta.Y / scale, 0, math.max(0, size.Y - elementsize.Y))
)
holder.AnchorPoint = Vector2.zero
holder.Position = UDim2.fromOffset(topleft.X, topleft.Y)
end, function()
local center = topleft + elementsize / 2
local anchorx = if center.X < size.X / 3 then 0 elseif center.X > size.X * 2 / 3 then 1 else 0.5
local anchory = if center.Y < size.Y / 3 then 0 elseif center.Y > size.Y * 2 / 3 then 1 else 0.5
local offsetx = topleft.X + anchorx * elementsize.X - anchorx * size.X
local offsety = topleft.Y + anchory * elementsize.Y - anchory * size.Y
widget.state.position:set({ anchorx, anchory, math.round(offsetx), math.round(offsety) })
end)
end)
end

local function hudgeneratestate(widget, defaultanchor, defaultoffset)
local anchor = widget.arguments.Anchor or defaultanchor or Vector2.new(0, 0)
local offset = widget.arguments.Offset or defaultoffset or Vector2.new(4, 4)
internal._defaultStates(widget, { position = { anchor.X, anchor.Y, offset.X, offset.Y } })
end

local function hudconfigpaths(widget)
local name = widget.arguments.Name
if name == nil then
return nil
end
return { position = "@Hud." .. name .. ".Position" }
end

--[=[
@class HudText
A HUD text element (MeteorTextHud). Always visible, even when the GUI is closed. Supports rich text;
use `Meteor.HudColor(n)` for Meteor's #0 - #3 text colours.

```lua
Meteor.HudText({"FPS", `FPS: {Meteor.HudColor(1)}{fps}</font>`, Vector2.new(0, 0), Vector2.new(4, 22)})
```

hasState = true
Arguments = { Name: string, Text: string, Anchor: Vector2?, Offset: Vector2? }
State = { position: State<{number}>? } -- { anchorX, anchorY, offsetX, offsetY }
]=]
internal.WidgetConstructor("HudText", {
hasState = true,
hasChildren = false,
Layer = "Hud",
Args = { Name = 1, Text = 2, Anchor = 3, Offset = 4 },
Generate = function(widget)
local holder = widgets.frame({ Name = "HudText", Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY })
local label2 = widgets.label({
Size = UDim2.fromOffset(0, 0),
AutomaticSize = Enum.AutomaticSize.XY,
RichText = true,
TextStrokeTransparency = 0.75,
TextXAlignment = Enum.TextXAlignment.Left,
ZIndex = 1,
Parent = holder,
})
internal._theme(label2, { TextColor3 = "HudTextColor" })
widget._label = label2
widget._onAlign = function(anchorx)
label2.TextXAlignment = if anchorx == 1 then Enum.TextXAlignment.Right elseif anchorx == 0.5 then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
end
setuphudelement(widget, holder)
return holder
end,
Update = function(widget)
widget._label.Text = tostring(widget.arguments.Text or "")
end,
GenerateState = function(widget)
hudgeneratestate(widget)
end,
UpdateState = applyhudposition,
ConfigPaths = hudconfigpaths,
})

--[=[
@within Meteor
@function HudColor
@param index number -- 0 white, 1 grey, 2 green, 3 red (Hud "text-colors")
@return string -- an opening rich text <font> tag
]=]
function meteor.HudColor(index)
local config = internal._rootConfig
local color = if index == 1 then config.HudSecondaryColor elseif index == 2 then config.HudPositiveColor elseif index == 3 then config.HudNegativeColor else config.HudTextColor
return `<font color="{widgets.colorToHex(color)}">`
end

local function stablehue(text)
local hash = 0
for index = 1, #text do
hash = (hash * 31 + string.byte(text, index)) % 1000003
end
return (hash % 360) / 360
end

--[=[
@class ActiveModules
The "Active Modules" HUD element (ActiveModulesHud): every enabled module, sorted, in rainbow / flat / random colours.

hasState = true
Arguments = {
Name: string? = "Active Modules",
Sort: ("Biggest" | "Smallest" | "Alphabetical")? = "Biggest",
ColorMode: ("Rainbow" | "Flat" | "Random")? = "Rainbow",
ShowInfo: boolean? = true,
ShowKeybind: boolean? = false,
FlatColor: Color3?,
Anchor: Vector2? = (1, 0),
Offset: Vector2? = (-4, 4),
RainbowSpeed: number? = 0.05,
RainbowSpread: number? = 0.01,
Background: boolean? = false,
}
]=]
internal.WidgetConstructor("ActiveModules", {
hasState = true,
hasChildren = false,
Layer = "Hud",
Args = { Name = 1, Sort = 2, ColorMode = 3, ShowInfo = 4, ShowKeybind = 5, FlatColor = 6, Anchor = 7, Offset = 8, RainbowSpeed = 9, RainbowSpread = 10, Background = 11 },
Generate = function(widget)
local holder = widgets.frame({ Name = "ActiveModules", Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY })
local layout = widgets.UIListLayout(holder, Enum.FillDirection.Vertical, 0)
widget._layout = layout
widget._lines = {}
widget._onAlign = function(anchorx)
layout.HorizontalAlignment = if anchorx == 1 then Enum.HorizontalAlignment.Right elseif anchorx == 0.5 then Enum.HorizontalAlignment.Center else Enum.HorizontalAlignment.Left
widget._signature = nil
end
setuphudelement(widget, holder)
return holder
end,
Update = function(widget)
widget._signature = nil
end,
GenerateState = function(widget)
hudgeneratestate(widget, Vector2.new(1, 0), Vector2.new(-4, 4))
end,
UpdateState = applyhudposition,
OnInsert = function(widget)
local arguments = widget.arguments
local config = internal._rootConfig
local showinfo = arguments.ShowInfo ~= false
local showkeybind = arguments.ShowKeybind == true
local secondary = widgets.colorToHex(config.HudSecondaryColor)


local entries = {}
for _, modulewidget2 in internal._modules do
if modulewidget2.state.isEnabled.value then
local text = modulewidget2._title
local plain = text
local info = modulewidget2.arguments.Info
if showinfo and info ~= nil and info ~= "" then
text ..= ` <font color="{secondary}">{info}</font>`
plain ..= " " .. info
end
local key = modulewidget2.state.keybind.value
if showkeybind and key ~= Enum.KeyCode.Unknown then
local keyname = widgets.keyName(key)
text ..= ` <font color="{secondary}">[{keyname}]</font>`
plain ..= ` [{keyname}]`
end
table.insert(entries, { title = modulewidget2._title, text = text, plain = plain })
end
end
if #entries == 0 and internal._hudEditing then
table.insert(entries, { title = "Active Modules", text = "Active Modules", plain = "Active Modules" })
end

local sort = arguments.Sort or "Biggest"
if sort == "Alphabetical" then
table.sort(entries, function(a, b)
return a.plain < b.plain
end)
else
for _, entry in entries do
entry.width = widgets.textWidth(entry.plain)
end
table.sort(entries, function(a, b)
if a.width == b.width then
return a.plain < b.plain
end
if sort == "Smallest" then
return a.width < b.width
end
return a.width > b.width
end)
end

local signatureparts = {}
for _, entry in entries do
table.insert(signatureparts, entry.text)
end
local signature = table.concat(signatureparts, "\n")
if signature ~= widget._signature then
widget._signature = signature
for _, line in widget._lines do
line:Destroy()
end
table.clear(widget._lines)
local anchorx = widget.state.position.value[1]
for index, entry in entries do
local line2 = widgets.label({
Name = "Line",
Size = UDim2.fromOffset(0, config.TextSize + 2),
AutomaticSize = Enum.AutomaticSize.X,
RichText = true,
Text = entry.text,
TextStrokeTransparency = 0.75,
TextXAlignment = if anchorx == 1 then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left,
LayoutOrder = index,
BackgroundTransparency = if arguments.Background then 0.8 else 1,
BackgroundColor3 = Color3.fromRGB(25, 25, 25),
ZIndex = 1,
Parent = widget.Instance,
})
line2.BackgroundTransparency = if arguments.Background then 0.8 else 1
internal._themed[line2].TextColor3 = nil
line2:SetAttribute("Title", entry.title)
table.insert(widget._lines, line2)
end
end


local colormode = arguments.ColorMode or "Rainbow"
local speed = arguments.RainbowSpeed or 0.05
local spread = arguments.RainbowSpread or 0.01
local base = (os.clock() * speed * 2) % 1
for index, line2 in widget._lines do
if colormode == "Flat" then
line2.TextColor3 = arguments.FlatColor or Color3.fromRGB(225, 25, 25)
elseif colormode == "Random" then
line2.TextColor3 = Color3.fromHSV(stablehue(line2:GetAttribute("Title") or ""), 0.8, 1)
else
line2.TextColor3 = Color3.fromHSV((base + index * spread * 5) % 1, 1, 1)
end
end
end,
ConfigPaths = hudconfigpaths,
})

--[=[
@class Image
An image (WTexture), e.g. a player's head in the Friends tab.

Arguments = { Image: string, Size: (number | Vector2)? }
]=]
internal.WidgetConstructor("Image", {
hasState = false,
hasChildren = false,
Args = { Image = 1, Size = 2 },
Generate = function()
return widgets.new("ImageLabel", { Name = "Image", BackgroundTransparency = 1, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Fit })
end,
Update = function(widget)
local arguments = widget.arguments
local size = arguments.Size or rowheight(widget.Config)
if type(size) == "number" then
size = Vector2.new(size, size)
end
widget.Instance.Size = UDim2.fromOffset(size.X, size.Y)
widget.Instance.Image = arguments.Image or ""
end,
})

--[=[
@within Meteor
@function PushNoSave

Widgets declared until the matching [Meteor.PopNoSave] are not saved in profiles.
]=]
function meteor.PushNoSave()
internal._noConfigDepth += 1
end

--[=[
@within Meteor
@function PopNoSave
]=]
function meteor.PopNoSave()
internal._noConfigDepth = math.max(0, internal._noConfigDepth - 1)
end

--[=[
@within Meteor
@function NameToTitle
@param name string -- "kill-aura"
@return string -- "Kill Aura"
]=]
meteor.NameToTitle = widgets.nameToTitle
meteor.KeyName = widgets.keyName


meteor.SliderNum = meteor.Slider
meteor.Combo = meteor.Dropdown
meteor.InputColor4 = meteor.ColorPicker
meteor.SeparatorText = meteor.Separator



--[=[
@within Meteor
@function ShowDemoWindow

Meteor Client 26.2, rebuilt with this library: the Modules, Config, GUI, HUD, Friends and Profiles tabs,
all 169 modules with their real descriptions and 1,397 settings generated from Meteor's source, the Search and
Favorites windows, the HUD (watermark, FPS, ping, speed, position, rotation, active modules) and saving.

These modules actually do something in Roblox: Speed, Flight, High Jump, Fullbright, Zoom, Time Changer, ESP and
Notifier. The rest only have their settings, since they are Minecraft specific.

```lua
Meteor.Init()
Meteor:Connect(Meteor.ShowDemoWindow)
```
]=]
meteor.ShowDemoWindow = (function(meteor)
local lighting = game:GetService("Lighting")
local players = game:GetService("Players")
local lp = players.LocalPlayer
local runservice = game:GetService("RunService")
local userinputservice = game:GetService("UserInputService")
local internal = meteor.Internal
local categories = {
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
local settings2 = {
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
local options2 = {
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
local extraoptions = {
BLOCKS = { "Andesite", "Coal Ore", "Cobblestone", "Cobweb", "Crying Obsidian", "Deepslate Diamond Ore", "Diamond Ore", "Diorite", "Dirt", "Granite", "Grass Block", "Nether Quartz Ore", "Netherite Block", "Netherrack", "Obsidian", "Redstone Ore", "Respawn Anchor", "Stone", "Stone Button", "Stone Slab", "Torch" },
EFFECTS = { "Strength" },
ENCHANTMENTS = { "Binding Curse", "Blast Protection", "Fire Protection", "Frost Walker", "Projectile Protection", "Protection" },
ENTITIES = { "Bee", "Cat", "Chicken", "Cow", "Donkey", "End Crystal", "Fox", "Hoglin", "Horse", "Item", "Llama", "Mooshroom", "Ocelot", "Panda", "Pig", "Player", "Rabbit", "Sheep", "Strider", "Turtle", "Warden", "Wither", "Wolf" },
ITEMS = { "Basalt", "Blackstone", "Charcoal", "Chicken", "Chorus Fruit", "Coal", "Copper Ore", "Diamond", "Diamond Axe", "Diamond Sword", "Enchanted Golden Apple", "Ghast Tear", "Glowstone", "Glowstone Dust", "Gold Nugget", "Gold Ore", "Golden Apple", "Golden Sword", "Iron Ore", "Magma Block", "Netherrack", "Poisonous Potato", "Pufferfish", "Quartz", "Raw Copper", "Raw Gold", "Raw Iron", "Rotten Flesh", "Soul Sand", "Soul Soil", "Spider Eye", "Suspicious Stew", "Trident" },
}
for setname, extra in extraoptions do
local list = options2[setname] or {}
options2[setname] = list
for _, value in extra do
if table.find(list, value) == nil then
table.insert(list, value)
end
end
table.sort(list)
end
local icons = { Combat = "C", Player = "P", Movement = "M", Render = "R", World = "W", Misc = "X" }
local functional = {
["speed"] = true,
["flight"] = true,
["high-jump"] = true,
["fullbright"] = true,
["zoom"] = true,
["time-changer"] = true,
["esp"] = true,
["notifier"] = true,
}
local fonts = { "RobotoMono", "Code", "BuilderSans", "Gotham", "SourceSans", "Arial", "Ubuntu", "Montserrat", "Nunito", "Arimo" }
local whitelistfeatures = {
{ key = "esp", title = "ESP Whitelist", description = "Only draw ESP on whitelisted players." },
{ key = "tracers", title = "Tracers Whitelist", description = "Only draw tracers to whitelisted players." },
{ key = "nametags", title = "Nametags Whitelist", description = "Only draw nametags for whitelisted players." },
{ key = "notifier", title = "Notifier Whitelist", description = "Only notify about whitelisted players." },
}
local theme2 = {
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
local demo = nil
local title = meteor.NameToTitle
local function ison(name)
local modulewidget = demo.modules[title(name)]
return modulewidget ~= nil and modulewidget.lastCycleTick ~= -1 and modulewidget.state.isEnabled.value == true
end
local function value(name, group, settingtitle, default)
local values = demo.values[title(name)]
local state = values and values[group .. "/" .. settingtitle]
if state == nil or state.value == nil then
return default
end
return state.value
end
local function getcharacter()
local char = lp.Character
local hum = char and char:FindFirstChildOfClass("Humanoid")
local root = char and char:FindFirstChild("HumanoidRootPart")
return char, hum, root
end
local info2 = {
["speed"] = function()
return value("speed", "General", "Mode")
end,
["flight"] = function()
return value("flight", "General", "Mode")
end,
["fullbright"] = function()
return value("fullbright", "General", "Mode")
end,
["zoom"] = function()
local zoom = value("zoom", "General", "Zoom")
return if zoom then string.format("%.1fx", zoom) else nil
end,
["esp"] = function()
return value("esp", "General", "Mode")
end,
["timer"] = function()
local multiplier = value("timer", "General", "Multiplier")
return if multiplier then string.format("%.2f", multiplier) else nil
end,
}
local memory = {}
local function restorespeed()
local saved = memory.speed
memory.speed = nil
if saved and saved.humanoid.Parent then
saved.humanoid.WalkSpeed = saved.walkSpeed
end
end
local function restorejump()
local saved = memory.jump
memory.jump = nil
if saved and saved.humanoid.Parent then
saved.humanoid.JumpPower = saved.jumpPower
saved.humanoid.JumpHeight = saved.jumpHeight
end
end
local function clearesp()
if memory.esp then
for _, highlight in memory.esp do
highlight:Destroy()
end
end
memory.esp = nil
end
local function step(deltatime)
local _, hum, root = getcharacter()
local camera = workspace.CurrentCamera
if ison("speed") and hum then
local saved = memory.speed
if saved == nil or saved.humanoid ~= hum then
restorespeed()
saved = { humanoid = hum, walkSpeed = hum.WalkSpeed }
memory.speed = saved
end
local factor
if value("speed", "General", "Mode") == "Strafe" then
factor = value("speed", "General", "Strafe Speed", 1.6) * 1.5
else
factor = value("speed", "General", "Vanilla Speed", 5.6) / 4.317
end
hum.WalkSpeed = saved.walkSpeed * factor
elseif memory.speed then
restorespeed()
end
if ison("high-jump") and hum then
local saved = memory.jump
if saved == nil or saved.humanoid ~= hum then
restorejump()
saved = { humanoid = hum, jumpPower = hum.JumpPower, jumpHeight = hum.JumpHeight }
memory.jump = saved
end
local multiplier = value("high-jump", "General", "Jump Multiplier", 1)
hum.JumpPower = saved.jumpPower * multiplier
hum.JumpHeight = saved.jumpHeight * multiplier * multiplier
elseif memory.jump then
restorejump()
end
if ison("flight") and hum and root then
local speed = value("flight", "General", "Speed", 0.1) * 500
local move = hum.MoveDirection * speed
local verticalspeed = if value("flight", "General", "Vertical Speed Match", false) then speed else speed * 0.6
local vertical = workspace.Gravity * deltatime * 0.5
if userinputservice:GetFocusedTextBox() == nil then
if userinputservice:IsKeyDown(Enum.KeyCode.Space) then
vertical += verticalspeed
end
if not value("flight", "General", "No Sneak", false) and userinputservice:IsKeyDown(Enum.KeyCode.LeftControl) then
vertical -= verticalspeed
end
end
root.AssemblyLinearVelocity = Vector3.new(move.X, vertical, move.Z)
end
if ison("fullbright") then
if memory.fullbright == nil then
memory.fullbright = {
Ambient = lighting.Ambient,
OutdoorAmbient = lighting.OutdoorAmbient,
Brightness = lighting.Brightness,
GlobalShadows = lighting.GlobalShadows,
FogEnd = lighting.FogEnd,
}
end
local level = 1
if value("fullbright", "General", "Mode") == "Luminance" then
level = math.clamp(value("fullbright", "General", "Minimum Light Level", 8) / 15, 0, 1)
end
lighting.Ambient = Color3.new(level, level, level)
lighting.OutdoorAmbient = Color3.new(level, level, level)
lighting.Brightness = 1 + level
lighting.GlobalShadows = false
lighting.FogEnd = 100000
elseif memory.fullbright then
for property, saved in memory.fullbright do
(lighting :: any)[property] = saved
end
memory.fullbright = nil
end
if ison("time-changer") then
if memory.time == nil then
memory.time = lighting.ClockTime
end
lighting.ClockTime = ((value("time-changer", "General", "Time", 0) / 1000) + 6) % 24
elseif memory.time then
lighting.ClockTime = memory.time
memory.time = nil
end
if camera then
if ison("zoom") then
if memory.zoom == nil then
memory.zoom = camera.FieldOfView
end
local target = memory.zoom / math.max(value("zoom", "General", "Zoom", 6), 1)
if value("zoom", "General", "Smooth", true) then
camera.FieldOfView += (target - camera.FieldOfView) * math.min(1, deltatime * 10)
else
camera.FieldOfView = target
end
elseif memory.zoom then
camera.FieldOfView = memory.zoom
memory.zoom = nil
end
end
if ison("esp") then
memory.esp = memory.esp or {}
local seen = {}
local fillopacity = value("esp", "General", "Fill Opacity", 0.3)
local shapemode = value("esp", "General", "Shape Mode", "Both")
local ignoreself = value("esp", "General", "Ignore Self", true)
local playerscolor = value("esp", "Colors", "Players Color", Color3.new(1, 1, 1))
local friendcolors = value("esp", "Colors", "Show Friend Colors", true)
local friendcolor = internal._rootConfig.FriendColor
local whitelistmode = value("esp", "General", "Whitelist Mode", "Off")
local function whitelistallows(player)
if whitelistmode == "Off" then
return true
end
local listed = meteor.IsWhitelisted(player)
if whitelistmode == "Only" then
return listed
end
return not listed
end
for _, player in players:GetPlayers() do
local char = player.Character
if char and (player ~= lp or not ignoreself) and whitelistallows(player) then
local highlight = memory.esp[player]
if highlight == nil or highlight.Parent ~= char then
if highlight then
highlight:Destroy()
end
highlight = Instance.new("Highlight")
highlight.Name = "MeteorESP"
highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
highlight.Adornee = char
highlight.Parent = char
memory.esp[player] = highlight
end
local color = if friendcolors and meteor.IsFriend(player) then friendcolor else playerscolor
highlight.FillColor = color
highlight.OutlineColor = color
highlight.FillTransparency = if shapemode == "Lines" then 1 else 1 - fillopacity
highlight.OutlineTransparency = if shapemode == "Sides" then 1 else 0
seen[player] = true
end
end
for player, highlight in memory.esp do
if not seen[player] then
highlight:Destroy()
memory.esp[player] = nil
end
end
elseif memory.esp then
clearesp()
end
if demo.pendingScale and internal._drag == nil then
meteor.UpdateGlobalConfig({ Scale = demo.pendingScale })
demo.pendingScale = nil
end
local stats = demo.stats
stats.frames += 1
stats.elapsed += deltatime
if stats.elapsed >= 0.5 then
stats.fps = math.round(stats.frames / stats.elapsed)
stats.frames = 0
stats.elapsed = 0
stats.tps = math.round(workspace:GetRealPhysicsFPS() * 10) / 10
stats.ping = math.round(lp:GetNetworkPing() * 1000)
end
stats.speed = if root then Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude else 0
if camera then
local position = camera.CFrame.Position
local look = camera.CFrame.LookVector
stats.position = Vector3.new(math.floor(position.X), math.floor(position.Y), math.floor(position.Z))
stats.yaw = math.deg(math.atan2(-look.X, look.Z))
stats.pitch = -math.deg(math.asin(math.clamp(look.Y, -1, 1)))
end
end
local function notify(message)
meteor.ChatInfo(message)
end
local function onplayerjoinleave(player, joined)
if not ison("notifier") or player == lp then
return
end
local mode = value("notifier", "Joins/Leaves", "Player Joins Leaves", "None")
if mode == "Both" or (joined and mode == "Joins") or (not joined and mode == "Leaves") then
local verb = if joined then `<font color="#55FF55">joined</font>` else `<font color="#FF5555">left</font>`
notify(`<font color="#FFFFFF">{player.Name}</font> {verb} the game.`)
end
end
local function onvisualrange(player, spawned)
if not ison("notifier") or player == lp or not value("notifier", "Visual Range", "Visual Range", false) then
return
end
local event = value("notifier", "Visual Range", "Event", "Both")
if event ~= "Both" and (event == "Spawn") ~= spawned then
return
end
local whitelistmode = value("notifier", "Visual Range", "Whitelist Mode", "Off")
if whitelistmode == "Only" and not meteor.IsWhitelisted(player) then
return
elseif whitelistmode == "Ignore" and meteor.IsWhitelisted(player) then
return
end
notify(`<font color="#FFFFFF">{player.Name}</font> has {if spawned then "entered" else "left"} your visual range.`)
end
internal._profilesDirty = true
local function refreshprofiles(force)
if demo == nil then
return
end
if not force and not internal._profilesDirty then
return
end
internal._profilesDirty = false
demo.profilesLoading = false
demo.profiles = meteor.GetProfiles()
end
local function setupdemo()
demo = {
values = {},
modules = {},
profiles = {},
profilesLoading = false,
stats = { frames = 0, elapsed = 0, fps = 0, tps = 0, ping = 0, speed = 0, position = Vector3.zero, yaw = 0, pitch = 0 },
}
local moduletitles = {}
for _, category in categories do
for _, entry in category.Modules do
table.insert(moduletitles, title(entry[1]))
end
end
table.sort(moduletitles)
options2.MODULES = moduletitles
local config = {
customFont = meteor.State(true),
font = meteor.State("RobotoMono"),
rainbowSpeed = meteor.State(0.5),
friendColor = meteor.State(internal._rootConfig.FriendColor),
hiddenModules = meteor.State({}),
moduleSearchCount = meteor.State(8),
chatFeedback = meteor.State(true),
showTooltips = meteor.State(true),
openGui = meteor.State(Enum.KeyCode.Semicolon),
mobileButton = meteor.State("Auto"),
}
demo.config = config
local function applyfont()
local font = Enum.Font.SourceSans
if config.customFont.value then
local ok, custom = pcall(function()
return (Enum.Font :: any)[config.font.value]
end)
font = if ok and custom then custom else Enum.Font.RobotoMono
end
meteor.UpdateGlobalConfig({ TextFont = font, TitleFont = font })
end
config.customFont:onChange(applyfont)
config.font:onChange(applyfont)
config.rainbowSpeed:onChange(function(speed)
meteor.UpdateGlobalConfig({ RainbowSpeed = speed })
end)
config.friendColor:onChange(function(color)
meteor.UpdateGlobalConfig({ FriendColor = color })
end)
config.moduleSearchCount:onChange(function(count)
meteor.UpdateGlobalConfig({ ModuleSearchCount = count })
end)
config.chatFeedback:onChange(function(enabled)
meteor.UpdateGlobalConfig({ ChatFeedback = enabled })
end)
config.showTooltips:onChange(function(enabled)
meteor.UpdateGlobalConfig({ ShowTooltips = enabled })
end)
config.openGui:onChange(function(key)
meteor.UpdateGlobalConfig({ ToggleKey = key })
end)
config.mobileButton:onChange(function(mode)
meteor.UpdateGlobalConfig({ ShowMobileButton = if mode == "Always" then true elseif mode == "Never" then false else "Auto" })
end)
local gui = {
themeName = meteor.State("Meteor"),
scale = meteor.State(1),
moduleAlignment = meteor.State("Center"),
categoryIcons = meteor.State(false),
modulesHelpText = meteor.State(true),
hideHud = meteor.State(false),
}
demo.gui = gui
gui.themeName:onChange(function(name)
meteor.SetTheme(name)
end)
gui.scale:onChange(function(scale)
demo.pendingScale = scale
end)
gui.moduleAlignment:onChange(function(alignment)
meteor.UpdateGlobalConfig({ ModuleAlignment = alignment })
end)
gui.categoryIcons:onChange(function(enabled)
meteor.UpdateGlobalConfig({ CategoryIcons = enabled })
end)
gui.modulesHelpText:onChange(function(enabled)
meteor.UpdateGlobalConfig({ ModulesHelpText = enabled })
end)
gui.hideHud:onChange(function(enabled)
meteor.UpdateGlobalConfig({ HideHud = enabled })
end)
demo.theme = {}
for _, group in theme2 do
for _, entry in group[2] do
for index = 2, 3 do
local key = entry[index]
if key and demo.theme[key] == nil then
local state = internal._newState(meteor.TemplateConfig.colorMeteor[key])
state:onChange(function(newvalue)
meteor.UpdateGlobalConfig({ [key] = newvalue })
end)
demo.theme[key] = state
end
end
end
end
internal._syncThemeStates = function()
for key, state in demo.theme do
local current = internal._rootConfig[key]
if state.value ~= current then
state:set(current)
end
end
end
internal._themeNameState = gui.themeName
local hud = {
textScale = meteor.State(1),
watermark = meteor.State(true),
fps = meteor.State(true),
tps = meteor.State(true),
ping = meteor.State(true),
speed = meteor.State(true),
activeModules = meteor.State(true),
position = meteor.State(true),
rotation = meteor.State(true),
sort = meteor.State("Biggest"),
moduleInfo = meteor.State(true),
showKeybind = meteor.State(false),
colorMode = meteor.State("Rainbow"),
flatColor = meteor.State(Color3.fromRGB(225, 25, 25)),
rainbowSpeed = meteor.State(0.05),
rainbowSpread = meteor.State(0.01),
background = meteor.State(false),
}
demo.hud = hud
hud.textScale:onChange(function(scale)
meteor.UpdateGlobalConfig({ HudScale = scale })
end)
demo.whitelist = {}
for _, feature in whitelistfeatures do
local state = meteor.State(meteor.IsWhitelistEnabled(feature.key))
meteor.RegisterConfig("@Whitelist.Feature." .. feature.key, state)
state:onChange(function(enabled)
meteor.SetWhitelistEnabled(feature.key, enabled)
end)
demo.whitelist[feature.key] = state
end
demo.forms = {
friendName = meteor.State(""),
profileName = meteor.State(""),
}
table.insert(internal._connections, runservice.RenderStepped:Connect(function(deltatime)
local ok, result = pcall(step, deltatime)
if not ok and result ~= demo.lastError then
demo.lastError = result
warn("[Meteor demo] " .. tostring(result))
end
end))
local function watchcharacter(player)
if player == lp then
return
end
table.insert(internal._connections, player.CharacterAdded:Connect(function()
onvisualrange(player, true)
end))
table.insert(internal._connections, player.CharacterRemoving:Connect(function()
onvisualrange(player, false)
end))
end
for _, player in players:GetPlayers() do
watchcharacter(player)
end
table.insert(internal._connections, players.PlayerAdded:Connect(function(player)
onplayerjoinleave(player, true)
watchcharacter(player)
end))
table.insert(internal._connections, players.PlayerRemoving:Connect(function(player)
onplayerjoinleave(player, false)
end))
refreshprofiles()
demo.profiles = meteor.GetProfiles()
end
local function rendersetting(spec)
local kind, name, description = spec[1], spec[2], spec[3]
local settingtitle = title(name)
meteor.PushId(name)
local state
if kind == "bool" then
state = meteor.State(spec[4])
meteor.Checkbox({ settingtitle, description }, { isChecked = state })
elseif kind == "int" or kind == "double" then
state = meteor.State(spec[4])
local increment = if kind == "int" then 1 else 0
meteor.Slider({ settingtitle, increment, spec[5], spec[6], spec[9], description, spec[7], spec[8] }, { number = state })
elseif kind == "enum" then
state = meteor.State(spec[5])
meteor.Dropdown({ settingtitle, spec[4], description }, { value = state })
elseif kind == "color" then
state = meteor.State(Color3.fromRGB(spec[4], spec[5], spec[6]))
local transparency = meteor.State(1 - spec[7] / 255)
meteor.ColorPicker({ settingtitle, true, description }, { color = state, transparency = transparency })
elseif kind == "text" then
state = meteor.State(spec[4])
meteor.InputText({ settingtitle, nil, description }, { text = state })
elseif kind == "key" then
state = meteor.State(Enum.KeyCode.Unknown)
meteor.Keybind({ settingtitle, description }, { key = state })
elseif kind == "list" then
state = meteor.State(table.clone(spec[5]))
meteor.List({ settingtitle, options2[spec[4]] or spec[5], description }, { selected = state })
end
meteor.PopId()
return settingtitle, state
end
local function rendermodule(entry, hidden)
local name, description = entry[1], entry[2]
local moduletitle = title(name)
if hidden[moduletitle] then
return
end
meteor.PushId(name)
local info = info2[name]
local modulewidget = meteor.Module({ name, description, if info then info() else nil })
demo.modules[moduletitle] = modulewidget
local spec = settings2[name]
if spec then
if modulewidget._demoSearchTitles == nil then
modulewidget._demoSearchTitles = true
for _, group in spec do
for _, setting in group[2] do
modulewidget._settingTitles[title(setting[2])] = true
end
end
end
if functional[name] or modulewidget.isScreenOpen() then
local values = demo.values[moduletitle]
if values == nil then
values = {}
demo.values[moduletitle] = values
end
for _, group in spec do
meteor.PushId(group[1])
meteor.Group({ group[1] })
for _, setting in group[2] do
local settingtitle, state = rendersetting(setting)
values[group[1] .. "/" .. settingtitle] = state
end
meteor.End()
meteor.PopId()
end
end
end
meteor.End()
meteor.PopId()
end
local function modulestab()
local hidden = {}
for _, moduletitle in demo.config.hiddenModules.value do
hidden[moduletitle] = true
end
for _, category in categories do
meteor.PushId(category.Name)
meteor.Window({ category.Name, nil, nil, icons[category.Name] })
for _, entry in category.Modules do
rendermodule(entry, hidden)
end
meteor.End()
meteor.PopId()
end
meteor.SearchWindow({ nil, "S" })
meteor.FavoritesWindow({ nil, "F" })
if internal._rootConfig.ModulesHelpText then
meteor.Text({ "Left click - Toggle module" })
meteor.Text({ "Right click - Open module settings" })
if userinputservice.TouchEnabled then
meteor.Text({ "Hold - Open module settings" })
end
end
end
local function configtab()
local config = demo.config
meteor.Window({ "Config", 470, nil, nil, true })
meteor.Group({ "Visual" })
meteor.Checkbox({ "Custom Font", "Use a custom font." }, { isChecked = config.customFont })
if config.customFont.value then
meteor.Dropdown({ "Font", fonts, "Custom font to use." }, { value = config.font })
end
meteor.Slider({ "Rainbow Speed", 0, 0, nil, 3, "The global rainbow speed.", 0, 5 }, { number = config.rainbowSpeed })
meteor.ColorPicker({ "Friend Color", false, "The color used to show friends." }, { color = config.friendColor })
meteor.End()
meteor.Group({ "Modules" })
meteor.List({ "Hidden Modules", options2.MODULES, "Prevent these modules from being rendered as options in the clickgui." }, { selected = config.hiddenModules })
meteor.Slider({ "Module Search Count", 1, 1, 20, 0, "Amount of modules and settings to be shown in the module search bar.", 1, 12 }, { number = config.moduleSearchCount })
meteor.End()
meteor.Group({ "Chat" })
meteor.Checkbox({ "Chat Feedback", "Sends chat feedback when meteor performs certain actions." }, { isChecked = config.chatFeedback })
meteor.End()
meteor.Group({ "Misc" })
meteor.Keybind({ "Open GUI", "The key that opens and closes the click GUI." }, { key = config.openGui })
meteor.Dropdown({ "Mobile Button", { "Auto", "Always", "Never" }, "Shows a button that opens the GUI, for touch screens." }, { value = config.mobileButton })
meteor.Checkbox({ "Tooltips", "Shows setting descriptions when hovering them." }, { isChecked = config.showTooltips })
meteor.Checkbox({ "Autosave", "Saves your config automatically." }, { isChecked = internal._autosave })
meteor.Slider({ "Autosave Interval", 1, 5, 600, 0, "Seconds between autosaves.", 5, 120 }, { number = internal._autosaveInterval })
meteor.End()
meteor.End()
end
local function guitab()
local gui = demo.gui
meteor.Window({ "GUI", 520, nil, nil, true })
meteor.PushNoSave()
meteor.SameLine({ 4 })
meteor.Text({ "Theme:" })
meteor.Dropdown({ nil, meteor.ThemeOrder }, { value = gui.themeName })
meteor.End()
meteor.SameLine({ 4 })
if meteor.Button({ "Reset Layout" }).clicked() then
meteor.ResetLayout()
end
if meteor.Button({ "Reset Colors" }).clicked() then
for _, state in demo.theme do
state:reset()
end
gui.themeName:set("Meteor")
end
if meteor.Button({ "Copy", nil, nil, "Copy config" }).clicked() then
internal._openTextScreen("Copy GUI", meteor.ExportConfig("GUI"), nil)
end
if meteor.Button({ "Paste", nil, nil, "Paste config" }).clicked() then
internal._openTextScreen("Paste GUI", "", function(text)
return meteor.ImportConfig(text, "GUI")
end)
end
meteor.End()
meteor.PopNoSave()
meteor.Group({ "General" })
meteor.Slider({ "Scale", 0, 0.1, nil, 3, "Scale of the GUI.", 0.1, 4 }, { number = gui.scale })
meteor.Dropdown({ "Module Alignment", { "Left", "Center", "Right" }, "How module titles are aligned." }, { value = gui.moduleAlignment })
meteor.Checkbox({ "Category Icons", "Adds item icons to module categories." }, { isChecked = gui.categoryIcons })
meteor.Checkbox({ "Modules Help Text", "Toggle help text in the modules screen." }, { isChecked = gui.modulesHelpText })
meteor.Checkbox({ "Hide HUD", "Hide HUD when in GUI." }, { isChecked = gui.hideHud })
meteor.End()
for _, group in theme2 do
meteor.PushId(group[1])
meteor.Group({ group[1] })
for _, entry in group[2] do
meteor.PushId(entry[2])
local transparency = if entry[3] then demo.theme[entry[3]] else nil
meteor.ColorPicker({ entry[1], entry[3] ~= nil, entry[4] }, { color = demo.theme[entry[2]], transparency = transparency })
meteor.PopId()
end
meteor.End()
meteor.PopId()
end
meteor.End()
end
local function hudtab()
local hud = demo.hud
meteor.Window({ "HUD", 470, nil, nil, true })
meteor.Group({ "General" })
meteor.Slider({ "Text Scale", 0, 0.5, 3, 2, "Scale of the HUD.", 0.5, 3 }, { number = hud.textScale })
meteor.End()
meteor.Group({ "Elements" })
meteor.Checkbox({ "Watermark", "Displays the Meteor watermark." }, { isChecked = hud.watermark })
meteor.Checkbox({ "FPS", "Displays your frames per second." }, { isChecked = hud.fps })
meteor.Checkbox({ "TPS", "Displays the physics ticks per second." }, { isChecked = hud.tps })
meteor.Checkbox({ "Ping", "Displays your ping." }, { isChecked = hud.ping })
meteor.Checkbox({ "Speed", "Displays your horizontal speed." }, { isChecked = hud.speed })
meteor.Checkbox({ "Position", "Displays your camera position." }, { isChecked = hud.position })
meteor.Checkbox({ "Rotation", "Displays your camera direction." }, { isChecked = hud.rotation })
meteor.Checkbox({ "Active Modules", "Displays your active modules." }, { isChecked = hud.activeModules })
meteor.End()
if hud.activeModules.value then
meteor.Group({ "Active Modules" })
meteor.Dropdown({ "Sort", { "Alphabetical", "Biggest", "Smallest" }, "How to sort active modules." }, { value = hud.sort })
meteor.Checkbox({ "Module Info", "Shows info from the module next to the name in the active modules list." }, { isChecked = hud.moduleInfo })
meteor.Checkbox({ "Show Keybind", "Shows the module's keybind next to its name." }, { isChecked = hud.showKeybind })
meteor.Checkbox({ "Background", "Displays background." }, { isChecked = hud.background })
meteor.Dropdown({ "Color Mode", { "Flat", "Random", "Rainbow" }, "What color to use for active modules." }, { value = hud.colorMode })
if hud.colorMode.value == "Flat" then
meteor.ColorPicker({ "Flat Color", false, "Color for flat color mode." }, { color = hud.flatColor })
elseif hud.colorMode.value == "Rainbow" then
meteor.Slider({ "Rainbow Speed", 0, 0, nil, 3, "Rainbow speed of rainbow color mode.", 0, 0.1 }, { number = hud.rainbowSpeed })
meteor.Slider({ "Rainbow Spread", 0, 0.001, 0.05, 3, "Rainbow spread of rainbow color mode.", 0.001, 0.05 }, { number = hud.rainbowSpread })
end
meteor.End()
end
meteor.Separator()
if meteor.Button({ "Edit" }).clicked() then
meteor.SetHudEditing(true)
end
meteor.SameLine({ 4 })
if meteor.Button({ "Clear", "Confirm" }).clicked() then
for key, state in hud do
if typeof(state.value) == "boolean" and key ~= "moduleInfo" and key ~= "showKeybind" and key ~= "background" then
state:set(false)
end
end
end
if meteor.Button({ "Reset to default elements", "Confirm" }).clicked() then
for _, state in hud do
state:reset()
end
meteor.ResetConfig("@Hud")
end
meteor.End()
meteor.Separator()
meteor.Checkbox({ "Active" }, { isChecked = internal._hudActiveState })
meteor.End()
end
local function friendstab()
local forms = demo.forms
meteor.Window({ "Friends", 420, nil, nil, true })
meteor.Group({ "Whitelist" })
for _, friend in meteor.GetWhitelist() do
meteor.PushId(friend.name)
meteor.SameLine({ 6, "SpaceBetween" })
meteor.SameLine({ 6 })
meteor.Image({ if friend.id then `rbxthumb://type=AvatarHeadShot&id={friend.id}&w=48&h=48` else "", 32 })
meteor.Text({ friend.name })
meteor.End()
if meteor.Minus({ "Remove" }).clicked() then
meteor.RemoveWhitelist(friend.name)
end
meteor.End()
meteor.PopId()
end
if #meteor.GetWhitelist() == 0 then
meteor.Text({ "No entries yet.", "Secondary" })
end
meteor.End()
meteor.PushNoSave()
meteor.SameLine({ 4 })
meteor.InputText({ nil, "Username or user id" }, { text = forms.friendName })
if meteor.Plus({ "Add" }).clicked() then
if meteor.AddWhitelist(forms.friendName.value) then
forms.friendName:set("")
end
end
meteor.End()
meteor.PopNoSave()
meteor.Group({ "Features" })
for _, feature in whitelistfeatures do
meteor.Checkbox({ feature.title, feature.description }, { isChecked = demo.whitelist[feature.key] })
end
meteor.End()
meteor.End()
end
local function profilestab()
local forms = demo.forms
refreshprofiles()
meteor.Window({ "Profiles", 470, nil, nil, true })
for _, name in demo.profiles do
meteor.PushId(name)
meteor.SameLine({ 4, "SpaceBetween" })
meteor.Text({ name })
meteor.SameLine({ 4 })
if meteor.Button({ "Save", "Confirm" }).clicked() then
task.spawn(function()
local ok, message = meteor.SaveProfile(name)
refreshprofiles(true)
meteor.Notify("Profiles", if ok then `Saved "{name}".` else message, 3)
end)
end
if meteor.Button({ "Load" }).clicked() then
task.spawn(function()
local ok, message = meteor.LoadProfile(name)
refreshprofiles(true)
meteor.Notify("Profiles", if ok then `Loaded "{name}". {message or ""}` else message, 3)
end)
end
if meteor.Button({ "Export" }).clicked() then
task.spawn(function()
local storage = internal._getStorage()
local ok, data = pcall(storage.Load, storage, name)
if ok and type(data) == "string" then
internal._openTextScreen(`Export {name}`, data, nil)
end
end)
end
if meteor.Minus({ "Delete", true }).clicked() then
task.spawn(function()
meteor.DeleteProfile(name)
refreshprofiles(true)
end)
end
meteor.End()
meteor.End()
meteor.PopId()
end
if #demo.profiles == 0 then
meteor.Text({ if demo.profilesLoading then "Loading..." else "No profiles yet.", "Secondary" })
end
meteor.Separator()
meteor.PushNoSave()
meteor.SameLine({ 4 })
meteor.InputText({ nil, "Profile name" }, { text = forms.profileName })
if meteor.Button({ "Create", nil, nil, "Create new profile" }).clicked() then
local name = forms.profileName.value
task.spawn(function()
local ok, message = meteor.SaveProfile(name)
if ok then
forms.profileName:set("")
end
refreshprofiles(true)
meteor.Notify("Profiles", if ok then `Created "{name}".` else message, 3)
end)
end
if meteor.Button({ "Import", nil, nil, "Import profile" }).clicked() then
internal._openTextScreen("Import Profile", "", function(text)
return meteor.ImportConfig(text)
end)
end
meteor.End()
meteor.PopNoSave()
meteor.End()
end
local function hudelements()
local hud = demo.hud
local stats = demo.stats
local grey = meteor.HudColor(1)
local lineheight = internal._rootConfig.TextSize + 2
local y = 4
if hud.watermark.value then
meteor.HudText({ "Watermark", `Meteor Client {grey}{meteor.Version}</font>`, Vector2.new(0, 0), Vector2.new(4, y) })
end
y += lineheight
if hud.fps.value then
meteor.HudText({ "FPS", `FPS: {grey}{stats.fps}</font>`, Vector2.new(0, 0), Vector2.new(4, y) })
end
y += lineheight
if hud.tps.value then
meteor.HudText({ "TPS", `TPS: {grey}{stats.tps}</font>`, Vector2.new(0, 0), Vector2.new(4, y) })
end
y += lineheight
if hud.ping.value then
meteor.HudText({ "Ping", `Ping: {grey}{stats.ping}</font>`, Vector2.new(0, 0), Vector2.new(4, y) })
end
y += lineheight
if hud.speed.value then
meteor.HudText({ "Speed", `Speed: {grey}{string.format("%.1f", stats.speed)}</font>`, Vector2.new(0, 0), Vector2.new(4, y) })
end
if hud.activeModules.value then
meteor.ActiveModules({
"Active Modules",
hud.sort.value,
hud.colorMode.value,
hud.moduleInfo.value,
hud.showKeybind.value,
hud.flatColor.value,
Vector2.new(1, 0),
Vector2.new(-4, 4),
hud.rainbowSpeed.value,
hud.rainbowSpread.value,
hud.background.value,
})
end
if hud.position.value then
local position = stats.position
meteor.HudText({ "Position", `Pos: {grey}{position.X}, {position.Y}, {position.Z}</font>`, Vector2.new(1, 1), Vector2.new(-4, -4) })
end
if hud.rotation.value then
local yaw = stats.yaw
local direction = if yaw >= -45 and yaw < 45 then "South +Z" elseif yaw >= 45 and yaw < 135 then "West -X" elseif yaw >= -135 and yaw < -45 then "East +X" else "North -Z"
meteor.HudText({ "Rotation", `{direction} {grey}({string.format("%.1f", yaw)}, {string.format("%.1f", stats.pitch)})</font>`, Vector2.new(1, 1), Vector2.new(-4, -4 - lineheight) })
end
end
return function()
if demo == nil then
setupdemo()
end
meteor.Tab({ "Modules" })
modulestab()
meteor.End()
meteor.Tab({ "Config" })
configtab()
meteor.End()
meteor.Tab({ "GUI" })
guitab()
meteor.End()
meteor.Tab({ "HUD" })
hudtab()
meteor.End()
meteor.Tab({ "Friends" })
friendstab()
meteor.End()
meteor.Tab({ "Profiles" })
profilestab()
meteor.End()
hudelements()
end
end)(meteor)

local oldinit = meteor.Init
function meteor.Init(...)
local env = _G
if type(getgenv) == "function" then
local ok, result = pcall(getgenv)
if ok and type(result) == "table" then env = result end
end
local old = env.__meteor_demo_instance
if old and old ~= meteor and old.Internal and old.Internal._started then
pcall(old.Shutdown)
end
local result = oldinit(...)
pcall(function() env.__meteor_demo_instance = meteor end)
return result
end

return meteor
