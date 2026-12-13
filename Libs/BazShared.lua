-- SPDX-License-Identifier: GPL-2.0-or-later
---------------------------------------------------------------------------
-- BazLib shared services
--
-- Part of BazLib (github.com/BazAddons/BazLib). Edit it there, then run
-- sync.py to copy it into each addon; never edit an addon's copy.
--
-- Unlike BazSettings and BazLauncher, which each addon keeps privately,
-- these services are shared: every Baz addon ships this file, and whichever
-- copy is newest runs for all of them. That way two addons asking for the
-- same thing (a mark on the best quest reward, say) get it drawn once.
--
-- Nobody downloads anything for this: it lives in each addon's own folder.
-- An addon on its own simply runs its own copy.
--
-- Rules for changing this file:
--   * Raise VERSION whenever behaviour changes.
--   * State lives in tables that a newer copy takes over (lib.state); a
--     newer copy replaces the functions but keeps the state.
--   * Anything hooked once (hooksecurefunc, events) is hooked through a
--     stub that looks the method up on the current lib each time, so a
--     newer copy's method is the one that runs.
---------------------------------------------------------------------------
local _, private = ...
local VERSION = 1

local lib = _G.BazLibShared
if lib and (lib.version or 0) >= VERSION then
    if private then private.BazShared = lib end
    return
end
lib = lib or {}
lib.version = VERSION
lib.state = lib.state or {}
_G.BazLibShared = lib
if private then private.BazShared = lib end

local function Readable(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end
lib.Readable = Readable

local function HasAtlas(name)
    return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) ~= nil
end

---------------------------------------------------------------------------
-- Quest rewards
--
-- When a quest offers a choice of rewards:
--   worth   - the choice that sells to a vendor for the most gets a gold
--             coin in its top-left corner.
--   upgrade - a choice with a higher item level than what you wear in that
--             slot gets a green arrow in its top-right corner.
-- Each mark shows when any registered addon asks for it. Works when
-- handing in, in the quest log and on the map.
--
--   lib.QuestRewards:Register(addonName, { worth = fn, upgrade = fn })
--     fn() returns whether that addon wants the mark right now (its
--     setting). Call lib.QuestRewards:Refresh() when a setting changes.
---------------------------------------------------------------------------

local Rewards = lib.QuestRewards or {}
lib.QuestRewards = Rewards
lib.state.rewardWants = lib.state.rewardWants or {}

local COIN_ATLAS, COIN_FILE = "coin-gold-20x20", "Interface\\MoneyFrame\\UI-GoldIcon"
local ARROW_ATLAS = "bags-greenarrow"

function Rewards:Register(addonName, wants)
    lib.state.rewardWants[addonName] = wants
    self:Refresh()
end

function Rewards:Wants(mark)
    for _, wants in pairs(lib.state.rewardWants) do
        local fn = wants[mark]
        if fn and fn() then return true end
    end
    return false
end

-- Link, count and whether you can use it, for one choice.
local function ChoiceInfo(button, questLog)
    local id = button:GetID()
    local link, count, usable
    if questLog then
        link = GetQuestLogItemLink and GetQuestLogItemLink("choice", id)
        if GetQuestLogChoiceInfo then
            local _, _, number, _, isUsable = GetQuestLogChoiceInfo(id)
            count, usable = number, isUsable
        end
    else
        link = GetQuestItemLink and GetQuestItemLink("choice", id)
        if GetQuestItemInfo then
            local _, _, number, _, isUsable = GetQuestItemInfo("choice", id)
            count, usable = number, isUsable
        end
    end
    return Readable(link), Readable(count), Readable(usable)
end

-- What one choice sells for: its sell price times how many you get. nil
-- while the game is still loading the item; it then sends
-- GET_ITEM_INFO_RECEIVED and the panel is checked again.
local function Worth(link, count)
    if type(link) ~= "string" then return nil end
    local price = Readable(select(11, C_Item.GetItemInfo(link)))
    if type(price) ~= "number" then return nil end
    return price * math.max(1, tonumber(count) or 1)
end

-- Equipment slots each kind of item goes in.
local SLOTS = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_BODY = { 4 },
    INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 },
    INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 },
    INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 }, INVTYPE_WEAPON = { 16, 17 },
    INVTYPE_SHIELD = { 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
    INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_HOLDABLE = { 17 }, INVTYPE_RANGED = { 18 },
    INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 },
}

local function ItemLevel(link)
    if not link then return 0 end
    local level = C_Item.GetDetailedItemLevelInfo and Readable(C_Item.GetDetailedItemLevelInfo(link))
    if type(level) ~= "number" then level = Readable(select(4, C_Item.GetItemInfo(link))) end
    return tonumber(level) or 0
end

-- { level, current } when this choice beats what you wear in its slot (the
-- weaker of two, for rings, trinkets and one-hand weapons); nil otherwise.
-- false while the item is still loading.
local function Upgrade(link, usable)
    if type(link) ~= "string" or not usable then return nil end
    local equipLoc = Readable(select(9, C_Item.GetItemInfo(link)))
    if equipLoc == nil then return false end
    local slots = SLOTS[equipLoc]
    if not slots then return nil end
    local level = ItemLevel(link)
    if level <= 0 then return nil end
    local current
    for _, slot in ipairs(slots) do
        local worn = ItemLevel(Readable(GetInventoryItemLink("player", slot)))
        current = current and math.min(current, worn) or worn
    end
    if level > current then return { level = level, current = current } end
    return nil
