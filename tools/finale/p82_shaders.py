#!/usr/bin/env python3
"""The stone of level 82 with its smoke in it: copies of the finale's shared shaders that work out the smoke
themselves, so that nothing has to be drawn a second time. Run it after a change to either of the two:

    python3 tools/finale/p82_shaders.py
"""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HERE = ROOT / "game/props/finale/purgatorio"
OF = {"p82_marble": (HERE / "purgatorio_marble.gdshader", "place", "color", "bent"), "p82_stone": (ROOT / "game/finale/figure_stone.gdshader", "at", "ALBEDO", "normal")}

SLABS = """
	if (slabs > 0.0) {
		// Old flagstones, laid in rows, with grass in the joints and bare rock where they are worn away.
		vec2 g = place.xz - smoke_base.xz + 0.05 * vec2(sin(place.z * 1.7), sin(place.x * 2.1));
		float row = floor(g.x / 1.25);
		float shift = fract(sin(row * 41.7) * 913.3);
		float long_ = mix(1.35, 2.2, fract(shift * 7.7));
		float number = floor(g.y / long_ + shift);
		vec2 in_ = vec2(g.x / 1.25 - row, g.y / long_ + shift - number);
		vec2 off = min(in_, 1.0 - in_) * vec2(1.25, long_);
		float own = fract(sin(row * 12.9 + number * 78.2) * 43758.5);
		float worn_ = smoothstep(0.30, 0.52, wide + 0.10 * own) * smoothstep(0.80, 0.93, n.y) * slabs;
		float gap = smoothstep(0.075, 0.018, min(off.x, off.y) + (near.g - 0.6) * 0.09) * worn_;
		float brink = smoothstep(0.16, 0.05, min(off.x, off.y)) * worn_;
		color *= mix(vec3(1.0), mix(vec3(0.80, 0.76, 0.74), vec3(1.10, 1.05, 0.96), own), worn_ * (1.0 - second) * 0.8);
		color *= 1.0 - 0.16 * brink * (1.0 - second);
		vec3 moss = three(second_color, place / second_meters, w) * second_tint.rgb * 0.55;
		color = mix(color, mix(color * 0.42, moss, smoothstep(0.35, 0.65, fract(own * 5.3 + wide))), gap * (1.0 - second));
		bent = normalize(bent - vec3((in_.x > 0.5 ? -1.0 : 1.0) * step(off.x, off.y), 0.0, (in_.y > 0.5 ? -1.0 : 1.0) * step(off.y, off.x)) * brink * 0.18);
	}
"""

for name, (source, where, color, normal) in OF.items():
    text = source.read_text()
    text = re.sub(r'#include "(res://game/finale/)?finale_light.gdshaderinc"', '#include "res://game/finale/finale_light.gdshaderinc"\n#include "p82_smoke.gdshaderinc"', text)
    if name == "p82_marble":
        seam = "second_tint.rgb, second);\n"
        assert seam in text
        text = text.replace(seam, seam + SLABS.lstrip("\n"), 1).replace("varying vec3 place;", "uniform float slabs = 0.0; // Flagstones on level ground.\n\nvarying vec3 place;", 1)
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
