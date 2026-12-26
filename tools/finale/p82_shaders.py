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
	float laid = smoothstep(0.30, 0.52, wide + 0.10) * smoothstep(0.80, 0.93, n.y) * slabs; // At most. On Low nothing is worked out where none show.
	if (slabs > 0.0 && (finale_detail >= 0.25 || laid + fwidth(laid) > 0.0)) {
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
		color = mix(color, vec3(dot(color, vec3(0.34, 0.45, 0.21))) * vec3(1.02, 1.0, 0.965), 0.55 * worn_ * (1.0 - second));
		vec3 kind_ = own > 0.80 ? vec3(0.50, 0.55, 0.60) : own > 0.66 ? vec3(0.92, 0.76, 0.68) : mix(vec3(0.86, 0.86, 0.87), vec3(1.16, 1.13, 1.07), own / 0.66);
		color *= mix(vec3(1.0), kind_, worn_ * (1.0 - second));
		color *= 1.0 - 0.16 * brink * (1.0 - second);
		float grown = gap * (1.0 - second);
		if (finale_detail >= 0.25 || grown + fwidth(grown) > 0.0) {
			vec3 moss = three(second_color, place / second_meters, w) * second_tint.rgb * 0.55;
			color = mix(color, mix(color * 0.42, moss, smoothstep(0.35, 0.65, fract(own * 5.3 + wide))), grown);
		}
		bent = normalize(bent - vec3((in_.x > 0.5 ? -1.0 : 1.0) * step(off.x, off.y), 0.0, (in_.y > 0.5 ? -1.0 : 1.0) * step(off.y, off.x)) * brink * 0.18);
	}
"""

SHADE = """
uniform vec4 standing[24]; // What stands on the ground: x, z, how high and how wide. Less than 0 is a plain post.
uniform int standing_count = 0;
uniform vec4 trees[8]; // The cypresses, in the same way.
uniform int trees_count = 0;

// The shadow of a figure or a post on level ground, and in `foot` the dark close round it.
float shade_of(vec2 r, float low, float high, float wide, vec2 way, float long_, inout float foot) {
	float h = dot(r, way) / long_ + low;
	float d = abs(r.x * way.y - r.y * way.x);
	float w = abs(wide);
	float soft = 0.012 + 0.030 * max(h, 0.0);
	float off = length(r);
	if (off > w * 2.0 && (h < -0.1 || h > high + soft || d > max(w, high * 0.058) + soft)) { // Most are too far away to matter.
		return 1.0;
	}
	foot *= 1.0 - 0.45 * smoothstep(w * 2.0, w * 0.6, off);
	float t = clamp(h / high, 0.0, 1.0);
	float body = w;
	if (wide > 0.0) {
		float head = (h - high * 0.925) / (high * 0.075);
		body = max(w * mix(1.0, 0.62, t) * step(t, 0.84) * smoothstep(0.845, 0.79, t), high * 0.058 * sqrt(max(1.0 - head * head, 0.0)));
	}
	return 1.0 - smoothstep(soft, -soft, d - body) * smoothstep(-0.1, 0.05, h) * smoothstep(soft, -soft, h - high);
}

