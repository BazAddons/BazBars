-- SPDX-License-Identifier: MIT
---------------------------------------------------------------------------
-- BazBars User Manual
--
-- One guide per tab: Getting Started (the addon as a whole), then the
-- action bars, Bag Bar, Micro Menu and XP Bar. Setting names here must
-- match the labels on screen exactly.
---------------------------------------------------------------------------

if not BazBars or not BazBars.RegisterUserGuide then return end

-- No screenshots here. The ones this page used to carry were taken in
-- the retail build Bars grew up in, and showed a window that is not
-- the window a Forever player has in front of them. A picture of the
-- wrong interface is worse than none: it is the one part of a manual a
-- reader trusts without reading. Words until there are shots of this
-- client to put back.

---------------------------------------------------------------------------
-- Getting Started (registered under the addon's own name, so it is the
-- first tab)
---------------------------------------------------------------------------

BazBars:RegisterUserGuide("BazBars", {
    title = "Getting Started",
    intro = "Action bars you build yourself, plus a movable bag bar, micro menu and XP bar. Nothing else to install.",

    pages = {
        {
            title = "Your first login",
            blocks = {
                { type = "paragraph", text = "A fresh install sets up a starting layout for you:" },
                { type = "list", items = {
                    "A 16-slot main bar at the bottom center, with a two-row bar of six above it.",
                    "A single slot at the top left that stays hidden until you point at it.",
                    "The XP bar just under the main bar. Its text shows when you hover over it.",
                    "The micro menu at the top center. It also appears when you hover.",
                    "Blizzard's action bars and bag bar are hidden.",
                } },
                { type = "note", style = "tip", text = "The new bars start empty. To fill them from your spellbook, use **Fill empty slots** on the **Bars > Advanced** tab." },
                { type = "paragraph", text = "If you used BazBars before, your old layout is kept where it can be. Older formats that can't be read are left untouched in your saved variables." },
            },
        },

        {
            title = "Where the settings are",
            blocks = {
                { type = "paragraph", text = "BazBars has three entries in the game's AddOns settings:" },
                { type = "table", columns = { "Entry", "Tabs" }, rows = {
                    { "BazBars", "**General**, **Profiles** and **Skin**: things for the whole addon." },
                    { "Bars", "**General** and **Advanced** for action bars, plus **Micro Menu**, **XP Bar** and **Bag Bar**." },
                    { "User Manual", "This manual, one tab per part." },
                } },
                { type = "h3", text = "BazBars > General" },
                { type = "table", columns = { "Setting", "What it does" }, rows = {
                    { "Edit bars", "Opens BazBars Edit Mode." },
                    { "Settings launcher", "Where settings open from: **Minimap button**, **Addon compartment menu**, or **Off**." },
                    { "Snap bars together", "Lets bars dock to each other's edges in BazBars Edit Mode." },
                    { "Interface font", "The font BazBars uses for its text. Reload to update text already on screen." },
                    { "Bar settings", "Jumps to the Bars entry." },
                } },
                { type = "note", style = "tip", text = "Want your own font? Put a file named **Custom.ttf** in the BazBars **Fonts** folder and restart the game. It then shows up in Interface font." },
            },
        },

        {
            title = "The launcher",
            blocks = {
                { type = "paragraph", text = "The launcher is the BazBars button on the minimap or in the addon compartment menu. New installs use the compartment menu. On clients without one, that choice uses the minimap button instead." },
                { type = "table", columns = { "Click", "What it does" }, rows = {
                    { "Left-click", "Opens settings." },
                    { "Right-click", "Makes a new action bar." },
                    { "Middle-click", "Opens BazBars Edit Mode." },
                } },
                { type = "paragraph", text = "Drag the minimap button to move it around the minimap. It remembers where you put it." },
                { type = "note", style = "info", text = "With the launcher set to **Off**, **/bb** still opens settings." },
            },
        },

        {
            title = "BazBars Edit Mode",
            blocks = {
                { type = "paragraph", text = "Everything BazBars puts on screen is moved and set up here. It's separate from Blizzard's own Edit Mode." },
                { type = "list", items = {
                    "Type **/bb edit**.",
                    "Or choose **BazBars Edit** in the game menu (Escape), just under Blizzard's Edit Mode.",
                    "Or middle-click the launcher.",
                } },
                { type = "h3", text = "The panel" },
                { type = "table", columns = { "Part", "What it does" }, rows = {
                    { "Layout", "Switches profile, which rearranges the screen. **New** makes a new layout, and the menu can rename the current one." },
                    { "Grid", "Shows a grid and snaps bars to it. The slider sets its spacing." },
                    { "Create", "Adds an action bar, or brings back the Bag Bar, Micro Menu or XP Bar." },
                    { "Done", "Leaves Edit Mode." },
                } },
                { type = "h3", text = "Working with a bar" },
                { type = "list", items = {
                    "Click anything highlighted, or pick it from the list, to select it. Its settings fill the panel.",
                    "Click it again, or press Escape, to deselect it. Escape with nothing selected leaves Edit Mode.",
                    "Drag to move. The **Nudge** arrows move it one pixel at a time.",
                    "Settings are grouped into sections that fold away with the round button.",
                    "The two small buttons at the top of the panel pin it to one side, or swap it to the other side.",
                } },
                { type = "note", style = "warning", text = "Edit Mode can't open in combat, and bars can't be created mid-fight." },
            },
        },

        {
            title = "Docking bars together",
            blocks = {
                { type = "paragraph", text = "Any two BazBars bars can dock: action bars, the Bag Bar, Micro Menu and XP Bar. A docked bar follows the one it's attached to." },
                { type = "list", items = {
                    "In BazBars Edit Mode, drag a bar near another bar's edge.",
                    "Let go when the green landing line appears.",
                    "Hold **Alt** while dragging to place it freely instead.",
                } },
                { type = "table", columns = { "Setting", "What it does" }, rows = {
                    { "Dock Gap", "The space between the two bars." },
                    { "Match Parent Width", "Stretches a bar docked above or below to the same width as its parent. Button sizes don't change." },
                    { "Undock", "Makes the bar float on its own again." },
                } },
                { type = "paragraph", text = "Docks are saved with your profile. **Snap bars together** on BazBars > General turns docking off completely." },
            },
        },

        {
            title = "Profiles",
            blocks = {
                { type = "paragraph", text = "A profile holds your whole setup: where every bar sits, its size and settings, your keybinds, and the Bag Bar, Micro Menu and XP Bar. Manage them on **BazBars > Profiles**." },
                { type = "note", style = "info", text = "What's in each action bar slot is saved per character. Two characters can share a profile, and each keeps its own spells on the same bars." },
                { type = "table", columns = { "Setting", "What it does" }, rows = {
                    { "Profile", "Which profile the page is showing. It doesn't have to be the one in use." },
                    { "New profile", "Starts a fresh one with the shipped layout." },
                    { "Name", "Renames it." },
                    { "Use this profile", "Switches to it now." },
                    { "Use for new characters", "A brand new character starts on this one." },
                    { "Character, spec or class", "Pins the profile so it's picked for you at login. A character beats a spec, and a spec beats a class." },
                    { "Copy another profile in", "Overwrites this profile with another one." },
                    { "Export / Import", "Shares a whole profile as text. An import arrives as a new profile." },
                    { "Reset to defaults", "Puts the profile back to the shipped layout." },
                    { "Delete", "Removes it. Anything pinned to it falls back to the BazBars profile." },
                } },
                { type = "paragraph", text = "The profile named **BazBars** is the one everything falls back to, so it can't be renamed or deleted." },
                { type = "paragraph", text = "You can also switch or start a layout from the **Layout** menu in BazBars Edit Mode." },
            },
        },

        {
            title = "Skin",
            blocks = {
                { type = "paragraph", text = "**BazBars > Skin** sets the colors of panels, borders and bars." },
                { type = "list", items = {
                    "**Skin** picks one of the shipped looks.",
                    "**Fill** picks the texture inside bars like the XP bar.",
                    "**Borders** are built from bands. Change their thickness and color, add more, or remove them all.",
                    "Below that, every color can be changed one by one.",
                    "**Export** and **Import** share a skin as text. **Reset colors** goes back to the skin's own colors.",
                } },
                { type = "note", style = "info", text = "Changing any color puts you on your own custom skin. The shipped skins are never overwritten. Some colors only update after a reload." },
            },
        },

        {
            title = "Error reports",
            blocks = {
                { type = "paragraph", text = "BazBars keeps a record of any Lua errors it runs into, so you can send them in with a bug report. Include your game version too." },
                { type = "table", columns = { "Command", "What it does" }, rows = {
                    { "/bb errors", "Opens the report window. Use **Copy all** to grab everything at once." },
                    { "/bb errors <number>", "Opens one report." },
                    { "/bb errors status", "Says how many reports are kept." },
                    { "/bb errors clear", "Deletes them all." },
                } },
                { type = "note", style = "tip", text = "If you use BugGrabber, BazBars reads errors from it instead of catching them twice." },
            },
        },

        {
            title = "Slash commands",
            blocks = {
                { type = "paragraph", text = "**/bb** and **/bazbars** are the same, and both take every command below." },
                { type = "table", columns = { "Command", "What it does" }, rows = {
                    { "/bb", "Opens settings." },
                    { "/bb help", "Lists every command in chat." },
                    { "/bb edit", "Opens or closes BazBars Edit Mode." },
                    { "/bb profiles", "Opens the Profiles tab." },
                    { "/bb bags", "Opens the Bag Bar settings." },
                    { "/bb micro", "Opens the Micro Menu settings." },
                    { "/bb xp", "Opens the XP Bar settings." },
                    { "/bb errors", "Opens error reports." },
                    { "/bb create [cols] [rows]", "Makes an action bar. Six across and one down if you leave out the size." },
                    { "/bb delete <id>", "Deletes an action bar. **remove** works too." },
                    { "/bb duplicate <id>", "Copies a bar with everything on it. **dup** and **copy** work too." },
                    { "/bb export <id>", "Shows a bar as a string you can share." },
                    { "/bb import [string]", "Imports a bar. With no string, opens a box to paste into." },
                    { "/bb scale <id> <value>", "Sets a bar's icon size. **1** is normal, **1.5** is half again as big." },
                    { "/bb padding <id> <pixels>", "Sets the gap between a bar's buttons. **spacing** works too." },
                    { "/bb reset", "Removes every action bar in this profile, then asks to reload." },
                } },
                { type = "paragraph", text = "A bar's id is the number in its name, like the 3 in Bar 3." },
                { type = "note", style = "warning", text = "If another addon also runs action bars and uses /bb, turn off its bars and micro menu and reload. Otherwise the two fight over /bb and over Blizzard's bars." },
            },
        },
    },
})

