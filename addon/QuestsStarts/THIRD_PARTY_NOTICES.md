# QuestieDB integration

QuestieDB is a separately installed dependency maintained by Questie contributors:
https://github.com/Questie/QuestieDB

QuestsStarts reads its public LibQuestieDB API and builds session-only map and dungeon indexes. No quest database snapshot, provider runtime, local data corrections, or provider license files are bundled. QuestieDB owns entity facts and its own licensing/provenance notices. Filtering, presentation, and derived indexes belong to QuestsStarts.

## Classic dungeon maps

The illustrated Ruins of Lordaeron surface uses Blizzard map symbols isolated
from Stratholme's Crusader's Square and Blackrock Depths' Detention Block.
The current parchment and architectural painting are generated original assets
using Blizzard Classic maps as style references and client minimap tiles as layout
references. Baked lettering uses the game Friz face; no font file ships in the addon.

The Excavation Site: Wetlands illustration is original generated artwork traced
from the client's minimap geography, with native Blizzard skull/portal stamps and
baked game-font lettering. Atlas-Forever and Hyjal provided geographic/encounter
reference data only. No Atlas or Santiago Reyes map pixels are included in its
painted terrain or exported addon textures. Full production references are recorded
in `art/ExcavationSite-v1/production-notes.md` in the source repository.

The unchanged Ragefire Chasm, Razorfen Kraul, and Scholomance map tiles are from
`Media/Dungeons/Ragefire_Old`, `RazorfenKraul_Old`, and `Scholomance_Old` in YanHuo's
[ClassicDungeonMaps Forever release 9567661](https://www.curseforge.com/wow/addons/classicdungeonmaps/files/9567661).
Native map tile paths and floor subzone associations were checked against the same release.
The bundled Wailing Caverns and Blackrock Spire BLP tiles are archived Blizzard
parchment artwork obtained from Trimitor's WDM-patch archive, commit
`5e7e9d1957211f40c9636a9f417901d153b40d4d`:
https://github.com/Trimitor/WDM-patch/tree/5e7e9d1957211f40c9636a9f417901d153b40d4d/Stable/enUS/Interface/WorldMap

Wailing Caverns is the pre-4.1 layout. Blackrock Spire is the original seven-sheet
set, before the later Upper/Lower Spire artwork split. All 96 BLP files are copied
unchanged from the archive. `Maps/ClassicBlizzardSources.json` records their
individual source URLs, upstream Git blob IDs and SHA-256 hashes. The archive is
maintained by Trimitor; the artwork belongs to Blizzard Entertainment. No WDM
runtime or client patch is included or installed. Its fan-created additional
Sunken Temple floors are not included.
The remaining artwork is referenced from the installed client.
World of Warcraft artwork belongs to Blizzard Entertainment.
ClassicDungeonMaps is distributed under the MIT License.

Copyright (c) YanHuo (ClassicDungeonMaps)

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
