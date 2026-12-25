"""92, Jupiter: a book as large as a field, and the birds of light over it."""
from finale_kit import *

N = 92
SHADERS = "res://game/props/finale/paradiso/"
METAL = {"rock": "hotel_marble_white", "solid": False}


def build():
    ground = look(N, [{"model": "p92_page", "rock": "hotel_marble_white", "second": "moby_plaster", "shader": SHADERS + "p92_page.gdshader"},
                      {"model": "p92_gold", "tint": "#f0a63c", "shader": SHADERS + "p92_gold.gdshader", **METAL},
                      {"model": "p92_silver", "tint": "#dfe6f2", "shader": SHADERS + "p92_gold.gdshader", **METAL}],
                  above=("#a9bcf2", 0.60), below=("#2f469c", 0.40),
                  key_a={"sun": True, "at": [0.78, 0.60, 0.24], "color": "#fff1d8", "energy": 1.65}, key_b={"at": [0, 52, -92], "reach": 260, "color": "#ffe6b8", "energy": 0.35},
                  fog={"color": "#c4d0ea", "density": 0.0011, "energy": 0.8}, air="#aebcdc", glow=0.55)
    looks(N, ("start", (0, 45.6), 0, 4, 10.7), ("high", (0, 45.6), 14, -8, 10.7), ("pool", (0, 21.5), 0, 9), ("west", (4, 10), 90, 8), ("east", (4, 6), -80, 4), ("back", (0, -4), 180, 6),
          ("eye", (-20, 21), 38, -22), ("round", (32, 13), -42, -26), ("letters", (-6, 0), 20, -12), ("top", (0, -43.4), 180, -12, 18.1), ("gutter", (-40, 24), 10, 2, -2.0), ("snail", (14.5, 23.5), -22, -16, 2.4),
          *[(name, at[::2], yaw, pitch, at[1], {"station": "Generated/Props/Act/Station", "call": ["hold", t, word, at, yaw, pitch]}) for name, t, word, at, yaw, pitch in (
              ("act_page", 0.7, "Justice", (2.5, 17, 26), 0, -40), ("act_word", 10.0, "Justice", (0, 1.7, 21), 0, 21), ("act_turn", 13.2, "Justice", (0, 1.7, 21), 0, 21), ("act_letter", 16.8, "Justice", (0, 1.7, 21), 0, 21),
              ("act_open", 20.4, "Justice", (0, 1.7, 21), 0, 21), ("act_eagle", 25.0, "Justice", (0, 1.7, 21), 0, 21), ("act_lower", 29.0, "Justice", (0, 1.7, 21), 0, 18))],
          ("act_write", (2.5, 26), 0, -40, 17, {"station": "Generated/Props/Act/Station", "call": ["hold_writing", "Mercy"]}),
          ("rest", (0, 45.6), 0, 0, 10.7, {"station": "Generated/Props/Act/Station", "call": ["hold_idle", 77.5, [0, 10.7, 45.6], 0, 0]}),
          ("done", (0, 45.6), 0, 6, 10.7, {"done": True}), ("done_way", (1, 8), -2, 14, None, {"done": True}), ("done_on", (3.8, -22), 0, 14, 9.9, {"done": True}), ("done_top", (0.5, -40), 180, -14, 17.6, {"done": True}))
    level(N, 60, [], [], [ground, gate(N, -1, (0, 47.6), 180, 9.0), gate(N, 1, (0, -45.6), 0, 16.35), P("book", "p92_book", 0, 0), P("act", "p92_speech", 0, 0), P("margins", "p92_margins", 0, 0), P("snail", "p92_snail", 18, 18.6, 0, 0.02),
                         P("canto_18", "finale_canto", 3.7, 44.9, 300, 8.92, part="paradiso", canto=18), P("canto_19", "finale_canto", -9.5, 20.5, 62, part="paradiso", canto=19), P("canto_20", "finale_canto", -30.2, 20.6, 60, -0.1, part="paradiso", canto=20)], [],
          kinds={id: {"script": f"res://game/props/finale/paradiso/{id}.gd", "boxes": []} for id in ("p92_book", "p92_speech", "p92_margins", "p92_snail")})
