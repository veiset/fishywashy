-- Starting up, and what's kept in the FishyWashyDB saved variable between logins.
-- After Reload() the modules are new, so they're taken from ns each time here.

local SMALLFISH = 6291

test("a first login prints how to open the window", function()
    expect_eq(#PRINTED, 1, "lines printed")
    expect_match(PlainText(PRINTED[1]), "FishyWashy loaded, equip a fishing rod or type /fishy to open")
end)

test("the default settings", function()
    local Storage = ns.Storage
    expect_eq(Storage.GetSetting("enabled"), true, "enabled")
    expect_eq(Storage.GetSetting("volume"), 0.85, "volume")
    expect_eq(Storage.GetSetting("castMode"), "doubleClick", "castMode")
    expect_eq(Storage.GetSetting("autoBait"), true, "autoBait")
    expect_eq(Storage.GetSetting("autoLoot"), true, "autoLoot")
    expect_eq(Storage.GetSetting("soundInBackground"), true, "soundInBackground")
    expect_eq(Storage.GetSetting("windowOpacity"), 0.5, "windowOpacity")
end)

test("settings, catches and the session survive a reload", function()
    ns.Storage.SetSetting("windowOpacity", 0.8)
    ns.Storage.SetSetting("autoLoot", false)
    Fish({ { SMALLFISH, 2 } })
    local start = ns.Storage.GetStatsStart()
    Reload()
    expect_eq(ns.Storage.GetSetting("windowOpacity"), 0.8, "opacity")
    expect_eq(ns.Storage.GetSetting("autoLoot"), false, "auto loot")
    expect_eq(ns.Stats.GetSummary(false), 2, "session total")
    expect_eq(ns.Stats.GetGlobalSummary(), 2, "all-time total")
    expect_eq(ns.Storage.GetStatsStart(), start, "session start")
end)

test("the welcome message sums up what was caught", function()
    Fish({ { SMALLFISH, 3 } })
    PRINTED = {}
    Reload()
    expect_match(PlainText(PRINTED[2]),
        "FishyWashy 3 caught so far, favourite zone: Elwynn Forest %(100%%%), sessions: 1")
end)

test("data saved by 1.3.1 loads, with defaults for the newer settings", function()
    FishyWashyDB = {
        version = 1,
        settings = { volume = 0.6, castMode = "hotkey", castKey = "F" },
        catches = { { itemID = SMALLFISH, link = ItemLink(SMALLFISH), icon = 1, quantity = 1,
            time = time() - 100, zone = "Elwynn Forest", subzone = "Crystal Lake" } },
        -- Casts had no end time yet
        casts = { { time = time() - 110, caught = true, seconds = 9 } },
        statsStart = time() - 110,
        globalItems = { [SMALLFISH] = { link = ItemLink(SMALLFISH), icon = 1, count = 40, lastSeen = time() - 100 } },
    }
    Reload()
    expect_eq(ns.Storage.GetSetting("volume"), 0.6, "a saved setting")
    expect_eq(ns.Storage.GetSetting("autoLoot"), true, "a newer setting")
    expect_eq(ns.Stats.GetGlobalSummary(), 40, "all-time total")
    expect_eq(#ns.Catches.GetRecent(5), 1, "recent catches")
    expect(ns.Stats.GetFishingTime() >= 0, "fishing time without end times")
    EquipMainHand(FISHING_POLE)
    expect_text("Total: 1", "the window shows the session")
end)

-- Up to 1.1.0 a checkbox turned double right-click to cast on and off
test("an unticked right-click cast from 1.1.0 becomes cast mode none", function()
    FishyWashyDB = { version = 1, settings = { rightClickCast = false } }
    Reload()
    expect_eq(ns.Storage.GetSetting("castMode"), "none", "cast mode")
    expect_eq(FishyWashyDB.settings.rightClickCast, nil, "the old setting")
end)

-- 1.4.0 and 1.4.1 kept the player's own Auto Loot setting on its own
test("an Auto Loot setting changed by 1.4.1 is still set back", function()
    CVARS.autoLootDefault = "1"
    FishyWashyDB = { version = 1, settings = {}, autoLootBackup = "0" }
    Reload()
    expect_eq(FishyWashyDB.autoLootBackup, nil, "the old backup")
    Wait(1)
    expect_eq(CVARS.autoLootDefault, "0", "set back, with no pole equipped")
end)
