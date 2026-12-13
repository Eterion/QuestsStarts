# The Drowned City: installed-client entrance inspection

Inspected on 13 December 2026: the locally installed **WoW Forever
1.60.1.71346**, `wowf`, enUS. This is a direct client-data inspection, separate
from the previous runtime-API fallback and QuestieDB's missing entrance record.

**Result:** the inspected client tables do not supply a verified exterior
entrance coordinate for The Drowned City. No new pin or guessed coordinate was
added. The installed addon remains `0.17.0-dev.16`.

## Direct findings

| Record | Observed value | Implication |
| --- | --- | --- |
| `Map.db2` ID 2970 | The Drowned City; area 16550 | Dungeon identity confirmed |
| Same map, `Corpse` / `CorpseMapID` | `(0, 0)` / `-1` | The potential exterior/corpse fallback is unset; it cannot locate the entrance |
| `AreaTable` ID 17853 | Sunken Hollow; internal zone name `TheDrownedCity`; parent area 33; world map 0 | Confirms an outdoor association with Stranglethorn Vale, without a position |
| `AreaPOI.db2` | No record named The Drowned City or Sunken Hollow, or assigned to areas 16550/17853 | No matching native entrance POI |
| `JournalInstance.db2` | Zero rows | No journal-instance entrance record to resolve |
| `LFGDungeons.db2` ID 3270 | The Drowned City; `MapID = 0` | Group-finder metadata gives no entrance position or useful instance-map link |
| `AreaTrigger.db2` | 333 decoded rows; none inside map 2970 | Outdoor triggers contain positions, but the inspected client tables supply no destination link identifying one as this entrance |

The map's corpse fields are **not proof of an entrance position**, even when
populated. Here they are entirely unset. Likewise, a named outdoor area or the
center of its terrain geometry would only give an approximate approach area,
not a verified portal.

## Extraction and coverage

The game archives were opened locally using CASCExplorer/CascLib, not an online
replacement game build. Extraction reported `Loaded wowf 1.60.1.71346`.
DBCD decoded the files with WoWDBDefs schemas for that build, then applied the
installed `DBCache.bin` overlay, whose header also identifies build **71346**.
The November temporary cache was excluded in favor of the current December cache.

An initial extraction omitted six encrypted Map records, including ID 2970.
The published [WoW TACT key list](https://github.com/wowdev/TACTKeys) supplied
the required keys. Re-extraction decoded all **81** Map rows, including 2970;
this conclusion does not mistake its previously zero-filled section for an
absent record. The same process recovered the five encrypted group-finder rows.
The current cache overlay did not provide an exterior position for map 2970.

`WorldMapArea.db2`, `UiMapPOI.db2` and `WorldSafeLocs.db2` were not available
under their listed FileDataIDs in this installed archive. They were not silently
treated as inspected empty tables.

[Inspection evidence](data/drowned-city-client-1.60.1.71346.json) contains the
selected records, table counts, extracted-file/schema/cache hashes and tool
revisions. Raw extracted files and the decoder are under the ignored
`work/client-data-tools/` directory. No game files or QuestieDB records were changed.

## Remaining source requirement

A reliable exact pin still needs either an authoritative server-side portal or
teleport destination association, or a verified observation of the exterior
entrance. The inspected client records alone cannot identify that position.
