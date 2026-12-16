-- SPDX-License-Identifier: MIT
---------------------------------------------------------------------------
-- Bars: options pages
--
-- General - what applies to every bar: Blizzard's own bar, button text
--           and tooltips, "same on every bar" values, combat.
--
-- One page, not two. A bar's own settings live in its inspector in BazBars
-- Edit Mode and nowhere else; see the note further down about the page
-- that used to be here.
---------------------------------------------------------------------------

local Bars = BazBars.Bars
local addon = BazBars:GetModule("Bars")
local Options = {}
addon.Options = Options

local MODULE_KEY   = "Bars"
local PAGE_GENERAL = "BazBars-Settings"
local PAGE_ADVANCED = "BazBars-Advanced"

local function Profile()
    return addon.db and addon.db.profile
end

local function Refresh(page)
    if BazBars.RefreshOptions then BazBars:RefreshOptions(page) end
end

---------------------------------------------------------------------------
-- "Same on every bar"
--
-- An override forces one value onto every bar; each bar's own setting
-- is grayed out while it is on and comes back when it is turned off.
-- The bar helpers (SetScale, Resize, SetBarAlpha) save whatever value
-- they apply, so applying an override runs them with the bar's own
-- values snapshotted and restored around the call.
---------------------------------------------------------------------------

local OVERRIDES = {
    { key = "scale",       label = "Same icon size on every bar",    valueLabel = "Icon size",
      type = "range", default = 1, min = Bars.MIN_SCALE, max = Bars.MAX_SCALE, step = 0.05, isPercent = true },
    { key = "spacing",     label = "Same icon padding on every bar", valueLabel = "Icon padding",
      type = "range", default = Bars.DEFAULT_SPACING, min = 0, max = 20, step = 1 },
    { key = "alpha",       label = "Same opacity on every bar",      valueLabel = "Bar opacity",
      type = "range", default = 1, min = 0, max = 1, step = 0.05, isPercent = true },
    { key = "showSlotArt", label = "Same slot art on every bar",     valueLabel = "Show slot art",
      type = "toggle", default = true },
}
-- Offered as overrides in older builds; per bar only now.
local DROPPED_OVERRIDES = { "alwaysShowButtons", "mouseoverFade", "clickThrough" }

local function Overrides()
    local p = Profile()
    if not p then return {} end
    p.globalOverrides = p.globalOverrides or {}
    return p.globalOverrides
end

local function Override(key)
    local o = Overrides()
    o[key] = o[key] or { enabled = false }
    return o[key]
end

-- Runs fn with the bar helpers free to write, then puts the bar's own
-- scale / spacing / alpha back so an override never overwrites them.
local function KeepingOwnValues(frame, bd, fn)
    local own = { scale = bd.scale, spacing = bd.spacing, alpha = bd.alpha }
    fn()
    for k, v in pairs(own) do bd[k] = v end
    if frame.barData and frame.barData ~= bd then
        for k, v in pairs(own) do frame.barData[k] = v end
    end
end

local function ApplyBarLook(frame, bd)
    KeepingOwnValues(frame, bd, function()
        addon.Bar:SetScale(frame, Bars.GetBarSetting(bd, "scale") or 1)
        addon.Bar:Resize(frame, bd.rows, bd.cols, Bars.GetBarSetting(bd, "spacing") or Bars.DEFAULT_SPACING)
        addon.Bar:SetBarAlpha(frame, Bars.GetBarSetting(bd, "alpha") or 1)
    end)
    addon.Bar:UpdateSlotArt(frame)
end

local function ApplyToAllBars()
    local p = Profile()
    if not p then return end
    for id, bd in pairs(p.bars or {}) do
        local frame = addon.Bar:Get(id)
        if frame and type(bd) == "table" then ApplyBarLook(frame, bd) end
    end
end

---------------------------------------------------------------------------
-- General
---------------------------------------------------------------------------

