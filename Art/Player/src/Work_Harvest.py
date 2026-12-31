"""Pulling vegetables from a row: down on the back foot's toes, hands to the soil."""
from _pick import pick


def build():
    return pick("Work_Harvest", (-24, -1.3), -36, 24, -1.95, -1.45,
                {"left_foot": (-0.75, 0, -0.75, 0, 14), "right_foot": (0.8, 0, 0.5, -38, -16)})
