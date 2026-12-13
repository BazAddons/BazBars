-- SPDX-License-Identifier: GPL-2.0-or-later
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
    click = function(button)
        if button == "MiddleButton" then host:ToggleEditMode()
        elseif button == "RightButton" then
            local bars = host:GetModule("Bars")
            if not InCombatLockdown() and bars then bars:CreateNewBar() end
        else host:OpenOptionsPanel("BazBars") end
    end,
    hints = { "Left-click for settings", "Right-click to create a bar", "Middle-click for BazBars Edit Mode" },
    defaultAngle = 225,
})
host:QueueForLogin(function() host.launcher:Initialize() end)
