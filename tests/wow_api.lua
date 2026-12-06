-- Stand-ins for the WoW API: enough to load FishyWashy outside the game, fire events at it and
-- check what it does. Tests change the game state through the helpers marked "Test helper".

-- Globals the addon read that nothing here defines, by name
MISSING = {}

-- Time: time() is the wall clock in seconds, GetTime() the game's clock. Advance with Wait.
NOW, GAME_TIME = 1000000, 5000
time = function(t) if t then return os.time(t) end return NOW end
GetTime = function() return GAME_TIME end
date = os.date

-- Test helper: lets time pass, running timers that are due
function Wait(seconds)
    NOW, GAME_TIME = NOW + seconds, GAME_TIME + seconds
    RunTimers()
end

strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
-- Everything printed, one line each
PRINTED = {}
print = function(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[i] = tostring(select(i, ...)) end
    PRINTED[#PRINTED + 1] = table.concat(parts, " ")
end
YES, NO, STANDARD_TEXT_FONT = "Yes", "No", "Fonts/FRIZQT__.TTF"
StaticPopupDialogs, UISpecialFrames, SlashCmdList = {}, {}, {}

-- Game settings
CVARS = {
    autoLootDefault = "0",
    Sound_EnableSoundWhenGameIsInBG = "0",
    Sound_MasterVolume = "0.5",
    Sound_SFXVolume = "0.5",
    Sound_MusicVolume = "0.5",
    Sound_AmbienceVolume = "0.5",
    Sound_EnableSFX = "1",
    SoftTargetInteract = "0",
}
GetCVar = function(k) return CVARS[k] end
SetCVar = function(k, v) CVARS[k] = tostring(v) end
C_CVar = { GetCVar = GetCVar, SetCVar = SetCVar }

IN_COMBAT = false
InCombatLockdown = function() return IN_COMBAT end

-- Items: a fishing pole and a sword, by item ID
FISHING_POLE, SWORD = 6256, 2488
local ITEM_CLASSES = { [FISHING_POLE] = { 2, 20 }, [SWORD] = { 2, 7 } }
GetItemInfoInstant = function(id)
    if not id then return nil end
    local class = ITEM_CLASSES[id] or { 7, 8 }
    return id, nil, nil, nil, nil, class[1], class[2]
end
GetItemInfo = function(id)
    return "Item" .. tostring(id), "|cffffffff|Hitem:" .. tostring(id) .. "::::::::|h[Item" .. tostring(id) .. "]|h|r"
end
GetItemIcon = function() return 134400 end

-- Equipment: { [slot] = itemID }; the main hand is slot 16
EQUIPPED = {}
GetInventoryItemID = function(_, slot) return EQUIPPED[slot] end

-- Test helper: equips an item in the main hand, or empties it with nil, and fires the event
function EquipMainHand(itemID)
    EQUIPPED[16] = itemID
    FireEvent("PLAYER_EQUIPMENT_CHANGED", 16)
end

-- Bags: { [itemID] = count }
BAGS = {}
GetItemCount = function(id) return BAGS[id] or 0 end

-- Bait on the pole: seconds left, or nil
BAIT_LEFT = nil
GetWeaponEnchantInfo = function()
    if BAIT_LEFT then return true, BAIT_LEFT * 1000 end
    return false
end

-- Fishing skill, as the skills list shows it: the rank, and the game's modifier on top of it
SKILL = { rank = 150, modifier = 0 }
GetNumSkillLines = function() return 2 end
GetSkillLineInfo = function(i)
    if i == 1 then return "Professions", true end
    return "Fishing", false, nil, SKILL.rank, nil, SKILL.modifier
end

-- Tooltips, as lists of lines: { text, red = true }
-- ITEM_TOOLTIPS: { [itemID] = lines }, GEAR_TOOLTIPS: { [slot] = lines }
-- BUFFS: { { name, icon, expires (GetTime, or nil), lines } }
ITEM_TOOLTIPS, GEAR_TOOLTIPS, BUFFS = {}, {}, {}
local function ToTooltip(lines)
    if not lines then return nil end
    local result = { lines = {} }
    for i, line in ipairs(lines) do
        local color = line.red and { r = 1, g = 0.125, b = 0.125 } or { r = 1, g = 1, b = 1 }
        result.lines[i] = { leftText = line[1], leftColor = color }
    end
    return result
end
C_TooltipInfo = {
    GetItemByID = function(id) return ToTooltip(ITEM_TOOLTIPS[id]) end,
    GetInventoryItem = function(_, slot) return ToTooltip(GEAR_TOOLTIPS[slot]) end,
    GetUnitBuffByAuraInstanceID = function(_, id) return ToTooltip(BUFFS[id] and BUFFS[id].lines) end,
}
C_UnitAuras = {
    GetBuffDataByIndex = function(_, i)
        local buff = BUFFS[i]
        if not buff then return nil end
        return { name = buff.name, icon = buff.icon, expirationTime = buff.expires or 0, auraInstanceID = i }
    end,
}
UnitBuff = function() return nil end

-- Loot window: { { link, quantity } }, or nil when it isn't open
LOOT, LOOT_IS_FISHING = nil, true
IsFishingLoot = function() return LOOT_IS_FISHING end
GetNumLootItems = function() return LOOT and #LOOT or 0 end
GetLootSlotLink = function(slot) return LOOT[slot].link end
GetLootSlotInfo = function(slot) return 134400, "Item", LOOT[slot].quantity end

-- Test helper: a whole fishing cast. With items ({ { itemID, quantity } }) it ends in a catch,
-- otherwise the bobber is missed.
local CHANNEL_SECONDS = 8
function Fish(items, seconds)
    seconds = seconds or CHANNEL_SECONDS
    FireEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "cast", 7620)
    Wait(seconds)
    if items then
        LOOT = {}
        for i, item in ipairs(items) do
            LOOT[i] = { link = select(2, GetItemInfo(item[1])), quantity = item[2] or 1 }
        end
        FireEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "cast", 7620)
        FireEvent("LOOT_READY")
        FireEvent("LOOT_OPENED")
        FireEvent("LOOT_CLOSED")
        LOOT = nil
    else
        FireEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "cast", 7620)
    end
    -- Past the wait for loot after the channel stops
    Wait(2)
