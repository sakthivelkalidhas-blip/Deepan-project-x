# Skill Source Register — DEEPAN PROJECT X

Project: DEEPAN PROJECT X (Godot 3.6.3, GDScript 3.x, Windows 10, low-end hardware)
Register date: 2026-12-29
Engine API check: Godot 3.6.3 `--doctool` XML dump, inspected during this audit.
Rule followed: no new skills were written. Every installed skill is the original text from the source repository.

## 1. Sources inspected

| Source | GitHub repository | Commit inspected | License | Stars | Last push (GitHub API) | Findings |
|---|---|---|---|---|---|---|
| awesome-gamedev-agent-skills | https://github.com/gamedev-skills/awesome-gamedev-agent-skills | `07bce98d05ba2a91b191a1e5fc543d9ea53dc6d1` (2026-12-28) | Apache-2.0 | 19,018 | 2026-12-27 | 82 skills + `router`. Godot skills target **Godot 4.8**; 16 discipline skills are engine-neutral. README, SKILL.md, references, scripts and license read. |
| procedural-gen web page | https://gamedev-skills.github.io/awesome-gamedev-agent-skills/disciplines/procedural-gen/ | same repository as row 1 | Apache-2.0 | — | — | Rendered documentation page for `skills/disciplines/procedural-gen/SKILL.md`. Same skill as row 1. |
| godot-skills | https://github.com/pbzona/godot-skills | `0ad8f3c58d54580a57a1a6de3cd345a1d9376e3d` (2026-07-21, single "initial commit") | MIT | 5 | 2026-07-21 | 15 skills. "Agent skills for Godot 4 development and engine-agnostic game design." Low maintenance signal (single commit). |
| godot-game-skills | https://github.com/TheMarco/godot-game-skills | `06c2366a90ed6f5a286583e069c8358a351696d8` (2026-09-28) | MIT | 6 | 2026-09-28 | 8 skills extracted from a Godot 4 game. README: "most direct fit is Godot 4 with GDScript and 3D scenes". |
| city3d-skill | https://github.com/ildargiv/city3d-skill | `725376a39e0a6ba58362b5122961013468ec1235` (2026-12-02) | MIT (code); map data ODbL (OSM) | 8 | 2026-12-02 | 1 skill `city-3d`. Pipeline: OpenStreetMap → Python → Blender → `.glb`/`.obj`. Needs external tools. |

Other agents' skill collections were checked in a short web search (for example `setcodes/gamedev-skills`, `fcsouza/agent-skills`, `haxqer/godot-skill`). They are not among the five sources above and were not inspected deeply, not installed. No maintained skill collection that targets **Godot 3.x** APIs was found in this search.

## 2. Installed skills (verified in the agent skill store)

Installed through the Freebuff account skill store (Settings → Skills). A list call after installation returned all eleven with `enabled: true` and their resource files.

First batch (6): `performance-optimization`, `procedural-gen`, `game-ai`, `godot-3d-essentials`, `godot-shaders`, `shader-programming`. Second batch (5): `godot-procedural-worlds`, `godot-performance-workflows`, `godot-programming-patterns`, `godot-gdscript-headless-testing`, `audio-design`. The store allows **5 skill changes per run**, so the second batch used the full limit of that run.

The first `audio-design` save had a wrong paragraph in its `LICENSE` copy. It was corrected on 2026-12-29 with the exact repository `LICENSE` text, and the missing `references/adaptive-music.md` was added. The skill list shows `SOURCE.md`, `references/adaptive-music.md`, `LICENSE`. The skill reader returned a stale copy after the correction; re-check the stored `LICENSE` in a later run.

### 2.1 Installed skill details

