-- SPDX-License-Identifier: MIT
-- Bars Quick Keybind Mode
-- Hover a button, press a key to bind it

local addon = BazBars:GetModule("Bars")
local Keybinds = {}
addon.Keybinds = Keybinds

local keybindFrame = nil
local keybindOwner = nil -- secure header for override bindings
local hoveredButton = nil
local draft -- exists only while the Quick Keybind dialog is open

-- Pending Blizzard-binding evictions queued while in combat. Structure:
--   { [key] = true, ... }
-- Processed on PLAYER_REGEN_ENABLED so we only touch the Blizzard binding
-- table (which is combat-locked) after combat ends.
local pendingEvictions = {}
local evictionFrame = nil

-- Keys to ignore (modifiers only)
local MODIFIER_KEYS = {
    LSHIFT = true, RSHIFT = true,
    LCTRL = true, RCTRL = true,
    LALT = true, RALT = true,
}

-- Blizzard's binding names use ALT-CTRL-SHIFT order. Normalize saved
-- chords too, so combinations recorded by older versions work again.
local function NormalizeKey(key)
    if not key then return nil end
    key = key:upper()
    local modifiers = {}
    while true do
        local prefix, rest = key:match("^([A-Z]+)%-(.*)$")
        if prefix ~= "ALT" and prefix ~= "CTRL" and prefix ~= "SHIFT" then break end
        modifiers[prefix] = true
        key = rest
    end
    return (modifiers.ALT and "ALT-" or "")
        .. (modifiers.CTRL and "CTRL-" or "")
        .. (modifiers.SHIFT and "SHIFT-" or "") .. key
end

local function CurrentChord(key)
    return (IsAltKeyDown() and "ALT-" or "")
        .. (IsControlKeyDown() and "CTRL-" or "")
        .. (IsShiftKeyDown() and "SHIFT-" or "") .. key
end

---------------------------------------------------------------------------
-- Key text formatting (matches Blizzard style)
---------------------------------------------------------------------------

local function FormatKeyText(key)
    if not key then return "" end
    -- Shorten common names
    key = key:gsub("CTRL%-", "C-")
    key = key:gsub("SHIFT%-", "S-")
    key = key:gsub("ALT%-", "A-")
    key = key:gsub("MOUSEWHEELUP", "MWU")
    key = key:gsub("MOUSEWHEELDOWN", "MWD")
    key = key:gsub("BUTTON", "M")
    key = key:gsub("NUMPAD", "N")
    return key
end

---------------------------------------------------------------------------
-- Blizzard binding eviction
--
-- Bars uses SetOverrideBindingClick for its buttons, which sits on
-- top of Blizzard's normal binding table. If the user has already
-- bound a key (say `E`) to a Blizzard action, and then binds the same
-- key to a Bars button via Quick Keybind Mode, BOTH bindings end up
-- on the key. The override wins (priority = true) so only the Bars
-- click fires, but the Blizzard binding stays "attached" - it shows up
-- in the Blizzard Key Bindings menu and reactivates if the Bars
-- binding is ever cleared.
--
-- To avoid that silent-double-binding state, we proactively clear any
-- existing Blizzard binding on the key when Bars takes it over.
-- Mimics Blizzard's own menu behavior: if you rebind `E` to a new
-- action, the old action loses its `E` binding.
---------------------------------------------------------------------------

local function EvictBlizzardBindingNow(key)
    if not key or key == "" then return nil end
    local existing = GetBindingAction(key)
    if not existing or existing == "" then return nil end
    -- Ignore bindings that already point at our own click owner -
    -- those are Bars bindings, not Blizzard ones, and will be
    -- cleaned up by SetOverrideBindingClick itself.
    if existing:match("^CLICK BazBars") then return nil end

    SetBinding(key, nil)
    SaveBindings(GetCurrentBindingSet())
    return existing
end

local function ProcessPendingEvictions()
    if InCombatLockdown() then return end
    for key in pairs(pendingEvictions) do
        EvictBlizzardBindingNow(key)
    end
    wipe(pendingEvictions)
end

