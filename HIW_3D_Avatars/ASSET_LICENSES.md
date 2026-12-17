# HIW avatar asset credits

## Current mobile lobby

The new lobby pair uses the CC0 MakeHuman system pack listed below. Both
characters use its high-poly eye mesh and brown iris texture. The original
short01 and ponytail01 textures are retained at 2048 pixels. HIW's edits
include skin grading, the roughness map, tapered hair ribbons, the follow
joint, turn-response morphs, garment fits and hand-keyed performances with
procedural in-between poses and foot placement. The avatar reference supplied
in chat guided the presentation. The GLBs contain original HIW work and
MakeHuman data. No external motion capture or game files were imported.

Adam and Eve use MakeHuman's **hm08** human topology, MPFB macro targets, facial action units, and the bundled **game_engine** skeleton and weights. The project identifies its core character assets as CC0 and explicitly permits their use in closed-source games. [MakeHuman licensing FAQ](https://static.makehumancommunity.org/mpfb/faq/use_in_closed_source.html)

## System assets

The mesh and texture inputs below come from the official **makehuman_system_assets_cc0.zip** collection. The pack catalog lists the author as `makehuman_system` and the license as CC0. Individual asset headers credit Data Collection AB, Joel Palmius and Jonas Hauquier. [Asset-by-asset catalog](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) · [CC0 1.0 dedication](https://creativecommons.org/publicdomain/zero/1.0/)

| Use | Adam | Eve |
| --- | --- | --- |
| Skin-color atlas and derived detail normal | young_asian_male | young_asian_female |
| Hair | short01 | ponytail01 |
| Eyes and iris | low-poly, brown | low-poly, brown |
| Eyebrows | eyebrow001 | eyebrow006 |
| Eyelashes | eyelashes01 | eyelashes01 |
| Teeth | teeth_base | teeth_base |
| Shirt and trouser geometry, garment normal map | male_casualsuit06 | female_casualsuit01 |
| Trainers | shoes05 | shoes05 |

The downloaded system pack has SHA-256 digest `b542127a8e25547c7c29c19f2d1d2adb9a664c80396ecd694095dbc8028a0107`.

The HIW work includes character proportions, skin grading, Adam's stubble texture treatment, uniform albedo and chest detail, wardrobe fit, separate clothing pieces, expression blends, garment morph transfer, movement clips and preview lighting. The motions are authored FK animation. The Blender studio environment used for viewport checks is part of Blender's installed material-preview configuration. The GLBs embed the character textures and use glTF metallic-roughness materials.

MPFB 2.0.18 supplied the authoring API. Its installed extension manifest identifies the program as GPL-3.0-or-later. The Flutter app loads the exported character data. [MPFB developer documentation](https://static.makehumancommunity.org/mpfb/developer.html)

