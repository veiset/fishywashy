-- Recording casts and catches, and the stats made from them

local Storage, Stats, Catches, Config = ns.Storage, ns.Stats, ns.Catches, ns.Config

local SMALLFISH, MACKEREL = 6291, 21071

local function Reset()
    Catches.ResetAll()
end

test("a catch is recorded with its cast", function()
    Reset()
    Fish({ { SMALLFISH, 1 } })
    expect_eq(#Storage.GetCatches(), 1, "catches")
    expect_eq(Storage.GetCatches()[1].itemID, SMALLFISH, "item")
    expect_eq(Storage.GetCatches()[1].zone, "Elwynn Forest", "zone")
    local casts = Storage.GetCasts()
    expect_eq(#casts, 1, "casts")
    expect_eq(casts[1].caught, true, "caught")
    expect_near(casts[1].seconds, 8, "seconds to catch")
end)

test("a missed bobber counts as an unsuccessful cast", function()
    Reset()
    Fish(nil)
    expect_eq(#Storage.GetCatches(), 0, "catches")
    expect_eq(#Storage.GetCasts(), 1, "casts")
    expect_eq(Storage.GetCasts()[1].caught, false, "caught")
end)

test("loot that isn't from fishing isn't recorded", function()
    Reset()
    LOOT_IS_FISHING = false
    LOOT = { { link = select(2, GetItemInfo(SMALLFISH)), quantity = 1 } }
    FireEvent("LOOT_OPENED")
    FireEvent("LOOT_CLOSED")
    LOOT, LOOT_IS_FISHING = nil, true
    expect_eq(#Storage.GetCatches(), 0)
end)

test("LOOT_READY and LOOT_OPENED record the loot once", function()
    Reset()
    Fish({ { SMALLFISH, 2 } })
    local total = Stats.GetSummary(false)
    expect_eq(total, 2)
end)

test("summary counts each item and its share", function()
    Reset()
    Fish({ { SMALLFISH, 1 } })
    Fish({ { SMALLFISH, 2 } })
    Fish({ { MACKEREL, 1 } })
    local total, entries, caught = Stats.GetSummary(false)
    expect_eq(total, 4, "total")
    expect_eq(caught, 4, "caught")
    expect_eq(entries[1].itemID, SMALLFISH, "most caught first")
    expect_eq(entries[1].count, 3, "count")
    expect_near(entries[1].percent, 75, "share")
end)

test("summary can include missed casts", function()
    Reset()
    Fish({ { SMALLFISH, 1 } })
    Fish(nil)
    local total, entries = Stats.GetSummary(true)
    expect_eq(total, 2, "total")
    expect_eq(#entries, 2, "entries")
    local rate, caught, casts = Stats.GetCastSummary()
    expect_near(rate, 50, "catch rate")
    expect_eq(caught, 1, "caught")
    expect_eq(casts, 2, "casts")
end)

test("recent catches and misses, newest first", function()
    Reset()
    Fish({ { SMALLFISH, 1 } })
    Fish(nil)
    Fish({ { MACKEREL, 1 } })
    local recent = Catches.GetRecent(10)
    expect_eq(#recent, 3, "entries")
    expect_eq(recent[1].itemID, MACKEREL, "newest")
    expect_eq(recent[2].missed, true, "then the miss")
    expect_eq(recent[3].itemID, SMALLFISH, "oldest")
end)

test("fishing time leaves out long breaks", function()
    Reset()
    Fish({ { SMALLFISH, 1 } }, 10)
    -- An hour away: only Config.FISHING_BREAK of it counts
    Wait(3600)
    Fish({ { SMALLFISH, 1 } }, 10)
    -- Each Fish is the cast plus 2 seconds; the break is capped
    local expected = 10 + Config.FISHING_BREAK + 10 + 2
    expect_near(Stats.GetFishingTime(), expected, "fishing time")
    expect(Stats.GetSessionLength() > 3600, "the session length includes the break")
end)

test("fish per hour", function()
    expect_near(Stats.GetPerHour(30, 1800), 60)
    expect_near(Stats.GetPerHour(5, 0), 5 * 3600, "no time yet doesn't divide by zero")
end)

test("a new session keeps the all-time totals", function()
    Reset()
    Fish({ { SMALLFISH, 1 } })
    Catches.Reset()
    expect_eq(#Storage.GetCatches(), 0, "session catches")
    expect_eq(Stats.GetGlobalSummary(), 1, "all-time total")
    expect_eq(Storage.GetStatsStart(), nil, "session start")
end)

test("deleting all data keeps the settings", function()
    Storage.SetSetting("windowOpacity", 0.9)
    Fish({ { SMALLFISH, 1 } })
    Catches.ResetAll()
    expect_eq(Stats.GetGlobalSummary(), 0, "all-time total")
    expect_eq(Storage.GetSetting("windowOpacity"), 0.9, "setting")
end)

test("all-time zones and areas", function()
    Reset()
    Fish({ { SMALLFISH, 1 } })
    local zone = Stats.GetZoneSummary()[1]
    expect_eq(zone.zone, "Elwynn Forest", "zone")
    expect_eq(zone.subzones[1].name, "Crystal Lake", "area")
    expect_eq(zone.subzones[1].items[1].itemID, SMALLFISH, "area's item")
end)
