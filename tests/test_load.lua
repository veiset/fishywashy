-- The addon loads and starts up as it does in the game

test("prints the welcome message", function()
    expect(PRINTED[1] and PRINTED[1]:find("loaded"), "first line printed: " .. tostring(PRINTED[1]))
end)

test("starts with the default settings", function()
    local Storage = ns.Storage
    expect_eq(Storage.GetSetting("enabled"), true, "enabled")
    expect_eq(Storage.GetSetting("autoLoot"), true, "autoLoot")
    expect_eq(Storage.GetSetting("windowOpacity"), 0.5, "windowOpacity")
    expect_eq(Storage.GetSetting("castMode"), "doubleClick", "castMode")
end)

test("handles a loading screen and equipping a pole", function()
    FireEvent("PLAYER_ENTERING_WORLD", true, false)
    Wait(1)
    EquipMainHand(FISHING_POLE)
    FireEvent("BAG_UPDATE_DELAYED")
    EquipMainHand(nil)
end)

test("/fishy toggles the window without errors", function()
    SlashCmdList.FISHYWASHY("")
    SlashCmdList.FISHYWASHY("")
end)
