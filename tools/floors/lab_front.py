"""The secret lab's front office, airlock and both passages. See docs/secret_lab.md.

Signs, dials and charts come from the sheet that tools/assets/lab_front.py draws.
"""
from lab_kit import *

S = "secret_lab/front_"
WOOD, DESK, PANEL = "#7d5f3c r0.5", "#9a978a r0.45 m0.15", "#8d8b74 r0.45 m0.2" # The office: varnish and gray-green steel
COPPER = "#b0693c r0.35 m0.55"
# Colors of the floor lines, muted so that only warnings are bright. As in tools/assets/lab_front.py.
LINES = {"signals": "#5f7180", "files": "#6b695f", "hangar": "#9a6c49", "physics": "#875047", "life": "#69784f", "canteen": "#9f8850", "dell": "#dad6c6"}
OFFICE_SOUTH = 7.13 # The face of the drab wall that hides the lab's

PROPS = {}


# The office
def counter():
    b_ = [s(3.2, 0.92, 0.5, 0, 0.0, 0, "none"), b(3.3, 0.04, 0.6, 0, 0.96, 0, WOOD, r=0.012), b(3.24, 0.07, 0.03, 0, 0.885, 0.27, WOOD, r=0.006)]
    b_ += [b(3.12, 0.1, 0.42, 0, 0, 0, "#3a372e r0.8")]
    for i in range(4): # Steel fronts with a rolled edge
        x = -1.2 + i * 0.8
        b_ += [b(0.79, 0.8, 0.48, x, 0.1, 0, "#a39a7e r0.5 m0.1", r=0.008), b(0.68, 0.62, 0.012, x, 0.19, 0.243, "#aca388 r0.5 m0.1", r=0.005), b(0.68, 0.04, 0.02, x, 0.115, -0.24, "#77755f r0.5")]
        b_ += [b(0.79, 0.36, 0.02, x, 0.5, -0.235, "#5a574a r0.8")] # Open shelf on the clerk's side
    # A blotter, forms in a tray, a pen on its chain, a speaker and a card
    b_ += [b(0.44, 0.006, 0.3, 0.72, 1.0, 0.02, "#55604a r0.95"), b(0.21, 0.003, 0.15, 0.71, 1.005, 0.02, PAPER)]
    b_ += [b(0.26, 0.012, 0.34, 0.02, 1.0, 0.05, "#77755f r0.5", r=0.004), b(0.01, 0.03, 0.34, -0.11, 1.0, 0.05, "#77755f r0.5"), b(0.01, 0.03, 0.34, 0.15, 1.0, 0.05, "#77755f r0.5"), b(0.215, 0.022, 0.285, 0.02, 1.012, 0.05, PAPER)]
    b_ += [cyl(0.05, 0.012, 0.3, 1.0, 0.17, BAKELITE), tube([[0.3, 0.02, 0.17], [0.32, 0.006, 0.1], [0.36, 0.004, 0.06], [0.33, 0.004, 0.0], [0.38, 0.006, -0.06]], 0.0025, STEEL, 0, 1.0, 0, 5), tube([[0.38, 0.008, -0.06], [0.44, 0.008, -0.13]], 0.005, "#1d2f55 r0.3", 0, 1.0, 0, 6)]
    b_ += [b(0.16, 0.13, 0.09, -0.35, 1.0, 0.0, "#6d6a5e r0.5", r=0.015)] + [b(0.11, 0.005, 0.004, -0.35, 1.03 + i * 0.014, 0.046, "#26282a r0.8") for i in range(6)]
    b_ += [b(0.18, 0.1, 0.004, 1.3, 1.0, 0.1, PAPER, turn=[-14, 0, 0]), b(0.16, 0.01, 0.05, 1.3, 1.0, 0.09, WOOD)]
    return prop(b_, script=S + "counter")


PROPS["lab_front_sign"] = prop([], script=S + "sign")
PROPS["lab_front_counter"] = counter()
PROPS["lab_front_cabinet"] = prop([b(2.3, 0.006, 0.012, -0.5, 0, 0.1, STEEL), b(2.3, 0.006, 0.012, -0.5, 0, 0.34, STEEL),
                                   b(1.1, 0.002, 0.3, -0.55, 0.0005, 0.22, "#4a3a28 r0.35")], script=S + "cabinet") # A track, and where the wax is worn
files = [s(0.52, 1.36, 0.6, 0, 0.04, 0, PANEL, r=0.008), b(0.48, 0.05, 0.54, 0, 0, 0, "#3a372e r0.8")]
files += [b(0.49, 0.29, 0.004, 0, 0.94 - i * 0.325 + 0.14, 0.3, "#24231e r0.9") for i in range(4)]
PROPS["lab_front_files"] = prop(files, script=S + "drawers", merge=True)
PROPS["lab_front_file_top"] = prop([b(0.4, 0.3, 0.34, 0, 0, 0, "#9b8458 r0.95", r=0.004), b(0.12, 0.06, 0.004, 0, 0.12, 0.171, PAPER), b(0.07, 0.02, 0.005, 0, 0.21, 0.17, "#3a3126 r0.9"),
                                    b(0.42, 0.05, 0.36, 0, 0.26, 0, "#a48d60 r0.95", r=0.004)], merge=True)
desk = [s(1.6, 0.04, 0.78, 0, 0.72, 0, "#6d6a4d r0.7", r=0.01), b(1.62, 0.022, 0.8, 0, 0.712, 0, STEEL, r=0.006)]
for x in (-0.56, 0.56):
    desk += [s(0.42, 0.66, 0.68, x, 0.05, 0, DESK, r=0.008), b(0.38, 0.05, 0.62, x, 0, 0, "#3a372e r0.8")] + [b(0.385, h, 0.004, x, y, 0.341, "#24231e r0.9") for y, h in ((0.52, 0.15), (0.34, 0.16), (0.09, 0.23))]
