"""Builds the other buildings of the Glade, each for the work done in it.
Run from Art/Map: blender -b --factory-startup --python src/buildings.py [-- preview Kitchen front]
Their solid boxes go into studio/blockout.luau."""
import math, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from carpentry import *

start()
kits = {}
def new(name, seed):
    kits[name] = site(name, seed, one_sheet=True)
    return kits[name]

def cover(k, w, d, high, rise, sag=0.4, over=4, beams=()):
    """a gable roof over a room, with its ends closed and beams across at the top of the walls"""
    k.roof(at(), w + over, d + 5, rise, high, "Roof", sag)
    for x in (-w / 2 + 0.4, w / 2 - 0.4): k.gable_end(at(), x, d + 5, rise, high, d)
    for x in beams: k.pole(k.logs, (x, high + 0.1, -d / 2 - 0.8), (x + k.g(0, 0.2), high + 0.1, d / 2 + 0.8), 0.42, bark=True)
def ground_floor(k, w, d):
    k.planks(k.floors, at(), w - 1, d - 1, 0.35); k.box("Floor", at(0, 0.05, 0), (w, 0.6, d))
def leaf(k, m, w, h):
    """a door of boards with a Z of braces, hinge at x = 0, its face towards +z"""
    n = max(3, round(w / 1.1))
    for i in range(n): k.walls.board(m @ at((i + 0.5) * w / n, h / 2 + k.g(0, 0.06), 0), (w / n - 0.05, h, 0.2))
    for y in (0.16, 0.84): k.walls.board(m @ at(w / 2, h * y, 0.2), (w - 0.2, 0.6, 0.2), 5)
    k.walls.board(m @ at(w / 2, h / 2, 0.2, roll=math.degrees(math.atan2(h * 0.6, w - 0.6))), (math.hypot(h * 0.6, w - 0.6), 0.5, 0.18), 5)
    k.box("Door", m @ at(w / 2, h / 2, 0), (w, h, 0.4))
def shelf(k, m, w, h, levels, d=2):
    """open shelves, back to -z"""
    for x in (-w / 2, w / 2):
        for z in (0.15, d): k.pole(k.inside, m @ V((x, 0, z)), m @ V((x, h, z)), 0.15, sides=5)
    ys = [0.8 + i * (h - 1.2) / (levels - 1) for i in range(levels)]
    for y in ys:
        for z in (0.3, 0.75): k.inside.board(m @ at(0, y + k.g(0, 0.02), d * z, k.g(0, 0.4)), (w + 0.5, 0.16, d / 2 - 0.04))
    k.box("Shelf", m @ at(0, h / 2, d / 2), (w + 0.4, h, d))
    return ys
def jar(k, p, r, h, kind=3):
    p = V(p); k.inside.tube([p, p + V((0, h * 0.55, 0)), p + V((0, h * 0.8, 0)), p + V((0, h, 0))], [r * 0.85, r, r * 0.55, r * 0.62], 7, 5, kind)
def sack(k, m, s=1.0):
    k.cloth.tube([m @ V((0, y * s, 0)) for y in (0, 0.5, 1.4, 1.9, 2.3)], [r * s for r in (0.75, 0.98, 0.82, 0.3, 0.42)], 8)
def crate(k, m, s, solid=True):
    n = max(2, round(s))
    for turn in (0, 90, 180, 270):
        f = m @ at(turn=turn)
        for i in range(n): k.inside.board(f @ at(0, (i + 0.5) * s / n, s / 2 - 0.12), (s - 0.1, s / n - 0.07, 0.16))
        for x in (-1, 1): k.inside.board(f @ at(x * (s / 2 - 0.25), s / 2, s / 2 + 0.02), (0.45, s, 0.16), 5)
    for i in range(n): k.inside.board(m @ at((i + 0.5) * s / n - s / 2, s - 0.12, 0), (s / n - 0.07, 0.16, s - 0.1))
    if solid: k.box("Crate", m @ at(0, s / 2, 0), (s, s, s))
