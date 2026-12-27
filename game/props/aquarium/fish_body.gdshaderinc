// How the animals move and what is painted on them. Shared by the underwater
// shader and the dry one. FishShapes.LOOKS sets all of these.
// Positions are in body lengths: x to the side, y up, z from 0 at the nose to 1.

uniform float size = 1.0; // Meters from nose to tail.
uniform int swim = 0; // Which body plan: fish, ray, turtle, sunfish, eel, crab.
uniform int skin_pattern = 0;
uniform vec3 skin_back : source_color = vec3(0.3);
uniform vec3 skin_side : source_color = vec3(0.5);
uniform vec3 skin_belly : source_color = vec3(0.8);
uniform vec3 skin_fins : source_color = vec3(0.4);
uniform vec3 skin_accent : source_color = vec3(0.1);
uniform vec3 skin_iris : source_color = vec3(0.7, 0.7, 0.5);
uniform vec3 skin_glow_color : source_color = vec3(0.0);
uniform float skin_always = 0.0; // Shines by itself even when the tank is lit.
uniform float skin_sheen = 0.0;
uniform float skin_scales = 0.0; // Rows of scales for each body length.
uniform float skin_deep = 0.1; // Half the height of the body.
uniform vec2 skin_wave = vec2(0.08, 5.0); // How far the tail swings, and how many bends.
uniform vec3 skin_eye = vec3(0.0);
uniform vec4 skin_mouth = vec4(0.0);
uniform vec3 skin_gill = vec3(0.0);
uniform float pale = 0.0; // Some lose their color at night.

const int BODY = 0;
const int TAIL = 1;
const int DORSAL = 2;
const int ANAL = 3;
const int PECTORAL = 4;
const int PELVIC = 5;
const int EYE = 6;
const int TOOTH = 7;
const int JAW = 8;
const int SKIN = 9;

