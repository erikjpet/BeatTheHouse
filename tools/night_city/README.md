# Playable city

Run the Godot 4.6 project from the repository root and open **Travel** during a run. The **View** menu adjusts camera tilt and bearing. The game supplies the visible stops, available transport, fare and destination. A run seed assigns compatible tenants to street addresses.

In the Web game, select a room's **Exit**, then **Open Map** to enter the same 3D city. When setting up a Web build machine, run `tools/build_godot_web_release_template.ps1` to install the game's pinned 3D engine. Stage the game with `tools/export_itch.ps1 -Target web -NoPackage`.

Godot draws static street buildings in groups. The city importer keeps each building’s mesh and properties with its group so the map can create a separate node when that building blocks a venue. It groups static scenery for installation between texture uploads. Plain meshes share a scene node while keeping separate render instances for culling. Groups with other properties still load as packed scenes.

After changing the import scripts, reimport `assets/city/night_city.glb` in Godot to refresh an existing project cache. Meshes outside street sectors use vertex color alpha for facade and lighting IDs when their texture layers fit. Street sectors and larger layer indices use `CUSTOM0.x`. The shaders still accept older `CUSTOM0.x` and `UV2` meshes. Imports from before scenery batching load the separate nodes up front.

The city mesh and street directions are checked in. To change geometry or the survey, run the following from the repository root with Python, NumPy, Pillow, Shapely 2.1 and Node.js installed.

```powershell
python tools/night_city/blocks/build_city.py
```

`streets.py` and `survey.gpkg` hold the underlying alignments and parcels. The architecture and facade generators are in `blocks/`. The builder writes `assets/city/night_city.glb` and `data/city_streets.json` together so the roads, seeded entrances and bus stops stay aligned.

Camera framing, marker placement and travel follow live in `scripts/ui/city/playable_city_map.gd`. The two neon shaders there control the exposed street ribbon and its softer glow behind foreground geometry.

The browser atlas in `atlas/index.html` loads the same GLB, seeded lots and baked travel legs as the game. Serve the repository root to explore it in a browser. To make a standalone HTML file for a site, run `python tools/night_city/export_atlas.py`. The city bake also refreshes `builds/Night-City.html`.
