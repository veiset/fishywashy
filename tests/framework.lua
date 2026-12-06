-- The test framework: loading the addon, test(name, fn) and the checks.
--
-- Each test runs in its own fresh Lua with the addon just loaded, so nothing a test changes
-- reaches another test. The code outside the tests in a file runs again for every test.

-- Set by run.py: ADDON = { name, files = { { name, source } } }, in the .toc's order, and
-- RUN_ONLY = the number of the one test to run, or nil to only list the tests
RESULTS = {}

-- Loads the addon as the game does on login: every file in order, then the start-up events.
-- FishyWashyDB is what was saved last time, if a test set it first.
function LoadAddon()
    ns = {}
    for _, file in ipairs(ADDON.files) do
        local chunk, err = loadstring(file.source, "@" .. file.name)
        if not chunk then error(err, 0) end
        chunk(ADDON.name, ns)
    end
    FireEvent("ADDON_LOADED", ADDON.name)
    FireEvent("PLAYER_LOGIN")
    FireEvent("PLAYER_ENTERING_WORLD", true, false)
end

-- Test helper: logs out and back in, like /reload. The saved variables, game settings and
-- character are kept; frames and timers start over. ns is new afterwards, so get modules from
-- it again: ns.Storage, not a local from before the reload.
function Reload()
    FireEvent("PLAYER_LOGOUT")
    ResetFrames()
    LoadAddon()
end

local function Show(value, depth)
    depth = depth or 0
    if type(value) == "string" then return ("%q"):format(value) end
    if type(value) ~= "table" or depth > 3 then return tostring(value) end
    local keys = {}
    for k in pairs(value) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local parts = {}
    for _, k in ipairs(keys) do
        local key = type(k) == "number" and k <= #value and "" or (tostring(k) .. " = ")
        parts[#parts + 1] = key .. Show(value[k], depth + 1)
    end
    return "{ " .. table.concat(parts, ", ") .. " }"
end

local function Same(a, b)
    if a == b then return true end
    if type(a) ~= "table" or type(b) ~= "table" then return false end
    for k, v in pairs(a) do
        if not Same(v, b[k]) then return false end
    end
    for k in pairs(b) do
        if a[k] == nil then return false end
    end
    return true
end

-- A failed check, as opposed to an error in the addon or the test: reported with the line of
-- the check, without a stack
local function Fail(message, what)
    local info = debug.getinfo(3, "Sl")
    error({ failed = ("%s:%d: %s%s"):format(info.short_src, info.currentline, what and (what .. ": ") or "",
        message) }, 0)
end

-- The lines of a stack trace in the addon and the tests, not in here or in the stand-ins
local function ShortTrace(trace)
    local lines = {}
    for line in trace:gmatch("[^\n]+") do
        if line:find("%.lua:%d+") and not line:find("tests/framework.lua") and not line:find("tests/wow_api.lua") then
            lines[#lines + 1] = "    " .. line:gsub("^%s+", "")
        end
    end
    return table.concat(lines, "\n")
end

local count = 0

-- A test: fn runs, and passes unless a check fails or there's an error
function test(name, fn)
    count = count + 1
    if RUN_ONLY ~= count then
        RESULTS[count] = { name = name }
        return
    end
    local ok, err = xpcall(fn, function(e)
        if type(e) == "table" and e.failed then return e.failed end
        return tostring(e) .. "\n" .. ShortTrace(debug.traceback("", 2))
    end)
    RESULTS[count] = { name = name, ran = true, ok = ok, err = not ok and err or nil }
end

-- The same value; tables are the same when everything in them is
function expect_eq(actual, expected, what)
    if not Same(actual, expected) then
        Fail(("expected %s, got %s"):format(Show(expected), Show(actual)), what)
    end
end

-- A number within 0.01 of the expected one
function expect_near(actual, expected, what)
    if type(actual) ~= "number" or math.abs(actual - expected) > 0.01 then
        Fail(("expected about %s, got %s"):format(Show(expected), Show(actual)), what)
    end
end

-- Anything but false and nil
function expect(value, what)
    if not value then
        Fail("expected it to be true", what)
    end
end

-- Text containing the Lua pattern
function expect_match(text, pattern, what)
    if type(text) ~= "string" or not text:find(pattern) then
        Fail(("expected text matching %s, got %s"):format(Show(pattern), Show(text)), what)
    end
end

-- A visible text on screen containing the Lua pattern; returns it and its frame
function expect_text(pattern, what)
    local text, frame = FindText(pattern)
    if not text then
        Fail(("no visible text matching %s"):format(Show(pattern)), what)
    end
    return text, frame
end

-- No visible text on screen containing the Lua pattern
function expect_no_text(pattern, what)
    local text = FindText(pattern)
    if text then
        Fail(("expected no visible text matching %s, found %s"):format(Show(pattern), Show(text)), what)
    end
end
