"""The player's jump: thrown at something, not a hop. Off the left foot, right knee driving to the chest, arms flung up.
Roblox shows the first 0.31 s and then blends into the fall."""
from _air import clip

KEYS = [
    (0, {"hips": (-24, 10, 0, 0), "chest": (-20, -14, 0), "head": (36, 2, 0), # the push: long left leg, arms far behind
         "right_foot": (0.5, 0.95, 0.3, -34, 0), "left_foot": (-0.42, 0.05, 0.95, -58, 0),
         "right_hand": (1.75, -0.6, -0.1), "left_hand": (-1.8, -0.5, -0.15)}, "both"),
    (7, {"hips": (2, 18, 3, 0.05), "chest": (12, -22, 4), "head": (16, 8, 0), # stretched out, chest open
         "right_foot": (0.46, 1.95, -0.95, 4, 0), "left_foot": (-0.42, 0.4, 1.3, -72, 0),
         "right_hand": (1.4, 1.2, -1.0), "left_hand": (-1.5, 1.6, -0.75)}, "both"),
    (18, {"hips": (-26, 8, -2, 0), "chest": (-30, -8, 3), "head": (24, 4, 0), # top: folded up tight, looking for the ground
          "right_foot": (0.52, 1.72, -0.8, 4, -4), "left_foot": (-0.5, 1.35, 0.1, -30, 4),
          "right_hand": (1.95, 0.5, -0.7), "left_hand": (-1.9, 0.95, -0.55)}, "both"),
    (40, {"hips": (-22, 6, 0, 0)}, "both"),
]


def build():
    return clip("Player_Jump", KEYS)
