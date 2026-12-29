# Creature

| Path | Contents |
|---|---|
| `Creature.blend` | final model, textured and rigged |
| `Creature_Animated.blend` | same model with the Walk and Run actions |
| `export/` | FBX files for Roblox; the game uses `Creature_1k.fbx`, and `Creature_Far.fbx` from far away |
| `textures/` | baked 2048 textures |
| `previews/` | renders and GIFs |
| `src/` | scripts that generate everything in Blender 4.4 |
| `studio/` | scripts that build the attacks, wall moves, idle and player reactions in Roblox Studio |
| `out/`, `ref/` | intermediates and references, local only (not in git) |

The behaviour script is `Server/Creature.server.luau`, at the root of the repository.

## Rebuilding

Run from this folder (`Art/Creature`) in Git Bash, with `blender` = Blender 4.4:

1. `bash src/run.sh`: builds `out/work.blend` (compares it with `ref/ref.png`)
2. `blender -b out/work.blend --python src/bake.py -- Body` (then `LegsR`, `LegsL`, `Tail`)
3. `blender -b --python src/assemble.py`: rig, `Creature.blend` and `export/`
4. `blender -b Creature.blend --python src/light.py`: `export/Creature_1k.fbx`
5. `blender -b Creature.blend --python src/anim.py`: `Creature_Animated.blend`
6. `blender -b Creature_Animated.blend --python src/export_anim.py -- Walk` (then `Run`)
7. `blender -b Creature.blend --python src/far.py`: `export/Creature_Far.fbx`, the light version (add `-- preview` to compare both in `out/`)

## Importing into Studio

- Turn on `DoubleSided` on the meshes: the body skin was exported facing inwards.
- The front shoulders (`FrontR_Upper`, `FrontL_Upper`) were moved against the body in Studio only.
- The light version lives in the same model: move its four `Far…` meshes into `Creature` with their `Motor6D` on the creature's `RootPart`, copy each `SurfaceAppearance` from the full mesh, and set `Transparency` to 1. They follow the same bones. `Client/CreatureDetail.local.luau` swaps the two by distance.
