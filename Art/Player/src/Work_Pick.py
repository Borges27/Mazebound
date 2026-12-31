"""Picking berries or herbs from a bush: bent over it, hands among the leaves."""
from _pick import pick


def build():
    return pick("Work_Pick", (-16, -0.45), -24, 14, -0.7, -1.7,
                {"left_foot": (-0.72, 0, -0.6, 0, 10), "right_foot": (0.76, 0, 0.35, 0, -20)})
