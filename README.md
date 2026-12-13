# QuestsStarts

A lightweight quest-discovery addon for World of Warcraft: Forever.

Keep Blizzard's quest tracking and add the missing discovery tools: where to pick up quests and how to prepare dungeon quest chains.

## UI principles

- Feel like a native part of Forever's UI.
- Use Blizzard's world map, quest icons, fonts, tooltips, controls, and waypoint behavior.
- Respect UI scale and localization.
- Group quests offered by the same starter where appropriate.
- Avoid a replacement quest tracker, objective tracking, permanent floating widgets, and a branded minimap button.
- Inspect Forever's existing layouts before choosing where dungeon preparation belongs.

## Planned features

- World-map pins for quest starts, filtered by known character eligibility and completion.
- Pickup tooltips with quest titles, levels, and starter information.
- Click-to-waypoint navigation where the client supports it.
- A native map filter for pickup markers.
- Dungeon quest preparation showing accepted, completed, available, and prerequisite-blocked quests.
- For blocked dungeon quests, show the prerequisite pickup that starts the chain.
- Treat unknown requirements and missing locations explicitly rather than inventing availability or coordinates.

## Data approach

The map uses one shared quest-log panel: **Quest Log**, **Zone Quests**,
**Dungeon Quests**, then **Spoken Lore**. The tabs replace that panel's contents
inside the map frame in both windowed and maximized layouts. Reopening the map
always selects Quest Log. Spoken Lore requires the enabled Spoken Places module.

