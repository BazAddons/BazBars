# 072 — Retail look

- On Retail, bar and aura borders are gray instead of gold, to match Retail's own frames. Forever looks the same as before.
- The settings window is gray on Retail too.
- Works with Retail 12.1.7.
- Now under the MIT License.

# 071 — Aura bars

- Buff and debuff bars: your buffs and debuffs, and your target's, in rows you place yourself or dock to a bar, the same way BazBars' own bars move and dock. Right-click one of your buffs to cancel it, hover for its tooltip, and see time left and stack counts. Make more rows in Edit Mode or on the Auras settings page. /bazauras opens their settings.
- Error reports are now shared with the other Baz addons: /bb errors still shows them, in a new report window, and reports you saved before are kept.
- The user manual covers everything BazBars does: the bag bar, micro menu, XP bar, docking, profiles and every slash command.

# 070 — Round collapse buttons

- Edit Mode settings sections fold with the game's round collapse button, the one its quest log uses, and it lights up when you point at it.

# 069 — Settings and look, kept in step

- The minimap button can now be dragged around the minimap or moved into the addon compartment. Left-click settings, right-click new bar and middle-click Edit Mode stay, and its position is kept.
- The interface font list is sorted, with the game's font first.
- Tidier wording throughout settings and messages.

# 068 — First-install layout and flyouts

- New installations start with a 16-slot main bar, a six-column, two-row bar above it, and a single hover slot at the upper left.
- The XP bar matches the main bar's width. The micro menu appears on hover at the top center. Existing players keep their layouts and assignments.
- Flyouts follow their bar's chamfered corners and honor the selected column count when resizing. Pinned and last-used actions follow their slots.
- Removed the combat reload popup. BazBars reports delayed setup in chat and finishes when combat ends.

# 067 — Main General tab

- Added General beside Profiles at the main BazBars settings entry.
- Exposed launcher placement, snapping, interface font, Edit bars and a Bar settings shortcut there.
- Open the main General tab from /bb and the launcher; /bb profiles opens Profiles directly.

# 066 — Launcher placement

- Added Settings launcher choices in General: Minimap button, Addon compartment menu, or Off.
- Reused the same embedded launcher controller as BazGPS; each addon keeps its own choice.
- Preserved the previous minimap-button hide setting on upgrade.

# 065 — BazBars icon and shared settings

- Shared the existing settings renderer with BazGPS through the embedded BazSettings library; tabs and saved options remain unchanged.

- Restored BazBars' built-in game icon in the addon list, action-bar settings and minimap button.
- Desaturated out-of-range icons before tinting them red, preserving artwork detail consistently across spell colors. Normal colors return in range.

# 064 — Native XP fill opacity

- Fixed the XP fill bleeding into chamfered corners; confirmed visually in Forever.
- Suppressed the native rectangular fill at its owning StatusBar, preventing the client from restoring alpha=1 underneath chamfered fills.
- Restored native color when switching back to square corners or native value rendering.
- Added a regression check that simulates the client's deferred color refresh.

# 063 — XP chamfer rendering (local test)

- Replaced collapsed triangle textures with bounded trapezoid sections for XP fills, rested overlays, ticks and sheen.
- Added regression checks for texture bounds and non-degenerate rendering geometry at near-empty and near-full values.

# 062 — Self-contained rebuild

- Rebuilt BazBars for Retail and Forever; no other addon is required.
- Added editable bag, micro-menu and XP bars with docking, fading and chamfered frames.
- Added Blizzard bar visibility controls and corrected action-bar spacing and endcaps.
- Saved settings now use BazBarsStandaloneDB. Legacy BazBarsDB is preserved; recognizable profiles migrate once, but some old formats need a new layout.
- Toy and battle-pet action handlers from the previous implementation are not included.

- Added Match Parent Width for children docked above or below a parent.
- Clipped XP fills, rested overlays, ticks and sheen to the chamfered interior.
- Consolidated General settings and moved automatic placement/cast timing to Advanced.
- Added clear BazBars / Blizzard default / Hidden choices for bag and micro-menu bars.
- Made macro labels independent per bar, with a default for newly created bars.
- Registered the bundled font as BazBars DorisPP with optional LibSharedMedia.

# 061-preview

- Rebuilt with its own embedded framework; no other addon is required.
- Gave BazBars its own globals, frames, settings, commands and assets.
- Added standalone profiles, settings, error reports and minimap controls.
- Kept legacy saved data intact, with conservative profile migration.
- Made automatic spell placement and world-drop bar creation opt-in.
- Removed an obsolete cast-on-key-up prompt; buttons respect the game's cast timing setting. Corrected settings and manual text.
- Added a settings toggle to hide all eight Blizzard action bars, alongside main-bar-only and artwork-only controls.
- Fixed profile switching.
- Added independent bag bar and micro menu visibility controls, saved per profile and deferred during combat.
- Fixed squished endcaps by preserving each gryphon or wyvern atlas region's native aspect ratio at every size.
- Added per-bar Endcap Spacing in Edit Mode, from -100 to +200 pixels, with live symmetric positioning.
- Added Endcap Vertical Offset to move both endcaps up or down together, from -100 to +100 pixels.
- Corrected native buttons appearing too high inside background panels by accounting for the atlas's uneven shadow space; Masque layouts keep their own alignment.
- Applied the corresponding horizontal correction so native button artwork has equal left and right panel margins.
- Added the Micro Menu as a BazBars bar with Edit Mode positioning, layout, skin, opacity and individual button settings.
- Added an editor handoff: Blizzard's Edit Mode temporarily gets its buttons back, then BazBars restores its own saved layout.
- Added optional chamfered background panel corners for action bars and the micro menu.
- Shortened the Fill empty slots button label and moved its explanation into the description.
- Added micro menu mouseover fading with adjustable faded opacity, and exposed faded opacity for action bars too. Both stay fully visible in Edit Mode.
- Made mouseover fades reach their exact target within 0.25 seconds, preventing lingering faint outlines at 0% faded opacity.
- Added Show Macro Names under each action bar's Behavior settings; global visibility changes respect the per-bar choice.
- Added a managed XP bar with Edit Mode positioning, rested XP, text formats, fading and native editor handoff.
- Made Use BazBars XP bar the single XP toggle: off always restores Blizzard's default, regardless of the old stock-bar hide setting.
- Connected action, micro menu and XP bars to the docking engine, with edge previews, saved attachments, adjustable gaps and Alt to bypass docking.
- Added a configurable bag bar with the same shared editor, docking, fading, opacity and panel behaviors. Preserved Hide bag bar and added a native-editor handoff.
- Added chamfered XP frames and fixed default XP suppression for modern status-bar containers without suppressing reputation slots.