local function EnsureEvictionFrame()
    if evictionFrame then return end
    evictionFrame = CreateFrame("Frame")
    evictionFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    evictionFrame:SetScript("OnEvent", ProcessPendingEvictions)
end

-- Request that a Blizzard binding on `key` be cleared. If out of combat,
-- clears immediately and returns the previous action (or nil). If in
-- combat, queues the eviction for PLAYER_REGEN_ENABLED and returns nil.
local function EvictBlizzardBinding(key)
    if not key or key == "" then return nil end
    if InCombatLockdown() then
        EnsureEvictionFrame()
        pendingEvictions[key] = true
        return nil
    end
    return EvictBlizzardBindingNow(key)
end

---------------------------------------------------------------------------
-- Binding management
---------------------------------------------------------------------------

function Keybinds:SetBinding(buttonName, key)
    key = NormalizeKey(key)
    if not keybindOwner then
        keybindOwner = CreateFrame("Frame", "BazBarsKeybindOwner", UIParent, "SecureHandlerBaseTemplate")
    end

    -- Clear any existing binding for this button. Use SetOverrideBinding
    -- (not SetOverrideBindingClick) because the click variant doesn't
    -- accept nil for buttonName in Midnight - it errors out. The generic
    -- SetOverrideBinding with command=nil clears the override for that
    -- specific key, and works for click-overrides too.
    local oldKey = NormalizeKey(addon.db.profile.keybinds and addon.db.profile.keybinds[buttonName])
    if oldKey then
        SetOverrideBinding(keybindOwner, true, oldKey, nil)
    end

    -- Clear any existing action on this key
    if key then
        for name, boundKey in pairs(addon.db.profile.keybinds or {}) do
            if NormalizeKey(boundKey) == key and name ~= buttonName then
                addon.db.profile.keybinds[name] = nil
                -- Update hotkey text on the old button
                local btn = _G[name]
                if btn and btn.HotKey then
                    btn.HotKey:SetText("")
                    btn.HotKey:Hide()
                end
            end
        end
    end

    -- Evict any existing Blizzard binding on this key BEFORE installing
    -- the override, so we don't end up in the silent-double-binding state
    -- where Bars fires the click but Blizzard's menu still shows the
    -- key as bound to something else. If we're in combat the eviction is
    -- deferred until PLAYER_REGEN_ENABLED - the override still takes
    -- priority immediately via priority=true, so the Bars click wins
    -- until the Blizzard clear catches up.
    local evictedAction
    if key then
        evictedAction = EvictBlizzardBinding(key)
    end

    -- Set new binding
    addon.db.profile.keybinds = addon.db.profile.keybinds or {}
    if key then
        SetOverrideBindingClick(keybindOwner, true, key, buttonName, "LeftButton")
        addon.db.profile.keybinds[buttonName] = key
    else
        addon.db.profile.keybinds[buttonName] = nil
    end

    -- Surface feedback if we evicted a Blizzard binding, so the user
    -- knows what just happened instead of silently losing their old
    -- binding. Uses the addon's standard Print helper (chat output).
    if evictedAction and addon.Print then
        addon:Print(string.format(
            "|cffffd700%s|r was bound to |cff00ff00%s|r - cleared so the BazBars Bars button can claim it.",
            key, evictedAction))
    end

    -- Update hotkey text
    local btn = _G[buttonName]
    if btn and btn.HotKey then
        if key then
            btn.HotKey:SetText(FormatKeyText(key))
            btn.HotKey:Show()
        else
            btn.HotKey:SetText("")
            btn.HotKey:Hide()
        end
    end
end

function Keybinds:ClearBinding(buttonName)
    Keybinds:SetBinding(buttonName, nil)
end

