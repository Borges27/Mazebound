"""A Runner's sprint: long strides, knees high, arms driving from the shoulder, eyes ahead. 18 studs/s at normal playback, so
at 24 it takes four steps a second, as people do."""
from _player import gait

SPRINT = {
    "speed": 18, "land": -0.85, "flat": 1, "peel": 2, "off": 8, "strike": 2, "push": 58,
    "swing": [(14, 1.55, 1.22, -84), (20, 0.82, 1.18, -62), (26, -0.5, 0.95, -24), (33, -1.2, 0.66, 2)], # frame, z, y, pitch
    "track": 0.5, "drop": 0.3, "bob": 0.2, "high": 13.5, "sway": 0.04,
    "hip_turn": 14, "hip_roll": 4, "chest_turn": 1.1, "nod": 2.5,
    "lean_hips": 12, "lean_chest": 12, "look": 18,
    "arm": (-4, 62), "arm_out": 11, "cross": 20, "elbow": (88, 18),
    # frame, head turn, tiredness: one glance back over the shoulder on the way
    "watch": [(0, 0, 0), (70, 2, 0.2), (96, -26, 0.3), (112, -22, 0.3), (136, 0, 0.5), (186, 4, 0.7), (240, 0, 0)],
}


def build():
    return gait("Player_Sprint", SPRINT)