def cask(k, m, r, h, staves=12, bulge=0.1, solid="Barrel"):
    """staves held by hoops. m is the middle of its foot"""
    for i in range(staves):
        f = m @ at(turn=360 * i / staves)
        wide = 2 * math.tan(math.pi / staves)
        for y0, y1 in ((0, 0.5), (0.5, 1)):
            r0, r1 = (r * (1 - bulge + bulge * (1 - (2 * t - 1) ** 2)) for t in (y0, y1))
            kind = i % 6; u = i * 0.13
            a, b2, w0, w1 = f @ V((0, y0 * h, r0)), f @ V((0, y1 * h, r1)), wide * r0 / 2, wide * r1 / 2
            side = (f @ V((1, 0, 0))) - (f @ V((0, 0, 0)))
            s0, s1 = k.walls.strip(kind, 0.02), k.walls.strip(kind, 0.98)
            k.walls.face([a - side * w0, a + side * w0, b2 + side * w1, b2 - side * w1], [(u + y0 * h / BOARD, s0), (u + y0 * h / BOARD, s1), (u + y1 * h / BOARD, s1), (u + y1 * h / BOARD, s0)])
    lid = [m @ V((math.sin(a) * r * (1 - bulge), h * 0.96, math.cos(a) * r * (1 - bulge))) for a in (i * 2 * math.pi / staves for i in range(staves))]
    k.walls.face(lid, [(0.5 + (i % 5) * 0.05, k.walls.strip(4, 0.5 + 0.45 * math.sin(i))) for i in range(staves)])
    for y in (0.13, 0.38, 0.62, 0.87):
        rr = r * (1 - bulge + bulge * (1 - (2 * y - 1) ** 2)) * 1.035
        k.poles.tube([m @ V((0, y * h - 0.08 * r ** 0.5, 0)), m @ V((0, y * h + 0.08 * r ** 0.5, 0))], [rr, rr], staves, 5, 5, caps=(False, False))
    if solid: k.box(solid, m @ at(0, h / 2, 0), (r * 1.75, h, r * 1.75))
def cot(k, m):
    for x in (-3.4, 3.4):
        for z in (-1.6, 1.6): k.pole(k.inside, m @ V((x, 0, z)), m @ V((x, 2.6 if x < 0 else 2, z)), 0.2, sides=6)
    for z in (-1.6, 1.6): k.pole(k.inside, m @ V((-3.7, 1.4, z)), m @ V((3.7, 1.4, z)), 0.17, sides=6)
    for i in range(3): k.inside.board(m @ at(0, 1.6, -1.1 + i * 1.1), (6.9, 0.16, 1.05))
    k.cloth.board(m @ at(0.6, 1.85, 0, k.g(0, 1.5)), (5.2, 0.35, 3.1)); k.cloth.board(m @ at(-2.8, 1.95, 0, k.g(0, 6)), (1.1, 0.5, 2.3))
    k.box("Bed", m @ at(0, 1, 0), (7.2, 2, 3.6))
def bench(k, m, w, d=3, h=3.2):
    """a work bench against a wall"""
    n = 3
    for i in range(n): k.inside.board(m @ at(0, h - 0.15, (i + 0.5) * d / n - d / 2, k.g(0, 0.3)), (w + k.g(0, 0.15), 0.3, d / n - 0.04))
    for x in (0.8 - w / 2, w / 2 - 0.8):
        for z in (-1, 1): k.pole(k.inside, m @ V((x, 0, z * (d / 2 - 0.4))), m @ V((x, h - 0.3, z * (d / 2 - 0.4))), 0.2, sides=6)
    k.inside.board(m @ at(0, h * 0.35, 0), (w - 1.2, 0.2, d - 0.8)); k.box("Bench", m @ at(0, h / 2, 0), (w, h, d))
