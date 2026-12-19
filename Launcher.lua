-- SPDX-License-Identifier: MIT
---------------------------------------------------------------------------
-- BazBars: where its settings open from (BazLib's launcher): a minimap
-- button, the addon compartment menu, or off.
---------------------------------------------------------------------------
local _, private = ...
local host = BazBars
host.launcher = private.BazLauncher:Create({
    name = "BazBars", icon = 5213776,
    version = function() return host.VERSION end,
    store = function() return BazBarsStandaloneDB end,
    settings = function() host:OpenOptionsPanel("BazBars") end,
    rightClick = { "create a bar", function()
        local bars = host:GetModule("Bars")
        if not InCombatLockdown() and bars then bars:CreateNewBar() end
    end },
    middleClick = { "open BazBars Edit Mode", function() host:ToggleEditMode() end },
    defaultAngle = 225,
})
host:QueueForLogin(function()
    -- Older AceDB installs saved the button inside the active profile.
    -- Read the original, before the module's own hide=false default was filled.
    local db, old = BazBarsStandaloneDB, BazBarsDB
    if db.launcherMode == nil and db.minimap == nil and db.minimapAngle == nil
        and type(db.migration) == "table" and db.migration.source == "BazBarsDB" and type(old) == "table" then
        -- The standalone fallback may already be named BazBars when the
        -- saved profile is still called Default. Leave profile selection alone.
        local profiles = old.profiles
        local profile = type(profiles) == "table" and (profiles[db.activeProfile]
            or profiles[old.activeProfile] or profiles[old.defaultProfile] or profiles.Default)
        local bars = type(profile) == "table" and (profile.Bars or profile.BazBars or profile)
        local map = old.minimap or (type(bars) == "table" and bars.minimap)
        if type(map) == "table" then db.minimap = { hide = map.hide, minimapPos = map.minimapPos } end
        db.launcherMode, db.minimapAngle = old.launcherMode, old.minimapAngle
    end
    host.launcher:Initialize()
end)
