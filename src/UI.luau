--!strict
-- Panel shell: header, toolbar, tab bar, status line and the page host.
-- Each tab's content lives in its own *Page module and renders only while visible.
local Brand = require(script.Parent.Brand)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Format = require(script.Parent.Format)
local Color, Space = Theme.Color, Theme.Space
local UI = {}
UI.__index = UI

local tabNames = {"Overview", "Findings", "CPU", "Memory", "Report"}
local pageModules = {
    Overview = require(script.Parent.OverviewPage),
    Findings = require(script.Parent.FindingsPage),
    CPU = require(script.Parent.CPUPage),
    Memory = require(script.Parent.MemoryPage),
    Report = require(script.Parent.ReportPage),
}
local REPORT_PAGE_BYTES = 24000

function UI.new(widget, actions)
    local self = setmetatable({widget = widget, actions = actions, connections = {}, pages = {}, scrolls = {},
        tabs = {}, underlines = {}, current = "Overview", narrow = nil,
        reportChunks = {"Your report will appear here. Choose a format, then select Generate report."}}, UI)
    local root = Kit.make("Frame", {Name = "Optic", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color.canvas,
        BorderSizePixel = 0}, widget)
    self.root = root
    Kit.padding(root, Space.lg)
    Kit.list(root, Space.md)
    self:_header(); self:_toolbar(); self:_tabs(); self:_status()

    local body = Kit.make("Frame", {Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0),
        LayoutOrder = 6}, root)
    Kit.fill(body)
    for _, name in tabNames do
        local scroll = Kit.make("ScrollingFrame", {Name = name, BackgroundTransparency = 1, BorderSizePixel = 0,
            Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollBarThickness = 4, ScrollBarImageColor3 = Color.lineStrong, ScrollingDirection = Enum.ScrollingDirection.Y,
            VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar, Visible = false}, body)
        Kit.list(scroll, Space.md)
        -- 1px inset keeps card borders from being clipped by the scroll frame.
        Kit.make("UIPadding", {PaddingTop = UDim.new(0, 1), PaddingLeft = UDim.new(0, 1),
            PaddingRight = UDim.new(0, 3), PaddingBottom = UDim.new(0, Space.lg)}, scroll)
        self.scrolls[name] = scroll
        self.pages[name] = pageModules[name].new(self, scroll)
    end
    table.insert(self.connections, root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() self:_layout() end))
    self:_layout(); self:switch("Overview")
    return self
end

function UI:_header()
    local header = Kit.row(self.root, Space.md, 36, {Name = "Header", LayoutOrder = 1})
    self.logo = Kit.make("ImageLabel", {Name = "BrandLogo", BackgroundTransparency = 1, Image = Brand.Logo,
        ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromOffset(34, 34)}, header)
    local titles = Kit.frame(header, {Size = UDim2.new(0, 0, 0, 0), LayoutOrder = 1})
    Kit.fill(titles)
    Kit.list(titles, 0)
    Kit.text(titles, Brand.Name, "heading")
    Kit.text(titles, "Performance profiler for Roblox Studio", "quiet",
        {LayoutOrder = 1, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd})
    local pill, label, dot = Kit.pill(header, "Edit", Color.muted)
    pill.LayoutOrder = 2
    self.modeLabel, self.modeDot = label, dot
    Kit.divider(self.root, 2)
end

function UI:_toolbar()
    local actions, connections = self.actions, self.connections
    self.toolbar = Kit.frame(self.root, {Name = "Toolbar", LayoutOrder = 3})
    self.toolbarLayout = Kit.list(self.toolbar, Space.sm, true)
    local scanGroup = Kit.row(self.toolbar, Space.sm, nil, {Name = "Scan", LayoutOrder = 1})
    self.scope = Kit.segmented(scanGroup, {{"project", "Project"}, {"selection", "Selection"}},
        function(value) actions.scope(value) end, connections)
    self.scanButton = Kit.button(scanGroup, "Run scan", "primary", function() actions.scan() end, connections, {LayoutOrder = 1})
    local toolGroup = Kit.row(self.toolbar, Space.sm, nil, {Name = "Tools", LayoutOrder = 2})
    self.captureButton = Kit.button(toolGroup, "Record CPU", "secondary", function()
        self:switch("CPU"); actions.capture()
    end, connections)
    self.baselineButton = Kit.button(toolGroup, "Set baseline", "secondary", function() actions.baseline() end,
        connections, {LayoutOrder = 1})
    self.toolGroups = {scanGroup, toolGroup}
end

