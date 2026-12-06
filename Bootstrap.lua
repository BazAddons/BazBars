-- SPDX-License-Identifier: GPL-2.0-or-later
-- Standalone entry point. All implementation files are extracted from BazUI.
-- This file runs before saved variables are loaded; defer all database access.
BazBars = BazBars or {}
BazBars.IsStandaloneBars = true
local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, _, name)
    if name ~= "BazBars" then return end
    self:UnregisterEvent("ADDON_LOADED")
    -- Keep legacy data intact. Migrate only the known bars-profile shape;
    -- unknown formats remain available in BazBarsDB for manual recovery.
    if type(BazBarsStandaloneDB) == "table" and next(BazBarsStandaloneDB) then return end
    local legacy = BazBarsDB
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
