-- SPDX-License-Identifier: GPL-2.0-or-later
-- Standalone entry point. All implementation files are extracted from BazUI.
-- This file runs before saved variables are loaded; defer all database access.
BazBars = BazBars or {}
BazBars.IsStandaloneBars = true

local function FirstInstallProfile()
    -- Offsets use each bar's own UI scale. Anchor to screen edges so the
    -- main bars stay centered and the utility controls follow the top edge.
    return {
        Bars = {
            hideAllBlizzardActionBars = true, hideDefaultActionBarArt = true, hideBagBar = true,
            bars = {
                { id = 1, rows = 2, cols = 6, scale = 0.8, spacing = 2, buttons = {},
                  pos = { point = "CENTER", relPoint = "BOTTOM", x = 0, y = 375 } },
                { id = 2, customName = "Main", rows = 1, cols = 16, scale = 1, spacing = 2, buttons = {},
                  background = true, backgroundChamfer = true, showSlotArt = true, showMacroNames = false,
                  endcaps = "off", endcapsOffset = -27, endcapsYOffset = 8, endcapsScale = 1.35,
                  pos = { point = "CENTER", relPoint = "BOTTOM", x = 0, y = 60 } },
                { id = 3, rows = 1, cols = 1, scale = 1, spacing = 2, buttons = {},
                  mouseoverFade = true, mouseoverAlpha = 0,
                  pos = { point = "CENTER", relPoint = "TOPLEFT", x = 24, y = -12 } },
            },
        },
        XPBar = {
            enabled = true, width = 470, height = 8, chamfered = true, textMode = "hover",
            dock = { host = "bar:2", edge = "BOTTOM", gap = 2, matchWidth = true },
            position = { point = "CENTER", relPoint = "CENTER", x = 0, y = 24 },
        },
        MicroMenu = {
            enabled = true, hideBlizzard = true, skin = false, buttonSize = 30, spacing = 6,
            mouseoverFade = true, mouseoverAlpha = 0,
            position = { point = "CENTER", relPoint = "TOP", x = 0, y = -22.375 },
        },
    }
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, _, name)
    if name ~= "BazBars" then return end
    self:UnregisterEvent("ADDON_LOADED")
    -- Keep legacy data intact. Migrate only the known bars-profile shape;
    -- unknown formats remain available in BazBarsDB for manual recovery.
    if type(BazBarsStandaloneDB) == "table" and next(BazBarsStandaloneDB) then return end
    local legacy = BazBarsDB
    if not legacy or (type(legacy) == "table" and not next(legacy)) then
        BazBarsStandaloneDB = { profiles = { BazBars = FirstInstallProfile() }, launcherMode = "compartment" }
        return
    end
    if type(legacy) ~= "table" or type(legacy.profiles) ~= "table" then return end
    local migrated = { profiles = {}, assignments = {}, migration = { source = "BazBarsDB", version = 1 } }
    for profileName, profile in pairs(legacy.profiles) do
        if type(profileName) == "string" and type(profile) == "table" then
            local section = profile.Bars or profile.BazBars or profile
            if type(section) == "table" and type(section.bars) == "table" then
                migrated.profiles[profileName] = { Bars = CopyTable(section) }
            end
        end
    end
    if not next(migrated.profiles) then return end
    if type(legacy.profileKeys) == "table" then
        for character, profileName in pairs(legacy.profileKeys) do
            if migrated.profiles[profileName] then migrated.assignments[character] = profileName end
        end
    end
    if migrated.profiles[legacy.activeProfile] then migrated.activeProfile = legacy.activeProfile end
    if migrated.profiles[legacy.defaultProfile] then migrated.defaultProfile = legacy.defaultProfile end
    BazBarsStandaloneDB = migrated
end)
