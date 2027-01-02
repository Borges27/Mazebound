# Map

| Path | Contents |
|---|---|
| `studio/blockout.luau` | builds the Glade, its doors and the maze in `workspace.Map`, and the ground of the Glade in Terrain |
| `studio/box.luau` | builds the Box: the cage, its shaft and the hatch. Run it after `blockout.luau` |
| `studio/clues.luau` | paints the numbers of the sectors on the walls, and builds the body of the earlier Glader in `ServerStorage.Clues`. Run it after `blockout.luau` |
| `src/textures.py` | makes the wall, door, bark, timber and leaf textures |
| `src/clues.py` | makes the marks that lead to the Alpha (`clue_*`) and the numbers of the sectors (`number_*`). Their ids are in `Server/Clues.luau`, `Client/Clues.local.luau` and `studio/clues.luau` |
| `src/ivy.py`, `src/leaves.py` | render the ivy cards and the leaf sheet in Blender 4.4 |
| `src/trees.py`, `src/homestead.py`, `src/buildings.py` | build the trees, the bush, the Homestead and the other buildings in Blender 4.4 |
| `src/box.py` | builds the cage, the shaft, the hatch and the supplies of the Box in Blender 4.4 |
| `src/shape.py`, `src/carpentry.py` | shared by them: meshes, and walls, roofs, doors and furniture of rough timber |
| `models/` | the exported models, geometry only |
| `textures/` | the finished images |
| `out/` | intermediates, local only (not in git) |

The size of the maze, its sectors and its plan are in `Server/Maze.luau`, which also moves the walls during the game. Build the map again after changing them. `Shared/Sliding.luau` says how a wall or a gate slides, and `Client/Sliding.local.luau` draws it, with its sound, dust and tremor. In the same way `Shared/Ride.luau` says how the Box moves and `Client/Box.local.luau` draws it. Its shaft is as deep as the ride is long: run `box.luau` again after changing the speeds.

## Rebuilding the textures

From this folder, with `blender` = Blender 4.4:

1. `blender -b --factory-startup --python src/ivy.py -- hang 4` (then `climb 5` and `clump 6`), and the same with `src/leaves.py`
2. `python src/textures.py`
3. Upload the images as the group that owns the game, and put their ids in `IMAGES` in `studio/blockout.luau`

Until an image has its id, the script leaves it out and uses Roblox's own concrete and metal.

## Rebuilding the models

1. `blender -b --factory-startup --python src/trees.py` and the same with `src/homestead.py` and `src/buildings.py`; add `-- preview` (for the Homestead `-- preview front`, `stairs`, `inside` or `upper`; for the others `-- preview Kitchen front`, `inside` or `other`) to render them in `out/`
2. Upload the `.glb` files as Models of the group, insert them once to read each `MeshId`, and delete the inserted copies
3. Put the ids, and the sizes and centres the scripts print, in `SHAPES` in `studio/blockout.luau`. Those of `src/box.py` go in `MESHES` in `studio/box.luau`

`homestead.py` and `buildings.py` also write the solid boxes of their buildings into `studio/blockout.luau`. The models themselves have no collisions.
