-- Auto Loot and Sound in Background follow FishyWashy's settings while a pole is equipped,
-- and are set back to the player's own afterwards

local Storage = ns.Storage

local function Reset(autoLoot, soundInBackground)
    EquipMainHand(nil)
    CVARS.autoLootDefault = autoLoot
    CVARS.Sound_EnableSoundWhenGameIsInBG = soundInBackground
    Storage.SetSetting("autoLoot", nil)
    Storage.SetSetting("soundInBackground", nil)
end

test("equipping a pole turns Auto Loot on, unequipping sets it back", function()
    Reset("0", "0")
    EquipMainHand(FISHING_POLE)
    expect_eq(CVARS.autoLootDefault, "1", "with pole")
    expect_eq(CVARS.Sound_EnableSoundWhenGameIsInBG, "1", "sound in background with pole")
    EquipMainHand(SWORD)
    expect_eq(CVARS.autoLootDefault, "0", "after")
    expect_eq(CVARS.Sound_EnableSoundWhenGameIsInBG, "0", "sound in background after")
end)

test("with the option off, Auto Loot is off while the pole is equipped", function()
    Reset("1", "0")
    Storage.SetSetting("autoLoot", false)
    EquipMainHand(FISHING_POLE)
    expect_eq(CVARS.autoLootDefault, "0", "with pole")
    EquipMainHand(nil)
    expect_eq(CVARS.autoLootDefault, "1", "after")
end)

test("with Sound in background off, the player's setting is left alone", function()
    Reset("0", "0")
    Storage.SetSetting("soundInBackground", false)
    EquipMainHand(FISHING_POLE)
    expect_eq(CVARS.Sound_EnableSoundWhenGameIsInBG, "0")
end)

test("logging out with the pole on saves the player's own settings", function()
    Reset("0", "0")
    EquipMainHand(FISHING_POLE)
    FireEvent("PLAYER_LOGOUT")
    expect_eq(CVARS.autoLootDefault, "0", "auto loot")
    expect_eq(CVARS.Sound_EnableSoundWhenGameIsInBG, "0", "sound in background")
end)

test("changes wait until combat ends", function()
    Reset("0", "0")
    IN_COMBAT = true
    EquipMainHand(FISHING_POLE)
    expect_eq(CVARS.autoLootDefault, "0", "in combat")
    IN_COMBAT = false
    FireEvent("PLAYER_REGEN_ENABLED")
    expect_eq(CVARS.autoLootDefault, "1", "after combat")
end)

test("checked again a second after a loading screen", function()
    Reset("0", "0")
    EQUIPPED[16] = FISHING_POLE
    FireEvent("PLAYER_ENTERING_WORLD", false, true)
    expect_eq(CVARS.autoLootDefault, "0", "right away")
    Wait(1)
    expect_eq(CVARS.autoLootDefault, "1", "after a second")
end)
