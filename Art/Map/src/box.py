"""Builds the Box: the cage, its gates, the lamps and ironwork of the shaft, the hatch over it, and what comes up in it.
Run from Art/Map: blender -b --factory-startup --python src/box.py [-- preview]
The floor of the cage is at y = 0. studio/blockout.luau puts the pieces together and Client/Box.local.luau moves them."""
import math, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from shape import *

start()
HALF, HIGH = 12.4, 9.0           # of the cage
GATE, LINTEL = 3.7, 7.6          # half width and height of the way out, in the front and the back
SHAFT, STEP = 14.0, 24.0         # half width of the shaft, height of one length of it
COLUMNS = [-HALF, -8.0, -GATE, GATE, 8.0, HALF]
objects = []

def bar(mesh, a, b, w, d=None, up=(0, 1, 0)):
    """a straight steel section from a to b"""
    a, b = V(a), V(b); along = (b - a).normalized()
    up = V(up) if abs(along.dot(V(up))) < 0.95 else V((1, 0, 0))
    side = along.cross(up).normalized(); top = side.cross(along)
    m = Matrix((( side.x, along.x, top.x, 0), (side.y, along.y, top.y, 0), (side.z, along.z, top.z, 0), (0, 0, 0, 1)))
    m.translation = (a + b) / 2
    mesh.board(m, (w, (b - a).length, d or w), 2)

def angle(mesh, a, b, w, inward, t=0.12):
    """an L section; inward points from the corner to the middle of the cage"""
    a, b = V(a), V(b)
    for i, j in ((0, 1), (1, 0)):
        axes = [k for k in range(3) if abs((b - a)[k]) < 1e-6]
        off = V((0, 0, 0)); off[axes[i]] = inward[axes[i]] * w / 2
        size = [0, 0, 0]; size[axes[i]] = w; size[axes[j]] = t
        along = next(k for k in range(3) if k not in axes); size[along] = abs((b - a)[along])
        mesh.board(Matrix.Translation((a + b) / 2 + off), tuple(size), 2)

def wire(mesh, origin, u, v, w, h, gap=0.62, r=0.035):
    """expanded metal: crossed strands over a panel of w by h, from its corner origin"""
    origin, u, v = V(origin), V(u), V(v); n = u.cross(v)
    for way in (1, -1):
        c = -h if way == 1 else 0
        c += gap / 2
        while c < (w if way == 1 else w + h):
            # the line x = c + way * y, cut to the panel
            ys = [0, h]
            lo = max(0, -c) if way == 1 else max(0, c - w)
            hi = min(h, w - c) if way == 1 else min(h, c)
            if hi - lo > 0.05:
                p = [origin + u * (c + way * y) + v * y + n * r * way * 0.6 for y in (lo, hi)]
                along = (p[1] - p[0]).normalized(); side = along.cross(n).normalized()
                ring = [side * r * 1.5, side * -r * 0.75 + n * r, side * -r * 0.75 - n * r]
                for i in range(3):
                    a, b = ring[i], ring[(i + 1) % 3]
                    mesh.face([p[0] + a, p[0] + b, p[1] + b, p[1] + a], [(0, 0), (0.01, 0), (0.01, 0.2), (0, 0.2)])
            c += gap

def bolt(mesh, p, n, r=0.11):
    p, n = V(p), V(n); mesh.tube([p, p + n * 0.09], [r, r * 0.9], 6, 1, 2, caps=(False, True))

def done(*meshes):
    for m in meshes: objects.append(m.build())

# ---------------------------------------------------------------- the cage
frame, net, roof = Mesh("Box_Frame", "steel", 1), Mesh("Box_Net", "steel", 2), Mesh("Box_Roof", "steel", 3)
for x in (-1, 1):
    for z in (-1, 1):
        angle(frame, (x * HALF, -0.9, z * HALF), (x * HALF, HIGH, z * HALF), 0.75, (-x, 0, -z), 0.16)
        # the shoes that run on the rails of the shaft, above and below, and the drive
        for y in (0.3, HIGH - 0.8):
            bar(frame, (x * (HALF + 0.1), y, z * (HALF - 1.2)), (x * (HALF + 0.75), y, z * (HALF - 1.2)), 0.5, 0.9)
            frame.tube([(x * (HALF + 0.72), y, z * (HALF - 1.2) - 0.55), (x * (HALF + 0.72), y, z * (HALF - 1.2) + 0.55)], [0.3, 0.3], 10, 2, 2)
        for k in range(3): bolt(frame, (x * (HALF - 0.16), 1.2 + k * 3.1, z * (HALF - 0.35)), (-x, 0, 0))
