-- SPDX-License-Identifier: GPL-2.0-or-later
-- BazUI's micro button adoption and layout, hosted as a BazBars bar.
local menu = BazBars:GetModule("MicroMenu")
local bars = BazBars:GetModule("Bars")
local defaults = menu.config.defaults
defaults.rows, defaults.skin, defaults.alpha, defaults.background = 1, true, 1, false
defaults.mouseoverFade, defaults.mouseoverAlpha = false, 0
menu.config.defaultHandler = function() BazBars:OpenOptionsPanel("BazBars-MicroMenu") end
menu.config.commands.reset = {
    desc = "Reset the micro menu position",
    handler = function() menu:SetOpt("position", nil) end,
}
bars.config.commands.micro = {
    desc = "Open micro menu settings",
    handler = function() BazBars:OpenOptionsPanel("BazBars-MicroMenu") end,
}

-- No drawer state in the standalone addon.
function menu:Opt(key, fallback)
    local value = self:GetSetting(key)
    if value ~= nil then return value end
    return fallback
end
function menu:SetOpt(key, value)
    self:SetSetting(key, value)
    self:ApplySettings()
end

local apply, initialize, layout, update = menu.ApplySettings, menu.Initialize, menu.Layout, menu.OnBlizzardUpdate
function menu:Layout()
    if InCombatLockdown() then self.pendingApply = true; return end
    layout(self)
end
function menu:OnBlizzardUpdate()
    if InCombatLockdown() then return end
    update(self)
end

local function RestorePosition()
    local frame = menu.frame
    local pos = menu:Opt("position")
    frame:ClearAllPoints()
    if pos then
        frame:SetPoint(pos.point or "CENTER", UIParent, pos.relPoint or "CENTER", pos.x or 0, pos.y or 0)
    else
        frame:SetPoint("TOP", UIParent, "TOP", 0, -32)
    end
end

function menu:ApplySettings()
    if not self.frame then return end
    if InCombatLockdown() then self.pendingApply = true; return end
    self.pendingApply = nil
    apply(self)
    if self.nativeEditModeActive then return end
    RestorePosition()
    local frame = self.frame
    BazBars:ApplyMouseoverFade(frame, self:Opt("mouseoverFade", false), self:Opt("alpha", 1), self:Opt("mouseoverAlpha", 0))
    BazBars:ApplyBarPanel(frame, self:Opt("background", false), self:Opt("backgroundChamfer", false))
    local editing = BazBars:IsEditMode()
    if self:GetSetting("enabled") ~= false and bars:GetSetting("hideMicroMenu") == true and not editing then
        frame:Hide()
    end
    if editing and self:GetSetting("enabled") ~= false then frame:SetAlpha(1); frame:Show() end
end

