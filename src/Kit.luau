--!strict
-- Small component kit: every card, button, segment and label in Optic comes from here,
-- so spacing, borders and hover behaviour stay consistent across pages.
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent.Theme)
local Color, Font, Text, Space, Radius = Theme.Color, Theme.Font, Theme.Text, Theme.Space, Theme.Radius
local Kit = {}

local fade = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

function Kit.make(class: string, properties: {[string]: any}, parent: Instance?): any
    local object = Instance.new(class) :: any
    for name, value in properties do object[name] = value end
    if parent then object.Parent = parent end
    return object
end
local make = Kit.make

function Kit.corner(object: Instance, radius: number?)
    make("UICorner", {CornerRadius = UDim.new(0, radius or Radius.md)}, object)
end

function Kit.padding(object: Instance, vertical: number, horizontal: number?)
    local x = UDim.new(0, horizontal or vertical)
    local y = UDim.new(0, vertical)
    return make("UIPadding", {PaddingTop = y, PaddingBottom = y, PaddingLeft = x, PaddingRight = x}, object)
end

function Kit.list(object: Instance, gap: number?, horizontal: boolean?, properties: {[string]: any}?): UIListLayout
    local layout = make("UIListLayout", {Padding = UDim.new(0, gap or 0), SortOrder = Enum.SortOrder.LayoutOrder,
        FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
        VerticalAlignment = if horizontal then Enum.VerticalAlignment.Center else Enum.VerticalAlignment.Top}, object)
    for name, value in properties or {} do (layout :: any)[name] = value end
    return layout
end

function Kit.stroke(object: Instance, color: Color3?, transparency: number?): UIStroke
    return make("UIStroke", {Color = color or Color.line, Thickness = 1, Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, object)
end

-- Lets one child absorb the free space of a horizontal or vertical list.
function Kit.fill(object: Instance)
    make("UIFlexItem", {FlexMode = Enum.UIFlexMode.Fill}, object)
end

-- Text presets: {font, size, color}.
local styles = {
    body = {Font.regular, Text.body, Color.text},
    muted = {Font.regular, 13, Color.muted},
    quiet = {Font.regular, Text.small, Color.quiet},
    caption = {Font.medium, Text.small, Color.muted},
    tiny = {Font.medium, Text.tiny, Color.quiet},
    title = {Font.medium, Text.title, Color.text},
    heading = {Font.bold, Text.heading, Color.text},
    value = {Font.medium, Text.value, Color.text},
    mono = {Font.mono, Text.small, Color.quiet},
}

-- A full-width paragraph that grows to fit its wrapped text.
function Kit.text(parent: Instance, text: string, style: string?, properties: {[string]: any}?): TextLabel
    local preset = styles[style or "body"]
    local label = make("TextLabel", {BackgroundTransparency = 1, Text = text, Font = preset[1], TextSize = preset[2],
        TextColor3 = preset[3], TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y}, parent)
    for name, value in properties or {} do (label :: any)[name] = value end
    return label
end

-- A single-line label sized to its text, for use inside horizontal rows.
function Kit.inline(parent: Instance, text: string, style: string?, properties: {[string]: any}?): TextLabel
    local label = Kit.text(parent, text, style, {TextWrapped = false, Size = UDim2.new(),
        AutomaticSize = Enum.AutomaticSize.XY, TextYAlignment = Enum.TextYAlignment.Center})
    for name, value in properties or {} do (label :: any)[name] = value end
    return label
end

-- A single-line label that takes the remaining row width and truncates.
function Kit.flexText(parent: Instance, text: string, style: string?, height: number, properties: {[string]: any}?): TextLabel
    local label = Kit.text(parent, text, style, {TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd,
        AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.new(0, 0, 0, height), TextYAlignment = Enum.TextYAlignment.Center})
    Kit.fill(label)
    for name, value in properties or {} do (label :: any)[name] = value end
    return label
end

function Kit.frame(parent: Instance, properties: {[string]: any}?): Frame
    local frame = make("Frame", {BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y}, parent)
    for name, value in properties or {} do (frame :: any)[name] = value end
    return frame
end

-- Horizontal row with vertically centered children.
function Kit.row(parent: Instance, gap: number?, height: number?, properties: {[string]: any}?): Frame
    local row = Kit.frame(parent, {Size = UDim2.new(1, 0, 0, height or 0),
        AutomaticSize = if height then Enum.AutomaticSize.None else Enum.AutomaticSize.Y})
    Kit.list(row, gap or Space.sm, true)
    for name, value in properties or {} do (row :: any)[name] = value end
    return row
end

-- The single card surface used everywhere: hairline border, soft radius, roomy padding.
function Kit.card(parent: Instance, gap: number?, properties: {[string]: any}?, vertical: number?): Frame
    local card = make("Frame", {BackgroundColor3 = Color.surface, BorderSizePixel = 0, Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y}, parent)
    Kit.corner(card, Radius.lg); Kit.stroke(card); Kit.padding(card, vertical or Space.lg, Space.lg)
    Kit.list(card, gap or Space.md)
    for name, value in properties or {} do (card :: any)[name] = value end
    return card
end

function Kit.divider(parent: Instance, order: number?): Frame
    return make("Frame", {BackgroundColor3 = Color.line, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1),
        LayoutOrder = order or 0}, parent)
