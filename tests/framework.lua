-- A small test framework: test("name", function() ... end), with the checks below. A failed
-- check stops its test and is reported with the line it's on.

RESULTS = {}

local function Fail(message)
    error(message, 3)
end

local function Show(value)
    if type(value) == "string" then return ("%q"):format(value) end
    return tostring(value)
end

function test(name, fn)
    local ok, err = pcall(fn)
    table.insert(RESULTS, { name = name, ok = ok, err = not ok and tostring(err) or nil })
end

-- actual == expected
function expect_eq(actual, expected, what)
    if actual ~= expected then
        Fail(("%sexpected %s, got %s"):format(what and (what .. ": ") or "", Show(expected), Show(actual)))
    end
end

-- A number within 0.01 of the expected one
function expect_near(actual, expected, what)
    if type(actual) ~= "number" or math.abs(actual - expected) > 0.01 then
        Fail(("%sexpected about %s, got %s"):format(what and (what .. ": ") or "", Show(expected), Show(actual)))
    end
end

function expect(condition, what)
    if not condition then
        Fail(what or "expected true")
    end
end
