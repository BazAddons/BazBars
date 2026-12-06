-- SPDX-License-Identifier: GPL-2.0-or-later
---------------------------------------------------------------------------
-- BazBars: Core Module
-- Module registry, lifecycle management, module objects
---------------------------------------------------------------------------

BazBars = BazBars or {}
BazBars.addons = {}
BazBars.addonObjects = {}
local ADDON_NAME = ...
BazBars.ADDON_NAME = ADDON_NAME
BazBars.VERSION = C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version") or "?"

-- Which client this is. BazBars runs on two: WoW: Forever, which it is built
-- for, and retail, which is kept working beside it. No Classic flavour is
-- supported, so "not retail" means Forever.
--
-- Told apart by the build's major version - Forever builds are 1.x, retail
-- 12.x - which is what the Codex catalogues already check. WOW_PROJECT_ID
-- would be the usual test, but what Forever reports there has not been
-- measured, and Forever shares retail's codebase.
local CLIENT_MAJOR = tonumber((GetBuildInfo() or ""):match("^(%d+)")) or 0
BazBars.IsRetail = CLIENT_MAJOR >= 10

---------------------------------------------------------------------------
-- When the saved variables are really there
--
-- Not EventUtil.ContinueOnAddOnLoaded. On this client C_AddOns.IsAddOnLoaded
-- already answers true for BazBars while BazBars's own files are still running,
-- so that helper fires its callback at once, during file load - before the
-- client has loaded the saved variables - and everything set up in there is
-- built on a BazBarsStandaloneDB we had just invented.
--
-- PLAYER_LOGIN is the moment, and this is the only place in the addon
-- allowed to decide that the database exists. QueueForVariables(fn) runs fn
-- then, or at once if the moment has passed. A healthy client has the saved
-- variables at ADDON_LOADED already, so waiting costs nothing, and no module
-- reads a setting before login anyway.
---------------------------------------------------------------------------

local variablesReady = false
local variablesQueue = {}

function BazBars:QueueForVariables(fn)
    if variablesReady then
        fn()
    else
        variablesQueue[#variablesQueue + 1] = fn
    end
end

-- Keys left in the saved variables by the workaround for Forever 1.60's
-- saved variables bug, which build 70338 no longer has.
-- Nothing reads them any more.
local LEFTOVER_KEYS = { "loads", "_persist", "moduleSwitchLog" }

-- That workaround also kept a reference to our tables, and to a few other
-- addons', inside Blizzard_AddOnList's machine-wide saved variable. Our keys
-- in it are ours to take back: "BazBars", "BazBars@<character>" and "BazBars#...".
local function TidyLeftovers()
    local db = _G.BazBarsStandaloneDB
    if type(db) == "table" then
        for _, key in ipairs(LEFTOVER_KEYS) do db[key] = nil end
    end
    local host = _G.g_addonCategoriesCollapsed
    if type(host) == "table" then
        for key in pairs(host) do
            if type(key) == "string" and (key == "BazBars"
                or key:sub(1, 6) == "BazBars@" or key:sub(1, 6) == "BazBars#") then
                host[key] = nil
            end
        end
    end
end

local function ReadyVariables()
    if variablesReady then return end
    variablesReady = true

    _G.BazBarsStandaloneDB = _G.BazBarsStandaloneDB or {}
    TidyLeftovers()

    for _, entry in ipairs(variablesQueue) do entry() end
    wipe(variablesQueue)
end

BazBars.ReadyVariables = ReadyVariables

local svFrame = CreateFrame("Frame")
svFrame:RegisterEvent("PLAYER_LOGIN")
svFrame:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    ReadyVariables()
end)

---------------------------------------------------------------------------
-- Addon Object Prototype
-- Other modules extend this via BazBars.AddonMixin
---------------------------------------------------------------------------

local AddonMixin = {}
AddonMixin.__index = AddonMixin
BazBars.AddonMixin = AddonMixin

function AddonMixin:GetSetting(key)
    if self.db and self.db.profile then return self.db.profile[key] end
end

function AddonMixin:SetSetting(key, value)
    if self.db and self.db.profile then self.db.profile[key] = value end
end

---------------------------------------------------------------------------
-- Lifecycle: PLAYER_LOGIN queue
---------------------------------------------------------------------------

local loginReady = false
local loginQueue = {}
local lifecycleFrame = CreateFrame("Frame")

