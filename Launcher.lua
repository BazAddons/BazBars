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
host:QueueForLogin(function() host.launcher:Initialize() end)
