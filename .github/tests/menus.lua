-- Load the real registration and settings code in TOC order.
local core, editMode, settings, install = ...
local private = {}
local function noop() end
C_AddOns = {GetAddOnMetadata=noop}
function CreateFrame() return {RegisterEvent=noop, SetScript=noop} end
function InCombatLockdown() return false end
core("BazBars",private)
editMode("BazBars",private)
settings("BazBars",private)
BazBars.Skin = {Theme={}}
install("BazBars",private)

local frame, styled = {}, 0
BazBars.Skin.Theme.ApplyMenuChrome=function(menu)
    assert(menu==frame)
    styled=styled+1
end
local anchor, labels, titles = {}, {}, {}
MenuUtil = {CreateContextMenu=function(owner,generate)
    assert(owner==anchor and type(generate)=="function", "BazBars menu handler overwritten")
    generate(owner, {
        CreateTitle=function(_,title) titles[#titles+1]=title end,
        CreateDivider=noop,
        CreateButton=function(_,label,callback) labels[label]=callback end,
    })
    return frame
end}
local clicked
BazBars:RegisterEditModeCreator("Bars",function()
    return {{label="Action Bar",onClick=function() clicked=true end}}
end)
BazBars:OpenEditModeCreateMenu(anchor)
assert(titles[1]=="Create" and titles[2]=="Bars")
labels["Action Bar"]()
assert(clicked)
BazBars:RegisterContextMenuSection("bar-slot","Bars",function(context)
    return {{label=context.label,onClick=noop}}
end)
BazBars:OpenScopedMenu("bar-slot",anchor,{label="Keybind"})
assert(labels.Keybind and styled==2)
MenuUtil=nil
assert(BazBars:OpenContextMenu(anchor,noop)==false)
print("Edit Mode Create and bar-slot menus passed after settings installation")