desk += [b(0.7, 0.5, 0.02, 0, 0.2, -0.32, DESK)]
desk += [b(0.5, 0.004, 0.36, 0.0, 0.76, 0.12, "#55604a r0.95"), b(0.24, 0.05, 0.012, 0.42, 0.762, -0.33, WOOD, turn=[14, 0, 0]), # Blotter, nameplate
         b(0.27, 0.01, 0.34, -0.6, 0.76, 0.12, "#77755f r0.5"), b(0.27, 0.01, 0.34, -0.6, 0.85, 0.12, "#77755f r0.5"), b(0.21, 0.03, 0.28, -0.6, 0.77, 0.12, PAPER), b(0.21, 0.012, 0.28, -0.6, 0.86, 0.12, PAPER)]
desk += [cyl(0.008, 0.1, x, 0.76, z, STEEL) for x in (-0.73, -0.47) for z in (-0.04, 0.28)]
desk += [lathe([[0, 0], [0.034, 0], [0.036, 0.09], [0.031, 0.09], [0.03, 0.01], [0, 0.01]], 0.66, 0.76, -0.2, "#8f3328 r0.4", 16)] + [cyl(0.007, 0.16, 0.655 + i * 0.012, 0.765, -0.2 + (i % 2) * 0.014, "#b8912e r0.5", turn=[4 * i - 4, 0, 5 - 6 * i]) for i in range(3)]
desk += [lathe([[0, 0], [0.036, 0], [0.04, 0.08], [0.036, 0.08], [0.033, 0.01], [0, 0.01]], 0.3, 0.76, 0.3, "#e4dfcd r0.3", 16), cyl(0.066, 0.004, 0.3, 0.82, 0.3, "#3a2416 r0.2")]
PROPS["lab_front_desk"] = prop(desk, script=S + "drawers", merge=True)


def chair(cushion, wheels=False, arms=False):
    """A wooden office chair. The sitter faces +Z."""
    c = [s(0.44, 0.045, 0.43, 0, 0.42, 0.0, WOOD, r=0.018), b(0.38, 0.03, 0.37, 0, 0.458, 0.0, cushion, r=0.014), s(0.42, 0.09, 0.028, 0, 0.8, -0.215, WOOD, r=0.012, turn=[-9, 0, 0])]
    c += [b(0.035, 0.37, 0.02, x, 0.45, -0.195, WOOD, r=0.006, turn=[-9, 0, 0]) for x in (-0.18, -0.09, 0, 0.09, 0.18)]
    if wheels:
        c += [cyl(0.045, 0.3, 0, 0.12, 0, STEEL)] + [b(0.03, 0.035, 0.28, 0.13 * math.sin(math.radians(a)), 0.07, 0.13 * math.cos(math.radians(a)), WOOD, r=0.01, turn=[0, a, 0]) for a in (45, 135, 225, 315)]
        c += [sph(0.05, 0.05, 0.05, 0.25 * math.sin(math.radians(a)), 0, 0.25 * math.cos(math.radians(a)), DARK, 10) for a in (45, 135, 225, 315)]
    else:
        c += [b(0.034, 0.43, 0.034, x, 0, z, WOOD, r=0.008) for x in (-0.19, 0.19) for z in (-0.18, 0.18)] + [b(0.36, 0.022, 0.018, 0, 0.18, z, WOOD) for z in (-0.18, 0.18)] + [b(0.018, 0.022, 0.34, x, 0.12, 0, WOOD) for x in (-0.19, 0.19)]
    if arms:
        c += [b(0.05, 0.022, 0.36, x, 0.66, -0.04, WOOD, r=0.01) for x in (-0.24, 0.24)] + [b(0.028, 0.23, 0.028, x, 0.44, 0.08, WOOD, r=0.008) for x in (-0.23, 0.23)]
    return prop(c, seats=[{"at": [0, 0.49, 0.02], "size": [0.5, 0.95, 0.5]}])


PROPS["lab_front_chair"] = chair("#6d6a4d r0.95")
PROPS["lab_front_desk_chair"] = chair("#6d6a4d r0.95", wheels=True, arms=True)
# The weighing bench
bench = [s(2.15, 0.05, 0.76, 0, 0.85, 0, WOOD, r=0.012), b(2.05, 0.1, 0.03, 0, 0.75, 0.33, WOOD), b(2.0, 0.03, 0.55, 0, 0.2, -0.05, WOOD, r=0.008), s(2.05, 0.5, 0.3, 0, 0.3, -0.2, "none")]
bench += [s(0.07, 0.85, 0.07, x, 0, z, WOOD, r=0.01) for x in (-1.0, 1.0) for z in (-0.31, 0.31)]
bench += [b(0.42, 0.002, 0.28, -0.56, 0.9, 0.125, "#55604a r0.95")] # Felt under the things
bench += [b(0.46, 0.022, 0.2, 0.42, 0.9, 0.1, "walnut", r=0.005), b(0.46, 0.12, 0.012, 0.42, 0.915, -0.045, "walnut", r=0.004, turn=[-14, 0, 0])] # The weights' box and its lid
bench += [b(0.5, 0.26, 0.34, -0.6, 0.23, -0.06, "#9b8458 r0.95", r=0.004), b(0.34, 0.2, 0.3, 0.1, 0.23, -0.06, "#a48d60 r0.95", r=0.004), b(0.4, 0.05, 0.3, 0.6, 0.23, -0.05, "#4b3a2a r0.7"), b(0.38, 0.045, 0.29, 0.61, 0.28, -0.05, "#5a3d30 r0.7"), b(0.4, 0.04, 0.3, 0.6, 0.325, -0.05, "#46503c r0.7")]
PROPS["lab_front_balance"] = prop(bench, script=S + "balance")
PROPS["lab_front_yardstick"] = prop([b(1.1, 0.24, 0.02, 0, -0.12, 0.01, WOOD, r=0.005)] + [b(0.02, 0.05, 0.05, x, -0.045, 0.035, "brass", r=0.004) for x in (-0.36, 0.36)] + [b(0.24, 0.024, 0.003, 0, -0.105, 0.021, "brass")], script=S + "yardstick", merge=True)
shelf = [s(1.75, 0.9, 0.42, 0, 0, 0, PANEL, r=0.008), b(1.8, 0.03, 0.46, 0, 0.99, 0, WOOD, r=0.008), b(1.8, 0.09, 0.02, 0, 0.9, 0.2, WOOD), b(1.75, 0.09, 0.4, 0, 0.9, -0.01, WOOD), b(1.8, 0.5, 0.02, 0, 1.02, -0.215, "#a3987a r0.8", r=0.008)]
for x in (-0.44, 0.44):
    shelf += [b(0.83, 0.76, 0.012, x, 0.08, 0.212, "#989680 r0.45 m0.2", r=0.005), b(0.02, 0.12, 0.02, x * 0.13, 0.42, 0.224, ALUMINUM, r=0.005)]