for side in range(4):
    turn = Matrix.Rotation(side * math.pi / 2, 4, "Y")
    gate = side % 2 == 0
    P = lambda x, y, d=0.0: turn @ V((x, y, -HALF + d))
    inn = turn.to_3x3() @ V((0, 0, 1)); alongside = turn.to_3x3() @ V((1, 0, 0))
    for x in COLUMNS[1:-1]:
        bar(frame, P(x, 0, 0.05), P(x, HIGH, 0.05), 0.34, 0.3, inn)
    # channel round the floor, the rail at the waist and the one at the top
    bar(frame, P(-HALF, -0.45, 0 if gate else 0.01), P(HALF, -0.45, 0 if gate else 0.01), 0.9, 0.3, inn)
    end = HALF - (0 if gate else 0.16) # one pair runs past the other: two faces in one place would flicker
    bar(frame, P(-end, HIGH), P(end, HIGH), 0.5, 0.3, inn)
    for x0, x1 in ((-HALF, -GATE), (GATE, HALF)) if gate else ((-HALF, HALF),):
        bar(frame, P(x0, 4.3, 0.02), P(x1, 4.3, 0.02), 0.3, 0.24, inn)
        bar(frame, P(x0, 0.35, 0.06), P(x1, 0.35, 0.06), 0.7, 0.12, inn) # kick plate
    if gate: bar(frame, P(-GATE, LINTEL, 0.03), P(GATE, LINTEL, 0.03), 0.4, 0.3, inn)
    for i, (x0, x1) in enumerate(zip(COLUMNS, COLUMNS[1:])):
        hole = gate and i == 2
        for y0, y1 in ((LINTEL, HIGH),) if hole else ((0.7, 4.3), (4.3, HIGH)):
            wire(net, P(x0, y0, -0.08), alongside, (0, 1, 0), x1 - x0, y1 - y0)
        if not hole and i in (0, 4): # braces against racking, on the outer bays only
            a, b = (x0, x1) if (i == 0) else (x1, x0)
            bar(frame, P(a, 4.3, 0.12), P(b, HIGH, 0.12), 0.24, 0.1, inn)
        for y in (4.3, HIGH):
            for s in (-1, 1): bolt(frame, P(x1 + s * 0.28 if i < 4 else x1 - 0.6, y, 0.17), inn)
# the roof: joists both ways, netting, and a hatch for whoever mends it
for x in (-8.0, -GATE, GATE, 8.0):
    bar(roof, (x, HIGH, -HALF), (x, HIGH, HALF), 0.32, 0.42)
for z in (-6.2, 0, 6.2):
    bar(roof, (-HALF, HIGH + 0.06, z), (HALF, HIGH + 0.06, z), 0.26, 0.3)
zs = [-HALF, -6.2, 0, 6.2, HALF]
for x0, x1 in zip(COLUMNS, COLUMNS[1:]):
    for z0, z1 in zip(zs, zs[1:]):
        wire(roof, (x0, HIGH + 0.12, z0), (1, 0, 0), (0, 0, 1), x1 - x0, z1 - z0, 0.72, 0.04)
# one sheet of plate somebody laid over a tear in the netting
roof.board(at(5.6, HIGH + 0.26, -9.6, 7), (3.6, 0.08, 4.4), 2)
# joists under the floor
for z in (-9, -4.5, 0, 4.5, 9): bar(frame, (-HALF, -0.75, z), (HALF, -0.75, z), 0.3, 0.5)
done(frame, net, roof)

# one leaf of a gate: hinge at x = 0, 1 stud above the floor of the cage is free of the frame round the hatch
leaf = Mesh("Box_Gate", "steel", 4)
w, h = GATE - 0.25, LINTEL - 0.5
for a, b in (((0.12, 0, 0), (0.12, h, 0)), ((w, 0, 0), (w, h, 0)), ((0, 0.12, 0), (w, 0.12, 0)), ((0, h, 0), (w, h, 0)), ((0, 3.9, 0), (w, 3.9, 0)), ((0.1, 0.2, 0.08), (w - 0.1, 3.8, 0.08))):
    bar(leaf, a, b, 0.24, 0.16, (0, 0, 1))
