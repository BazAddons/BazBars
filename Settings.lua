-- SPDX-License-Identifier: GPL-2.0-or-later
-- Standalone product wiring; the bar implementation comes entirely from BazUI.
local bars = BazBars:GetModule("Bars")
bars.config.title = "BazBars"
bars.config.commands.edit = {
    desc = "Move and configure bars in Edit Mode",
    handler = function() BazBars:ToggleEditMode() end,
}
bars.config.commands.profiles = {
    desc = "Open profiles",
    handler = function() BazBars:OpenOptionsPanel("BazBars") end,
}
bars.config.commands.errors = {
    desc = "Inspect saved Lua errors",
    handler = function(args) BazBars.DevErrors:Command(args) end,
}
BazBars:QueueForLogin(function()
    BazBars:RegisterOptionsTable("BazBars", { name = "BazBars", type = "group", args = {} })
    BazBars:AddToSettings("BazBars", "BazBars")
    BazBars:RegisterOptionsTable("BazBars-Profiles", function() return BazBars:GetProfileOptionsTable() end)
    BazBars:AddToSettings("BazBars-Profiles", "Profiles", "BazBars")
    if C_AddOns.IsAddOnLoaded("BazUI") then
        BazBars:Print("BazUI is also loaded. Disable its Bars and Micro Menu modules so BazBars owns those buttons and /bb.")
    end
    if type(BazBarsDB) == "table" and next(BazBarsDB)
        and not BazBarsStandaloneDB.migration and not BazBarsStandaloneDB.legacyNoticeShown then
        BazBars:Print("Legacy settings were retained in BazBarsDB. This preview could not automatically migrate their format; keep your saved-variable backup.")
        BazBarsStandaloneDB.legacyNoticeShown = true
    end
end)