PROPS["lab_front_measures"] = prop(shelf, script=S + "measures")
PROPS["lab_front_second"] = prop([b(0.34, 1.12, 0.012, 0, -0.56, 0.006, WOOD), b(0.03, 1.12, 0.1, -0.165, -0.56, 0.05, WOOD, r=0.006), b(0.03, 1.12, 0.1, 0.165, -0.56, 0.05, WOOD, r=0.006), b(0.4, 0.05, 0.13, 0, 0.55, 0.065, WOOD, r=0.01), b(0.4, 0.05, 0.13, 0, -0.6, 0.065, WOOD, r=0.01),
                                  b(0.3, 0.3, 0.045, 0, 0.21, 0.038, WOOD, r=0.008), b(0.2, 0.04, 0.004, 0, -0.53, 0.014, "brass")], script=S + "second", merge=True)
PROPS["lab_front_fan"] = prop([lathe([[0, 0], [0.09, 0], [0.092, 0.012], [0.05, 0.03], [0.014, 0.05], [0.012, 0.2], [0, 0.21]], 0, 0, 0, "#54584f r0.45", 20), b(0.03, 0.016, 0.02, 0, 0.022, 0.07, ALUMINUM, r=0.004)], script=S + "fan")
PROPS["lab_front_typewriter"] = prop([], script=S + "typewriter")
# A snake plant, which asks for nothing
plant = [s(0.26, 0.24, 0.26, 0, 0, 0, "none"), lathe([[0, 0], [0.1, 0], [0.125, 0.2], [0.135, 0.205], [0.135, 0.235], [0.12, 0.235], [0.115, 0.2], [0, 0.2]], 0, 0, 0, "#8a5a44 r0.8", 18), cyl(0.3, 0.012, 0, 0, 0, "#77756b r0.6")]
for i, (px, pz, tall, lean, t) in enumerate(((0, 0, 0.62, 3, 10), (0.04, 0.03, 0.5, -9, 70), (-0.05, 0.02, 0.55, 8, 130), (0.03, -0.05, 0.42, -12, 200), (-0.03, -0.04, 0.47, 11, 300), (0.06, 0.0, 0.33, -16, 340), (-0.02, 0.06, 0.29, 15, 45))):
    for w, m, d in ((0.032, "#8f9460 r0.6", 0.003), (0.024, "#4f6146 r0.6", 0.0045)):
        plant += [prism([[-w * 0.55, 0], [w * 0.55, 0], [w, tall * 0.45], [w * 0.8, tall * 0.75], [0, tall * (1 if w > 0.03 else 0.94)], [-w * 0.8, tall * 0.75], [-w, tall * 0.45]], d, px, 0.19, pz, m, turn=[0, t, lean])]
PROPS["lab_front_plant"] = prop(plant)
# A coat stand with a raincoat and a hat
coats = [s(0.1, 1.75, 0.1, 0, 0, 0, "none"), lathe([[0, 0], [0.19, 0], [0.19, 0.02], [0.06, 0.05], [0.022, 0.09], [0.018, 1.7], [0.03, 1.73], [0.02, 1.77], [0, 1.78]], 0, 0, 0, WOOD, 16)]
for a in (0, 90, 180, 270):
    ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
    coats += [tube([[0.012 * ca, 0, 0.012 * sa], [0.1 * ca, 0.02, 0.1 * sa], [0.14 * ca, 0.09, 0.14 * sa]], 0.008, WOOD, 0, 1.58, 0, 7), sph(0.026, 0.026, 0.026, 0.14 * ca, 1.66, 0.14 * sa, WOOD, 8)]
coat = lathe([[0.17, 0], [0.16, 0.3], [0.145, 0.62], [0.15, 0.78], [0.1, 0.87], [0.035, 0.9]], 0.13, 0.72, 0, "#8c8063 r0.95", 14)
coats += [coat, tube([[0, 0.8, 0.13], [0.03, 0.6, 0.18], [0.03, 0.26, 0.17]], 0.045, "#8c8063 r0.95", 0.13, 0.72, 0, 8), tube([[0, 0.8, -0.13], [0.03, 0.6, -0.18], [0.03, 0.26, -0.17]], 0.045, "#8c8063 r0.95", 0.13, 0.72, 0, 8)]
coats += [lathe([[0, 0], [0.15, 0], [0.155, 0.008], [0.09, 0.014], [0.085, 0.09], [0.06, 0.115], [0, 0.105]], -0.13, 1.7, 0, "#5c564a r0.95", 20, turn=[0, 0, 10]), lathe([[0.0905, 0], [0.0895, 0.028]], -0.132, 1.714, 0, "#2f2b25 r0.8", 20, turn=[0, 0, 10])]
PROPS["lab_front_coats"] = prop(coats)
# A shelf of binders, all the same
binders = [b(1.5, 0.025, 0.26, 0, 0, 0.13, WOOD, r=0.005)] + [b(0.02, 0.14, 0.2, x, -0.14, 0.1, WOOD, r=0.004) for x in (-0.6, 0.6)]
for i in range(17):
    x = -0.68 + i * 0.076
    lean = 0 if i < 16 else -14
    binders += [b(0.068, 0.3, 0.23, x + (0.03 if lean else 0), 0.027, 0.13, ("#6d6a4d r0.8", "#5f5d48 r0.8", "#746f58 r0.8")[i * 7 % 3], r=0.006, turn=[0, 0, lean] if lean else None)]
    if not lean: binders += [b(0.046, 0.07, 0.002, x, 0.17, 0.246, PAPER), b(0.034, 0.006, 0.002, x, 0.215, 0.247, "#3a372e r0.9"), b(0.026, 0.006, 0.002, x, 0.2, 0.247, "#3a372e r0.9"), cyl(0.02, 0.003, x, 0.075, 0.246, STEEL, turn=[90, 0, 0])]
