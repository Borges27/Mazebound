"""Builds the Homestead: a log house that got a boarded floor and then a loft on top, each by different hands.
Run from Art/Map: blender -b --factory-startup --python src/homestead.py [-- preview]
Its solid boxes go into studio/blockout.luau."""
import math, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from carpentry import *

start()
kit = site("Home", 77)
rng, g, box, pole, lash, planks, roof, gable_end, rail, bunk = kit.rng, kit.g, kit.box, kit.pole, kit.lash, kit.planks, kit.roof, kit.gable_end, kit.rail, kit.bunk
logs, walls, floors, roofs, poles = kit.logs, kit.walls, kit.floors, kit.roofs, kit.poles

# GROUND FLOOR, 66 x 44: round logs, notched at the corners
GROUND = {"front": [(-5, 5, 0, 9), window(-14.5), window(-24), window(17, 7)], "back": [window(-19), window(3, 7), window(22)], "right": [window(15.5, 5)], "left": [window(2, 6)]}
kit.log_room(at(), 66, 44, 14, GROUND)

# floors: boards on logs. The deck over the ground floor is also the terrace
planks(floors, at(), 64, 42, 0.35)
box("Floor", at(0, 0.05, 0), (66, 0.6, 44))
planks(floors, at(), 68, 46, 15.02, hang=0.7)
box("Deck", at(0, 14.5, 0), (68, 1, 46))
for x in range(-30, 31, 6): pole(logs, (x + g(0, 0.3), 14.05, -24.2 + g(0, 0.4)), (x + g(0, 0.3), 14.05, 24.2 + g(0, 0.4)), 0.55, bark=True)
for x in (-16, 16): # posts and the beam they carry
    pole(logs, (x, -0.5, 0), (x + 0.2, 13, 0), 0.75, sides=9, bow=0.1, bark=True); box("Post", at(x, 6.8, 0), (1.4, 13, 1.4))
    for s in (-1, 1): pole(poles, (x, 9.6, 0), (x + s * 3.4, 12.7, 0), 0.32)
pole(logs, (-33.5, 13, 0), (33.5, 13, 0.1), 0.62, sides=9, bark=True)

# UPPER FLOOR: upright boards, turned a little against the floor below. Its door opens on the terrace
upper = at(-7, 15, 0, -88.5)
UPPER = {"front": [(-3.5, 3.5, 0, 8.6), window(11, 5)], "back": [window(-9, 4.5), window(8, 6)], "right": [window(-13), window(9)], "left": [window(-10), window(13)]}
kit.board_room(upper, 38, 48, 12, UPPER)

# ROOFS: courses of split boards on poles, laid from the eaves up
main = upper @ at(turn=90)
roof(main, 52, 43, 13, 12, "Roof", 0.7)
for x in (-23.6, 23.6): gable_end(main, x, 43, 13, 12, 38)
for x in (-18, -6, 6, 18): pole(poles, main @ V((x, 12.1, -20)), main @ V((x, 12.1, 20)), 0.42) # tie beams

# LOFT: whatever boards were left, laid flat, leaning
loft = at(-15, 27, -2, 5, 0, 2.5)
box("Loft", loft @ at(0, 8.5, 0), (20, 17, 26))
for side, w, length in sides(20, 26, 0.2):
    m = loft @ w; y = 2.0
    while y < 17.2:
        b = rng.uniform(0.9, 1.6); x = -length / 2 - rng.uniform(0, 0.4); end = length / 2 + rng.uniform(0, 0.4)
        while x < end - 0.1:
            long = min(rng.uniform(5, 15), end - x)
            walls.board(m @ at(x + long / 2, y + b / 2, 0.12 + rng.random() * 0.08, roll=g(0, 0.7), pitch=-3), (long - 0.05, b + 0.25, 0.2)); x += long
        y += b
    for x in (-length / 2, length / 2): pole(logs, m @ V((x, 0, 0)), m @ V((x + g(0, 0.1), 17.3, 0)), 0.5, bark=True)
    if side in ("front", "right"): # a hatch nailed shut
        for i in range(4): walls.board(m @ at(-2.4 + i * 1.6, 11.2, 0.45, roll=g(0, 0.8)), (1.5, 5 + g(0, 0.2), 0.2))
        for y, r in ((9.6, 3), (12.8, -5)): walls.board(m @ at(0, y, 0.65, roll=r), (7.6, 0.7, 0.18), 5)