wire(leaf, (0, 0, 0), (1, 0, 0), (0, 1, 0), w, h)
for y in (0.9, h - 0.9): leaf.tube([(-0.05, y - 0.3, 0), (-0.05, y + 0.3, 0)], [0.17, 0.17], 8, 2, 2)
leaf.board(at(w - 0.35, 3.9, 0.16), (0.9, 0.5, 0.12), 2); bar(leaf, (w - 0.7, 3.9, 0.3), (w - 0.05, 3.9, 0.3), 0.12)
done(leaf)

# ---------------------------------------------------------------- the shaft, one length of it
rails, lamp = Mesh("Shaft_Iron", "steel", 5), Mesh("Shaft_Lamp", "steel", 6)
for x in (-1, 1):
    for z in (-1, 1): # the rails the shoes run on, with the brackets that hold them
        zz = z * (HALF - 1.2)
        bar(rails, (x * (SHAFT - 0.55), 0, zz), (x * (SHAFT - 0.55), STEP, zz), 0.3, 0.2, (0, 0, 1))
        bar(rails, (x * (SHAFT - 0.78), 0, zz), (x * (SHAFT - 0.78), STEP, zz), 0.14, 0.7, (0, 0, 1))
        for y in (2, 8, 14, 20): rails.board(at(x * (SHAFT - 0.2), y, zz), (0.4, 0.5, 1.7), 2)
for y in (0.6, 12.6): # the rings that hold the lining
    for s in (-1, 1):
        bar(rails, (-SHAFT, y, s * (SHAFT - 0.15)), (SHAFT, y, s * (SHAFT - 0.15)), 0.3, 0.8, (0, 1, 0))
        bar(rails, (s * (SHAFT - 0.15), y, -SHAFT), (s * (SHAFT - 0.15), y, SHAFT), 0.3, 0.8, (0, 1, 0))
for z, r in ((-5.2, 0.3), (-4.3, 0.2), (-3.85, 0.12)): # pipes up one side only
    rails.tube([(-SHAFT + 0.5, 0, z), (-SHAFT + 0.5, STEP, z)], [r, r], 8, 3, 2, caps=(False, False))
for y in (5, 17):
    rails.board(at(-SHAFT + 0.45, y, -4.6), (0.5, 0.25, 2.2), 2)
rails.tube([(-SHAFT + 0.5, 9.3, -5.2), (-SHAFT + 0.5, 10.2, -5.2)], [0.42, 0.42], 8, 3, 2) # a joint
for x in (4.6, 6.2): bar(rails, (x, 0, SHAFT - 0.45), (x, STEP, SHAFT - 0.45), 0.14, 0.3) # a ladder nobody uses
for i in range(16): bar(rails, (4.6, 0.75 + i * 1.5, SHAFT - 0.45), (6.2, 0.75 + i * 1.5, SHAFT - 0.45), 0.11)
done(rails)
# a strip light in its guard, along x, its back to the wall at z = 0; the tube itself is a part, lit from the game
lamp.board(at(0, 0, 0.12), (9.4, 0.9, 0.24), 2)
for x in (-4.6, 4.6): lamp.board(at(x, 0, 0.35), (0.25, 0.8, 0.5), 2)
for i in range(10): bar(lamp, (-4.05 + i * 0.9, -0.42, 0.24), (-4.05 + i * 0.9, 0.42, 0.24 + 0.0), 0.06)
for i in range(10):
    x = -4.05 + i * 0.9
    for a, b in (((x, -0.42, 0.2), (x, -0.3, 0.62)), ((x, -0.3, 0.62), (x, 0.3, 0.62)), ((x, 0.3, 0.62), (x, 0.42, 0.2))): bar(lamp, a, b, 0.06)
for y in (-0.15, 0.15): bar(lamp, (-4.6, y, 0.62), (4.6, y, 0.62), 0.05)
done(lamp)

# ---------------------------------------------------------------- the hatch: two leaves that slide apart under the ground
hatch, rim = Mesh("Hatch_Leaf", "steel", 7), Mesh("Hatch_Rim", "steel", 8)
L = SHAFT # one leaf covers x from 0 to L; its top is at y = 0
for i, z in enumerate((-10.5, -3.5, 3.5, 10.5)): # plates, not quite level with each other
    for x in (3.55, 10.5): hatch.board(at(x, -0.16 + hatch.rng.uniform(-0.03, 0.02), z), (6.94, 0.3, 6.94), 2)
