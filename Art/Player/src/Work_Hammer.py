"""Driving a nail: the left hand holds the board, the hammer swings from the elbow and the wrist and bounces off."""
from _work import loop

BASE = {"left_hand": (-0.72, 0.62, -1.6), "left_palm": (0.2, 0.8, -0.7), "left_elbow": (-1, -0.7, 0.2), "right_elbow": (1, -0.6, 0.6),
        "left_foot": (-0.6, 0, -0.7, 0, 6)}
HIT = {"hips": (-10, -4, 0, -0.34), "chest": (-14, 6, 0), "head": (2, -4, 0), "right_hand": (0.5, 0.5, -1.38), "tool": (56, 14)}
KEYS = [
    (0, HIT, "both"),
    (5, {"right_hand": (0.52, 0.56, -1.3), "tool": (76, 12)}, "out"),
    (17, {"hips": (-6, -14, 0, -0.3), "chest": (-4, -16, 0), "head": (-2, 26, 0), "right_hand": (0.92, 1.22, -0.72), "tool": (118, -6)}, "both"),
    (21, {"right_hand": (0.95, 1.25, -0.7), "tool": (122, -6)}, "out"),
    (28, {**HIT, "hips": (-11, -2, 0, -0.37), "chest": (-17, 9, 0), "tool": (54, 14)}, "hit"),
    (34, HIT, "out"),
]


def build():
    return loop("Work_Hammer", BASE, KEYS, [(28, "Hit")])
