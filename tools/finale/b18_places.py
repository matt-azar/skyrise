"""Where things are on B18, for its land, its sculptures and its floor. The two halves of the level lie apart: the lake
in the north, and round [0, 0] the cave at Lucifer's feet, with the elevator. x is east, z south."""
import numpy as np

# The lake.
KEY_A, KEY_B = (10.0, 58.0, -300.0), (-14.0, 50.0, -128.0) # Behind Lucifer, and down the well where the giants stand.
LUCIFER = (0.0, 0.0, -250.0)
GIANTS = {"nimrod": ((-17.5, 0.6, -133.5), 38), "ephialtes": ((19.0, 0.6, -139.0), -48), "antaeus": ((-19.5, 0.0, -160.5), 72)} # Place and yaw.
FAR_GIANTS = [("ephialtes", (58, -1.5, -160), -120, 1.15), ("nimrod", (-62, -1.5, -178), 110, 1.1), ("ephialtes", (80, -1.5, -222), -80, 1.2), ("nimrod", (-86, -1.5, -232), 75, 1.25)]
GATE = (0.0, 1.2, -120.5) # The way back to -17. It faces north, over the lake.
SHORE = -152.0
MOUTH_AT, MOUTH_YAW = (6.9, 0.0, -244.2), 50.0 # The gap at his flank, and which way out from him is.
WAY = [(0, -122), (3.5, -138), (5.0, -152), (5.0, -166), (1.5, -185), (0, -205), (0, -225), (3.0, -236), (8.6, -242.6)]
# The cave.
CAVE_A, CAVE_B = (3.0, 46.0, 9.0), (7.0, 1.6, 14.0) # The opening to the stars, and what the brook gives back.
LEGS_AT = (-3.0, 0.0, 33.0)
DEEP = 18.0 # From one mouth of the shaft to the other.
OUT_AT = (-0.5, 0.0, 31.2) # The mouth at his thigh, whose hide is to the south.
BROOK = [(17, 24), (12.5, 22), (9.5, 17.5), (5.5, 15.0), (1.5, 12.8), (-3.5, 12.2), (-7.5, 9.2), (-10.5, 6.5)]
POOL = (-11.5, 5.0, 3.4)


def way_x(z):
    w = np.array(WAY[::-1], float)
    return np.interp(z, w[:, 1], w[:, 0])