| # | Skill name | Repository | Direct URL | SKILL.md location | Description (source) | Engine / version | Dependencies | Status | Category | Recommended use in DEEPAN PROJECT X |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | `performance-optimization` | gamedev-skills/awesome-gamedev-agent-skills | https://github.com/gamedev-skills/awesome-gamedev-agent-skills | `skills/disciplines/performance-optimization/SKILL.md` | Find and fix frame-rate problems by measurement: set a budget, measure, find the bottleneck, fix it, re-measure. Draw calls, pooling, GC spikes, LOD, culling. | Engine-neutral; Godot notes target 4.8 | None for reading. Bundled `assets/frame_stats.gd` is Godot 4.7–4.8 only. RenderDoc/Tracy optional. | **Installed** (resources: `SOURCE.md`, `references/profiling-and-budgets.md`, `assets/frame_stats.gd`) | **B** | Frame budget and measurement workflow for the Dell Vostro 1540 target. Use with `world/PerformanceManager.gd`, `core/ObjectPool.gd`, `tests/optimization_test.gd`. |
| 2 | `procedural-gen` | gamedev-skills/awesome-gamedev-agent-skills | https://github.com/gamedev-skills/awesome-gamedev-agent-skills | `skills/disciplines/procedural-gen/SKILL.md` | Seeded RNG, dungeon/terrain algorithms, WFC, noise, weighted tables, seed sweep validation. | Engine-neutral; Python examples | Python 3 for examples (none needed in game runtime) | **Installed** (resources: `SOURCE.md`, `references/noise.md`, `references/dungeon-generation.md`) | **B** | Deterministic seeds and validation for `world/ChunkManager.gd`; noise terrain; add a seed sweep to `tests/`. |
| 3 | `game-ai` | gamedev-skills/awesome-gamedev-agent-skills | https://github.com/gamedev-skills/awesome-gamedev-agent-skills | `skills/disciplines/game-ai/SKILL.md` | Perceive → decide → path → steer layers; FSM selection, hysteresis, perception, steering, A* pathfinding, stuck checks. | Engine-neutral; GDScript snippets target 4.7 | None | **Installed** (resources: `SOURCE.md`, `references/pathfinding.md`, `references/fsm-perception-steering.md`) | **B** | NPC behavior in `main/NPCController.gd` and traffic decisions in `vehicles/`. Use FSM hysteresis, one perception timer, flow fields for traffic. |
| 4 | `godot-3d-essentials` | gamedev-skills/awesome-gamedev-agent-skills | https://github.com/gamedev-skills/awesome-gamedev-agent-skills | `skills/godot/godot-3d-essentials/SKILL.md` | 3D scene setup: camera, lights, WorldEnvironment (sky, ambient, tonemap, fog), materials, GridMap, transforms; check for black/washed-out scenes and invisible meshes. | **Godot 4.8** | Godot 4.8 for `assets/check_3d_scene.gd` | **Installed** (resources: `SOURCE.md`, `references/scene-and-environment.md`, `assets/check_3d_scene.gd`) | **C** | Lighting, tonemap, fog and material checklists for `world/EnvironmentManager.gd` (the earlier washed-out and dark-street issues). Translate API names first. |
| 5 | `godot-shaders` | gamedev-skills/awesome-gamedev-agent-skills | https://github.com/gamedev-skills/awesome-gamedev-agent-skills | `skills/godot/godot-shaders/SKILL.md` | Godot shading language syntax: shader types, built-ins, uniform hints, render modes, ShaderMaterial wiring, compile check, 3.x porting notes. | **Godot 4.8** | Godot 4.8 for compile-check GDScript | **Installed** (resources: `SOURCE.md`, `references/shading-language.md`) | **C** | `world/water.gdshader` and future facade, interior-mapping and parallax shaders. Keep GLES3 syntax for 3.6.3. |
| 6 | `shader-programming` | gamedev-skills/awesome-gamedev-agent-skills | https://github.com/gamedev-skills/awesome-gamedev-agent-skills | `skills/disciplines/shader-programming/SKILL.md` | Engine-neutral shader maths in GLSL: stages, spaces, UV scroll, dissolve, fresnel rim, outline, vignette, grading, performance checklist. | Engine-neutral (GLSL/HLSL) | Optional `glslangValidator` for compile checks | **Installed** (resources: `SOURCE.md`, `references/effects.md`) | **B** | Effect maths for procedural facade/window effects and post grading. Pair with `godot-shaders` for Godot 3.6.3 syntax. |
| 7 | `godot-procedural-worlds` | TheMarco/godot-game-skills | https://github.com/TheMarco/godot-game-skills | `skills/godot-procedural-worlds/SKILL.md` | Seeded procedural worlds: shared-edge consistency, load-order-independent generation, retained object state, safe streaming and scene replacement. | **Godot 4** (bundled lab is Godot 4) | Godot 4 only for the bundled `assets/seeded-room-lab/` project | **Installed** (resources: `SOURCE.md`, `LICENSE`, `agents/openai.yaml`, `references/construction.md`, `assets/seeded-room-lab/` with README, checks.json, project.godot, main.tscn, 7 `.gd` scripts and 7 `.gd.uid` files) | **C** | Seeded chunk generation, canonical edges and retained state for `world/ChunkManager.gd`. Translate class names and GDScript syntax first; do not run the Godot 4 lab on 3.6.3. |
| 8 | `godot-performance-workflows` | TheMarco/godot-game-skills | https://github.com/TheMarco/godot-game-skills | `skills/godot-performance-workflows/SKILL.md` | Measure a subsystem before changing it: comparable samples, construction/streaming/navigation/rendering recipes, behavior-preserving checks. | **Godot 4** (method engine-neutral) | Python 3 for `scripts/compare_timings.py` (standard library only) | **Installed** (resources: `SOURCE.md`, `LICENSE`, `agents/openai.yaml`, `references/measurement.md`, `scripts/compare_timings.py`) | **C** | Timing comparison for `world/PerformanceManager.gd`, loaded chunks and `tests/optimization_test.gd`. `compare_timings.py` runs as-is on Python 3. Headless does not prove GPU cost. |
| 9 | `godot-programming-patterns` | pbzona/godot-skills | https://github.com/pbzona/godot-skills | `skills/godot-programming-patterns/SKILL.md` | Godot 4.x SOLID design, typed signals, command objects, undo/redo, object pooling lifecycle, refactor by seam. | **Godot 4.x** | None | **Installed** (resources: `SOURCE.md`, `LICENSE`, `references/solid-and-coupling.md`, `references/signals-and-commands.md`, `references/object-pooling.md`) | **C** | Pool and lifecycle review for `core/ObjectPool.gd`; signal and component design for managers. Translate typed signals, `emit`/`connect`, `@export`, `create_tween` to Godot 3.6.3. |
| 10 | `godot-gdscript-headless-testing` | gamedev-skills/awesome-gamedev-agent-skills | https://github.com/gamedev-skills/awesome-gamedev-agent-skills | `skills/godot/godot-gdscript-headless-testing/SKILL.md` | Run GDScript tests from a SceneTree runner with a real exit code; count failures, scan logs for SCRIPT ERROR, CI step, hang gotchas. | **Godot 4.8** | Godot 4.8 binary for the published commands; GitHub Actions optional | **Installed** (resources: `SOURCE.md`, `LICENSE`) | **C** | Runner structure for `tests/*.gd` and log scanning. Use the 3.6.3 headless server binary; there is no `--headless`, `--import` or `--quit-after` in the 3.6.3 CLI. Translate `_initialize`/`await`/typed loops. |
| 11 | `audio-design` | gamedev-skills/awesome-gamedev-agent-skills | https://github.com/gamedev-skills/awesome-gamedev-agent-skills | `skills/disciplines/audio-design/SKILL.md` | Engine-neutral game audio: bus layout, slider-to-dB mapping, loudness targets, ducking, adaptive music, SFX variation, beat sync. | Engine-neutral; Godot snippets target 4.7 | `ffmpeg` optional for loudness capture | **Installed** (resources: `SOURCE.md`, `LICENSE`, `references/adaptive-music.md`) | **B** | Bus layout and slider mapping for `core/SfxManager.gd`; SFX pitch/volume variation and adaptive music for the synthesized audio. Use Godot 3.6.3 `AudioServer` calls; the 4.7-only nodes need substitutes. |