def hay(k, m):
    k.straw.board(m @ at(0, 1.05, 0), (4.4, 2.1, 2.3))
    for x in (-1.2, 1.2): k.poles.board(m @ at(x, 1.05, 0), (0.1, 2.2, 2.4), 5)
    k.box("Hay", m @ at(0, 1.05, 0), (4.4, 2.1, 2.3))

# KITCHEN: a wide door, a hatch to hand the food out under an awning, a hearth at the back (its stones are in the generator)
k = new("Kitchen", 11)
k.board_room(at(), 40, 24, 12, {"front": [(-6, 6, 0, 9), window(-13, 8, 3.4, 8)], "right": [window(0, 6)], "left": [window(0, 6)]}, 0)
ground_floor(k, 40, 24); cover(k, 40, 24, 12, 8, beams=(-12, 0, 9))
slope = at(13, 9.9, -16.2, 0, -14); k.lean(slope, 13, 8, "Awning")
for x in (7.4, 18.6):
    k.pole(k.logs, (x, -0.8, -19.4), (x + k.g(0, 0.2), 9, -19.4), 0.42, bark=True); k.box("Post", at(x, 4.5, -19.4), (0.9, 9, 0.9)); k.lash((x, 8.6, -19.4), (0, 1, 0), 0.42)
k.inside.board(at(13, 3.45, -12.9), (8.6, 0.25, 2.2), 4) # the counter of the hatch
bench(k, at(13, 0.35, -9.6), 8, 2.6); bench(k, at(-6, 0.35, 9.4), 12)
for i, y in enumerate(shelf(k, at(-15.5, 0.35, 11, 180), 6, 7.5, 4)):
    for j in range(4): jar(k, (-17.6 + j * 1.35 + k.g(0, 0.1), y + 0.43, 10.1), k.rng.uniform(0.32, 0.5), k.rng.uniform(0.8, 1.3), k.rng.randrange(5))
for x, z, s in ((-17, -8.6, 1.1), (-15, -9.4, 1), (-17.6, -6.4, 0.95)): sack(k, at(x, 0.35, z, k.g(0, 40), 0, k.g(0, 5)), s)
k.box("Sacks", at(-16.6, 1.2, -8), (4, 2, 5))
for x, r in ((-8, 0.6), (-4.6, 0.45)): jar(k, (x, 3.55, 9.2), r, r * 1.9, 5)
for i in (-1, 0, 1): k.eating_table(at(i * 15, 0, -30 + abs(i) * 2, 90 + i * 7), 13)

# INFIRMARY: logs keep it cool. The quarantine is a separate room with a barred window
k = new("Infirmary", 12)
k.log_room(at(), 46, 28, 12, {"front": [(-4, 4, 0, 9), window(-14), window(14)], "back": [window(-8), window(8)], "right": [window(0, 6)], "left": [window(0, 6)]})
ground_floor(k, 46, 28); cover(k, 46, 28, 12, 9, beams=(-14, 0, 14))
for x in (-19.5, -12.5, 7, 14, 20.4): cot(k, at(x, 0.35, 8.2, 90))
cot(k, at(-19.5, 0.35, -8, 90))
bench(k, at(12, 0.35, -11.2), 9, 2.8)
for x, r in ((9, 0.35), (10, 0.45), (11.2, 0.3), (14, 0.5)): jar(k, (x, 3.55, -11.4 + k.g(0, 0.2)), r, r * 2.4, k.rng.randrange(5))
for y in shelf(k, at(21.2, 0.35, -7, -90), 5, 7.5, 4):
    for j in range(3): jar(k, (20.4, y + 0.43, -8.6 + j * 1.5 + k.g(0, 0.1)), k.rng.uniform(0.28, 0.42), k.rng.uniform(0.7, 1.2), k.rng.randrange(5))