function Keybinds:RestoreAll()
    if not addon.db.profile.keybinds then return end
    if InCombatLockdown() then
        -- Defer until combat ends
        local f = CreateFrame("Frame")
        f:RegisterEvent("PLAYER_REGEN_ENABLED")
        f:SetScript("OnEvent", function(self)
            self:UnregisterEvent("PLAYER_REGEN_ENABLED")
            Keybinds:RestoreAll()
        end)
        return
    end

    if not keybindOwner then
        keybindOwner = CreateFrame("Frame", "BazBarsKeybindOwner", UIParent, "SecureHandlerBaseTemplate")
    end

    -- Clear all existing overrides first to avoid stale bindings
    ClearOverrideBindings(keybindOwner)

    for buttonName, key in pairs(addon.db.profile.keybinds) do
        key = NormalizeKey(key)
        addon.db.profile.keybinds[buttonName] = key
        if key and _G[buttonName] then
            SetOverrideBindingClick(keybindOwner, true, key, buttonName, "LeftButton")
            local btn = _G[buttonName]
            if btn and btn.HotKey then
                btn.HotKey:SetText(FormatKeyText(key))
                btn.HotKey:Show()
            end
        end
    end
end

---------------------------------------------------------------------------
-- Quick Keybind Mode UI
---------------------------------------------------------------------------

-- Quick Keybind edits stay in this dialog. DropToCreate still uses the
-- direct binding methods above when it moves actions between bar slots.
local function BeginDraft()
    draft = {
        profile = BazBars:GetActiveProfile(), bindingSet = GetCurrentBindingSet(),
        original = {}, keys = {}, commands = {},
    }
    for name, key in pairs(addon.db.profile.keybinds or {}) do
        draft.original[name] = NormalizeKey(key)
        draft.keys[name] = draft.original[name]
    end
end

local function ShowDraftKey(btn)
    local name = btn:GetName()
    local key = draft.keys[name]
    local label = key == draft.original[name] and "Current: " or "Pending: "
    GameTooltip:SetOwner(btn, "ANCHOR_TOP")
    GameTooltip:SetText(label .. (key or "Unbound"), 1, 1, 1)
    GameTooltip:AddLine("Press a key to bind, ESC to clear", 0.8, 0.8, 0.8)
    GameTooltip:Show()
end

local function Stage(key)
    if not draft or not hoveredButton then return end
    local name = hoveredButton:GetName()
    key = NormalizeKey(key)
    local message = "Binding cleared."
    if key then
        message = key .. " selected."
        for other, bound in pairs(draft.keys) do
            if bound == key and other ~= name then
                draft.keys[other] = nil
                message = key .. " moves from " .. other .. "."
            end
        end
        local command = GetBindingAction(key) or ""
        draft.commands[key] = command
        if command ~= "" and not command:match("^CLICK BazBars") and draft.original[name] ~= key then
            local scope = draft.bindingSet == 2 and "character" or "account"
            message = key .. " will replace " .. command .. " (" .. scope .. ")."
        end
    end
    draft.keys[name] = key
    keybindFrame.feedback:SetText(message)
    ShowDraftKey(hoveredButton)
end

-- Profiles are accessed through a proxy. Check the live values as well as
-- the profile name so a stale dialog cannot overwrite another edit.
local function StillCurrent()
    if draft.profile ~= BazBars:GetActiveProfile() or draft.bindingSet ~= GetCurrentBindingSet() then return false end
    local live = addon.db.profile.keybinds or {}
    for name, key in pairs(live) do
        if NormalizeKey(key) ~= draft.original[name] then return false end
    end
    for name in pairs(draft.original) do if not live[name] then return false end end
    for name, key in pairs(draft.keys) do
        if key ~= draft.original[name] and (not _G[name] or (GetBindingAction(key) or "") ~= draft.commands[key]) then
            return false
        end
    end
    return true
end

local function ApplyDraft()
    if not draft then return end
    if InCombatLockdown() then
        keybindFrame.feedback:SetText("Leave combat, then click Okay again to apply.")
        return
    end
    if not StillCurrent() then
        addon:Print("Bindings or profile changed. Open Quick Keybind Mode again. No edits applied.")
        Keybinds:ExitMode()
        return
    end
    -- Release old keys first so swapping two buttons is order-independent.
    for name, key in pairs(draft.original) do
        if draft.keys[name] ~= key then Keybinds:ClearBinding(name) end
    end
    for name, key in pairs(draft.keys) do
        if draft.original[name] ~= key then Keybinds:SetBinding(name, key) end
    end
    Keybinds:ExitMode()
end