PROPS["lab_front_binders"] = prop(binders)
PROPS["lab_front_mat"] = prop([b(1.3, 0.012, 0.8, 0, 0, 0, "#4b463b r1", r=0.005), b(1.2, 0.013, 0.7, 0, 0, 0, "#565044 r1", r=0.005)], merge=True)
PROPS["lab_front_post"] = prop([b(0.3, 3.45, 0.016, 0, 0, 0.004, STEEL, r=0.004)] + [cyl(0.02, 0.006, x, 0.3 + i * 0.7, 0.015, ALUMINUM, turn=[90, 0, 0]) for i in range(5) for x in (-0.12, 0.12)])

# The airlock
arch = []
for x in (-0.74, 0.74):
    arch += [s(0.24, 2.2, 0.72, x, 0, 0, IVORY, r=0.03), b(0.25, 0.1, 0.74, x, 0.0, 0, DARK, r=0.02), b(0.244, 0.06, 0.725, x, 1.52, 0, MAGENTA), b(0.246, 0.05, 0.726, x, 1.46, 0, YELLOW)]
    side = 1 if x < 0 else -1
    arch += [b(0.006, 1.66, 0.12, x + side * 0.121, 1.07 - 0.83, 0, STEEL)] # A frame for the light
    for z in (-0.22, 0.22):
        arch += [cyl(0.03, 0.02, x + side * 0.125, 0.45 + i * 0.35, z, ALUMINUM, turn=[0, 0, 90]) for i in range(5)]
arch += [s(1.72, 0.26, 0.72, 0, 2.2, 0, IVORY, r=0.03), b(1.1, 0.02, 0.56, 0, 2.185, 0, STEEL)] + [cyl(0.05, 0.03, x, 2.16, z, ALUMINUM) for x in (-0.36, -0.12, 0.12, 0.36) for z in (-0.16, 0.16)]
arch += [b(1.24, 0.012, 0.8, 0, 0, 0, DARK)] + [b(1.22, 0.006, 0.014, 0, 0.012, -0.36 + i * 0.045, STEEL) for i in range(17)] # The grate
arch += [tube([[0.6, 0, -0.25], [0.6, 0.3, -0.25], [0.55, 0.36, -0.25], [-0.3, 0.36, -0.25], [-0.36, 0.42, -0.25], [-0.36, 0.56, -0.25]], 0.035, STEEL, 0, 2.44, 0, 10), cyl(0.3, 0.2, 0.2, 2.46, 0.1, SAND), cyl(0.31, 0.02, 0.2, 2.54, 0.1, STEEL)]
arch += [b(0.13, 0.16, 0.03, 0.78, 1.12, 0.37, STEEL, r=0.008)]
PROPS["lab_front_shower"] = prop(arch, script=S + "shower", merge=True)
suits = [b(2.7, 0.02, 0.3, 0, 2.02, 0.04, SAND, r=0.006), tube([[-1.3, 0, 0], [1.3, 0, 0]], 0.014, STEEL, 0, 1.985, 0, 10)] + [b(0.03, 0.2, 0.26, x, 1.86, 0.0, SAND, r=0.005) for x in (-1.32, 1.32)]
suits += [b(0.36, 0.055, 0.006, (i - 2) * 0.5, 1.975, 0.193, IVORY) for i in range(5)] + [s(2.7, 2.0, 0.2, 0, 0, 0.0, "none")]
suits += [b(2.7, 0.03, 0.34, 0, 0.1, 0.1, SAND, r=0.006)] + [b(0.03, 0.1, 0.3, x, 0, 0.1, SAND) for x in (-1.3, 0, 1.3)]
for i in range(4): # Boots under them
    for d in (-0.065, 0.065):
        x = (i - 2) * 0.5 + d
        suits += [b(0.092, 0.016, 0.27, x, 0.13, 0.12, "#3c3a34 r0.8", r=0.006), b(0.086, 0.075, 0.25, x, 0.142, 0.12, DARK, r=0.036),
                  {**lathe([[0.047, 0], [0.045, 0.1], [0.052, 0.25], [0.056, 0.255], [0.056, 0.268], [0.047, 0.268], [0.042, 0.12]], x, 0.17, 0.045, DARK, 14)}]
PROPS["lab_front_suits"] = prop(suits, script=S + "suits", merge=True)
PROPS["lab_front_board"] = prop([b(0.8, 0.94, 0.055, 0, -0.47, 0.03, STONE, r=0.012), b(0.06, 0.8, 0.03, 0.2, 0.46, 0.02, STEEL), b(0.2, 0.05, 0.05, 0.2, 0.465, 0.03, STEEL, r=0.008)], script=S + "board")
PROPS["lab_front_alarm"] = prop([b(0.32, 0.44, 0.08, 0, -0.2, 0.04, MAGENTA, r=0.012), b(0.27, 0.2, 0.01, 0, -0.14, 0.081, YELLOW, r=0.004), b(0.03, 0.8, 0.03, 0.1, 0.24, 0.02, STEEL)], script=S + "alarm")
PROPS["lab_front_beacon"] = prop([b(0.16, 0.03, 0.16, 0, 0, 0, DARK, r=0.01), b(0.13, 0.03, 0.18, 0, -0.03, -0.0, STEEL, r=0.008), b(0.13, 0.12, 0.02, 0, -0.1, -0.09, STEEL)], script=S + "beacon")
PROPS["lab_front_geiger"] = prop([b(0.5, 0.025, 0.28, 0, -0.026, 0.02, STEEL, r=0.006)] + [b(0.02, 0.14, 0.2, x, -0.16, -0.01, STEEL, r=0.005) for x in (-0.2, 0.2)] + [b(0.5, 0.26, 0.015, 0, 0, -0.11, SAND, r=0.005)], script=S + "geiger")
PROPS["lab_front_punch"] = prop([s(0.26, 0.42, 0.12, -0.12, -0.2, 0.06, STONE, r=0.02), b(0.16, 0.03, 0.04, -0.12, -0.12, 0.125, DARK, r=0.008), b(0.09, 0.006, 0.025, -0.12, -0.105, 0.14, ALUMINUM), b(0.19, 0.19, 0.006, -0.12, -0.005, 0.119, ALUMINUM, r=0.002),
                                 b(0.27, 0.58, 0.016, 0.3, -0.31, 0.008, SAND, r=0.005)] + [b(0.24, 0.045, 0.022, 0.3, 0.2 - 0.075 - i * 0.135, 0.028, STEEL, r=0.003) for i in range(4)], script=S + "punch", merge=True)