q = at(38, 0, 3)
k.board_room(q, 20, 20, 11, {"front": [(-3, 3, 0, 9)], "right": [window(0, 5, 5, 8.6)]}, 0)
k.planks(k.floors, q, 19, 19, 0.35); k.box("Floor", q @ at(0, 0.05, 0), (20, 0.6, 20))
for i in range(4): k.pole(k.poles, q @ V((9.5, 4.8, -1.8 + i * 1.2)), q @ V((9.5, 8.8, -1.8 + i * 1.2)), 0.2, sides=6)
k.box("Bars", q @ at(9.5, 6.8, 0), (0.6, 3.6, 5))
k.lean(q @ at(0, 11.8, 0, 0, -4), 21, 23)
for s, w, l in sides(20, 20, 0.5): # closes the gap under the sloping roof
    if s == "back": k.walls.board(q @ w @ at(0, 11.8, 0.1), (20, 1.7, 0.3))
    elif s != "front": k.walls.board(q @ w @ at(0, 11.3, 0.1), (20, 0.9, 0.3))
cot(k, q @ at(-6.5, 0.35, 4.8, 90)); cot(k, q @ at(6.5, 0.35, 4.8, 90))

# WORKSHOP: more opening than wall, so that long timber goes in
k = new("Workshop", 13)
k.board_room(at(), 42, 26, 13, {"front": [(-7, 7, 0, 10.4), window(-14.5, 8, 3.4, 9), window(14.5, 8, 3.4, 9)], "left": [window(0, 6)], "right": [window(0, 6)]}, 0.5)
ground_floor(k, 42, 26); cover(k, 42, 26, 13, 8, beams=(-13, -4.5, 4.5, 13))
bench(k, at(-8, 0.35, 10.6), 18); bench(k, at(-18.4, 0.35, -5.5, 90), 8)
for i in range(4): # timber on a rack
    for j in range(4 - i % 2): k.inside.board(at(13 + k.g(0, 0.3), 1.2 + i * 1.5 + 0.12, 9.6 + j * 0.75), (13 + k.g(0, 0.5), 0.35, 0.65))
    k.poles.board(at(8.5, 1 + i * 1.5, 10.8), (0.4, 0.3, 3.2), 5); k.poles.board(at(17.5, 1 + i * 1.5, 10.8), (0.4, 0.3, 3.2), 5)
for x in (8.5, 17.5):
    for z in (9.2, 12): k.pole(k.poles, (x, 0.3, z), (x, 7, z), 0.24, sides=6)
k.box("Rack", at(13, 3.4, 10.7), (13.4, 6.8, 3.2))
for i in range(7): # tools hang on pegs over the bench
    x = -15.5 + i * 2.4; long = k.rng.uniform(1.8, 3)
    k.pole(k.inside, (x, 8.4, 11.9), (x + k.g(0, 0.1), 8.4 - long, 11.9), 0.09, sides=5)
    k.inside.board(at(x, 8.4 - long, 11.85, roll=k.g(0, 4)), (k.rng.choice((0.9, 1.2, 0.5)), 0.4, 0.22), 5)
k.poles.board(at(-8.3, 8.4, 12.1), (17.6, 0.45, 0.25), 5)
for x in (6, 11): # sawhorses with a plank across
    for s in (-1, 1):
        for z in (-1.2, 1.2): k.pole(k.inside, (x + s * 0.8, 0.35, z - 3 + z * 0.2), (x, 2.8, z - 3), 0.16, sides=5)
    k.inside.board(at(x, 2.85, -3), (0.5, 0.45, 3.2), 5)
k.inside.board(at(8.6, 3.2, -3.1, 2), (9.5, 0.25, 1.3)); k.box("Sawhorse", at(8.5, 1.8, -3), (9.5, 3, 3))

