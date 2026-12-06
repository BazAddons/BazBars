-- SPDX-License-Identifier: GPL-2.0-or-later
-- Host Blizzard's existing bag buttons; preserve their clicks and tooltips.
local bars = BazBars:GetModule("Bars")
local bag
bag = BazBars:RegisterModule("BagBar", {
    title = "Bag Bar", profiles = true,
    defaults = { enabled = true, orientation = "horizontal", rows = 1, buttonSize = 36,
        spacing = 4, alpha = 1, mouseoverFade = false, mouseoverAlpha = 0,
        background = false, backgroundChamfer = false, buttons = {} },
    onReady = function(self) self:Initialize() end,
})
local names = { "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot",
    "CharacterBag2Slot", "CharacterBag3Slot", "CharacterReagentBag0Slot", "KeyRingButton" }
local adopted, hidden = {}, nil
function bag:Opt(key, fallback)
    local value = self:GetSetting(key)
    if value ~= nil then return value end
    return fallback
end
function bag:SetOpt(key, value)
    self:SetSetting(key, value)
    self:ApplySettings()
end
local function Capture()
    local found, seen = {}, {}
    local function Add(button)
        if not button or seen[button] then return end
        seen[button] = true
        found[#found + 1] = button
    end
    local manager = _G.MainMenuBarBagManager
    if manager and manager.EnumerateBagButtons then
        for _, button in manager:EnumerateBagButtons() do Add(button) end
    else
        for _, name in ipairs(names) do Add(_G[name]) end
    end
    for index, button in ipairs(found) do
        local key = button:GetName() or ("bag" .. index)
        local entry = adopted[key]
        if not entry then
            local points = {}
            for i = 1, button:GetNumPoints() do points[#points + 1] = { button:GetPoint(i) } end
            adopted[key] = { button = button, key = key, order = index,
                parent = button:GetParent(), w = button:GetWidth(), h = button:GetHeight(),
                points = points, shown = button:IsShown() }
        end
    end
end
local function Entries()
    local list = {}
    for _, entry in pairs(adopted) do list[#list + 1] = entry end
    table.sort(list, function(a, b) return a.order < b.order end)
    return list
end
function bag:RestoreDefault()
    for _, entry in ipairs(Entries()) do
        local button = entry.button
        button:SetParent(entry.parent)
        button:SetSize(entry.w, entry.h)
        button:ClearAllPoints()
        for _, point in ipairs(entry.points) do button:SetPoint(unpack(point)) end
        button:SetShown(entry.shown)
    end
    BazBars.SuppressFrame(_G.BagsBar, function() return not bag.nativeEditModeActive and bars:GetSetting("hideBagBar") == true end)
    if _G.BagBarExpandToggle then BazBars.SuppressFrame(_G.BagBarExpandToggle, function() return false end) end
    BazBars.SecureCall(_G.BagsBar, "Layout")
end
function bag:Layout()
    if not self.frame or InCombatLockdown() or self.nativeEditModeActive or not self:Opt("enabled", true) then return end
    local list, prefs = {}, self:Opt("buttons", {})
    for _, entry in ipairs(Entries()) do
        local button = entry.button
        if prefs[entry.key] == false then button:SetParent(hidden)
        else button:SetParent(self.frame); if button:IsShown() then list[#list + 1] = entry end end
    end
    local size, spacing = self:Opt("buttonSize", 36), self:Opt("spacing", 4)
    local rows = math.min(math.max(1, self:Opt("rows", 1)), math.max(1, #list))
    local perRow = math.max(1, math.ceil(#list / rows))
    local vertical = self:Opt("orientation", "horizontal") == "vertical"
    local longest, line, across = 0, 0, 0
    for i, entry in ipairs(list) do
        if (i - 1) % perRow == 0 then longest = math.max(longest, line - spacing); line = 0; across = math.floor((i - 1) / perRow) * (size + spacing) end
        local width = size * entry.w / math.max(1, entry.h)
        entry.button:SetSize(width, size)
        entry.button:ClearAllPoints()
        entry.button:SetPoint("TOPLEFT", self.frame, "TOPLEFT", vertical and across or line, -(vertical and line or across))
        line = line + (vertical and size or width) + spacing
    end
    longest = math.max(1, longest, line - spacing)
    local breadth = #list > 0 and across + size or size
    self.frame:SetSize(vertical and breadth or longest, vertical and longest or breadth)
end
function bag:ApplySettings()
    if not self.frame then return end
    if InCombatLockdown() then self.pendingApply = true; return end
    self.pendingApply = nil
    Capture()
    if self.nativeEditModeActive or not self:Opt("enabled", true) then
        self:RestoreDefault(); self.frame:Hide(); return
    end
    self:Layout()
    BazBars.SuppressFrame(_G.BagsBar, function() return true end)
    if _G.BagBarExpandToggle then BazBars.SuppressFrame(_G.BagBarExpandToggle, function() return true end) end
    local pos = self:Opt("position")
    self.frame:ClearAllPoints()
    if pos then self.frame:SetPoint(pos.point or "CENTER", UIParent, pos.relPoint or "CENTER", pos.x or 0, pos.y or 0)
    else self.frame:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -30, 60) end
    BazBars:ApplyBarPanel(self.frame, self:Opt("background", false), self:Opt("backgroundChamfer", false))
    BazBars:ApplyMouseoverFade(self.frame, self:Opt("mouseoverFade", false), self:Opt("alpha", 1), self:Opt("mouseoverAlpha", 0))
    self.frame:SetShown(bars:GetSetting("hideBagBar") ~= true or BazBars:IsEditMode())
end
local function Options()
    local args = {}
    local function Add(key, order, label, kind, fallback, extra)
        local option = extra or {}
        option.order, option.name, option.type = order, label, kind
        option.get = function() return bag:Opt(key, fallback) end
        option.set = function(_, value) bag:SetOpt(key, value) end
        args[key] = option
    end
    args.mode = { order = 1, type = "select", name = "Bag bar",
        values = { bazbars = "BazBars", blizzard = "Blizzard default", hidden = "Hidden" },
        desc = "Choose a movable BazBars bar, the original Blizzard layout, or hide the bag bar.",
        get = function() return BazBars:GetBarMode(bag, "hideBagBar") end,
        set = function(_, value) BazBars:SetBarMode(bag, "hideBagBar", value) end }
    Add("orientation", 10, "Orientation", "select", "horizontal", { values = { horizontal = "Horizontal", vertical = "Vertical" } })
    Add("rows", 11, "Rows", "range", 1, { min = 1, max = 4, step = 1 })
    Add("buttonSize", 12, "Button size", "range", 36, { min = 16, max = 64, step = 1 })
    Add("spacing", 13, "Spacing", "range", 4, { min = 0, max = 24, step = 1 })
    Add("background", 20, "Background panel", "toggle", false)
    Add("backgroundChamfer", 21, "Chamfered panel corners", "toggle", false,
        { disabled = function() return not bag:Opt("background", false) end })
    Add("alpha", 22, "Opacity", "range", 1, { min = 0.1, max = 1, step = 0.05, isPercent = true })
    Add("mouseoverFade", 23, "Mouseover fade", "toggle", false)
    Add("mouseoverAlpha", 24, "Faded opacity", "range", 0, { min = 0, max = 1, step = 0.05, isPercent = true,
        disabled = function() return not bag:Opt("mouseoverFade", false) end })
    for i, entry in ipairs(Entries()) do
        local label = entry.key == "MainMenuBarBackpackButton" and "Backpack"
            or entry.key == "KeyRingButton" and "Keyring"
            or entry.key == "CharacterReagentBag0Slot" and "Reagent bag" or ("Bag slot " .. math.max(1, i - 1))
        args["button_" .. entry.key] = { order = 30 + i, type = "toggle", name = label,
            get = function() return bag:Opt("buttons", {})[entry.key] ~= false end,
            set = function(_, value)
                local prefs = bag:Opt("buttons", {})
                prefs[entry.key] = value
                bag:SetOpt("buttons", prefs)
            end }
    end
    args.edit = { order = 2, type = "execute", name = "Edit bag bar", func = function()
        if BazBars:EnterEditMode() and bag.frame then BazBars:SelectEditFrame(bag.frame) end
    end }
    return { name = "Bag Bar", type = "group", args = args }
end
function bag:Initialize()
    if self.frame then return end
    hidden = CreateFrame("Frame"); hidden:Hide()
    self.frame = CreateFrame("Frame", "BazBarsBagBar", UIParent)
    self.frame:SetMovable(true); self.frame:SetClampedToScreen(true)
    self.nativeEditModeActive = BazBars.SecureCall(_G.EditModeManagerFrame, "IsEditModeActive") and true or false
    Capture()
    BazBars:RegisterEditModeFrame(self.frame, { label = "Bag Bar", addonName = "BagBar", positionKey = false,
        settings = BazBars:BuildBarEditSettings(Options()),
        onPositionChanged = function(f)
            local point, _, relPoint, x, y = f:GetPoint()
            bag:SetSetting("position", { point = point, relPoint = relPoint, x = x, y = y })
        end,
        onEnter = function() if bag:Opt("enabled", true) then bag.frame:SetAlpha(1); bag.frame:Show() end end,
        onExit = function() bag:ApplySettings() end,
        actions = { { label = "Reset position", onClick = function() bag:SetOpt("position", nil) end } },
    })
    self:On({ "BAG_UPDATE_DELAYED", "PLAYER_ENTERING_WORLD", "CVAR_UPDATE" }, function() bag:ApplySettings() end)
    self:On("PLAYER_REGEN_ENABLED", function() if bag.pendingApply then bag:ApplySettings() end end)
    self:OnProfileChanged(function() bag:ApplySettings() end)
    self.frame:SetScript("OnUpdate", function(_, elapsed)
        bag.elapsed = (bag.elapsed or 0) + elapsed
        if bag.elapsed < 0.2 then return end
        bag.elapsed = 0
        if not InCombatLockdown() and not bag.nativeEditModeActive and bag:Opt("enabled", true) then
            for _, entry in pairs(adopted) do
                local _, relative = entry.button:GetPoint()
                if entry.button:GetParent() == bag.frame and relative ~= bag.frame then bag:Layout(); break end
            end
        end
    end)
    BazBars:RegisterOptionsTable("BazBars-BagBar", Options)
    BazBars:AddToSettings("BazBars-BagBar", "Bag Bar", "Bars")
    BazBars:RegisterEditModeCreator("BagBar", function() return { { label = "Bag Bar", onClick = function()
        bag:SetOpt("enabled", true)
        if bag.frame then BazBars:SelectEditFrame(bag.frame) end
    end } } end)
    self:ApplySettings()
end
if EventRegistry then
    EventRegistry:RegisterCallback("EditMode.Enter", function() bag.nativeEditModeActive = true; bag:ApplySettings() end)
    EventRegistry:RegisterCallback("EditMode.Exit", function() bag.nativeEditModeActive = false; bag:ApplySettings() end)
end
bars.config.commands.bags = { desc = "Open bag bar settings", handler = function() BazBars:OpenOptionsPanel("BazBars-BagBar") end }
local applyBars = bars.ApplyDefaultBarVisibility
function bars:ApplyDefaultBarVisibility()
    local result = applyBars(self)
    if bag.frame then bag:ApplySettings() end
    return result
end
