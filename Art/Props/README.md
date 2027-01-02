# Props

The tools, the things players carry and what fills the stores. Modelled and textured by scripts, in three sets that each share one material each:

| Set | Models |
|---|---|
| Tools | Axe, Saw, Hammer, Ladle, Spoon, Pestle, Mortar, Charcoal, Bandage, Bowl, Pot, Bottle |
| Goods | Vegetables, Berries, Herbs, Water, Firewood, Stick, Log, Planks, Bunch |
| Clues | Scrap: the metal torn off the Alpha |

- `src/models.py` has the shapes, `src/materials.py` the materials, `src/kit.py` what they are built with.
- Sizes are in studs and in the game's own axes. The origin of a tool is the fist, with the tool along -z and its edge towards -y.

## Rebuilding

Blender 4.4, once for each set:

    blender -b --python src/build.py -- Tools
    blender -b out/Tools.blend --python src/preview.py -- picture.png

The first makes `out/Tools.glb`, with the textures inside, in a few minutes. Add `draft` at the end for a quick, rougher one.

## In the game

The sets are published to the group as models `137389144000190` (Tools), `116836543791636` (Goods) and `105507924283117` (Clues). Their meshes are in `ReplicatedStorage.PropMeshes`, which lives in the place file, one MeshPart per model. `Shared/Props.luau` builds everything from there, with the scale and the grip of each thing.

After importing a set again:

- The importer turns the meshes half round. The `PivotOffset` of each MeshPart has to be its origin: `CFrame.new(x, -y, z) * CFrame.Angles(0, math.pi, 0)`, with the `centre` that `out/<set>.json` gives.
- No collisions, touches or queries.