peak = loft @ at(turn=90)
roof(peak, 30, 25, 12, 17, "Roof", 0.3, 5.2)
for x in (-13, 13): gable_end(peak, x, 25, 12, 17, 20)

# TERRACE RAIL, stairs and landing
rail((33.4, 15, -22.4), (33.4, 15, 11.5), (0, 0.25, 0.5, 0.75, 1)); box("Rail", at(33.4, 16.8, -5.5), (0.6, 3.6, 34.4))
for s in (-1, 1):
    rail((18, 15, s * 22.4), (33.4, 15, s * 22.4), (0, 0.5) if s < 0 else (0, 0.5, 1)); box("Rail", at(25.8, 16.8, s * 22.4), (15.8, 3.6, 0.6))
for i in range(1, 15):
    m = at(36.6, i - 0.5, -9 + i * 1.5)
    box("Step", m, (5, 1, 2)); floors.board(m @ at(g(0, 0.08), 0.38, 0, g(0, 0.8)), (5.4 + g(0, 0.15), 0.28, 1.8))
for x in (34.6, 38.6): pole(logs, (x, -0.7, -9.4), (x, 14.3, 13.2), 0.42, bark=True)
planks(floors, at(36.6, 0, 17), 5, 8, 15.02, joints=1, hang=0.2); box("Landing", at(36.6, 14.5, 17), (5, 1, 8))
for z in (13.6, 20.4): pole(logs, (38.5, -0.8, z), (38.5, 18.6 if z > 15 else 18.4, z), 0.45, bark=True); lash((38.5, 14, z), (0, 1, 0), 0.47)
box("Post", at(38.5, 7, 20.4), (1, 14, 1))
rail((38.8, 0.2, -7.2), (38.8, 0.2, -7.0), (0,))
pole(poles, (38.8, 3.6, -8.2), (38.7, 18.3, 13.6), 0.2); pole(poles, (38.6, 18.3, 13.2), (38.6, 18.3, 21), 0.2); pole(poles, (34.2, 18.3, 20.9), (39, 18.3, 20.9), 0.2)
box("Rail", at(38.8, 16.8, 17), (0.5, 3.6, 8)); box("Rail", at(36.6, 16.8, 20.9), (5, 3.6, 0.5))

# PORCH
planks(floors, at(-4, 0, -28.6, 90), 12, 43, 0.35, joints=4); box("Floor", at(-4, 0.05, -28.6), (43, 0.6, 12))
slope = at(-4, 11.2, -28.6, 0, -10, 1)
kit.lean(slope, 44, 14, "PorchRoof")
for x in (-24, -10.5, 6.8, 16.5): # forked trunks
    foot, top = V((x, -0.8, -34)), V((x + g(0, 0.35), 9.6, -34 + g(0, 0.2)))
    pole(logs, foot, top, 0.6, sides=8, bow=0.15, bark=True); box("PorchPost", at(x, 5, -34), (1.1, 10, 1.1))
    for s in (-1, 1): pole(logs, V((x, 7.4, -34)), V((x + s * 2.4, 10.3 + (x + s * 2.4 + 4) * 0.017, -34.2)), 0.3, sides=6, bark=True)
    lash(top - V((0, 0.4, 0)), (0, 1, 0), 0.56)

# INSIDE: bunks along the walls, a table. Blankets are folded cloth, one per bed
lift = 0.35
for x in (-28, -12, 12): bunk(at(x, lift, 19))
bunk(at(-30, lift, -9, 90)); bunk(at(-30, lift, 11, 90)); bunk(at(30, lift, 10, 90))
for m in (at(-15, 0, 10.5), at(-24, 0, 15.8)): bunk(at(0, 15, 0) @ m)
bunk(at(-28.6, 15, -4, 91.5)); bunk(at(4, 15, -16.6))
kit.eating_table(at(18, lift, -8, 4))

objects = kit.objects()
export("homestead", objects)
write_boxes("Homestead", kit.solid)
if "preview" in sys.argv:
    for o in objects:
        c = o["centre"]; o.location = (c[0], -c[2], c[1])
    which = sys.argv[-1]
    VIEWS = {"front": ((6, 7, -78), (-2, 20, 0)), "stairs": ((74, 9, -40), (10, 17, 0)), "inside": ((26, 6, 14), (-14, 5, 0)), "upper": ((14, 20.5, 0), (-24, 21, 3))}
    preview(f"home_{which}", [VIEWS[which]], (1000, 640), 16)