### 2.2 Original file locations and licenses (installed skills)

| Skill | Installed path (agent store) | Preserved files | License | Modifications |
|---|---|---|---|---|
| `performance-optimization` | Settings → Skills → `performance-optimization` | SKILL.md text, `references/profiling-and-budgets.md`, `assets/frame_stats.gd`, added `SOURCE.md` | Apache-2.0 (upstream `LICENSE`) | None to source text; `SOURCE.md` added |
| `procedural-gen` | Settings → Skills → `procedural-gen` | SKILL.md text, `references/noise.md`, `references/dungeon-generation.md`, added `SOURCE.md` | Apache-2.0 | None to source text; `SOURCE.md` added |
| `game-ai` | Settings → Skills → `game-ai` | SKILL.md text, `references/pathfinding.md`, `references/fsm-perception-steering.md`, added `SOURCE.md` | Apache-2.0 | None to source text; `SOURCE.md` added |
| `godot-3d-essentials` | Settings → Skills → `godot-3d-essentials` | SKILL.md text, `references/scene-and-environment.md`, `assets/check_3d_scene.gd`, added `SOURCE.md` | Apache-2.0 | None to source text; `SOURCE.md` added |
| `godot-shaders` | Settings → Skills → `godot-shaders` | SKILL.md text, `references/shading-language.md`, added `SOURCE.md` | Apache-2.0 | None to source text; `SOURCE.md` added |
| `shader-programming` | Settings → Skills → `shader-programming` | SKILL.md text, `references/effects.md`, added `SOURCE.md` | Apache-2.0 | None to source text; `SOURCE.md` added |
| `godot-procedural-worlds` | Settings → Skills → `godot-procedural-worlds` | SKILL.md text, `LICENSE`, `agents/openai.yaml`, `references/construction.md`, all `assets/seeded-room-lab/` files (including `.gd.uid`), added `SOURCE.md` | MIT | None to source text; `SOURCE.md` added |
| `godot-performance-workflows` | Settings → Skills → `godot-performance-workflows` | SKILL.md text, `LICENSE`, `agents/openai.yaml`, `references/measurement.md`, `scripts/compare_timings.py`, added `SOURCE.md` | MIT | None to source text; `SOURCE.md` added |
| `godot-programming-patterns` | Settings → Skills → `godot-programming-patterns` | SKILL.md text, `LICENSE` (repository root), 3 reference files, added `SOURCE.md` | MIT | None to source text; `SOURCE.md` added |
| `godot-gdscript-headless-testing` | Settings → Skills → `godot-gdscript-headless-testing` | SKILL.md text, `LICENSE` (repository root), added `SOURCE.md` | Apache-2.0 | None to source text; `SOURCE.md` added |
| `audio-design` | Settings → Skills → `audio-design` | SKILL.md text, `references/adaptive-music.md`, `LICENSE` (exact repository text, corrected), added `SOURCE.md` | Apache-2.0 | None to SKILL.md or reference. `LICENSE` corrected to the original text; `SOURCE.md` added |

The upstream Apache-2.0 license text stays in the source repository. `SOURCE.md` in each installed skill records the repository, original SKILL.md path, commit inspected and license. In the second batch the repository LICENSE was also copied into each skill folder as `LICENSE`.

## 3. Godot 3.6.3 compatibility audit

### 3.1 Category summary

- **Category A — directly compatible with Godot 3.6.3: none found.** Every Godot-specific skill in the four repositories targets Godot 4.x (awesome: 4.8; pbzona: 4.x; TheMarco: Godot 4, examples on 4.7). city3d-skill is not tied to a Godot API.
- **Category B — engine-independent, usable with Godot 3.6.3: 38 skills** (16 awesome-gamedev disciplines, `router`, 9 genres, 6 workflows; `city-3d`; 5 pbzona design/math skills). 5 B skills are installed: `performance-optimization`, `procedural-gen`, `game-ai`, `shader-programming`, `audio-design`. Others are reference-only (see section 4).
- **Category C — Godot 4 skills with useful general knowledge, need API translation: 31 skills** (15 awesome-gamedev Godot skills; 10 pbzona Godot skills, including `godot-mobile` which is not for this desktop target; 6 TheMarco skills). 6 are installed (`godot-3d-essentials`, `godot-shaders`, `godot-procedural-worlds`, `godot-performance-workflows`, `godot-programming-patterns`, `godot-gdscript-headless-testing`). Others are reference-only.
- **Category D — incompatible or not for this project: 38 skills** (35 awesome-gamedev skills for Unity, Unreal, Roblox, web engines, Ebitengine, Bevy, Defold, LÖVE, pygame, plus `godot-csharp`; `godot-horror-pacing`; `godot-analog-presentation`). Not to use for implementation.

