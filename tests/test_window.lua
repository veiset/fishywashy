-- The main window: when it shows, and what it says

local Storage, Panel = ns.Storage, ns.Panel

local SMALLFISH, MACKEREL, NIGHTCRAWLERS, CATFISH = 6291, 21071, 6530, 4593

test("hidden until a pole is equipped, and hidden again without it", function()
    expect(not FishyWashyFrame:IsShown(), "hidden at first")
    EquipMainHand(FISHING_POLE)
    expect(FishyWashyFrame:IsShown(), "shown with a pole")
    EquipMainHand(SWORD)
    expect(not FishyWashyFrame:IsShown(), "hidden without")
end)

test("/fishy opens and closes it", function()
    SlashCmdList.FISHYWASHY("")
    expect(FishyWashyFrame:IsShown(), "opened")
    SlashCmdList.FISHYWASHY("")
    expect(not FishyWashyFrame:IsShown(), "closed")
end)

test("closed with the x, it stays closed until a pole is equipped again", function()
    EquipMainHand(FISHING_POLE)
    FindButton("x"):Click()
    expect(not FishyWashyFrame:IsShown(), "closed")
    FireEvent("PLAYER_ENTERING_WORLD", false, false)
    Wait(1)
    expect(not FishyWashyFrame:IsShown(), "still closed after a loading screen")
    EquipMainHand(SWORD)
    EquipMainHand(FISHING_POLE)
    expect(FishyWashyFrame:IsShown(), "shown when the pole is equipped again")
end)

test("in combat it opens once combat ends", function()
    IN_COMBAT = true
    EquipMainHand(FISHING_POLE)
    expect(not FishyWashyFrame:IsShown(), "in combat")
    IN_COMBAT = false
    FireEvent("PLAYER_REGEN_ENABLED")
    expect(FishyWashyFrame:IsShown(), "after combat")
end)

test("the status line without a pole", function()
    SlashCmdList.FISHYWASHY("")
    expect_text("^Bait: no fishing pole equipped$")
end)

test("the status line shows the skill and no bait", function()
    EquipMainHand(FISHING_POLE)
    Wait(1)
    expect_text("^Fishing 150   Bait: none$")
end)

-- Reported for 1.5.0: food was counted twice in the total and shown as part of the bait
test("the status line counts food once, and not as bait", function()
    EquipMainHand(FISHING_POLE)
    ApplyBait(75, 570)
    EatFishingFood(8)
    Wait(1)
    expect_text("^Fishing 233   Bait: %+75 %(9:30%)$")
end)

test("the status line with food and no bait", function()
    EquipMainHand(FISHING_POLE)
    EatFishingFood(8)
    Wait(1)
    expect_text("^Fishing 158   Bait: none$")
end)

test("bait in the bags gets a button with its count", function()
    EquipMainHand(FISHING_POLE)
    expect_text("^No bait in bags$")
    SetBagCount(NIGHTCRAWLERS, 5)
    expect_no_text("^No bait in bags$")
    expect_text("^5$", "the bait's count")
end)

test("fishing food in the bags gets a button with its count", function()
    EquipMainHand(FISHING_POLE)
    SetBagCount(CATFISH, 3)
    expect_text("^3$")
end)