// `pose` is where in the stroke, how hard, how far the body bends to a side,
// and a number of its own from 0 to 1.
void swim_pose(inout vec3 p, inout vec3 n, vec4 pose, vec2 kind) {
	int part = int(kind.x + 0.5);
	float loose = kind.y;
	float phase = pose.x;
	float beat = pose.y;
	float t = p.z;
	float slope = 0.0;
	if (swim == 0 || swim == 4) {
		float amount = skin_wave.x * beat;
		float rise = swim == 4 ? 0.25 + 0.75 * t : 0.06 + 0.94 * t * t;
		float steep = swim == 4 ? 0.75 : 1.88 * t;
		float angle = phase - skin_wave.y * t;
		float x = amount * rise * sin(angle);
		slope = amount * (steep * sin(angle) - skin_wave.y * rise * cos(angle));
		if (swim == 4) {
			// Never quite straight.
			float loosen = smoothstep(0.08, 0.4, t);
			x += 0.055 * loosen * sin(t * 8.0 + pose.w * 6.0);
			slope += 0.055 * loosen * 8.0 * cos(t * 8.0 + pose.w * 6.0);
			if (part == JAW) {
				float open = 0.16 + 0.12 * sin(TIME * 1.5 + pose.w * 20.0);
				p.y -= max(0.13 - t, 0.0) * open * 1.6;
			}
		}
		float past = max(t - 0.3, 0.0);
		x += pose.z * past * past;
		slope += pose.z * 2.0 * past;
		if (part == PECTORAL) {
			float fan = loose * sin(phase * 1.0 + 1.0 + t) * 0.03;
			p.y += fan;
			p.x += sign(p.x) * loose * 0.02 * cos(phase + t);
		}
		p.z -= p.x * slope;
		p.x += x;
		n = normalize(vec3(n.x, n.y, n.z - n.x * slope) + vec3(n.z * slope, 0.0, 0.0));
	} else if (swim == 1) {
		float out_ = abs(p.x) * 2.0;
		float angle = phase - skin_wave.y * out_ * 0.45 - t * 1.6;
		float lift = pow(out_, 1.7);
		if (part == TAIL) {
			p.y += max(t - 0.62, 0.0) * 0.06 * sin(phase - t * 3.0);
			p.x += max(t - 0.62, 0.0) * (0.05 * sin(phase * 1.0 - t * 4.0) + pose.z * 0.4);
		} else {
			float amount = skin_wave.x * beat;
			p.y += lift * (amount * sin(angle) + 0.045);
			p.z += lift * 0.05 * beat * cos(angle);
			p.x *= 1.0 - 0.05 * beat * lift * abs(sin(angle));
			float tilt = 1.7 * pow(out_, 0.7) * 2.0 * (amount * sin(angle) + 0.045);
			n = normalize(n - vec3(sign(p.x) * n.y * tilt, 0.0, n.y * lift * amount * 1.6 * -cos(angle)));
			p.y += 0.012 * beat * sin(phase + 2.6);
		}
	} else if (swim == 2) {
		if (part == PECTORAL) {
			// A slow wingbeat, with the front edge turning down on the way down.
			float reach = pow(loose, 1.25);
			float up = sin(phase - loose * 0.7);
			p.y += reach * (skin_wave.x * (0.25 + beat) * up - 0.02);
			p.z += reach * 0.07 * beat * cos(phase - loose * 0.5);
			p.y += (t - 0.36 - loose * 0.1) * loose * 0.8 * beat * cos(phase - 0.4);
			p.x -= sign(p.x) * reach * 0.06 * abs(up) * beat;
			n = normalize(n - vec3(sign(p.x) * n.y * 0.9 * beat * up * loose, 0.0, 0.0));
		} else if (part == PELVIC) {
			p.y += loose * 0.035 * sin(phase + 1.5) * (0.3 + beat);
			p.x += loose * 0.05 * pose.z;
		} else if ((part == SKIN && t < 0.5) || part == EYE) {
			float reach = max(0.24 - t, 0.0);
			p.x += reach * (-pose.z * 0.8 + 0.12 * sin(TIME * 0.35 + pose.w * 30.0));
			p.y += reach * 0.12 * sin(TIME * 0.27 + pose.w * 17.0);
		}
	} else if (swim == 3) {
		float swing = 0.0;
		if (part == DORSAL || part == ANAL) {
			swing = pow(loose, 1.35) * sin(phase - loose * 0.9);
			// The fins twist so that both strokes push.
			p.x += (t - 0.78) * loose * 0.9 * beat * cos(phase - loose * 0.7);
			n = normalize(n + vec3(0.0, -sign(p.y) * n.x * swing * 0.6, 0.0));
		} else if (part == TAIL) {
			swing = 0.12 * (t - 0.89) * 8.0 * sin(phase + 1.2) + pose.z * 0.6;
		} else if (part == PECTORAL) {
			p.x += sign(p.x) * loose * 0.02 * sin(TIME * 5.0);
		}
		p.x += skin_wave.x * (0.25 + beat) * swing;
	} else if (part == TAIL) {
		p.x += (t - 0.6) * 0.25 * (sin(TIME * 0.3 + pose.w * 20.0) + pose.z);
	}
}

float hash(vec2 at) {
	return fract(sin(dot(at, vec2(127.1, 311.7))) * 43758.5453);
}

