"""Working a log out of the pile: low, back held flat, two heaves from the legs, a breath between."""
from _work import loop

BASE = {"out": (0, 0, -0.45), "left_foot": (-0.95, 0, -0.35, 0, 16), "right_foot": (0.95, 0, -0.05, 0, -18), "left_elbow": (-1, 0, 0.5), "right_elbow": (1, 0, 0.5),
        "right_palm": (-0.25, -0.8, -0.6), "left_palm": (0.25, -0.8, -0.6)}
LOW = {"hips": (-30, 0, 0, -1.22), "chest": (-22, 0, 0), "head": (34, 0, 0), "right_hand": (0.72, -1.75, -1.4), "left_hand": (-0.72, -1.75, -1.4)}
KEYS = [
    (0, LOW, "both"),
    (12, {"hips": (-32, 0, 0, -1.3), "chest": (-24, 0, 0)}, "both"),
    (30, {"hips": (-24, 3, 1, -0.92), "chest": (-14, 4, 1), "head": (22, -4, 0), "right_hand": (0.72, -1.4, -1.3), "left_hand": (-0.72, -1.46, -1.32)}, "both"),
    (38, {"hips": (-23, 3, 1, -0.89), "head": (18, -5, 0)}, "both"),
    (52, {**LOW, "hips": (-30, -2, -1, -1.18), "chest": (-20, -3, -1)}, "both"),
    (60, {"hips": (-31, -2, -1, -1.24)}, "both"),
    (76, {"hips": (-20, -3, -1, -0.8), "chest": (-10, -5, -1), "head": (16, 4, 0), "right_hand": (0.72, -1.28, -1.24), "left_hand": (-0.72, -1.2, -1.22)}, "both"),
    (90, LOW, "both"),
]


def build():
    return loop("Work_Lift", BASE, KEYS, [(18, "Heave"), (64, "Heave")])
