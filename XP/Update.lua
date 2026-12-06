-- SPDX-License-Identifier: GPL-2.0-or-later
-- Extracted from BazBars Modules/UnitFrames/UnitBars.lua.
local addon = BazBars:GetModule("XPBar")
local SEP = "   •   "
local function Number(n)
    return BreakUpLargeNumbers and BreakUpLargeNumbers(n) or tostring(math.floor(n))
end

local function TextFormat(bar)
    local def = bar.def
    if bar.frame._hovered then
        local hovered = def.hoverFormat
        if hovered and hovered ~= "same" then return hovered end
    end
    return def.textFormat
end

local function Format(mode, current, maximum, name, level)
    if mode == "name" then return name or "" end

    -- Before the health check, because a level is a fact about the unit
    -- rather than about its health, and is worth saying on a bar whose
    -- numbers have not arrived yet.
    if mode == "level" then return level or "" end
    if mode == "nameLevel" then
        if not (level and level ~= "") then return name or "" end
        if not (name and name ~= "") then return level end
        return name .. "  " .. level
    end

    if maximum <= 0 then return "" end
    local percent = math.floor(current / maximum * 100 + 0.5)
    if mode == "percent" then return percent .. "%" end
    if mode == "current" then return Number(current) end
    if mode == "namePercent" then return string.format("%s  %d%%", name or "", percent) end

    -- "Everything" is the experience bar's line applied to a unit: who
    -- it is, the numbers, and the percent. It used to fall through to
    -- current-over-maximum, so a health bar asked for everything showed
    -- the same "82 / 82" as the setting above it.
    if mode == "detailed" then
        local values = string.format("%s / %s", Number(current), Number(maximum))
        if name and name ~= "" then
            return name .. SEP .. values .. SEP .. percent .. "%"
        end
        return values .. SEP .. percent .. "%"
    end

    return string.format("%s / %s", Number(current), Number(maximum))
end

local function UpdateXP(bar)
    local maximum = math.max(0, UnitXPMax("player") or 0)
    local current = math.max(0, math.min(maximum, UnitXP("player") or 0))
    local rested = math.max(0, GetXPExhaustion() or 0)
    local level = UnitLevel("player") or 1

    bar.frame:SetValue(maximum > 0 and current / maximum or 0)
    bar.frame:SetOverlay(maximum > 0 and rested / maximum or 0)
    bar.frame:SetFillColor({ 0.57, 0.16, 0.85, 1 })

    -- At the cap an experience bar has nothing left to say, so unless
    -- asked otherwise it gets out of the way. Hiding it through the dock
    -- means anything under it closes the gap, the same as any other bar
    -- that goes away.
    local atMax = (maximum <= 0)
    BazBars.Dock:SetShown(bar.frame, not (atMax and bar.def.hideAtMax ~= false))

    if atMax then
        bar.frame:SetText("Level " .. level .. "  •  Maximum level")
        return
    end

    -- The full line the old XP bar wore, which said everything at once:
    -- where you are, how far through, and the exact fraction. A tenth of
    -- a percent is worth having here because a level is long.
    local wording = TextFormat(bar)
    if (wording or "detailed") == "detailed" then
        bar.frame:SetText(string.format("Level %d   •   %s / %s XP   •   %.1f%%",
            level, Number(current), Number(maximum), current / maximum * 100))
    else
        bar.frame:SetText(Format(wording, current, maximum, "Level " .. level))
    end
end
addon.UpdateValue = UpdateXP
