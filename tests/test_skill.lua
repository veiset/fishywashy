-- The fishing skill total and where it comes from: rank, bait, gear and buffs

local CharacterInfo = ns.CharacterInfo

test("rank only", function()
    expect_eq(CharacterInfo.GetFishingSkill(), { rank = 150, lure = 0, gear = 0, buffs = 0, total = 150 })
end)

test("no skill for a character without Fishing", function()
    SKILL.rank = nil
    expect_eq(CharacterInfo.GetFishingSkill(), nil)
end)

test("bait comes from the game's modifier", function()
    ApplyBait(75)
    local skill = CharacterInfo.GetFishingSkill()
    expect_eq(skill.lure, 75, "bait")
    expect_eq(skill.total, 225, "total")
end)

-- Reported for 1.5.0: the game's modifier holds the food as well as the bait, so the food was
-- counted twice and shown as part of the bait
test("food is counted once, with bait", function()
    ApplyBait(75)
    EatFishingFood(8)
    expect_eq(CharacterInfo.GetFishingSkill(), { rank = 150, lure = 75, gear = 0, buffs = 8, total = 233 })
end)

test("food is counted once, without bait", function()
    EatFishingFood(8)
    expect_eq(CharacterInfo.GetFishingSkill(), { rank = 150, lure = 0, gear = 0, buffs = 8, total = 158 })
end)

test("buffs that only mention fishing don't raise the skill", function()
    BUFFS = { { name = "Uncommon Fishing", lines = { { "Uncommon Fishing" }, { "Catch 2 more fish" } } } }
    expect_eq(CharacterInfo.GetFishingSkill().buffs, 0, "buffs")
    expect_eq(CharacterInfo.GetOtherFishingBuff().name, "Uncommon Fishing", "other fishing buff")
end)

test("gear bonuses from Equip lines and enchants, not requirements", function()
    GEAR_TOOLTIPS[16] = { { "Arcanite Fishing Pole" }, { "Equip: Increased Fishing +35." },
        { "Requires Fishing (300)" } }
    GEAR_TOOLTIPS[10] = { { "Gloves" }, { "Enchanted: Fishing +2" } }
    local skill = CharacterInfo.GetFishingSkill()
    expect_eq(skill.gear, 37, "gear")
    expect_eq(skill.total, 187, "total")
end)

test("the food buff's time left counts down, then is gone", function()
    EatFishingFood(8)
    CharacterInfo.GetFishingSkill()
    expect_near(CharacterInfo.GetFoodBuffTimeLeft(), 900, "at first")
    Wait(60)
    expect_near(CharacterInfo.GetFoodBuffTimeLeft(), 840, "a minute later")
    Wait(900)
    expect_eq(CharacterInfo.GetFoodBuffTimeLeft(), nil, "after it ran out")
end)

-- Addons can't read buffs in combat
test("in combat the last buffs read are kept", function()
    EatFishingFood(8)
    CharacterInfo.GetFishingSkill()
    IN_COMBAT = true
    BUFFS = {}
    local skill = CharacterInfo.GetFishingSkill()
    expect_eq(skill.buffs, 8, "buffs")
    expect_eq(skill.total, 158, "total")
end)
