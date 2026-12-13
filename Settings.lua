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
    handler = function() BazBars:OpenOptionsPanel("BazBars-Profiles") end,
}
bars.config.commands.errors = {
    desc = "Inspect saved Lua errors",
    handler = function(args) BazBars.DevErrors:Command(args) end,
}
BazBars:QueueForLogin(function()
    BazBars:RegisterOptionsTable("BazBars", { name = "BazBars", type = "group", args = {} })
    BazBars:AddToSettings("BazBars", "BazBars")
    BazBars:RegisterOptionsTable("BazBars-General", function()
        -- Reuse the live controls and getters from Bars, with a main General
        -- page for addon-wide preferences. Both locations edit the same data.
        local entry = BazBars._optionsTables["BazBars-Settings"]
        local options = entry and (type(entry.func) == "function" and entry.func() or entry.func)
        local all, args = options and options.args or {}, {}
        for _, key in ipairs({ "addonHeader", "edit", "minimap", "snapBars", "fontFace" }) do args[key] = all[key] end
        args.bars = { order = 20, type = "execute", name = "Bar settings",
            desc = "Open action bars, bag bar, micro menu and XP bar options.",
            func = function() BazBars:OpenOptionsPanel("Bars") end }
        return { name = "General", type = "group", args = args }
    end)
    BazBars:AddToSettings("BazBars-General", "General", "BazBars")
    BazBars:RegisterOptionsTable("BazBars-Profiles", function() return BazBars:GetProfileOptionsTable() end)
    BazBars:AddToSettings("BazBars-Profiles", "Profiles", "BazBars")
    if C_AddOns.IsAddOnLoaded("BazUI") then
        BazBars:Print("Another addon is also running action bars and /bb. Turn off its bars and micro menu and reload so BazBars owns those buttons.")
    end
    if type(BazBarsDB) == "table" and next(BazBarsDB)
        and not BazBarsStandaloneDB.migration and not BazBarsStandaloneDB.legacyNoticeShown then
        BazBars:Print("Legacy settings were retained in BazBarsDB. This preview could not automatically migrate their format; keep your saved-variable backup.")
        BazBarsStandaloneDB.legacyNoticeShown = true
    end
end)