Total inspected: 107 SKILL.md files across the four repositories (83 + 15 + 8 + 1).

### 3.2 Verified Godot 3.6.3 API mapping (from the 3.6.3 `--doctool` dump)

| Godot 4.x name in skills | Godot 3.6.3 equivalent | Check result |
|---|---|---|
| `@export`, `@onready`, `@tool` | `export`, `onready`, `tool` | GDScript 3.x syntax (project uses it) |
| `await x.signal` | `yield(x, "signal")` | GDScript 3.x syntax |
| `Node3D` | `Spatial` | `Spatial.xml` exists |
| `MeshInstance3D` | `MeshInstance` | `MeshInstance.xml` exists |
| `Camera3D` | `Camera` | `Camera.xml` exists |
| `DirectionalLight3D` | `DirectionalLight` | `DirectionalLight.xml` exists |
| `CharacterBody3D` / `CharacterBody2D` | `KinematicBody` / `KinematicBody2D` | `KinematicBody.xml` exists |
| `StandardMaterial3D` | `SpatialMaterial` | `SpatialMaterial.xml` exists |
| `RenderingServer` | `VisualServer` | `VisualServer.xml` exists |
| `WorldEnvironment`, `Environment`, `GridMap` | Same class names | `WorldEnvironment.xml`, `Environment.xml` exist; `GridMap.xml` in `modules/gridmap` |
| `FastNoiseLite` | `OpenSimplexNoise` (+ `NoiseTexture`) | `FastNoiseLite.xml` missing; `modules/opensimplex/doc_classes/OpenSimplexNoise.xml` exists |
| `RandomNumberGenerator.rand_weighted()` | No direct method; use cumulative weights | `rand_weighted` not found in `RandomNumberGenerator.xml`; the class exists |
| `AStarGrid2D` | `AStar`, `AStar2D` (grid adapter written by hand) | `AStarGrid2D.xml` missing; `AStar.xml`, `AStar2D.xml` exist |
| `NavigationServer3D`, `NavigationAgent3D`, `NavigationAgent2D` | `NavigationServer`, `NavigationAgent`, `NavigationAgent2D` | `NavigationServer.xml`, `NavigationAgent.xml`, `NavigationAgent2D.xml` exist |
| `OS.get_cmdline_user_args()` | `OS.get_cmdline_args()` (slice after `--` manually if needed) | `get_cmdline_user_args` not found; `get_cmdline_args` exists |
| `SceneTree.change_scene_to_file()` | `SceneTree.change_scene()` | `change_scene_to_file` not found; `change_scene` exists |
| `ShaderMaterial.set_shader_parameter()` / `get_shader_parameter()` | `set_shader_param()` / `get_shader_param()` | `set_shader_parameter` not found; `set_shader_param` and `get_shader_param` exist |
| `godot --headless`, `--import` | No `--headless`/`--import` flag in the 3.6.3 CLI. Use the headless server binary (`Godot_v3.6.3-stable_linux_headless.64`) and `--script`; first run imports `.import` files | `--help` shows no `--headless` or `--import`; `--fixed-fps`, `--print-fps`, `--script`, `--check-only`, `--quit` exist |
| `Time.get_ticks_usec()` | `OS.get_ticks_usec()` | `OS.get_ticks_usec` exists |
| Godot 4 shader hints (`source_color`, `hint_screen_texture`) | Godot 3 GLES3 shader syntax (`hint_color`, `SCREEN_TEXTURE`, etc.) | Not compiled during this audit. Verify each shader with the 3.6.3 binary before use. |
| `--disable-vsync`, `--max-fps 0` | Not in the 3.6.3 headless help output | Not available in this engine build; use project settings / `--print-fps` |

### 3.3 Skill-specific translation notes

