shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Something on a clothesline, cut out of one sheet: 0 a shirt, 1 a dress, 2 socks, 3 a towel, 4 gloves.
uniform int kind = 0;
uniform vec3 cloth : source_color = vec3(0.85, 0.83, 0.78);
uniform float seed = 0.0;
uniform float stir = 0.3;

float box(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

vec2 lean(vec2 p, float a) {
	return vec2(cos(a) * p.x - sin(a) * p.y, sin(a) * p.x + cos(a) * p.y);
}

// p runs from -0.5 to 0.5 across and from 0 at the line to 1 at the hem.
float cut(vec2 p) {
	vec2 q = vec2(abs(p.x), p.y);
	if (kind == 0) { // Hung by its tail, sleeves down.
		float body = box(q - vec2(0.0, 0.36), vec2(0.255 + 0.02 * p.y, 0.36));
		float arm = box(lean(q - vec2(0.31, 0.66), -0.16), vec2(0.075, 0.33));
		float neck = length((p - vec2(0.0, 0.745)) * vec2(1.0, 1.7)) - 0.085;
		return max(min(body, arm), -neck);
	}
	if (kind == 1) {
		float w = mix(0.115, 0.34, smoothstep(0.34, 1.0, p.y)) + 0.03 * smoothstep(0.3, 0.0, p.y);
		float body = max(q.x - w, max(0.09 - p.y, p.y - 0.96 - 0.012 * sin(p.x * 40.0)));
		float strap = box(q - vec2(0.09, 0.06), vec2(0.014, 0.07));
		return min(body, strap);
	}
	if (kind == 2) {
		vec2 s = vec2(abs(p.x) - 0.2, p.y);
		return min(box(s - vec2(0.0, 0.27), vec2(0.062, 0.27)), box(lean(s - vec2(0.05, 0.55), 0.5), vec2(0.11, 0.045)) - 0.02);
	}
	if (kind == 4) { // Long evening gloves
		vec2 s = vec2(abs(p.x) - 0.16, p.y);
		float hand = box(s - vec2(0.0, 0.33), vec2(0.055 - 0.02 * p.y, 0.33));
		for (int i = 0; i < 4; i++) {
			hand = min(hand, box(s - vec2(-0.036 + 0.024 * float(i), 0.74), vec2(0.004, 0.1)) - 0.006);
		}
		return min(hand, box(lean(s - vec2(0.062, 0.62), -0.5), vec2(0.004, 0.07)) - 0.007);
	}
	return box(p - vec2(0.0, 0.45), vec2(0.36, 0.45));
}

void vertex() {
	float down = 1.0 - UV.y;
	down = UV.y;
	float sway = sin(TIME * 1.3 + seed) * 0.5 + sin(TIME * 2.1 + seed * 2.7 + down * 2.0) * 0.5;
	VERTEX.z += (sway * 0.05 * stir + sin(UV.x * 17.0 + seed + sway * 0.6) * 0.012 * (0.4 + down)) * down;
	VERTEX.y -= 0.02 * sin(UV.x * 3.14159) * (1.0 - down);
	float fold = cos(UV.x * 17.0 + seed + sway * 0.6) * 0.35 * (0.3 + down);
	NORMAL = normalize(vec3(-fold, 0.0, 1.0));
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, UV.y);
	float d = cut(p);
	if (d > 0.0) discard;
	vec3 shade = cloth * (0.86 + 0.14 * sin(UV.x * 17.0 + seed));
	if (kind == 0) { // Seams, buttons and a stiff collar
		shade *= 1.0 - 0.25 * smoothstep(0.004, 0.0, abs(p.x - 0.016)) - 0.4 * smoothstep(0.007, 0.004, length(vec2(p.x, mod(p.y, 0.11) - 0.055)));
		shade *= 1.0 - 0.3 * smoothstep(0.006, 0.0, abs(abs(p.x) - 0.24)) * step(0.4, p.y);
	}
	if (kind == 3) shade = mix(shade, vec3(0.55, 0.14, 0.1), 0.7 * step(abs(abs(p.y - 0.45) - 0.36), 0.012));
	shade *= 1.0 - 0.25 * smoothstep(-0.012, 0.0, d);
	ALBEDO = shade;
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
	BACKLIGHT = shade * 0.25;
}
