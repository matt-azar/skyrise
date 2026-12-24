"""The posters, small signs, prints and backdrops of the west side of level 16. Run west16_art.py.

Run tools/assets/vintage_posters.py after this: it hangs real posters over some of these.
"""
import math
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from west16_art import AMBER, CORAL, CREAM, CYAN, DARK, NEON, OUT, PINK, PLUM, TEAL, Page, leaf, rgb, squiggle, star

W, H = 341, 512


def save(im, name, quality=84):
    im.save(OUT / f"{name}.webp", quality=quality, method=6)


def sheet(makers, name):
    im = Image.new("RGB", (1024, 1024), rgb(DARK))
    for i, make in enumerate(makers):
        im.paste(make().convert("RGB"), (i % 3 * W + (1 if i % 3 == 2 else 0), i // 3 * H))
    save(im, name)


# --- Records ---

def r_kath():
    p = Page(W, H)
    p.fade(0, 0, W, H, ["#0a080c", "#3a0c10", "#c0401a"])
    for i in range(9):
        x = 20 + i * 38
        h = 130 + (i * 37 % 5) * 30 + (80 if i == 4 else 0)
        p.poly([(x - 16, 400), (x - 16, 400 - h), (x, 364 - h), (x + 16, 400 - h), (x + 16, 400)], "#100a0e")
        for k in range(int(h // 24)):
            p.box(x - 11, 408 - h + k * 24, 22, 7, "#f0a040" if (i + k) % 3 else "#602018")
    p.box(0, 396, W, 116, "#0a080c")
    p.words("Käthedral\nParking", W / 2, 92, 58, "#0a080c", "masthead", stroke=4, ink="#f0c878", space=2, fit=290)
    p.words("ONE NIGHT ONLY", W / 2, 420, 36, "#f0c878", "bold")
    p.words("BASEMENT LEVELS 1 TO 4", W / 2, 451, 21, "#d8c8b0", "sign")
    p.words("Bring your ticket. It has to be validated.", W / 2, 482, 14, "#d8c8b0", "sign", fit=300)
    return p.done(1)


def r_toll():
    p = Page(W, H)
    p.fade(0, 0, W, 330, ["#180a34", "#6a1a70", "#ff7080"])
    p.dot(W / 2, 250, 92, "#ffd070")
    for i in range(6):
        p.box(70, 232 + i * 17, 200, 3 + i * 1.6, "#f07880")
    p.box(0, 330, W, 182, "#120824")
    def g(q):
        for i in range(-12, 13):
            q.line([(W / 2 + i * 17, 330), (W / 2 + i * 90, H)], "#40d0e0", 1.1)
        for i in range(8):
            q.line([(0, 330 + 182 * (i / 7.6) ** 2), (W, 330 + 182 * (i / 7.6) ** 2)], "#40d0e0", 1.1)
    p.glow(g, 4)
    p.poly([(120, 420), (134, 384), (206, 384), (220, 420), (236, 428), (236, 456), (104, 456), (104, 428)], "#1c1030")
    p.glow(lambda q: (q.box(108, 430, 32, 7, "#ff4060", 3), q.box(200, 430, 32, 7, "#ff4060", 3)), 5, 2)
    p.glow(lambda q: q.words("PACIFIC\nTOLL PLAZA", W / 2, 66, 40, "#ff9ad0", "neon", fit=310), 6, 2)
    p.words("THE LAST EXIT TOUR", W / 2, 128, 26, "#ffe0b0", "sign")
    p.words("555-0187   ASK FOR THEM BY NAME", W / 2, 494, 17, "#ffe0b0", "sign")
    return p.done(1)


def r_aunt():
    p = Page(W, H)
    p.fade(0, 0, W, H, ["#e8dce4", "#a89ac0", "#4a5a8a"])
    r = random.Random(3)
    for i in range(70):
        x, y = r.random() * W, 200 + r.random() * 312
        p.line([(x, y), (x - 7, y + 22)], "#dce8f4", 1.6)
    p.d.pieslice([40 * 2, 210 * 2, 300 * 2, 470 * 2], 180, 360, fill=rgb("#c03058"))
    for i in range(3):
        p.d.pieslice([(83 + i * 87 - 43) * 2, 318 * 2, (83 + i * 87 + 43) * 2, 362 * 2], 180, 360, fill=rgb("#8494b8"))
    p.line([(170, 210), (170, 440)], "#26283a", 6)
    p.arc(152, 440, 18, 0, 180, "#26283a", 6)
    p.words("Thunder\nAunt", W / 2, 84, 66, "#7a1c3c", "script", space=-14)
    p.words("INDOORS, FOR ONCE", W / 2, 180, 30, "#4a2246", "bold")
    p.words("Coats may be left with her.", W / 2, 490, 21, "#f4ecf0", "serif_bold")
    return p.done(1)


def r_mezz():
    p = Page(W, H, "#f8d8c0")
    p.box(18, 18, W - 36, 330, "#38b0c8")
    p.fade(18, 18, W - 36, 200, ["#f890a0", "#f8d0a0"])
    p.dot(230, 120, 44, "#fff4d8")
    p.poly([(18, 218), (W - 18, 218), (W - 18, 348), (18, 348)], "#2aa0b4")
    for i in range(8):
        p.line(squiggle(30 + (i * 71) % 180, 236 + i * 13, 100, 3, 3), "#c8f4f0", 2)
    p.line([(80, 348), (88, 240), (112, 150)], "#7a4a3a", 9)
    for a in (-165, -130, -95, -55, -20, 15, 160, 195):
        leaf(p, 112, 150, 78, 12, a, "#1f8a70", "#10604c")
    p.words("Mezzanine\nClub", W / 2, 410, 50, "#e04878", "script", space=-12)
    p.words("ALL SUMMER, BETWEEN 1 AND 2", W / 2, 486, 23, "#26606c", "sign")
    return p.done(1)


def r_alarm():
    p = Page(W, H, "#18b0a8")
    p.poly([(0, 0), (W, 0), (0, 300)], "#f04870")
    for i in range(10):
        for j in range(8):
            p.dot(190 + i * 16, 330 + j * 16, 2.6, "#0c5a58")
    p.poly(star(178, 250, 118, 14, 0.8), "#ffd23c")
    p.words("so\nsorry", 178, 244, 62, "#26282e", "round", space=-10)
    p.words("polite alarm", W / 2, 52, 52, "#f0ece0", "round", fit=300)
    p.words("THE APOLOGY TOUR", W / 2, 100, 26, "#f0ece0", "sign")
    p.box(0, 410, W, 102, "#26282e")
    p.words("LEVEL 9, THEN LEVEL 9 AGAIN", W / 2, 440, 24, "#ffd23c", "sign", fit=300)
    p.words("Please do not clap on their account.", W / 2, 474, 18, "#f0ece0", "sign_light")
    q = Page(W, H, alpha=True)
    q.box(40, 330, 262, 50, "#f0ece0")
    q.words("ALSO CANCELLED", W / 2, 355, 38, "#d03030", "bold")
    layer = q.im.rotate(9, center=(W, 355 * 2), resample=Image.BICUBIC)
    p.im.paste(layer, (0, 0), layer)
    return p.done(1)


def r_line():
    p = Page(W, H, "#4a2246")
    for i in range(12):
        a = math.tau * i / 12
        p.poly([(W / 2, 220), (W / 2 + 600 * math.cos(a), 220 + 600 * math.sin(a)), (W / 2 + 600 * math.cos(a + .26), 220 + 600 * math.sin(a + .26))], "#6a3a62")
    p.dot(W / 2, 220, 122, "#141218")
    for i in range(7):
        p.dot(W / 2, 220, 116 - i * 9, None, line="#2c2834", wide=1.4)
    p.dot(W / 2, 220, 44, NEON)
    p.words("3", W / 2, 218, 60, "#4a2246", "round")
    p.dot(W / 2, 220, 3.5, "#141218")
    p.words("SIDE THREE", W / 2, 54, 58, NEON, "round", fit=300)
    p.words("THE REQUEST LINE", W / 2, 382, 38, CREAM, "bold")
    p.words("555-0187", W / 2, 430, 64, AMBER, "bold")
    p.words("Any phone will do. We can hear you.", W / 2, 480, 19, CREAM, "sign")
    return p.done(1)


def records_small():
    """Divider cards, signs, shirt fronts and record labels, by place on a 1024 sheet."""
    p = Page(1024, 1024, CREAM)
    names = ["ROCK", "MOOD", "DISCO", "USED", "TALKING", "IMPORTS", "NEW", "MISFILED"]
    tints = [PLUM, TEAL, "#c84a86", "#8a5a30", "#1f5a7a", "#a83a30", "#c08020", "#3a3c44"]
    for i, n in enumerate(names): # 256 by 64 each.
        x, y = i % 4 * 256, i // 4 * 64
        p.box(x, y, 256, 64, tints[i])
        p.words(n, x + 128, y + 33, 46, CREAM, "bold")
    big = [("NEW RELEASES", NEON, PLUM), ("CASSETTES", CYAN, "#143c40"), ("LISTEN HERE", AMBER, "#40240c"), ("MAKE A MIXTAPE", NEON, "#3a1434")]
    for i, (n, c, back) in enumerate(big): # 512 by 96 each.
        x, y = i % 2 * 512, 128 + i // 2 * 96
        p.box(x, y, 512, 96, back)
        p.words(n, x + 256, y + 50, 64, c, "round", fit=470)
    for i in range(4): # Shirts, 256 by 256.
        x, y = i * 256, 320
        p.box(x, y, 256, 256, ["#17161a", "#f0ece0", "#3a1434", "#1f8a86"][i])
        if i == 0:
            p.words("Käthedral\nParking", x + 128, y + 90, 44, "#f0c878", "masthead")
            p.words("STAFF", x + 128, y + 190, 40, "#c03020", "bold")
        elif i == 1:
            p.dot(x + 128, y + 120, 74, "#ffd23c", line="#26282e", wide=5)
            p.line([(x + 128, y + 120), (x + 128, y + 66)], "#26282e", 6)
            p.line([(x + 128, y + 120), (x + 160, y + 142)], "#26282e", 6)
            p.words("i was on time", x + 128, y + 224, 28, "#26282e", "round")
        elif i == 2:
            p.dot(x + 128, y + 110, 70, "#141218")
            p.dot(x + 128, y + 110, 26, NEON)
            p.words("SIDE THREE", x + 128, y + 218, 40, NEON, "round")
        else:
            p.words("MY AUNT\nWENT TO SEE\nTHUNDER AUNT", x + 128, y + 128, 44, CREAM, "bold", fit=220)
    picks = [("Dale's pick", "Loud, but it means well."), ("Ruth's pick", "I play this when nobody is in.\nI play this a lot."), ("Sal's pick", "Good for one side.\nThen there is the other side."),
             ("Nobody's pick", "It was here when we opened.")]
    for i, (a, b) in enumerate(picks): # Cards, 256 by 160.
        x, y = i * 256, 576
        p.box(x, y, 256, 160, "#f8f2dc")
        p.box(x, y, 256, 12, [PINK, TEAL, AMBER, "#3a3c44"][i])
        p.words(a, x + 128, y + 44, 38, "#7a1c3c", "hand")
        p.words(b, x + 128, y + 106, 27, "#25356b", "hand", fit=232)
    for i in range(4): # Price stars and rules.
        x = i * 256
        p.box(x, 736, 256, 144, ["#f0b040", "#d86c9c", "#1f8a86", "#4a2246"][i])
        p.words(["3 FOR THE\nPRICE OF 4", "SCRATCHED\nMEANS LOVED", "ASK ABOUT\nSILENCE", "NO MUSIC AFTER\nTHE MUSIC"][i], x + 128, 808, 40, ["#26282e", CREAM, CREAM, NEON][i], "bold", fit=230)
    for i in range(7): # Spines of cassettes, one strip 1024 by 144.
        pass
    r = random.Random(9)
    x = 0
    while x < 1024:
        w = r.choice([10, 11, 12, 13])
        c = r.choice([PLUM, TEAL, PINK, CORAL, "#26282e", "#f2e2cc", AMBER, "#1f4a7a", "#a83a30", "#58a070"])
        p.box(x, 880, w - 1.4, 144, c)
        p.box(x + 2, 892 + r.random() * 20, w - 5.4, 50 + r.random() * 40, CREAM if sum(rgb(c)) < 420 else "#26282e")
        x += w
    save(p.done(), "records_small")


# --- Electronics ---

def e_sale():
    p = Page(W, H, "#1f4a7a")
    p.poly(star(W / 2, 220, 168, 20, 0.84), AMBER)
    p.words("40 to 60\npercent\nsomething", W / 2, 216, 54, "#26282e", "bold", space=0)
    p.words("PLUG & SONS", W / 2, 44, 58, CREAM, "bold", fit=300)
    p.box(0, 410, W, 102, "#d04030")
    p.words("THE BIG OUTLET EVENT", W / 2, 440, 34, CREAM, "bold", fit=310)
    p.words("Everything must stay.", W / 2, 480, 24, CREAM, "serif_bold")
    return p.done(1)


def e_time():
    p = Page(W, H, "#f2e2cc")
    p.box(0, 0, W, 300, "#1f8a86")
    p.dot(W / 2, 160, 112, "#f8f4e8", line="#26282e", wide=8)
    for i in range(12):
        a = math.tau * i / 12
        p.line([(W / 2 + 86 * math.cos(a), 160 + 86 * math.sin(a)), (W / 2 + 100 * math.cos(a), 160 + 100 * math.sin(a))], "#26282e", 5)
    p.poly([(W / 2 - 60, 128), (W / 2 + 60, 128), (W / 2 + 46, 158), (W / 2 - 46, 158)], "#26282e")
    p.line([(W / 2 - 64, 118), (W / 2 + 64, 118)], "#26282e", 24)
    p.box(W / 2 - 40, 156, 80, 52, "#26282e", 8)
    for i in range(9):
        p.box(W / 2 - 27 + i % 3 * 20, 166 + i // 3 * 13, 13, 8, "#f8f4e8", 2)
    p.words("DO YOU HAVE\nTHE TIME?", W / 2, 350, 50, "#26282e", "bold", space=0)
    p.words("555-0116", W / 2, 424, 58, "#d04030", "bold")
    p.words("Day or night. It has never been wrong.\nIt has never been asked.", W / 2, 478, 17, "#26282e", "sign", fit=310)
    return p.done(1)


def e_tv():
    p = Page(W, H, "#26282e")
    for i, c in enumerate(("#d8d8d8", "#d8d040", "#40c8c8", "#40b850", "#c048b0", "#c83838", "#3848b8")):
        p.box(40 + i * 37.4, 120, 38, 190, c)
    p.box(28, 106, 285, 218, None, 16, "#8a6a48", 14)
    p.box(120, 330, 100, 12, "#8a6a48")
    p.words("NEARLY FLAT", W / 2, 56, 58, AMBER, "bold", fit=300)
    p.words("The Orbex 27 is only two feet deep.", W / 2, 376, 20, CREAM, "sign")
    p.words("ORBEX", W / 2, 432, 66, CREAM, "round")
    p.words("Look at it. It likes that.", W / 2, 484, 22, CORAL, "serif_bold")
    return p.done(1)


def e_cam():
    p = Page(W, H, "#6a3a62")
    p.box(0, 0, W, 236, CORAL)
    p.poly([(230, 236), (W, 150), (W, 330), (230, 280)], "#f8e8a0")
    p.box(70, 176, 160, 96, "#26282e", 10)
    p.box(96, 142, 96, 40, "#3a3c44", 6)
    p.box(222, 196, 30, 56, "#3a3c44", 4)
    p.box(44, 196, 34, 30, "#3a3c44", 4)
    p.dot(96, 200, 6, "#ff4040")
    p.box(110, 214, 88, 30, "#8a8c94", 3)
    p.words("Memoray 8", W / 2, 60, 54, PLUM, "script")
    p.words("REMEMBER IT\nSLIGHTLY LATER", W / 2, 370, 50, CREAM, "bold", space=0)
    p.words("The camcorder with a little delay.\nWe are told this is normal.", W / 2, 462, 21, CREAM, "sign", fit=300)
    return p.done(1)


def e_robot():
    p = Page(W, H, "#58c0d8")
    for i in range(6):
        p.dot(W / 2, 250, 220 - i * 26, ["#70d0e4", "#58c0d8"][i % 2])
    p.box(110, 130, 120, 84, "#e8e4da", 14)
    p.box(124, 146, 92, 40, "#26282e", 10)
    p.dot(150, 166, 10, "#ff6050")
    p.dot(190, 166, 10, "#ff6050")
    p.line([(170, 130), (170, 106)], "#8a8c94", 5)
    p.dot(170, 102, 8, AMBER)
    p.box(100, 222, 140, 116, "#e8e4da", 12)
    p.box(120, 240, 100, 40, "#d04030", 6)
    p.words("OK", 170, 261, 34, CREAM, "bold")
    for x in (82, 258):
        p.line([(x, 240), (x + (-14 if x < 170 else 14), 296)], "#8a8c94", 14)
    for x in (128, 212):
        p.box(x - 24, 338, 48, 34, "#3a3c44", 8)
    p.words("TUMBLER", W / 2, 52, 72, CREAM, "round", stroke=3, ink="#1f4a7a")
    p.words("HE MEANS WELL", W / 2, 416, 44, "#1f4a7a", "bold")
    p.words("Walks. Turns. Apologizes.\nBatteries know where to find him.", W / 2, 470, 21, "#1d1f24", "sign", fit=310)
    return p.done(1)


def e_sound():
    p = Page(W, H, PLUM)
    for i in range(8):
        p.arc(W / 2, 250, 60 + i * 24, 150, 210, [NEON, CYAN][i % 2], 5)
        p.arc(W / 2, 250, 60 + i * 24, -30, 30, [NEON, CYAN][i % 2], 5)
    p.arc(W / 2, 240, 76, 180, 360, "#f2e2cc", 13)
    for x in (94, 247):
        p.box(x - 19, 226, 38, 74, "#26282e", 15)
        p.box(x - 12, 234, 24, 58, "#d86c9c", 10)
    p.words("HEAR\nLESS", W / 2, 84, 74, CREAM, "bold", space=-8)
    p.words("Hush Mk II headphones", W / 2, 404, 30, AMBER, "sign")
    p.words("For the discerning ear,\nand the other one.", W / 2, 458, 26, CREAM, "serif_bold")
    return p.done(1)


# --- Photo shop ---

def f_hour():
    p = Page(W, H, AMBER)
    p.box(0, 330, W, 182, "#d04030")
    p.box(56, 116, 230, 160, "#26282e", 14)
    p.box(96, 92, 70, 32, "#26282e", 6)
    p.box(56, 156, 230, 26, "#d86c9c")
    p.dot(172, 196, 62, "#8a8c94")
    p.dot(172, 196, 52, "#26282e")
    p.dot(172, 196, 38, "#3a5a7a")
    p.dot(158, 180, 11, "#d8f0ff")
    p.box(232, 126, 38, 22, "#f8f4e0", 3)
    p.words("SAY WHEN", W / 2, 48, 64, "#d04030", "round", fit=300)
    p.words("ONE HOUR", W / 2, 376, 80, CREAM, "bold")
    p.words("USUALLY", W / 2, 432, 44, AMBER, "bold")
    p.words("Prints  -  Portraits  -  Passports", W / 2, 482, 21, CREAM, "sign")
    return p.done(1)


def f_mountain():
    p = Page(W, H)
    p.fade(0, 0, W, H, ["#20407a", "#f090a0", "#ffd8a0"])
    p.dot(230, 240, 40, "#fff4d8")
    r = random.Random(5)
    for k, (base, c, rough) in enumerate(((300, "#a070a0", 60), (350, "#70508a", 50), (400, "#40386a", 40))):
        pts, y = [(0, H)], base
        for i in range(29):
            y = base + math.sin(i * 0.6 + k * 2) * rough + r.uniform(-12, 12)
            pts.append((i * W / 28, y))
        p.poly(pts + [(W, H)], c)
    for i in range(26):
        x, h = i * 14 - 4, 40 + r.random() * 50
        p.poly([(x - 12, 512), (x, 500 - h), (x + 12, 512)], "#1a2040")
    p.box(12, 12, W - 24, H - 24, None, 0, "#f8f4e8", 10)
    p.words("ENLARGE\nANYTHING", W / 2, 76, 46, "#f8f4e8", "bold", space=0)
    p.words("Up to 20 x 30. After that, talk to us.", W / 2, 482, 18, "#f8f4e8", "sign", fit=280)
    return p.done(1)


def f_wave():
    p = Page(W, H, "#f2e2cc")
    p.box(28, 28, W - 56, 340, "#f0a080")
    p.dot(W / 2, 200, 96, "#d86c9c")
    for i in range(7):
        y = 230 + i * 20
        p.line(squiggle(28, y, W - 56, 9, 3 + i % 2), ["#1f8a86", "#2aa0a0", "#1f6a7a"][i % 3], 22)
    p.box(0, 0, 28, H, "#f2e2cc")
    p.box(W - 28, 0, 28, H, "#f2e2cc")
    p.box(0, 368, W, H - 368, "#f2e2cc")
    p.words("Where did you go?", W / 2, 410, 40, "#1f6a7a", "script", fit=290)
    p.words("Your film knows. Bring it in.", W / 2, 460, 23, "#4a2246", "sign")
    return p.done(1)


def f_pick():
    p = Page(W, H, TEAL)
    for i in range(3):
        q = Page(W, H, alpha=True)
        q.box(80, 110, 190, 230, ["#f0b040", "#eaa888", "#f8f4e8"][i], 4)
        if i == 2:
            q.box(98, 128, 154, 104, "#1d1f24")
            q.words("?", 175, 180, 90, "#f0b040", "bold")
            for k in range(3):
                q.box(98, 252 + k * 24, 154 - k * 30, 8, "#1f8a86")
        layer = q.im.rotate([14, 5, -6][i], center=(W, 480), resample=Image.BICUBIC)
        p.im.paste(layer, (0, 0), layer)
    p.words("YOUR PICTURES\nMISS YOU", W / 2, 56, 46, CREAM, "bold", space=0)
    p.words("Not sure if they are ready?", W / 2, 392, 26, CREAM, "sign")
    p.words("555-0133", W / 2, 438, 62, AMBER, "bold")
    p.words("Envelopes are kept until collected.", W / 2, 486, 19, CREAM, "sign")
    return p.done(1)


def f_portrait():
    p = Page(W, H, "#7a5a48")
    im = Image.fromarray((np.stack([np.interp(blur_noise(H * 2, W * 2, 60), [0, 1], [a, b]) for a, b in ((70, 150), (50, 110), (60, 100))], 2)).astype(np.uint8))
    p.im.paste(im, (0, 0))
    p.dot(W / 2, 210, 126, None, 158, "#d8b060", 11)
    p.dot(W / 2, 210, 118, "#3a2c34", 150)
    p.d.pieslice([(W / 2 - 86) * 2, 270 * 2, (W / 2 + 86) * 2, 460 * 2], 180, 360, fill=rgb("#8a9ac0"))
    p.box(W / 2 - 86, 340, 172, 24, "#3a2c34")
    p.dot(W / 2, 196, 50, "#e8c0a0", 62)
    p.d.pieslice([(W / 2 - 60) * 2, 118 * 2, (W / 2 + 60) * 2, 240 * 2], 180, 360, fill=rgb("#6a4028"))
    p.arc(W / 2, 206, 24, 20, 160, "#8a3a3a", 5)
    p.words("SIT STILL", W / 2, 424, 58, "#f0d898", "deco")
    p.words("Portraits while you wait, wait, wait", W / 2, 474, 20, "#f2e2cc", "serif_bold", fit=300)
    return p.done(1)


def f_red():
    p = Page(W, H, "#280808")
    def g(q):
        q.dot(W / 2, 150, 46, "#e02818")
    p.glow(g, 40, 2)
    p.box(W / 2 - 54, 92, 108, 20, "#1a1010", 4)
    p.words("DARK ROOM", W / 2, 266, 74, "#ff6048", "bold", fit=300)
    p.words("Knock.\nIf someone knocks back,\nwait your turn.", W / 2, 372, 32, "#ff9078", "sign", fit=300)
    p.words("EXPOSE   -   ROCK   -   FIX", W / 2, 478, 23, "#ff6048", "sign")
    return p.done(1)


def blur_noise(h, w, size, seed=2):
    g = np.random.default_rng(seed)
    im = Image.fromarray((g.random((h // size + 3, w // size + 3)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    a = np.asarray(im).astype(float)
    return (a - a.min()) / (a.max() - a.min() + 1e-9)


# --- Prints waiting to be collected, 256 by 192 ---

def snap(i):
    p = Page(256, 192)
    r = random.Random(i)
    if i == 0: # A thumb.
        p.fade(0, 0, 256, 192, ["#88b8d8", "#c8d8c8", "#5a8a50"])
        p.box(150, 70, 60, 70, "#d8c8a8")
        p.poly([(142, 74), (180, 40), (218, 74)], "#8a4a3a")
        p.dot(60, 170, 120, "#d88a70")
        p.dot(74, 128, 46, "#e8a890")
    elif i == 1: # A ceiling, with tiles and a light.
        p.box(0, 0, 256, 192, "#c8c4b4")
        for k in range(-3, 8):
            p.line([(k * 60, 0), (k * 60 - 90, 192)], "#98948a", 2)
        for k in range(5):
            p.line([(0, k * 50 + 8), (256, k * 50 - 10)], "#98948a", 2)
        p.poly([(100, 54), (158, 50), (140, 98), (80, 102)], "#fffef4")
    elif i == 2: # A flash in a mirror.
        p.box(0, 0, 256, 192, "#2a2430")
        p.box(60, 20, 136, 152, "#3c3444", 4, "#b08850", 6)
        p.glow(lambda q: q.dot(128, 92, 16, "#ffffff"), 22, 3)
    elif i == 3: # Nearly nothing.
        p.box(0, 0, 256, 192, "#0c0c10")
        p.box(174, 60, 34, 84, "#16161c")
        p.dot(200, 104, 2, "#3a3a34")
    elif i == 4: # Where a dog was.
        p.fade(0, 0, 256, 192, ["#a8c8e0", "#d8e0c8", "#68a050"])
        p.poly([(220, 100), (256, 92), (256, 150), (226, 140)], "#8a5a30")
        p.line([(224, 104), (204, 84)], "#8a5a30", 8)
        p.dot(110, 142, 9, "#d04030")
    elif i == 5: # A cake, candles, nobody.
        p.box(0, 0, 256, 192, "#241820")
        p.box(0, 130, 256, 62, "#5a3a30")
        p.box(76, 96, 104, 46, "#f2e2cc", 6)
        p.box(76, 112, 104, 8, PINK)
        for k in range(8):
            p.box(84 + k * 12, 74, 4, 22, [CYAN, NEON][k % 2])
        p.glow(lambda q: [q.dot(86 + k * 12, 68, 4, "#ffe090", 7) for k in range(8)], 12, 2)
    elif i == 6: # An escalator, going away.
        p.box(0, 0, 256, 192, "#5a3454")
        for k in range(12):
            p.box(70 + k * 9, 170 - k * 13, 90 - k * 3, 12, ["#8a8c94", "#6a6c74"][k % 2])
        p.line([(60, 160), (166, 6)], DARK, 8)
        p.line([(166, 178), (216, 10)], DARK, 8)
    elif i == 7: # Seventeen of the same goose.
        p.fade(0, 0, 256, 192, ["#c8d8d8", "#7aa8a8"])
        for k in range(17):
            x, y = 20 + (k * 53) % 220, 40 + (k * 31) % 130
            p.dot(x, y, 13, "#f4f0e8", 8)
            p.line([(x + 10, y - 3), (x + 14, y - 17)], "#26282e", 4)
            p.dot(x + 17, y - 18, 4, "#26282e", 3)
    elif i == 8: # The back of a head in a theater.
        p.box(0, 0, 256, 192, "#1a1420")
        p.box(40, 20, 176, 92, "#c8d0d8")
        for k in range(9):
            p.dot(16 + k * 30, 176, 22, "#5a1c28", 20)
        p.dot(136, 148, 22, "#0e0a10", 27)
    elif i == 9: # A door at the end of a corridor.
        p.box(0, 0, 256, 192, "#c0b498")
        p.poly([(0, 0), (256, 0), (150, 70), (106, 70)], "#e0d8c4")
        p.poly([(0, 192), (256, 192), (150, 124), (106, 124)], "#7a3a48")
        p.box(106, 70, 44, 54, "#a89878")
        p.box(117, 82, 22, 42, "#3a2820")
        p.dot(135, 104, 1.6, "#e8c060")
    elif i == 10: # The street, from very high up.
        p.box(0, 0, 256, 192, "#30343c")
        for a in range(6):
            for b in range(5):
                p.box(a * 46 + 6, b * 42 + 5, 34, 30, r.choice(["#4a4e58", "#5a5650", "#3e4650"]))
                for k in range(5):
                    p.box(a * 46 + 9 + r.random() * 26, b * 42 + 8 + r.random() * 22, 2, 2, "#ffd890")
        for k in range(24):
            p.box(r.choice([1, 47, 93, 139, 185, 231]) + r.random() * 3, r.random() * 192, 2, 4, r.choice(["#ff6050", "#fff0c0"]))
    else: # A chair facing a wall.
        p.fade(0, 0, 256, 192, ["#8aa090", "#a8b8a0"])
        p.box(0, 134, 256, 58, "#6a4a38")
        p.box(104, 60, 48, 50, None, 4, "#3a2418", 6)
        p.box(100, 108, 56, 8, "#3a2418")
        for x in (102, 150):
            p.box(x, 112, 5, 46, "#3a2418")
        p.poly([(107, 158), (152, 158), (196, 176), (130, 176)], "#4a3226")
    im = p.im.resize((256, 192), Image.LANCZOS)
    if i in (4, 7): # Taken from something moving.
        a = np.asarray(im).astype(float)
        im = Image.fromarray((sum(np.roll(a, k, 1) for k in range(-4, 5)) / 9).astype(np.uint8))
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(0.8))).astype(float)
    a += np.random.default_rng(i).normal(0, 5, a.shape)
    y, x = np.mgrid[-1:1:192j, -1:1:256j]
    a = (a * (1.08 - 0.3 * (x ** 2 + y ** 2))[..., None] * [1.06, 1.0, 0.86] + [14, 9, 4]).clip(0, 255)
    return Image.fromarray(a.astype(np.uint8))


def prints():
    im = Image.new("RGB", (1024, 576))
    for i in range(12):
        im.paste(snap(i), (i % 4 * 256, i // 4 * 192))
    save(im, "prints")


# --- Backdrops, 512 by 512 each ---

def lasers():
    p = Page(512, 512)
    p.fade(0, 0, 512, 512, ["#10081c", "#2a1048", "#401860"])
    def g(q):
        for i in range(-10, 22):
            q.line([(i * 44, 0), (i * 44 - 180, 512)], ["#ff50b0", "#50e0ff"][i % 2], 1.8)
            q.line([(i * 44 - 180, 0), (i * 44, 512)], ["#7a50ff", "#ff50b0"][i % 2], 1.4)
    p.glow(g, 6, 2)
    return p.done()


def forest():
    p = Page(512, 512)
    p.fade(0, 0, 512, 512, ["#f8d890", "#e0a050", "#8a5a30"])
    r = random.Random(8)
    for layer in range(4):
        for i in range(9):
            x = r.random() * 512
            w = 5 + layer * 6
            c = ["#c08850", "#9a6438", "#6a4026", "#3a2418"][layer]
            p.poly([(x - w, 512), (x - w * 0.6, 0), (x + w * 0.6, 0), (x + w, 512)], c)
        for i in range(260):
            x, y = r.random() * 512, r.random() ** 1.4 * 330
            p.dot(x, y, 5 + layer * 3, r.choice(["#e08030", "#d05028", "#f0b040", "#c04020", "#e8a038"]), 4 + layer * 2)
    p.poly([(190, 512), (244, 330), (268, 330), (380, 512)], "#d8a868")
    for i in range(240):
        p.dot(r.random() * 512, 400 + r.random() * 112, 6, r.choice(["#c05028", "#e09038", "#a03c20", "#d8a040"]), 3)
    im = p.done()
    return im.filter(ImageFilter.GaussianBlur(1.6))


def mottled():
    n = 0.6 * blur_noise(512, 512, 90, 3) + 0.3 * blur_noise(512, 512, 40, 4) + 0.1 * blur_noise(512, 512, 16, 5)
    y, x = np.mgrid[-1:1:512j, -1:1:512j]
    n = n * 0.6 + 0.55 * np.exp(-(x ** 2 + (y + 0.1) ** 2) * 1.6)
    return Image.fromarray(np.stack([np.interp(n, [0, 1], [a, b]) for a, b in ((22, 150), (34, 168), (62, 200))], 2).astype(np.uint8))


def memphis():
    p = Page(512, 512, "#f2d8c4")
    r = random.Random(12)
    for i in range(46):
        x, y, c = r.random() * 512, r.random() * 512, r.choice([TEAL, PINK, AMBER, PLUM, "#58c0d8", "#e8604a"])
        k = i % 5
        if k == 0:
            p.line(squiggle(x - 40, y, 80, 9, 3), c, 7)
        elif k == 1:
            p.poly(star(x, y, 26, 3, 0.5, r.random() * 360), c)
        elif k == 2:
            p.dot(x, y, 20, None, line=c, wide=7)
        elif k == 3:
            for a in range(3):
                for b in range(3):
                    p.dot(x + a * 13, y + b * 13, 3.4, c)
        else:
            p.box(x, y, 40, 14, c, 7)
    return p.done()


def backdrops():
    im = Image.new("RGB", (1024, 1024))
    for i, make in enumerate((mottled, lasers, forest, memphis)):
        im.paste(make().convert("RGB"), (i % 2 * 512, i // 2 * 512))
    save(im, "backdrops")


# --- Gino, cut out of cardboard ---

def standee():
    p = Page(512, 1024, alpha=True)
    white, suit, shade, skin, hair = "#f8f4ec", "#f4eee0", "#d8ccb8", "#d89a70", "#2a1a14"
    def body(q, grow, only=None):
        def c(x):
            return only or x
        def poly(pts, col):
            q.poly(pts, c(col))
            if grow:
                q.line(pts + [pts[0]], c(col), grow * 2)
        poly([(150, 560), (240, 560), (232, 960), (150, 960)], suit)
        poly([(262, 560), (356, 560), (366, 960), (282, 960)], suit)
        poly([(196, 600), (214, 600), (206, 960), (192, 960)], shade)
        poly([(140, 950), (236, 950), (240, 996), (110, 996)], "#7a1c3c")
        poly([(280, 950), (372, 950), (404, 996), (276, 996)], "#7a1c3c")
        poly([(150, 262), (362, 262), (382, 330), (362, 600), (146, 600), (130, 330)], suit)
        poly([(226, 262), (290, 262), (264, 430)], "#c8346c")
        poly([(150, 262), (226, 262), (258, 440), (210, 380)], shade)
        poly([(362, 262), (290, 262), (264, 440), (310, 380)], shade)
        poly([(138, 270), (176, 290), (136, 470), (212, 560), (184, 596), (84, 480)], suit)
        poly([(350, 268), (392, 300), (456, 180), (420, 150), (372, 236)], suit)
        poly([(424, 152), (454, 178), (440, 118), (400, 112), (396, 140)], skin)
        q.dot(196, 580, 24 + grow, c(skin))
        poly([(236, 210), (284, 210), (292, 280), (260, 316), (228, 280)], skin)
        q.dot(260, 150, 66 + grow, c(skin), 82 + grow)
        q.d.pieslice([(186 - grow) * 2, (44 - grow) * 2, (334 + grow) * 2, (190 + grow) * 2], 170, 372, fill=rgb(c(hair)))
        q.dot(214, 92, 34 + grow, c(hair))
        q.dot(296, 86, 38 + grow, c(hair))
        poly([(412, 92), (352, 96), (330, 172), (352, 196), (376, 180), (384, 130), (420, 124)], "#c8346c")
    body(p, 13, white)
    body(p, 0)
    p.poly([(200, 134), (256, 134), (250, 162), (208, 162)], "#1d1f24")
    p.poly([(264, 134), (320, 134), (312, 162), (270, 162)], "#1d1f24")
    p.line([(200, 136), (320, 136)], "#1d1f24", 5)
    p.poly([(208, 138), (222, 138), (214, 154)], "#6a7080")
    p.poly([(272, 138), (286, 138), (278, 154)], "#6a7080")
    p.line([(228, 188), (260, 180), (292, 188)], hairc := "#2a1a14", 9)
    p.arc(260, 190, 22, 25, 155, "#a03a3a", 5)
    p.line([(236, 300), (258, 340), (284, 300)], "#f0c040", 5)
    p.dot(259, 346, 9, "#f0c040")
    for y in (470, 520):
        p.dot(262, y, 6, "#b8a488")
    p.line(squiggle(352, 200, 1, 0, 1, 2), "#1d1f24", 1)
    cord = [(352 + 12 * math.sin(i * 0.9) + i * 0.4, 196 + i * 4.4) for i in range(90)]
    p.line(cord, "#1d1f24", 4)
    p.box(96, 846, 330, 96, "#ffe040", 10, "#f8f4ec", 6)
    p.words("Gino says PRONTO", 261, 893, 50, "#a01860", "bold", fit=300)
    im = p.im.resize((512, 1024), Image.LANCZOS)
    im.save(OUT / "gino.webp", quality=86, method=6)


def checker():
    im = Image.new("RGB", (512, 512))
    a = np.zeros((512, 512, 3))
    n = blur_noise(512, 512, 14, 6)
    for i in range(2):
        for j in range(2):
            c = np.array(rgb("#38223c" if (i + j) % 2 else "#b88a98"))
            a[i * 256:i * 256 + 256, j * 256:j * 256 + 256] = c
    a *= (0.94 + 0.1 * n)[..., None]
    for k in (0, 255, 256, 511):
        a[k] *= 0.8
        a[:, k] *= 0.8
    save(Image.fromarray(a.clip(0, 255).astype(np.uint8)), "checker", 80)
    p = Page(512, 512, "#ead6bc") # Cream tiles with a small red one at each corner.
    for x in (0, 256, 512):
        p.line([(x, 0), (x, 512)], "#b89a80", 3)
        p.line([(0, x), (512, x)], "#b89a80", 3)
    for i, (x, y) in enumerate(((0, 0), (0, 256), (0, 512), (256, 0), (256, 256), (256, 512), (512, 0), (512, 256), (512, 512))):
        p.poly([(x - 52, y), (x, y - 52), (x + 52, y), (x, y + 52)], "#b89a80")
        p.poly([(x - 48, y), (x, y - 48), (x + 48, y), (x, y + 48)], "#b03a34" if (x + y) % 512 == 0 else "#4a2246")
    a = np.asarray(p.im.resize((512, 512), Image.LANCZOS)).astype(float) * (0.95 + 0.08 * n)[..., None]
    save(Image.fromarray(a.clip(0, 255).astype(np.uint8)), "photo_floor", 80)


def main():
    sheet([r_kath, r_toll, r_aunt, r_mezz, r_alarm, r_line], "records_posters")
    records_small()
    sheet([e_sale, e_time, e_tv, e_cam, e_robot, e_sound], "plug_posters")
    sheet([f_hour, f_mountain, f_wave, f_pick, f_portrait, f_red], "photo_posters")
    prints()
    backdrops()
    standee()
    checker()


if __name__ == "__main__":
    main()
