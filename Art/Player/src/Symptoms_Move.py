"""Second stage: running drunk. The feet land wide and uneven and chase the body, and twice the legs give a little.
12 studs/s at normal playback."""
from _infected import gait

G = {
    "cycle": 40, "strides": 6,
    "speed": 12.0, "land": -0.74, "flat": 2, "peel": 5, "off": 11, "strike": 3, "push": 40,
    "swing": [(17, 1.46, 0.92, -66), (23, 0.62, 0.8, -46), (29, -0.5, 0.62, -16), (35, -1.02, 0.42, 2)],
    "track": 0.62, "drop": 0.42, "bob": 0.1, "high": 15, "sink": 0.2, "lurch": 0.3, "reel": 9, "uneven": 0.12,
    "hip_turn": 9, "hip_roll": 5, "nod": 4, "lean_hips": 12, "lean_chest": 19, "look": 20,
    "arm": (-4, 20), "elbow": (24, 12), "shake": 4,
    # frame, head turn, how much the legs give
    "watch": [(0, 0, 0), (40, 8, 0.2), (62, 12, 1), (88, 2, 0.1), (130, -16, 0.1), (168, -10, 0.3), (186, -4, 0.8), (212, 2, 0.1), (240, 0, 0)],
}


def build():
    return gait("Symptoms_Move", G)
