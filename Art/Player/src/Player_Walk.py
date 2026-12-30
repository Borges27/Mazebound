"""The player's walk: moving through a place that may not be empty. Knees bent, hands ready. 6.4 studs/s at normal playback."""
from _player import gait

WALK = {
    "speed": 6.4, "land": -0.86, "flat": 5, "peel": 12, "off": 21, "strike": 10, "push": 44,
    "swing": [(26, 0.86, 0.74, -40), (31, 0.02, 0.62, -14), (36, -0.76, 0.46, 8)],
    "track": 0.58, "drop": 0.38, "bob": 0.05, "high": 11, "sway": 0.09,
    "hip_turn": 7, "hip_roll": 3, "chest_turn": 0.6, "nod": 1.2,
    "lean_hips": 8, "lean_chest": 14, "look": 17,
    "hands": {"Right": (0.86, -0.42, -0.86), "Left": (0.8, -0.12, -1.0)}, "reach": 0.2,
    # frame, head turn, tiredness: a long look to one side, a shorter one to the other
    "watch": [(0, 0, 0), (24, 6, 0), (46, 42, 0.2), (92, 36, 0.5), (124, -8, 0.7), (150, -38, 0.6), (188, -34, 0.3), (240, 0, 0)],
}


def build():
    return gait("Player_Walk", WALK)