end

local function Corner(button, key, point, setup)
    local mark = button[key]
    if not mark then
        local icon = button.Icon or button.icon or _G[(button:GetName() or "") .. "IconTexture"]
        mark = button:CreateTexture(nil, "OVERLAY", nil, 7)
        mark:SetSize(16, 16)
        mark:SetPoint(point, icon or button, point, point == "TOPLEFT" and -3 or 3, 3)
        setup(mark)
        button[key] = mark
    end
    return mark
end

local function HookTooltip(button)
    if button.bazRewardTooltip then return end
    button.bazRewardTooltip = true
    button:HookScript("OnEnter", function(self)
        local current = _G.BazLibShared and _G.BazLibShared.QuestRewards
        if current and current.AddTooltip then current:AddTooltip(self) end
    end)
end

function Rewards:AddTooltip(button)
    if not GameTooltip:IsOwned(button) then return end
    local added
    if button.bazWorth then
        GameTooltip:AddLine("|TInterface\\MoneyFrame\\UI-GoldIcon:0|t Worth the most - sells for "
            .. GetMoneyString(button.bazWorth), 1, 0.82, 0)
        added = true
    end
    if button.bazUpgrade then
        GameTooltip:AddLine(("Upgrade: item level %d (you wear %d)"):format(button.bazUpgrade.level, button.bazUpgrade.current), 0.1, 1, 0.1)
        added = true
    end
    if added then GameTooltip:Show() end
end

local function SetMarks(button, worth, upgrade)
    if worth then
        Corner(button, "bazWorthMark", "TOPLEFT", function(mark)
            if HasAtlas(COIN_ATLAS) then mark:SetAtlas(COIN_ATLAS) else mark:SetTexture(COIN_FILE) end
        end):Show()
    elseif button.bazWorthMark then
        button.bazWorthMark:Hide()
    end
    if upgrade then
        Corner(button, "bazUpgradeMark", "TOPRIGHT", function(mark)
            if HasAtlas(ARROW_ATLAS) then mark:SetAtlas(ARROW_ATLAS) else mark:SetTexture("Interface\\Buttons\\UI-MicroStream-Green") end
        end):Show()
    elseif button.bazUpgradeMark then
        button.bazUpgradeMark:Hide()
    end
    if worth or upgrade then HookTooltip(button) end
    button.bazWorth, button.bazUpgrade = worth, upgrade or nil
end

-- Looks over one rewards panel and marks it. Returns the best worth when
-- the coin is shown. A coin that would not tell you anything - one choice,
-- nothing sells, or every choice sells for the same - is left off.
function Rewards:Scan(frame, questLog)
    if not (frame and frame.RewardButtons) then return end
    local wantWorth, wantUpgrade = self:Wants("worth"), self:Wants("upgrade")
    local choices, best, lowest, loading = {}, 0, math.huge, false
    for _, button in ipairs(frame.RewardButtons) do
        if button:IsShown() and button.type == "choice" and button.objectType == "item" then
            local link, count, usable = ChoiceInfo(button, questLog)
            local worth = Worth(link, count)
            local upgrade = wantUpgrade and Upgrade(link, usable)
            if worth == nil or upgrade == false then loading = true end
            choices[#choices + 1] = { button = button, worth = worth or 0, upgrade = upgrade or nil }
            best = math.max(best, worth or 0)
            lowest = math.min(lowest, worth or 0)
        else
            SetMarks(button, nil, nil)
        end
    end
    local coin = wantWorth and #choices > 1 and best > 0 and best > lowest
    for _, choice in ipairs(choices) do
        SetMarks(choice.button, coin and choice.worth == best and best or nil, choice.upgrade)
    end
    self.waiting = loading and { frame = frame, questLog = questLog } or nil
    return coin and best or nil
end

function Rewards:Refresh()
    local frame = QuestInfoFrame and QuestInfoFrame.rewardsFrame
    if frame then self:Scan(frame, QuestInfoFrame.questLog) end
end

-- Hooked once, by whichever copy loads first; each call goes to the newest.
if not lib.state.rewardHooks then
    lib.state.rewardHooks = true
    local function Current() return _G.BazLibShared.QuestRewards end
    -- Blizzard keeps QuestInfo_ShowRewards in a table, so hooking it by
    -- name would never run; QuestInfo_Display is called by name.
    if type(QuestInfo_Display) == "function" then
        hooksecurefunc("QuestInfo_Display", function() Current():Refresh() end)
    end
    local driver = CreateFrame("Frame")
    driver:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    driver:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    driver:SetScript("OnEvent", function(_, event)
        local rewards = Current()
        if event == "PLAYER_EQUIPMENT_CHANGED" then
            rewards:Refresh()
            return
        end
        local waiting = rewards.waiting
        if waiting and waiting.frame:IsVisible() then rewards:Scan(waiting.frame, waiting.questLog) end
    end)
end
