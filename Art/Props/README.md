# Props

The tools, the things players carry and what fills the stores. Modelled and textured by scripts, in two sets that share one material each:

| Set | Models |
|---|---|
| Tools | Axe, Saw, Hammer, Ladle, Spoon, Pestle, Mortar, Charcoal, Bandage, Bowl, Pot, Bottle |
| Goods | Vegetables, Berries, Herbs, Water, Firewood, Stick, Log, Planks, Bunch |

- `src/models.py` has the shapes, `src/materials.py` the materials, `src/kit.py` what they are built with.
- Sizes are in studs and in the game's own axes. The origin of a tool is the fist, with the tool along -z and its edge towards -y.

## Rebuilding

Blender 4.4, once for `Tools` and once for `Goods`:

    blender -b --python src/build.py -- Tools
    blender -b out/Tools.blend --python src/preview.py -- picture.png

The first makes `out/Tools.glb`, with the textures inside, in a few minutes. Add `draft` at the end for a quick, rougher one.
