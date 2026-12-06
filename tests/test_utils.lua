-- Text formatting helpers

local Utils = ns.Utils

test("durations", function()
    expect_eq(Utils.FormatDuration(754), "12m 34s")
    expect_eq(Utils.FormatDuration(3900), "1h 05m")
end)

test("short times", function()
    expect_eq(Utils.FormatShortTime(45), "45s")
    expect_eq(Utils.FormatShortTime(570), "9m")
end)

test("clock", function()
    expect_eq(Utils.FormatClock(570), "9:30")
end)

test("time since", function()
    expect_eq(Utils.FormatTimeSince(time() - 12), "12s ago")
    expect_eq(Utils.FormatTimeSince(time() - 300), "5m ago")
    expect_eq(Utils.FormatTimeSince(time() - 3 * 3600), "3h ago")
    expect_eq(Utils.FormatTimeSince(time() - 2 * 86400), "2d ago")
end)

test("item name from a link", function()
    expect_eq(Utils.GetLinkName("|cffffffff|Hitem:6291::|h[Raw Brilliant Smallfish]|h|r"), "Raw Brilliant Smallfish")
    expect_eq(Utils.GetLinkName(nil), nil)
end)

test("count and percent", function()
    expect_eq(Utils.FormatCount(6, 46.2), "6 (46%)")
end)

test("coloured text", function()
    expect_eq(Utils.Color("none", Utils.RED), "|cffff4040none|r")
end)