Open the World Map inside a supported dungeon to see its layout.
Dungeon cards and entrance pins preview the map from outside. On multi-floor
maps, the dungeon breadcrumb opens a floor menu. The map follows detectable
floor changes and preserves a manual selection until the next change.
Wailing Caverns uses archived pre-4.1 Blizzard parchment artwork with the
Winding Chasm. Blackrock Spire uses Blizzard's original seven-sheet set,
including Upper Spire details and the Stadium floor that were missing from
the later Lower Spire art. See [Classic map resources](docs/classic-map-resources.md)
for provenance and remaining limitations.
The Ruins of Lordaeron surface uses a staged 28-layer foundation rebuild based on the client
minimap, with separately editable ground, architecture, seven shaded encounter areas, skull markers, and an entrance
whirlpool. The editable master and production notes are under art/Lordaeron-Rebuild-v5; placements are reference-based encounter areas rather than verified live spawn measurements. Encounter points
use the [tile registration notes](https://gist.github.com/psykzz/1daf01c36528a3b2a0430ffb0d7f1d17)
and [Hyjal's dungeon map](https://hyjal.cc/dungeons/ruins-of-lordaeron).
Excavation Site: Wetlands uses a separate 22-layer illustrated valley map with
four encounter markers, a shared entrance/exit portal, and a textured marsh.
Its client-tile trace, reference-derived placements, editable master and production
notes are under `art/ExcavationSite-v1`.
The other Forever dungeons use cropped minimap textures referenced by native
FileDataID. Separate interior floor art is still pending. Dungeons without quest
data are searchable in the Dungeon Quests list by name and use the same map
scope as the other cards.
The texture coordinates come from the
[WoW community listfile](https://github.com/wowdev/wow-listfile) and the assets
were checked against Forever build 1.60.1.70938.
Use the mouse wheel to zoom, drag to pan, and right-click to return to the
outdoor map. See the addon's third-party notices for artwork credits.

The World Map tracking menu has a **Repeatable Quests** checkbox for violet
quest offers. It's enabled by default and applies when **Quest Givers** is on.

Install the standalone [QuestieDB Forever release](https://github.com/Questie/QuestieDB/releases/latest) alongside QuestsStarts. Questie's UI is not required. QuestsStarts declares QuestieDB as a hard dependency and checks API contract 4 before initialization.

QuestieDB is the source of truth for quests, restrictions, NPCs, objects, items, pickups, and dungeon support data. There is no bundled database snapshot, local quest correction table, or quarantine list. Updates take effect after updating QuestieDB and reloading. QuestsStarts builds session-only indexes in scheduled batches, then applies its own player-state filters and presentation. Data is never fetched from the internet in game.

When a dungeon has no recorded entrance, QuestsStarts also checks the client's
dungeon-entrance and area-POI data. Client locations stay in memory and leave
QuestieDB unchanged. Entrance pins remain limited to zone maps; the missing-location
label remains only when neither source supplies usable coordinates.

Zone Quests covers the 50 configured world-zone/city maps; Dungeon Quests follows the complete dungeon map catalogue. Provider-backed entries include their quest chains and recorded entrances; map-only entries remain browsable when the provider has no records. Counts depend on the installed provider and character. The dungeon browser's **Current map** checkbox switches between local and world lists. **Browse all dungeons** clears that checkbox. Entrance markers appear only on their zone maps. Panels use opaque dark parchment, with spiderweb artwork for empty states.

Zone headers prefer the client's level range. Fallback ranges use the
[Kalimdor](https://www.60.tools/map/kalimdor) and
[Eastern Kingdoms](https://www.60.tools/map/eastern-kingdoms) client-data
summaries, with introductory zones starting at level 1. Headers use Blizzard
zone artwork where available and the continent loading screen elsewhere.

## First milestone

Build and validate quest-start pins in one zone before expanding coverage or adding dungeon preparation. Validate icon placement, native appearance, completion filtering, grouped tooltips, and waypoint behavior in game.

## Development workflow

- Keep editable source in this repository and deploy complete builds to the game's AddOns directory.
- The player can continue playing during development; running Lua does not automatically update when source files change.
- Announce when a complete build is ready, then use `/reload` to test ordinary file changes. Initial addon discovery may require a client restart.
- Keep account files, credentials, caches, and SavedVariables out of version control.
- Offline checks do not establish in-game rendering or gameplay correctness.

## Status

The addon includes Zone Quests checklists, searchable world, zone, and dungeon lists, pickup markers, and preparation for provider-backed dungeons:

- Live QuestieDB projections for configured world maps and dungeon quest chains. Entity names, restrictions, source locations and dependencies come directly from the installed provider.
- Native `QuestNormal` icons, map scaling, difficulty-colored grouped tooltips, and waypoint clicks. Entrance portals use the native minimap artwork without a halo; an additive highlight brightens the portal only while hovering a map entrance, without an outer ring. Dungeon-list portals are 24 pixels with a wider text gutter. Entrance frames remain alive during same-map quest refreshes so overlapping icons keep their stacking order.
- Independent checkboxes in Blizzard's existing world-map filter menu: **Quest Starts** for NPC/object givers, **Item Quest Starts** for chests and library books, and **Include Unverified Pickups** for uncertain requirements. Uncertain pickups are opt-in, with dimmed pins and `(?)` labels.
- Completion, active-log, level, race/class, prerequisite, exclusive, breadcrumb, and supported quest-state gates. Profession requirements now use the trained skill and base rank; reputation gates use absolute standing, including negative values. Minimum reputation is inclusive and maximum reputation is exclusive. Known failures stay hidden even with Include Unverified Pickups enabled. Missing faction data and incomplete/collapsed skill lists remain unverified rather than being guessed.
- Quest data refreshes on map/quest changes. Suppresses quest offers already drawn by Blizzard. While the map is visible, the dungeon panel and tab follow its movement-fade opacity.
- Nearby pickup locations share one pin at the current zoom. Its tooltip lists all givers; clicking opens a native quest selection menu and sets the chosen giver's exact waypoint. Zooming can separate the pins.
- Honors Blizzard's **Show quest levels**, **Quest difficulty color**, and **Low level quests** controls; refreshes when those settings change. The independent **Quest Starts** and **Item Quest Starts** toggles control their pickup types; `questPOI` controls accepted-quest objectives and does not suppress pickups.
- Ordinary quest recommendations above player level + 5 are hidden even if their minimum level is low. Existing minimum-level and class/race restrictions still apply.
- Holiday categories and the prototype's generic-seasonal pickup associations require an active server-calendar holiday. Winter present/New Year sub-windows are also checked. Inactive holidays cannot be revealed by the uncertain-pickups toggle.
- A native right-side dungeon tab sits below Spoken Places' story tab. With either panel open, both tabs sit beyond the open panel. Without Spoken, the dungeon tab occupies the first slot and hides while its own panel is open. Entrance markers remain an alternate entry point. A **Dungeon Entrances** filter toggles those markers independently of ordinary quest starts.
- The browser follows the current map and orders dungeon groups by your character's quest levels. Selecting a dungeon opens its map when available. Right-clicking returns to the outdoor map and its scoped dungeon list.
- Dungeon preparation uses the same `DefaultPanelFlatTemplate` shell as Spoken, without a portrait. It matches Spoken's dimensions and location. Selecting dungeons collapses the story through `SpokenPlaces:SetMapPanelCollapsed(true)`; selecting the story closes preparation and reopens the story. No Spoken files are edited. The existing collapsed preference reflects that selection. Closing the map collapses both companion panels. Reopen either panel from its tab.
- Recommended dungeon ranges appear in the browser and selected dungeon title. A matching native LFG recommendation takes precedence for RFC, WC, and SFK. Fallback bands are RFC 13–18, WC 17–24, SFK 22–30, BFD 24–32, RFK/Gnomeregan 29–38, Scarlet Monastery 30–46, and RFD 37–46. Scarlet Monastery is one checklist covering all four wings. These Classic Era bands are not confirmed for Forever and are separate from quest minimum levels and entrance restrictions. Reference: [ForeverChanges dungeon guide](https://foreverchanges.pro/dungeons).
- New Forever coverage: Ruins of Lordaeron (15–20), The Hall of Thanes (13–18), Excavation Site: Wetlands (24–29), and City of Dalaran (28–33). These recommendations use [Blizzard's published ranges](https://us.forums.blizzard.com/en/wow/t/krol%E2%80%99dok-stronghold/2349672), separately from quest eligibility. The linked community guide currently gives a different Excavation range; this addon uses the primary Blizzard announcement.
- Custom pickup and entrance markers keep hover input and route clicks through Blizzard's map canvas click handler. The map handles click-versus-drag detection; deferred actions run after Spoken's story click hook. Controller activation uses the entrance pin's click method. `/qs` reports map-click input and entrance activation counts. Long row titles wrap, header/list gutters align, and there are no footer hints. The user confirmed working map clicks and the latest tooltip appearance before this data expansion.
- Plain left clicks over an entrance also have a deferred input fallback for a covering map layer. Native dungeon/area-POI markers resolve by exact supported dungeon identity, including when their client coordinates differ from the exported marker. The fallback requires map focus, excludes drags/modifiers/other windows, and suppresses duplicate activation after a working Button click. This response to the reported zero-activation result needs live verification.
- The map filter contains toggles only; dungeon navigation uses the side tab. Addon-owned UI strings use colons, commas, parentheses, and simple hyphens rather than dot or en/em-dash separators.
- Instance quests are organized into **In Your Quest Log**, **Pick Up Before Entering**, **Pick Up Inside the Instance**, **Prerequisite Chains**, **Not Yet Available**, and **Completed**. Dungeon cards show loading-screen artwork with level ranges and completed/total progress overlaid. Chains show their ordered steps and completed history in single-line rows. Hover a step for its pickup and detailed status. Available pickups navigate directly and accepted quests open native quest details.
- Added Uldaman (41–51), Zul'Farrak (44–54), Maraudon (46–55), Sunken Temple (50–60), Blackrock Depths (52–60), Blackrock Spire (55–60), Dire Maul (54–60), Scholomance (58–60), and Stratholme (58–60). These are Classic Era fallback recommendations, unconfirmed for Forever. Spire and Dire Maul combine their wings. Shared Blackrock entrance markers open a dungeon choice menu without setting a waypoint.
- Source-backed pickup additions identify Crest of Lordaeron's container, Titan Relic's boss, Open the Maw's outdoor giver and prerequisite, and the carried blade for The Forging of Quel'Serrar. Rexxie Copperclutch has an area description but no exact coordinates. Legacy Gordok variant 1318 remains explicitly unverified. The source's missing Gnomeregan dependency 2955 remains unknown. No passive location capture is included.
- Known source quest records: RFC 6, Wailing Caverns 9, Shadowfang Keep 3, Blackfathom Deeps 12, Razorfen Kraul 6, Gnomeregan 27, Scarlet Monastery 8, and Razorfen Downs 7. Race/class filters remove incompatible quests, including those above the player's level. Source counts include faction variants, prerequisite steps, and repeatable variants, and do not establish complete live Forever coverage. Membership resolves alternate area IDs, including RFK's 1717 and Gnomeregan's 133.
- Inside pickups include Maur Grimtotem in RFC, Willix in RFK, Vorrel in Scarlet Monastery, and item/object starters in other supported instances. Cross-instance pickups retain their actual location: **An Unholy Alliance** in RFD preparation identifies its Small Scroll source inside RFK.
- Forever dungeon membership and pickup locations come entirely from the provider. Unknown locations remain explicit rather than being guessed.
- Preparation includes pickups independently of general map-pin coverage. An inside-dungeon pickup is labelled with its dungeon and never assigned invented coordinates. Class/race restrictions and missing data remain explicit. AND/OR prerequisite semantics remain distinct.

The addon reads the installed provider for the current character. No per-class snapshots or local data corrections are compiled or shipped.

Offline behavioral, Lua syntax, XML parsing, and TOC checks pass. The user confirmed pickup rendering, overlap handling, and native filters working in game on 0.1.2. The new dungeon panel's layout, pickup navigation, expansion, and live quest-state updates are **pending in-game validation**. Holiday boundary behavior and settings persistence have not been independently established in game. See [the gameplay checklist](docs/testing.md).

### Build and test (PowerShell 7)

```powershell
./tools/setup-tests.ps1
./tools/build.ps1
./tools/test.ps1
./tools/deploy.ps1 -WhatIf
./tools/deploy.ps1
```

The test target in tools/provider-test-target.json selects a released provider for conformance checks. It is not a bundled runtime snapshot or a limit on player updates. setup-tests.ps1 downloads its source and checksum-verified Forever artifact; test.ps1 checks all nine classes in Source and Baked modes, then runs UI and filtering tests. No entity export is generated for the addon.

The deploy script writes only `QuestsStarts` beneath the specified AddOns directory, verifies copied hashes, and refuses an existing folder without its ownership marker. Install QuestieDB separately before deployment. The script removes the retired snapshot and provider license files from its own installation. It does not remove other addons or edit SavedVariables. Change its destination with `-AddOnsPath` for an isolated test installation.

### GitHub releases

Publish only when the repository owner explicitly requests a release. Commits and pushes are independent of this process.

For a release, select **Actions → Release QuestsStarts → Run workflow** on `master` and enter the manifest version and user-visible release notes. The workflow checks the version, tests the selected released QuestieDB provider, checks the packaged files against the selected commit, and runs the offline tests. It publishes the ZIP and `release.json` on a stable release tagged `v<version>`. For updates, use a version higher than the previous release.

To verify the package locally, run `./tools/package.ps1` with PowerShell 7. It writes both files to `dist/v<version>/`. The addon's `X-GitHub` metadata gives AddonUpdater the repository URL, and `release.json` tells it which ZIP matches WoW Forever.

In game, use the dungeon side tab or a dungeon entrance marker. `/qs dungeon` remains an alternate entry point; the native map filter menu controls marker visibility. `/qs` reports pickup diagnostics, entrance counts, and entrance activations; `/qs off` and `/qs on` toggle quest-giver markers; use the map filter to toggle item-source markers independently. No quest is accepted, abandoned, or completed by the addon.

### Current limitations

- Dedicated raid entrances and raid preparation checklists are not included. Ordinary eligible quest-start pins can include raid-related quests, and dungeon prerequisite chains can refer to raid steps.

- General pickup pins remain limited to configured zone/city maps. Continent/world maps, instance interiors and battlegrounds do not receive general pickup pins. Enable native Low level quests to inspect an unvisited starting zone.
- Dungeon preparation follows the map catalogue, including dungeons with no quests for the current character. Membership comes from provider categories and aliases; missing or unclassified quests may be absent. Entrance markers stay on their zone maps.
- Item-started quest markers cover recorded NPC drops and object/container sources, including nested containers, on supported world maps. Each source has one recorded spawn per map; this is a source location, not a guaranteed drop or an inferred area center. Vendor purchases, reward-only items, unrecorded sources, phased points, and invalid coordinates are omitted. Inside-instance sources remain in preparation lists.
- Specialization, spell, unclassified event requirements, and unavailable profession/reputation state remain unverified and hidden by default. Opt-in uncertain markers do not establish eligibility. Identified seasonal pickups remain hidden until their holiday is confirmed active.
- Completed repeatable quests are conservatively hidden; daily/reset availability is not implemented.
- English fallback UI/data only for now; cached native quest titles use the client's locale. Holiday names are matched to the English server calendar; unrecognized/localized or unavailable holiday data stays hidden. Other translations and localization QA remain open.
- Source data may omit new Forever quests or retain inaccurate locations/requirements. No claim of complete coverage.
- SavedVariables persistence and initial addon discovery need verification on the installed client.

Source references for native integration: Blizzard's Forever [map pin lifecycle](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_MapCanvas/Blizzard_MapCanvas.lua), [quest-offer pins](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_SharedMapDataProviders/QuestOfferDataProvider.lua), and [map filter menu](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_WorldMap/Blizzard_WorldMapTemplates.lua).
