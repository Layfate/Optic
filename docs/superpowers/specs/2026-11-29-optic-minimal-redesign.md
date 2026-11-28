# Optic 0.2 — minimal redesign and cleanup

## Goals

- A calmer, more modern panel: fewer filled surfaces, hairline borders, one accent color used only for primary actions and data.
- Better-organized source: the 467-line `UI.luau` split into tokens, a component kit, a shell and one module per tab.
- Measurable performance work on the hot paths: source lexing, scan scheduling, and Findings re-rendering during scans.

## Visual system (`src/Theme.luau`)

| Token | Value |
| --- | --- |
| Canvas / surface / raised | `#0F1014` / `#15161B` / `#1C1D24` |
| Hairline / strong line | `#252730` / `#373A46` |
| Text / muted / quiet | `#ECEDF2` / `#9EA2B1` / `#6C7080` |
| Accent (Optic lavender) | `#B09CFF`, soft `#26213A` |
| Status | good `#7AD1A7`, warn `#EEBE75`, bad `#F07C7C` |
| Radius | 6 controls inside tracks · 8 controls · 10 cards |
| Spacing | 4 · 8 · 12 · 16 · 20 |
| Control height | 32 |

Every card comes from `Kit.card`: surface fill, 1px `line` stroke, 10px radius, 16px padding. Buttons have four variants (primary, secondary, ghost, segment/tab) with 120 ms hover tweens.

## Layout

- Header: 34px logo, name and subtitle, a mode pill (Edit/Play). A hairline divider follows.
- Toolbar: `[Project | Selection] [Run scan]` on the left and `[Record CPU] [Set baseline]` on the right. Below 620px the two groups stack into full-width rows.
- Tabs: text tabs with a 2px accent underline and live counts (Findings, CPU). Below 480px the tabs share the width equally.
- Status line: a dot (accent while busy, red on error) and the current notice.
- Content: the root `UIListLayout` with a `UIFlexItem` fill, so no manual pixel layout is needed.

## Pages

- **Overview:** four metric tiles with status dots (2 columns below 640px), a frame-history chart with 60/30 fps guides that turns bars over 33 ms amber, and a get-started checklist that ticks itself off and then hides.
- **Findings:** a search field, an All/Review/Suggestion filter and a count. Compact cards show a severity dot, title, path:line and Open ↗. Clicking a card expands the explanation, the suggested fix and its evidence. Items to review sort first.
- **CPU:** a Client/Server toggle, a Record button, and a status dot. Ranked rows show a relative-cost meter and open their source on click.
- **Memory:** the session total with a delta pill against the baseline, a trend, and a category table with current/change columns and share meters.
- **Report:** a JSON/Markdown toggle, Generate, a pager shown only when there are several pages, Select all, and a monospace output.

## Performance

| Change | Effect |
| --- | --- |
| `Lexer.mask` copies plain runs between special characters instead of one char per `table.insert`; `Lexer.tokens` uses anchored `string.find` | 256 KB realistic source: 104 ms → 45 ms full scan in the test VM (`npm run bench`), identical token stream |
| Scanner loop/hot-callback context via depth counters | O(1) per check instead of walking the block stack |
| Scans yield on an 8 ms time budget instead of every 20 instances | fewer yields for small instances, no hitch on large scripts |
| Findings cards are keyed by finding and reused | a running scan creates only new cards instead of rebuilding up to 100 cards every refresh |
| Memory tag enums resolved once at load | no per-sample enum lookups |

## Verification (2026-11-29, Roblox Studio, local test place)

- `npm test`: 51 Luau behavioral tests pass, all 18 modules and the bundle compile, and 5 packaging/performance tests pass.
- Installed `.rbxmx` loaded in Studio. Overview, Findings (8 findings, expanded card), Memory (baseline + trend), Report (JSON, reassembled and parsed) and CPU (ranked rows) were rendered and captured at 798px. The narrow layout was checked at 426px: the toolbar stacks, the tabs fill, and the metric grid shows 2 columns.
- A real server CPU capture in Play completed with status `complete` and 2 rows.
- No Optic errors in the Studio output log.
- `dist/Optic.rbxm` must be rebuilt with `npm run build:rbxm` (Rojo) before a release.
