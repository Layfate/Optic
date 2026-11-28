--!strict
-- Memory: session total against a baseline, the observed trend and tracked categories.
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Format = require(script.Parent.Format)
local Color, Space = Theme.Color, Theme.Space
local Memory = {}
Memory.__index = Memory

local CATEGORIES = {
    {"LuaHeap", "Lua heap"}, {"Script", "Scripts"}, {"Signals", "Signals"},
    {"Instances", "Instances"}, {"GraphicsTexture", "Textures"}, {"PhysicsCollision", "Physics collision"},
}
local VALUE_WIDTH, DELTA_WIDTH = 84, 76

local function deltaColor(value: number?): Color3
    if not value then return Color.quiet end
    return if value > 1 then Color.warn elseif value < -1 then Color.good else Color.muted
end

function Memory.new(ui, parent: ScrollingFrame)
    local self = setmetatable({ui = ui, connections = {}, values = {}, deltas = {}, meters = {}}, Memory)
    Kit.header(parent, "Memory", "Set a baseline before your workload, then compare what changes.")

    local summary = Kit.card(parent, Space.sm, {Name = "Summary", LayoutOrder = 1})
    local head = Kit.row(summary, Space.sm, Theme.Control)
    Kit.flexText(head, "Session memory", "caption", Theme.Control)
    self.baselineButton = Kit.button(head, "Set baseline", "secondary", function() ui.actions.baseline() end,
        self.connections, {LayoutOrder = 1})
    self.total = Kit.text(summary, "—", "value", {LayoutOrder = 1, TextSize = Theme.Text.hero})
    local compare = Kit.row(summary, Space.sm, nil, {LayoutOrder = 2})
    local pill, label, dot = Kit.pill(compare, "No baseline", Color.quiet)
    self.deltaPill, self.deltaLabel, self.deltaDot = pill, label, dot
    self.baseline = Kit.text(compare, "", "quiet", {Size = UDim2.new(0, 0, 0, 0), LayoutOrder = 1})
    Kit.fill(self.baseline)

    local trend = Kit.card(parent, Space.xs, {Name = "Trend", LayoutOrder = 2})
    Kit.text(trend, "Trend", "title")
    self.trend = Kit.text(trend, "Gathering observations…", "body", {LayoutOrder = 1, TextColor3 = Color.muted})
    Kit.text(trend, "Needs 10 samples over 10 seconds. Growth can come from loading, caching, garbage collection or Studio — a signal to investigate, not proof of a leak.",
        "quiet", {LayoutOrder = 2})

    local categories = Kit.card(parent, Space.sm, {Name = "Categories", LayoutOrder = 3})
    Kit.text(categories, "By category", "title")
    local columns = Kit.row(categories, Space.sm, 16, {LayoutOrder = 1})
    Kit.flexText(columns, "CATEGORY", "tiny", 16)
    Kit.inline(columns, "CURRENT", "tiny", {LayoutOrder = 1, AutomaticSize = Enum.AutomaticSize.None,
        Size = UDim2.fromOffset(VALUE_WIDTH, 16), TextXAlignment = Enum.TextXAlignment.Right})
    Kit.inline(columns, "CHANGE", "tiny", {LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.None,
        Size = UDim2.fromOffset(DELTA_WIDTH, 16), TextXAlignment = Enum.TextXAlignment.Right})
    for index, category in CATEGORIES do
        local key = category[1]
        Kit.divider(categories, index * 2)
        local entry = Kit.frame(categories, {Name = key, LayoutOrder = index * 2 + 1})
        Kit.list(entry, 6)
        local line = Kit.row(entry, Space.sm, 20)
        Kit.flexText(line, category[2], "muted", 20)
        self.values[key] = Kit.inline(line, "—", "mono", {LayoutOrder = 1, TextColor3 = Color.text,
            AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.fromOffset(VALUE_WIDTH, 20), TextXAlignment = Enum.TextXAlignment.Right})
        self.deltas[key] = Kit.inline(line, "—", "mono", {LayoutOrder = 2,
            AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.fromOffset(DELTA_WIDTH, 20), TextXAlignment = Enum.TextXAlignment.Right})
        local _, bar = Kit.meter(entry, 0, Color.accent, {LayoutOrder = 1})
        self.meters[key] = bar
    end
    Kit.text(categories, "Categories use different accounting from process memory and are not expected to add up.", "quiet",
        {LayoutOrder = 99})
    return self
end

function Memory:render(state)
    local memory = state.memory
    self.total.Text = Format.memory(memory.totalMb)
    self.baselineButton.Text = if memory.hasBaseline then "Reset baseline" else "Set baseline"
    if memory.hasBaseline then
        self.deltaLabel.Text = Format.signed(memory.deltaMb, " MB since baseline")
        self.baseline.Text = "Baseline " .. Format.memory(memory.baselineMb)
    else
        self.deltaLabel.Text = "No baseline"
        self.baseline.Text = "Set one before the workload you want to measure."
    end
    local color = if memory.hasBaseline then deltaColor(memory.deltaMb) else Color.quiet
    self.deltaLabel.TextColor3 = color; self.deltaDot.BackgroundColor3 = color

    if memory.growthMbPerMinute then
        self.trend.Text = string.format("Growing about %s over the last %s.", Format.number(memory.growthMbPerMinute, " MB/min"),
            Format.number(memory.observationSeconds, " s", 0))
        self.trend.TextColor3 = Color.warn
    else
        self.trend.Text = if memory.observationSeconds then "Stable — no sustained growth in the recent samples."
            else "Gathering observations…"
        self.trend.TextColor3 = Color.muted
    end

    local largest = 0
    for _, value in memory.categories do largest = math.max(largest, value) end
    for _, category in CATEGORIES do
        local key = category[1]
        local value = memory.categories[key]
        local delta = memory.categoryDeltas[key]
        self.values[key].Text = Format.number(value, " MB")
        self.deltas[key].Text = if delta then Format.signed(delta) else "—"
        self.deltas[key].TextColor3 = deltaColor(delta)
        self.meters[key].Size = UDim2.fromScale(if value and largest > 0 then value / largest else 0, 1)
    end
end

function Memory:destroy()
    for _, connection in self.connections do connection:Disconnect() end
end

return Memory