- **`performance-optimization`**: the method (budget → measure → fix → re-measure) is engine-neutral. `assets/frame_stats.gd` uses `OS.get_cmdline_user_args`, `await`, `change_scene_to_file`, `PackedFloat64Array`, `--headless` and `--import`; it will not run on 3.6.3 as-is. The existing project tests use the 3.6.3 headless binary and work. GPU cost still needs a real render on the target laptop; headless results cannot prove FPS.
- **`procedural-gen`**: Python algorithms and validation apply directly. In GDScript 3.6.3, use `RandomNumberGenerator` with a saved `seed`; use `OpenSimplexNoise` for terrain noise; write weighted picks by hand; `class_name` and `preload` exist in 3.x.
- **`game-ai`**: the layered AI model, FSM hysteresis, perception order and A* rules apply. Godot 4 classes (`AStarGrid2D`, `NavigationAgent3D`, `RID` query objects, `class_name`, `@export`, typed arrays) do not exist in 3.6.3. Use `AStar`/`AStar2D` or the 3.6 navigation nodes; write the sensor raycast with `PhysicsDirectSpaceState.intersect_ray` using a query Dictionary in 3.x (`PhysicsRayQueryParameters3D` is Godot 4).
- **`godot-3d-essentials`**: concepts and checklists apply. `assets/check_3d_scene.gd` is Godot 4.8 code (typed lambdas, `Array.filter`, `find_children`, `get_camera_3d`, `--headless`) and must not be run on 3.6.3. Map class names with the table above. Godot 3.6.3 has no AgX tonemapper; use the tonemap options that exist in its `Environment` class. The washed-out and dark-street fixes already in this project used Godot 3.6.3 materials and lights directly.
- **`godot-shaders`**: the 3.x → 4.x renames section is a reverse checklist for Godot 3.6.3 (`SCREEN_TEXTURE`, `DEPTH_TEXTURE`, `hint_color`). Shader compile checks need a 3.6.3-compatible script. The existing `world/water.gdshader` was already written for Godot 3.6.3 (GLES3).
- **`shader-programming`**: GLSL maths applies; Godot's shading language is GLSL-like. Use the Godot 3.6.3 built-ins and hints, not `source_color`/`hint_screen_texture`.

## 4. Reference-only skills (inspected, not installed)

Status meaning: **Reference only** = inspected in the source repository and usable as a reference by reading the source, but not installed in the agent skill store. No claim of installation.

### 4.1 awesome-gamedev-agent-skills — `router` and disciplines (Category B)

| Skill name | SKILL.md location | Status | Recommended use in DEEPAN PROJECT X |
|---|---|---|---|
| `router` | `router/SKILL.md` | Reference only (candidate to install later) | Engine router for future game tasks. References Godot 4 skills, so keep the Godot 3.6.3 audit active. |
| `ai-behavior-trees-utility-ai` | `skills/disciplines/ai-behavior-trees-utility-ai/SKILL.md` | Reference only | Behavior trees / utility AI for NPCs if the FSM in `game-ai` is not enough. |
| `audio-design` | `skills/disciplines/audio-design/SKILL.md` | **Installed** (see 2.1) | Bus layout, volume sliders in decibels, SFX variation for `core/SfxManager.gd` and the synthesized audio. Godot snippets use 4.7 APIs (`AudioServer.set_bus_volume_linear` is new; 3.6.3 has `set_bus_volume_db`). |
| `camera-systems` | `skills/disciplines/camera-systems/SKILL.md` | Reference only | Third-person follow, deadzone, look-ahead and shake maths. |
| `create-game-assets` | `skills/disciplines/create-game-assets/SKILL.md` | Reference only | Art style guide, texture QA and licence records for generated/imported assets. |
| `dialogue-systems` | `skills/disciplines/dialogue-systems/SKILL.md` | Reference only | Not needed now; use if dialogue trees are added. |
| `game-feel` | `skills/disciplines/game-feel/SKILL.md` | Reference only | Screen shake, hit-stop, eased tweens for the player controller and vehicles. |
| `game-ui-ux` | `skills/disciplines/game-ui-ux/SKILL.md` | Reference only | HUD/menu flow and controller navigation for `ui/`. |
| `game-visuals` | `skills/disciplines/game-visuals/SKILL.md` | Reference only (candidate to install later) | Choosing lighting and material treatments that fit the low-end Intel GPU; compare in motion. |
| `input-systems` | `skills/disciplines/input-systems/SKILL.md` | Reference only | Input actions, deadzones, buffering, rebinding for `core/InputRouter.gd`. |
| `level-design` | `skills/disciplines/level-design/SKILL.md` | Reference only | Player metrics and pacing checks; limited use for an open city. |
| `physics-tuning` | `skills/disciplines/physics-tuning/SKILL.md` | Reference only (candidate to install later) | Fixed timestep, CCD, damping for `vehicles/CityVehicleController.gd`. Avoids tunnelling and jitter on low FPS. |
| `save-systems` | `skills/disciplines/save-systems/SKILL.md` | Reference only | Save slots, atomic writes and migrations when saving is requested. |

### 4.2 awesome-gamedev-agent-skills — Godot skills (Category C unless noted)

