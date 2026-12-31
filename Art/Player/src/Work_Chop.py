"""Chopping a fallen trunk: the axe comes up close to the body, hangs an instant over the shoulder and falls with the hips.
The right hand slides up the handle to lift and down to strike, as it does with a real one. The blade sticks: it is worked loose."""
from _work import loop

BASE = {"left_foot": (-0.95, 0, -0.55, 0, 12), "right_foot": (0.95, 0, 0.35, 0, -22),
        "right_elbow": (1, -0.7, 0.5), "left_elbow": (-1, -0.8, 0.3)}
STUCK = {"hips": (-18, -8, 2, -0.5), "chest": (-24, -4, 2), "head": (22, 6, 0),
         "right_hand": (0.22, -0.55, -1.55), "tool": (-24, 4), "left_on": (-0.62,)}
KEYS = [
    (0, STUCK, "both"),
    (7, {"hips": (-20, -10, 2, -0.55), "tool": (-12, 8), "right_hand": (0.26, -0.4, -1.42)}, "both"),
    (22, {"hips": (-6, -20, 0, -0.26), "chest": (-6, -18, 0), "head": (8, 26, 0),
          "right_hand": (0.62, 0.75, -0.75), "tool": (62, -6), "left_on": (-0.95,)}, "both"),
    (34, {"hips": (4, -24, -2, -0.12), "chest": (12, -20, -3), "head": (-2, 32, 0),
          "right_hand": (0.75, 1.75, -0.1), "tool": (142, -8), "left_on": (-0.9,)}, "out"),
    (38, {"hips": (0, -16, -1, -0.2), "chest": (8, -10, -2)}, "both"),
    (45, {**STUCK, "hips": (-22, -4, 3, -0.6), "chest": (-29, 0, 2), "head": (30, 2, 0), "tool": (-28, 2), "right_hand": (0.2, -0.66, -1.58)}, "hit"),
    (50, {"hips": (-19, -6, 2, -0.54), "chest": (-26, -2, 2), "right_hand": (0.22, -0.58, -1.55)}, "out"),
    (60, STUCK, "both"),
]


def build():
    return loop("Work_Chop", BASE, KEYS, [(45, "Hit")])
