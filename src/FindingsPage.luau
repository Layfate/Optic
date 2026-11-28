--!strict
-- Findings: searchable, filterable list of compact cards that expand for detail.
-- Cards are keyed by finding and reused across renders, so a running scan only
-- creates cards for new findings instead of rebuilding the whole list.
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Format = require(script.Parent.Format)
local Color, Space, Radius = Theme.Color, Theme.Space, Theme.Radius
local Findings = {}
Findings.__index = Findings

local VISIBLE_LIMIT = 100
local severityInfo = {
    warning = {label = "Review", color = Color.warn, rank = 1},
    info = {label = "Suggestion", color = Color.accent, rank = 2},
}

function Findings.new(ui, parent: ScrollingFrame)
    local self = setmetatable({ui = ui, connections = {}, cards = {}, expanded = {}, search = "", severity = "all"}, Findings)
    Kit.header(parent, "Findings", "Source patterns worth a closer look. Expand a card for the fix, or open the script at its line.")

    local controls = Kit.frame(parent, {Name = "Controls", LayoutOrder = 1})
    Kit.list(controls, Space.sm)
    self.searchBox = Kit.make("TextBox", {Name = "Search", PlaceholderText = "Search scripts, rules or suggestions…", Text = "",
        ClearTextOnFocus = false, Size = UDim2.new(1, 0, 0, Theme.Control), BackgroundColor3 = Color.raised, BorderSizePixel = 0,
        TextColor3 = Color.text, PlaceholderColor3 = Color.quiet, Font = Theme.Font.regular, TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd}, controls)
    Kit.corner(self.searchBox); Kit.padding(self.searchBox, 0, Space.md)
    local searchStroke = Kit.stroke(self.searchBox)
    table.insert(self.connections, self.searchBox.Focused:Connect(function() searchStroke.Color = Color.accent end))
    table.insert(self.connections, self.searchBox.FocusLost:Connect(function() searchStroke.Color = Color.line end))
    table.insert(self.connections, self.searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        self.search = string.lower(self.searchBox.Text); self:_refresh()
    end))

    local filters = Kit.row(controls, Space.sm, nil, {LayoutOrder = 1})
    self.filter = Kit.segmented(filters, {{"all", "All"}, {"warning", "Review"}, {"info", "Suggestion"}}, function(value)
        self.severity = value; self.filter:set(value); self:_refresh()
    end, self.connections)
    self.filter:set("all")
    self.countLabel = Kit.flexText(filters, "No scan yet", "quiet", Theme.Control,
        {LayoutOrder = 1, TextXAlignment = Enum.TextXAlignment.Right})
    self.coverageLabel = Kit.text(parent, "Scan your project to see its coverage.", "quiet", {LayoutOrder = 2})

    self.list = Kit.frame(parent, {Name = "Results", LayoutOrder = 3})
    Kit.list(self.list, Space.sm)
    self.empty = Kit.card(parent, Space.xs, {Name = "Empty", LayoutOrder = 4})
    self.emptyTitle = Kit.text(self.empty, "Nothing to review yet", "title")
    self.emptyBody = Kit.text(self.empty, "", "muted", {LayoutOrder = 1})
    return self
end

function Findings:_refresh()
    self.signature = nil
    if self.state then self:render(self.state) end
end

