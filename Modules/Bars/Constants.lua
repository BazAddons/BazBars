-- SPDX-License-Identifier: GPL-2.0-or-later
-- Bars Constants and Defaults

-- Module namespace. Every Bars file starts with `local Bars = BazBars.Bars`.
local Bars = BazBars.Bars or {}
BazBars.Bars = Bars

Bars.ADDON_NAME = "Bars"
Bars.VERSION = BazBars.VERSION

-- Button defaults
Bars.DEFAULT_BUTTON_SIZE = 45
Bars.DEFAULT_SPACING = 2
Bars.DEFAULT_SCALE = 1.0
Bars.DEFAULT_COLS = 6
Bars.DEFAULT_ROWS = 1
Bars.MAX_COLS = 24
Bars.MAX_ROWS = 24
Bars.MIN_SCALE = 0.5
Bars.MAX_SCALE = 2.5

-- Visual
Bars.BAR_BG_COLOR = { r = 0.1, g = 0.1, b = 0.1, a = 0.6 }
Bars.BAR_BORDER_COLOR = { r = 0.3, g = 0.3, b = 0.3, a = 0.8 }
Bars.BAR_BG_UNLOCKED = { r = 0.15, g = 0.15, b = 0.3, a = 0.7 }

---------------------------------------------------------------------------
-- Global Override Helpers
---------------------------------------------------------------------------

-- Read a per-bar setting, respecting global overrides
function Bars.GetBarSetting(barData, key)
    local bbAddon = BazBars:GetModule("Bars")
    if bbAddon and bbAddon.db then
        local overrides = bbAddon.db.profile.globalOverrides
        if overrides then
            local override = overrides[key]
            if override and override.enabled then
                return override.value
            end
        end
    end
    return barData[key]
end

-- Check if a global override is active for a given key
function Bars.IsGlobalOverrideActive(key)
    local bbAddon = BazBars:GetModule("Bars")
    if not bbAddon or not bbAddon.db then return false end
    local overrides = bbAddon.db.profile.globalOverrides
    if not overrides then return false end
    return overrides[key] and overrides[key].enabled or false
end

---------------------------------------------------------------------------
-- Defaults for new bar saved data
---------------------------------------------------------------------------

-- Defaults for new bar saved data
function Bars.DefaultBarData(id)
    local addon = BazBars:GetModule("Bars")
    local showMacroNames = not (addon and addon.db and addon.db.profile.showMacroNames == false)
    return {
        id = id,
        cols = Bars.DEFAULT_COLS,
        rows = Bars.DEFAULT_ROWS,
        spacing = Bars.DEFAULT_SPACING,
        scale = Bars.DEFAULT_SCALE,
        alpha = 1.0,
        locked = false,
        buttons = {},
        pos = nil,
        customName = nil,
        mouseoverFade = false,
        mouseoverAlpha = 0.3,
        rightClickSelfCast = false,
        showMacroNames = showMacroNames,
        endcaps = "off",   -- "off" / "alliance" / "horde"
        -- false: endcaps are sized to a single button row regardless
        -- of how many rows the bar has (Blizzard MainActionBar look).
        -- true: endcaps scale with the full bar height (oversize for
        -- multi-row bars).
        endcapsAutoScale = false,
        -- Endcap size multiplier (applied to fixed-size mode only).
        -- 1.0 = default size; user-adjustable via the slider in the
        -- bar's edit-mode popup.
        endcapsScale = 1.0,
        -- Horizontal adjustment from the original endcap position, in
        -- bar-local pixels. Positive moves both caps outward.
        endcapsOffset = 0,
        -- Shared vertical adjustment for both endcaps; positive moves up.
        endcapsYOffset = 0,
        backgroundChamfer = false,
    }
end

---------------------------------------------------------------------------
-- Endcap atlas tables (Alliance gryphons, Horde wyverns) - same atlases
-- Blizzard's MainActionBar uses for its native endcaps.
---------------------------------------------------------------------------

Bars.ENDCAP_ATLASES = {
    alliance = {
        left  = "UI-HUD-ActionBar-Gryphon-Left",
        right = "UI-HUD-ActionBar-Gryphon-Right",
    },
    horde = {
        left  = "UI-HUD-ActionBar-Wyvern-Left",
        right = "UI-HUD-ActionBar-Wyvern-Right",
    },
}
