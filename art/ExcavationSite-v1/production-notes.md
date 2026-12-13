# Excavation Site: Wetlands - artwork v1

The native map is Wetlands-native.png (1003x668). Wetlands.ora is a 22-layer,
1536x1024 editable OpenRaster master. Wetlands-master.png is its flattened image.
The 1024x768 padded preview supplies twelve uncompressed 24-bit TGA game tiles.

## Layout and reference coverage

Instance 2998 / area 16732. The raw seven-column/six-row client minimap grid has
37 available 512x512 tiles and five intentional empty cells; every source hash is
stored in references/client-source.json. The complete original 3130x2530 crop is
preserved, along with a smaller ROI containing the compact playable valley.

The artwork uses a source-crop ROI (440,860)-(1680,1530), scale 1.15 and master
offset (60,200). references/registered-client.png shows that exact transform.
The plan is north-up. A simplified manual terrain trace separates the connected
valley, its marsh/island and central blocking rock from surrounding terrain.
references/encounter-registration.json stores all trace points and transforms.
This is a map-scale trace, not a navigation mesh or collision measurement.

Atlas's client-minimap overview was compared to our decoded client crop with
1,027 inlier image features from 1,032 good matches. The affine and reference
role are recorded in references/atlas-registration.json. This confirms shared
geography; no Atlas map image pixels are in our terrain painting or game export.

## Encounters and entrance

Four encounter markers: Saltspine, Shadetooth, Highland Horror, Relic Guardian.
Hyjal lists three primary bosses and separately includes Highland Horror as a
quest-objective NPC. The Atlas legend and Forever Atlas guide list all four.
Highland Horror is optional according to Forever Atlas, and uses a quieter wash.

The 3D reference marker positions were projected into the raw client minimap grid:
px=(32-z/(1600/3)-33)*512-360
py=(32+x/(1600/3)-36)*512-490
The ROI-to-master transform is then applied. The full values and method are saved
in references/projected-encounters.json and encounter-registration.json.
The resulting areas were reviewed against the client valley, lake, branches and
camp. All four markers and the single shared entrance/exit lie inside the traced
playable area. These are reference-derived positions, not live spawn measurements.
No NPC/database records, zone entrance coordinates or level ranges were changed.

Reference pages:
- https://hyjal.cc/dungeons/excavation-site-wetlands
- https://wowforevercompass.com/dungeons/excavation-site-wetlands/
- https://github.com/paulvilla/Atlas-Forever/blob/HEAD/Images/Atlas_Camelot/ExcavationSite.blp
- https://github.com/paulvilla/Atlas-Forever/blob/HEAD/Data/Classic-Camelot.lua

The Reyes image displayed on Hyjal was inspected only as a geographic comparison.
It was not an image-generation input, not composited into this map and not exported.

## Painting and layers

Three separate built-in image_gen passes supplied paper, terrain and a blank
ribbon/fossil study. prompts.txt preserves their exact inputs and instructions.
The complete 52-sheet Classic audit informed the overall hierarchy; RFK and BFD
were the closest brushwork/water references for the irregular valley subtype.

The master separates ground, water, cliffs, camp marks, four textured pigments,
four native skulls, one native portal, banner, title lettering, area lettering,
the fossil study, and three hidden geometry/mask references.
The playable mask includes the shallow marsh and excludes the central rock and
small camp obstacles. Pigments are clipped to it. Each tint retains the floor's
luminance variation rather than overlaying flat paint, with a softer marker center.
Title and area text are rasterized from the local game Friz face. The font is an
offline art reference, not included in the addon; original title-font identity is
not independently verified. Skull/portal artwork is native Blizzard material.
No runtime frames are added for decorative markers.

## Build and verification

Use build_layers.py from the repository root with PYTHONPATH=work/art-python
(Pillow and NumPy), adding --export to replace Maps/ExcavationSite/Wetlands_*.tga.
Exports use row-major 256x256 uncompressed 24-bit TGA tiles, game image at top left.
The script decodes each tile and reassembles all twelve to verify a pixel-exact
match to Wetlands-padded.png. export-sha256.json pins the resulting files.
The existing dungeon-map regression test covers preview, automatic instance
selection, 12-tile dimensions/format and hiding leftover larger minimap grids.

Precise route clearance, shore walkability and marker alignment need in-game
confirmation. The artwork expresses the inspected reference geography, not a
claim of a fully measured playable-space boundary.