end

GetSpellInfo = function(id) return ({ [7620] = "Fishing", [1706] = "Levitate" })[id] or ("Spell" .. tostring(id)) end
IsSpellKnown = function() return false end
IsUsableSpell = function() return true end
UnitClass = function() return "Warrior", "WARRIOR" end
UnitLevel = function() return 40 end
UnitExists = function() return false end
UnitChannelInfo = function() return nil end
GetRealZoneText = function() return "Elwynn Forest" end
GetSubZoneText = function() return "Crystal Lake" end
GetBindingText = function(k) return k end
ClearOverrideBindings = function() end
SetOverrideBinding = function() end
SetOverrideBindingClick = function() end
IsWindowsClient = function() return true end
GameTooltip_Hide = function() end
PlaySound = function() end

-- Timers: run by Wait once due, or all at once with RunTimers(true)
local timers = {}
function RunTimers(all)
    local due = {}
    for i = #timers, 1, -1 do
        if all or timers[i].at <= GAME_TIME then
            table.insert(due, 1, table.remove(timers, i))
        end
    end
    for _, timer in ipairs(due) do
        if not timer.cancelled then timer.fn() end
    end
end
C_Timer = {
    After = function(delay, fn) table.insert(timers, { at = GAME_TIME + delay, fn = fn }) end,
    NewTimer = function(delay, fn)
        local timer = { at = GAME_TIME + delay, fn = fn }
        timer.Cancel = function() timer.cancelled = true end
        table.insert(timers, timer)
        return timer
    end,
    -- Tickers never fire on their own; they're for the UI's clocks
    NewTicker = function() return { Cancel = function() end } end,
}

