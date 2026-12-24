# Deepan Project X

A fully explorable 3D open-world mission game built with Godot 4.

## Run

Open this folder in Godot 4 or run it from the Codespaces terminal:

```bash
godot --path . --editor
xvfb-run -a godot --path . --headless --quit
```

Run the smoke test:

```bash
xvfb-run -a godot --headless --path . --script res://tests/smoke_test.gd
```

Import and quit the project:

```bash
xvfb-run -a godot --headless --path . --editor --quit
```

Run the main scene headlessly for 300 frames:

```bash
xvfb-run -a godot --headless --path . --quit-after 300
```

Run the gameplay test:

```bash
xvfb-run -a godot --headless --path . --script res://tests/gameplay_test.gd
```

Export builds with the Godot export CLI. Add an export preset in the editor first, then:

```bash
godot --headless --path . --export-release "Linux/X11" build/Deepan-Project-X.x86_64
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

## Open World

The city uses the imported building, brick, character, and animation assets:

- 3 large-scale building models.
- 19 unique animated character GLB models.
- Procedural road grid, intersections, cars, lighting, and NPC population.
- Fictional districts: Downtown, Old Quarter, Creative District, Harbor Point, Central Park, and Metro District.