local function RestoreOverlays()
    if draft or not BazBars:IsEditMode() then return end
    for _, frame in pairs(addon.Bar:GetAll()) do
        if frame._bazEditOverlay then frame._bazEditOverlay:Show() end
    end
end

local function CreateKeybindFrame()
    local f = CreateFrame("Frame", "BazBarsKeybindFrame", UIParent, "BackdropTemplate")
    f:SetSize(400, 200)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 200)
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(300)

    -- Blizzard dialog border
    local border = CreateFrame("Frame", nil, f, "DialogBorderTranslucentTemplate")
    border:SetAllPoints()

    -- Title bar
    local titleBG = CreateFrame("Frame", nil, f, "DialogHeaderTemplate")
    titleBG:SetPoint("TOP", 0, 12)
    titleBG.Text:SetText("Quick Keybind Mode")

    -- Description text
    local desc1 = BazBars.Skin.Theme.FontString(f, "ARTWORK", "GameFontHighlight")
    desc1:SetPoint("TOP", 0, -25)
    desc1:SetWidth(360)
    desc1:SetText("Hover over a button and press a key to bind it. Escape clears the hovered binding.")

    local desc2 = BazBars.Skin.Theme.FontString(f, "ARTWORK", "GameFontHighlight")
    desc2:SetPoint("TOP", desc1, "BOTTOM", 0, -12)
    desc2:SetWidth(360)
    desc2:SetText("Okay applies your edits. Cancel or Escape away from a button discards them.")

    f.feedback = BazBars.Skin.Theme.FontString(f, "ARTWORK", "GameFontHighlight")
    f.feedback:SetPoint("BOTTOM", 0, 64)
    f.feedback:SetWidth(360)

    -- Buttons row
    local okayBtn = BazBars.Skin.Theme.CreateButton(f)
    okayBtn:SetSize(120, 28)
    okayBtn:SetPoint("BOTTOMLEFT", 20, 18)
    okayBtn:SetText("Okay")
    okayBtn:SetScript("OnClick", ApplyDraft)

    local defaultsBtn = BazBars.Skin.Theme.CreateButton(f)
    defaultsBtn:SetSize(120, 28)
    defaultsBtn:SetPoint("BOTTOM", 0, 18)
    defaultsBtn:SetText("Reset To Default")
    defaultsBtn:SetScript("OnClick", function()
        local editing = draft
        if editing and BazBars.Confirm then
            BazBars:Confirm({
                title       = "Reset BazBars keybinds?",
                body        = "Clear all bindings in this draft? Click Okay in Quick Keybind Mode to save the reset.",
                acceptLabel = "Reset",
                acceptStyle = "destructive",
                onAccept    = function()
                    if draft ~= editing then return end
                    wipe(draft.keys)
                    f.feedback:SetText("All bindings cleared. Click Okay to apply.")
                end,
            })
        end
    end)

    local cancelBtn = BazBars.Skin.Theme.CreateButton(f)
    cancelBtn:SetSize(120, 28)
    cancelBtn:SetPoint("BOTTOMRIGHT", -20, 18)
    cancelBtn:SetText("Cancel")
    cancelBtn:SetScript("OnClick", function()
        Keybinds:ExitMode()
    end)

    -- The dialog frame is the key listener, and the keyboard goes on only
    -- while the dialog is up.
    --
    -- SetPropagateKeyboardInput is protected on this client: an addon can
    -- turn propagation OFF and cannot turn it back ON. This used to set it
    -- false on the first key and never restore it - which it could not -
    -- so after one use the dialog swallowed every key including Escape,
    -- and stayed that way for the session. It is the same trap that had
    -- every BazBars panel eating keybinds while open.
    --
    -- So it is never turned off. A frame with the keyboard enabled and
    -- propagation left alone still sees every key through OnKeyDown, which
    -- is all this needs; what it does not do is take them away from the
    -- rest of the game. The keyboard itself goes off with the dialog,
    -- which is the honest way to stop listening.
    f:EnableKeyboard(true)

    f:SetScript("OnHide", function(self)
        self:EnableKeyboard(false)
        Keybinds:ExitMode()
    end)
    f:SetScript("OnShow", function(self) self:EnableKeyboard(true) end)

    f:SetScript("OnEvent", function(self)
        self:UnregisterEvent("PLAYER_REGEN_ENABLED")
        RestoreOverlays()
    end)

    f:SetScript("OnKeyDown", function(self, key)
        if MODIFIER_KEYS[key] then return end
        if not hoveredButton then
            -- Not hovering anything: Escape closes the dialog.
            if key == "ESCAPE" then
                Keybinds:ExitMode()
            end
            return
        end

        -- ESC unbinds
        if key == "ESCAPE" then
            Stage(nil)
            return
        end

        Stage(CurrentChord(key))
    end)

    -- No OnKeyUp. It existed to put propagation back after OnKeyDown took
    -- it away, and neither half works: turning it back on is the protected
    -- direction, so the restore silently failed while the take-away
    -- succeeded. Nothing turns it off now, so there is nothing to restore.

    -- Mouse button binding (middle mouse, mouse4, mouse5, etc.).
    -- OnKeyDown only fires for keyboard keys - mouse buttons need
    -- OnMouseDown on the hovered Bars button itself, handled in
    -- Highlight below.

    f:Hide()
    return f
