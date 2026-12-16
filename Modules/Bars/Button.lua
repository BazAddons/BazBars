-- SPDX-License-Identifier: MIT
-- Bars Button Module
-- Creates action buttons, dispatches cursor/drag/click events to action
-- handlers (Actions/*.lua), and updates visuals (texture, cooldown, range,
-- usability, charge count, glow, tooltip).
--
-- All button state lives in btn.action = { type = "...", data = {...} }.
-- Every behavior delegates to the handler for that type via the registry.

local Bars = BazBars.Bars   -- module namespace (was the Bars global)
local addon = BazBars:GetModule("Bars")
local Button = {}
addon.Button = Button

-- Localized globals for perf
local pairs = pairs
local InCombatLockdown = InCombatLockdown
local ClearCursor = ClearCursor
local IsEquippedItem = C_Item.IsEquippedItem
local GameTooltip = GameTooltip

-- Textures
local EMPTY_SLOT = 136511 -- Interface\PaperDoll\UI-Backpack-EmptySlot
local QUESTION_MARK = "Interface\\Icons\\INV_Misc_QuestionMark"

-- Pristine Cooldown instance used to call SetCooldown/Clear through its
-- unmodified metatable. Going through `btn.cooldown:SetCooldown(...)`
-- dispatches via the individual frame's (potentially tainted) method
-- table - in combat that taint path can make SetCooldown silently
-- no-op, which is why our cooldown animations were missing during
-- combat. Using the prototype's method directly bypasses that.
-- Same pattern as Blizzard's ActionButton (Blizzard_ActionBar/Shared/
-- ActionButton.lua:890).
local CooldownPrototype = CreateFrame("Cooldown")

---------------------------------------------------------------------------
-- Handler helper
---------------------------------------------------------------------------

-- Returns (handler, data) for the button's current action, or nil if empty.
local function GetHandler(btn)
    if not btn.action then return nil end
    local handler = Bars.Actions:Get(btn.action.type)
    if not handler then return nil end
    return handler, btn.action.data
end

---------------------------------------------------------------------------
-- Visuals
---------------------------------------------------------------------------

function Button:UpdateTexture(btn)
    local icon = btn.icon

    if not btn.action then
        icon:Hide()
        CooldownPrototype.Clear(btn.cooldown)
        if btn.bbShowEmpty then
            btn:SetNormalTexture(EMPTY_SLOT)
        else
            btn:SetNormalTexture("")
        end
        return
    end

    local tex = Button:GetTexture(btn)
    if tex then
        icon:SetTexture(tex)
    else
        icon:SetTexture(QUESTION_MARK)
    end
    icon:Show()
end

function Button:GetTexture(btn)
    local handler, data = GetHandler(btn)
    if handler and handler.getIcon then
        return handler.getIcon(data)
    end
end

function Button:UpdateCooldown(btn)
    local handler, data = GetHandler(btn)
    if not handler then
        CooldownPrototype.Clear(btn.cooldown)
        btn.cooldown:Hide()
        return
    end

    -- Preferred path: handler applies the cooldown directly via Midnight's
    -- SetCooldownFromDurationObject (the only path that survives combat
    -- taint). Each handler owns its own cooldown update because the
    -- underlying API differs per type (spells use GetSpellCooldownDuration,
    -- items use GetItemCooldown numbers, etc.).
    if handler.applyCooldown then
        handler.applyCooldown(data, btn.cooldown)
        return
    end

    -- Legacy fallback: handler returns raw (start, duration) numbers.
    -- Used by Item and Toy handlers which don't have a duration-object
    -- API. Still routes through CooldownPrototype to avoid taint on the
    -- method dispatch itself.
    if handler.getCooldown then
        local start, duration = handler.getCooldown(data)
        if start and duration and duration > 0 then
            btn.cooldown:Show()
            CooldownPrototype.SetCooldown(btn.cooldown, start, duration)
        else
            CooldownPrototype.Clear(btn.cooldown)
            btn.cooldown:Hide()
        end
        return
    end

    CooldownPrototype.Clear(btn.cooldown)
    btn.cooldown:Hide()
end

function Button:UpdateUsable(btn)
    if not btn.action then return end

    local outOfRange = btn._outOfRange and true or false
    -- "Tint the whole button when out of range" off leaves the icon and
    -- frame alone and reddens only the keybind text, so the usable
    -- colors below still have to run in that case.
    local tintAll = outOfRange and addon.db.profile.fullRangeColor ~= false
    -- Tint brightness instead of the original RGB channels: a blue icon
    -- should retain its detail under red just as a red icon does.
    btn.icon:SetDesaturated(tintAll)

    if tintAll then
        btn.icon:SetVertexColor(1.0, 0.2, 0.2)
        if btn.NormalTexture then btn.NormalTexture:SetVertexColor(1.0, 0.15, 0.15) end
        if btn.Name then btn.Name:SetVertexColor(0.8, 0.1, 0.1) end
        if btn.HotKey then btn.HotKey:SetVertexColor(0.8, 0.1, 0.1) end
        return
    end

    local handler, data = GetHandler(btn)
    if handler and handler.isUsable then
        local isUsable, insufficientPower = handler.isUsable(data)
        if isUsable then
            btn.icon:SetVertexColor(1.0, 1.0, 1.0)
        elseif insufficientPower then
            btn.icon:SetVertexColor(0.5, 0.5, 1.0)
        else
            btn.icon:SetVertexColor(0.4, 0.4, 0.4)
        end
    else
        btn.icon:SetVertexColor(1.0, 1.0, 1.0)
    end

    if btn.NormalTexture then btn.NormalTexture:SetVertexColor(1.0, 1.0, 1.0) end
    if btn.Name then btn.Name:SetVertexColor(1.0, 1.0, 1.0) end
    if btn.HotKey then
        if outOfRange then
            btn.HotKey:SetVertexColor(0.8, 0.1, 0.1)
        else
            btn.HotKey:SetVertexColor(0.6, 0.6, 0.6)
        end
    end
end

-- Which unit a range check is about.
--
-- "target", when you have one. With soft targeting - the game's "target
-- where you are looking" - you very often do not: the unit is under the
-- reticle and lives in a token of its own, and "target" is genuinely
-- empty. This used to ask about "target", find nothing, and quietly
-- conclude that everything was in range, so the icons never dimmed at
-- all for anybody playing that way.
--
-- Enemy before friend, because range indication is overwhelmingly about
-- something you are trying to hit. A helpful spell while a soft enemy is
-- under the reticle is measured against the enemy, which is the one
-- place this is a guess rather than an answer.
--
-- Unknown unit tokens are simply absent rather than an error, so a
-- client without soft targeting falls through these and behaves exactly
-- as it did.
local RANGE_UNITS = { "target", "softenemy", "softfriend" }

local function RangeUnit()
    for _, unit in ipairs(RANGE_UNITS) do
        if UnitExists(unit) then return unit end
    end
end

-- The ticker in Core.lua asks the same question to decide whether there
-- is anything to measure against at all, and the two answers have to be
-- the same one.
Button.RangeUnit = RangeUnit

function Button:UpdateRange(btn, unit)
    if not btn.action then return end

    local outOfRange = false
    if unit == nil then unit = RangeUnit() end
    if unit then
        local handler, data = GetHandler(btn)
        if handler and handler.isInRange then
            local inRange = handler.isInRange(data, unit)
            if inRange == false then outOfRange = true end
        end
    end

    if outOfRange == btn._outOfRange then return end
    btn._outOfRange = outOfRange
    Button:UpdateUsable(btn)
end

function Button:UpdateCount(btn)
    local handler, data = GetHandler(btn)
    if handler and handler.getCount then
        btn.Count:SetText(handler.getCount(data) or "")
    else
        btn.Count:SetText("")
    end
end

function Button:ShowTooltip(btn)
    if not btn.action then return end
    if addon.db.profile.showTooltips == false then return end

    local handler, data = GetHandler(btn)
    if not handler or not handler.showTooltip then return end

    if addon.db.profile.tooltipAnchor == "button" then
        GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
    else
        GameTooltip_SetDefaultAnchor(GameTooltip, btn)
    end
    handler.showTooltip(data)
    GameTooltip:Show()
end

-- Blizzard's checked state: lit while the action is current.
function Button:UpdateChecked(btn)
    if not btn.Checked then return end
    local handler, data = GetHandler(btn)
    local on = handler and handler.isCurrent and handler.isCurrent(data)
    btn.Checked:SetShown(on and true or false)
end

function Button:UpdateGlow(btn)
    local handler, data = GetHandler(btn)
    if handler and handler.hasProcGlow and handler.hasProcGlow(data) then
        BazBars:ShowGlow(btn)
    else
        BazBars:HideGlow(btn)
    end
end

function Button:UpdateEquipped(btn)
    -- Only the Item handler has an item id that can be "equipped"
    if btn.action and btn.action.type == "item"
        and btn.action.data and btn.action.data.id
        and IsEquippedItem(btn.action.data.id)
    then
        if not btn.bbEquipBorder then
            btn.bbEquipBorder = btn:CreateTexture(nil, "OVERLAY")
            BazBars.SetAtlasOrTexture(btn.bbEquipBorder, "UI-HUD-ActionBar-IconFrame-Border", nil)
            btn.bbEquipBorder:SetAllPoints()
        end
        btn.bbEquipBorder:SetVertexColor(0, 1.0, 0, 0.5)
        btn.bbEquipBorder:Show()
    else
        if btn.bbEquipBorder then
            btn.bbEquipBorder:Hide()
        end
    end
end

function Button:UpdateMacroName(btn)
    if not btn.Name then return end
    local barData = btn.bbBarData
    local show = barData and Bars.GetBarSetting(barData, "showMacroNames")
    if show == nil then show = addon.db.profile.showMacroNames end
    if show == false then
        btn.Name:SetText("")
        btn.Name:Hide()
        return
    end

    if btn.action and btn.action.type == "macro" and btn.action.data and btn.action.data.name then
        btn.Name:SetText(btn.action.data.name)
        btn.Name:Show()
    else
        btn.Name:SetText("")
        btn.Name:Hide()
    end
end

---------------------------------------------------------------------------
-- Full button update (called on events)
---------------------------------------------------------------------------

---------------------------------------------------------------------------
-- Flyout arrow
--
-- The small arrow marking a slot that opens into more, pointing the way
-- the popup will open. Blizzard's own flyout art ships on this client
-- even though the client has no flyouts of its own, so the arrow
-- matches the one players know from the spellbook.
---------------------------------------------------------------------------

-- Blizzard's own flyout arrow, which is bright gold art. That matters:
-- a texture's color multiplies its vertex color, so gray art can only
-- ever be made into dark gold, however bright a color you ask for.
-- Where the arrow sits for each direction. The art itself, and turning
-- it, is BazBars.SetArrowTexture - the widget titles borrow the same one.
local FLYOUT_ARROW_LOOK = {
    UP    = { point = "TOP",    x =  0, y =  5 },
    DOWN  = { point = "BOTTOM", x =  0, y = -5 },
    LEFT  = { point = "LEFT",   x = -5, y =  0 },
    RIGHT = { point = "RIGHT",  x =  5, y =  0 },
}

function Button:UpdateFlyoutArrow(btn)
    local isFlyout = btn.action and btn.action.type == "flyout"
    if not isFlyout then
        if btn.bbFlyoutArrow then btn.bbFlyoutArrow:Hide() end
        return
    end

    local direction = btn.action.data and btn.action.data.direction or "UP"
    local look = FLYOUT_ARROW_LOOK[direction] or FLYOUT_ARROW_LOOK.UP

    local arrow = btn.bbFlyoutArrow
    if not arrow then
        arrow = btn:CreateTexture(nil, "OVERLAY")
        btn.bbFlyoutArrow = arrow
    end
    -- Set on every update rather than at creation, so changing any of
    -- this takes effect without rebuilding the bars.
    BazBars.SetArrowTexture(arrow, direction)
    arrow:ClearAllPoints()
    arrow:SetPoint(look.point, btn, look.point, look.x, look.y)
    arrow:Show()
end

-- The last one drunk takes the slot with it.
--
-- A consumable you have run out of leaves an icon that does nothing: it
-- cannot be clicked, its count reads zero, and the only thing it tells
-- you is what used to be there. Blizzard's own bars have cleared an
-- emptied item slot since vanilla, and this is the same idea - put the
-- water back in the bag and drag it out again.
--
-- Never on the strength of a single reading, though. Item data is not
-- always there the moment a bag update lands, at login especially, so a
-- slot emptied on a false zero would be a slot the player has to fill in
-- again with nothing to say why it went. The count has to have been seen
-- to be positive first: drinking the last one is a one that becomes a
-- zero, and a login that cannot answer yet has never seen the one.
function Button:UpdateStock(btn)
    local handler, data = GetHandler(btn)
    if not (handler and handler.isHeld) then return end

    if handler.isHeld(data) then
        btn.bbHadStock = true
        return
    end

    if not btn.bbHadStock then return end

    -- Clearing a slot writes secure attributes, so it waits for the end
    -- of the fight. The mark is left standing on purpose: the full update
    -- that runs when combat drops comes back through here and finishes
    -- the job.
    if InCombatLockdown() then return end

    btn.bbHadStock = nil
    Button:ClearAction(btn)
end

function Button:UpdateButton(btn)
    Button:UpdateTexture(btn)
    Button:UpdateCooldown(btn)
    Button:UpdateUsable(btn)
    Button:UpdateCount(btn)
    Button:UpdateGlow(btn)
    Button:UpdateChecked(btn)
    Button:UpdateEquipped(btn)
    Button:UpdateMacroName(btn)
    Button:UpdateFlyoutArrow(btn)
    -- Last, because it can empty the slot, and everything above wants a
    -- slot with something in it.
    Button:UpdateStock(btn)
end

---------------------------------------------------------------------------
-- Drag and drop
---------------------------------------------------------------------------

function Button:ReceiveDrag(btn)
    if InCombatLockdown() then
        ClearCursor()
        return
    end

    local handler, newData = Bars.Actions:FromCursor()
    if not handler then return end

    ClearCursor()

    -- Swap: put current contents back on the cursor so the user can chain
    Button:PickUpCurrent(btn)

    Button:SetActionFromHandler(btn, handler, newData)
end

function Button:StartDrag(btn)
    if InCombatLockdown() then return end

    -- Locked bars don't allow dragging.
    if btn.bbBarData and btn.bbBarData.locked then return end

    -- With the General setting on, only a Shift-drag picks a button up;
    -- a plain drag does nothing and the click still casts on release.
    if addon.db.profile.dragRequiresShift and not IsShiftKeyDown() then return end

    if not btn.action then return end

    local handler = Bars.Actions:Get(btn.action.type)
    if handler and handler.pickup then
        handler.pickup(btn.action.data)
    end
    Button:ClearAction(btn)

    -- Say where this drag began. Dropping it on the world is how a slot
    -- gets cleared, so DropToCreate has to leave that alone rather than
    -- answer it with a new bar. See Modules/Bars/DropToCreate.lua.
    if addon.NoteDragFromButton then addon:NoteDragFromButton() end
end

-- Put whatever's currently on the button onto the cursor (for swaps).
-- Returns true if something was picked up.
function Button:PickUpCurrent(btn)
    if not btn.action then return false end
    local handler = Bars.Actions:Get(btn.action.type)
    if not handler or not handler.pickup then return false end
    handler.pickup(btn.action.data)
    return true
end

-- Apply a handler-based action to a button.
function Button:SetActionFromHandler(btn, handler, data)
    -- Leaving a flyout behind: take its popup wiring off the slot before
    -- the new action sets its own attributes.
    if btn.action and btn.action.type == "flyout" and handler.type ~= "flyout"
        and addon.FlyoutPopup then
        addon.FlyoutPopup:DetachFrom(btn)
    end

    btn.action = { type = handler.type, data = data }

    Bars.Actions:Apply(btn, btn.action, Button:SelfCastOn(btn))

    Button:UpdateButton(btn)
    Button:SaveButton(btn)
end

function Button:ClearAction(btn)
    if addon.FlyoutPopup then addon.FlyoutPopup:DetachFrom(btn) end
    btn.action = nil
    Bars.Actions:ClearButtonAttributes(btn)
    Button:UpdateButton(btn)
    Button:SaveButton(btn)
end

---------------------------------------------------------------------------
-- Self-cast on right-click
---------------------------------------------------------------------------

-- Right-click casts on yourself when the General setting is on, or when
-- this button's bar has its own Right-Click Self-Cast turned on.
function Button:SelfCastOn(btn)
    local p = addon.db and addon.db.profile
    if p and p.rightClickSelfCast then return true end
    return btn.bbBarData and btn.bbBarData.rightClickSelfCast and true or false
end

-- Bars whose right-click wiring changed during combat. Secure attributes
-- can't be written then, so they catch up on PLAYER_REGEN_ENABLED.
local pendingSelfCast = {}

-- Rewires right-click on one bar. Only actions that know how to self-cast
-- (spells and items) are touched: a flyout's right-click opens its popup,
-- and macros pick their own target, so their attributes are left alone.
function Button:ApplySelfCast(barFrame)
    if not barFrame or not barFrame.buttons then return end
    if InCombatLockdown() then
        pendingSelfCast[barFrame] = true
        return
    end
    pendingSelfCast[barFrame] = nil
    for _, row in pairs(barFrame.buttons) do
        for _, btn in pairs(row) do
            local handler = btn.action and Bars.Actions:Get(btn.action.type)
            if handler and handler.applySelfCast then
                -- Clear existing self-cast attributes. macrotext2 too: with
                -- type2 cleared, a leftover macrotext2 would still win over
                -- macrotext on a right-click and keep casting on you.
                btn:SetAttribute("type2", nil)
                btn:SetAttribute("spell2", nil)
                btn:SetAttribute("item2", nil)
                btn:SetAttribute("macrotext2", nil)
                btn:SetAttribute("unit2", nil)
                if Button:SelfCastOn(btn) then
                    handler.applySelfCast(btn, btn.action.data)
                end
            end
        end
    end
end

function Button:ApplySelfCastAll()
    for _, frame in pairs(addon.Bar:GetAll()) do
        Button:ApplySelfCast(frame)
    end
end

BazBars:QueueForModule("Bars", function()
    addon:On("PLAYER_REGEN_ENABLED", function()
        for frame in pairs(pendingSelfCast) do
            Button:ApplySelfCast(frame)
        end
    end)
end)

---------------------------------------------------------------------------
-- Save / load
---------------------------------------------------------------------------

function Button:SaveButton(btn)
    -- Sanity: bar must still exist in the profile (structure check).
    -- The actual payload lands in the per-character bucket via
    -- addon:SetButtonPayload, NOT in profile.bars[id].buttons.
    if not addon.db.profile.bars[btn.bbBarID] then return end
    local key = btn.bbRow .. ":" .. btn.bbCol

    if btn.action then
        addon:SetButtonPayload(btn.bbBarID, key,
            Bars.Actions:Serialize(btn.action))
    else
        addon:SetButtonPayload(btn.bbBarID, key, nil)
    end
end

function Button:LoadButton(btn)
    if not addon.db.profile.bars[btn.bbBarID] then return end

    local key = btn.bbRow .. ":" .. btn.bbCol
    local saved = addon:GetButtonPayload(btn.bbBarID, key)
    if not saved then return end

    -- New format: { type = "...", data = {...} }
    if saved.type and saved.data then
        local action = Bars.Actions:Deserialize(saved)
        if action then
            local handler = Bars.Actions:Get(action.type)
            if handler then
                Button:SetActionFromHandler(btn, handler, action.data)
            end
        end
        return
    end

    -- Legacy format: { command, value, subValue, id, macrotext }
    -- Try to migrate via a registered handler's migrate() method.
    if saved.command then
        local action = Bars.Actions:MigrateLegacy(saved)
        if action then
            local handler = Bars.Actions:Get(action.type)
            if handler then
                Button:SetActionFromHandler(btn, handler, action.data)
            end
        end
    end
end

---------------------------------------------------------------------------
-- XML script handlers (wired by Bars.xml)
---------------------------------------------------------------------------

function Bars.OnButtonEnter(self)
    Button:ShowTooltip(self)
end

function Bars.OnButtonReceiveDrag(self)
    Button:ReceiveDrag(self)
end

function Bars.OnButtonDragStart(self)
    Button:StartDrag(self)
end

---------------------------------------------------------------------------
-- bar-slot context menu section
--
-- Registered against the shared "bar-slot" scope so other modules can
-- append entries. Filled slots offer "Clear button"; empty slots have
-- nothing to offer.
---------------------------------------------------------------------------

-- The shape of a flyout is small enough to live in the menu, which
-- saves a dialog and means every way of changing a slot is in the one
-- place you already right-click.
local DIRECTION_LABELS = { UP = "Up", DOWN = "Down", LEFT = "Left", RIGHT = "Right" }
local DIRECTION_ORDER  = { "UP", "DOWN", "LEFT", "RIGHT" }

local function FlyoutShapeItems(btn, data)
    local Flyout = addon.FlyoutHandler
    if not Flyout then return {} end

    local directions = {}
    for _, key in ipairs(DIRECTION_ORDER) do
        directions[#directions + 1] = {
            label = DIRECTION_LABELS[key] .. ((data.direction or "UP") == key and "  *" or ""),
            onClick = function() Flyout:SetShape(btn, "direction", key) end,
        }
    end

    local function CountItems(key, upTo, current)
        local items = {}
        for n = 1, upTo do
            items[#items + 1] = {
                label = tostring(n) .. (current == n and "  *" or ""),
                onClick = function() Flyout:SetShape(btn, key, n) end,
            }
        end
        return items
    end

    return {
        { label = "Opens toward", submenu = directions },
        { label = "Rows",    submenu = CountItems("rows", 4, data.rows or 1) },
        { label = "Columns", submenu = CountItems("cols", 8, data.cols or 3) },
        {
            label = (data.mode == "specific")
                and "Button casts: the pinned action"
                or  "Button casts: whatever you used last",
            onClick = function()
                if InCombatLockdown() then return end
                Flyout:SetShape(btn, "mode",
                    data.mode == "specific" and "lastUsed" or "specific")
            end,
        },
    }
end

-- Getting rid of the whole bar, under a rule of its own.
--
-- Below a divider because it is a different size of decision from
-- everything above it: those change one slot, this takes the bar and
-- every slot on it. Behind a confirmation for the same reason - the menu
-- is reached by a gesture people use often, and the entry sits where a
-- slip of the mouse could find it.
--
-- Offered on an empty slot as well as a filled one. A bar you want rid of
-- is very often a bar with nothing in it, and having to fill a slot
-- before you can delete the bar would be a silly thing to ask.
local function DeleteBarItems(btn)
    local barID = btn and btn.bbBarID
    if not barID or not addon.DeleteBar then return {} end

    return {
        { divider = true },
        {
            label = "Delete this bar",
            onClick = function()
                if InCombatLockdown() then
                    addon:Print("Bars cannot be deleted during combat.")
                    return
                end

                if not BazBars.Confirm then
                    addon:DeleteBar(barID)
                    return
                end
                -- The question and nothing else. What deleting a bar does
                -- is not in doubt, and a paragraph explaining it reads as
                -- though it might be.
                BazBars:Confirm({
                    title       = "Are you sure you want to delete this bar?",
                    acceptLabel = "Delete it",
                    acceptStyle = "destructive",
                    onAccept    = function() addon:DeleteBar(barID) end,
                })
            end,
        },
    }
end

local function GetBarSlotSection(ctx)
    if not ctx or not ctx.button then return end
    local btn = ctx.button
    local Flyout = addon.FlyoutHandler

    local items = {}

    if not ctx.action then
        -- An empty slot has one useful thing to offer.
        if Flyout then
            items[#items + 1] = {
                label = "Create a flyout here",
                onClick = function()
                    if InCombatLockdown() then return end
                    local handler = Bars.Actions:Get("flyout")
                    if not handler then return end
                    Button:SetActionFromHandler(btn, handler, Flyout.MakeDefault())
                    -- Open it straight away: an empty flyout is the one
                    -- thing you always want to fill in immediately.
                    local popup = btn._bazFlyoutPopup
                    if popup then popup:Show() end
                end,
            }
        end
    else
        if ctx.action.type == "flyout" and Flyout then
            for _, item in ipairs(FlyoutShapeItems(btn, ctx.action.data)) do
                items[#items + 1] = item
            end
            items[#items + 1] = { divider = true }
        end

        items[#items + 1] = {
            label = "Clear button",
            onClick = function()
                if InCombatLockdown() then return end
                Button:ClearAction(btn)
            end,
        }
    end

    for _, item in ipairs(DeleteBarItems(btn)) do
        items[#items + 1] = item
    end

    -- A divider with nothing above it is a line across the top of the
    -- menu, so an empty slot on a client with no flyouts drops it.
    if items[1] and items[1].divider then table.remove(items, 1) end

    return items
end

if BazBars.RegisterContextMenuSection then
    BazBars:RegisterContextMenuSection("bar-slot", "Bars", GetBarSlotSection)
end

function Bars.OnButtonPostClick(self, button)
    if InCombatLockdown() then return end

    -- Shift+Right-Click opens a context menu. Bars's own actions
    -- (spawn flyout / configure flyout / clear button) live as
    -- entries in that menu, sharing the popup with any other addon
    -- that registers under the "bar-slot" scope (BazTooltipEditor's
    -- "Inspect this tooltip" being the first such consumer).
    if button == "RightButton" and IsShiftKeyDown() then
        if BazBars.OpenContextMenu then
            -- No title intentionally - the slot's icon is already
            -- visible right next to the menu, so a title would just
            -- echo what the user can see. Bag-stack menus need the
            -- item link as a title to disambiguate stack vs single,
            -- but bar slots don't have that ambiguity.
            BazBars:OpenContextMenu("bar-slot", self, {
                button = self,
                action = self.action,
            })
        end
        return
    end

    Button:UpdateButton(self)
end