# STORAGE: logs and only narrow slits, to keep hands and rats out
k = new("Storage", 14)
slit = lambda x: window(x, 4, 7.4, 9.4)
k.log_room(at(), 38, 24, 13, {"front": [(-5, 5, 0, 9), slit(-12.5), slit(12.5)], "back": [slit(-10), slit(10)]})
ground_floor(k, 38, 24); cover(k, 38, 24, 13, 8, beams=(-10, 0, 10))
leaf(k, at(-5.4, 0.3, -13.6, 174), 5, 9); leaf(k, at(10.4, 0.3, -13.1, 184), 5, 9)
for x in (-12.5, -4.5, 4.5, 12.5):
    for y in shelf(k, at(x, 0.35, 10.9, 180), 6.6, 8, 4, 2.4):
        for j in range(3):
            if k.rng.random() < 0.75: crate(k, at(x - 2.1 + j * 2.1, y + 0.1, 9.7, k.g(0, 6)), k.rng.uniform(1.0, 1.5), False)
for x, z, s, y in ((-15, -7, 4, 0), (-15.4, -2.4, 3.4, 0), (-15, -6.6, 2.8, 4), (-10.6, -8.4, 3, 0), (10.8, -8.2, 3.2, 0)): crate(k, at(x, y + 0.35, z, k.g(0, 7)), s)
for x, z in ((15.6, -8), (15.8, -4.6), (15.5, -1.2), (12.4, -5.4)): cask(k, at(x, 0.35, z, k.g(0, 60)), 1.45, 4)
for x, z in ((15.6, 3), (14.2, 4.8), (16.2, 5.2)): sack(k, at(x, 0.35, z, k.g(0, 40), 0, k.g(0, 5)), 1.1)
k.box("Sacks", at(15.4, 1.2, 4.4), (4, 2, 4))

# BARN: the tallest, two doors that stand open, stalls on one side and hay on the other
k = new("Barn", 15)
k.board_room(at(), 54, 32, 15, {"front": [(-7, 7, 0, 11.5)], "back": [window(-16, 5, 5, 9), window(16, 5, 5, 9)], "right": [window(0, 6, 5, 9.5)], "left": [window(0, 6, 5, 9.5)]}, 0.5)
ground_floor(k, 54, 32); cover(k, 54, 32, 15, 13, 0.7, beams=(-18, -9, 9, 18))
leaf(k, at(-7.4, 0.3, -17, 176), 7, 11.2); leaf(k, at(14.6, 0.3, -16.6, 183), 7, 11.2)
for x in (-9, 9):
    for z in (-6, 6): k.pole(k.logs, (x, -0.5, z), (x + k.g(0, 0.15), 15.2, z), 0.7, sides=8, bow=0.1, bark=True); k.box("Post", at(x, 7.5, z), (1.3, 15, 1.3)); [k.pole(k.poles, (x, 11.4, z), (x, 14.9, z + s * 3), 0.28) for s in (-1, 1)]
for z in (-4.5, 5.5): # three stalls, open towards the middle
    for y in (1.6, 3, 4.4): k.pole(k.poles, (12, y, z), (26, y, z + k.g(0, 0.1)), 0.2, sides=6)
    for x in (12, 18.5, 25.5): k.pole(k.poles, (x, -0.2, z), (x, 5.2, z), 0.28, sides=6)
    k.box("Stall", at(19, 2.6, z), (14, 5, 0.6))
for z in (-9.6, 0.5, 10.4): # a feeding trough at the back of each
    for a, b in ((-0.9, -28), (0.9, 28)): k.inside.board(at(25.2 + a, 1.6, z, 0, 0, b), (0.2, 1.7, 5), 3)
    k.inside.board(at(25.2, 0.95, z), (1.2, 0.2, 5), 3); k.straw.board(at(25.2, 1.7, z), (1.7, 0.4, 4.8)); k.box("Trough", at(25.2, 1.2, z), (2.6, 2.3, 5.2))
for i, (n, y) in enumerate(((5, 0), (4, 2.15), (2, 4.3))):
    for j in range(n):
        for z in (13.6, 11.1): 
            if z > 12 or i < 2: hay(k, at(-24 + j * 4.6 + i * 1.2 + k.g(0, 0.15), y + 0.35, z, k.g(0, 2)))
for p in ((-22, -9, 25), (-15.6, 3, 70)): hay(k, at(p[0], 0.35, p[1], p[2]))