def long_seat(wide, places):
    c = [b(wide, 0.05, 0.4, 0, 0.42, 0.0, "#6b5a45 r0.6", r=0.022), b(wide - 0.06, 0.03, 0.34, 0, 0.4, 0, STEEL), s(wide, 0.44, 0.34, 0, 0, 0, "none")]
    for x in (-wide / 2 + 0.16, wide / 2 - 0.16):
        c += [b(0.035, 0.4, 0.035, x, 0, z, STEEL, r=0.008) for z in (-0.14, 0.14)] + [b(0.03, 0.03, 0.28, x, 0.12, 0, STEEL)]
    step = wide / places
    return prop(c, seats=[{"at": [(i - (places - 1) / 2) * step, 0.47, 0.02], "size": [step - 0.06, 0.95, 0.44]} for i in range(places)])


PROPS["lab_front_bench"] = long_seat(1.5, 3)
PROPS["lab_front_rail"] = prop([s(1.38, 1.0, 0.05, 0, 0, 0, "none"), tube([[-0.69, 0, 0], [-0.69, 0.92, 0], [-0.65, 0.98, 0], [0.65, 0.98, 0], [0.69, 0.92, 0], [0.69, 0, 0]], 0.022, YELLOW, 0, 0, 0, 10), tube([[-0.69, 0, 0], [0.69, 0, 0]], 0.016, YELLOW, 0, 0.5, 0, 8),
                                cyl(0.09, 0.012, -0.69, 0, 0, YELLOW), cyl(0.09, 0.012, 0.69, 0, 0, YELLOW), b(0.5, 0.14, 0.012, 0, 0.66, 0, YELLOW, r=0.004)] + [tube([[-0.2 + i * 0.1, 0, 0], [-0.14 + i * 0.1, 0.12, 0]], 0.014, MAGENTA, 0, 0.67, 0.0, 5) for i in range(5)])

# The passages
PROPS["lab_front_phone"] = prop([b(0.17, 0.3, 0.08, 0, -0.14, 0.04, BAKELITE, r=0.02), b(0.15, 0.17, 0.04, 0, -0.07, 0.08, BAKELITE, r=0.018), b(0.03, 0.035, 0.05, -0.05, 0.145, 0.06, BAKELITE, r=0.01), b(0.03, 0.035, 0.05, 0.05, 0.145, 0.06, BAKELITE, r=0.01),
                                 b(0.18, 0.21, 0.003, 0.27, -0.105, 0.0015, STEEL)], script=S + "phone", merge=True)
PROPS["lab_front_address"] = prop([b(0.38, 0.36, 0.075, 0, -0.18, 0.04, STONE, r=0.012), b(0.2, 0.06, 0.02, 0, 0.055, 0.075, DARK, r=0.006)] + [b(0.17, 0.004, 0.004, 0, 0.066 + i * 0.011, 0.086, STEEL) for i in range(4)] + [b(0.04, 1.2, 0.03, 0, 0.18, 0.02, STEEL)], script=S + "address", merge=True)
PROPS["lab_front_horn"] = prop([b(0.1, 0.1, 0.05, 0, -0.05, 0.025, STONE, r=0.01), {**lathe([[0, 0], [0.035, 0], [0.04, 0.08], [0.075, 0.15], [0.15, 0.2], [0.155, 0.21], [0.146, 0.21], [0.07, 0.16], [0.03, 0.1], [0, 0.1]], 0, -0.055, 0.15, STONE, 20), "turn": [115, 0, 0]}, sph(0.07, 0.07, 0.07, 0, -0.03, 0.12, DARK, 10)], script=S + "horn")
lockers = [s(1.62, 0.1, 0.44, 0, 0, 0.22, DARK), s(1.62, 1.82, 0.02, 0, 0.1, 0.01, "#8f8872 r0.5"), s(1.62, 0.02, 0.44, 0, 1.9, 0.22, "#a39c86 r0.45 m0.15")]
lockers += [s(0.016, 1.8, 0.42, -0.8 + i * 0.4, 0.1, 0.22, "#8f8872 r0.5") for i in range(5)] + [b(1.6, 0.012, 0.36, 0, 1.33, 0.2, "#8f8872 r0.5"), b(1.6, 0.01, 0.4, 0, 0.105, 0.21, "#77715e r0.6")]
lockers += [b(0.02, 0.03, 0.05, -0.6 + i * 0.4, 1.16, 0.04, STEEL, r=0.004) for i in range(4)]
PROPS["lab_front_lockers"] = prop(lockers, script=S + "lockers", merge=True)
PROPS["lab_front_fountain"] = prop([s(0.42, 0.78, 0.36, 0, 0, 0, IVORY, r=0.02), b(0.42, 0.04, 0.4, 0, 0.0, 0, DARK, r=0.01), b(0.46, 0.13, 0.42, 0, 0.77, 0.0, ALUMINUM, r=0.035), b(0.36, 0.006, 0.31, 0, 0.8985, 0.01, "#8f9394 r0.2 m0.9", r=0.002), cyl(0.05, 0.004, 0.03, 0.9045, 0.04, DARK),
                                    b(0.24, 0.16, 0.004, 0, 0.36, 0.181, "#bdb8a6 r0.5")] + [b(0.2, 0.006, 0.004, 0, 0.38 + i * 0.022, 0.184, DARK) for i in range(6)] +
                                   [tube([[-0.13, 0, 0.03], [-0.13, 0.06, 0.03], [-0.11, 0.08, 0.04], [-0.1, 0.07, 0.05]], 0.011, "chrome", 0, 0.9, 0, 9), b(0.44, 0.22, 0.02, 0, 0.88, -0.19, ALUMINUM, r=0.008)], script=S + "fountain", merge=True)