function Findings:_card(finding)
    local info = severityInfo[finding.severity] or severityInfo.info
    local connections = {}
    local card = Kit.card(self.list, Space.md, {Name = "Finding"}, Space.md)

    local head = Kit.make("TextButton", {Name = "Head", Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y}, card)
    Kit.list(head, Space.md, true)
    Kit.dot(head, info.color, 8)
    local titles = Kit.frame(head, {Size = UDim2.new(0, 0, 0, 0), LayoutOrder = 1})
    Kit.fill(titles); Kit.list(titles, 3)
    Kit.text(titles, finding.title, "title")
    Kit.text(titles, finding.path .. ":" .. tostring(finding.line), "mono",
        {LayoutOrder = 1, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd})
    Kit.button(head, "Open ↗", "ghost", function() self.ui.actions.open(finding) end, connections,
        {LayoutOrder = 2, Size = UDim2.fromOffset(0, 28)})
    local chevron = Kit.inline(head, "›", "title", {LayoutOrder = 3, TextColor3 = Color.quiet, TextSize = 18,
        AutomaticSize = Enum.AutomaticSize.None, Size = UDim2.fromOffset(12, 20), TextXAlignment = Enum.TextXAlignment.Center})

    local details = Kit.frame(card, {Name = "Details", LayoutOrder = 1, Visible = false})
    Kit.list(details, Space.md)
    Kit.make("UIPadding", {PaddingLeft = UDim.new(0, 8 + Space.md)}, details)
    Kit.text(details, finding.explanation, "muted")
    local fix = Kit.make("Frame", {BackgroundColor3 = Color.raised, BorderSizePixel = 0, Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1}, details)
    Kit.corner(fix, Radius.md); Kit.padding(fix, Space.md); Kit.list(fix, Space.xs)
    Kit.text(fix, "Suggested fix", "tiny", {TextColor3 = Color.accent})
    Kit.text(fix, finding.recommendation, "body", {TextSize = 13, LayoutOrder = 1})
    local meta = Kit.row(details, Space.sm, nil, {LayoutOrder = 2})
    Kit.inline(meta, info.label, "tiny", {TextColor3 = info.color})
    local evidence = Kit.text(meta, string.format("%s · %s confidence · %s", finding.rule, finding.confidence, finding.evidence),
        "quiet", {Size = UDim2.new(0, 0, 0, 0), LayoutOrder = 1})
    Kit.fill(evidence)

    local function apply()
        local open = self.expanded[finding] == true
        details.Visible = open
        chevron.Rotation = if open then 90 else 0
    end
    table.insert(connections, head.Activated:Connect(function()
        self.expanded[finding] = not self.expanded[finding]; apply()
    end))
    apply()
    return {frame = card, connections = connections, rank = info.rank}
end

function Findings:_drop(finding)
    local card = self.cards[finding]
    if not card then return end
    for _, connection in card.connections do connection:Disconnect() end
    card.frame:Destroy()
    self.cards[finding] = nil
end

function Findings:render(state)
    self.state = state
    local findings, coverage = state.findings, state.coverage
    local signature = table.concat({tostring(findings), #findings, tostring(state.scanning), self.search, self.severity,
        coverage.scanned or 0, coverage.unreadable or 0, coverage.skipped or 0}, "|")
    if signature == self.signature then return end
    self.signature = signature
    if findings ~= self.source then
        -- A new scan replaced the list: drop every card from the previous one.
        for finding in self.cards do self:_drop(finding) end
        self.source, self.expanded = findings, {}
    end

    local matched = {}
    for index, finding in findings do
        if self.severity ~= "all" and finding.severity ~= self.severity then continue end
        if self.search ~= "" then
            local haystack = string.lower(finding.path .. " " .. finding.title .. " " .. finding.rule .. " " .. finding.recommendation)
            if not string.find(haystack, self.search, 1, true) then continue end
        end
        table.insert(matched, {finding = finding, index = index})
    end
    -- Items to review first, then source order.
    table.sort(matched, function(a, b)
        local ra = (severityInfo[a.finding.severity] or severityInfo.info).rank
        local rb = (severityInfo[b.finding.severity] or severityInfo.info).rank
        if ra ~= rb then return ra < rb end
        return a.index < b.index
    end)

    local keep = {}
    for order = 1, math.min(#matched, VISIBLE_LIMIT) do
        local finding = matched[order].finding
        keep[finding] = true
        local card = self.cards[finding] or self:_card(finding)
        self.cards[finding] = card
        card.frame.LayoutOrder = order
    end
    for finding in self.cards do
        if not keep[finding] then self:_drop(finding) end
    end

    local shown = math.min(#matched, VISIBLE_LIMIT)
    self.countLabel.Text = if not coverage.scope and #findings == 0 then "No scan yet"
        elseif shown < #matched then string.format("Showing %d of %s", shown, Format.integer(#matched))
        else Format.plural(#matched, "finding")
    self.coverageLabel.Text = if coverage.scope then string.format("%s read · %d unreadable · %d skipped%s",
        Format.plural(coverage.scanned or 0, "script"), coverage.unreadable or 0, coverage.skipped or 0,
        if coverage.truncated or coverage.cancelled then " · partial coverage" else "")
        else "Scan your project to see its coverage."

    self.empty.Visible = #matched == 0
    if #matched == 0 then
        local filtered = self.search ~= "" or self.severity ~= "all"
        self.emptyTitle.Text = if state.scanning then "Looking through your scripts…"
            elseif filtered then "No matches"
            elseif coverage.scope then "No findings"
            else "Nothing to review yet"
        self.emptyBody.Text = if filtered then "Try another search, or show all severities."
            elseif coverage.scope and not state.scanning then "These checks found nothing. A clean scan only covers these patterns — CPU and memory can tell you more."
            else "Run a scan to check scripts for common performance patterns."
    end
end

function Findings:destroy()
    for finding in self.cards do self:_drop(finding) end
    for _, connection in self.connections do connection:Disconnect() end
end

return Findings
