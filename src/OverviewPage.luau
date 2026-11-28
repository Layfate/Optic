--!strict
-- Overview: four headline metrics, the frame-time chart and a getting-started checklist.
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Format = require(script.Parent.Format)
local Color, Space = Theme.Color, Theme.Space
local Overview = {}
Overview.__index = Overview

local BARS = 60
local GRAPH_HEIGHT = 96
local TILE_HEIGHT = 100
local FRAME_60, FRAME_30 = 1000 / 60, 1000 / 30

local function frameColor(ms: number?): Color3
    if not ms then return Color.quiet end
    return if ms <= FRAME_60 + 0.5 then Color.good elseif ms <= FRAME_30 + 0.5 then Color.warn else Color.bad
end

function Overview.new(ui, parent: ScrollingFrame)
    local self = setmetatable({ui = ui, tiles = {}, values = {}, hints = {}, dots = {}, columns = 0}, Overview)

    self.grid = Kit.frame(parent, {Name = "Metrics", AutomaticSize = Enum.AutomaticSize.None, LayoutOrder = 1})
    self.gridLayout = Kit.make("UIGridLayout", {CellPadding = UDim2.fromOffset(Space.md, Space.md),
        SortOrder = Enum.SortOrder.LayoutOrder}, self.grid)
    for index, item in {{"frameMs", "Frame time"}, {"memoryMb", "Memory"}, {"instances", "Instances"}, {"findings", "Findings"}} do
        local tile = Kit.card(self.grid, Space.xs, {Name = item[1], AutomaticSize = Enum.AutomaticSize.None, LayoutOrder = index})
        local head = Kit.row(tile, Space.sm, 18)
        Kit.flexText(head, item[2], "caption", 18)
        self.dots[item[1]] = Kit.dot(head, Color.quiet)
        self.dots[item[1]].LayoutOrder = 1
        self.values[item[1]] = Kit.text(tile, "—", "value", {LayoutOrder = 1, TextWrapped = false,
            TextTruncate = Enum.TextTruncate.AtEnd})
        self.hints[item[1]] = Kit.text(tile, "", "quiet", {LayoutOrder = 2, TextWrapped = false,
            TextTruncate = Enum.TextTruncate.AtEnd})
    end

    local chart = Kit.card(parent, Space.md, {Name = "FrameHistory", LayoutOrder = 2})
    local head = Kit.row(chart, Space.sm, 20)
    Kit.flexText(head, "Frame history", "title", 20)
    self.chartSummary = Kit.inline(head, "Waiting for samples", "quiet", {LayoutOrder = 1})
    self.graph = Kit.frame(chart, {Name = "Graph", Size = UDim2.new(1, 0, 0, GRAPH_HEIGHT),
        AutomaticSize = Enum.AutomaticSize.None, LayoutOrder = 1})
    self.guides = {}
    for _, guide in {{FRAME_60, "60 fps"}, {FRAME_30, "30 fps"}} do
        local line = Kit.make("Frame", {BackgroundColor3 = Color.line, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1),
            ZIndex = 1}, self.graph)
        Kit.inline(line, guide[2], "tiny", {AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 0, -2)})
        table.insert(self.guides, {line = line, value = guide[1]})
    end
    self.bars = {}
    for index = 1, BARS do
        local bar = Kit.make("Frame", {BorderSizePixel = 0, BackgroundColor3 = Color.accent, AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.fromScale((index - 1) / BARS, 1), Size = UDim2.new(1 / BARS, -2, 0, 0), ZIndex = 2}, self.graph)
        Kit.corner(bar, 2)
        self.bars[index] = bar
    end
    Kit.text(chart, "Last 30 seconds · sampled every 0.5 s · includes Studio and plugin overhead", "quiet", {LayoutOrder = 2})

    self.start = Kit.card(parent, Space.md, {Name = "GetStarted", LayoutOrder = 3})
    Kit.text(self.start, "Get started", "title")
    self.steps = {}
    for index, text in {"Scan your scripts for common performance patterns.",
        "Start Play, then record CPU while the slow moment happens.",
        "Set a memory baseline, then watch what grows."} do
        local row = Kit.row(self.start, Space.md, nil, {LayoutOrder = index})
        local badge = Kit.make("TextLabel", {BackgroundColor3 = Color.raised, BorderSizePixel = 0, Size = UDim2.fromOffset(22, 22),
            Text = tostring(index), Font = Theme.Font.medium, TextSize = 12, TextColor3 = Color.muted}, row)
        Kit.corner(badge, 11)
        local label = Kit.text(row, text, "muted", {Size = UDim2.new(0, 0, 0, 0), LayoutOrder = 1})
        Kit.fill(label)
        self.steps[index] = {badge = badge, label = label}
    end
    return self