test("catches show in the stats and history", function()
    EquipMainHand(FISHING_POLE)
    expect_eq(#FindTexts("^No fish caught yet$"), 2, "empty stats and history")
    Fish({ { SMALLFISH, 3 } })
    Fish({ { MACKEREL, 1 } })
    expect_text("^Total: 4$")
    expect_text("^3 %(75%%%)$", "the first item's share")
    expect_text("^%[Item" .. SMALLFISH .. "%] x3$", "the history row")
    expect_no_text("^No fish caught yet$")
end)

test("the advanced stats lines", function()
    Storage.SetSetting("showAdvancedStats", true)
    EquipMainHand(FISHING_POLE)
    Fish({ { SMALLFISH, 5 } }, 28)
    Wait(1770)
    -- 5 fish in half an hour; the last 29 minutes count as a 5 minute break
    expect_text("^Fish/hour: 10$")
    expect_text("^Session: 30m 00s$")
    expect_text("^Fish/hour fishing: 55$")
    expect_text("^Fishing: 5m 28s$")
    expect_text("^Catch rate: 100%% %(1/1%)$")
end)

test("New session asks first, then clears the session", function()
    EquipMainHand(FISHING_POLE)
    Fish({ { SMALLFISH, 3 } })
    FindButton("New session"):Click()
    expect_eq(POPUPS, { "FISHYWASHY_RESET" }, "the popup")
    expect_text("^Total: 3$", "before the answer")
    AcceptPopup("FISHYWASHY_RESET")
    expect_text("^Total: 0$", "after")
end)

test("the Auto loot checkbox changes the game setting right away", function()
    EquipMainHand(FISHING_POLE)
    expect_eq(CVARS.autoLootDefault, "1", "ticked")
    FindButton("Auto loot (when rod equipped)"):Click()
    expect_eq(Storage.GetSetting("autoLoot"), false, "the setting")
    expect_eq(CVARS.autoLootDefault, "0", "unticked")
end)

test("Hide config hides the config panel", function()
    EquipMainHand(FISHING_POLE)
    expect(FindButton("Auto loot (when rod equipped)"), "shown at first")
    FindButton("Hide config"):Click()
    expect(not FindButton("Auto loot (when rod equipped)"), "hidden")
    expect(FindButton("Show config"), "the button's new text")
end)

test("window opacity applies to the window, and 100% is solid", function()
    expect_eq(FishyWashyFrame.backdropColor[4], 0.5, "default")
    expect_eq(FishyWashyFrame.backdrop.bgFile, "Interface/Buttons/WHITE8X8", "a background with no see-through of its own")
    Storage.SetSetting("windowOpacity", 1)
    Panel.UpdateWindowOpacity()
    expect_eq(FishyWashyFrame.backdropColor[4], 1, "at 100%")
end)

-- A panel of 10 rows that shows 7, as the Stats panel does
local function ScrollingPanel()
    local panel = Panel.Create(UIParent, "Test", "Nothing here")
    panel:SetMaxRows(7)
    local entries = {}
    for i = 1, 10 do entries[i] = { name = "Row " .. i } end
    panel:SetEntries(entries, function(entry) return entry.name, "" end)
    return panel
end

test("a panel shows at most its rows, and scrolls through the rest", function()
    local panel = ScrollingPanel()
    expect_eq(FindTexts("^Row %d+$"), FindTexts("^Row [1-7]$"), "at the top")
    expect_eq(#FindTexts("^Row %d+$"), 7, "rows shown")
    expect(panel.scrollBar:IsShown(), "the scroll bar")
    -- The mouse wheel, down two steps
    panel.scripts.OnMouseWheel(panel, -1)
    panel.scripts.OnMouseWheel(panel, -1)
    expect_text("^Row 9$", "scrolled down")
    expect_no_text("^Row 2$", "scrolled down")
    -- Not past the end
    for _ = 1, 10 do panel.scripts.OnMouseWheel(panel, -1) end
    expect_text("^Row 10$", "at the end")
    expect_text("^Row 4$", "at the end")
    -- Dragging the scroll bar back to the top
    panel.scrollBar:SetValue(0)
    expect_text("^Row 1$", "dragged to the top")
end)

test("a panel is back at the top when shown again", function()
    local panel = ScrollingPanel()
    panel:Scroll(-3)
    panel:Hide()
    panel:Show()
    expect_text("^Row 1$")
end)

test("a panel that fits has no scroll bar and leaves the mouse wheel alone", function()
    local panel = Panel.Create(UIParent, "Test", "Nothing here")
    panel:SetMaxRows(7)
    panel:SetEntries({ { name = "Only row" } }, function(entry) return entry.name, "" end)
    expect(not panel.scrollBar, "no scroll bar")
    expect(not panel:IsMouseWheelEnabled(), "the mouse wheel")
    expect_no_text("^Nothing here$")
    panel:SetEntries({}, function() end)
    expect_text("^Nothing here$")
end)