# SLAMMER: heavy logs, a flat roof under turf, poles for bars
k = new("Slammer", 16)
k.log_room(at(), 18, 14, 9, {"front": [(-4, 4, 0, 7.6)]})
k.planks(k.floors, at(), 17, 13, 0.35); k.box("Floor", at(0, 0.05, 0), (18, 0.6, 14))
for x in range(-9, 10, 2): k.pole(k.logs, (x + k.g(0, 0.1), 9.9, -8.6 + k.g(0, 0.3)), (x + k.g(0, 0.1), 9.9, 8.4 + k.g(0, 0.3)), 1.02, sides=8, bark=True)
k.box("Roof", at(0, 9.9, 0), (20, 2, 17))
for i in range(-3, 4): k.pole(k.poles, (i * 1.15 + k.g(0, 0.05), -0.2, -6.6), (i * 1.15 + k.g(0, 0.05), 8, -6.6), 0.27)
for y in (1.6, 5.8):
    k.pole(k.poles, (-4.3, y, -7), (4.3, y + 0.1, -7), 0.25)
    for i in range(-3, 4, 2): k.lash((i * 1.15, y, -6.75), (0, 1, 0), 0.36)
k.box("Bars", at(0, 3.8, -6.7), (8, 7.6, 0.8)); cot(k, at(4, 0.35, 4))

# LOOKOUT: four trunks, braces and a railed deck under a small roof. The ladder on its front is climbed on a hidden truss
k = new("Lookout", 17)
leg = lambda x, z, y: V((x * (8 - 2.5 * y / 46), y, z * (8 - 2.5 * y / 46)))
for x in (-1, 1):
    for z in (-1, 1): k.pole(k.logs, leg(x, z, -1), leg(x, z, 46.4), 0.85, sides=9, bow=0.12, thin=0.75, bark=True)
for i, (y0, y1) in enumerate(((3, 16), (17, 30), (31, 43))):
    for a, c in (((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))): # the front stays open for the ladder
        p, r = (a, c) if i % 2 else (c, a)
        k.pole(k.poles, leg(*p, y0), leg(*r, y1), 0.3, bow=0.06); k.pole(k.poles, leg(*a, y1 + 0.6), leg(*c, y1 + 0.6), 0.28)
        k.lash(leg(*p, y0), (0, 1, 0), 0.8); k.lash(leg(*r, y1), (0, 1, 0), 0.72)
    k.pole(k.poles, leg(-1, -1, y1 + 0.6), leg(1, -1, y1 + 0.6), 0.28)
for x in (-5.4, 0, 5.4): k.pole(k.logs, (x, 46, -8.2), (x, 46, 8.2), 0.45, bark=True)
k.planks(k.floors, at(turn=90), 16, 16, 47, joints=2, hang=0.4); k.box("Deck", at(0, 46.5, 0), (16, 1, 16))
for a, c in (((7.7, 47, -7.7), (7.7, 47, 7.7)), ((7.7, 47, 7.7), (-7.7, 47, 7.7)), ((-7.7, 47, 7.7), (-7.7, 47, -7.7))): k.rail(a, c, (0, 0.5))
k.rail((-7.7, 47, -7.7), (-2.2, 47, -7.7), (0, 1)); k.rail((2.2, 47, -7.7), (7.7, 47, -7.7), (0,))
for m in (at(7.7, 48.8, 0), at(-7.7, 48.8, 0)): k.box("Rail", m, (0.6, 3.6, 16))
k.box("Rail", at(0, 48.8, 7.7), (16, 3.6, 0.6))
for s in (-1, 1): k.box("Rail", at(s * 5, 48.8, -7.7), (5.6, 3.6, 0.6))
for x in (-6.6, 6.6):
    for z in (-6.6, 6.6): k.pole(k.poles, (x, 46.8, z), (x + k.g(0, 0.1), 57, z), 0.3)
