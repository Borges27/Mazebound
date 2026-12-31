"""Picking with both hands in turn: reach in, close, pull with the shoulder, and into the crook of the other arm."""
from _work import loop


def pick(name, hips, chest, head, height, far, feet):
    base = {**feet, "out": (0, 0 if height < -1.5 else -0.3, -0.75), "left_elbow": (-1, -0.4, 0.8), "right_elbow": (1, -0.4, 0.8),
            "right_palm": (0, -0.55, -1), "left_palm": (0, -0.55, -1)}
    hx, hh = hips
    lap = height * 0.45 - 0.35

    def side(sign, reach):
        return {"hips": (hx - 3 * reach, 9 * sign * reach, 0, hh - 0.05 * reach), "chest": (chest - 4 * reach, 15 * sign * reach, -4 * sign * reach),
                "head": (head, -8 * sign * reach, 0)}

    keys = [
        (0, {**side(1, 0.9), "right_hand": (0.3, height, far), "left_hand": (-0.32, lap, -0.95)}, "both"),
        (9, {"right_hand": (0.34, height - 0.08, far + 0.04)}, "both"),
        (16, {**side(1, 0.35), "right_hand": (0.5, height + 0.42, far + 0.5)}, "out"),
        (30, {**side(-1, 0.6), "right_hand": (0.3, lap, -0.95), "left_hand": (-0.42, height + 0.18, far + 0.12)}, "both"),
        (36, {**side(-1, 1), "left_hand": (-0.3, height, far)}, "both"),
        (43, {"left_hand": (-0.34, height - 0.08, far + 0.04)}, "both"),
        (50, {**side(-1, 0.35), "left_hand": (-0.52, height + 0.42, far + 0.5)}, "out"),
        (64, {**side(1, 0.6), "left_hand": (-0.3, lap, -0.95), "right_hand": (0.42, height + 0.18, far + 0.12)}, "both"),
        (70, {**side(1, 0.9), "right_hand": (0.3, height, far), "left_hand": (-0.32, lap, -0.95)}, "both"),
    ]
    return loop(name, base, keys, [(11, "Pick"), (45, "Pick")])