local function Options()
    local args = menu:WidgetOptions()
    args.hideBlizzard = nil
    args.skin.name, args.skin.desc = "BazBars skin", "Round icons with BazBars borders. Disable to keep Blizzard's button artwork."
    args.mode = {
        order = 1, type = "select", name = "Micro menu",
        values = { bazbars = "BazBars", blizzard = "Blizzard default", hidden = "Hidden" },
        desc = "Choose a movable BazBars menu, the original Blizzard layout, or hide the menu. Hidden bars can still be arranged in BazBars Edit Mode.",
        get = function() return BazBars:GetBarMode(menu, "hideMicroMenu") end,
        set = function(_, value) BazBars:SetBarMode(menu, "hideMicroMenu", value) end,
    }
    args.edit = { order = 2, type = "execute", name = "Edit micro menu",
        disabled = function() return not menu:Opt("enabled", true) or menu.nativeEditModeActive end,
        func = function()
            if BazBars:EnterEditMode() and menu.frame then BazBars:SelectEditFrame(menu.frame) end
        end }
    args.background = { order = 23, type = "toggle", name = "Background panel",
        get = function() return menu:Opt("background", false) end,
        set = function(_, value) menu:SetOpt("background", value) end }
    args.alpha = { order = 24, type = "range", name = "Opacity", min = 0.1, max = 1, step = 0.05, isPercent = true,
        get = function() return menu:Opt("alpha", 1) end,
        set = function(_, value) menu:SetOpt("alpha", value) end }
    args.backgroundChamfer = { order = 23.5, type = "toggle", name = "Chamfered panel corners",
        disabled = function() return not menu:Opt("background", false) end,
        get = function() return menu:Opt("backgroundChamfer", false) end,
        set = function(_, value) menu:SetOpt("backgroundChamfer", value) end }
    args.mouseoverFade = { order = 25, type = "toggle", name = "Mouseover fade",
        desc = "Fade when the pointer leaves the bar and reveal on hover. Stays fully visible in BazBars Edit Mode.",
        get = function() return menu:Opt("mouseoverFade", false) end,
        set = function(_, value) menu:SetOpt("mouseoverFade", value) end }
    args.mouseoverAlpha = { order = 26, type = "range", name = "Faded opacity",
        desc = "Opacity while not hovered. Set to 0% to disappear completely.",
        min = 0, max = 1, step = 0.05, isPercent = true,
        disabled = function() return not menu:Opt("mouseoverFade", false) end,
        get = function() return menu:Opt("mouseoverAlpha", 0) end,
        set = function(_, value) menu:SetOpt("mouseoverAlpha", value) end }
    args.resetPosition = { order = 50, type = "execute", name = "Reset position",
        func = function() menu:SetOpt("position", nil) end }
    args.editorNote = { order = 3, type = "description",
        name = "In Blizzard's Edit Mode, buttons temporarily return to Blizzard's layout. Closing it restores your BazBars position. Use BazBars Edit Mode to move this bar." }
    return { name = "Micro Menu", type = "group", args = args }
end

local function EditSettings()
    return BazBars:BuildBarEditSettings(Options(), "Buttons")
end

function menu:Initialize()
    self.nativeEditModeActive = BazBars.SecureCall(_G.EditModeManagerFrame, "IsEditModeActive") and true or false
    initialize(self)
    if not self.frame or self.standaloneReady then return end
    self.standaloneReady = true
    BazBars:RegisterEditModeFrame(self.frame, {
        label = "Micro Menu", addonName = "MicroMenu", positionKey = false,
        onPositionChanged = function(frame)
            local point, _, relPoint, x, y = frame:GetPoint()
            menu:SetSetting("position", { point = point, relPoint = relPoint, x = x, y = y })
        end,
        onEnter = function(frame)
            if menu:GetSetting("enabled") ~= false then frame:SetAlpha(1); frame:Show() end
        end,
        onExit = function() menu:ApplySettings() end,
        settings = EditSettings(),
        actions = { { label = "Reset position", onClick = function() menu:SetOpt("position", nil) end } },
    })
    self:On("PLAYER_REGEN_ENABLED", function()
        if menu.pendingApply then menu:ApplySettings() end
    end)
    BazBars:RegisterOptionsTable("BazBars-MicroMenu", Options)
    BazBars:AddToSettings("BazBars-MicroMenu", "Micro Menu", "Bars")
    BazBars:RegisterEditModeCreator("MicroMenu", function()
        return { { label = "Micro Menu", onClick = function()
            menu:SetOpt("enabled", true)
            if menu.frame then BazBars:SelectEditFrame(menu.frame) end
        end } }
    end)
end

-- The two editors never manipulate the same buttons simultaneously.
-- Stock edits affect Blizzard's layout only; our saved position stays intact.
if EventRegistry then
    EventRegistry:RegisterCallback("EditMode.Enter", function()
        menu.nativeEditModeActive = true
        menu:ApplySettings()
    end)
    EventRegistry:RegisterCallback("EditMode.Exit", function()
        menu.nativeEditModeActive = false
        menu:ApplySettings()
    end)
end

local applyBars = bars.ApplyDefaultBarVisibility
function bars:ApplyDefaultBarVisibility()
    local result = applyBars(self)
    if menu.frame then menu:ApplySettings() end
    return result
end
