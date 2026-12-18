-- Real menu action, dialog callbacks and button scripts. The Blizzard
-- binding table, override owner and saved profile are separate on purpose.
local loadBar, loadKeybinds = ...
local frames, buttons, errors = {}, {}, {}
local count, combat, ctrl, bindingSet, profile = 0, false, false, 1, "Default"
local commands, overrides, saves, writes, blocked, popup
local function Expect(ok, description)
    count = count + 1
    if not ok then errors[#errors + 1] = description end
end
local function Write()
    writes = writes + 1
    if combat then blocked = blocked + 1 end
end
function InCombatLockdown() return combat end
function GetBindingAction(key) return commands[key] or "" end
function GetCurrentBindingSet() return bindingSet end
function SetBinding(key, command) Write(); commands[key] = command; return true end
function SaveBindings(which) Write(); saves[#saves + 1] = which end
function SetOverrideBinding(_, _, key, command) Write(); overrides[key] = command end
function SetOverrideBindingClick(_, _, key, name) Write(); overrides[key] = name end
function ClearOverrideBindings() Write(); overrides = {} end
function IsControlKeyDown() return ctrl end
function IsShiftKeyDown() return false end
function IsAltKeyDown() return false end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function CopyTable(t) local r = {}; for k, v in pairs(t) do r[k] = v end; return r end

local Widget = {}
Widget.__index = Widget
local function Ignore() end
for _, method in ipairs({ "SetSize", "SetPoint", "SetFrameStrata", "SetFrameLevel", "SetAllPoints",
    "SetWidth", "SetAtlas", "SetAlpha", "SetNormalTexture", "SetPushedTexture", "SetHighlightTexture",
    "SetCheckedTexture", "SetOwner", "AddLine", "SetTextColor" }) do Widget[method] = Ignore end
function Widget:GetName() return self.name end
function Widget:SetText(t) self.text = t end
function Widget:GetText() return self.text end
function Widget:EnableKeyboard(enable) self.keyboard = enable end
function Widget:RegisterEvent(name) self.events[name] = true end
function Widget:UnregisterEvent(name) self.events[name] = nil end
function Widget:SetScript(name, fn)
    if combat and self.secure then blocked = blocked + 1 end
    self.scripts[name] = fn
end
function Widget:GetScript(name) return self.scripts[name] end
function Widget:HookScript(name, fn)
    local old = self:GetScript(name)
    self:SetScript(name, function(...) if old then old(...) end; fn(...) end)
end
function Widget:Fire(name, ...)
    local fn = self:GetScript(name)
    if fn then fn(self, ...) end
end
function Widget:Show() if not self.shown then self.shown = true; self:Fire("OnShow") end end
function Widget:Hide() if self.shown then self.shown = false; self:Fire("OnHide") end end
function Widget:IsShown() return self.shown end
function Widget:CreateTexture() return CreateFrame("Texture") end
function CreateFrame(_, name, _, template)
    local w = setmetatable({ name = name, shown = true, scripts = {}, events = {} }, Widget)
    frames[#frames + 1] = w
    if name then _G[name] = w end
    if template == "DialogHeaderTemplate" then w.Text = CreateFrame("FontString") end
    return w
end
UIParent, GameTooltip = CreateFrame(), CreateFrame()
function GameTooltip_Hide() GameTooltip:Hide() end
local function Combat(on)
    combat = on
    local event = on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED"
    for _, w in ipairs(frames) do if w.events[event] then w:Fire("OnEvent", event) end end
end

local addon = { db = { profile = {} }, Print = Ignore }
BazBars = { Bars = {}, Skin = { Theme = {
    FontString = function() return CreateFrame("FontString") end,
    CreateButton = function()
        local b = CreateFrame("Button")
        buttons[#buttons + 1] = b
        return b
    end,
} } }
function addon:OnProfileChanged(fn) self.changed = fn end
function BazBars:GetModule() return addon end
function BazBars:IsEditMode() return true end
function BazBars:GetSelectedEditFrame() end
function BazBars:GetActiveProfile() return profile end
function BazBars:Confirm(opts) popup = opts end
function BazBars:RegisterEditModeFrame(_, opts) self.actions = opts.actions end
loadBar()
loadKeybinds()
local keys = addon.Keybinds
local a, b = CreateFrame("Button", "BazBarsButton1"), CreateFrame("Button", "BazBarsButton2")
a.HotKey, b.HotKey = CreateFrame(), CreateFrame()
a.secure, b.secure = true, true
local frame = { barData = { id = 1, rows = 1, cols = 2 }, buttons = { { a, b } }, _bazEditOverlay = CreateFrame() }
addon.Bar.bars[1] = frame
addon.Bar:RegisterEditMode(frame, frame.barData)
local open
for _, action in ipairs(BazBars.actions) do
    if action.label == "Quick Keybind Mode" then open = action.onClick end
end
assert(open, "missing edit mode action")
local function Click(text)
    for _, button in ipairs(buttons) do
        if button.text == text then button:Fire("OnClick"); return end
    end
    error("missing button " .. text)
end
local function Press(key) BazBarsKeybindFrame:Fire("OnKeyDown", key) end
local function Start(which)
    if combat then Combat(false) end
    if keys:IsActive() then keys:ExitMode() end
    profile, bindingSet, ctrl = "Default", which or 1, false
    commands, overrides, saves, writes, blocked = { E = "STRAFERIGHT", R = "REPLY" }, {}, {}, 0, 0
    addon.db.profile.keybinds = { [a.name] = "1", [b.name] = "2" }
    keys:RestoreAll()
    writes = 0
    open()
    a:Fire("OnEnter")
end
local function Original()
    local saved = addon.db.profile.keybinds
    return saved[a.name] == "1" and saved[b.name] == "2" and commands.E == "STRAFERIGHT"
        and commands.R == "REPLY" and overrides["1"] == a.name and overrides["2"] == b.name
        and not overrides.E and #saves == 0 and writes == 0
end

Start()
Press("E")
Expect(Original(), "typing changes no bindings")
Click("Cancel")
Expect(Original() and a.HotKey.text == "1" and not keys:IsActive(), "Cancel preserves Strafe Right")
Expect(not BazBarsKeybindFrame.keyboard and not a.bbKeybindHighlight:IsShown(), "keyboard and highlight released")

Start()
Press("E")
Combat(true)
Press("R")
Click("Cancel")
Combat(false)
Expect(Original() and blocked == 0, "no protected work or queued eviction after combat Cancel")

Start()
Combat(true)
Press("E")
Click("Okay")
Expect(Original() and blocked == 0 and keys:IsActive(), "stay in the editor without writes on Okay in combat")
Combat(false)
Expect(Original(), "no automatic commit after combat")
if keys:IsActive() then
    Click("Okay")
    Expect(overrides.E == a.name and #saves == 1, "explicit confirmation after combat")
end

Start()
Press("E")
Press("R")
Click("Okay")
Expect(overrides.R == a.name and overrides["1"] == nil and addon.db.profile.keybinds[a.name] == "R",
    "Okay commits the final key")
Expect(commands.E == "STRAFERIGHT" and not commands.R and #saves == 1 and saves[1] == 1,
    "only displace the committed command")

Start()
Press("2")
Click("Cancel")
Expect(Original(), "cancel a BazBars key collision")
Start()
Press("2")
a:Fire("OnLeave")
b:Fire("OnEnter")
Press("1")
Click("Okay")
Expect(overrides["1"] == b.name and overrides["2"] == a.name and #saves == 0, "swap keys")

Start()
ctrl = true
a:Fire("OnMouseDown", "MiddleButton")
Click("Cancel")
Expect(Original(), "cancel mouse chord")
Start()
ctrl = true
a:Fire("OnMouseDown", "Button4")
Click("Okay")
Expect(overrides["CTRL-BUTTON4"] == a.name, "apply mouse chord")
Start()
Press("ESCAPE")
Click("Cancel")
Expect(Original(), "cancel clear")
Start()
Press("ESCAPE")
Click("Okay")
Expect(not overrides["1"] and not addon.db.profile.keybinds[a.name] and not a.HotKey:IsShown(), "apply clear")

Start()
Press("E")
a:Fire("OnLeave")
Press("ESCAPE")
Expect(Original() and not keys:IsActive(), "Escape away from a button cancels")
Start()
Press("E")
BazBarsKeybindFrame:Hide()
Expect(Original() and not keys:IsActive(), "external hide cancels")

Start()
Click("Reset To Default")
popup.onAccept()
Click("Cancel")
Expect(Original(), "cancel confirmed reset")
Start()
Click("Reset To Default")
local staleReset = popup.onAccept
Click("Cancel")
open()
staleReset()
Click("Okay")
Expect(Original(), "ignore old reset callback in a new draft")
Start()
Click("Reset To Default")
popup.onAccept()
Click("Okay")
Expect(not next(addon.db.profile.keybinds) and not next(overrides), "apply confirmed reset")

Start()
Press("E")
bindingSet = 2
Click("Okay")
Expect(Original(), "binding set changed during edit")
Start()
Press("E")
profile = "Other"
Click("Okay")
Expect(Original(), "profile changed during edit")
Start()
Press("E")
commands.E = "JUMP"
Click("Okay")
Expect(commands.E == "JUMP" and writes == 0, "new native command must not be displaced")
Start()
Press("E")
Press("1")
Click("Okay")
Expect(Original(), "undo pending change without any saved writes")

Start(2)
Press("E")
local feedback = BazBarsKeybindFrame.feedback and BazBarsKeybindFrame.feedback.text or ""
Expect(feedback:find("STRAFERIGHT") and feedback:find("character"),
    "show the displaced command and binding set")
Click("Okay")
Expect(saves[1] == 2 and not commands.E and overrides.E == a.name, "save to the selected character set")
Start()
Press("E")
addon.db.profile.keybinds[b.name] = "F"
Click("Okay")
Expect(addon.db.profile.keybinds[b.name] == "F" and writes == 0, "preserve external profile edits")
Start()
Press("E")
if addon.changed then addon.changed() end
Expect(Original() and not keys:IsActive(), "profile reload cancels a draft")
Start()
Press("E")
Combat(true)
Click("Okay")
Click("Cancel")
Expect(not frame._bazEditOverlay:IsShown() and not keys:IsActive(), "discard in combat before restoring handles")
Combat(false)
Expect(Original() and frame._bazEditOverlay:IsShown(), "after combat restore only edit handles")
Start()
Click("Cancel")
a:Fire("OnEnter")
a:Fire("OnMouseDown", "Button4")
Press("E")
Expect(Original(), "inactive hooks cannot change keys")
keys:SetBinding(a.name, "CTRL-ALT-J")
Expect(overrides["ALT-CTRL-J"] == a.name, "direct bar moves still work outside the editor")
assert(#errors == 0, "keybind regressions: " .. table.concat(errors, ", "))
print("quick keybind checks passed: " .. count)