---------------------------------------------------------------------------
-- Action bars
---------------------------------------------------------------------------

BazBars:RegisterUserGuide("Bars", {
    title = "Bars",
    intro = "Action bars you build yourself, holding anything you can pick "
        .. "up, and not spending a single one of the game's own action slots.",

    pages = {
        {
            title = "What it does",
            blocks = {
                { type = "paragraph", text = "These bars don't use the game's 120 action slots. The same spell can be on a Blizzard bar and on one of these at once, so you never have to move something to make room." },
                { type = "list", items = {
                    "**As many bars as you want**, each up to 24 by 24.",
                    "**The game's own look**: cooldown sweeps, proc glows and range tinting.",
                    "**Quick Keybind**: hover a button, press a key, done.",
                    "**Macro text per button**, with #showtooltip.",
                    "**Flyouts**: one slot holding a group of actions.",
                    "**Import and export** a bar as a string you can share.",
                    "**Masque** skinning per bar, if you have Masque.",
                } },
                { type = "note", style = "tip", text = "Bar-wide settings are on **Bars > General** and **Bars > Advanced**. Each bar's own settings are in BazBars Edit Mode (**/bb edit**)." },
            },
        },

        {
            title = "Making a bar",
            blocks = {
                { type = "list", items = {
                    "Open BazBars Edit Mode with **/bb edit**.",
                    "Click **Create** at the bottom of the panel and pick **Action bar**.",
                    "The new bar appears in the middle of the screen. Drag it where you want it.",
                } },
                { type = "paragraph", text = "Other ways: **/bb create 6 2** makes a bar six across and two down, and right-clicking the launcher makes one too." },
                { type = "h3", text = "Or drop something on the screen" },
                { type = "paragraph", text = "Turn on **Drop on the world to make a bar** on Bars > General. Then drag a spell out of your spellbook and let go anywhere: a bar appears there holding it." },
                { type = "list", items = {
                    "Spells, macros, mounts, equipment sets and flyouts all work this way.",
                    "Drop it beside a bar you already have and it **joins that bar** instead. A ghost slot shows where it will land.",
                    "Items are left alone. Dropping an item on the world still asks to destroy it, as the game intends.",
                    "Pulling something off a bar and dropping it still just clears the slot.",
                } },
                { type = "note", style = "info", text = "Drop to make a bar is off until you turn it on. It does nothing in combat." },
            },
        },

        {
            title = "Putting things on it",
            blocks = {
                { type = "paragraph", text = "Drag almost anything onto a slot." },
                { type = "table", columns = { "What", "Notes" }, rows = {
                    { "Spells", "From your spellbook." },
                    { "Items", "From your bags. The button shows how many you have, and updates as you loot and use them." },
                    { "Macros", "From the macro window. The name shows under the icon." },
                    { "Equipment sets", "From the character pane." },
                    { "Mounts", "On clients with a mount journal, including Random Favorite Mount." },
                    { "Flyouts", "On clients that have them, the game's own spellbook flyouts, like Mage portals." },
                } },
                { type = "paragraph", text = "Toys and battle pets can't go on these bars." },
                { type = "h3", text = "Taking things off" },
                { type = "list", items = {
                    "**Shift and drag** a button off the bar.",
                    "**Shift and right-click** a slot for its menu, which has **Clear button**. **Delete this bar** is at the bottom, behind a confirm.",
                } },
                { type = "note", style = "tip", text = "Losing buttons by accident? Turn on **Drag buttons only while Shift is held** on Bars > General. Or turn on a bar's own **Lock Buttons** to stop all dragging on that bar." },
            },
        },

        {
            title = "Filled in for you",
            blocks = {
                { type = "paragraph", text = "Two optional switches on **Bars > Advanced** can place your abilities for you. Both start off." },
                { type = "table", columns = { "Setting", "What it does" }, rows = {
                    { "Put a new character's abilities on the bars", "On a new character's first login, forms, stances, auras and stealth go on one bar and everything else fills the rest." },
                    { "Add newly learned spells to the first empty slot", "Each spell you learn takes the first empty slot." },
                    { "Fill empty slots", "Places every ability you know that isn't on a bar yet, right now." },
                } },
                { type = "paragraph", text = "A new rank of a spell you already have just casts from the same button." },
                { type = "note", style = "info", text = "Spells your character doesn't know are always cleared from the bars, at login and after a respec. Flyouts only lose the unknown spell, not the whole group." },
            },
        },

        {
            title = "Flyouts",
            blocks = {
                { type = "paragraph", text = "One slot holding several actions. Left-click casts one of them; right-click opens the rest." },
                { type = "paragraph", text = "Use it for things you want close but not spread over six slots: portals, aspects, summons, totems, food and water. A small arrow shows which way the grid opens." },
                { type = "h3", text = "Making one" },
                { type = "list", items = {
                    "**Shift and right-click** an empty slot and choose **Create a flyout here**.",
                    "The grid opens at once. Drag spells, items or macros into its squares.",
                    "**Right-click** the slot any time to open or close it.",
                } },
                { type = "paragraph", text = "Anything a bar slot takes can go in a flyout. Squares stay where you put things, and empty squares stay empty." },
                { type = "h3", text = "What the button casts" },
                { type = "table", columns = { "You do this", "It does this" }, rows = {
                    { "Left-click the slot", "Casts whatever it's set to." },
                    { "Left-click a square", "Casts that one, and the slot switches to it." },
                    { "Right-click a square", "Pins it, so the slot always casts that one." },
                    { "Right-click it again", "Unpins it. The slot goes back to whatever you used last." },
                    { "Drag a square out", "Takes that action off the grid." },
                } },
                { type = "h3", text = "Shape" },
                { type = "paragraph", text = "**Shift and right-click** the slot for its menu:" },
                { type = "list", items = {
                    "**Opens toward**: up, down, left or right.",
                    "**Rows** (up to 4) and **Columns** (up to 8).",
                    "**Button casts**: the pinned action, or whatever you used last.",
                    "**Clear button** removes the whole flyout.",
                } },
                { type = "note", style = "tip", text = "A flyout near the bottom of the screen works best opening up, and one near the right edge opening left." },
            },
        },

        {
            title = "Setting a bar up",
            blocks = {
                { type = "paragraph", text = "In BazBars Edit Mode, click a bar. Its settings fill the panel, grouped into sections." },
                { type = "h3", text = "Layout" },
                { type = "table", columns = { "Setting", "What it does" }, rows = {
                    { "Bar Name", "What the bar is called in lists and menus." },
                    { "Orientation", "Horizontal or Vertical." },
                    { "# of Rows / # of Icons", "The size of the grid, up to 24 by 24." },
                    { "Icon Size", "How large the buttons are, from 50% to 250%." },
                    { "Icon Padding", "The gap between buttons." },
                    { "Nudge", "Moves the bar one pixel per click." },
                    { "Match Parent Width / Dock Gap", "For docked bars. See Getting Started > Docking." },
                } },
                { type = "h3", text = "Appearance" },
                { type = "table", columns = { "Setting", "What it does" }, rows = {
                    { "Always Show Buttons", "Empty slots stay visible." },
                    { "Background Panel", "A dark panel behind the whole bar, like a flyout's. Off by default." },
                    { "Chamfered Panel Corners", "Clips the panel's corners to match the buttons. Needs Background Panel." },
                    { "Show Slot Art", "The frame behind each button." },
                    { "Bar Opacity", "How solid the whole bar is." },
                    { "Mouseover Fade", "The bar fades until your pointer is on it." },
                    { "Faded Opacity", "How faded it gets. 0% hides it completely." },
                    { "Side Endcaps", "None, Alliance Gryphons or Horde Wyverns on the ends." },
                    { "Scale Endcaps with Bar Height", "Keeps the endcaps in proportion as buttons grow." },
                    { "Endcap Size", "Their size, when they aren't scaling themselves." },
                    { "Endcap Spacing", "Moves both endcaps out (positive) or in (negative)." },
                    { "Endcap Vertical Offset", "Moves both endcaps up (positive) or down (negative)." },
                } },
                { type = "note", style = "info", text = "Bars stay fully visible in BazBars Edit Mode, even when faded or hidden, so you can always find them." },
                { type = "h3", text = "When it shows" },
                { type = "paragraph", text = "**Bar Visible** picks when the bar is shown: Always Visible, In Combat, Out of Combat, With Target, or While Shift is held." },
                { type = "paragraph", text = "For anything else, pick **Custom** and type a macro condition in the **Show When** box. Anything the game's macro conditions understand works:" },
                { type = "code", text = "[combat] show; hide" },
                { type = "paragraph", text = "So **[stance:1]**, **[group]**, **[mod:shift]**, **[stealth]** and the rest all work. Empty means always." },
                { type = "h3", text = "Behavior" },
                { type = "table", columns = { "Setting", "What it does" }, rows = {
                    { "Show Macro Names", "Macro names under their icons, on this bar." },
                    { "Lock Buttons", "Nothing can be dragged off or swapped." },
                    { "Right-Click Self-Cast", "Right-click uses a helpful spell or item on you. Already on for every bar while **Right-click to cast on yourself** is on under General." },
                    { "Click-Through", "The buttons ignore the mouse. Cooldowns, range tinting and glows still show." },
                } },
                { type = "h3", text = "Actions" },
                { type = "table", columns = { "Action", "What it does" }, rows = {
                    { "Revert Changes", "Undoes everything since you selected the bar." },
                    { "Reset Position", "Back to the middle of the screen." },
                    { "Quick Keybind Mode", "Bind keys by hovering. See Keybinds." },
                    { "Edit Button Macrotext", "Write macro text onto one button. Click the button, then type. **#showtooltip SpellName** on the first line sets the icon." },
                    { "BazBars Settings", "Opens the BazBars settings." },
                    { "Export Bar Config", "The bar as a string you can share." },
                    { "Duplicate This Bar", "A copy with every button on it." },
                    { "Undock", "Lets a docked bar float again." },
                    { "Delete This Bar", "Removes the bar and its buttons, after asking." },
                } },
            },
        },

        {
            title = "Keybinds",
            blocks = {
                { type = "paragraph", text = "Pick **Quick Keybind Mode** from a bar's Actions. Hover a button and press the key you want." },
                { type = "list", items = {
                    "Keys with modifiers work: Shift+E, Ctrl+1 and so on.",
                    "Middle mouse, mouse 4 and mouse 5 work too. Left and right clicks press the button.",
                    "Escape while hovering a button clears its binding.",
                    "**Okay** applies the changes. In combat, click it again after the fight.",
                    "**Cancel** or Escape away from a button discards all pending changes.",
                    "**Reset To Default** asks before clearing the draft. Click **Okay** to save the reset.",
                } },
                { type = "note", style = "warning", text = "If the key already has a game command, **Okay removes that binding** and chat tells you which one. Clearing the BazBars binding later doesn't bring it back. Set it again in the game's Key Bindings." },
                { type = "paragraph", text = "Bindings belong to your profile, so switching profile switches them. **Show keybind text** on Bars > General shows the key on the button." },
            },
        },

        {
            title = "Settings for every bar",
            blocks = {
                { type = "paragraph", text = "**Bars > General** holds what applies to all action bars." },
                { type = "h3", text = "Blizzard UI" },
                { type = "table", columns = { "Setting", "What it does" }, rows = {
                    { "Blizzard action bars", "**Show all**, **Hide main bar**, or **Hide all action bars** (the main bar and bars 2 to 8). Their keybindings still work." },
                    { "Hide main bar artwork", "Keeps Blizzard's main bar buttons and hides the gryphons and frame." },
                    { "Hide Blizzard's stance bar", "Hides the stance and shapeshift buttons. Off by default." },
                    { "Show Blizzard's reputation bar", "Keeps the watched reputation bar visible." },
                } },
                { type = "paragraph", text = "Changes made in combat wait until combat ends. The bag bar, micro menu and XP bar each choose between BazBars and Blizzard on their own tabs." },
                { type = "h3", text = "Action buttons" },
                { type = "table", columns = { "Setting", "What it does" }, rows = {
                    { "Tint the whole button when out of range", "Off tints only the keybind text." },
                    { "Show keybind text", "The key in the corner of each button." },
                    { "Show macro names on new bars", "The starting choice for new bars. Each bar has its own Show Macro Names." },
                    { "Drag buttons only while Shift is held", "A plain drag does nothing, so nothing comes off by accident." },
                    { "Drop on the world to make a bar", "See Making a bar." },
                    { "Right-click to cast on yourself", "Right-click a spell or item on any bar to use it on yourself. Left-click is unchanged, and flyouts keep their right-click menu. Off by default." },
                    { "Show tooltips", "Tooltips on hover." },
                    { "Tooltip position", "Bottom right of the screen, or next to the button." },
                } },
                { type = "h3", text = "All action bars" },
                { type = "paragraph", text = "Four switches force one value on every bar: **Same icon size on every bar**, **Same icon padding on every bar**, **Same opacity on every bar** and **Same slot art on every bar**. Each shows its value once turned on." },
                { type = "note", style = "info", text = "While one is on, that setting is grayed out on each bar. Turn it off and every bar goes back to its own value." },
                { type = "h3", text = "Advanced" },
                { type = "paragraph", text = "**Bars > Advanced** has the switches from Filled in for you, and **Cast on key down**. That's the game's own setting, so it changes Blizzard's bars too. On means buttons fire when you press, off means when you let go." },
                { type = "note", style = "warning", text = "With **Cast on key down** on, a plain click-drag casts before the drag starts. Hold Shift while dragging buttons." },
            },
        },

        {
            title = "Sharing a bar",
            blocks = {
                { type = "paragraph", text = "A bar exports as a string holding its size, buttons and settings. Paste it on any character to rebuild it." },
                { type = "h3", text = "Out" },
                { type = "list", items = {
                    "In BazBars Edit Mode, select the bar and pick **Export Bar Config**.",
                    "Or type **/bb export <id>**.",
                    "Copy the string from the box that opens.",
                } },
                { type = "h3", text = "In" },
                { type = "list", items = {
                    "**/bb import** opens an empty box. Paste and click Import.",
                    "**/bb import <string>** takes it straight from chat.",
                    "The new bar appears in the middle of the screen.",
                } },
                { type = "paragraph", text = "**Duplicate This Bar** or **/bb duplicate <id>** copies a bar on the spot, slightly offset from the original." },
            },
        },

        {
            title = "Handy tricks",
            blocks = {
                { type = "list", items = {
                    "**[combat] show; hide** in Show When gives you a bar that only appears in a fight.",
                    "Item buttons count your bags, so a bar of herbs, ore or potions doubles as a readout.",
                    "**Click-Through** plus **Mouseover Fade** makes a bar you watch rather than press.",
                    "A one-slot bar with Faded Opacity at 0% hides a button until you go looking for it.",
                } },
            },
        },
    },
})