PROPS["lab_front_days"] = prop([b(1.04, 0.56, 0.016, 0, -0.28, 0.008, STONE, r=0.006)], script=S + "days")
PROPS["lab_front_button"] = prop([b(0.32, 0.36, 0.014, 0, -0.14, 0.007, STONE, r=0.005), b(0.15, 0.15, 0.03, 0, -0.115, 0.022, ALUMINUM, r=0.012), b(0.08, 0.006, 0.003, 0, -0.125, 0.0145, DARK)], script=S + "button")


def three_chairs():
    c = [b(1.62, 0.5, 0.016, 0.08, 1.32, -0.455, STONE, r=0.006), b(0.66, 0.36, 0.004, 0.45, 1.39, -0.448, PAPER)]
    seats = []
    for i, high in enumerate((0.2, 0.44, 0.78)):
        x = -0.85 + i * 0.85
        c += [s(0.42, 0.04, 0.4, x, high - 0.04, 0, "#6b5a45 r0.6", r=0.016), s(0.4, 0.16, 0.024, x, high + 0.24, -0.2, "#6b5a45 r0.6", r=0.01, turn=[-7, 0, 0])]
        c += [b(0.02, 0.32, 0.016, x + d, high, -0.19, STEEL, r=0.004, turn=[-7, 0, 0]) for d in (-0.15, 0.15)]
        c += [tube([[d, 0, 0.17], [d, high - 0.03, 0.15]], 0.011, STEEL, x, 0, 0, 7) for d in (-0.17, 0.17)] + [tube([[d, 0, -0.19], [d, high - 0.03, -0.16]], 0.011, STEEL, x, 0, 0, 7) for d in (-0.17, 0.17)]
        if i == 2:
            c += [b(0.34, 0.02, 0.05, x, 0.3, 0.17, STEEL, r=0.006), s(0.38, 0.7, 0.36, x, 0, 0, "none")]
        seats.append({"at": [x, high, 0.0], "size": [0.5, high + 0.5, 0.46]})
    return prop(c, script=S + "chairs", seats=seats, merge=True)


PROPS["lab_front_chairs"] = three_chairs()
mail = [b(0.94, 0.66, 0.012, 0, -0.27, 0.006, "#8a7350 r0.7"), b(0.96, 0.02, 0.25, 0, -0.28, 0.125, WOOD, r=0.004), b(0.96, 0.02, 0.25, 0, 0.27, 0.125, WOOD, r=0.004), b(0.96, 0.12, 0.02, 0, 0.27, 0.233, WOOD), b(0.92, 0.014, 0.24, 0, 0.0, 0.12, WOOD)]
mail += [b(0.016, 0.55, 0.24, -0.45 + i * 0.225, -0.27, 0.12, WOOD) for i in range(5)] + [b(0.92, 0.03, 0.012, 0, y, 0.24, IVORY) for y in (-0.265, 0.0)]
PROPS["lab_front_mail"] = prop(mail, script=S + "mail", merge=True)
PROPS["lab_front_clocks"] = prop([b(1.34, 0.5, 0.02, 0, -0.25, 0.01, SAND, r=0.008)], script=S + "clocks")
PROPS["lab_front_extinguisher"] = prop([b(0.2, 0.62, 0.014, 0, -0.03, 0.007, SAND, r=0.005), b(0.2, 0.03, 0.2, 0, -0.035, 0.11, STEEL, r=0.006), b(0.16, 0.012, 0.004, 0, 0.545, 0.015, MAGENTA)], script=S + "extinguisher")
# Pipes and trays under the passages' ceilings
pipes = [tube([[-3, 0, 0], [3, 0, 0]], r, m, 0, y, z, 10) for r, m, y, z in ((0.05, IVORY, 0.12, 0.13), (0.03, SAND, 0.14, 0.24), (0.018, STEEL, 0.13, 0.31))]
pipes += [b(0.03, 0.04, 0.36, x, 0.17, 0.18, STEEL) for x in (-2.4, -0.8, 0.8, 2.4)] + [b(0.03, 0.16, 0.03, x, 0.04, 0.02, STEEL) for x in (-2.4, -0.8, 0.8, 2.4)] + [cyl(0.116, 0.03, x, 0.112, 0.13, STEEL, turn=[0, 0, 90]) for x in (-1.6, 1.6)] + [cyl(0.104, 0.05, 2.0, 0.095, 0.13, MAGENTA, turn=[0, 0, 90])]
PROPS["lab_front_pipes"] = prop(pipes, merge=True, lods=True)


def stripe(points, color, layer):
    """A painted line along points on the floor, 6 cm wide."""
    out = []
    for (x0, z0), (x1, z1) in zip(points, points[1:]):
        w, d = abs(x1 - x0) + 0.06, abs(z1 - z0) + 0.06
        out.append(b(w, 0.002 + layer * 0.0006, d, (x0 + x1) / 2, 0, (z0 + z1) / 2, color))
    return out


# From the airlock's door, x -7: west to signals, north to the hangar, and through it to the east passage.
routes = {
    "hangar": [[-7.36, 1.18], [-7.36, -0.35], [-8.9, -0.35], [-8.9, -2.55]],
    "signals": [[-7.45, 1.18], [-7.45, 0.35], [-14.6, 0.35], [-14.6, 1.18]],
    "files": [[-7.27, 1.18], [-7.27, 0.25], [-14.35, 0.25], [-14.35, 1.18]],
    "physics": [[-7.18, 1.18], [-7.18, -2.65], [3.2, -2.65], [3.2, -1.05], [12.5, -1.05], [12.5, -2.08]],
    "life": [[-7.09, 1.18], [-7.09, -2.74], [3.11, -2.74], [3.11, -0.96], [13.5, -0.96], [13.5, 1.18]],
    "canteen": [[-7.0, 1.18], [-7.0, -2.83], [3.02, -2.83], [3.02, -0.87], [6.8, -0.87], [6.8, 1.18]],
    "dell": [[-6.8, 1.18], [-6.8, 0.1], [-6.2, 0.1], [-6.2, -0.9], [-5.3, -0.9], [-5.3, -0.2], [-4.6, -0.2], [-4.6, -1.3], [-3.5, -1.3], [-3.5, 0.3], [-2.15, 0.3]],
}
PROPS["lab_front_lines"] = prop([q for i, (k, p) in enumerate(routes.items()) for q in stripe(p, LINES[k] + " r0.55", i)], script=S + "floor_words", merge=True)


