#!/usr/bin/env python3
"""The stone of level 82 with its smoke in it: copies of the finale's shared shaders that work out the smoke
themselves, so that nothing has to be drawn a second time. Run it after a change to either of the two:

    python3 tools/finale/p82_shaders.py
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HERE = ROOT / "game/props/finale/purgatorio"
OF = {"p82_marble": (HERE / "purgatorio_marble.gdshader", "place", "color", "bent"), "p82_stone": (ROOT / "game/finale/figure_stone.gdshader", "at", "ALBEDO", "normal")}

for name, (source, where, color, normal) in OF.items():
    text = source.read_text()
    text = text.replace('#include "finale_light.gdshaderinc"', '#include "res://game/finale/finale_light.gdshaderinc"\n#include "p82_smoke.gdshaderinc"')
    head, body = text.rstrip().rsplit("}", 1)
    assert "p82_smoke" in head and not body.strip()
    head += f"""	float clear_ = 1.0;
	EMISSION *= smoke_shade({where});
	if (smoke_thick > 0.001) {{
		vec4 smoke = smoke_between(CAMERA_POSITION_WORLD, {where}, smoke_grain(FRAGCOORD.xy));
		EMISSION += {color} * smoke_lit({where}, {normal}, CAMERA_POSITION_WORLD) * COLOR.r;
		float kept = smoke.a;
		clear_ = smoke.a;
		ALBEDO *= smoke.a;
		SPECULAR *= smoke.a;
		EMISSION = EMISSION * kept + smoke.rgb;
	}}
	FOG = smoke_haze(distance(CAMERA_POSITION_WORLD, {where}), clear_);
}}
"""
    first, rest = head.split("\n", 1)
    (HERE / f"{name}.gdshader").write_text(f"{first}\n// Made by tools/finale/p82_shaders.py from {source.name}. Don't edit it.\n{rest}")
