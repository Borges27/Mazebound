"""The body while something carried is poured, filled or set down. The game moves the thing itself; the hands stay on it by IK."""
from _work import loop

BASE = {"out": (0, -0.3, -0.3), "right_hand": (0.85, 0.1, -1.4), "left_hand": (-0.85, 0.1, -1.4), "left_foot": (-0.7, 0, -0.75, 0, 8)}
KEYS = [
    (0, {"hips": (-9, -4, 0, -0.36), "chest": (-14, 0, 0), "head": (4, 4, 0)}, "both"),
    (24, {"hips": (-20, 4, 0, -0.62), "chest": (-28, 5, 0), "head": (16, -4, 0)}, "both"),
    (42, {"hips": (-21, -3, 0, -0.64), "chest": (-29, -5, 0), "head": (17, 4, 0)}, "both"),
    (60, {"hips": (-9, -4, 0, -0.36), "chest": (-14, 0, 0), "head": (4, 4, 0)}, "both"),
]


def build():
    return loop("Work_Lean", BASE, KEYS, [(20, "Pour")])
