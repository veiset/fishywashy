-- Stand-ins for the WoW API: enough to load FishyWashy outside the game, fire events at it and
-- check what it does. Tests change the game state through the tables and "Test helper"
-- functions here. Every test starts from a fresh copy of this state.

------------------------------------------------------------------------------------------
-- Time and timers
------------------------------------------------------------------------------------------

-- The wall clock in seconds and the game's clock; both move with Wait
local wallClock, gameClock = 1000000, 5000
time = function(t) if t then return os.time(t) end return math.floor(wallClock) end
GetTime = function() return gameClock end
date = os.date

local timers = {}
local function AddTimer(delay, fn, every)
    local timer = { at = gameClock + delay, fn = fn, every = every }
    function timer:Cancel() self.cancelled = true end
    table.insert(timers, timer)
    return timer
end
C_Timer = {
    After = function(delay, fn) AddTimer(delay, fn) end,
    NewTimer = function(delay, fn) return AddTimer(delay, fn) end,
    NewTicker = function(interval, fn) return AddTimer(interval, fn, interval) end,
}

-- The next timer due by the given time: the earliest, and the first created among equals
local function NextTimer(by)
    local index
    for i, timer in ipairs(timers) do
        if timer.at <= by and (not index or timer.at < timers[index].at) then
            index = i
        end
    end
    return index
end

-- Test helper: lets time pass. Timers and tickers run in order, each at its own time.
-- Wait(0) runs what's due now, such as C_Timer.After(0, ...).
function Wait(seconds)
    local start, target = gameClock, gameClock + seconds
    while true do
        local index = NextTimer(target)
        if not index then break end
        local timer = timers[index]
        if timer.cancelled then
            table.remove(timers, index)
        else
            wallClock = wallClock + math.max(timer.at - gameClock, 0)
            gameClock = math.max(timer.at, gameClock)
            if timer.every then
                -- A zero interval would never let time pass
                timer.at = timer.at + math.max(timer.every, 0.01)
            else
                table.remove(timers, index)
            end
            timer.fn(timer)
        end
    end
    wallClock = wallClock + (target - gameClock)
    gameClock = target
end

------------------------------------------------------------------------------------------
-- Basics
------------------------------------------------------------------------------------------

strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end