---------------------------------------------------------------------------
-- Bag Bar
---------------------------------------------------------------------------

BazBars:RegisterUserGuide("BagBar", {
    title = "Bag Bar",
    intro = "Your backpack and bag buttons, arranged the way you like and moved anywhere.",

    pages = {
        {
            title = "What it is",
            blocks = {
                { type = "paragraph", text = "These are the game's real bag buttons, so clicks, tooltips and bag keybindings all work as usual. BazBars only arranges them." },
                { type = "paragraph", text = "Open the settings with **/bb bags**, or **Bars > Bag Bar**." },
                { type = "table", columns = { "Bag bar", "What you get" }, rows = {
                    { "BazBars", "A movable bar with the settings below." },
                    { "Blizzard default", "The game's own bag bar, as it was." },
                    { "Hidden", "No bag bar. Bag keys still open your bags." },
                } },
            },
        },

        {
            title = "Settings",
            blocks = {
                { type = "table", columns = { "Setting", "What it does" }, rows = {
                    { "Edit bag bar", "Opens BazBars Edit Mode with the bar selected." },
                    { "Orientation", "Horizontal or Vertical." },
                    { "Rows", "Wraps the buttons over up to four rows." },
                    { "Button size / Spacing", "How big the buttons are and the gap between them." },
                    { "Background panel", "A panel behind the bar." },
                    { "Chamfered panel corners", "Clips the panel's corners. Needs Background panel." },
                    { "Opacity", "How solid the bar is." },
                    { "Mouseover fade / Faded opacity", "Fades the bar until you point at it. 0% hides it completely." },
                    { "Backpack, Bag slot, Reagent bag, Keyring", "Show or hide each button. Only the ones your client has are listed." },
                } },
                { type = "note", style = "info", text = "Blizzard's own Edit Mode briefly puts the buttons back in their usual place. Close it and your BazBars layout returns." },
            },
        },
    },
})

