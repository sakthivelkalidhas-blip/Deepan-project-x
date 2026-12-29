# Deepan Project X - Godot 3.6.3 port

A 3D open-world mission game converted from the Godot 4 project to **Godot 3.6.3** (GLES3).
This folder is an independent copy; the original Godot 4 project is not changed.

## Performance systems added in this port

- **Frustum culling** for city chunks, traffic vehicles and NPCs (`world/PerformanceManager.gd`, `world/CityWorld.gd`, `main/NPCManager.gd`).
- **Occlusion culling** for city chunks, using chunk occluder boxes and segment/AABB tests.
- **Distance culling** for chunks and cullable street lamps (`cullable_light` group).
- **LOD switching** per chunk: LOD0 imported buildings, LOD1 merged proxy boxes with generated facade textures, LOD2 billboard impostors.
- **Draw call batching**: shared car templates merged into 8 material groups per vehicle; city props, crops, trees, lamps and road markings use `MultiMeshInstance`.
- **Billboard impostors** for distant buildings: `Sprite3D` nodes with generated facade textures.
- **Object pooling**: pooled NPCs via `core/ObjectPool.gd`, and a pooled voice set for synthesized sound effects.
- **Mesh quantization**: positions snapped to 1/64 m, normals to 1/127, UVs to 1/1024, plus indexed merged geometry (`core/MeshUtils.gd`).
- **Audio synthesis**: all 11 sound effects and loops are generated in code as PCM `AudioStreamSample` data (`core/SfxManager.gd`).
- **Procedural generation**: city blocks, roads, sidewalks, districts, street furniture, facade/impostor textures, rural terrain, crops, forest, water shader and layout.
- **Textures and materials** (`core/TextureLibrary.gd`): fixes imported GLB building/character materials for Godot 3.6.3 (sRGB albedo textures, matte PBR values, soft self-illumination so shaded walls stay readable) and adds generated cloth, skin and hair textures to the characters. LOD1 proxies and LOD2 impostors use generated facade textures with masonry courses, window frames, lit windows, shop fronts and roofs.
- **Dense city blocks** (`world/ChunkManager.gd`): each block is split into 1-3 attached lots along the street, so buildings sit in close rows (68 buildings in 9 chunks). Every building has a box collider and stands on y = 0.
- **Shared road grid** (`core/GameConstants.gd`, `world/RoadGraph.gd`): symmetric roads at -144, -96, -48, 0, 48, 96, 144 on both axes. Block centres sit between roads, so buildings, lamps, park trees and palms never overlap a road.
- **Seeded world** (`core/WorldSeed.gd`, `core/WorldSeedUtil.gd`): one seed drives city lots, traffic and island terrain. Start with `-- --seed=1234` for another world. Default seed is 1337.
- **Two-island terrain** (`world/IslandTerrain.gd`): two 4.2 km islands (about 36 km2 of land) with seeded noise hills, vertex colours, shoreline, ocean shader and 420 m terrain tiles streamed near the camera (200 tiles total, only the nearest tiles are built).
- **Graphics levels**: Low / Medium / High (`core/GraphicsManager.gd`, `ui/GraphicsMenu.gd`):
  - **Low** = phones like Redmi 10 and laptops like Dell Vostro 1540. 60% resolution, no shadows, no post effects, short LOD range, 30 FPS target, 620 m terrain stream radius. Default when no setting is saved.
  - **Medium** = newer laptops and fast phones. 82% resolution, 2 shadow splits, 2x MSAA, SSAO, SSR, glow, fog, 45 FPS target, 900 m terrain stream radius.
  - **High** = ultra high-end PC / flagship phone. Full resolution, 4 shadow splits, 4x MSAA, SSAO, SSR, glow, fog, 60 FPS target, 1200 m terrain stream radius.
  - Press **G** in the game or use the Graphics panel to switch. Old saved names `Balanced` and `Ultra` map to Medium and High.

## Run

Open this folder in Godot 3.6.3, or run:

```bash
godot --path . --editor
godot --path . --resolution 1280x720
```

Import assets after a clean checkout:

```bash
godot --headless --path . --editor --quit
```

## Tests

Run with the headless Godot 3.6.3 binary:

```bash
godot --headless --path . --script res://tests/smoke_test.gd
godot --headless --path . --script res://tests/gameplay_test.gd
godot --headless --path . --script res://tests/npc_behavior_test.gd
godot --headless --path . --script res://tests/optimization_test.gd
godot --headless --path . --script res://tests/world_test.gd
```

`optimization_test.gd` checks live chunk LOD/impostors/culling, MultiMesh batches, car draw calls, occlusion tests, NPC pool reuse, mesh quantization, synthesized PCM audio and graphics presets.

`world_test.gd` checks seeded repeatability (same seed = same city and traffic, different seed = different city), building ground height, buildings and trees clear of roads, road grid symmetry, building colliders, two-island terrain area and tile streaming, and the Low / Medium / High graphics levels.

Note: the 3.6.3 Linux binaries have no `--headless` flag; use the headless server binary with `--script` as shown in the earlier tests. The city chunks are still built at startup (68 buildings); only the 200 island terrain tiles are streamed on demand.

## Screenshots

Render review shots into `res://screenshots/` with a display (X11) build. Shots `01`-`07` are the city views, and `08_graphics_low`, `08_graphics_medium`, `08_graphics_high` show the same skyline view at each graphics level:

```bash
godot --path . --resolution 1280x720 --script res://tools/capture_screenshots.gd
godot --path . --resolution 1280x720 --script res://tools/capture_screenshots.gd -- --only=01
```

## Play

- Move around the city with **WASD**.
- Hold **Shift** to sprint and press **Space** to jump.
- Click the 3D window to capture the mouse; move the mouse to look around.
- Press **Esc** to release the mouse.
- Open the Job Board.
- Select an unlocked job.
- Use **Complete objective** to advance mission stages.
- Finish all stages before the timer expires to earn cash and reputation.
- Press **G** to cycle graphics level (Low, Medium, High).
- On touch devices, use the on-screen movement pad, look area and action buttons.

## Agent Skills

Online specialist skills were audited for Godot 3.6.3 and installed in the agent skill store.
The source list, compatibility category (A/B/C/D), license, and Godot 3.6.3 API mapping are in
[SKILL_REGISTER.md](SKILL_REGISTER.md). No new skills were created.

## Open World

The city uses the imported building, brick, character, and animation assets:

- 3 large-scale building models, placed as 68 buildings in close street rows across 9 chunks.
- Two 4.2 km islands with streamed procedural terrain and ocean around the city plateau.
- One seed for city, traffic and terrain (`WorldSeed` autoload, default 1337, `--seed=N` override).
- Generated facade textures for proxy and billboard LODs, and generated cloth, skin and hair textures on the characters.
- Original imported brick, concrete and trim textures on near buildings.
- 19 unique animated character GLB models.
- Procedural road grid, intersections, shared-mesh traffic cars, lighting, and NPC population.
- Fictional districts: Downtown, Old Quarter, Creative District, Harbor Point, Central Park, and Metro District.