for about in PROPS.values(): # A rounded edge under 7 mm isn't seen in a prop of many parts, and costs a hundred triangles.
    if about.get("merge"):
        for box in about["boxes"]:
            if "shape" not in box and box.get("radius", 1) <= 0.006:
                del box["radius"]
for kind in ("chair", "desk_chair", "desk", "suits", "bench", "shower", "lockers", "counter", "measures", "files", "file_top", "plant", "coats", "binders", "chairs", "fountain", "mail"):
    PROPS["lab_front_" + kind]["lods"] = True


def on_south(id, kind, x, y=None, z=1.2, **k): return P("front_" + id, "lab_front_" + kind, x, z, 180, y, **k) # Against a wall to the south, facing north
def on_north(id, kind, x, y=None, z=-2.1, **k): return P("front_" + id, "lab_front_" + kind, x, z, 0, y, **k)
def on_west(id, kind, x, z, y=None, **k): return P("front_" + id, "lab_front_" + kind, x, z, 90, y, **k)
def on_east(id, kind, x, z, y=None, **k): return P("front_" + id, "lab_front_" + kind, x, z, -90, y, **k)


def drawers(titles, papers={}):
    return [[0, 1.225 - i * 0.325, 0.48, 0.3, t, papers.get(i, "")] for i, t in enumerate(titles)]


def place():
    office = [
        P("front_counter", "lab_front_counter", 0.7, 3.55, 180),
        P("front_form", "document", 0.68, 3.5, 180, 1.036, text="lab_front/form"),
        on_west("cabinet", "cabinet", -4.4, 5.5),
        on_west("files_a", "files", -4.09, 3.2, drawers=drawers(["INCHES", "FEET", "YARDS", "MISC."]), front=0.31, depth=0.55),
        on_west("files_b", "files", -4.09, 3.74, drawers=drawers(["1959–60", "1961", "1962", "COMPLAINTS"], {3: "lab_front/complaints"}), front=0.31, depth=0.55),
        P("front_box_a", "lab_front_file_top", -4.12, 3.2, 86, 1.4), P("front_box_b", "lab_front_file_top", -4.12, 3.76, 95, 1.4),
        on_east("files_c", "files", 4.09, 6.75, drawers=drawers(["PINTS", "QUARTS", "GALLONS", "SPILLS"]), front=0.31, depth=0.55),
        P("front_desk", "lab_front_desk", 2.35, 5.2, 0, front=0.355, depth=0.5, has_files=False, plate="MISS E. CRANE",
          drawers=[[x, y, 0.37, h, "", d] for x, top in ((-0.56, "lab_front/memo"), (0.56, "")) for y, h, d in ((0.595, 0.14, top), (0.42, 0.15, ""), (0.205, 0.22, ""))]),
        P("front_desk_chair", "lab_front_desk_chair", 2.35, 6.0, 184),
        P("front_typewriter", "lab_front_typewriter", 2.3, 5.12, 0, 0.76),
        P("front_fan", "lab_front_fan", 1.75, 4.98, 20, 0.76),
        P("front_quarterly", "document", 1.75, 5.4, 12, 0.875, text="lab_front/quarterly"),
        P("front_bin", "waste_bin", 3.4, 5.7),
        P("front_balance", "lab_front_balance", -1.35, 6.72, 180),
        on_south("yardstick", "yardstick", 0.95, 1.62, OFFICE_SOUTH), P("front_certificate", "document", 0.95, OFFICE_SOUTH - 0.012, 180, 1.36, text="lab_front/certificate", standing=True, fixed=True),
        on_south("equivalents", "sign", -1.35, 2.0, OFFICE_SOUTH, picture="equivalents", scale_by=1.15), on_south("calendar", "sign", 0.05, 1.75, OFFICE_SOUTH, picture="calendar", is_paper=True),
        on_south("title", "sign", 2.35, 2.2, OFFICE_SOUTH, picture="office", scale_by=1.2),
        P("front_measures", "lab_front_measures", 2.55, 1.63, 0), on_north("standards", "sign", 2.55, 2.0, 1.4, picture="standards"),
        on_east("second", "second", 4.4, 3.3, 1.5),
        P("front_chair_a", "lab_front_chair", -3.5, 1.75), P("front_chair_b", "lab_front_chair", -2.85, 1.75), P("front_chair_c", "lab_front_chair", -2.2, 1.77, 5),
        P("front_radiator", "waiting_radiator", 4.4, 4.9, -90), P("front_plant", "lab_front_plant", 4.0, 2.35), P("front_coats", "lab_front_coats", 4.05, 6.05, -80),
        P("front_binders", "lab_front_binders", -2.85, 1.4, 0, 1.75), P("front_mat", "lab_front_mat", 0.3, 2.15),
    ]
    airlock = [
        P("front_shower", "lab_front_shower", -7.0, 3.55), on_east("shower_sign", "sign", -4.655, 4.45, 1.55, picture="shower"),
        P("front_rail", "lab_front_rail", -5.42, 3.55),
        on_west("board", "board", -9.4, 3.3, 1.55), on_west("punch", "punch", -9.4, 4.55, 1.45), on_west("geiger", "geiger", -9.28, 5.6, 1.12),
        on_west("trefoil", "sign", -9.4, 5.6, 1.72, picture="trefoil"),
        on_south("suits", "suits", -7.6, None, 7.05), P("front_airlock_bench", "lab_front_bench", -5.4, 6.95, 180),
        on_south("come_in", "sign", -5.4, 1.75, 7.2, picture="come_in"), on_east("rules", "sign", -4.655, 2.0, 2.45, picture="stripes"),
        P("front_house_rules", "document", -4.667, 3.6, -90, 1.6, text="lab_front/house_rules", standing=True, fixed=True),
        on_east("alarm", "alarm", -4.655, 2.0, 1.4), on_north("horn_airlock", "horn", -9.0, 2.6, 1.4), on_north("beacon_airlock", "beacon", -5.6, 2.55, 1.5),
        on_north("way_on", "sign", -7.0, 2.4, 1.4, picture="stripes", scale_by=1.6), on_north("phone_airlock", "phone", -8.6, 1.45, 1.4),
    ]
    west = [
        P("front_lines", "lab_front_lines", 0, 0, labels=[["SIGNALS", -11.0, 0.52, 180, LINES["signals"]], ["CRATES · BRIEFING", -11.0, 0.12, 180, LINES["files"]], ["HANGAR", -8.35, -1.3, 0, LINES["hangar"]],
            ["PHYSICS", 9.5, -1.2, 180, LINES["physics"]], ["LIFE SCIENCES", 10.6, -0.8, 180, LINES["life"]], ["CANTEEN", 7.3, 0.35, 180, LINES["canteen"]], ["NOWHERE", -4.05, 0.42, 180, "#a9a595"]]),
        on_south("plan", "sign", -9.0, 1.6, picture="plan"), on_south("door_airlock", "sign", -7.0, 2.4, picture="door_airlock"),
        on_south("address", "address", -10.35, 1.5), on_south("phone_west", "phone", -11.4, 1.45),
        on_south("door_signals", "sign", -14.5, 2.32, picture="door_signals"),
        on_south("lockers_a", "lockers", -16.3, owners=["TULL", "VAIL", "HALASZ", "OKAFOR"]), on_south("lockers_b", "lockers", -17.95, owners=["ROURKE", "CRANE", "DELL", "VISITOR"]),
        P("front_locker_bench", "lab_front_bench", -17.1, -1.85, 0),
        on_north("days", "days", -13.2, 1.75), on_north("door_hangar", "sign", -11.65, 1.75, picture="door_hangar"),
        P("front_expected", "document", -15.0, -2.088, 0, 1.55, text="lab_front/expected", standing=True), P("front_lines_notice", "document", -5.85, 1.188, 180, 1.55, text="lab_front/lines", standing=True, fixed=True),
        on_south("fountain", "fountain", -4.75, None, 0.96), on_south("button", "button", -3.1, 1.4, 1.17), on_east("line_unused", "sign", -2.1, 0.3, 1.5, picture="line_unused"),
        P("front_west_bench", "lab_front_bench", -4.4, -1.85, 0), on_north("extinguisher_west", "extinguisher", -2.6, 0.95),
        on_north("horn_west", "horn", -11.2, 2.62), on_south("horn_west_end", "horn", -3.9, 2.62, 1.17), on_south("beacon_west", "beacon", -12.6, 2.45, 1.1), on_north("beacon_west_end", "beacon", -5.4, 2.45, -2.0),
        P("front_pipes_w", "lab_front_pipes", -14.6, -2.1, 0, 2.66),
    ]
    east = [
        on_south("chairs", "chairs", 4.75, None, 0.71), on_south("door_canteen", "sign", 6.8, 2.32, picture="door_canteen"),
        on_south("mail", "mail", 8.95, 1.4), on_south("phone_east", "phone", 11.6, 1.45), on_south("door_life", "sign", 13.5, 2.32, picture="door_life"),
        P("front_east_bench", "lab_front_bench", 17.2, 0.95, 180), on_north("door_physics", "sign", 12.5, 2.4, picture="door_physics"),
        on_north("door_hangar_east", "sign", 4.6, 1.75, picture="door_hangar"), P("front_post", "lab_front_post", 4.0, -2.1),
        on_north("clocks", "clocks", 6.0, 1.9), on_north("extinguisher_east", "extinguisher", 11.2, 0.95),
        on_north("horn_east", "horn", 8.0, 2.6), on_south("horn_east_end", "horn", 16.0, 2.62), on_south("beacon_east", "beacon", 10.4, 2.45, 1.1), on_north("beacon_east_end", "beacon", 15.0, 2.45, -2.0),
        P("front_pipes_e", "lab_front_pipes", 16.8, -2.1, 0, 2.66), on_east("trefoil_east", "sign", 19.85, -1.4, 1.6, picture="trefoil"),
    ]
    walls = [wall("front_false_south", [-4.4, 7.16], [4.4, 7.16], DRAB, thickness=0.06, height=2.9),
             wall("front_airlock_lining", [-4.63, 1.4], [-4.63, 7.2], WALL, [gap("front_way_in", 4.1, 1.1, 2.15)], thickness=0.05, height=3.0),
             # The shell draws the office's drab wall in the passages too. This hides it.
             wall("front_lining_west", [-5.0, 1.185], [-2.1, 1.185], WALL, thickness=0.03), wall("front_lining_east", [2.1, 1.185], [5.95, 1.185], WALL, thickness=0.03)]
    return {"props": office + airlock + west + east, "walls": walls}