---------------------------------------------------------------------------
-- Micro Menu
---------------------------------------------------------------------------

BazBars:RegisterUserGuide("MicroMenu", {
    title = "Micro Menu",
    intro = "The game's menu buttons - Character, Spellbook, Quest Log and the rest - on a bar you can move and restyle.",

    pages = {
        {
            title = "What it is",
            blocks = {
                { type = "paragraph", text = "These are the game's own buttons, so tooltips, alerts and their keybindings keep working. BazBars moves and draws them." },
                { type = "paragraph", text = "Open the settings with **/bb micro**, or **Bars > Micro Menu**." },
                { type = "table", columns = { "Micro menu", "What you get" }, rows = {
                    { "BazBars", "A movable bar with the settings below." },
                    { "Blizzard default", "The game's own layout." },
                    { "Hidden", "No micro menu. Panel keybindings still work." },
                } },
                { type = "note", style = "tip", text = "A new install fades the micro menu out until you hover at the top center of the screen. Turn off **Mouseover fade** to keep it in view." },
            },
        },

        {
            title = "Settings",
            blocks = {
                { type = "table", columns = { "Setting", "What it does" }, rows = {
                    { "Edit micro menu", "Opens BazBars Edit Mode with the menu selected." },
                    { "Orientation", "Horizontal or Vertical." },
                    { "Rows", "Wraps the buttons over up to four rows, filled evenly." },
                    { "Button size / Spacing", "How big the buttons are and the gap between them." },
                    { "BazBars skin", "Round icons with BazBars borders. Off keeps Blizzard's button art." },
                    { "Background panel", "A panel behind the menu." },
                    { "Chamfered panel corners", "Clips the panel's corners. Needs Background panel." },
                    { "Opacity", "How solid the menu is." },
                    { "Mouseover fade / Faded opacity", "Fades the menu until you point at it. 0% hides it completely." },
                    { "Button switches", "Show or hide each button. Only the buttons your client has are listed." },
                    { "Reset position", "Back to the top center of the screen." },
                } },
                { type = "note", style = "info", text = "Blizzard's own Edit Mode briefly puts the buttons back in their usual place. Close it and your BazBars layout returns. Move the menu in BazBars Edit Mode." },
            },
        },
    },
})

