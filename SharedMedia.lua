-- SPDX-License-Identifier: GPL-2.0-or-later
-- Discoverable by other addons when any installed addon supplies LSM.
local function RegisterFont()
    local media = LibStub and LibStub("LibSharedMedia-3.0", true)
    if not media then return false end
    media:Register("font", "BazBars DorisPP", "Interface\\AddOns\\BazBars\\Skin\\Assets\\DORISBR.TTF")
    return true
end
if not RegisterFont() then
    local watcher = CreateFrame("Frame")
    watcher:RegisterEvent("ADDON_LOADED")
    watcher:SetScript("OnEvent", function(self)
        if RegisterFont() then self:UnregisterEvent("ADDON_LOADED") end
    end)
end
