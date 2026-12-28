# Map

| Path | Contents |
|---|---|
| `studio/blockout.luau` | builds the Glade, its doors and the maze in `workspace.Map`, and the ground of the Glade in Terrain |
| `src/textures.py` | makes the wall and door textures |
| `src/ivy.py` | renders the ivy cards in Blender 4.4 |
| `textures/` | the finished images |
| `out/` | intermediates, local only (not in git) |

## Rebuilding the textures

From this folder, with `blender` = Blender 4.4:

1. `blender -b --factory-startup --python src/ivy.py -- hang 4` (then `climb 5` and `clump 6`)
2. `python src/textures.py`
3. Upload the images as the group that owns the game, and put their ids in `IMAGES` in `studio/blockout.luau`

Until an image has its id, the script leaves it out and uses Roblox's own concrete and metal.