end

function Kit.dot(parent: Instance, color: Color3, size: number?): Frame
    local dot = make("Frame", {BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.fromOffset(size or 6, size or 6)}, parent)
    Kit.corner(dot, 99)
    return dot
end

-- A rounded status chip: dot + short label.
function Kit.pill(parent: Instance, text: string, color: Color3, fill: Color3?): (Frame, TextLabel, Frame)
    local pill = make("Frame", {BackgroundColor3 = fill or Color.raised, BorderSizePixel = 0,
        Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X}, parent)
    Kit.corner(pill, 11); Kit.padding(pill, 0, 9); Kit.list(pill, 6, true)
    local dot = Kit.dot(pill, color)
    local label = Kit.inline(pill, text, "tiny", {TextColor3 = color, LayoutOrder = 1})
    return pill, label, dot
end

-- A thin proportional meter, e.g. a CPU row's share of the slowest function.
function Kit.meter(parent: Instance, ratio: number, color: Color3?, properties: {[string]: any}?): (Frame, Frame)
    local track = make("Frame", {BackgroundColor3 = Color.raised, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 4)}, parent)
    Kit.corner(track, 2)
    local bar = make("Frame", {BackgroundColor3 = color or Color.accent, BorderSizePixel = 0,
        Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)}, track)
    Kit.corner(bar, 2)
    for name, value in properties or {} do (track :: any)[name] = value end
    return track, bar
end

-- Button variants: primary, secondary, ghost, segment, tab.
-- Attributes: Selected (segment/tab), Alert (red text for a live recording).
local function palette(variant: string, hovered: boolean, pressed: boolean, selected: boolean, alert: boolean)
    if variant == "primary" then
        return (if hovered and not pressed then Color.accentHover else Color.accent), 0, Color.onAccent, 1
    elseif variant == "secondary" then
        return (if hovered then Color.hover else Color.surface), 0,
            (if alert then Color.bad else Color.text), 0, (if hovered then Color.lineStrong else Color.line)
    elseif variant == "segment" then
        return Color.hover, (if selected then 0 elseif hovered then 0.5 else 1),
            (if selected or hovered then Color.text else Color.muted), 1
    elseif variant == "tab" then
        return Color.hover, 1, (if selected or hovered then Color.text else Color.muted), 1
    end
    return Color.hover, (if hovered then 0 else 1), (if hovered then Color.text else Color.muted), 1 -- ghost
end

