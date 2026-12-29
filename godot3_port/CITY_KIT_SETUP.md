# City Kit integration

The city generator looks for the supplied modular City Kit under `res://assets/city_kit/`.

## Install the supplied assets

1. Download `DEEPAN_CITY_KIT_ASSETS.zip` from the project conversation.
2. Extract it into the Godot project root, preserving the `assets/city_kit/` folder.
3. Open the project with Godot 4.8 and allow the editor to import the glTF scenes and textures.
4. Run `res://main/Main.tscn`.

The generator prefers the City Kit's three complete building scenes and adds a small set of modular sidewalk details at district gateways. If the pack is not present, it falls back to the existing building assets/procedural scenery.

## Included source assets

- 153 glTF modular models with matching binary geometry files.
- The supplied texture pack, including PNG material maps and HDR environment maps.
- The pack was checked: all texture image URIs referenced by the 153 glTF files resolve to a file in the supplied texture archive.

## Performance note

Only a small number of modular sidewalk scenes are instantiated at district gateways to avoid excessive scene-node counts on mobile. The existing road/ground collision and player/NPC/vehicle/mission systems are not replaced by this asset integration.
