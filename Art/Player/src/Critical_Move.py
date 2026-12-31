"""Last stage: barely standing. Folded over the wound, the right foot scrapes along, the head hangs. 8 studs/s at normal playback."""
from _infected import gait

G = {
    "cycle": 36, "strides": 7,
    "speed": 8.0, "land": -0.8, "flat": 3, "peel": 9, "off": 17, "strike": 2, "push": 34,
    "swing": [(22, 1.0, 0.5, -34), (27, 0.1, 0.46, -14), (32, -0.66, 0.34, 0)],
    "Right": {"land": -0.56, "off": 17, "peel": 8, "push": 46, "strike": 0, # weak leg: short step, the toe never really leaves the ground
              "swing": [(23, 1.18, 0.6, -44), (28, 0.4, 0.47, -30), (33, -0.24, 0.3, -12)]},
    "track": 0.66, "drop": 0.55, "bob": 0.05, "high": 12, "sink": 0.24, "lurch": 0.36, "reel": 13, "uneven": 0.1,
    "hip_turn": 8, "hip_roll": 7, "nod": 5, "lean_hips": 12, "lean_chest": 22, "look": 16,
    "arm": (-2, 13), "elbow": (12, 8), "shake": 8,
    "watch": [(0, 0, 0), (50, 7, 0.1), (78, 10, 1), (112, 0, 0.2), (150, -12, 0), (190, -8, 0.6), (222, -2, 0.1), (252, 0, 0)],
}


def build():
    return gait("Critical_Move", G)
