--!strict
-- Design tokens for the whole panel. Pages never hard-code colors or sizes.
local rgb = Color3.fromRGB
local Theme = {}

Theme.Color = {
    canvas = rgb(15, 16, 20),       -- window background
    surface = rgb(21, 22, 27),      -- cards
    raised = rgb(28, 29, 36),       -- inputs, insets, selected segments
    hover = rgb(35, 37, 45),        -- hovered rows and buttons
    line = rgb(37, 39, 48),         -- hairline borders and dividers
    lineStrong = rgb(55, 58, 70),   -- hovered/focused borders
    text = rgb(236, 237, 242),
    muted = rgb(158, 162, 177),
    quiet = rgb(108, 112, 128),
    accent = rgb(176, 156, 255),    -- Optic lavender, used sparingly
    accentHover = rgb(196, 181, 255),
    accentSoft = rgb(38, 33, 58),
    onAccent = rgb(17, 15, 27),
    good = rgb(122, 209, 167),
    warn = rgb(238, 190, 117),
    warnSoft = rgb(45, 36, 24),
    bad = rgb(240, 124, 124),
}

Theme.Font = {
    regular = Enum.Font.BuilderSans,
    medium = Enum.Font.BuilderSansMedium,
    bold = Enum.Font.BuilderSansBold,
    mono = Enum.Font.RobotoMono,
}

Theme.Text = {tiny = 11, small = 12, body = 14, title = 15, heading = 17, value = 24, hero = 30}
Theme.Space = {xs = 4, sm = 8, md = 12, lg = 16, xl = 20}
Theme.Radius = {sm = 6, md = 8, lg = 10}
Theme.Control = 32 -- button, segment and input height
Theme.Narrow = 620 -- below this width the toolbar stacks into two rows

-- Rich text color tag for secondary inline text, e.g. tab counts.
function Theme.hex(color: Color3): string
    return string.format("#%02x%02x%02x", math.round(color.R * 255), math.round(color.G * 255), math.round(color.B * 255))
end

return Theme
