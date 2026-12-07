-- SPDX-License-Identifier: GPL-2.0-or-later
local _, private = ...
local host = BazBars
host.launcher = private.BazLauncher:Create({
    name = "BazBars", icon = 5213776,
    store = function() return BazBarsStandaloneDB end,
    show = function() host:RegisterMinimapEntry(); host:ShowMinimapButton() end,
    hide = function() host:HideMinimapButton() end,
    click = function(button)
        if button == "MiddleButton" then host:ToggleEditMode()
        elseif button == "RightButton" then
            local bars = host:GetModule("Bars")
            if not InCombatLockdown() and bars then bars:CreateNewBar() end
        else host:OpenOptionsPanel("BazBars") end
    end,
})
host:QueueForLogin(function() host.launcher:Initialize() end)