-- Everything printed to the chat window, one line each
PRINTED = {}
print = function(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[i] = tostring(select(i, ...)) end
    PRINTED[#PRINTED + 1] = table.concat(parts, " ")
end

YES, NO, STANDARD_TEXT_FONT = "Yes", "No", "Fonts/FRIZQT__.TTF"
StaticPopupDialogs, UISpecialFrames, SlashCmdList = {}, {}, {}

-- Popups shown, by name. Test helper: AcceptPopup(name) presses its first button.
POPUPS = {}
StaticPopup_Show = function(name) POPUPS[#POPUPS + 1] = name end
function AcceptPopup(name)
    StaticPopupDialogs[name].OnAccept()
end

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

IN_COMBAT = false
InCombatLockdown = function() return IN_COMBAT end

------------------------------------------------------------------------------------------
-- The character: class, spells, equipment, bags, skill and buffs
------------------------------------------------------------------------------------------

PLAYER = { class = "WARRIOR", level = 40 }
UnitClass = function() return PLAYER.class, PLAYER.class end
UnitLevel = function() return PLAYER.level end
UnitExists = function() return false end

local SPELL_NAMES = { [7620] = "Fishing", [1706] = "Levitate" }
FISHING_SPELL, LEVITATE_SPELL = 7620, 1706
GetSpellInfo = function(id) return SPELL_NAMES[id] or ("Spell" .. tostring(id)) end
-- { [spellID] = true }
KNOWN_SPELLS = {}
IsSpellKnown = function(id) return KNOWN_SPELLS[id] == true end
IsUsableSpell = function() return true end

-- The spell being channelled, by name, or nil; set by StartFishing and StopFishing
local channelling
UnitChannelInfo = function() return channelling end

-- Items: a fishing pole and a sword, by item ID. Anything else is a trade good.
FISHING_POLE, SWORD = 6256, 2488
local ITEM_CLASSES = { [FISHING_POLE] = { 2, 20 }, [SWORD] = { 2, 7 } }
GetItemInfoInstant = function(id)
    if not id then return nil end
    local class = ITEM_CLASSES[id] or { 7, 8 }
    return id, nil, nil, nil, nil, class[1], class[2]
end
-- Test helper: the link the game gives an item, named "Item<id>"
function ItemLink(id)
    return ("|cffffffff|Hitem:%d::::::::|h[Item%d]|h|r"):format(id, id)
end
GetItemInfo = function(id) return "Item" .. tostring(id), ItemLink(id) end
GetItemIcon = function() return 134400 end

-- Equipment: { [slot] = itemID }; the main hand is slot 16
EQUIPPED = {}
GetInventoryItemID = function(_, slot) return EQUIPPED[slot] end

-- Test helper: equips an item in the main hand, or empties it with nil, as the game does
function EquipMainHand(itemID)
    EQUIPPED[16] = itemID
    FireEvent("PLAYER_EQUIPMENT_CHANGED", 16, itemID == nil)
    FireEvent("UNIT_INVENTORY_CHANGED", "player")
end

-- Bags: { [itemID] = count }. Change it with SetBagCount so the addon hears of it.
BAGS = {}
GetItemCount = function(id) return BAGS[id] or 0 end

-- Test helper: puts this many of an item in the bags
function SetBagCount(itemID, count)
    BAGS[itemID] = count
    FireEvent("BAG_UPDATE_DELAYED")
end

-- Bait on the pole: seconds left, or nil
BAIT_LEFT = nil
GetWeaponEnchantInfo = function()
    if BAIT_LEFT then return true, BAIT_LEFT * 1000 end
    return false
end

-- Fishing skill, as the skills list shows it: the rank, and the game's modifier on top of it,
-- which holds the bait and buffs such as food. rank = nil for a character without Fishing.
SKILL = { rank = 150, modifier = 0 }
GetNumSkillLines = function() return SKILL.rank and 2 or 1 end
GetSkillLineInfo = function(i)
    if i == 1 then return "Professions", true end
    return "Fishing", false, nil, SKILL.rank, nil, SKILL.modifier
end

-- Tooltips, as lists of lines: { "text", red = true }
--   ITEM_TOOLTIPS { [itemID] = lines }
--   GEAR_TOOLTIPS { [slot] = lines }
--   BUFFS         { { name, spellId, icon, expires (GetTime, nil if it doesn't run out), lines } }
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
        return { name = buff.name, spellId = buff.spellId, icon = buff.icon or 136000,
            expirationTime = buff.expires or 0, auraInstanceID = i }
    end,
}

-- Test helper: a fishing food buff of the given bonus, with 15 minutes left. The game adds
-- the bonus to the skill's modifier too.
function EatFishingFood(bonus)
    table.insert(BUFFS, { name = "Well Fed", expires = GetTime() + 900,
        lines = { { "Well Fed" }, { ("Your Fishing Skill is increased by %d."):format(bonus) } } })
    SKILL.modifier = SKILL.modifier + bonus
end

-- Test helper: bait of the given bonus on the pole, with this many seconds left (10 minutes
-- unless given)
function ApplyBait(bonus, seconds)
    BAIT_LEFT = seconds or 600
    SKILL.modifier = SKILL.modifier + bonus
end

------------------------------------------------------------------------------------------
-- Fishing: the cast, the loot window and the zone
------------------------------------------------------------------------------------------

ZONE, SUBZONE = "Elwynn Forest", "Crystal Lake"
GetRealZoneText = function() return ZONE end
GetSubZoneText = function() return SUBZONE end

-- The open loot window: { { link (nil for money), quantity } }, or nil when it's closed
local loot
local lootIsFishing = true
IsFishingLoot = function() return lootIsFishing end
GetNumLootItems = function() return loot and #loot or 0 end
GetLootSlotLink = function(slot) return loot[slot].link end
GetLootSlotInfo = function(slot) return 134400, "Item", loot[slot].quantity end

-- Test helper: opens and closes a loot window holding items, { { itemID, quantity } }; an
-- itemID of "money" is a coin slot. fromFishing = false for loot from something else.
function Loot(items, fromFishing)
    loot, lootIsFishing = {}, fromFishing ~= false
    for i, item in ipairs(items) do
        loot[i] = { link = item[1] ~= "money" and ItemLink(item[1]) or nil, quantity = item[2] or 1 }
    end
    -- Quick loot addons act on the first of these, the game's own window on the second
    FireEvent("LOOT_READY", true)
    FireEvent("LOOT_OPENED", true)
    FireEvent("LOOT_CLOSED")
    loot, lootIsFishing = nil, true
end

-- Test helpers: the start and end of the Fishing channel
function StartFishing()
    channelling = SPELL_NAMES[FISHING_SPELL]
    FireEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "cast-1", FISHING_SPELL)
end
function StopFishing()
    channelling = nil
    FireEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "cast-1", FISHING_SPELL)
end

-- Test helper: a whole fishing cast, taking this many seconds (8 unless given). With items,
-- { { itemID, quantity } }, the bobber is clicked and they're looted; without, the cast runs
-- out with nothing caught. Ends 2 seconds after the cast, once it has been counted.
function Fish(items, seconds)
    StartFishing()
    Wait(seconds or 8)
    -- Clicking the bobber ends the channel just before the loot opens
    StopFishing()
    if items then
        Loot(items)
    end
    Wait(2)
end

------------------------------------------------------------------------------------------
-- Key bindings
------------------------------------------------------------------------------------------

-- Override bindings in effect: { [key] = { owner = frame, action = command or button name } }
BINDINGS = {}
GetBindingText = function(k) return k end
SetOverrideBinding = function(owner, _, key, command)
    BINDINGS[key] = command and { owner = owner, action = command } or nil
end
SetOverrideBindingClick = function(owner, _, key, buttonName)
    BINDINGS[key] = { owner = owner, action = buttonName }
end
ClearOverrideBindings = function(owner)
    for key, binding in pairs(BINDINGS) do
        if binding.owner == owner then BINDINGS[key] = nil end
    end
end

IsWindowsClient = function() return true end
GameTooltip_Hide = function() end
PlaySound = function() end

------------------------------------------------------------------------------------------
-- Frames
------------------------------------------------------------------------------------------

-- Frames keep what tests need to look at: scripts, events, shown, text, checked, value,
-- attributes and backdrop colour. Any other widget method does nothing and returns the frame;
-- other Get and Is methods return nil. That means a misspelt method name isn't caught here.
local frames = {}
local Frame = {}
local NUMBERS = { GetStringWidth = 50, GetWidth = 100, GetLeft = 10, GetTop = 500, GetFrameLevel = 1 }
local FrameMeta = { __index = function(_, k)
    if Frame[k] then return Frame[k] end
    -- Fields the addon sets on frames itself start with a small letter
    if k:match("^%l") then return nil end
    if NUMBERS[k] then return function() return NUMBERS[k] end end
    if k:match("^Get") or k:match("^Is") then return function() return nil end end
    return function(self) return self end
end }

local function NewFrame(kind, name, parent)
    local f = setmetatable({ scripts = {}, events = {}, shown = true, kind = kind, attrs = {}, parent = parent,
        height = 20 }, FrameMeta)
    frames[#frames + 1] = f
    if name then _G[name] = f end
    return f
end

local function RunScript(f, script, ...)
    if f.scripts[script] then return f.scripts[script](f, ...) end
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
function Frame:GetParent() return self.parent end

-- OnShow and OnHide run only when it changes, as in the game
function Frame:Show()
    if self.shown then return end
    self.shown = true
    RunScript(self, "OnShow")
end
function Frame:Hide()
    if not self.shown then return end
    self.shown = false
    RunScript(self, "OnHide")
end
function Frame:SetShown(shown) if shown then self:Show() else self:Hide() end end
function Frame:IsShown() return self.shown end
-- Shown, and so is everything it's inside
function Frame:IsVisible()
    local f = self
    while f do
        if not f.shown then return false end
        f = f.parent
    end
    return true
end

function Frame:SetHeight(height)
    if self.height == height then return end
    self.height = height
    RunScript(self, "OnSizeChanged", self:GetWidth(), height)
end
function Frame:GetHeight() return self.height end
function Frame:SetSize(_, height) self:SetHeight(height) end

function Frame:SetText(text) self.text = text end
function Frame:GetText() return self.text end
function Frame:SetChecked(checked) self.checked = not not checked end
function Frame:GetChecked() return self.checked end
function Frame:SetAttribute(k, v) self.attrs[k] = v end
function Frame:GetAttribute(k) return self.attrs[k] end
function Frame:SetBackdrop(backdrop) self.backdrop = backdrop end
function Frame:SetBackdropColor(r, g, b, a) self.backdropColor = { r, g, b, a } end
function Frame:EnableMouseWheel(on) self.mouseWheel = not not on end
function Frame:IsMouseWheelEnabled() return self.mouseWheel == true end
function Frame:IsKeyboardEnabled() return false end
function Frame:SetScrollChild(child) self.scrollChild = child end
function Frame:GetScrollChild() return self.scrollChild end

-- Sliders: the value is kept within the range, and OnValueChanged runs when it changes
function Frame:SetMinMaxValues(min, max) self.min, self.max = min, max end
function Frame:GetMinMaxValues() return self.min, self.max end
function Frame:SetValue(value)
    if self.min then value = math.max(self.min, math.min(value, self.max)) end
    if self.value == value then return end
    self.value = value
    RunScript(self, "OnValueChanged", value, false)
end
function Frame:GetValue() return self.value end
function Frame:SetThumbTexture(texture) if type(texture) == "table" then self.thumb = texture end end
function Frame:GetThumbTexture()
    self.thumb = self.thumb or NewFrame("Texture", nil, self)
    return self.thumb
end

function Frame:CreateFontString() return NewFrame("FontString", nil, self) end
function Frame:CreateTexture() return NewFrame("Texture", nil, self) end
function Frame:GetFontString()
    self.fontString = self.fontString or NewFrame("FontString", nil, self)
    return self.fontString
end

-- A click, as the game does it: checkboxes toggle first, then PreClick, OnClick and PostClick
function Frame:Click(mouseButton)
    mouseButton = mouseButton or "LeftButton"
    if self.kind == "CheckButton" then self.checked = not self.checked end
    RunScript(self, "PreClick", mouseButton, false)
    RunScript(self, "OnClick", mouseButton, false)
    RunScript(self, "PostClick", mouseButton, false)
end

CreateFrame = function(kind, name, parent) return NewFrame(kind, name, parent) end
UIParent = NewFrame("Frame", "UIParent")
WorldFrame = NewFrame("Frame", "WorldFrame")
GameTooltip = NewFrame("GameTooltip", "GameTooltip")
GameTooltipTextLeft1 = NewFrame("FontString", "GameTooltipTextLeft1")
-- Frames the game itself made: kept, with the addon's scripts taken off, by ResetFrames
local GAME_FRAMES = #frames

-- Forgets every frame and timer the addon made, as leaving the game does
function ResetFrames()
    for i = #frames, GAME_FRAMES + 1, -1 do
        frames[i] = nil
    end
    for _, f in ipairs(frames) do
        f.scripts, f.events = {}, {}
    end
    timers, BINDINGS = {}, {}
end

-- Test helper: sends an event to every frame registered for it
function FireEvent(event, ...)
    -- Frames made while handling the event don't get it
    for i = 1, #frames do
        local f = frames[i]
        if f.events[event] then RunScript(f, "OnEvent", event, ...) end
    end
end

-- Test helper: a right-click on the world, not on any frame
function RightClickWorld()
    RunScript(WorldFrame, "OnMouseDown", "RightButton")
end

------------------------------------------------------------------------------------------
-- Looking at the UI
------------------------------------------------------------------------------------------

-- The text as the player reads it: without colours, icons and link codes
function PlainText(text)
    text = tostring(text)
    text = text:gsub("|T.-|t%s*", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn.-:", ""):gsub("|r", "")
    return (text:gsub("|H.-|h", ""):gsub("|h", ""))
end

-- Test helper: the plain text of every visible text on screen containing the Lua pattern, in
-- the order they were made. Each is also a key to its frame: texts[text] = frame.
function FindTexts(pattern)
    local texts = {}
    for _, f in ipairs(frames) do
        if f.text and f.text ~= "" and f:IsVisible() then
            local text = PlainText(f.text)
            if text:find(pattern) then
                texts[#texts + 1] = text
                texts[text] = texts[text] or f
            end
        end
    end
    return texts
end

-- Test helper: the first visible text containing the Lua pattern, and its frame, or nil
function FindText(pattern)
    local texts = FindTexts(pattern)
    return texts[1], texts[texts[1]]
end

-- Test helper: the visible button or checkbox with exactly this text or label, or nil.
-- A checkbox's label is the text right after it.
function FindButton(label)
    for i, f in ipairs(frames) do
        if f:IsVisible() then
            if (f.kind == "Button" or f.kind == "CheckButton") and f.text and PlainText(f.text) == label then
                return f
            end
            local nextFrame = frames[i + 1]
            if f.kind == "CheckButton" and nextFrame and nextFrame.kind == "FontString" and nextFrame.text
                and PlainText(nextFrame.text) == label then
                return f
            end
        end
    end
end
