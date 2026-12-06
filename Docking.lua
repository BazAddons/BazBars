-- SPDX-License-Identifier: GPL-2.0-or-later
-- Connect ordinary BazBars Edit Mode frames to BazUI's docking engine.
local Dock = BazBars.Dock
local entries = setmetatable({}, { __mode = "k" })
local register = BazBars.RegisterEditModeFrame
local unregister = BazBars.UnregisterEditModeFrame
local unregisterHost = Dock.UnregisterHost

local function Attach(entry)
    if InCombatLockdown() then return end
    local dock = entry.data().dock
    local matching = dock and dock.matchWidth and (dock.edge == "TOP" or dock.edge == "BOTTOM")
    if matching and not entry.matching then entry.naturalWidth = entry.frame:GetWidth() end
    if not matching and entry.matching and entry.naturalWidth then
        Dock:AttachTo(entry.frame, nil)
        if entry.frame.SetOuterSize then entry.frame:SetOuterSize(entry.naturalWidth)
        else entry.frame:SetWidth(entry.naturalWidth) end
    end
    entry.matching = matching and true or false
    if not dock or not dock.host then Dock:AttachTo(entry.frame, nil); return end
    local host = Dock:GetHostFrame(dock.host)
    if host and (host == entry.frame or Dock:Follows(host, entry.frame)) then
        entry.data().dock = nil
        Dock:AttachTo(entry.frame, nil)
        return
    end
    Dock:AttachTo(entry.frame, dock.host, { edge = dock.edge or "BOTTOM",
        mode = "align", align = "CENTER", gap = dock.gap or 2, offset = dock.offset,
        shown = "own", reserve = true, seq = dock.seq, matchWidth = matching })
end

function BazBars:RegisterEditModeFrame(frame, config)
    local name = config.addonName
    if name ~= "Bars" and name ~= "MicroMenu" and name ~= "XPBar" and name ~= "BagBar" then return register(self, frame, config) end
    local module = self:GetModule(name)
    if not module then return register(self, frame, config) end
    local entry = { frame = frame, config = config }
    entry.data = name == "Bars" and function() return frame.barData end
        or function() return module.db.profile end
    entries[frame] = entry
    config.snapToBars = true
    local onPositionChanged, onDragStart = config.onPositionChanged, config.onDragStart
    local onNudge = config.onNudge
    config.onDragStart = function(f)
        if onDragStart then onDragStart(f) end
        -- Detach the live link while dragging; descendants still follow us.
        Dock:AttachTo(f, nil)
    end
    config.onPositionChanged = function(f)
        if InCombatLockdown() then return end
        local drop = config.barSnapDrop
        config.barSnapDrop = nil
        if drop and drop.snap then
            local previous = entry.data().dock
            entry.data().dock = { host = drop.snap.host, edge = drop.snap.edge,
                gap = previous and previous.gap or 2, matchWidth = previous and previous.matchWidth or false,
                seq = Dock:NextSequence() }
            Attach(entry)
        else
            entry.data().dock = nil
            Attach(entry)
            if onPositionChanged then onPositionChanged(f) end
        end
        Dock:Relayout(f)
    end
    config.onNudge = function(dx, dy)
        if Dock:IsDocked(frame) then
            local x, y = Dock:Nudge(frame, dx, dy)
            local dock = entry.data().dock
            if dock then dock.offset = { x = x, y = y } end
            return true
        end
        return onNudge and onNudge(dx, dy) or false
    end
    config.settings = config.settings or {}
    config.settings[#config.settings + 1] = { type = "checkbox", key = "dockMatchWidth", label = "Match Parent Width",
        section = "Layout", desc = "Match the parent frame's width when docked above or below it. Button sizes stay unchanged.",
        disabled = function()
            local dock = entry.data().dock
            return not dock or (dock.edge ~= "TOP" and dock.edge ~= "BOTTOM")
        end,
        get = function() local dock = entry.data().dock; return dock and dock.matchWidth or false end,
        set = function(value)
            local dock = entry.data().dock
            if dock then dock.matchWidth = value; Attach(entry) end
        end }
    config.settings[#config.settings + 1] = { type = "slider", key = "dockGap", label = "Dock Gap",
        section = "Layout", min = 0, max = 30, step = 1,
        disabled = function() return not entry.data().dock end,
        get = function() local dock = entry.data().dock; return dock and dock.gap or 2 end,
        set = function(value)
            local dock = entry.data().dock
            if dock then dock.gap = value; Attach(entry) end
        end }
    config.actions = config.actions or {}
    config.actions[#config.actions + 1] = { label = "Undock", onClick = function()
        if InCombatLockdown() then return end
        local x, y = frame:GetCenter()
        entry.data().dock = nil
        Attach(entry)
        frame:ClearAllPoints()
        frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
        if onPositionChanged then onPositionChanged(frame) end
    end }
    register(self, frame, config)
    if name ~= "Bars" then Dock:RegisterHost("bazbars:" .. name, frame, module.config.title, 200) end
    Attach(entry)
end

function BazBars:UnregisterEditModeFrame(frame)
    entries[frame] = nil
    Dock:AttachTo(frame, nil)
    unregister(self, frame)
end

function Dock:UnregisterHost(id)
    unregisterHost(self, id)
    for frame, entry in pairs(entries) do
        local saved = entry.data().dock
        if saved and saved.host == id then
            local x, y = frame:GetCenter()
            self:AttachTo(frame, nil)
            if x then
                frame:ClearAllPoints()
                frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
            end
            Attach(entry) -- waits for a replacement host, including profile reloads
        end
    end
end

-- Custom bar settings restore their floating anchors; reapply a saved dock
-- afterward. Dynamic profile proxies ensure each profile keeps its own links.
for _, name in ipairs({ "MicroMenu", "XPBar", "BagBar" }) do
    local module = BazBars:GetModule(name)
    if module then
        local layout = module.Layout
        if layout then
            function module:Layout(...)
                local entry = self.frame and entries[self.frame]
                if entry and entry.matching and not InCombatLockdown() then Dock:AttachTo(self.frame, nil) end
                layout(self, ...)
                if entry and not self.nativeEditModeActive and not InCombatLockdown() then
                    entry.naturalWidth = self.frame:GetWidth()
                    Attach(entry)
                end
            end
        end
        local apply = module.ApplySettings
        function module:ApplySettings(...)
            local before = self.frame and entries[self.frame]
            if before and before.matching and not InCombatLockdown() then Dock:AttachTo(self.frame, nil) end
            apply(self, ...)
            local entry = self.frame and entries[self.frame]
            if entry then
                if not self.nativeEditModeActive and not InCombatLockdown() then entry.naturalWidth = self.frame:GetWidth() end
                Attach(entry)
            end
        end
        local set = module.SetOpt
        function module:SetOpt(key, value)
            if key == "position" and value == nil and self.frame then
                self:SetSetting("dock", nil)
                Dock:AttachTo(self.frame, nil)
            end
            set(self, key, value)
        end
    end
end

local actionBars = BazBars:GetModule("Bars").Bar
if actionBars then
    local layout = actionBars.LayoutButtons
    function actionBars:LayoutButtons(frame, data)
        local entry = entries[frame]
        if entry and entry.matching and not InCombatLockdown() then Dock:AttachTo(frame, nil) end
        layout(self, frame, data)
        if entry and not InCombatLockdown() then entry.naturalWidth = frame:GetWidth(); Attach(entry) end
    end
    local scale = actionBars.SetScale
    function actionBars:SetScale(frame, value)
        scale(self, frame, value)
        if entries[frame] then Attach(entries[frame]) end
    end
end