-- Nothing is built while a fight is on.
--
-- Almost everything the addon puts on screen is a secure frame or carries
-- one: action buttons, aura buttons, unit bars. Creating, anchoring or
-- stamping attributes on those is refused in combat - and PLAYER_LOGIN
-- fires during the fight if you /reload while something is hitting you.
-- Every module then built into a wall of refusals and never tried again,
-- which is the "reload in combat and the whole interface is gone until you
-- reload a second time" case.
--
-- So the queue waits the fight out instead. The cost is an interface that
-- arrives a few seconds late in the one case where it used to arrive
-- broken, and a line saying why, so it does not look like a crash.
--
-- Drained one at a time, checking before each, because a fight can start in
-- the middle of it. Being attacked *during* the reload is the case that
-- actually happens:
-- PLAYER_LOGIN arrives out of combat, the queue begins, and the wolf lands
-- its first hit somewhere around the fourth module. Testing only at the
-- start let everything after that point build into refusals - empty action
-- bars, a minimap left where it was made, the game's own frames back.
--
-- Whatever has not run is left in the queue and picked up when the fight
-- ends. What has already run stays run; this is about not losing the rest.
local function DrainLogin()
    -- Ordering, said out loud rather than left to which frame registered
    -- PLAYER_LOGIN first: nothing is built until the database is claimed.
    if BazBars.ReadyVariables then BazBars.ReadyVariables() end

    loginReady = true

    while loginQueue[1] do
        if InCombatLockdown() then
            lifecycleFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
            BazBars:Print("Combat started while the interface was being built - "
                .. "finishing once the fight is over.")
            return
        end

        -- One module failing is not allowed to strand the rest of them.
        local entry = table.remove(loginQueue, 1)
        local ok, err = xpcall(entry, function(failure)
            if BazBars.DevErrors then
                BazBars.DevErrors:Capture(failure, debugstack(2, 40, 10), "Startup")
            end
            return failure
        end)
        if not ok then
            BazBars._loginErrors = BazBars._loginErrors or {}
            BazBars._loginErrors[#BazBars._loginErrors + 1] = tostring(err)
        end
    end

    -- Said out loud rather than collected quietly. A module that fails to
    -- start leaves a hole somebody has to notice, and a silent pcall is how
    -- a half-built interface looks like a mystery instead of a bug.
    local errors = BazBars._loginErrors
    if errors and #errors > 0 and not BazBars._loginErrorsTold then
        BazBars._loginErrorsTold = true
        BazBars:Print(("|cffff6666%d part%s of the interface did not start.|r Type "
            .. "|cff00ff00/bb errors|r to see why."):format(
            #errors, #errors == 1 and "" or "s"))
    end
end

lifecycleFrame:RegisterEvent("PLAYER_LOGIN")
lifecycleFrame:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")
        if InCombatLockdown() then
            self:RegisterEvent("PLAYER_REGEN_ENABLED")
            print("|cff8fd3ffBazBars|r: waiting for combat to end before building the interface.")
            return
        end
        DrainLogin()
    elseif event == "PLAYER_REGEN_ENABLED" then
        self:UnregisterEvent("PLAYER_REGEN_ENABLED")
        DrainLogin()
    end
end)

-- QueueForLogin(fn)
--   Queues a callback for PLAYER_LOGIN, or runs it at once if login has
--   already happened.
function BazBars:QueueForLogin(fn)
    if loginReady then
        fn()
    else
        table.insert(loginQueue, fn)
    end
end

-- The same, for work that belongs to a module.
--
-- A module does plenty at login outside its onReady: hooking the bag
-- keys, seeding categories, registering widgets. Switching it off has to
-- stop that too, and the only honest way to know whose work a queued
-- function is, is for the file to say so. Inferring it from the call
-- stack worked in theory and not in the game.
--
-- Asked when the work would run rather than when it was queued, since a
-- module's settings are not ready while its files are still loading.
function BazBars:QueueForModule(name, fn)
    self:QueueForLogin(function()
        if BazBars.IsModuleEnabled and not BazBars:IsModuleEnabled(name) then return end
        fn()
    end)
end

---------------------------------------------------------------------------
-- Module Registration
--
-- Modules are the units of BazBars (Drawers, Chat, Bags, ...). Each one
-- registers here with its defaults, slash commands and lifecycle hooks
-- and gets back a module object whose db.profile proxy points at its
-- section of the active profile in BazBarsStandaloneDB. The API keeps the old
-- BazBars names (GetAddon) as an alias so ported code
-- keeps working.
---------------------------------------------------------------------------

---------------------------------------------------------------------------
-- Turning a module off
--
-- Off means not built, rather than built and then hidden. A module that
-- is off never runs its onReady, claims no slash command, adds no
-- minimap entry and no settings pages: it costs what an unticked box
-- ought to cost. That also means turning one back on takes a reload,
-- since what it would have built during login cannot be conjured
-- afterwards, and half of it is secure and could not be unbuilt anyway.
--
-- Kept per profile, like everything else here, so a raiding profile can
-- drop what a levelling one keeps.
---------------------------------------------------------------------------

-- Modules nobody should be able to switch off. The Codex is a window you
-- open rather than something on screen, and it is where the manual and
-- the item lookup live.
local ALWAYS_ON = { Codex = true, Tooltip = true }

local function ModuleFlags()
    local sv = _G.BazBarsStandaloneDB
    if not (sv and sv.profiles and sv.activeProfile) then return nil end
    local profile = sv.profiles[sv.activeProfile]
    if not profile then return nil end
    profile.Core = profile.Core or {}
    profile.Core.modules = profile.Core.modules or {}
    return profile.Core.modules
end

function BazBars:ModuleCanBeDisabled(name)
    return not ALWAYS_ON[name]
end

function BazBars:IsModuleEnabled(name)
    if ALWAYS_ON[name] then return true end
    local flags = ModuleFlags()
    return not (flags and flags[name] == false)
end

function BazBars:SetModuleEnabled(name, enabled)
    if ALWAYS_ON[name] then return end
    local flags = ModuleFlags()
    if not flags then return end

    -- Written out rather than `enabled and nil or false`, which cannot
    -- work: `true and nil` is nil, nil is false, and the `or` takes over
    -- every time. That idiom can never yield nil, so ticking a module
    -- switched it off again.
    if enabled then
        flags[name] = nil
    else
        flags[name] = false
    end
end

function BazBars:RegisterModule(name, config)
    self.addons[name] = config

    -- Create addon object with convenience methods
    local addon = setmetatable({
        name = name,
        config = config,
        loaded = false,
    }, AddonMixin)
    self.addonObjects[name] = addon

    -- Capture the calling file's per-addon shared table (the second
    -- vararg `(...)` in standard WoW addon Lua, conventionally named
    -- `addon` or `BazXXX` in the file's locals). This is where
    -- modules typically attach themselves (addon.Replica = Replica,
    -- addon.Window = Window, etc.) - i.e. the actual namespace tree
    -- the CPU profiler's drill-down walker needs to find functions
    -- in. WoW doesn't expose these tables anywhere by default, so we
    -- fish it out of the caller's locals via the debug API. Stored
    -- on BazBars.addonNamespaces[name] keyed by addon name.
    --
    -- Looks for a table-typed local named "addon" (the convention
    -- across the Baz suite) in the caller's frame. Falls back to
    -- scanning all locals for the first table that contains common
    -- addon-shared keys, so non-conforming naming still works.
    self.addonNamespaces = self.addonNamespaces or {}
    if debug and debug.getlocal then
        local found
        local i = 1
        while true do
            local lname, lval = debug.getlocal(2, i)
            if not lname then break end
            if type(lval) == "table" and (lname == "addon" or lname == name) then
                found = lval
                break
            end
            i = i + 1
        end
        if found then self.addonNamespaces[name] = found end
    end

    -- Deferred until the saved variables are ready (immediately if we are
    -- already past that). See ReadyVariables.
    BazBars:QueueForVariables(function()
        -- Initialize saved variables (for addons that still have their own SV, e.g. BNC history)
        if config.savedVariable then
            local svName = config.savedVariable
            _G[svName] = _G[svName] or {}

            if not config.profiles and config.defaults then
                local sv = _G[svName]
                for k, v in pairs(config.defaults) do
                    if sv[k] == nil then sv[k] = v end
                end
            end
        end

        -- Unified profile setup: addon data lives in BazBarsStandaloneDB.profiles
        if config.profiles and BazBars.InitAddonProfile then
            -- Migrate old per-addon SV profiles into BazBarsStandaloneDB (one-time)
            if config.savedVariable and BazBars.MigrateAddonProfiles then
                BazBars:MigrateAddonProfiles(name, config.savedVariable)
            end

            -- Ensure addon section exists with defaults in active profile
            BazBars:InitAddonProfile(name, config)

            -- Auto-wire addon.db.profile proxy
            if BazBars.CreateDBProxy then
                addon.db = BazBars:CreateDBProxy(name)
            end
        end

        -- Switched off in this profile: the settings above are still
        -- set up, so what it remembers survives being turned off and on
        -- again, and nothing else about it happens.
        if not BazBars:IsModuleEnabled(name) then
            addon.disabled = true
            addon.loaded = true
            return
        end

        -- onLoad callback (SV ready, before UI)
        if config.onLoad then
            config.onLoad(addon)
        end


        -- Register slash commands (Commands module)
        if config.slash and BazBars.RegisterCommands then
            BazBars:RegisterCommands(name, config)
        end

        -- Register minimap entry (MinimapButton module)
        if config.minimap and BazBars.RegisterMinimapEntry then
            BazBars:RegisterMinimapEntry(name, config.minimap)
        end

        addon.loaded = true

        -- onReady callback (after SV + UI init + PLAYER_LOGIN). The
        -- label flows through to the memory-log phase markers so a
        -- /bazmem armwatch dump shows per-addon onReady cost.
        if config.onReady then
            BazBars:QueueForLogin(function()
                config.onReady(addon)
            end)
        end
    end)

    return addon
end

function BazBars:GetModule(name)
    return self.addonObjects[name]
end
BazBars.GetAddon = BazBars.GetModule

-- Static setting access by module name, for shared helpers that don't
-- hold a module object.
function BazBars:GetSetting(moduleName, key)
    local mod = self.addonObjects[moduleName]
    return mod and mod:GetSetting(key)
end

function BazBars:SetSetting(moduleName, key, value)
    local mod = self.addonObjects[moduleName]
    if mod then mod:SetSetting(key, value) end
end

---------------------------------------------------------------------------
-- Stack introspection

---------------------------------------------------------------------------
-- Context Menu Sections
---------------------------------------------------------------------------
--
-- Lets any addon contribute entries to a context menu owned by another
-- addon. The owning addon keeps owning the trigger and the anchor (e.g.
-- BazBags catches shift+right-click on its bag slots) and asks BazBars
-- to build the menu via OpenContextMenu(scope, anchor, context). BazBars
-- fans out to every section registered against that scope, calls each
-- section's getItems(context) at menu-open time, and assembles a single
-- MenuUtil context menu with one section per addon.
--
-- Scopes are strings that name the click context. Current vocabulary:
--   "bag-item"  - shift+right-click on a bag slot (owned by BazBags)
--
-- Sections return a list of items at menu-open time so they can inspect
-- the context and skip rendering when they have nothing to offer
-- (return nil or an empty array). Each item is one of:
--   { label, onClick, disabled = bool? }   - regular button
--   { divider = true }                     - separator within a section
--   { label, submenu = { items } }         - flyout submenu (no onClick;
--                                            hover the parent to open).
--                                            Submenus nest arbitrarily.
---------------------------------------------------------------------------

BazBars._ctxSections = BazBars._ctxSections or {}

-- The menu frame the game hands back is what gets our chrome, and its
-- own background is hidden to make room. Both are things about the menu
-- system rather than API, so /bb check asks after them.
--
-- Queued rather than declared here and now: this is the first file the
-- addon loads, and Core/Compat.lua, which takes the declaration, has not
-- loaded yet. Calling it at file scope killed the rest of this file.
BazBars:QueueForLogin(function()
    -- The coin art beside a money amount, for the same reason.
    for _, kind in ipairs({ "gold", "silver", "copper" }) do
        BazBars:RegisterDependency({
            module = "BazBars",
            label  = BazBars.COIN_ICONS[kind],
            why    = "The coin drawn beside a money amount.",
            check  = function() return BazBars.Has.Texture(BazBars.COIN_ICONS[kind]) end,
        })
    end

    BazBars:RegisterDependency({
        module = "BazBars",
        label  = "MenuUtil.CreateContextMenu returns its menu",
        why    = "The frame our context menus are skinned on.",
        check  = function()
            return BazBars.Has.Member(_G.MenuUtil, "CreateContextMenu")
        end,
    })
end)

function BazBars:RegisterContextMenuSection(scope, addonName, getItems)
    if type(scope)     ~= "string"   or scope     == "" then return end
    if type(addonName) ~= "string"   or addonName == "" then return end
    if type(getItems)  ~= "function" then return end

    local list = self._ctxSections[scope]
    if not list then
        list = {}
        self._ctxSections[scope] = list
    end
    list[#list + 1] = { addonName = addonName, getItems = getItems }
end

-- Open the registered context menu for `scope`, anchored to `anchor`,
-- with the click `context` passed to each section's getItems.
--
-- options.title (optional) - string rendered as a top-level menu title
--                            above all sections. BazBags uses this for
--                            the item link of the clicked slot, so the
--                            menu identifies its target up top.
function BazBars:OpenContextMenu(scope, anchor, context, options)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
    options = options or {}

    local sections = self._ctxSections[scope]
    if not sections or #sections == 0 then return end

    -- Pre-resolve so empty sections don't leave orphaned dividers
    -- between sections that DID return items.
    local resolved = {}
    for _, section in ipairs(sections) do
        local ok, items = pcall(section.getItems, context)
        if ok and type(items) == "table" and #items > 0 then
            resolved[#resolved + 1] = {
                addonName = section.addonName,
                items     = items,
            }
        end
    end
    if #resolved == 0 then return end

    -- Recursive item renderer. Handles plain buttons, dividers, and
    -- submenus (a button whose `submenu` field is an array of child
    -- items). Submenus nest arbitrarily because RenderItem calls
    -- itself on each child.
    local function RenderItem(parent, item)
        if item.divider then
            parent:CreateDivider()
            return
        end
        if type(item.submenu) == "table" then
            local sub = parent:CreateButton(item.label or "?")
            for _, child in ipairs(item.submenu) do
                RenderItem(sub, child)
            end
            if item.disabled and sub and sub.SetDisabled then
                sub:SetDisabled(true)
            end
            return
        end
        local btn = parent:CreateButton(item.label or "?", function()
            if type(item.onClick) == "function" then
                item.onClick()
            end
        end)
        if item.disabled and btn and btn.SetDisabled then
            btn:SetDisabled(true)
        end
    end

    local menu = MenuUtil.CreateContextMenu(anchor, function(_, root)
        if options.title then
            root:CreateTitle(options.title)
        end
        for i, section in ipairs(resolved) do
            if options.title or i > 1 then root:CreateDivider() end
            root:CreateTitle(section.addonName)
            for _, item in ipairs(section.items) do
                RenderItem(root, item)
            end
        end
    end)

    -- Ours, so it wears our chrome. Done to the frame the game hands
    -- back rather than to the menu system: that frame comes out of a pool
    -- the game also uses for its own menus, and restyling every dropdown
    -- in the game is a much larger claim than making ours match.
    local theme = BazBars.Skin and BazBars.Skin.Theme
    if menu and theme and theme.ApplyMenuChrome then
        theme.ApplyMenuChrome(menu)
    end

    return menu
end

---------------------------------------------------------------------------
-- BazBars's own settings page (registered after all modules load)
---------------------------------------------------------------------------

-- Initialize unified profile structure, ahead of every module's own init
BazBars:QueueForVariables(function()
    BazBarsStandaloneDB = BazBarsStandaloneDB or {}
    if BazBars.InitProfiles then
        BazBars:InitProfiles()
    end
end)


local registeredNotificationModules = {}

local function NotificationAPI()
    return BazBars.Notifications and BazBars.Notifications.API
end

local function TryRegisterModule(moduleId, info)
    local BNC = NotificationAPI()
    if not BNC or not BNC.RegisterModule then return end
    if registeredNotificationModules[moduleId] then return end
    BNC:RegisterModule({
        id = moduleId,
        name = info.label or moduleId,
        icon = info.icon or "Interface\\Icons\\INV_Misc_Bell_01",
    })
    registeredNotificationModules[moduleId] = true
end

function BazBars:RegisterNotificationModule(moduleId, info)
    if not moduleId then return end
    info = info or {}
    -- Remember the registration so we can re-apply it when BNC loads later
    registeredNotificationModules[moduleId] = registeredNotificationModules[moduleId] or false
    TryRegisterModule(moduleId, info)
    -- Store info for late registration if BNC isn't loaded yet
    registeredNotificationModules[moduleId .. "_info"] = info
end

function BazBars:PushNotification(data)
    local BNC = NotificationAPI()
    if not BNC or not BNC.Push then return end
    if data and data.module and not registeredNotificationModules[data.module] then
        -- Lazy-register on first push if caller forgot to register explicitly
        local info = registeredNotificationModules[data.module .. "_info"] or {}
        TryRegisterModule(data.module, info)
    end
    return BNC:Push(data)
end

-- Auto-register the BazBars internal module for things like profile-change
-- toasts. Done on PLAYER_LOGIN so BNC has finished loading.
BazBars:QueueForLogin(function()
    BazBars:RegisterNotificationModule("_bazui", {
        label = "BazBars",
        icon = "Interface\\Icons\\INV_Gizmo_GoblingTonkController",
    })
end)

---------------------------------------------------------------------------
