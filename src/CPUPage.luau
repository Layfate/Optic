--!strict
-- CPU: capture controls and a ranked table of the most expensive sampled functions.
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Format = require(script.Parent.Format)
local Color, Space = Theme.Color, Theme.Space
local CPU = {}
CPU.__index = CPU

function CPU.new(ui, parent: ScrollingFrame)
    local self = setmetatable({ui = ui, connections = {}, rowConnections = {}}, CPU)
    Kit.header(parent, "CPU", "Record while you reproduce the slow moment. Results show where script time went.")

    local controls = Kit.card(parent, Space.md, {Name = "Capture", LayoutOrder = 1})
    local row = Kit.row(controls, Space.sm, Theme.Control)
    self.target = Kit.segmented(row, {{"client", "Client"}, {"server", "Server"}},
        function(value) ui.actions.target(value) end, self.connections)
    local spacer = Kit.frame(row, {Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.None, LayoutOrder = 1})
    Kit.fill(spacer)
    self.recordButton = Kit.button(row, "Record 15 s", "primary", function() ui.actions.capture() end, self.connections,
        {LayoutOrder = 2})
    local status = Kit.row(controls, Space.sm, nil, {LayoutOrder = 1})
    self.statusDot = Kit.dot(status, Color.quiet)
    self.status = Kit.text(status, "", "muted", {Size = UDim2.new(0, 0, 0, 0), LayoutOrder = 1})
    Kit.fill(self.status)

    self.results = Kit.card(parent, Space.sm, {Name = "Results", LayoutOrder = 2, Visible = false})
    local head = Kit.row(self.results, Space.sm, 20)
    Kit.flexText(head, "Top functions", "title", 20)
    self.summary = Kit.inline(head, "", "quiet", {LayoutOrder = 1})
    self.rows = Kit.frame(self.results, {Name = "Rows", LayoutOrder = 1})
    Kit.list(self.rows, 0)

    self.empty = Kit.card(parent, Space.xs, {Name = "Empty", LayoutOrder = 3})
    Kit.text(self.empty, "No capture yet", "title")
    Kit.text(self.empty, "Start a Play test, pick a target, then record. Client capture needs a local player; use Server otherwise.",
        "muted", {LayoutOrder = 1})
    Kit.text(parent, "Times are sampled and inclusive: nested calls overlap, so rows do not add up to total CPU.", "quiet",
        {LayoutOrder = 4})
    return self
end

function CPU:_clearRows()
    for _, connection in self.rowConnections do connection:Disconnect() end
    self.rowConnections = {}
    for _, child in self.rows:GetChildren() do
        if child:IsA("GuiObject") then child:Destroy() end
    end
end

function CPU:_row(index: number, row, slowest: number)
    if index > 1 then Kit.divider(self.rows, index * 2 - 1) end
    local button = Kit.make("TextButton", {Name = "Function", Text = "", AutoButtonColor = false, BorderSizePixel = 0,
        BackgroundColor3 = Color.hover, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = index * 2}, self.rows)
    Kit.corner(button, Theme.Radius.sm); Kit.padding(button, Space.sm, Space.sm); Kit.list(button, 6)
    local line = Kit.row(button, Space.sm, 20)
    Kit.inline(line, string.format("%02d", index), "mono", {Size = UDim2.fromOffset(22, 20), AutomaticSize = Enum.AutomaticSize.None})
    Kit.flexText(line, row.name, "body", 20, {LayoutOrder = 1, Font = Theme.Font.medium})
    Kit.inline(line, Format.number(row.percent, "%"), "quiet", {LayoutOrder = 2})
    Kit.inline(line, Format.number(row.durationMs, " ms", 2), "mono", {LayoutOrder = 3, TextColor3 = Color.text})
    Kit.meter(button, if slowest > 0 then row.durationMs / slowest else 0, nil, {LayoutOrder = 1})
    Kit.text(button, row.path .. ":" .. tostring(row.line or "?"), "mono", {LayoutOrder = 2, TextWrapped = false,
        TextTruncate = Enum.TextTruncate.AtEnd})
    table.insert(self.rowConnections, button.MouseEnter:Connect(function() button.BackgroundTransparency = 0 end))
    table.insert(self.rowConnections, button.MouseLeave:Connect(function() button.BackgroundTransparency = 1 end))
    table.insert(self.rowConnections, button.Activated:Connect(function() self.ui.actions.open(row) end))
end

function CPU:render(state)
    local cpu = state.cpu
    self.target:set(state.target)
    self.recordButton.Text = if cpu.status == "recording" then "Stop" elseif cpu.status == "waiting" then "Waiting…" else "Record 15 s"
    self.status.Text = cpu.message or "Ready for your first capture."
    self.statusDot.BackgroundColor3 = if cpu.status == "recording" then Color.bad
        elseif cpu.status == "waiting" then Color.accent
        elseif cpu.status == "complete" then Color.good
        elseif cpu.status == "error" or cpu.status == "unavailable" then Color.warn
        else Color.quiet
    -- Rows only change when a new capture lands.
    if self.lastRows == cpu.rows then return end
    self.lastRows = cpu.rows
    self:_clearRows()
    local rows = cpu.rows or {}
    self.results.Visible = #rows > 0
    self.empty.Visible = #rows == 0
    if #rows == 0 then return end
    local slowest = rows[1].durationMs or 0
    for index, row in rows do self:_row(index, row, slowest) end
    local parts = {Format.plural(cpu.functionCount or #rows, "function")}
    if cpu.durationMs then table.insert(parts, Format.number(cpu.durationMs / 1000, " s session")) end
    if (cpu.excludedPluginFunctions or 0) > 0 then table.insert(parts, cpu.excludedPluginFunctions .. " plugin hidden") end
    self.summary.Text = table.concat(parts, " · ")
end

function CPU:destroy()
    self:_clearRows()
    for _, connection in self.connections do connection:Disconnect() end
end

return CPU