k.roof(at(0, 0, 0, 90), 16, 17, 4.5, 56.4, "Roof", 0.2, 5)
for x in (-1, 1): k.pole(k.logs, (x * 1.2, -0.5, -9.6), (x * 1.2, 51, -8.6), 0.24, sides=6)
for i in range(34): k.pole(k.poles, (-1.6, 0.9 + i * 1.4, -9.6 + i * 0.028), (1.6, 0.9 + i * 1.4 + k.g(0, 0.06), -9.6 + i * 0.028), 0.15, sides=5)

# SHELTER: a roof on trunks, hammocks between them
k = new("Shelter", 18)
for x in (-17, 0, 17):
    for z in (-11, 11):
        k.pole(k.logs, (x, -0.8, z), (x + k.g(0, 0.3), 11, z), 0.62, sides=8, bow=0.15, bark=True); k.box("Post", at(x, 5.5, z), (1.2, 11, 1.2)); k.lash((x, 10.4, z), (0, 1, 0), 0.6)
    k.pole(k.logs, (x, 11, -12.4), (x, 11, 12.4), 0.42, bark=True)
    k.pole(k.poles, (x, 11, 0), (x, 16.8, 0), 0.3)
for z in (-11, 11):
    k.pole(k.logs, (-19, 11.4, z), (19, 11.4, z), 0.45, bark=True)
    for x in (-17, 17): k.pole(k.poles, (x, 8, z), (x - math.copysign(3, x), 11.2, z), 0.26)
k.roof(at(), 40, 28, 6, 11, "Roof", 0.6)
for n in range(3):
    for s in (-1, 1):
        z = (n - 1) * 6.5; a, c = V((s * 0.4, 7.4, z)), V((s * 16.6, 7.4, z))
        if n == 1: k.pole(k.poles, (s * 17, -0.6, 0), (s * 17, 11, 0), 0.4)
        sagged = lambda t: a.lerp(c, t) - V((0, 5.6 * 4 * t * (1 - t) * 0.72, 0))
        ts = [0.2 + i * 0.1 for i in range(7)]
        for t0, t1 in zip(ts, ts[1:]):
            p, q2 = sagged(t0), sagged(t1); half_w = [1.5 * math.sin(math.pi * (0.12 + 0.76 * (t - 0.2) / 0.6)) for t in (t0, t1)]
            for lift in (0, 1): # both sides of the cloth
                pts = [p + V((0, 0.45, -half_w[0])), p, q2, q2 + V((0, 0.45, -half_w[1]))], [p, p + V((0, 0.45, half_w[0])), q2 + V((0, 0.45, half_w[1])), q2]
                for quad in pts:
                    uv = [(t0, k.inside.strip(ROPE, 0.1)), (t0, k.inside.strip(ROPE, 0.9)), (t1, k.inside.strip(ROPE, 0.9)), (t1, k.inside.strip(ROPE, 0.1))]
                    k.cloth.face(quad[::-1] if lift else quad, uv, True)
        k.poles.tube([a, sagged(0.1), sagged(0.21) + V((0, 0.2, 0))], [0.08] * 3, 5, 5, ROPE); k.poles.tube([sagged(0.79) + V((0, 0.2, 0)), sagged(0.9), c], [0.08] * 3, 5, 5, ROPE)
        k.box("Hammock", at(s * 8.5, 3.5, z), (8.5, 0.5, 2.6))
for x in (-17, 0, 17): # the rail the ropes are tied to
    k.pole(k.poles, (x, 7.4, -11.4), (x, 7.4, 11.4), 0.3)
    if x == 0: k.pole(k.logs, (0, -0.6, 0), (0, 11, 0), 0.5, bark=True)
    k.box("Post", at(x, 5.5, 0), (1, 11, 1))

# WATER TANK: a cask on legs, a pipe of hollow wood and a trough
k = new("WaterTank", 19)
for x in (-4, 4):
    for z in (-4, 4): k.pole(k.logs, (x * 1.15, -0.8, z * 1.15), (x, 13.4, z), 0.62, sides=8, bark=True); k.box("Leg", at(x, 7, z), (1.3, 14, 1.3))