end

---------------------------------------------------------------------------
-- Enter / Exit keybind mode
---------------------------------------------------------------------------

local MOUSE_TO_BINDING = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }

-- Install once outside combat. Cancel only drops the draft and hides its
-- highlights, without rewriting scripts on secure buttons in combat.
local function Highlight(btn)
    if not btn.bbKeybindHighlight then
        local hl = btn:CreateTexture(nil, "OVERLAY")
        hl:SetAllPoints()
        hl:SetAtlas("UI-HUD-ActionBar-IconFrame-Mouseover")
        btn.bbKeybindHighlight = hl
        btn:HookScript("OnMouseDown", function(self, button)
            if not draft or hoveredButton ~= self or button == "LeftButton" or button == "RightButton" then return end
            Stage(CurrentChord(MOUSE_TO_BINDING[button] or button))
        end)
        btn:HookScript("OnEnter", function(self)
            if not draft or not self.bbKeybindHighlight:IsShown() then return end
            hoveredButton = self
            self.bbKeybindHighlight:SetAlpha(1)
            ShowDraftKey(self)
        end)
        btn:HookScript("OnLeave", function(self)
            if hoveredButton ~= self then return end
            hoveredButton = nil
            self.bbKeybindHighlight:SetAlpha(0.3)
            GameTooltip_Hide()
        end)
    end
    btn.bbKeybindHighlight:SetAlpha(0.3)
    btn.bbKeybindHighlight:Show()
end

function Keybinds:EnterMode()
    if draft or InCombatLockdown() then return end
    keybindFrame = keybindFrame or CreateKeybindFrame()
    BeginDraft()
    keybindFrame.feedback:SetText("No pending changes.")
    addon.Bar:DeselectAll()
    for _, frame in pairs(addon.Bar:GetAll()) do
        if frame._bazEditOverlay then frame._bazEditOverlay:Hide() end
        for r, row in pairs(frame.buttons) do
            for c, btn in pairs(row) do
                if r <= frame.barData.rows and c <= frame.barData.cols then Highlight(btn) end
            end
        end
    end
    keybindFrame:Show()
end

function Keybinds:ExitMode()
    if not draft then return end
    draft = nil
    if hoveredButton then GameTooltip_Hide() end
    hoveredButton = nil
    keybindFrame:Hide()
    for _, frame in pairs(addon.Bar:GetAll()) do
        for _, row in pairs(frame.buttons) do
            for _, btn in pairs(row) do
                if btn.bbKeybindHighlight then btn.bbKeybindHighlight:Hide() end
            end
        end
    end

    -- In combat only the edit handles wait. No binding work is queued.
    if InCombatLockdown() then
        keybindFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    else
        RestoreOverlays()
    end
end

-- The profile switch rebuilds the buttons, even if we switch straight back.
addon:OnProfileChanged(function() Keybinds:ExitMode() end)

function Keybinds:IsActive()
    return draft ~= nil
end