end

function Overview:layout(width: number)
    local columns = if width >= 640 then 4 else 2
    if columns == self.columns then return end
    self.columns = columns
    local gap = Space.md
    self.gridLayout.CellSize = UDim2.new(1 / columns, -gap * (columns - 1) / columns, 0, TILE_HEIGHT)
    local rows = math.ceil(4 / columns)
    self.grid.Size = UDim2.new(1, 0, 0, rows * TILE_HEIGHT + (rows - 1) * gap)
end

function Overview:render(state)
    local metrics, memory = state.metrics, state.memory
    local frame = metrics.frameMs
    self.values.frameMs.Text = Format.number(frame, " ms")
    self.hints.frameMs.Text = if metrics.fps then string.format("≈ %d FPS · p95 %s", math.round(metrics.fps),
        Format.number(metrics.p95FrameMs, " ms")) else "Sampled mean"
    self.dots.frameMs.BackgroundColor3 = frameColor(frame)

    self.values.memoryMb.Text = Format.memory(metrics.memoryMb)
    self.hints.memoryMb.Text = if memory.hasBaseline then Format.signed(memory.deltaMb, " MB since baseline") else "Studio session"
    self.dots.memoryMb.BackgroundColor3 = if memory.growthMbPerMinute then Color.warn else Color.quiet

    self.values.instances.Text = Format.integer(metrics.instances)
    self.hints.instances.Text = "Objects in memory"

    local warnings = 0
    for _, finding in state.findings do if finding.severity == "warning" then warnings += 1 end end
    self.values.findings.Text = Format.integer(#state.findings)
    self.hints.findings.Text = if state.scanning then "Scanning…"
        elseif not state.coverage.scope then "Run a scan to check scripts"
        elseif warnings > 0 then Format.plural(warnings, "item") .. " to review"
        else "Nothing urgent"
    self.dots.findings.BackgroundColor3 = if warnings > 0 then Color.warn elseif state.coverage.scope then Color.good else Color.quiet

    for _, value in self.values do
        value.TextColor3 = if value.Text == "—" then Color.quiet else Color.text
    end

    -- Scale to the visible peak, but never below 30 fps so the guides stay meaningful.
    local samples = state.samples
    local first = math.max(1, #samples - BARS + 1)
    local peak = 0
    for index = first, #samples do peak = math.max(peak, samples[index].frameMs or 0) end
    local maximum = math.max(FRAME_30 * 1.25, peak * 1.1)
    for index, bar in self.bars do
        local sample = samples[first + index - 1]
        local value = if sample then sample.frameMs else nil
        bar.Visible = value ~= nil
        if value then
            bar.Size = UDim2.new(1 / BARS, -2, 0, math.max(2, value / maximum * GRAPH_HEIGHT))
            bar.BackgroundColor3 = if value > FRAME_30 + 0.5 then Color.warn else Color.accent
        end
    end
    for _, guide in self.guides do
        guide.line.Position = UDim2.fromScale(0, 1 - guide.value / maximum)
    end
    self.chartSummary.Text = if metrics.p95FrameMs then "p95 " .. Format.number(metrics.p95FrameMs, " ms")
        .. "  ·  peak " .. Format.number(peak, " ms") else "Waiting for samples"

    local done = {state.coverage.scannedAt ~= nil and not state.scanning, state.cpu.status == "complete", memory.hasBaseline}
    local remaining = 0
    for index, step in self.steps do
        step.badge.Text = if done[index] then "✓" else tostring(index)
        step.badge.TextColor3 = if done[index] then Color.good else Color.muted
        step.label.TextColor3 = if done[index] then Color.quiet else Color.muted
        if not done[index] then remaining += 1 end
    end
    self.start.Visible = remaining > 0
end

return Overview
