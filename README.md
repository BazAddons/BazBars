# BazBars

A self-contained extraction of BazUI's action bars, for Retail and Forever.
No BazCore or BazUI installation is required. Masque is optional.

Settings bundle the shared BazSettings renderer also used by BazGPS. Tabs,
controls and User Manual pages come from one implementation; each addon keeps
its own settings and works without the other installed.

Extract the ZIP into `Interface/AddOns` so the entry point is
`Interface/AddOns/BazBars/BazBars.toc`, replacing the existing BazBars folder.
Back up your old BazBars folder and saved variables before upgrading.

- `/bb` or `/bazbars`: settings and the built-in bar manual.
- `/bb edit`: move bars and open each bar's inspector.
- `/bb create 6 2`: make a six-column, two-row bar.
- `/bb profiles`: profiles, with independent layouts and keybindings.
- `/bb errors`: local error reports.
- Minimap: left-click settings, right-click create, middle-click Edit Mode.

Includes BazUI's secure action buttons, custom flyouts, macro editor,
drag-to-create option, range and cooldown displays, per-character button
assignments, import/export and quick keybinding. Toy and battle-pet action
handlers from the older BazBars are not included in BazUI's extraction.

On first install, BazBars shows a 16-slot main bar at bottom center, a two-row
bar above it, and a single hover slot at the upper left. The XP bar sits below
the main bar and the micro menu appears when you hover at the top center.
Blizzard's action bars and bag bar start hidden. To populate the new slots
from your character's spellbook, choose **Bars > Advanced > Fill empty slots**.

Settings live in `BazBarsStandaloneDB`, errors in `BazBarsDevDB`. The older
`BazBarsDB` remains saved and is never changed by migration. Profiles with a
recognizable bars section are copied once into the new database. Other legacy
formats, including settings owned by BazCore, cannot be migrated automatically.
The original BazUI database is never read or modified.

The Micro Menu tab provides layout, rows, button size, spacing, round or native
artwork, opacity, a background and individual button visibility. Move it in
`/bb edit` alongside action bars. Choose BazBars, Blizzard default or Hidden on
that page. Blizzard's Edit Mode temporarily takes the
buttons back; closing it restores the BazBars layout and saved position.
Action bars and the Micro Menu also offer Mouseover Fade and Faded Opacity.
Set faded opacity to 0% to disappear until hovered. Edit Mode keeps them visible.
The XP Bar tab controls a movable bar using BazUI's XP renderer, with rested XP,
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
on upgrade, and BazGPS has its own independent choice. Advanced contains
optional automatic spell placement and the game-wide cast timing preference.
Macro-name visibility is per action bar; General only sets the default for new
bars. The bundled font is registered as "BazBars DorisPP" with LibSharedMedia
when that optional library is available, including when another addon loads it later.

When running alongside BazUI, disable BazUI's Bars and Micro Menu modules and reload. Both
addons otherwise compete for `/bb` and Blizzard bar visibility.

Supports Retail and Forever. Automated checks cover both client branches;
please report in-game issues with the client version and any Lua error.

All implementation code is extracted from the local BazUI checkout, with a
separate namespace and standalone wiring. `extraction.json` records source
hashes. Copyright (C) 2026 Baz Studios LLC. GPL-2.0-or-later; see LICENSE.
