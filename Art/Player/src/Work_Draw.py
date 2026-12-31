"""Drawing on the map table: leaning on the left hand, two long lines and a few short marks, then a look at the whole."""
from _work import loop

BASE = {"out": (0, 0.02, -0.6), "hips": (-18, -8, 0, -0.36), "chest": (-26, -4, -5), "head": (16, 8, 0), "tool": (-38, 34),
        "left_hand": (-0.95, 0.1, -1.35), "left_palm": (0.25, -0.2, -1), "left_elbow": (-1, -0.3, 0.6), "right_elbow": (1, -0.7, 0.6)}
KEYS = [
    (0, {"right_hand": (0.22, 0.28, -1.5)}, "both"),
    (16, {"right_hand": (0.72, 0.26, -1.72), "chest": (-27, -8, -5), "head": (16, 4, 0)}, "both"),
    (21, {"right_hand": (0.7, 0.36, -1.66)}, "both"),
    (27, {"right_hand": (0.68, 0.27, -1.7)}, "both"),
    (43, {"right_hand": (0.4, 0.26, -1.28), "chest": (-24, -3, -5), "head": (18, 8, 0)}, "both"),
    (47, {"right_hand": (0.34, 0.34, -1.34)}, "both"),
    (51, {"right_hand": (0.3, 0.26, -1.4)}, "both"),
    (55, {"right_hand": (0.4, 0.27, -1.46)}, "both"),
    (59, {"right_hand": (0.3, 0.27, -1.5)}, "both"),
    (63, {"right_hand": (0.42, 0.27, -1.56)}, "both"),
    (82, {"hips": (-19, -9, 0, -0.36), "chest": (-19, -6, -4), "head": (12, 14, -4), "right_hand": (0.6, 0.55, -1.2), "tool": (-20, 30)}, "both"),
    (94, {}, "both"),
    (110, {"hips": BASE["hips"], "chest": BASE["chest"], "head": BASE["head"], "right_hand": (0.22, 0.28, -1.5), "tool": BASE["tool"]}, "both"),
]


def build():
    return loop("Work_Draw", BASE, KEYS, [(2, "Line"), (28, "Line"), (51, "Line")])
