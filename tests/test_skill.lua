-- The fishing skill total and where it comes from: rank, bait, gear and buffs

local CharacterInfo = ns.CharacterInfo

local FOOD_BUFF = { name = "Well Fed", expires = GAME_TIME + 900,
    lines = { { "Well Fed" }, { "Your Fishing Skill is increased by 8." } } }

local function Reset()
    SKILL = { rank = 150, modifier = 0 }
    BUFFS, GEAR_TOOLTIPS = {}, {}
end

test("rank only", function()
    Reset()
    local skill = CharacterInfo.GetFishingSkill()
    expect_eq(skill.rank, 150, "rank")
    expect_eq(skill.lure, 0, "bait")
    expect_eq(skill.total, 150, "total")
end)

test("bait comes from the game's modifier", function()
    Reset()
    SKILL.modifier = 75
    local skill = CharacterInfo.GetFishingSkill()
    expect_eq(skill.lure, 75, "bait")
    expect_eq(skill.total, 225, "total")
end)

-- Yivry's report: the game's modifier holds the food as well as the bait
test("food is counted once, with bait", function()
    Reset()
    SKILL.modifier = 75 + 8
    BUFFS = { FOOD_BUFF }
    local skill = CharacterInfo.GetFishingSkill()
    expect_eq(skill.buffs, 8, "buffs")
    expect_eq(skill.lure, 75, "bait")
    expect_eq(skill.total, 150 + 75 + 8, "total")
end)

test("food is counted once, without bait", function()
    Reset()
    SKILL.modifier = 8
    BUFFS = { FOOD_BUFF }
    local skill = CharacterInfo.GetFishingSkill()
    expect_eq(skill.lure, 0, "bait")
    expect_eq(skill.total, 158, "total")
end)

test("buffs that only mention fishing don't raise the skill", function()
    Reset()
    BUFFS = { { name = "Uncommon Fishing", lines = { { "Uncommon Fishing" }, { "Catch 2 more fish" } } } }
    local skill = CharacterInfo.GetFishingSkill()
    expect_eq(skill.buffs, 0, "buffs")
    expect_eq(CharacterInfo.GetOtherFishingBuff().name, "Uncommon Fishing", "other fishing buff")
end)

test("gear bonuses from Equip lines and enchants", function()
    Reset()
    GEAR_TOOLTIPS[16] = { { "Arcanite Fishing Pole" }, { "Equip: Increased Fishing +35." },
        { "Requires Fishing (300)" } }
    GEAR_TOOLTIPS[10] = { { "Gloves" }, { "Enchanted: Fishing +2" } }
    local skill = CharacterInfo.GetFishingSkill()
    expect_eq(skill.gear, 37, "gear")
    expect_eq(skill.total, 187, "total")
end)

test("the food buff's time left", function()
    Reset()
    BUFFS = { FOOD_BUFF }
    CharacterInfo.GetFishingSkill()
    expect_near(CharacterInfo.GetFoodBuffTimeLeft(), FOOD_BUFF.expires - GAME_TIME, "time left")
end)

test("in combat the last buffs read are kept", function()
    Reset()
    SKILL.modifier = 8
    BUFFS = { FOOD_BUFF }
    CharacterInfo.GetFishingSkill()
    IN_COMBAT = true
    BUFFS = {}
    local skill = CharacterInfo.GetFishingSkill()
    IN_COMBAT = false
    expect_eq(skill.buffs, 8, "buffs")
    expect_eq(skill.total, 158, "total")
end)