| Skill name | SKILL.md location | Status | Recommended use in DEEPAN PROJECT X |
|---|---|---|---|
| `godot-2d-movement` | `skills/godot/godot-2d-movement/SKILL.md` | Reference only | 2D only; not used by this 3D game. |
| `godot-animation` | `skills/godot/godot-animation/SKILL.md` | Reference only | AnimationPlayer/AnimationTree patterns for characters and vehicles; 4.x APIs need translation. |
| `godot-audio` | `skills/godot/godot-audio/SKILL.md` | Reference only | AudioStreamPlayer, buses, polyphony for `core/SfxManager.gd`; 4.x API (`AudioStreamPlayer3D`, `@onready`) needs translation. |
| `godot-csharp` | `skills/godot/godot-csharp/SKILL.md` | Reference only — **Category D** for this project | C# is not used; project is GDScript 3.x. |
| `godot-export` | `skills/godot/godot-export/SKILL.md` | Reference only | Windows export hints; `export_presets.cfg` format differs in 3.6.3. |
| `godot-gdscript` | `skills/godot/godot-gdscript/SKILL.md` | Reference only | GDScript 4 syntax and 3.x porting notes; the project must stay on GDScript 3.x. |
| `godot-gdscript-headless-testing` | `skills/godot/godot-gdscript-headless-testing/SKILL.md` | **Installed** (see 2.1) | Headless test patterns for `tests/smoke_test.gd` and friends; `--headless` and the runner are Godot 4, adapt to the 3.6.3 headless binary. |
| `godot-multiplayer` | `skills/godot/godot-multiplayer/SKILL.md` | Reference only | Not needed; single-player project. |
| `godot-nodes-scenes` | `skills/godot/godot-nodes-scenes/SKILL.md` | Reference only | Scene tree, autoloads and resource path checks; 4.x `.uid` and checker script do not apply to 3.6.3. |
| `godot-physics` | `skills/godot/godot-physics/SKILL.md` | Reference only | Physics body/area layers and raycasts; Jolt and 4.x body classes do not exist in 3.6.3. |
| `godot-resources` | `skills/godot/godot-resources/SKILL.md` | Reference only | Custom Resource data files; 4.x `@export`, `uid` and typed resource syntax need translation. |
| `godot-signals-groups` | `skills/godot/godot-signals-groups/SKILL.md` | Reference only | Signals and groups; 3.6.3 connects with `connect("signal", self, "_method")`, not `Callable`. |
| `godot-tilemap` | `skills/godot/godot-tilemap/SKILL.md` | Reference only | 2D TileMapLayer; not used by this 3D game. |
| `godot-ui-control` | `skills/godot/godot-ui-control/SKILL.md` | Reference only | Control layout/theme/focus for `ui/JobBoard.tscn`, `MobileHUD`; 4.x API names need translation. |

### 4.3 awesome-gamedev-agent-skills — genres, workflows, other engines

| Skill group | Names | Category | Status | Recommended use in DEEPAN PROJECT X |
|---|---|---|---|---|
| Genres (engine-neutral) | `card-game`, `fps-shooter`, `platformer`, `puzzle`, `roguelike`, `rpg`, `survival-crafting`, `tower-defense`, `visual-novel` | B | Reference only | Out of scope now (open-world city game); not installed. |
| Workflows | `game-docs`, `game-jam`, `game-loop`, `itch-publish`, `prototype-fast`, `steam-publish` | B | Reference only | Publishing/jam workflows are not requested; `game-docs` can help later. |
| Unity skills | `unity-animation`, `unity-build-pipeline`, `unity-build-size`, `unity-csharp-scripting`, `unity-input-system`, `unity-navmesh`, `unity-physics`, `unity-scriptableobjects`, `unity-tilemap-2d` | D | Reference only — do not use for DEEPAN | Unity 6.x only. |
| Unreal skills | `unreal-behavior-trees`, `unreal-blueprints`, `unreal-cpp-gameplay`, `unreal-enhanced-input`, `unreal-niagara`, `unreal-packaging` | D | Reference only — do not use for DEEPAN | Unreal Engine 5.9 only. |
| Web engine skills | `phaser-arcade-physics`, `phaser-core`, `pixijs-rendering`, `threejs-gltf-loading`, `threejs-materials-lighting`, `threejs-scene-setup`, `web-game-playtest` | D | Reference only — do not use for DEEPAN | Browser engines / Playwright web testing. |
| Other engine skills | `ebitengine-game`, `bevy-ecs`, `defold-core`, `love2d-core`, `pygame-core`, `roblox-characters`, `roblox-datastores`, `roblox-luau`, `roblox-networking`, `roblox-physics`, `roblox-simulator-economy`, `roblox-studio-workflow`, `roblox-ui` | D | Reference only — do not use for DEEPAN | Other engines and Roblox. |

### 4.4 godot-skills (pbzona) — MIT — Godot 4.x, 15 skills

| Skill name | SKILL.md location | Category | Status | Recommended use in DEEPAN PROJECT X |
|---|---|---|---|---|
| `gamedev-math` | `skills/gamedev-math/SKILL.md` | B (maths; examples Godot 4) | Reference only (candidate to install later) | Vectors, transforms, projection, steering and interpolation maths for camera, traffic and NPC movement. |
| `game-balance` | `skills/game-balance/SKILL.md` | B | Reference only | Economy/curves for jobs and reputation when tuning is requested. |
| `game-design-vocabulary` | `skills/game-design-vocabulary/SKILL.md` | B | Reference only | Design critique vocabulary; not needed now. |
| `game-mechanics-design` | `skills/game-mechanics-design/SKILL.md` | B | Reference only | Designing player mechanics if requested. |
| `game-systems-design` | `skills/game-systems-design/SKILL.md` | B | Reference only | System boundaries and game loops if requested. |
| `godot-3d-gameplay` | `skills/godot-3d-gameplay/SKILL.md` | C | Reference only (candidate to install later) | 3D controller, camera, environment, lighting checklist; Godot 4 `CharacterBody3D`/`SpringArm3D` need translation. |
| `godot-2d-gameplay` | `skills/godot-2d-gameplay/SKILL.md` | C | Reference only | 2D only; not used. |
| `godot-desktop-apps` | `skills/godot-desktop-apps/SKILL.md` | C | Reference only | Not used (game project). |
| `godot-fundamentals` | `skills/godot-fundamentals/SKILL.md` | C | Reference only | Godot 4 basics; project is on 3.6.3. |
| `godot-game-architecture` | `skills/godot-game-architecture/SKILL.md` | C | Reference only | State ownership, managers, autoloads and scene flow; applies conceptually to `core/` managers. |
| `godot-mobile` | `skills/godot-mobile/SKILL.md` | C — not for this target | Reference only | Mobile only; target is Windows 10 desktop. |
| `godot-navigation-ai` | `skills/godot-navigation-ai/SKILL.md` | C | Reference only | Navigation maps/agents/avoidance; 4.x nav nodes need translation to 3.6.3 `NavigationServer`. |
| `godot-procedural-generation` | `skills/godot-procedural-generation/SKILL.md` | C | Reference only (candidate to install later) | Deterministic pipelines, constrained placement, validation and seed testing; `TileMapLayer` and 4.x APIs need translation. |
| `godot-programming-patterns` | `skills/godot-programming-patterns/SKILL.md` | C | **Installed** (see 2.1) | Object pooling, signals/commands, SOLID; matches `core/ObjectPool.gd`. Typed signals and `Callable` need translation. |
| `godot-ui` | `skills/godot-ui/SKILL.md` | C | Reference only | Control layouts, theme, focus; 4.x APIs need translation. |

