-- SPDX-License-Identifier: GPL-2.0-or-later
-- Standalone host for BazUI's XP renderer and shared status bar widget.
local bars = BazBars:GetModule("Bars")
local xp
xp = BazBars:RegisterModule("XPBar", {
    title = "XP Bar", profiles = true,
    defaults = {
        enabled = true, width = 500, height = 18, ticks = 10,
        textFormat = "detailed", textMode = "always", hideAtMax = true,
        showRested = true, alpha = 1, mouseoverFade = false, mouseoverAlpha = 0,
    },
    onReady = function(self) self:Initialize() end,
})
bars.config.commands.xp = {
    desc = "Open XP bar settings",
    handler = function() BazBars:OpenOptionsPanel("BazBars-XPBar") end,
}

function xp:Opt(key, fallback)
    local value = self:GetSetting(key)
    if value ~= nil then return value end
    return fallback
end
function xp:SetOpt(key, value)
    self:SetSetting(key, value)
    self:ApplySettings()
    if key == "enabled" and BazBars.RefreshOptions then BazBars:RefreshOptions("BazBars-XPBar") end
end

function xp:Update()
    if not self.frame then return end
    local editing = BazBars:IsEditMode()
    local def = { textFormat = self:Opt("textFormat", "detailed"),
        hideAtMax = not editing and self:Opt("hideAtMax", true) }
    self.UpdateValue({ frame = self.frame, def = def })
    if editing and (UnitXPMax("player") or 0) <= 0 then
        self.frame:SetValue(0.5)
        self.frame:SetText("XP Bar · Preview at maximum level")
    end
    if not self:Opt("showRested", true) then self.frame:SetOverlay(0) end
    local capped = (UnitXPMax("player") or 0) <= 0
    self.frame:SetShown(self:Opt("enabled", true) and not self.nativeEditModeActive
        and not (capped and self:Opt("hideAtMax", true) and not editing))
end

function xp:ApplySettings()
    if not self.frame then return end
    if InCombatLockdown() then self.pendingApply = true; return end
    self.pendingApply = nil
    local f = self.frame
    f:SetBarSize(self:Opt("width", 500), self:Opt("height", 18))
    f:SetChamfered(self:Opt("chamfered", false))
    f:SetTicks(self:Opt("ticks", 10))
    f:SetTextMode(self:Opt("textMode", "always"))
    local pos = self:Opt("position")
    f:ClearAllPoints()
    if pos then
        f:SetPoint(pos.point or "CENTER", UIParent, pos.relPoint or "CENTER", pos.x or 0, pos.y or 0)
    else
        f:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 110)
    end
    BazBars:ApplyMouseoverFade(f, self:Opt("mouseoverFade", false), self:Opt("alpha", 1), self:Opt("mouseoverAlpha", 0))
    self:Update()
    bars:ApplyStatusBarVisibility()
end

