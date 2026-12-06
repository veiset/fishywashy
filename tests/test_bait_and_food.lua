-- Picking the bait and food to show buttons for

local Bait, CharacterInfo = ns.Bait, ns.CharacterInfo

local BRIGHT_BAUBLES, NIGHTCRAWLERS, CAMPERS_LURE = 6532, 6530, 291005
local REDGILL, HALIBUT, CATFISH = 13930, 8957, 4593

test("no bait or food in the bags", function()
    BAGS = {}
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
    ITEM_TOOLTIPS[BRIGHT_BAUBLES] = nil
end)

test("the best food in the bags", function()
    BAGS = { [CATFISH] = 3, [HALIBUT] = 1, [REDGILL] = 2 }
    expect_eq(CharacterInfo.GetBestFood(), REDGILL)
end)

test("food the level is too low for is skipped", function()
    BAGS = { [CATFISH] = 3, [HALIBUT] = 1 }
    ITEM_TOOLTIPS[HALIBUT] = { { "Spinefin Halibut" }, { "Requires Level 45", red = true } }
    expect_eq(CharacterInfo.GetBestFood(), CATFISH)
    ITEM_TOOLTIPS[HALIBUT] = nil
end)

test("bait time left", function()
    BAIT_LEFT = nil
    expect_eq(Bait.GetTimeLeft(), nil, "no bait")
    BAIT_LEFT = 570
    expect_eq(Bait.GetTimeLeft(), 570, "bait applied")
    BAIT_LEFT = nil
end)