local function GetGeneralOptionsTable(advanced)
    local p = Profile() or {}
    local args = {
        blizzardHeader = { order = 10, type = "header", name = "Blizzard UI" },
        hideAllBlizzardActionBars = {
            hidden = true,
            order = 10.5, type = "toggle", name = "Hide all Blizzard action bars",
            desc = "Hides the main action bar and additional action bars (2-8). Their keybindings remain active. In combat, changes wait until combat ends. Stance, pet and vehicle bars are separate.",
            get = function() return p.hideAllBlizzardActionBars == true end,
            set = function(_, val)
                p.hideAllBlizzardActionBars = val
                if addon.ApplyDefaultBarVisibility then addon:ApplyDefaultBarVisibility() end
                Refresh(PAGE_GENERAL)
            end,
        },
        hideDefaultActionBar = {
            hidden = true,
            order = 11, type = "toggle", name = "Hide Blizzard's main action bar",
            desc = "Keys 1 to 12 still work; only the bar is hidden. In combat the change waits until combat ends.",
            get = function() return p.hideDefaultActionBar == true end,
            set = function(_, val)
                p.hideDefaultActionBar = val
                if addon.ApplyDefaultBarVisibility then addon:ApplyDefaultBarVisibility() end
                Refresh(PAGE_GENERAL)
            end,
            disabled = function() return p.hideAllBlizzardActionBars == true end,
        },
        hideDefaultActionBarArt = {
            order = 12, type = "toggle", name = "Hide main bar artwork",
            desc = "Keeps Blizzard's buttons and drops the gryphons and frame around them.",
            get = function() return p.hideDefaultActionBarArt == true end,
            set = function(_, val)
                p.hideDefaultActionBarArt = val
                if addon.ApplyDefaultBarVisibility then addon:ApplyDefaultBarVisibility() end
            end,
            disabled = function() return p.hideAllBlizzardActionBars == true or p.hideDefaultActionBar == true end,
        },
        stockXP = {
            order = 14, type = "toggle", name = "Show Blizzard's experience bar",
            desc = "Show the stock XP bar when it is not managed by Bars. A managed XP bar temporarily returns to Blizzard in Blizzard's Edit Mode.",
            disabled = function()
                local xp = BazBars:GetModule("XPBar")
                return xp and xp:GetSetting("enabled") ~= false or false
            end,
            hidden = function() return BazBars:GetModule("XPBar") ~= nil end,
            get = function() return p.stockXP == true end,
            set = function(_, val)
                p.stockXP = val and true or false
                if addon.ApplyStatusBarVisibility then addon:ApplyStatusBarVisibility() end
            end,
        },
        stockRep = {
            order = 15, type = "toggle", name = "Show Blizzard's reputation bar",
            desc = "Keep Blizzard's watched-reputation bar visible.",
            get = function() return p.stockRep == true end,
            set = function(_, val)
                p.stockRep = val and true or false
                if addon.ApplyStatusBarVisibility then addon:ApplyStatusBarVisibility() end
            end,
        },
        hideStanceBar = {
            order = 13, type = "toggle", name = "Hide Blizzard's stance bar",
            desc = "Hide the stock stance and shapeshift buttons. You can place those abilities on an action bar yourself, or use automatic placement under Advanced.",
            get = function() return p.hideStanceBar ~= false end,
            set = function(_, val)
                p.hideStanceBar = val
                if addon.ApplyDefaultBarVisibility then addon:ApplyDefaultBarVisibility() end
            end,
        },

        hideBagBar = {
            hidden = function() return BazBars:GetModule("BagBar") ~= nil end,
            order = 16, type = "toggle", name = "Hide Blizzard's bag bar",
            desc = "Hides the backpack and bag slot buttons. Bag keybindings still work. In combat, changes wait until combat ends.",
            get = function() return p.hideBagBar == true end,
            set = function(_, val)
                p.hideBagBar = val
                addon:ApplyDefaultBarVisibility()
            end,
        },
        hideMicroMenu = {
            hidden = function() return BazBars:GetModule("MicroMenu") ~= nil end,
            order = 17, type = "toggle", name = "Hide Blizzard's micro menu",
            desc = "Hides the menu buttons for Character, Spellbook and other game panels. Their keybindings still work. In combat, changes wait until combat ends.",
            get = function() return p.hideMicroMenu == true end,
            set = function(_, val)
                p.hideMicroMenu = val
                addon:ApplyDefaultBarVisibility()
            end,
        },

        buttonsHeader = { order = 20, type = "header", name = "Action buttons" },
        fullRangeColor = {
            order = 21, type = "toggle", name = "Tint the whole button when out of range",
            desc = "Off tints only the keybind text.",
            get = function() return p.fullRangeColor ~= false end,
            set = function(_, val) p.fullRangeColor = val end,
        },
        showKeybindText = {
            order = 22, type = "toggle", name = "Show keybind text",
            get = function() return p.showKeybindText ~= false end,
            set = function(_, val)
                p.showKeybindText = val
                for _, frame in pairs(addon.Bar:GetAll()) do
                    for _, row in pairs(frame.buttons) do
                        for _, btn in pairs(row) do
                            if btn.HotKey then
                                btn.HotKey:SetShown(val and btn.HotKey:GetText() ~= "")
                            end
                        end
                    end
                end
            end,
        },
        showMacroNames = {
            order = 23, type = "toggle", name = "Show macro names on new bars",
            desc = "Default for newly created action bars. Existing bars keep their own Show Macro Names setting under Behavior.",
            get = function() return p.showMacroNames ~= false end,
            set = function(_, val)
                for _, data in pairs(p.bars or {}) do
                    if data.showMacroNames == nil then data.showMacroNames = p.showMacroNames ~= false end
                end
                p.showMacroNames = val
            end,
        },
        dragRequiresShift = {
            order = 23.5, type = "toggle", name = "Drag buttons only while Shift is held",
            desc = "A plain drag does nothing, so a slip can't pull an ability off a bar. Dropping onto a bar still works.",
            get = function() return p.dragRequiresShift == true end,
            set = function(_, val) p.dragRequiresShift = val end,
        },
        dropCreatesBar = {
            order = 23.6, type = "toggle", name = "Drop on the world to make a bar",
            desc = "Drag an ability out of the spellbook and let go anywhere: "
                .. "a bar appears there holding it, or it joins a bar you "
                .. "dropped it beside. Pulling something off a bar and "
                .. "dropping it still just clears the slot.",
            get = function() return p.dropCreatesBar ~= false end,
            set = function(_, val) p.dropCreatesBar = val end,
        },
        rightClickSelfCast = {
            order = 23.7, type = "toggle", name = "Right-click to cast on yourself",
            desc = "Right-click a spell or item on any bar to use it on yourself. "
                .. "Left-click works as usual. Flyouts keep their right-click menu. "
                .. "When this is off, each bar can still turn it on for itself. "
                .. "In combat the change waits until combat ends.",
            get = function() return p.rightClickSelfCast == true end,
            set = function(_, val)
                p.rightClickSelfCast = val and true or false
                addon.Button:ApplySelfCastAll()
                if InCombatLockdown() then
                    addon:Print("Right-click self-cast will change when combat ends.")
                end
            end,
        },
        showTooltips = {
            order = 24, type = "toggle", name = "Show tooltips",
            get = function() return p.showTooltips ~= false end,
            set = function(_, val)
                p.showTooltips = val
                Refresh(PAGE_GENERAL)
            end,
        },
        tooltipAnchor = {
            order = 25, type = "select", name = "Tooltip position",
            values = { default = "Bottom right of the screen", button = "Next to the button" },
            sorting = { "default", "button" },
            get = function() return p.tooltipAnchor or "default" end,
            set = function(_, val) p.tooltipAnchor = val end,
            disabled = function() return p.showTooltips == false end,
        },

        allBarsHeader = { order = 30, type = "header", name = "All action bars" },
        allBarsDesc = {
            order = 31, type = "description",
            name = "Apply one appearance setting to every action bar. XP, micro menu and bag bars keep their own appearance settings.",
        },

        abilitiesHeader = { order = 44, type = "header", name = "Abilities" },
        autoFill = {
            order = 45, type = "toggle", name = "Put a new character's abilities on the bars",
            desc = "On its first login: forms and stances on the first side bar, everything else on the main bar.",
            get = function() return p.autoFill ~= false end,
            set = function(_, val) p.autoFill = val end,
        },
        autoPlaceNew = {
            order = 46, type = "toggle", name = "Add newly learned spells to the first empty slot",
            get = function() return p.autoPlaceNew ~= false end,
            set = function(_, val) p.autoPlaceNew = val end,
        },
        fillNow = {
            order = 47, type = "execute", name = "Fill empty slots",
            desc = "Place abilities you know that are not already on your BazBars bars into empty slots.",
            func = function()
                if InCombatLockdown() then
                    addon:Print("Wait until combat ends to fill the bars.")
                    return
                end
                local n = addon.AutoFill and addon.AutoFill:Fill() or 0
                addon:Print(n > 0 and ("Placed %d abilities."):format(n) or "Everything you know is already on a bar, or there are no empty slots.")
            end,
        },

        combatHeader = { order = 50, type = "header", name = "Game-wide cast timing" },
        combatDesc = {
            order = 51, type = "description",
            name = "BazBars buttons follow the game's cast-on-key-down setting. Changing it also affects Blizzard's bars.",
        },
        castOnKeyDown = {
            order = 52, type = "toggle", name = "Cast on key down",
            desc = "Enabled: activate on press. Disabled: activate on release. With this enabled, hold Shift while dragging buttons to avoid casting before the drag starts.",
            get = function() return GetCVarBool("ActionButtonUseKeyDown") end,
            set = function(_, val) SetCVar("ActionButtonUseKeyDown", val and "1" or "0") end,
        },
    }

    args.blizzardActionBars = { order = 10.5, type = "select", name = "Blizzard action bars",
        values = { show = "Show all", main = "Hide main bar", all = "Hide all action bars" },
        get = function() return p.hideAllBlizzardActionBars and "all" or (p.hideDefaultActionBar and "main" or "show") end,
        set = function(_, value)
            p.hideAllBlizzardActionBars, p.hideDefaultActionBar = value == "all", value == "main"
            addon:ApplyDefaultBarVisibility(); Refresh(PAGE_GENERAL)
        end }
    if BazBars.IsStandaloneBars then
        args.addonHeader = { order = 1, type = "header", name = "Bars" }
        args.edit = { order = 2, type = "execute", name = "Edit bars", func = function() BazBars:ToggleEditMode() end }
        args.minimap = { order = 3, type = "select", name = "Settings launcher",
            values = BazBars.launcher.values, desc = BazBars.launcher.description,
            get = function() return BazBars.launcher:GetMode() end,
            set = function(_, value) BazBars.launcher:SetMode(value) end }
        args.snapBars = { order = 4, type = "toggle", name = "Snap bars together",
            desc = "Attach bars at their edges in Bars Edit Mode. Hold Alt while dragging to bypass docking.",
            get = function() return BazBarsStandaloneDB.snapping ~= false end,
            set = function(_, value) BazBarsStandaloneDB.snapping = value end }
        args.fontFace = { order = 5, type = "select", name = "Interface font",
            desc = "Font for Bars text. Place Custom.ttf in the addon's Fonts folder and restart WoW to offer your own font.",
            values = function() return BazBars.Skin.Theme.FontChoices() end,
            sorting = function() return BazBars.Skin.Theme.FontOrder() end,
            get = function() return BazBarsStandaloneDB.fontFace or (BazBarsStandaloneDB.useFont == false and "game") or "baz" end,
            set = function(_, value)
                BazBarsStandaloneDB.fontFace = value
                BazBars.Skin.Theme.RefreshFontObjects()
                BazBars:PromptReload("Reload to apply the font to all text already on screen.")
            end }
    end

    for i, def in ipairs(OVERRIDES) do
        local key = def.key
        args["same_" .. key] = {
            order = 31 + i * 2, type = "toggle", name = def.label,
            get = function() return Override(key).enabled == true end,
            set = function(_, val)
                local o = Override(key)
                o.enabled = val
                if o.value == nil then o.value = def.default end
                ApplyToAllBars()
                Refresh(PAGE_GENERAL)
                Refresh(PAGE_GENERAL)
            end,
        }
        local value = {
            order = 32 + i * 2, type = def.type, name = def.valueLabel,
            min = def.min, max = def.max, step = def.step, isPercent = def.isPercent,
            hidden = function() return Override(key).enabled ~= true end,
            set = function(_, val)
                Override(key).value = val
                ApplyToAllBars()
            end,
        }
        if def.type == "toggle" then
            value.get = function()
                local v = Override(key).value
                if v == nil then return def.default end
                return v ~= false
            end
        else
            value.get = function()
                local v = Override(key).value
                if v == nil then return def.default end
                return v
            end
        end
        args["value_" .. key] = value
    end

    local advancedKeys = { abilitiesHeader = true, autoFill = true, autoPlaceNew = true, fillNow = true,
        combatHeader = true, combatDesc = true, castOnKeyDown = true }
    if advanced then
        local selected = {}
        for key in pairs(advancedKeys) do selected[key] = args[key] end
        args = selected
    else
        for key in pairs(advancedKeys) do args[key] = nil end
    end
    return { name = advanced and "Advanced" or "General", type = "group", args = args }