Maintenance note: 5 stars and one commit (2026-07-21). Treat as low-maintenance; prefer awesome-gamedev-agent-skills for overlapping topics.

### 4.5 godot-game-skills (TheMarco) — MIT — Godot 4, 8 skills

| Skill name | SKILL.md location | Category | Status | Recommended use in DEEPAN PROJECT X |
|---|---|---|---|---|
| `godot-procedural-worlds` | `skills/godot-procedural-worlds/SKILL.md` | C | **Installed** (see 2.1) | Seeded chunk generation, canonical edges and retained state for `world/ChunkManager.gd`; streaming/replacement safety. Godot 4 APIs need translation. |
| `godot-performance-workflows` | `skills/godot-performance-workflows/SKILL.md` | C | **Installed** (see 2.1) | Subsystem measurement recipes and raw-timing comparison (`scripts/compare_timings.py` is Python, engine-neutral); `--headless`/ResourceLoader APIs differ in 3.6.3. |
| `godot-game-verification` | `skills/godot-game-verification/SKILL.md` | C | Reference only (candidate to install later) | Manifest-driven check runner. `scripts/run_checks.py` is Python 3.10+ standard library, but it passes Godot 4 CLI flags (`--headless`, `--import`) and error strings; adapt to 3.6.3 before use. |
| `godot-3d-prop-integration` | `skills/godot-3d-prop-integration/SKILL.md` | C | Reference only | Import/replace GLB props while preserving scale, pivots, materials and collisions; Godot 4 import workflow. |
| `godot-environment-wear` | `skills/godot-environment-wear/SKILL.md` | C | Reference only | Cause-based wear overlays for procedural building/material detail; check overlay cost. |
| `godot-dev-director` | `skills/godot-dev-director/SKILL.md` | C | Reference only | Coordination workflow for changes that span several systems. |
| `godot-horror-pacing` | `skills/godot-horror-pacing/SKILL.md` | D — not for this project | Reference only | Horror pacing; not part of DEEPAN. |
| `godot-analog-presentation` | `skills/godot-analog-presentation/SKILL.md` | D — not for this project | Reference only | VHS/CRT analog effects; not part of DEEPAN. |

### 4.6 city3d-skill — MIT — one skill `city-3d`

| Field | Value |
|---|---|
| Skill name | `city-3d` |
| Repository | https://github.com/ildargiv/city3d-skill |
| SKILL.md location | `skills/city-3d/SKILL.md` |
| References / scripts | `skills/city-3d/references/` (`capture.md`, `engines.md`, `legal.md`), `skills/city-3d/scripts/` (16 Python scripts + `preview.html`), `targets.json`, plus `agents/`, `evals/`, `examples/`, `tests/` in the repository |
| Description | Build a realistic 3D map of a real city from OpenStreetMap plus user photos/video: OSM footprints → building blocks → Blender scene → `.glb`/`.obj`/USD exports for Godot, Unreal, Unity. Rail, terrain (DEM), shot list, photogrammetry, QA. |
| Supported engine / version | Engine-independent output (`.glb`, `.obj`, `.blend`); target engine is chosen by the user. Godot 3.6.3 can import `.glb`/`.obj` through its importer. |
| Dependencies | Python 3.9+, Blender 4.2+, `ffmpeg`; COLMAP + OpenMVS (or RealityScan) for photogrammetry; network for Overpass/Nominatim (or a manual `.osm` export); OSM data is ODbL — credit "© OpenStreetMap contributors (ODbL)". |
| License | MIT for code; data ODbL (see `DATA-LICENSE.md`); legal notes in `references/legal.md` |
| Status | **Reference only — not installed.** Not run. |
| Category | **B** (engine-independent), with heavy external dependencies |
| Recommended use in DEEPAN PROJECT X | Reference for the *real-city* pipeline: OSM building footprints, shared landscape tiling, GLB export and legal/OSM attribution. DEEPAN's city is fictional and procedural; do not switch the game to OSM data unless the user asks. Installing or running it needs the external tools above and user approval for downloads. |

## 5. Topic coverage (requested topics vs found skills)