hatch.board(at(0.25, -0.5, 0), (0.5, 0.96, 2 * SHAFT), 2) # the lip where they meet
for z in (-12, -8, -4, 0, 4, 8, 12): bar(hatch, (0.5, -0.75, z), (L, -0.75, z), 0.34, 0.9) # seen from below
for x in (5, 9.5): bar(hatch, (x, -0.95, -SHAFT), (x, -0.95, SHAFT), 0.3, 0.5)
for z in (-13.6, -7.4, -6.6, -0.4, 0.4, 6.6, 7.4, 13.6):
    for x in (1.1, 3.5, 5.9, 8.1, 10.5, 13): bolt(hatch, (x, -0.01, z), (0, 1, 0), 0.13)
for z in (-6, 6): # lifting eyes, folded flat
    hatch.tube([(1.6, 0.05, z - 0.5), (2.3, 0.05, z - 0.5), (2.3, 0.05, z + 0.5), (1.6, 0.05, z + 0.5)], [0.08] * 4, 6, 1, 2)
for s in (-1, 1): # the frame round it, level with the floor of the cage
    for k in range(4):
        x, z = -12 + k * 8, -10.5 + k * 7
        rim.board(at(x, -0.35, s * (SHAFT + 1)), (7.94, 1.0, 2), 2); rim.board(at(s * (SHAFT + 1), -0.35, z), (2, 1.0, 6.94), 2)
        for d in (-3, 0, 3):
            bolt(rim, (x + d, 0.15, s * (SHAFT + 1.4)), (0, 1, 0), 0.15); bolt(rim, (s * (SHAFT + 1.4), 0.15, z + d * 0.8), (0, 1, 0), 0.15)
done(hatch, rim)

# ---------------------------------------------------------------- what it brings
drum = Mesh("Box_Drum", "steel", 9)
ys = [0, 0.1, 0.12, 1.15, 1.25, 1.35, 2.35, 2.45, 2.55, 3.55, 3.57, 3.67]
rs = [1.12, 1.12, 1.06, 1.06, 1.13, 1.06, 1.06, 1.13, 1.06, 1.06, 1.12, 1.12]
drum.tube([(0, y, 0) for y in ys], rs, 16, 4, 2)
drum.tube([(0.6, 3.66, 0), (0.6, 3.76, 0)], [0.16, 0.16], 8, 1, 2)
crate = Mesh("Box_Crate", "boards", 10)
s = 3.2
for i in range(4):
    o = (i + 0.5) * s / 4 - s / 2
    for z in (-1, 1): crate.board(at(0, o + s / 2, z * (s / 2 - 0.08)), (s, s / 4 - 0.06, 0.16)); crate.board(at(z * (s / 2 - 0.08), o + s / 2, 0), (0.16, s / 4 - 0.06, s - 0.3))
    crate.board(at(0, s - 0.08, o), (s, 0.16, s / 4 - 0.05))
for x in (-1, 1):
    for z in (-1, 1):
        crate.board(at(x * (s / 2 - 0.2), s / 2, z * (s / 2 + 0.06)), (0.45, s, 0.14), 5); crate.board(at(x * (s / 2 + 0.06), s / 2, z * (s / 2 - 0.2)), (0.14, s, 0.45), 5)
done(drum, crate)

if "preview" in sys.argv:
    for o in objects:
        c = o["centre"]; o.location = (c[0], -c[2], c[1])
    place = {o.name: o for o in objects}
    def put(name, x, y, z, turn=0):
        o = place[name].copy(); bpy.context.scene.collection.objects.link(o)
        c = place[name]["centre"]; m = at(x, y, z, turn) @ V(c)
        o.location = (m.x, -m.z, m.y); o.rotation_euler = (0, 0, math.radians(turn))
    for n in ("Hatch_Leaf", "Shaft_Iron", "Shaft_Lamp", "Box_Drum", "Box_Crate", "Hatch_Rim", "Box_Gate"): place[n].hide_render = True
    place["Shaft_Iron"].location.z += 0
    for n, a in (("Box_Gate", (-GATE + 0.12, 0.4, -HALF)), ("Box_Drum", (9, 0, 8)), ("Box_Drum", (6.5, 0, 9.5)), ("Box_Crate", (-8.5, 0, 9)), ("Hatch_Leaf", (20, 0, 0)), ("Shaft_Iron", (0, 30, 0)), ("Shaft_Lamp", (-20, 4, -14)), ("Hatch_Rim", (0, 0, 0))):
        put(n, *a)
        for o in bpy.context.scene.collection.objects: o.hide_render = o.hide_render and o.name in place
    preview("box", [((-26, 14, -34), (2, 3, 0)), ((3, 5, 7), (-5, 5, -8)), ((-27, 5, -22), (-20, 4, -14))], lamp=(0, 7, 0))
else:
    export("box", objects)
