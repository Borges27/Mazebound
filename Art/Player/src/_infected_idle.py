"""The infected player standing: the feet stay, everything above them sways, breathes hard and shivers."""
import math

import animkit as ak
import _player as p
from _infected import hold_chest, lurch, shake
from _r15 import guard, plant

TAU = 2 * math.pi


def idle(name, g):
    n = p.LENGTH = g["length"]
    a = ak.Anim(name, rig="R15", length=n, loop=True, priority="Action")
    for t in range(0, n, 2):
        breath = math.sin(TAU * t / g["breath"]) + 0.25 * math.sin(2 * TAU * t / g["breath"]) # in fast, out slowly
        near, far = lurch(t, n), lurch(t - 14, n)
        turn, give, jerk = p.curve(g["events"], t)
        _, late, whip = p.curve(g["events"], t - 6)
        pose = {
            "LowerTorso": (-g["lean_hips"] - 3 * give, -5 - 3 * near, -2.5 * near - 4 * give, g["sway"] * near + 0.12 * give, -g["drop"] - 0.34 * give, 0.05 * give),
            "UpperTorso": (-g["lean_chest"] + g["heave"] * breath - 12 * late - 11 * jerk, -3 * far, -g["reel"] * far - 5 * late),
            "Head": (g["look"] - 0.6 * g["heave"] * breath - 8 * late - 12 * whip, 5 + turn, 0.9 * g["reel"] * lurch(t - 24, n)),
        }
        plant(pose, "Right", x=0.74, z=0.28, yaw=-24)
        plant(pose, "Left", x=-0.68, z=-0.36, yaw=12)
        if g["brace"]: # the right hand props the body on the thigh
            guard(pose, "Right", (0.98, -0.72 + 0.02 * breath, -0.72), (1, -0.4, 0.8), hand=(16, 0, 4))
        else:
            lean = g["lean_hips"] + g["lean_chest"]
            pose["RightUpperArm"] = (lean - 2 + 5 * far + 6 * late, 0, 8 + 6 * far)
            pose["RightLowerArm"] = (16 + 3 * breath + 8 * late, 0, 0)
            pose["RightHand"] = (-6, 0, 4)
        hold_chest(pose, breath)
        a.full(t, shake(pose, t, n, g["shake"]), ease="linear")
    return a
