"""Eating stew standing: the bowl comes up to meet the spoon, the head goes down to it, and there is time to chew."""
from _work import loop

BASE = {"out": (0, -0.1, -0.35), "hips": (-5, -6, 0, -0.32), "chest": (-8, 2, 0), "left_elbow": (-1, -0.8, 0.4), "right_elbow": (1, -0.6, 0.4), "left_tool": (0, -30)}
BOWL = {"head": (-16, 4, 0), "left_hand": (-0.26, 0.28, -1.12), "right_hand": (0.32, 0.55, -1.12), "tool": (-42, 52)}
KEYS = [
    (0, BOWL, "both"),
    (12, {"right_hand": (0.24, 0.48, -1.08), "tool": (-30, 62)}, "both"),
    (28, {"head": (-20, 2, 0), "chest": (-12, 2, 0), "left_hand": (-0.22, 0.6, -1.02), "right_hand": (0.42, 1.12, -1.12), "tool": (6, 58)}, "both"),
    (34, {"right_hand": (0.4, 1.14, -1.04)}, "both"),
    (46, {"head": (-4, 8, 0), "chest": (-6, 2, 0), "left_hand": (-0.28, 0.4, -1.08), "right_hand": (0.44, 0.75, -1.2), "tool": (-16, 54)}, "both"),
    (53, {"head": (-7, 8, 0)}, "both"),
    (60, {"head": (-3, 7, 0)}, "both"),
    (67, {"head": (-7, 6, 0)}, "both"),
    (84, {**BOWL, "chest": (-8, 2, 0)}, "both"),
]


def build():
    return loop("Work_Eat", BASE, KEYS, [(12, "Scoop"), (33, "Bite")])
