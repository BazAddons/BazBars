-- SPDX-License-Identifier: GPL-2.0-or-later
-- Part of BazLib (github.com/BazAddons/BazLib). Edit it there, then run
-- sync.py to copy it into each addon; never edit an addon's copy.
-- Embedded separately by each addon. Buttons reuse BazUI's minimap artwork,
-- dragging and callbacks; this controller chooses where the launcher lives.
local _, private = ...
private.BazLauncher = {}

function private.BazLauncher:Create(options)
    local launcher = { options = options }
    launcher.values = { minimap = "Minimap button", compartment = "Addon compartment menu", off = "Off" }
    launcher.description = "Choose where to open this addon's settings. If the compartment menu is unavailable, its option uses the minimap button. Slash commands always work."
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
                        options.click(type(input) == "table" and input.buttonName or "LeftButton")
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
        if showButton then options.show() else options.hide() end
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
    return launcher
end