for a, c in (((-4, -4), (4, -4)), ((4, -4), (4, 4)), ((4, 4), (-4, 4)), ((-4, 4), (-4, -4))):
    k.pole(k.poles, (a[0] * 1.12, 2.4, a[1] * 1.12), (c[0] * 1.02, 11.6, c[1] * 1.02), 0.27); k.lash((c[0] * 1.02, 11.6, c[1] * 1.02), (0, 1, 0), 0.6)
    k.pole(k.logs, (a[0] * 1.3, 13.2, a[1] * 1.3), (c[0] * 1.3, 13.2, c[1] * 1.3), 0.42, bark=True)
k.planks(k.floors, at(), 12.6, 12.6, 14, joints=1, hang=0.3)
cask(k, at(0, 14, 0), 6, 10, 22, 0.05, "Tank")
for i in range(9): k.walls.board(at(-5.4 + i * 1.35, 24.1 + k.g(0, 0.05), 0, k.g(0, 1)), (1.3, 0.25, 2 * math.sqrt(max(4, 6.3 ** 2 - (-5.4 + i * 1.35) ** 2))))
k.poles.tube([(5.4, 14.9, 0), (7.6, 14.4, 0), (8.6, 3.4, 0)], [0.32, 0.32, 0.3], 7, 5, 5)
for s in (-1, 1): k.inside.board(at(9 + s * 1.7, 1.3, 0, 0, 0, -s * 14), (0.35, 2.4, 10.6), 3); k.inside.board(at(9, 1.2, s * 5.1), (3.4, 2.2, 0.35), 3)
k.inside.board(at(9, 0.35, 0), (3.2, 0.3, 10.2), 3); k.box("Trough", at(9, 1.2, 0), (4, 2.4, 11))

# MAP ROOM: the walls are concrete and belong to the generator; inside, a great table and shelves for the rolls
k = new("MapRoom", 20)
for i in range(6): k.inside.board(at(0, 3.2, -3.4 + i * 1.36, k.g(0, 0.2)), (17 + k.g(0, 0.2), 0.32, 1.32))
for x in (-6.5, 0, 6.5):
    for s in (-1, 1): k.pole(k.logs, (x, 0.2, s * 2.9), (x, 3.1, s * 2.6), 0.42, sides=7, bark=True)
    k.pole(k.poles, (x, 0.9, -3), (x, 0.9, 3), 0.2)
k.box("Table", at(0, 1.7, 0), (17, 3.4, 8.2))
for x in (-12, -4, 4, 12):
    for y in shelf(k, at(x, 0.3, 12.8, 180), 6.6, 8.5, 5, 2.2):
        for j in range(7): # rolled maps
            if k.rng.random() < 0.6: z = 11.9 + k.g(0, 0.12); k.cloth.tube([(x - 2.6 + j * 0.8, y + 0.6, z - 1), (x - 2.6 + j * 0.8 + k.g(0, 0.08), y + 0.6, z + 0.8)], [0.2, 0.2], 6)

everything = {name: kit.objects() for name, kit in kits.items()}
if "preview" not in sys.argv:
    export("buildings", [o for objects in everything.values() for o in objects])
    for name, kit in kits.items(): write_boxes(name, kit.solid)
else:
    name, which = sys.argv[-2:]
    for other, objects in everything.items():
        for o in objects:
            c = o["centre"]; o.location = (c[0], -c[2], c[1]); o.hide_render = other != name
    if name == "Lookout": views = {"front": ((24, 6, -44), (0, 28, 0)), "inside": ((16, 60, -20), (0, 48, 0))}
    else: views = {"front": ((-24, 7, -46), (2, 8, 0)), "inside": ((-8, 6, -9), (8, 4, 8)), "other": ((10, 6, -9), (-14, 4, 8))}
    preview(f"b_{name}_{which}", [views[which]], (900, 560), 12, (-3, 9, 1) if which != "front" else None)