| Requested topic | Best existing skill(s) found | Category | Status | Notes |
|---|---|---|---|---|
| Godot 3.x development | None. All Godot skills are 4.x. | — | — | Use the Category C skills with the API table in section 3.2, and the project's own 3.6.3 code/tests. |
| GDScript programming | `godot-gdscript` (awesome); `godot-gdscript-headless-testing` | C | Reference only | 4.x syntax; porting notes help in the reverse direction. |
| Procedural world generation | `procedural-gen` (installed), `godot-procedural-worlds`, `godot-procedural-generation` | B / C | 1 installed; others reference only | |
| Procedural terrain generation | `procedural-gen` + `references/noise.md` (installed) | B | Installed | Use `OpenSimplexNoise` in Godot 3.6.3. |
| Procedural city generation | `procedural-gen` (installed), `godot-procedural-worlds` (reference only) | B / C | partial | No skill specifically generates a fictional city; `city-3d` builds real cities from OSM. |
| Road network generation | `city-3d` (OSM roads), `procedural-gen` (graphs/grids) | B | Reference only | Project already builds a procedural road grid. |
| Urban architecture generation | `city-3d` (real buildings from OSM), `procedural-gen` | B | Reference only | No procedural-building specialist found. |
| 3D environment design | `godot-3d-essentials` (installed), `godot-3d-gameplay`, `game-visuals`, `level-design` | C / B | 1 installed | |
| Advanced terrain shaders | `shader-programming` (installed), `godot-shaders` (installed) | B / C | Installed (with translation) | |
| PBR material development | `godot-3d-essentials` (installed), `game-visuals`, `create-game-assets` | C / B | 1 installed | Map `StandardMaterial3D` → `SpatialMaterial`. |
| Texture optimization | `performance-optimization` (installed), `game-visuals` | B | Installed | Asset budgets in `references/profiling-and-budgets.md`. |
| Interior mapping shaders | Not covered by a named skill in the five sources. | — | — | Use `shader-programming` + `godot-shaders` to build it; verify on 3.6.3. |
| Parallax mapping | Not covered by a named skill. `parallax` is mentioned in a few skills only in passing. | — | — | Use `shader-programming` + `godot-shaders`; verify on 3.6.3. |
| Vehicle rendering | No vehicle-specific skill in the five sources. | — | — | Use `game-visuals` + `performance-optimization`. |
| Vehicle physics | `physics-tuning` (reference only) | B | Reference only | Covers fixed step/CCD/damping; no vehicle-specific skill. |
| NPC AI | `game-ai` (installed), `ai-behavior-trees-utility-ai`, `godot-navigation-ai` | B / C | 1 installed | |
| Traffic simulation | No dedicated traffic skill; `game-ai` + `performance-optimization` (seed/flow fields, spatial partition). | B | 1 installed | |
| Navigation and pathfinding | `game-ai` + `references/pathfinding.md` (installed), `godot-navigation-ai` | B / C | 1 installed | `AStarGrid2D` does not exist in 3.6.3. |
| Open-world architecture | `godot-game-architecture`, `godot-procedural-worlds`, `performance-optimization` | C / B | reference only + 1 installed | |
| World streaming | `godot-procedural-worlds` (reference only), `godot-procedural-generation` | C | Reference only | |
| LOD systems | `performance-optimization` + `references/profiling-and-budgets.md` (installed) | B | Installed | Project already has LOD/impostors in `world/ChunkManager.gd`. |
| Game performance optimization | `performance-optimization` (installed), `godot-performance-workflows` | B / C | 1 installed | |
| CPU and GPU profiling | `performance-optimization` (installed), `godot-performance-workflows` | B / C | 1 installed | No measurement on the real laptop yet. |
| Memory optimization | `performance-optimization` (installed) | B | Installed | Asset/texture budgets; `tools/audit_texture_budget.py` exists in the project. |
| Game testing and debugging | `godot-game-verification`, `godot-gdscript-headless-testing`, `godot-dev-director` | C | Reference only | Existing 3.6.3 tests work; the skill runners need adaptation. |
| Scene and resource management | `godot-nodes-scenes`, `godot-resources`, `godot-game-architecture` | C | Reference only | |

## 6. Installation record and next steps

- Installed (11): `performance-optimization`, `procedural-gen`, `game-ai`, `godot-3d-essentials`, `godot-shaders`, `shader-programming`, `godot-procedural-worlds`, `godot-performance-workflows`, `godot-programming-patterns`, `godot-gdscript-headless-testing`, `audio-design`.
- Verification: `cloud_manage_skills` list returned the eleven skills with `enabled: true` and the resource lists shown in section 2. `cloud_read_skill` could read the earlier six and `audio-design`; the other four new ones returned "Cloud skill not found" on read-back in this run, but they appear enabled in list.
- License fix done: `audio-design` was re-saved with the exact repository `LICENSE` text and `references/adaptive-music.md`. The list shows both. The skill reader returned a stale copy right after the save; verify the stored text in a later run.
- Not installed yet: `godot-navigation-ai`, `godot-procedural-generation`, `godot-3d-gameplay`, `gamedev-math`, `game-visuals`, `physics-tuning`, `router`, `city-3d` (reference only). Ask again in a new request to add up to 5 more.
- No game code was changed during this discovery and installation task. The project remains on Godot 3.6.3 and was not re-tested here because no engine code changed.
- Use the installed skills in later tasks: read the skill text and its reference files from the skill store before implementation; translate every Godot 4 API name using section 3.2; verify with the 3.6.3 headless binary and, for visuals or FPS, on the target laptop.
