"""Where the rocks lie on level 53, for the sculpture (deep_models.py) and what is solid (moby_deep.py).
Each is x, z, which boulder (1 to 3), size and turn. Only those marked solid stop anyone."""
ROCKS = [
    # The southwest corner, behind the bones
    (-19.2, 11.9, 1, 1.5, 20, True), (-18.6, 13.7, 3, 1.7, 70, True), (-17.0, 14.3, 2, 1.2, 10, True), (-19.4, 10.2, 3, 0.8, 200, False),
    # By the nursery, and along the cliff
    (-18.9, 2.3, 1, 1.2, 100, True), (-11.9, 2.0, 2, 0.9, 40, True), (-8.6, 2.1, 3, 1.0, 150, True), (-7.6, 2.0, 1, 0.7, 15, False), (-3.2, 1.85, 2, 0.6, 80, False), (2.7, 1.8, 3, 0.55, 10, False), (5.4, 1.95, 1, 0.8, 220, True),
    # The southeast corner, around the orb
    (19.1, 13.9, 1, 1.4, 130, True), (19.2, 12.2, 2, 1.1, 60, True), (13.9, 14.5, 2, 1.0, 5, True), (10.4, 14.3, 1, 1.1, 260, True), (19.4, 9.6, 3, 1.0, 33, True),
    # The east side and the brit
    (19.3, 5.9, 2, 1.0, 95, True), (19.2, -1.1, 1, 1.1, 170, True), (18.9, -3.9, 3, 1.3, 45, True), (12.7, -4.2, 2, 1.0, 0, True), (13.6, -4.5, 3, 0.7, 77, False),
    # Alone on the sand
    (-7.4, 13.9, 1, 0.8, 310, False), (6.3, 7.0, 2, 0.35, 12, False), (-13.6, 5.1, 3, 0.4, 90, False), (13.5, 6.5, 1, 0.45, 200, False), (1.0, 5.2, 2, 0.25, 140, False), (-2.2, 11.2, 3, 0.3, 14, False),
]
