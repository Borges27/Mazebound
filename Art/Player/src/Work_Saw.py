"""Sawing at the sawhorse: the left hand and knee hold the wood, the push cuts with the weight of the shoulder, the pull is light."""
from _work import loop

BASE = {"out": (0, 0.05, -0.6), "left_foot": (-0.75, 0, -0.75, 0, 8), "right_foot": (0.8, 0, 0.85, -10, -26),
        "left_hand": (-0.6, 0.06, -1.5), "left_palm": (0.35, -0.25, -1), "left_elbow": (-1, -0.6, 0.4), "right_elbow": (0.6, -0.35, 1)}
BACK = {"hips": (-14, -22, 0, -0.34), "chest": (-18, -14, 2), "head": (14, 28, 0), "right_hand": (0.42, 0.42, -0.72), "tool": (-26, 0)}
KEYS = [
    (0, BACK, "both"),
    (20, {"hips": (-20, -8, 0, -0.44), "chest": (-26, 4, -3), "head": (22, 8, 0), "right_hand": (0.34, 0.02, -1.5), "tool": (-32, 2)}, "both"),
    (42, BACK, "both"),
]


def build():
    return loop("Work_Saw", BASE, KEYS, [(3, "Push"), (23, "Pull")])
