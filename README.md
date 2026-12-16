# BazBars

[![Forever 1.60.1](https://img.shields.io/badge/Forever-1.60.1-c69b3a)](https://www.curseforge.com/wow/addons/bazbars) [![Retail 12.1.7](https://img.shields.io/badge/Retail-12.1.7-0074e0)](https://www.curseforge.com/wow/addons/bazbars) [![Latest Release](https://img.shields.io/github/release-date/BazAddons/BazBars?label=Latest%20Release&color=2ea44f)](https://github.com/BazAddons/BazBars/releases/latest) [![website bazaddons.com](https://img.shields.io/badge/website-bazaddons.com-e8590c)](https://bazaddons.com)

Action bars for Retail and Forever, with nothing else to install.
Masque is optional.

Extract the ZIP into `Interface/AddOns` so the entry point is
`Interface/AddOns/BazBars/BazBars.toc`, replacing the existing BazBars folder.
Back up your old BazBars folder and saved variables before upgrading.

- `/bb` or `/bazbars`: settings and the built-in bar manual.
- `/bb edit`: move bars and open each bar's inspector.
- `/bb create 6 2`: make a six-column, two-row bar.
- `/bb profiles`: profiles, with independent layouts and keybindings.
- `/bb errors`: local error reports.
- Minimap: left-click settings, right-click create, middle-click Edit Mode.

Includes secure action buttons, custom flyouts, a macro editor,
drag-to-create option, range and cooldown displays, per-character button
assignments, import/export and quick keybinding. Toy and battle-pet action
handlers from the older BazBars are not included.

On first install, BazBars shows a 16-slot main bar at bottom center, a two-row
bar above it, and a single hover slot at the upper left. The XP bar sits below
the main bar and the micro menu appears when you hover at the top center.
Blizzard's action bars and bag bar start hidden. To populate the new slots
from your character's spellbook, choose **Bars > Advanced > Fill empty slots**.

Settings live in `BazBarsStandaloneDB`, errors in `BazBarsDevDB`. The older
`BazBarsDB` remains saved and is never changed by migration. Profiles with a
recognizable bars section are copied once into the new database. Other legacy
formats cannot be migrated automatically.

The Micro Menu tab provides layout, rows, button size, spacing, round or native
artwork, opacity, a background and individual button visibility. Move it in
`/bb edit` alongside action bars. Choose BazBars, Blizzard default or Hidden on
that page. Blizzard's Edit Mode temporarily takes the
buttons back; closing it restores the BazBars layout and saved position.
Action bars and the Micro Menu also offer Mouseover Fade and Faded Opacity.
Set faded opacity to 0% to disappear until hovered. Edit Mode keeps them visible.
The XP Bar tab controls a movable bar with rested XP,
text formats, dimensions, segments, fading and hiding at maximum level. `/bb xp`
opens its settings. Blizzard Edit Mode temporarily restores the stock XP bar.
"Use BazBars XP bar" is the single XP selection: on uses ours, off restores
Blizzard's default. Custom settings stay saved while the default bar is selected.
The Bag Bar tab (`/bb bags`) lets you arrange Blizzard's actual backpack and bag
buttons horizontally or vertically, choose rows, size and spacing, and set
opacity, fading, a panel, chamfered corners and individual button visibility.
Choose BazBars, Blizzard default or Hidden on that page. Normal Blizzard Edit Mode
temporarily returns the buttons to the stock layout, just like the micro menu.

All four bar types dock in BazBars Edit Mode: drag near another bar's edge and
release when the green landing line appears. Attached bars follow their host
and save with the profile. Dock Gap changes the spacing; Undock makes a bar
float again. Match Parent Width fits a child above or below its parent and
follows parent resizing. Hold Alt during a drag to bypass docking, or switch
off Snap bars together under General. Button size is unchanged by matching.

The main BazBars entry has **General** and **Profiles** tabs. General holds
the Settings launcher, snapping, interface-font settings, Edit bars and a
shortcut to the detailed Bar settings. `/bb` and the launcher open General;
`/bb profiles` opens Profiles directly.
Choose Minimap button, Addon compartment menu, or Off for the launcher;
`/bb` still opens settings in every mode. The menu option uses the minimap
button on clients without the compartment. Existing hidden buttons stay off
on upgrade. Advanced contains
optional automatic spell placement and the game-wide cast timing preference.
Macro-name visibility is per action bar; General only sets the default for new
bars. **Right-click to cast on yourself** under General makes right-clicking a
spell or item on any bar use it on you; each bar also has its own
Right-Click Self-Cast for when you want it on only some bars. The bundled font is registered as "BazBars DorisPP" with LibSharedMedia
when that optional library is available, including when another addon loads it later.

If another addon also runs action bars and `/bb`, turn off its bars and micro menu
and reload, or the two compete for `/bb` and Blizzard bar visibility.

Supports Retail and Forever. Automated checks cover both client branches;
please report in-game issues with the client version and any Lua error.

Copyright (C) 2026 Baz Studios LLC. MIT License; see LICENSE.