-- Frames: anything not defined here does nothing, and Get/Is methods return nil
FRAMES = {}
local Frame = {}
local NUMBERS = { GetStringWidth = 50, GetWidth = 100, GetHeight = 20, GetLeft = 10, GetTop = 500,
    GetFrameLevel = 1 }
local FrameMeta = { __index = function(_, k)
    if Frame[k] then return Frame[k] end
    -- Fields the addon sets on frames itself
    if k:match("^%l") then return nil end
    if NUMBERS[k] then return function() return NUMBERS[k] end end
    if k:match("^Get") or k:match("^Is") then return function() return nil end end
    return function(self) return self end
end }
local function NewFrame(kind, name, parent)
    local f = setmetatable({ scripts = {}, events = {}, shown = true, kind = kind, attrs = {}, parent = parent },
        FrameMeta)
    FRAMES[#FRAMES + 1] = f
    if name then rawset(_G, name, f) end
    return f
end
function Frame:SetScript(k, fn) self.scripts[k] = fn end
function Frame:HookScript(k, fn)
    local old = self.scripts[k]
    self.scripts[k] = old and function(...) old(...); fn(...) end or fn
end
function Frame:GetScript(k) return self.scripts[k] end
function Frame:RegisterEvent(e) self.events[e] = true end
function Frame:RegisterUnitEvent(e) self.events[e] = true end
function Frame:UnregisterEvent(e) self.events[e] = nil end
function Frame:Show() self.shown = true; if self.scripts.OnShow then self.scripts.OnShow(self) end end
function Frame:Hide() self.shown = false end
function Frame:SetShown(s) if s then self:Show() else self:Hide() end end
function Frame:IsShown() return self.shown end
function Frame:IsVisible() return self.shown end
function Frame:SetChecked(c) self.checked = not not c end
function Frame:GetChecked() return self.checked end
function Frame:SetValue(v) self.value = v end
function Frame:GetValue() return self.value end
function Frame:SetMinMaxValues(a, b) self.min, self.max = a, b end
function Frame:SetText(t) self.text = t end
function Frame:GetText() return self.text end
function Frame:SetAttribute(k, v) self.attrs[k] = v end
function Frame:GetAttribute(k) return self.attrs[k] end
function Frame:SetBackdrop(b) self.backdrop = b end
function Frame:SetBackdropColor(r, g, b, a) self.backdropColor = { r, g, b, a } end
function Frame:EnableMouseWheel(on) self.mouseWheel = not not on end
function Frame:GetParent() return self.parent end
function Frame:SetScrollChild(c) self.scrollChild = c end
function Frame:GetScrollChild() return self.scrollChild end
function Frame:CreateFontString() return NewFrame("FontString", nil, self) end
function Frame:CreateTexture() return NewFrame("Texture", nil, self) end
function Frame:GetFontString() self.fontString = self.fontString or NewFrame("FontString", nil, self); return self.fontString end
function Frame:SetThumbTexture(tex) if type(tex) == "table" then self.thumb = tex end end
function Frame:GetThumbTexture() self.thumb = self.thumb or NewFrame("Texture", nil, self); return self.thumb end
function Frame:IsKeyboardEnabled() return false end
CreateFrame = function(kind, name, parent) return NewFrame(kind, name, parent) end
UIParent = NewFrame("Frame", "UIParent")
WorldFrame = NewFrame("Frame", "WorldFrame")
GameTooltip = NewFrame("GameTooltip", "GameTooltip")
GameTooltipTextLeft1 = NewFrame("FontString")

-- Test helper: sends an event to every frame registered for it
function FireEvent(event, ...)
    for _, f in ipairs(FRAMES) do
        if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
end

-- Any other global reads as nil, and is recorded in MISSING
setmetatable(_G, { __index = function(_, k)
    MISSING[k] = true
    return nil
end })