end

---------------------------------------------------------------------------
-- There is no Bar Options page.
--
-- There was, and it said the same things as the bar's own inspector in
-- BazBars Edit Mode: two forms over one set of values, either of which
-- could be the one you had open when you changed the other. A setting
-- with two homes has no home.
--
-- The inspector won because it is the one you reach by clicking the bar
-- you mean, with that bar in front of you while you change it - and it
-- was already the only place for the things that never fitted a form,
-- like nudging a bar a pixel or reading its keybinds.
--
-- Nothing was lost with the page. Every setting on it is in the
-- inspector; New bar is on Edit Mode's own add menu; Duplicate and
-- Delete are in the bar's context menu, with the same confirmation.
--
-- What remains here is the General page: the global defaults and the
-- overrides that make one value apply to every bar, which are about the
-- bars together rather than about one of them.
---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- Registration
---------------------------------------------------------------------------

function Options:Setup()
    local o = Profile() and Profile().globalOverrides
    if o then
        for _, key in ipairs(DROPPED_OVERRIDES) do o[key] = nil end
    end

    -- The module entry itself never renders: its pages are tabs.
    BazBars:RegisterOptionsTable(MODULE_KEY, function()
        return { name = "Bars", type = "group", args = {} }
    end)
    BazBars:AddToSettings(MODULE_KEY, "Bars")

    BazBars:RegisterOptionsTable(PAGE_GENERAL, GetGeneralOptionsTable)
    BazBars:AddToSettings(PAGE_GENERAL, "General", MODULE_KEY)
    BazBars:RegisterOptionsTable(PAGE_ADVANCED, function() return GetGeneralOptionsTable(true) end)
    BazBars:AddToSettings(PAGE_ADVANCED, "Advanced", MODULE_KEY, 90)

end

-- Called after a bar is created, duplicated or deleted. The General page
-- counts bars in a couple of places, so it is redrawn if it is up.
function Options:Refresh()
    Refresh(PAGE_GENERAL)
end

function Options:Open()
    BazBars:OpenOptionsPanel(BazBars.IsStandaloneBars and "BazBars" or MODULE_KEY)
end