float p82_shade(vec3 p, inout float foot) {
	vec2 run = -smoke_sun.xz / smoke_sun.y;
	float long_ = length(run);
	vec2 way = run / long_;
	float seen_ = 1.0;
	// The row, whose places are worked out as in P82People.
	float first = floor((p.z - 0.55 + 5.6) / 0.64);
	for (int i = 0; i < 5; i++) {
		float n = first + float(i);
		float z = -5.6 + n * 0.64;
		if (n >= 0.0 && z < 13.7) {
			seen_ = min(seen_, shade_of(p.xz - vec2(-0.7 + 0.95 * sin(z * 0.27 + 0.4), z), p.y, 1.72, 0.33, way, long_, foot));
		}
	}
	vec2 arm = p.xz - run * 1.40;
	if (arm.y > -5.6 && arm.y < 13.4) {
		seen_ = min(seen_, smoothstep(0.02, 0.10, abs(arm.x + 0.12 + 0.7 - 0.95 * sin(arm.y * 0.27 + 0.4))));
	}
	for (int i = 0; i < standing_count; i++) {
		seen_ = min(seen_, shade_of(p.xz - standing[i].xy, p.y, standing[i].z, standing[i].w, way, long_, foot));
	}
	// The beam over the bell.
	vec2 beam = abs(p.xz - run * 2.5 - vec2(3.75, 8.4)) - vec2(0.05, 0.92);
	seen_ = min(seen_, smoothstep(-0.10, 0.10, max(beam.x, beam.y) - 0.12));
	for (int i = 0; i < trees_count; i++) {
		vec2 r = p.xz - trees[i].xy;
		float h = dot(r, way) / long_;
		float t = clamp(h / trees[i].z, 0.0, 1.0);
		float d = abs(r.x * way.y - r.y * way.x);
		if (length(r) > 1.2 && (h < 0.0 || h > trees[i].z || d > trees[i].w * 1.46 + 0.03 + 0.030 * h)) {
			continue;
		}
		float leaf = 0.16 * sin(h * 7.0 + trees[i].x * 9.0) + 0.10 * sin(h * 17.0 + d * 9.0);
		float body = trees[i].w * (0.25 + 0.9 * pow(max(sin(pow(abs(t), 0.62) * 3.14159), 0.0), 0.7)) * (1.0 + leaf);
		float soft = 0.03 + 0.030 * max(h, 0.0);
		seen_ = min(seen_, 1.0 - 0.93 * smoothstep(soft, -soft, d - body) * smoothstep(0.0, 0.2, h) * smoothstep(0.0, -0.3, h - trees[i].z));
		foot *= 1.0 - 0.4 * smoothstep(1.2, 0.2, length(r));
	}
	return seen_;
}
"""

for name, (source, where, color, normal) in OF.items():
    text = source.read_text()
    text = re.sub(r'#include "(res://game/finale/)?finale_light.gdshaderinc"', '#include "res://game/finale/finale_light.gdshaderinc"\n#include "p82_smoke.gdshaderinc"', text)
    text = text.replace('#include "figure_carving', '#include "res://game/finale/figure_carving')
    if name == "p82_marble":
        seam = "\tvec2 reaches = max(COLOR.gb, seen);\n"
        assert seam in text
        text = text.replace(seam, SLABS.lstrip("\n") + seam, 1).replace("varying vec3 place;", "uniform float slabs = 0.0; // Flagstones on level ground.\n\nvarying vec3 place;", 1)
        lit = "	vec3 light = finale_light(place, bent, COLOR.r, reaches, 0.12);\n"
        assert lit in text
        text = text.replace(lit, "	float near_foot = 1.0;\n	if (slabs > 0.0 && COLOR.g > 0.01) {\n		reaches.x *= p82_shade(place - smoke_base, near_foot);\n	}\n"
                            + lit.replace("COLOR.r", "COLOR.r * near_foot"), 1).replace("void vertex()", SHADE + "\nvoid vertex()", 1)
    head, body = text.rstrip().rsplit("}", 1)
    assert "p82_smoke" in head and not body.strip()
    start = "void fragment() {\n"
    assert start in head
    head, body = head.split(start)
    # The smoke comes first: what it hides needs no stone on Low.
    head += start + f"""	vec4 smoke = vec4(0.0, 0.0, 0.0, 1.0);
	if (smoke_thick > 0.001) {{
		smoke = smoke_between(CAMERA_POSITION_WORLD, {where}, smoke_grain(FRAGCOORD.xy));
	}}
	if (finale_detail < 0.25 && smoke.a + fwidth(smoke.a) < 0.006) {{
		ALBEDO = vec3(0.0);
		SPECULAR = 0.0;
		ROUGHNESS = 1.0;
		EMISSION = smoke.rgb;
	}} else {{
""" + "".join("\t" + line + "\n" if line else "\n" for line in body.rstrip("\n").split("\n")) + f"""		EMISSION *= smoke_shade({where});
		if (smoke_thick > 0.001) {{
			EMISSION += {color} * smoke_lit({where}, {normal}, CAMERA_POSITION_WORLD) * COLOR.r;
			ALBEDO *= smoke.a;
			SPECULAR *= smoke.a;
			EMISSION = EMISSION * smoke.a + smoke.rgb;
		}}
	}}
	FOG = smoke_haze(distance(CAMERA_POSITION_WORLD, {where}), smoke.a);
}}
"""
    first, rest = head.split("\n", 1)
    (HERE / f"{name}.gdshader").write_text(f"{first}\n// Made by tools/finale/p82_shaders.py from {source.name}. Don't edit it.\n{rest}")
