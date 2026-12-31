"""First stage: the player still moves as always, but the left hand holds the sting. Only the left arm is keyed."""
import math

import animkit as ak
from _infected import hold_chest, shake

LENGTH, BREATH = 240, 80


def build():
    a = ak.Anim("Infected_Arm", rig="R15", length=LENGTH, loop=True, priority="Action")
    for t in range(0, LENGTH, 2):
        pose = {"LowerTorso": (0, 0, 0), "UpperTorso": (0, 0, 0)}
        hold_chest(pose, math.sin(2 * math.pi * t / BREATH))
        shake(pose, t, LENGTH, 2)
        a.key(t, {k: v for k, v in pose.items() if k.startswith("Left")}, ease="linear")
    return a
