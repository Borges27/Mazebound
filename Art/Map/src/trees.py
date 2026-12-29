"""Grows the trees and the bush: a wood mesh and a leaf mesh for each. Run from Art/Map:
blender -b --factory-startup --python src/trees.py [-- preview]"""
import math, random, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from shape import *

def wander(rng, start, heading, length, steps, wobble, lift):
    """a branch: points that drift, and bend up to the light (lift) as they go"""
    points, d = [V(start)], V(heading).normalized()
    for _ in range(steps):
        d = (d + V((rng.gauss(0, wobble), rng.gauss(0, wobble) + lift, rng.gauss(0, wobble)))).normalized()
        points.append(points[-1] + d * length / steps)
    return points

def along(points, t):
    f = t * (len(points) - 1); i = min(int(f), len(points) - 2)
    return points[i].lerp(points[i + 1], f - i), (points[i + 1] - points[i]).normalized()

def card(leaves, rng, base, up, size, centre, reach):
    """one twig from the sheet, growing from base along up. Lit as part of a round crown, on both sides"""
    up = up.normalized()
    side = up.cross(V((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1)))).normalized()
    k = rng.randrange(4); flip = rng.random() < 0.5
    u0, v0 = (k % 2) / 2, (k // 2) / 2
    uv = [(u0, v0), (u0 + 0.5, v0), (u0 + 0.5, v0 + 0.5), (u0, v0 + 0.5)]
    if flip: uv = [uv[1], uv[0], uv[3], uv[2]]
    half = side * size / 2
    pts = [base - half, base + half, base + half + up * size, base - half + up * size]
    normals = []
    for p in pts:
        n = V([(p[i] - centre[i]) / reach[i] for i in range(3)]) + V((0, 0.35, 0))
        normals.append(n.normalized())
    leaves.face(pts, uv, True, normals)
    leaves.face(pts[::-1], uv[::-1], True, normals[::-1])

def tree(name, seed, tall, spread, bare, limbs, stout, lean=0.05, cards=1.0):
    rng = random.Random(seed)
    wood, leaves = Mesh(f"{name}_Wood", "bark", seed), Mesh(f"{name}_Leaves", "leaves", seed)
    r0 = tall * stout
    trunk = wander(rng, (0, 0, 0), (rng.gauss(0, lean), 1, rng.gauss(0, lean)), tall * 0.86, 9, 0.07, 0.05)
    # roots flare out of the ground in uneven lobes; the first ring is below it
    trunk.insert(1, trunk[0].lerp(trunk[1], 0.3)); trunk.insert(0, V((0, -1.5, 0)))
    grow = [1.95, 1.7, 1.18] + [1 - 0.86 * (i / 9) ** 1.1 for i in range(1, 10)]
    phase = [rng.random() * 6.28 for _ in range(2)]
    flare = [0.24, 0.2, 0.07]
    wood.tube(trunk, [r0 * g for g in grow], 9, 5.5, None, (False, True), lambda i, a: 1 + (flare[i] if i < 3 else 0.03) * (math.sin(a * 4 + phase[0]) + 0.6 * math.sin(a * 7 + phase[1])))
    crown = V((0, tall * (bare + 1) / 2, 0)); reach = V((spread / 2, tall * (1 - bare) / 2, spread / 2))
    size = min(spread * 0.29, 8.5) # leaves keep their size on a big tree
    spots = []
    heading = rng.random() * 6.28
    for i in range(limbs):
        t = bare * 0.95 + (0.84 - bare) * (i / (limbs - 1)) ** 0.9 + rng.gauss(0, 0.015)
        heading += 2.4 + rng.gauss(0, 0.35)
        start, _ = along(trunk[2:], min(0.97, t / 0.86))
        level = (start.y - crown.y) / reach.y
        out = spread / 2 * math.sqrt(max(0.12, 1 - max(0, level + 0.15) ** 2)) * rng.uniform(0.62, 0.92)
        rise = rng.uniform(0.25, 0.6) + 0.5 * max(0, level)
        limb = wander(rng, start, (math.cos(heading), rise, math.sin(heading)), out * math.sqrt(1 + rise * rise * 0.7), 6, 0.13, 0.06)
        thick = r0 * (0.46 - 0.24 * (i / limbs)) * rng.uniform(0.85, 1.15)
        # few sides and rings on the branches: the leaves hide most of them, and there are hundreds of trees
        wood.tube(limb[::2], [thick * (1 - 0.85 * (j / 6)) for j in range(0, 7, 2)], 5, 5.5, None, (False, False))
        for j in range(4):
            s = 0.35 + 0.17 * j + rng.gauss(0, 0.04)
            p, d = along(limb, s)
            swing = d.cross(V((0, 1, 0))).normalized() * (1 if j % 2 else -1)
            sub = wander(rng, p, d * 0.6 + swing * rng.uniform(0.6, 1) + V((0, rng.uniform(0, 0.7), 0)), out * rng.uniform(0.36, 0.55), 3, 0.16, 0.05)
            wood.tube([sub[0], sub[3]], [thick * (1 - 0.8 * s) * g for g in (0.7, 0.1)], 3, 5.5, None, (False, False))
            spots += [along(sub, f) for f in (0.4, 0.7, 1.0)]
        spots += [along(limb, f) for f in (0.6, 0.8, 1.0)]
    spots += [along(trunk, f) for f in (0.86, 0.93, 1.0, 1.0)]
    for p, d in spots:
        for _ in range(int(cards) + (rng.random() < cards % 1)):
            away = V([(p[i] - crown[i]) / reach[i] for i in range(3)])
            up = d * 0.7 + away * 0.6 + V((rng.gauss(0, 0.55), rng.gauss(0.15, 0.45), rng.gauss(0, 0.55)))
            card(leaves, rng, p - up.normalized() * size * 0.12, up, size * rng.uniform(0.85, 1.25), crown, reach)
    return [wood, leaves]

def bush(name, seed):
    rng = random.Random(seed); leaves = Mesh(f"{name}_Leaves", "leaves", seed)
    for i in range(24):
        a, out = i * 2.4, math.sqrt(i / 24)
        up = V((math.cos(a) * out * 1.1, rng.uniform(0.5, 1), math.sin(a) * out * 1.1))
        card(leaves, rng, V((math.cos(a) * out * 1.3, -0.35, math.sin(a) * out * 1.3)), up, rng.uniform(1.9, 2.9), V((0, 0.4, 0)), V((2.2, 2, 2.2)))
    return [leaves]

start()
KINDS = {
    "TreeA": lambda: tree("TreeA", 5, 34, 22, 0.42, 9, 0.027), # grown close together: long bare trunks
    "TreeB": lambda: tree("TreeB", 11, 34, 21, 0.36, 9, 0.024, 0.12),
    "TreeC": lambda: tree("TreeC", 23, 34, 23, 0.47, 8, 0.03, 0.08, 1.15),
    "Fruit": lambda: tree("Fruit", 31, 14, 12, 0.3, 7, 0.034, 0.1, 0.9), # the orchard: short and round
    "Old": lambda: tree("Old", 47, 62, 44, 0.3, 14, 0.036, 0.04, 3.6),
    "Bush": lambda: bush("Bush", 3),
}
objects = {}
for kind, make in KINDS.items():
    objects[kind] = [m.build() for m in make()]
export("trees", [o for group in objects.values() for o in group])
if "preview" in sys.argv:
    spots = {"TreeA": (-14, 0), "TreeB": (8, 6), "TreeC": (30, -4), "Fruit": (-32, -14), "Old": (-20, 60), "Bush": (4, -14)}
    for kind, group in objects.items():
        for o in group:
            c = o["centre"]; x, z = spots[kind]; o.location = (c[0] + x, -(c[2] + z), c[1])
    preview("trees", [((4, 6, -46), (0, 19, 0)), ((-8, 6, -20), (6, 30, 14))])