function UI:_tabs()
    local bar = Kit.frame(self.root, {Name = "Tabs", Size = UDim2.new(1, 0, 0, 34), AutomaticSize = Enum.AutomaticSize.None,
        LayoutOrder = 4})
    Kit.make("Frame", {Name = "Rule", BackgroundColor3 = Color.line, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1)}, bar)
    local strip = Kit.frame(bar, {Name = "Strip", Size = UDim2.fromScale(1, 1), AutomaticSize = Enum.AutomaticSize.None})
    self.tabLayout = Kit.list(strip, Space.xs, true)
    for index, name in tabNames do
        local tab = Kit.button(strip, name, "tab", function() self:switch(name) end, self.connections,
            {Name = name, Size = UDim2.new(0, 0, 1, 0), LayoutOrder = index, RichText = true, TextSize = 14})
        self.underlines[name] = Kit.make("Frame", {Name = "Underline", BackgroundColor3 = Color.accent, BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), Visible = false}, tab)
        self.tabs[name] = tab
    end
end

function UI:_status()
    local status = Kit.row(self.root, Space.sm, nil, {Name = "Status", LayoutOrder = 5})
    self.statusDot = Kit.dot(status, Color.quiet)
    self.notice = Kit.text(status, "Ready when you are. Start with a project scan.", "quiet",
        {Size = UDim2.new(0, 0, 0, 0), LayoutOrder = 1, TextColor3 = Color.muted})
    Kit.fill(self.notice)
end

-- Toolbar groups sit on one row when wide and stack into two full-width rows when narrow.
function UI:_layout()
    local width = self.root.AbsoluteSize.X
    local narrow = width < Theme.Narrow
    if narrow ~= self.narrow then
        self.narrow = narrow
        self.toolbarLayout.FillDirection = if narrow then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal
        self.toolbarLayout.HorizontalFlex = if narrow then Enum.UIFlexAlignment.None else Enum.UIFlexAlignment.SpaceBetween
        for _, group in self.toolGroups do
            group.Size = if narrow then UDim2.new(1, 0, 0, Theme.Control) else UDim2.new()
            group.AutomaticSize = if narrow then Enum.AutomaticSize.None else Enum.AutomaticSize.XY
            local layout = group:FindFirstChildOfClass("UIListLayout")
            if layout then layout.HorizontalFlex = if narrow then Enum.UIFlexAlignment.Fill else Enum.UIFlexAlignment.None end
        end
        self.tabLayout.HorizontalFlex = if width < 480 then Enum.UIFlexAlignment.Fill else Enum.UIFlexAlignment.None
    end
    for _, page in self.pages do
        if page.layout then page:layout(width) end
    end
end

function UI:switch(name: string)
    self.current = name
    for pageName, scroll in self.scrolls do
        local selected = pageName == name
        scroll.Visible = selected
        self.tabs[pageName]:SetAttribute("Selected", selected)
        self.underlines[pageName].Visible = selected
    end
    if self.state then self:render(self.state) end
end

function UI:setReport(text: string)
    local chunks, first = {}, 1
    while first <= #text do
        local last = math.min(first + REPORT_PAGE_BYTES - 1, #text)
        -- Never split inside a multi-byte UTF-8 character.
        while last < #text do
            local byte = string.byte(text, last + 1)
            if not byte or byte < 128 or byte >= 192 then break end
            last -= 1
        end
        table.insert(chunks, string.sub(text, first, last)); first = last + 1
    end
    if #chunks == 0 then chunks = {"Empty report"} end
    self.reportChunks, self.reportReady = chunks, true
    self.pages.Report:show(1); self:switch("Report")
end

local function counted(name: string, count: number?): string
    if not count or count == 0 then return name end
    return string.format('%s  <font color="%s">%s</font>', name, Theme.hex(Color.quiet), Format.integer(count))
end

function UI:render(state)
    self.state = state
    local playing = string.sub(state.context, 1, 4) == "Play"
    self.modeLabel.Text = if playing then "Play" else "Edit"
    self.modeLabel.TextColor3 = if playing then Color.good else Color.muted
    self.modeDot.BackgroundColor3 = self.modeLabel.TextColor3
    self.scope:set(state.scope)
    self.scanButton.Text = if state.scanning then "Cancel scan" else "Run scan"
    local status = state.cpu.status
    self.captureButton.Text = if status == "recording" then "Stop recording" elseif status == "waiting" then "Waiting…" else "Record CPU"
    self.captureButton:SetAttribute("Alert", status == "recording")
    self.baselineButton.Text = if state.memory.hasBaseline then "Reset baseline" else "Set baseline"
    self.tabs.Findings.Text = counted("Findings", #state.findings)
    self.tabs.CPU.Text = counted("CPU", if state.cpu.rows then #state.cpu.rows else 0)
    self.notice.Text = state.notice
    local busy = state.scanning or status == "recording" or status == "waiting"
    self.statusDot.BackgroundColor3 = if busy then Color.accent elseif status == "error" then Color.bad else Color.quiet
    self.pages[self.current]:render(state)
end

function UI:destroy()
    for _, connection in self.connections do connection:Disconnect() end
    for _, page in self.pages do if page.destroy then page:destroy() end end
    self.root:Destroy()
end

return UI
