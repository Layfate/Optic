--!strict
-- Report: freeze a JSON or Markdown snapshot and page through it for copying.
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local Color, Space = Theme.Color, Theme.Space
local Report = {}
Report.__index = Report

function Report.new(ui, parent: ScrollingFrame)
    local self = setmetatable({ui = ui, connections = {}, page = 1}, Report)
    Kit.header(parent, "Report", "Freeze a snapshot of findings, metrics and CPU results to share or keep.")

    local card = Kit.card(parent, Space.md, {Name = "Export", LayoutOrder = 1})
    local row = Kit.row(card, Space.sm, Theme.Control)
    self.format = Kit.segmented(row, {{"json", "JSON"}, {"markdown", "Markdown"}},
        function(value) ui.actions.format(value) end, self.connections)
    local spacer = Kit.frame(row, {Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.None, LayoutOrder = 1})
    Kit.fill(spacer)
    Kit.button(row, "Generate report", "primary", function() ui.actions.report() end, self.connections, {LayoutOrder = 2})
    Kit.text(card, "Script source is never included. Large reports are split into pages — copy them in order, with nothing in between.",
        "quiet", {LayoutOrder = 1})

    self.pager = Kit.row(parent, Space.sm, Theme.Control, {Name = "Pager", LayoutOrder = 2})
    self.previous = Kit.button(self.pager, "‹ Previous", "ghost", function() self:show(self.page - 1) end, self.connections)
    self.pageLabel = Kit.inline(self.pager, "1 / 1", "quiet", {LayoutOrder = 1})
    self.next = Kit.button(self.pager, "Next ›", "ghost", function() self:show(self.page + 1) end, self.connections,
        {LayoutOrder = 2})
    local gap = Kit.frame(self.pager, {Size = UDim2.new(), AutomaticSize = Enum.AutomaticSize.None, LayoutOrder = 3})
    Kit.fill(gap)
    Kit.button(self.pager, "Select all", "secondary", function()
        self.box:CaptureFocus(); self.box.CursorPosition = 1; self.box.SelectionStart = #self.box.Text + 1
    end, self.connections, {LayoutOrder = 4})

    self.box = Kit.make("TextBox", {Name = "ReportText", Text = ui.reportChunks[1], TextEditable = false, MultiLine = true,
        ClearTextOnFocus = false, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top, BackgroundColor3 = Color.surface, BorderSizePixel = 0,
        TextColor3 = Color.muted, Font = Theme.Font.mono, TextSize = 12, Size = UDim2.new(1, 0, 0, 220),
        AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3}, parent)
    Kit.corner(self.box, Theme.Radius.lg); Kit.stroke(self.box); Kit.padding(self.box, Space.lg)
    self:show(1)
    return self
end

function Report:show(page: number)
    local chunks = self.ui.reportChunks
    self.page = math.clamp(page, 1, #chunks)
    self.box.Text = chunks[self.page]
    self.box.TextColor3 = if self.ui.reportReady then Color.text else Color.quiet
    self.pageLabel.Text = string.format("Page %d of %d", self.page, #chunks)
    local paged = #chunks > 1
    self.previous.Visible, self.pageLabel.Visible, self.next.Visible = paged, paged, paged
end

function Report:render(state)
    self.format:set(state.format)
end

function Report:destroy()
    for _, connection in self.connections do connection:Disconnect() end
end

return Report
