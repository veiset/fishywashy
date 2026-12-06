-- Easy cast: the double right-click, the hotkey, and what a click on the cast button does

local Storage = ns.Storage

local NIGHTCRAWLERS, LIGHT_FEATHER = 6530, 17056

-- What clicking the cast button would do now
local function ClickCastButton()
    FishyWashyCastButton:Click()
    local attrs = FishyWashyCastButton.attrs
    if attrs.type == "macro" then
        return "macro", attrs.macrotext
    end
    return attrs.spell, attrs.unit
end

test("a double right-click with a pole equipped casts", function()
    EquipMainHand(FISHING_POLE)
    RightClickWorld()
    expect_eq(BINDINGS.BUTTON2, nil, "after one click")
    Wait(0.2)
    RightClickWorld()
    expect_eq(BINDINGS.BUTTON2 and BINDINGS.BUTTON2.action, "FishyWashyCastButton", "after two")
end)

test("two slow right-clicks don't cast", function()
    EquipMainHand(FISHING_POLE)
    RightClickWorld()
    Wait(1)
    RightClickWorld()
    expect_eq(BINDINGS.BUTTON2, nil)
end)

test("a double right-click without a pole does nothing", function()
    EquipMainHand(SWORD)
    RightClickWorld()
    RightClickWorld()
    expect_eq(BINDINGS.BUTTON2, nil)
end)

test("an unused double right-click doesn't stay bound", function()
    EquipMainHand(FISHING_POLE)
    RightClickWorld()
    RightClickWorld()
    Wait(1)
    expect_eq(BINDINGS.BUTTON2, nil)
end)

test("no double right-click cast in hotkey mode", function()
    Storage.SetSetting("castMode", "hotkey")
    EquipMainHand(FISHING_POLE)
    RightClickWorld()
    RightClickWorld()
    expect_eq(BINDINGS.BUTTON2, nil)
end)

test("the hotkey is bound only while a pole is equipped", function()
    Storage.SetSetting("castMode", "hotkey")
    Storage.SetSetting("castKey", "F")
    EquipMainHand(FISHING_POLE)
    expect_eq(BINDINGS.F and BINDINGS.F.action, "FishyWashyCastButton", "with pole")
    EquipMainHand(SWORD)
    expect_eq(BINDINGS.F, nil, "without")
end)

test("one key can both cast and reel in", function()
    Storage.SetSetting("castMode", "hotkey")
    Storage.SetSetting("castKey", "F")
    Storage.SetSetting("reelInKey", "F")
    EquipMainHand(FISHING_POLE)
    StartFishing()
    expect_eq(BINDINGS.F and BINDINGS.F.action, "INTERACTTARGET", "while the line is out")
    StopFishing()
    expect_eq(BINDINGS.F and BINDINGS.F.action, "FishyWashyCastButton", "after")
end)

test("the cast button casts Fishing", function()
    expect_eq(ClickCastButton(), "Fishing")
end)

test("the cast button applies bait first when none is applied", function()
    BAGS = { [NIGHTCRAWLERS] = 5 }
    local kind, macro = ClickCastButton()
    expect_eq(kind, "macro", "the click")
    expect_match(macro, "/use item:" .. NIGHTCRAWLERS, "the macro")
    -- The next click, with the bait on, casts
    ApplyBait(50)
    expect_eq(ClickCastButton(), "Fishing", "the next click")
end)

test("no bait is applied with auto bait off", function()
    Storage.SetSetting("autoBait", false)
    BAGS = { [NIGHTCRAWLERS] = 5 }
    expect_eq(ClickCastButton(), "Fishing")
end)

local function LevitatingPriest(secondsLeft)
    PLAYER = { class = "PRIEST", level = 40 }
    KNOWN_SPELLS[LEVITATE_SPELL] = true
    BAGS[LIGHT_FEATHER] = 3
    BUFFS = { { name = "Levitate", spellId = LEVITATE_SPELL, expires = GetTime() + secondsLeft } }
    Storage.SetSetting("autoLevitate", true)
end

test("Levitate is cast again when it's about to run out", function()
    LevitatingPriest(10)
    local spell, unit = ClickCastButton()
    expect_eq(spell, "Levitate", "spell")
    expect_eq(unit, "player", "on")
end)

test("Levitate with time left isn't cast again", function()
    LevitatingPriest(120)
    expect_eq(ClickCastButton(), "Fishing")
end)

test("Levitate isn't cast when it's off, or without a Light Feather", function()
    LevitatingPriest(10)
    BUFFS = {}
    expect_eq(ClickCastButton(), "Fishing", "not on")
    LevitatingPriest(10)
    BAGS[LIGHT_FEATHER] = 0
    expect_eq(ClickCastButton(), "Fishing", "no feather")
end)