def view(name, x, z, yaw, pitch=-4, y=1.67, **k): return {"name": name, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    view("office", 0.0, 1.6, 180), view("cabinet", -1.2, 3.6, 125, -8), view("bench", -1.3, 5.3, 180, -22), view("desk", 2.6, 6.6, 20, -22), view("office_north", -3.8, 6.6, 325, -6), view("counter", 0.7, 2.6, 180, -24),
    view("airlock", -4.95, 5.6, 65), view("airlock_back", -8.9, 1.9, 215, -4), view("board", -7.9, 3.4, 85, -6), view("suits", -7.4, 5.0, 180, -8), view("shower", -7.0, 5.5, 0, -2),
    view("alarm", -5.7, 2.0, 270, -8, 1.55), view("punch", -8.4, 4.8, 90, -8), view("doors", -11.2, 0.0, 215, -2), view("office_south", 0.6, 4.6, 180, -6), view("measures", 2.5, 2.9, 0, -18),
    view("west", -5.0, -0.4, 90, -6), view("west_dell", -9.2, -0.5, 270, -8), view("west_south", -9.6, -1.5, 180, -4), view("lockers", -15.2, -1.0, 130, -6), view("days", -13.6, 0.6, 0),
    view("east", 2.6, -0.5, 270, -6), view("east_back", 19.4, -0.5, 90, -6), view("chairs", 4.75, -1.6, 180, -14), view("mail", 9.6, -0.7, 180, -6), view("clocks", 6.0, 0.6, 0),
    view("in_balance", -1.35, 5.6, 180, station="Generated/Props/FrontBalance/Station", use=True, fov=48), view("in_phone", -11.4, 0.0, 180, station="Generated/Props/FrontPhoneWest/Station", use=True, fov=50),
]
