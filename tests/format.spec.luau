local count = 0
local failures = {}
local function test(name, run)
    local ok, message = pcall(run)
    if not ok then table.insert(failures, name .. ": " .. tostring(message)) end
    count += 1
    print(if ok then "PASS" else "FAIL", name)
end
local Format = require(script.Parent.Format)

test("missing and non-finite values render as a dash", function()
    for _, value in {nil, 0 / 0, math.huge, -math.huge, "12"} do
        assert(Format.number(value) == "—")
        assert(Format.signed(value) == "—")
        assert(Format.integer(value) == "—")
        assert(Format.memory(value) == "—")
    end
end)
test("numbers keep their requested precision and suffix", function()
    assert(Format.number(20.46, " ms") == "20.5 ms")
    assert(Format.number(3, " s", 0) == "3 s")
    assert(Format.signed(1.25, " MB") == "+1.3 MB" or Format.signed(1.25, " MB") == "+1.2 MB")
    assert(Format.signed(-4, " MB") == "-4.0 MB")
end)
test("integers are grouped by thousands", function()
    assert(Format.integer(0) == "0")
    assert(Format.integer(999) == "999")
    assert(Format.integer(1000) == "1,000")
    assert(Format.integer(9095) == "9,095")
    assert(Format.integer(1234567) == "1,234,567")
    assert(Format.integer(-25000) == "-25,000")
end)
test("memory switches to gigabytes past 1024 MB", function()
    assert(Format.memory(512.25) == "512.3 MB" or Format.memory(512.25) == "512.2 MB")
    assert(Format.memory(2127.6) == "2.08 GB")
end)
test("plural follows the count", function()
    assert(Format.plural(1, "script") == "1 script")
    assert(Format.plural(2, "script") == "2 scripts")
    assert(Format.plural(1200, "finding") == "1,200 findings")
end)

if #failures > 0 then error(table.concat(failures, "\n")) end
return count