function Kit.button(parent: Instance, text: string, variant: string?, onClick: (() -> ())?,
    connections: {RBXScriptConnection}, properties: {[string]: any}?): TextButton
    local kind = variant or "secondary"
    local button = make("TextButton", {Text = text, AutoButtonColor = false, BorderSizePixel = 0,
        Font = Font.medium, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, Selectable = true,
        Size = UDim2.fromOffset(0, Theme.Control), AutomaticSize = Enum.AutomaticSize.X}, parent)
    Kit.corner(button, if kind == "segment" then Radius.sm else Radius.md)
    Kit.padding(button, 0, if kind == "tab" then 10 else 12)
    local stroke = Kit.stroke(button)
    button:SetAttribute("Variant", kind)
    local hovered, pressed, focused = false, false, false
    local function paint(instant: boolean?)
        local background, transparency, textColor, strokeTransparency, strokeColor =
            palette(kind, hovered, pressed, button:GetAttribute("Selected") == true, button:GetAttribute("Alert") == true)
        if focused then strokeColor, strokeTransparency = Color.accent, 0 end
        local goal = {BackgroundColor3 = background, BackgroundTransparency = transparency, TextColor3 = textColor}
        local strokeGoal = {Transparency = strokeTransparency, Color = strokeColor or Color.line}
        if instant then
            for name, value in goal do (button :: any)[name] = value end
            for name, value in strokeGoal do (stroke :: any)[name] = value end
        else
            TweenService:Create(button, fade, goal):Play()
            TweenService:Create(stroke, fade, strokeGoal):Play()
        end
    end
    local function connect(signal: RBXScriptSignal, callback: (...any) -> ())
        table.insert(connections, signal:Connect(callback))
    end
    if onClick then connect(button.Activated, onClick) end
    connect(button.MouseEnter, function() hovered = true; paint() end)
    connect(button.MouseLeave, function() hovered = false; pressed = false; paint() end)
    connect(button.MouseButton1Down, function() pressed = true; paint() end)
    connect(button.MouseButton1Up, function() pressed = false; paint() end)
    connect(button.SelectionGained, function() focused = true; paint() end)
    connect(button.SelectionLost, function() focused = false; paint() end)
    connect(button.AttributeChanged, function() paint(true) end)
    for name, value in properties or {} do (button :: any)[name] = value end
    paint(true)
    return button
end

export type Segmented = {frame: Frame, buttons: {[string]: TextButton}, set: (Segmented, string) -> ()}

-- Two or three mutually exclusive choices in one bordered track.
function Kit.segmented(parent: Instance, options: {{string}}, onSelect: (string) -> (),
    connections: {RBXScriptConnection}, properties: {[string]: any}?): Segmented
    local frame = make("Frame", {BackgroundColor3 = Color.raised, BorderSizePixel = 0,
        Size = UDim2.fromOffset(0, Theme.Control), AutomaticSize = Enum.AutomaticSize.X}, parent)
    Kit.corner(frame); Kit.stroke(frame); Kit.padding(frame, 2)
    Kit.list(frame, 2, true, {HorizontalFlex = Enum.UIFlexAlignment.Fill})
    local buttons = {}
    for index, option in options do
        local value = option[1]
        buttons[value] = Kit.button(frame, option[2], "segment", function() onSelect(value) end, connections,
            {Size = UDim2.new(0, 0, 1, 0), LayoutOrder = index})
    end
    for name, value in properties or {} do (frame :: any)[name] = value end
    local control = {frame = frame, buttons = buttons} :: any
    function control.set(_, selected: string)
        for value, button in buttons do button:SetAttribute("Selected", value == selected) end
    end
    return control
end

-- Page heading: title plus an optional one-line description.
function Kit.header(parent: Instance, title: string, description: string?): Frame
    local frame = Kit.frame(parent)
    Kit.list(frame, Space.xs)
    Kit.text(frame, title, "heading")
    if description then Kit.text(frame, description, "muted", {LayoutOrder = 1}) end
    return frame
end

return Kit