float patchy(vec2 at) {
	vec2 cell = floor(at);
	vec2 f = smoothstep(0.0, 1.0, fract(at));
	return mix(mix(hash(cell), hash(floor(cell + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(cell + vec2(0, 1) + 0.5)), hash(floor(cell + vec2(1, 1) + 0.5)), f.x), f.y);
}

// Uneven plates: how near a point is to a seam (x), and a number for its plate (y).
vec2 plates(vec2 at) {
	vec2 cell = floor(at);
	float near = 8.0;
	float next = 8.0;
	float own = 0.0;
	for (int i = 0; i < 9; i++) {
		vec2 other = floor(cell + vec2(float(i % 3) - 1.0, float(i / 3) - 1.0) + 0.5);
		vec2 middle = other + 0.5 + 0.34 * (vec2(hash(other), hash(other + 7.7)) * 2.0 - 1.0);
		float away = distance(at, middle);
		if (away < near) {
			next = near;
			near = away;
			own = hash(other + 3.3);
		} else {
			next = min(next, away);
		}
	}
	return vec2(next - near, own);
}

// 1 between two edges, with edges as soft as a pixel.
float band(float x, float low, float high) {
	float soft = max(fwidth(x), 0.002);
	return smoothstep(low - soft, low + soft, x) * (1.0 - smoothstep(high - soft, high + soft, x));
}

float dot_at(vec2 at, vec2 middle, float radius) {
	float away = distance(at, middle);
	float soft = max(fwidth(at.x) + fwidth(at.y), 0.0015);
	return 1.0 - smoothstep(radius - soft, radius + soft, away);
}

float stroke(vec2 at, vec2 from, vec2 to, float wide) {
	vec2 way = to - from;
	float away = distance(at, from + way * clamp(dot(at - from, way) / max(dot(way, way), 1e-8), 0.0, 1.0));
	float soft = max(fwidth(at.x) + fwidth(at.y), 0.0015);
	return (1.0 - smoothstep(wide, wide + soft, away)) * min(wide * 2.0 / soft, 1.0);
}

// `n` is the normal before the body bends. `own` is 0 to 1 and tells one from
// another. `glowing` is how much of the glow color shows here.
vec3 skin(vec3 p, vec3 n, vec2 uv, vec2 kind, float own, out float sheen, out float glowing) {
	int part = int(kind.x + 0.5);
	vec2 at = p.zy;
	float t = p.z;
	float high = p.y / skin_deep;
	bool on_body = part == BODY || part == JAW;
	sheen = 0.0;
	glowing = 0.5;
	if (part == TOOTH) {
		return vec3(0.85, 0.83, 0.74);
	}
	if (part == EYE) {
		vec2 off = (at - skin_eye.xy) / max(skin_eye.z, 0.001);
		if (skin_eye.z == 0.0) {
			return mix(skin_iris, vec3(0.5), smoothstep(0.75, 0.95, n.y) * 0.6);
		}
		bool slit = skin_pattern == 11 || skin_pattern == 12;
		float away = slit ? length(off * vec2(2.4, 1.0)) * 0.7 : length(off);
		vec3 eye = mix(vec3(0.004), skin_iris * (0.75 + 0.35 * off.y), smoothstep(0.5, 0.58, away));
		eye = mix(eye, skin_accent * 0.4, smoothstep(0.86, 0.98, length(off)));
		return eye + vec3(0.8) * (1.0 - smoothstep(0.1, 0.17, distance(off, vec2(-0.22, 0.3))));
	}

	vec3 color = mix(skin_belly, skin_side, smoothstep(-0.95, -0.3, high));
	color = mix(color, skin_back, smoothstep(0.1, 0.75, high + 0.12 * (patchy(at * 30.0) - 0.5)));
	float rays = 1.0;
	if (on_body) {
		sheen = skin_sheen * (1.0 - 0.75 * smoothstep(0.45, 0.8, high));
		if (skin_scales > 0.0) {
			vec2 grid = at * skin_scales * vec2(1.0, 1.25);
			float row = floor(grid.y);
			vec2 cell = vec2(fract(grid.x + 0.5 * mod(row, 2.0)), fract(grid.y)) - vec2(0.0, 0.5);
			float edge = smoothstep(0.62, 0.95, length(cell * vec2(1.0, 1.15)));
			float seen = 1.0 - smoothstep(0.15, 0.5, fwidth(grid.x));
			color *= 1.0 - 0.22 * edge * seen * smoothstep(0.12, 0.22, t);
			sheen *= 1.0 - 0.35 * edge * seen;
		}
	} else if (part != SKIN) {
		color = part == PECTORAL && skin_sheen > 0.0 ? mix(skin_fins, skin_side, 0.55) : skin_fins;
		float lines = uv.x * (part == TAIL ? 22.0 : 15.0);
		float seen = 1.0 - smoothstep(0.25, 0.7, fwidth(lines));
		if (skin_pattern < 11) {
			rays = 1.0 - 0.28 * seen * smoothstep(0.25, 0.5, abs(fract(lines) - 0.5)) * smoothstep(0.0, 0.3, uv.y);
			// Thin toward the edge, so the light comes through.
			rays *= 1.0 + 0.2 * uv.y;
		}
	}

	if (skin_pattern == 1) {
		float spot = 0.0;
		float along = (t - 0.21) / 0.052;
		if (on_body && along > -0.5 && along < 9.5) {
			float number = floor(along + 0.5);
			spot = dot_at(at, vec2(0.21 + number * 0.052, 0.022 - 0.0016 * number), 0.0085 - 0.0006 * number);
		}
		color = mix(color, skin_accent, spot * 0.85);
		sheen *= 1.0 - spot * 0.7;
		// A line of green where the back meets the side.
		color = mix(color, vec3(0.1, 0.42, 0.36), on_body ? band(high, 0.3, 0.5) * 0.55 : 0.0);
	} else if (skin_pattern == 2) {
		if (on_body) {
			float spot = dot_at(at, vec2(0.305, 0.036), 0.019);
			for (int i = 0; i < 6; i++) {
				float j = float(i);
				spot = max(spot, 0.7 * dot_at(at, vec2(0.37 + j * 0.055, 0.03 - 0.024 * mod(j, 2.0)), 0.0085));
			}
			color = mix(color, skin_accent, spot * 0.85);
			sheen *= 1.0 - spot * 0.7;
		}
	} else if (skin_pattern == 3) {
		if (on_body) {
			// Stripes along the scale rows, broken in places. They close in on the tail.
			float squeeze = mix(1.0, 0.42, smoothstep(0.4, 0.84, t));
			float line = (p.y / squeeze + 0.062) / 0.0235;
			float number = floor(line + 0.5);
			float shown = step(-0.5, number) * step(number, 6.5) * smoothstep(0.0, 0.05, t - 0.2 - 0.07 * hash(vec2(number + 3.0, 2.0)));
			float gaps = smoothstep(0.1, 0.3, patchy(vec2(t * 15.0 + number * 9.0 + own * 40.0, number * 3.7)) + (number > 1.5 ? 0.14 : 0.0));
			float soft = max(fwidth(line), 0.05);
			float stripe = (1.0 - smoothstep(0.19 - soft * 0.5, 0.19 + soft, abs(line - number))) * shown * gaps;
			color = mix(color, skin_accent, stripe * 0.88);
			sheen *= 1.0 - stripe * 0.6;
		}
	} else if (skin_pattern == 4) {
		float mottle = patchy(at * vec2(13.0, 11.0) + own * 50.0) * 0.6 + patchy(at * 34.0) * 0.4;
		float bars = 0.5 + 0.5 * sin(t * 42.0 + 2.5 * patchy(at * 9.0));
		color = mix(color, skin_accent, smoothstep(0.4, 0.75, mottle * 0.7 + bars * 0.35) * 0.75);
		if (on_body) {
			// Old ones have a white chin.
			color = mix(color, vec3(0.5, 0.48, 0.42), (1.0 - smoothstep(-0.05, -0.03, p.y - t * 0.12)) * (1.0 - smoothstep(0.08, 0.14, t)));
			color = mix(color, vec3(0.33, 0.27, 0.2), 1.0 - smoothstep(0.012, 0.022, t));
		}
	} else if (skin_pattern == 5) {
		color = mix(color, vec3(0.2, 0.55, 0.85), 0.35 * patchy(at * 7.0 + own * 9.0));
	} else if (skin_pattern == 6) {
		vec3 night = mix(vec3(0.55, 0.44, 0.24), vec3(0.8, 0.74, 0.52), smoothstep(0.02, 0.05, abs(p.y + 0.01)));
		color = mix(color, night, pale * 0.8);
		color *= 0.86 + 0.14 * smoothstep(0.0, 0.3, t);
		color = mix(color, skin_accent, on_body ? dot_at(at * vec2(0.45, 1.0), vec2(0.795 * 0.45, 0.0), 0.01) : 0.0);
		glowing = mix(0.5, 0.16, pale);
	} else if (skin_pattern == 7) {
		float lean = t + 0.1 * p.y;
		float yellow = smoothstep(0.38, 0.54, lean) * (1.0 - smoothstep(0.66, 0.68, lean));
		color = mix(color, vec3(0.95, 0.68, 0.05), yellow * 0.9);
		color = mix(color, vec3(0.95, 0.68, 0.05), band(t, 0.76, 0.83) * 0.7);
		float trail = part == DORSAL ? smoothstep(0.4, 0.52, p.y) : 0.0;
		float black = band(lean, 0.145 + 0.25 * max(-p.y - 0.06, 0.0), 0.32 - 0.12 * max(p.y, 0.0));
		black = max(black, band(lean, 0.57, 0.7));
		black = max(black, part == TAIL ? 1.0 - smoothstep(0.95, 0.965, t) : 0.0) * (1.0 - trail);
		vec3 dark = skin_accent;
		dark = mix(dark, vec3(0.3, 0.45, 0.6), (band(lean, 0.585, 0.592) + band(lean, 0.3, 0.306)) * 0.6);
		color = mix(color, dark, black);
		color = mix(color, vec3(0.93, 0.92, 0.86), trail);
		if (on_body) {
			// The orange saddle on its snout, edged in black, and a black chin.
			float saddle = stroke(at, vec2(0.052, 0.012), vec2(0.088, 0.028), 0.012);
			color = mix(color, skin_accent, stroke(at, vec2(0.05, 0.014), vec2(0.092, 0.032), 0.019) * step(-0.012, p.y));
			color = mix(color, vec3(0.95, 0.36, 0.03), saddle);
			color = mix(color, skin_accent, max(1.0 - smoothstep(0.0, 0.006, p.y + 0.035 + 0.5 * max(t - 0.06, 0.0)), 0.0) * (1.0 - smoothstep(0.13, 0.15, t)) * smoothstep(0.02, 0.03, t));
		}
	} else if (skin_pattern == 8) {
		float bulge = 0.055 * (1.0 - min(high * high, 1.0));
		float curve = t + 0.018 * high * high;
		float middle = t + bulge;
		float white = max(max(band(curve, 0.185, 0.262), band(middle, 0.47, 0.585)), band(t, 0.735, 0.785));
		float black = max(max(band(curve, 0.17, 0.277), band(middle, 0.456, 0.6)), band(t, 0.722, 0.798));
		bool paired = part == PECTORAL || part == PELVIC;
		if (!on_body) {
			float margin = part == TAIL ? smoothstep(0.8, 0.84, uv.y) : smoothstep(paired ? 0.76 : 0.62, paired ? 0.82 : 0.68, uv.y);
			float tip = part == TAIL ? smoothstep(0.94, 0.965, uv.y) : smoothstep(0.93, 0.96, uv.y);
			color = mix(color, skin_accent, margin);
			color = mix(color, vec3(0.75, 0.4, 0.2), tip * 0.5);
			if (paired || part == TAIL) {
				white = 0.0;
				black = 0.0;
			}
			white *= 1.0 - margin;
		}
		color = mix(color, skin_accent, black);
		color = mix(color, vec3(0.92, 0.94, 0.95), white);
		glowing = 0.6 * (1.0 - black);
	} else if (skin_pattern == 9) {
		color *= 0.9 + 0.2 * patchy(at * 12.0 + own * 20.0);
		if (!on_body) {
			color = mix(color, vec3(1.0, 0.32, 0.03), smoothstep(0.75, 1.0, uv.y) * 0.4);
		}
	} else if (skin_pattern == 10) {
		glowing = 0.0;
		if (on_body) {
			color = mix(color, skin_accent, band(high, 0.32, 0.42) * 0.5 * smoothstep(0.2, 0.4, t));
			// Lamps along the keel.
			float edge = -0.246 + 1.6 * pow(max(abs(t - 0.36) - 0.06, 0.0), 1.5) * 4.0;
			float along = (t - 0.14) / 0.034;
			float number = clamp(floor(along + 0.5), 0.0, 11.0);
			vec2 middle = vec2(0.14 + number * 0.034, edge + 0.014);
			float lit = dot_at((at - middle) * vec2(1.5, 1.0), vec2(0.0), 0.012);
			lit = max(lit, dot_at(at, vec2(0.15, 0.02), 0.012));
			color = mix(color, vec3(0.75, 0.85, 1.0), lit);
			glowing = lit * 2.6 + 0.035;
			sheen *= 1.0 - lit;
		}
	} else if (skin_pattern == 11 || skin_pattern == 12) {
		// Dark above and pale below, so it is hard to see from either.
		float under = on_body ? -n.y - 0.1 + 0.1 * patchy(at * 22.0) : (part == PECTORAL || part == PELVIC ? -n.y : -0.2);
		under -= smoothstep(0.66, 0.8, t);
		color = mix(mix(skin_back, skin_side, smoothstep(0.7, -0.2, n.y)), skin_belly, smoothstep(0.12, 0.42, under));
		float grain = patchy(at * 90.0) * 0.5 + patchy(at * 210.0) * 0.5;
		color *= 0.93 + 0.14 * grain;
		if (skin_pattern == 11) {
			vec2 cell = plates(vec2(t * 24.0, p.y * 30.0 + sign(p.x) * 5.0 + own * 60.0));
			float spots = smoothstep(0.42, 0.62, cell.x) * step(0.5, cell.y) * smoothstep(0.2, 0.45, t);
			color = mix(color, skin_accent, spots * 0.5 * (1.0 - smoothstep(0.1, 0.4, under)));
		} else {
			// Saddles over the back, with spots between them.
			float step_ = 0.0735;
			float along = t + 0.006 * sin(p.y * 160.0 + t * 30.0) - 0.105;
			float number = floor(along / step_ + 0.5);
			float side = abs(along - number * step_);
			float reach = (part == DORSAL ? 1.0 : 0.034 * (1.0 - 0.45 * t) - max(0.012 - p.y, 0.0));
			float wide = (0.024 + 0.004 * sin(number * 5.0)) * clamp(reach / 0.02, 0.0, 1.0);
			float saddle = 1.0 - smoothstep(wide - 0.002, wide + 0.002, side);
			float rim = smoothstep(wide - 0.011, wide - 0.004, side);
			float shown = step(-0.5, number) * step(number, 11.5) * (part == PECTORAL || part == PELVIC || part == ANAL ? 0.0 : 1.0);
			color = mix(color, mix(skin_accent * 2.2, skin_accent, rim), saddle * shown * 0.92);
			float between = dot_at(vec2(abs(along - (floor(along / step_) + 0.5) * step_), p.y), vec2(0.0, -0.003 + 0.004 * sin(number * 3.0)), 0.0085);
			color = mix(color, skin_accent, between * shown * smoothstep(0.02, 0.1, t) * 0.85);
			if (part == PECTORAL) {
				color = mix(color, skin_accent, dot_at(vec2(fract(uv.x * 3.0), t), vec2(0.5, 0.25), 0.02) * 0.6 * step(0.0, n.y));
			}
		}
		if (on_body && abs(n.x) > 0.3) {
			for (int i = 0; i < 5; i++) {
				float x = skin_gill.x + float(i) * 0.0135;
				float slit = stroke(at, vec2(x, -skin_gill.y * 0.62), vec2(x + 0.005, skin_gill.y * 0.42), 0.0016);
				color *= 1.0 - 0.7 * slit;
			}
		}
		if (part == TAIL || part == DORSAL || part == PECTORAL) {
			color *= 0.95;
		}
	} else if (skin_pattern == 13) {
		float under = part == PECTORAL || part == BODY || part == PELVIC ? smoothstep(-0.1, -0.35, n.y) : 0.0;
		vec3 top = mix(skin_back, skin_side, patchy(p.xz * 9.0 + own * 20.0)) * (0.9 + 0.2 * patchy(p.xz * 60.0));
		top = mix(top, skin_accent, smoothstep(0.38, 0.5, abs(p.x)) * 0.5);
		top = mix(top, skin_accent, stroke(vec2(abs(p.x), t), vec2(0.066, 0.05), vec2(0.075, 0.1), 0.01) * 0.4);
		vec3 low = skin_belly * (0.94 + 0.08 * patchy(p.xz * 14.0));
		low = mix(low, skin_back, smoothstep(0.34, 0.5, abs(p.x)) * 0.6);
		// The mouth and five pairs of gills are on the underside.
		vec2 low_at = vec2(abs(p.x), t);
		low *= 1.0 - 0.75 * stroke(low_at, vec2(0.0, 0.074), vec2(0.034, 0.078), 0.004);
		for (int i = 0; i < 5; i++) {
			float z = 0.15 + float(i) * 0.026;
			low *= 1.0 - 0.5 * stroke(low_at, vec2(0.05 - float(i) * 0.003, z), vec2(0.072 - float(i) * 0.004, z + 0.006), 0.0028);
		}
		color = part == TAIL ? skin_accent : mix(top, low, under);
	} else if (skin_pattern == 14) {
		if (part == BODY) {
			float half_wide = 0.318 * sqrt(max(1.0 - pow(abs(t - 0.5) / 0.39, 2.6), 0.02));
			float out_ = abs(p.x) / half_wide;
			if (n.y < -0.05) {
				// The pale plates below.
				vec2 grid = vec2(abs(p.x) * 6.0 + 0.02, (t - 0.17) * 7.5);
				float seam = min(min(abs(p.x) * 40.0, abs(fract(grid.y) - 0.5) * 12.0), 1.0);
				color = skin_belly * mix(0.72, 1.0, seam) * (0.9 + 0.15 * patchy(p.xz * 12.0));
			} else {
				// Five plates down the middle, four on each side, small ones around the rim.
				float along = (t - 0.18) / 0.7;
				float zig = 0.085 * abs(fract(along * 5.0) - 0.5) * 2.0;
				float seam;
				vec2 middle;
				if (out_ > 0.86) {
					float turn = atan(p.x, t - 0.5) * 3.9;
					seam = min((out_ - 0.86) * 3.0, (0.5 - abs(fract(turn) - 0.5)) * 0.3);
					middle = vec2(0.93, t);
				} else if (out_ < 0.36 - zig) {
					float row = floor(along * 5.0);
					seam = min((0.36 - zig - out_) * 0.7, (0.5 - abs(fract(along * 5.0) - 0.5)) * 0.35);
					middle = vec2(0.0, 0.18 + 0.7 * (row + 0.85) / 5.0);
				} else {
					float side_row = along * 4.4 - 0.2 + (out_ - 0.6) * 0.25;
					seam = min(min((out_ - 0.36 + zig) * 0.7, (0.86 - out_) * 0.7), (0.5 - abs(fract(side_row) - 0.5)) * 0.4);
					middle = vec2(0.42, 0.18 + 0.7 * (floor(side_row) + 0.95) / 4.4);
				}
				// Each plate has rays running out from one corner, like a sunrise.
				vec2 from = vec2(out_ * 0.55, t) - vec2(middle.x * 0.55, middle.y);
				float ray = patchy(vec2(atan(from.y, from.x) * 9.0, own * 10.0 + middle.y * 30.0));
				color = mix(skin_back * 0.45, vec3(0.42, 0.27, 0.075), smoothstep(0.35, 0.8, ray + 0.25 * patchy(p.xz * 40.0)));
				float soft = max(fwidth(out_), 0.006);
				color = mix(skin_accent * 0.55, color, smoothstep(0.012, 0.022 + soft * 0.5, seam));
				color *= 0.85 + 0.3 * patchy(p.xz * 20.0 + 5.0);
			}
			sheen = 0.03;
		} else {
			float under = smoothstep(-0.1, -0.5, n.y);
			vec2 cell = plates(part == SKIN && t < 0.5 ? vec2(p.x * 46.0, t * 40.0) : p.xz * vec2(34.0, 30.0));
			vec3 plate = mix(skin_fins * 0.55, skin_side * 0.8, cell.y);
			color = mix(skin_accent * 0.8, plate, smoothstep(0.06, 0.2, cell.x));
			color = mix(color, skin_belly * 0.95, under * 0.85);
			color = mix(color, skin_belly, part == SKIN && t < 0.02 ? 0.35 : 0.0);
		}
	} else if (skin_pattern == 15) {
		float cloudy = patchy(at * 7.0 + own * 9.0) * 0.55 + patchy(at * 19.0) * 0.3 + patchy(at * 52.0) * 0.15;
		if (part == BODY) {
			color = mix(color, skin_accent, smoothstep(0.52, 0.7, cloudy) * 0.6 * smoothstep(0.75, 0.2, t));
			color *= 0.82 + 0.3 * cloudy;
			color = mix(color, skin_fins * 0.7, smoothstep(0.8, 0.88, t) * 0.7);
			// It cannot close its mouth.
			color *= 1.0 - 0.92 * (1.0 - smoothstep(0.55, 1.0, length((at - vec2(0.0, -0.006)) / vec2(0.02, 0.017))));
			color *= 1.0 - 0.75 * dot_at(at * vec2(1.0, 0.6), vec2(0.315, 0.012), 0.013);
		} else {
			color *= 0.8 + 0.35 * cloudy;
			color = mix(color, skin_accent, part == TAIL ? smoothstep(0.55, 0.75, cloudy) * 0.35 : 0.0);
		}
	} else if (skin_pattern == 16) {
		float cloudy = patchy(at * vec2(40.0, 60.0)) * 0.5 + patchy(at * 130.0) * 0.5;
		color = mix(skin_side, skin_accent, smoothstep(0.35, 0.85, cloudy) * 0.45);
		color = mix(color, skin_belly, smoothstep(-0.2, -0.9, high) * 0.5);
		if (on_body) {
			float mouth = part == JAW ? smoothstep(0.55, 0.8, n.y) * (1.0 - smoothstep(0.1, 0.12, t)) : smoothstep(0.55, 0.8, -n.y) * (1.0 - smoothstep(0.085, 0.1, t));
			color = mix(color, vec3(0.16, 0.05, 0.05), mouth);
			color *= 1.0 - 0.85 * dot_at(at, vec2(skin_gill.x, skin_gill.y), 0.0085);
			// Creases in the throat.
			color *= 1.0 - 0.18 * smoothstep(0.6, 1.0, sin(t * 330.0 + p.y * 60.0)) * band(t, 0.12, 0.18) * step(p.y, 0.01);
			color = mix(color, skin_accent * 0.3, stroke(at, vec2(0.0, -0.008), vec2(0.088, -0.012), 0.0022) * 0.7);
		} else {
			color = mix(skin_fins, skin_accent, uv.y * 0.4);
		}
	} else if (skin_pattern == 17) {
		float cloudy = patchy(p.xz * 14.0 + own * 30.0) * 0.6 + patchy(p.xz * 50.0) * 0.4;
		color = mix(skin_back, skin_accent, smoothstep(0.35, 0.75, cloudy) * 0.6);
		color = mix(color, skin_side * 1.3, smoothstep(0.03, 0.09, p.y) * 0.35);
		// Things grow on an old shell.
		color = mix(color, vec3(0.42, 0.42, 0.34), smoothstep(0.55, 0.75, plates(p.xz * 26.0 + own * 9.0).x) * step(0.72, hash(floor(p.xz * 26.0) + own)) * 0.7);
		if (part == BODY) {
			color *= 1.0 - 0.45 * stroke(vec2(abs(p.x), t), vec2(0.125, 0.14), vec2(0.11, 0.36), 0.004);
			color *= 0.7 + 0.3 * smoothstep(0.0, 0.02, p.y);
		} else if (part == SKIN) {
			color *= 1.0 - 0.4 * smoothstep(0.35, 0.0, abs(abs(p.x) - 0.05) * 60.0) * band(t, 0.42, 0.58);
		}
		sheen = 0.05;
	}
	color *= rays;

	if (part == BODY && skin_gill.y > 0.0 && skin_pattern < 11) {
		float turn = p.y / skin_gill.y;
		if (abs(turn) < 1.0) {
			float edge = t - (skin_gill.x + skin_gill.z * (1.0 - turn * turn) - skin_gill.z * 0.5);
			float soft = max(fwidth(t), 0.002);
			float shade = smoothstep(-0.002 - soft, 0.0, edge) * (1.0 - smoothstep(0.004, 0.028, edge)) * (1.0 - turn * turn);
			color *= 1.0 - 0.45 * shade;
			sheen *= 1.0 - 0.5 * shade;
		}
	}
	if (on_body && skin_mouth.z > 0.0 || part == SKIN && skin_pattern == 14 && t < 0.2) {
		float line = stroke(at, skin_mouth.xy, skin_mouth.zw, 0.0022 + 0.0008 * float(skin_pattern == 11));
		color *= 1.0 - 0.82 * line;
		sheen *= 1.0 - line;
	}
	if (part == BODY && skin_eye.z > 0.0) {
		vec2 off = (at - skin_eye.xy) / skin_eye.z;
		float away = length(off);
		if (away < 1.4) {
			vec3 eye = mix(vec3(0.004), skin_iris, smoothstep(0.52, 0.62, away));
			eye += vec3(0.8) * (1.0 - smoothstep(0.1, 0.2, distance(off, vec2(-0.22, 0.3))));
			float soft = max(fwidth(away), 0.05);
			float cover = 1.0 - smoothstep(1.0 - soft * 0.5, 1.0 + soft * 0.5, away);
			color = mix(color * mix(0.55, 1.0, smoothstep(1.0, 1.4, away)), eye, cover);
			sheen *= 1.0 - cover;
			glowing *= 1.0 - cover;
		}
	}
	return color * (0.93 + 0.14 * own);
}
