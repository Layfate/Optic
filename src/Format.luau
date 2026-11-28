--!strict
-- Display formatting shared by every page. Missing values read as "—".
local Format = {}

local function finite(value: any): boolean
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end
Format.finite = finite

function Format.number(value: any, suffix: string?, decimals: number?): string
    if not finite(value) then return "—" end
    return string.format("%." .. tostring(decimals or 1) .. "f%s", value, suffix or "")
end

function Format.signed(value: any, suffix: string?): string
    if not finite(value) then return "—" end
    return string.format("%+.1f%s", value, suffix or "")
end

-- 12345 -> "12,345"
function Format.integer(value: any): string
    if not finite(value) then return "—" end
    local digits = tostring(math.floor(value + 0.5))
    local sign, body = string.match(digits, "^(%-?)(%d+)$")
    if not body then return digits end
    local grouped = string.reverse((string.gsub(string.reverse(body), "(%d%d%d)", "%1,")))
    if string.sub(grouped, 1, 1) == "," then grouped = string.sub(grouped, 2) end
    return (sign or "") .. grouped
end

function Format.memory(mb: any): string
    if not finite(mb) then return "—" end
    if mb >= 1024 then return string.format("%.2f GB", mb / 1024) end
    return string.format("%.1f MB", mb)
end

function Format.plural(count: number, word: string): string
    return Format.integer(count) .. " " .. word .. (if count == 1 then "" else "s")
end

return Format