local function Options()
    local args = {}
    local function Add(key, order, name, kind, fallback, extra)
        local option = extra or {}
        option.order, option.name, option.type = order, name, kind
        option.get = function() return xp:Opt(key, fallback) end
        option.set = function(_, value) xp:SetOpt(key, value) end
        if key ~= "enabled" then
            local disabled = option.disabled
            option.disabled = function() return not xp:Opt("enabled", true) or (disabled and disabled()) or false end
        end
        args[key] = option
    end
    Add("enabled", 1, "Use BazBars XP bar", "toggle", true,
        { desc = "On: use the BazBars XP bar. Off: use Blizzard's default XP bar. Your BazBars layout is saved when switching back. Blizzard Edit Mode temporarily uses the default bar." })
    Add("width", 10, "Width", "range", 500, { min = 100, max = 1600, step = 10 })
    Add("height", 11, "Height", "range", 18, { min = 8, max = 64, step = 1 })
    Add("ticks", 12, "Segments", "range", 10, { min = 0, max = 20, step = 1 })
    Add("textFormat", 20, "Text", "select", "detailed", { values = {
        detailed = "Level, XP and percent", percent = "Percent", current = "Current XP",
        name = "Level", values = "Current / maximum XP",
    } })
    Add("textMode", 21, "Show text", "select", "always", { values = { always = "Always", hover = "On hover", never = "Never" } })
    Add("showRested", 22, "Show rested XP", "toggle", true)
    Add("chamfered", 22.5, "Chamfered corners", "toggle", false)
    Add("alpha", 23, "Opacity", "range", 1, { min = 0.1, max = 1, step = 0.05, isPercent = true })
    Add("mouseoverFade", 24, "Mouseover fade", "toggle", false)
    Add("mouseoverAlpha", 25, "Faded opacity", "range", 0, { min = 0, max = 1, step = 0.05, isPercent = true,
        disabled = function() return not xp:Opt("mouseoverFade", false) end })
    Add("hideAtMax", 30, "Hide at maximum level", "toggle", true)
    args.edit = { order = 2, type = "execute", name = "Edit XP bar",
        disabled = function() return not xp:Opt("enabled", true) or xp.nativeEditModeActive end,
        func = function()
            if BazBars:EnterEditMode() and xp.frame then BazBars:SelectEditFrame(xp.frame) end
        end }
    args.reset = { order = 40, type = "execute", name = "Reset position",
        disabled = function() return not xp:Opt("enabled", true) end,
        func = function() xp:SetOpt("position", nil) end }
    return { name = "XP Bar", type = "group", args = args }
end
xp.Options = Options

local function EditSettings()
    return BazBars:BuildBarEditSettings(Options(), "Visibility")
end

function xp:Initialize()
    if self.frame then return end
    self.nativeEditModeActive = BazBars.SecureCall(_G.EditModeManagerFrame, "IsEditModeActive") and true or false
    self.frame = BazBars.CreateStatusBar("BazBarsXPBar", UIParent, { width = 500, height = 18,
        ticks = 10, overlay = true, overlayColor = { 0.25, 0.55, 0.95, 0.7 } })
    self.frame:SetMovable(true)
    self.frame:SetClampedToScreen(true)
    BazBars:RegisterEditModeFrame(self.frame, {
        label = "XP Bar", addonName = "XPBar", positionKey = false,
        settings = EditSettings(),
        onPositionChanged = function(f)
            local point, _, relPoint, x, y = f:GetPoint()
            xp:SetSetting("position", { point = point, relPoint = relPoint, x = x, y = y })
        end,
        onEnter = function() xp:Update(); if xp:Opt("enabled", true) then xp.frame:SetAlpha(1) end end,
        onExit = function() xp:ApplySettings() end,
        actions = { { label = "Reset position", onClick = function() xp:SetOpt("position", nil) end } },
    })
    self:On({ "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP", "UPDATE_EXHAUSTION", "PLAYER_UPDATE_RESTING",
        "ENABLE_XP_GAIN", "DISABLE_XP_GAIN", "PLAYER_ENTERING_WORLD" }, function() xp:Update() end)
    self:On("PLAYER_REGEN_ENABLED", function() if xp.pendingApply then xp:ApplySettings() end end)
    self:OnProfileChanged(function() xp:ApplySettings() end)
    BazBars:RegisterOptionsTable("BazBars-XPBar", Options)
    BazBars:AddToSettings("BazBars-XPBar", "XP Bar", "Bars")
    BazBars:RegisterEditModeCreator("XPBar", function() return { { label = "XP Bar", onClick = function()
        xp:SetOpt("enabled", true)
        if xp.frame then BazBars:SelectEditFrame(xp.frame) end
    end } } end)
    self:ApplySettings()
end

if EventRegistry then
    EventRegistry:RegisterCallback("EditMode.Enter", function()
        xp.nativeEditModeActive = true
        xp:ApplySettings()
    end)
    EventRegistry:RegisterCallback("EditMode.Exit", function()
        xp.nativeEditModeActive = false
        xp:ApplySettings()
    end)
end
