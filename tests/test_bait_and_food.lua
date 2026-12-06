-- Picking the bait and food to use, and counting the bait used

local Bait, CharacterInfo, Stats = ns.Bait, ns.CharacterInfo, ns.Stats

local BRIGHT_BAUBLES, NIGHTCRAWLERS, CAMPERS_LURE = 6532, 6530, 291005
local REDGILL, HALIBUT, CATFISH = 13930, 8957, 4593

test("no bait or food in the bags", function()
    expect_eq(Bait.GetBest(), nil, "bait")
    expect_eq(CharacterInfo.GetBestFood(), nil, "food")
end)

test("the strongest bait in the bags", function()
    BAGS = { [NIGHTCRAWLERS] = 5, [CAMPERS_LURE] = 1, [BRIGHT_BAUBLES] = 2 }
    expect_eq(Bait.GetBest(), BRIGHT_BAUBLES)
end)

test("Camper's Lure beats weaker bait", function()
    BAGS = { [NIGHTCRAWLERS] = 5, [CAMPERS_LURE] = 1 }
    expect_eq(Bait.GetBest(), CAMPERS_LURE)
end)

test("bait the skill is too low for is skipped", function()
    BAGS = { [NIGHTCRAWLERS] = 5, [BRIGHT_BAUBLES] = 2 }
    ITEM_TOOLTIPS[BRIGHT_BAUBLES] = { { "Bright Baubles" }, { "Requires Fishing (100)", red = true } }
    expect_eq(Bait.GetBest(), NIGHTCRAWLERS)
end)

test("the best food in the bags", function()
    BAGS = { [CATFISH] = 3, [HALIBUT] = 1, [REDGILL] = 2 }
    expect_eq(CharacterInfo.GetBestFood(), REDGILL)
end)

test("food the level is too low for is skipped", function()
    BAGS = { [CATFISH] = 3, [HALIBUT] = 1 }
    ITEM_TOOLTIPS[HALIBUT] = { { "Spinefin Halibut" }, { "Requires Level 45", red = true } }
    expect_eq(CharacterInfo.GetBestFood(), CATFISH)
end)

test("bait time left", function()
    expect_eq(Bait.GetTimeLeft(), nil, "no bait")
    ApplyBait(75, 570)
    expect_eq(Bait.GetTimeLeft(), 570, "bait applied")
end)

test("bait is counted as used once it leaves the bags", function()
    BAGS = { [NIGHTCRAWLERS] = 5 }
    Bait.WatchForUse(NIGHTCRAWLERS)
    Wait(1)
    expect_eq(Stats.GetBaitSummary(), 0, "before it's used")
    BAGS[NIGHTCRAWLERS] = 4
    Wait(1)
    local total, entries = Stats.GetBaitSummary()
    expect_eq(total, 1, "baits used")
    expect_eq(entries[1].itemID, NIGHTCRAWLERS, "which bait")
end)

test("a click that doesn't use the bait isn't counted", function()
    BAGS = { [NIGHTCRAWLERS] = 5 }
    Bait.WatchForUse(NIGHTCRAWLERS)
    Wait(30)
    BAGS[NIGHTCRAWLERS] = 4
    Wait(5)
    expect_eq(Stats.GetBaitSummary(), 0)
end)