---------------------------------------------------------------------------
-- XP Bar
---------------------------------------------------------------------------

BazBars:RegisterUserGuide("XPBar", {
    title = "XP Bar",
    intro = "A movable experience bar with rested XP, segments and the text you want.",

    pages = {
        {
            title = "What it is",
            blocks = {
                { type = "paragraph", text = "Open the settings with **/bb xp**, or **Bars > XP Bar**." },
                { type = "paragraph", text = "**Use BazBars XP bar** is the one switch that matters. On uses this bar. Off goes back to Blizzard's default bar, and your BazBars settings are kept for later." },
                { type = "note", style = "info", text = "At maximum level the bar hides, unless you turn off **Hide at maximum level**. In BazBars Edit Mode it shows a preview so you can still place it." },
            },
        },

        {
            title = "Settings",
            blocks = {
                { type = "table", columns = { "Setting", "What it does" }, rows = {
                    { "Edit XP bar", "Opens BazBars Edit Mode with the bar selected." },
                    { "Width / Height", "The bar's size." },
                    { "Segments", "Tick marks across the bar, up to 20. 0 means none." },
                    { "Text", "Level, XP and percent; Percent; Current XP; Level; or Current / maximum XP." },
                    { "Show text", "Always, On hover, or Never." },
                    { "Show rested XP", "Shows your rested bonus ahead of the fill." },
                    { "Chamfered corners", "Clipped corners to match the buttons." },
                    { "Opacity", "How solid the bar is." },
                    { "Mouseover fade / Faded opacity", "Fades the bar until you point at it. 0% hides it completely." },
                    { "Hide at maximum level", "Hides the bar once you can't earn XP." },
                    { "Reset position", "Back to its starting spot." },
                } },
                { type = "note", style = "tip", text = "Dock the XP bar under an action bar and turn on **Match Parent Width**. It then stays exactly as wide as the bar above it." },
            },
        },
    },
})
