-- SPDX-License-Identifier: GPL-2.0-or-later
-- Shared editor and panel behavior for managed utility bars.
function BazBars:GetBarMode(module, hideKey)
    if self:GetModule("Bars"):GetSetting(hideKey) == true then return "hidden" end
    return module:GetSetting("enabled") ~= false and "bazbars" or "blizzard"
end
function BazBars:SetBarMode(module, hideKey, value)
    module:SetSetting("enabled", value ~= "blizzard")
    local bars = self:GetModule("Bars")
    bars:SetSetting(hideKey, value == "hidden")
    bars:ApplyDefaultBarVisibility()
    if self.RefreshVisibleOptions then self:RefreshVisibleOptions() end
end
function BazBars:BuildBarEditSettings(options, lastSection)
    local result = {}
    for key, option in pairs(options.args) do
        local kind = ({ toggle = "checkbox", range = "slider", select = "dropdown" })[option.type]
        if kind then
            local entry = { key = key, type = kind, label = option.name, desc = option.desc,
                section = option.order >= 30 and (lastSection or "Buttons")
                    or (option.order >= 20 and "Appearance" or "Layout"),
                min = option.min, max = option.max, step = option.step, disabled = option.disabled,
                get = option.get, set = function(value) option.set(nil, value) end, _order = option.order }
            if option.isPercent then entry.format = function(v) return ("%.0f%%"):format(v * 100) end end
            if option.values then
                entry.options = {}
                for value, label in pairs(option.values) do entry.options[#entry.options + 1] = { value = value, label = label } end
                table.sort(entry.options, function(a, b) return a.label < b.label end)
            end
            result[#result + 1] = entry
        end
    end
    table.sort(result, function(a, b) return a._order < b._order end)
    result[#result + 1] = { type = "nudge", section = "Position" }
    return result
end

function BazBars:ApplyBarPanel(frame, wanted, chamfered)
    if wanted then
        if not frame.bazBackground then
            local bg = CreateFrame("Frame", nil, frame)
            bg:SetPoint("TOPLEFT", -6, 6)
            bg:SetPoint("BOTTOMRIGHT", 6, -6)
            bg:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
            frame.bazBackground = bg
        end
        self.Skin.Theme.ApplyDialog(frame.bazBackground, nil, nil, chamfered and 6 or nil)
        frame.bazBackground:Show()
    elseif frame.bazBackground then frame.bazBackground:Hide() end
end
