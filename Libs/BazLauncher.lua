-- SPDX-License-Identifier: MIT
-- Part of BazLib (github.com/BazAddons/BazLib). Edit it there, then run
-- sync.py to copy it into each addon; never edit an addon's copy.
-- Embedded separately by each addon: each addon gets its own button.
--
-- Where an addon's settings open from: a round minimap button, the addon
-- compartment menu, or neither (slash commands always work). The button
-- sits on the minimap's edge, drags around it, and stays inside the
-- screen.
--
--   launcher = private.BazLauncher:Create({
--       name = "BazQuest",                  -- tooltip title, frame name
--       icon = "Interface\\Icons\\...",     -- texture path or file ID
--       version = "001",                    -- optional, shown in the tooltip
--       store = function() return BazQuestDB end,  -- saves mode and angle
--       settings = function() end,          -- left-click: always opens the settings
--       rightClick = { "open your bags", function() end },   -- optional quick action
--       middleClick = { "show hidden items", function() end }, -- optional second one
--       defaultAngle = 215,                 -- optional, degrees around the minimap
--       description = "...",                -- optional, replaces the setting's description
--       tooltip = function(tooltip) end,    -- optional: fill the tooltip yourself
--                                           -- (title included) instead of name/version/hints
--       liveTooltip = true,                 -- optional: rebuild it 4 times a second while hovered
--       tooltipKey = function() end,        -- optional: rebuild only when this value changes
--   })
--
-- Every Baz addon's button works the same way: left-click opens its
-- settings, right-click does its one quick action, middle-click its second.
-- The tooltip says so in the same words everywhere ("Left-click for
-- settings", "Right-click to ...", "Middle-click to ...").
--
--   launcher:Click(button)                  -- what a click on the button does
--   launcher:Hints()                        -- the click lines, in order
--   launcher:GetButton()                    -- the button, made if needed
--   launcher:RefreshTooltip()               -- rebuild the tooltip now, if it's showing
--   launcher:AddToSettings(spec)            -- the "Settings launcher" choice
--   launcher:Initialize()                   -- once saved variables are loaded
--   private.BazLauncher.Ring(frame, size)   -- the button's round frame, for
--                                           -- anything else round
local _, private = ...
private.BazLauncher = {}

local BUTTON_SIZE = 31
local RADIUS_OFFSET = 10
local DEFAULT_ANGLE = 215

-- The minimap button's round frame: a dark disc, a round picture and the
-- game's gold tracking border, sized for a button of `size` (31, the
-- minimap button's own, by default) and centered on `parent`. Anything
-- round that should look like a minimap button can wear it.
-- Returns { bg, icon, border }; put the picture in icon.
function private.BazLauncher.Ring(parent, size)
    local scale = (size or BUTTON_SIZE) / BUTTON_SIZE
    local ring = {}
    ring.bg = parent:CreateTexture(nil, "BACKGROUND")
    ring.bg:SetSize(24 * scale, 24 * scale)
    ring.bg:SetPoint("CENTER")
    ring.bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    ring.bg:SetVertexColor(0.1, 0.1, 0.15, 0.8)
    ring.icon = parent:CreateTexture(nil, "ARTWORK")
    ring.icon:SetSize(20 * scale, 20 * scale)
    ring.icon:SetPoint("CENTER")
    ring.icon:SetMask("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
    -- The border's ring sits in the top-left of its art, so it's placed
    -- from the button's top-left corner.
    local half = (size or BUTTON_SIZE) / 2
    ring.border = parent:CreateTexture(nil, "OVERLAY")
    ring.border:SetSize(50 * scale, 50 * scale)
    ring.border:SetPoint("TOPLEFT", parent, "CENTER", -half, half)
    ring.border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    return ring
end

-- The round minimap button.
local function CreateButton(launcher)
    local options = launcher.options
    local btn = CreateFrame("Button", options.name .. "MinimapButton", Minimap)
    btn:SetSize(BUTTON_SIZE, BUTTON_SIZE)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)
    btn:SetClampedToScreen(true)

    btn.Icon = private.BazLauncher.Ring(btn).icon
    btn.Icon:SetTexture(options.icon)

    local highlight = btn:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetSize(BUTTON_SIZE, BUTTON_SIZE)
    highlight:SetPoint("CENTER")
    highlight:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    highlight:SetBlendMode("ADD")

    btn:RegisterForClicks("LeftButtonUp", "MiddleButtonUp", "RightButtonUp")
    btn:SetScript("OnClick", function(self, which)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        if launcher.ticker then launcher.ticker:Hide() end
        launcher:Click(which)
    end)

    -- Tooltip: opens towards the middle of the screen. An addon can fill it
    -- itself (options.tooltip) and keep it live while hovered.
    local ticker = CreateFrame("Frame", nil, btn)
    ticker:Hide()
    launcher.ticker = ticker
    local sinceTick, lastKey = 0, nil
    ticker:SetScript("OnUpdate", function(_, delta)
        if not GameTooltip:IsOwned(btn) then ticker:Hide() return end
        sinceTick = sinceTick + delta
        if sinceTick < 0.25 then return end
        sinceTick = 0
        local key = options.tooltipKey and options.tooltipKey()
        if not options.tooltipKey or key ~= lastKey then launcher:RefreshTooltip() end
    end)
    btn:SetScript("OnEnter", function(self)
        local x = self:GetCenter()
        GameTooltip:SetOwner(self, x and x > UIParent:GetWidth() / 2 and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
        launcher:FillTooltip()
        sinceTick = 0
        if options.liveTooltip or options.tooltipKey then ticker:Show() end
    end)
    btn:SetScript("OnLeave", function(self)
        ticker:Hide()
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    btn:SetScript("OnHide", function(self)
        ticker:Hide()
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    -- Rebuilds the tooltip if this button still owns it.
    function launcher:RefreshTooltip()
        if GameTooltip:IsOwned(btn) then self:FillTooltip() end
    end
    function launcher:FillTooltip()
        lastKey = options.tooltipKey and options.tooltipKey()
        GameTooltip:ClearLines()
        if options.tooltip then
            options.tooltip(GameTooltip)
        else
            GameTooltip:SetText(options.name, 1, 0.82, 0)
            local version = type(options.version) == "function" and options.version() or options.version
            if version then GameTooltip:AddLine("Version " .. tostring(version), 0.8, 0.8, 0.8) end
            GameTooltip:AddLine(" ")
            for _, hint in ipairs(launcher:Hints()) do
                GameTooltip:AddLine(hint, 0.5, 0.5, 0.5)
            end
        end
        GameTooltip:AddLine("Drag to move around the minimap", 0.5, 0.5, 0.5)
        GameTooltip:Show()
    end

    btn:SetMovable(true)
    btn:RegisterForDrag("LeftButton")
    btn:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            local angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
            launcher:PlaceButton(angle)
            options.store().minimapAngle = angle
        end)
    end)
    btn:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    return btn
end

function private.BazLauncher:Create(options)
    local launcher = { options = options }
    function launcher:RefreshTooltip() end -- replaced once the button exists
    -- Left-click (or any click without an action) opens the settings.
    function launcher:Click(which)
        local o = self.options
        local action = (which == "RightButton" and o.rightClick) or (which == "MiddleButton" and o.middleClick)
        if action then action[2]() elseif o.settings then o.settings() end
    end
    function launcher:Hints()
        local o = self.options
        local hints = { "Left-click for settings" }
        if o.rightClick then hints[#hints + 1] = "Right-click to " .. o.rightClick[1] end
        if o.middleClick then hints[#hints + 1] = "Middle-click to " .. o.middleClick[1] end
        return hints
    end
    function launcher:PlaceButton(angle)
        local btn = self.button
        if not btn then return end
        local radius = Minimap:GetWidth() / 2 + RADIUS_OFFSET
        local rad = math.rad(angle)
        btn:ClearAllPoints()
        btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(rad) * radius, math.sin(rad) * radius)
    end
    function launcher:GetButton()
        if not self.button and Minimap then
            self.button = CreateButton(self)
            self.button:Hide()
            local store = options.store()
            self:PlaceButton(store and store.minimapAngle or options.defaultAngle or DEFAULT_ANGLE)
        end
        return self.button
    end
    function launcher:ShowButton()
        local btn = self:GetButton()
        if not btn then return end
        self:PlaceButton(options.store().minimapAngle or options.defaultAngle or DEFAULT_ANGLE)
        btn:Show()
    end
    function launcher:HideButton()
        if self.button then self.button:Hide() end
    end
    launcher.values = { minimap = "Minimap button", compartment = "Addon compartment menu", off = "Off" }
    launcher.description = options.description or "Choose where to open this addon's settings. If the compartment menu is unavailable, its option uses the minimap button. Slash commands always work."
    function launcher:GetMode()
        local db = options.store()
        if self.values[db.launcherMode] then return db.launcherMode end
        return db.minimap and db.minimap.hide and "off" or "minimap"
    end
    function launcher:RemoveCompartment()
        local compartment = self.compartment
        if not compartment then return end
        -- Blizzard exposes RegisterAddon but no unregister operation.
        -- Remove only our exact registration, retaining every other entry.
        for index = #compartment.registeredAddons, 1, -1 do
            if compartment.registeredAddons[index] == self.entry then
                table.remove(compartment.registeredAddons, index)
            end
        end
        self.compartment = nil
        compartment:UpdateDisplay()
        if compartment.GenerateMenu then compartment:GenerateMenu() end
    end
    function launcher:Apply()
        local mode = self:GetMode()
        local compartment = _G.AddonCompartmentFrame
        local available = compartment and compartment.RegisterAddon and compartment.UpdateDisplay
            and type(compartment.registeredAddons) == "table"
        if self.compartment and (mode ~= "compartment" or self.compartment ~= compartment) then
            self:RemoveCompartment()
        end
        if mode == "compartment" and available and not self.compartment then
            self.entry = self.entry or { text = options.name, icon = tostring(options.icon),
                func = function(_, input)
                    if launcher:GetMode() == "compartment" then
                        launcher:Click(type(input) == "table" and input.buttonName or "LeftButton")
                    end
                end }
            self.compartment = compartment
            compartment:RegisterAddon(self.entry)
            if compartment.GenerateMenu then compartment:GenerateMenu() end
        end
        local showButton = mode == "minimap" or (mode == "compartment" and not available)
        local db = options.store()
        db.minimap = type(db.minimap) == "table" and db.minimap or {}
        db.minimap.hide = not showButton
        if showButton then self:ShowButton() else self:HideButton() end
    end
    function launcher:SetMode(mode)
        if not self.values[mode] then return end
        options.store().launcherMode = mode
        self:Apply()
    end
    function launcher:Initialize()
        if self.events then return end
        -- Preserve the old hide toggle on first upgrade.
        options.store().launcherMode = self:GetMode()
        self.events = CreateFrame("Frame")
        self.events:RegisterEvent("ADDON_LOADED")
        self.events:RegisterEvent("PLAYER_ENTERING_WORLD")
        self.events:SetScript("OnEvent", function() self:Apply() end)
        self:Apply()
    end
    -- Adds the "Settings launcher" choice to a BazSettings spec, in a
    -- "Launcher" section.
    function launcher:AddToSettings(spec, sectionOrder)
        spec.sections.minimap = spec.sections.minimap or { label = "Launcher", order = sectionOrder or 5 }
        table.insert(spec.entries, { key = "launcherMode", label = "Settings launcher",
            section = "minimap", order = 0, type = "select", values = self.values,
            sorting = { "minimap", "compartment", "off" },
            desc = self.description,
            get = function() return launcher:GetMode() end,
            set = function(_, value) launcher:SetMode(value) end,
        })
    end
    return launcher
end
