"""The player's run: getting away from something. Low, thrown forward, heavy arms. 12.8 studs/s at normal playback."""
from _player import gait

RUN = {
    "speed": 12.8, "land": -0.72, "flat": 2, "peel": 4, "off": 10, "strike": 6, "push": 50,
    "swing": [(16, 1.5, 1.2, -78), (22, 0.72, 1.12, -60), (28, -0.5, 0.88, -22), (34, -1.1, 0.62, 4)], # frame, z, y, pitch
    "track": 0.52, "drop": 0.36, "bob": 0.15, "high": 14.5, "sway": 0.06,
    "hip_turn": 11, "hip_roll": 4.5, "chest_turn": 1.15, "nod": 3,
    "lean_hips": 12, "lean_chest": 17, "look": 22,
    "arm": (-2, 46), "arm_out": 14, "cross": 24, "elbow": (78, 20),
    # frame, head turn, tiredness: checks both sides on the way, and sags for a few steps
    "watch": [(0, 0, 0), (50, 3, 0.2), (74, 24, 0.3), (96, 20, 0.6), (122, 0, 1), (166, -4, 0.9), (184, -18, 0.5), (204, -14, 0.2), (240, 0, 0)],
}


def build():
    return gait("Player_Run", RUN)
