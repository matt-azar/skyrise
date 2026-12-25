shader_type spatial;
// The band underfoot: polished lapis with the twelve signs let into it in gold, after Dürer, and the
// degrees along its edges. The landings have a sun instead. The sky lies in the polish.
#include "res://game/finale/finale_light.gdshaderinc"
#include "d94_heaven.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform sampler2D signs : repeat_disable, filter_linear_mipmap_anisotropic; // Distances to the lines.
uniform bool landing = false;
uniform vec3 gold : source_color = vec3(1.0, 0.72, 0.31);
uniform vec3 stone : source_color = vec3(0.020, 0.048, 0.25);
uniform vec3 pale : source_color = vec3(0.05, 0.14, 0.50);
uniform vec3 lamp = vec3(0.0);
uniform vec3 lamp_color = vec3(0.0);
uniform vec2 middles[2]; // Of the landings.
uniform float ways[2]; // And which way each looks, in radians.

varying vec3 at;
varying vec3 own;
varying vec3 facing;

float grain(vec3 p) {
	return fract(sin(dot(p, vec3(12.99, 78.23, 37.72))) * 43758.55);
}

float cloud(vec3 p) {
	if (grain_is_read()) {
		return grain_read_3(p);
	}
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(grain(i), grain(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(grain(floor(i + vec3(0, 1, 0) + 0.5)), grain(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y),
			mix(mix(grain(floor(i + vec3(0, 0, 1) + 0.5)), grain(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(grain(floor(i + vec3(0, 1, 1) + 0.5)), grain(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y), f.z);
}

// A star with points, from its middle to `size`: positive inside.
float star(vec2 p, float size, float points) {
	float a = atan(p.x, p.y);
	float part = abs(fract(a / TAU * points + 0.5) - 0.5) * 2.0;
	return size * mix(1.0, 0.36, part) - length(p);
}

float line(float off, float half_, float w) {
	return smoothstep(half_ + w, half_ - w, abs(off));
}

float inside(float d, float w) {
	return smoothstep(-w, w, d);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own = VERTEX;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

float band_gold(float w) {
	float r = length(own.xz);
	float a = atan(own.x, own.z);
	float part = TAU / 12.0;
	float k = floor(a / part + 0.5);
	float x = (a - k * part) * r;
	float y = r - 11.7;
	float found = 0.0;
	// The degrees, light and dark by turns.
	for (int side = 0; side < 2; side++) {
		float e = side == 0 ? r - 10.27 : 13.13 - r;
		found = max(found, line(e - 0.0, 0.006, w));
		found = max(found, line(e - 0.085, 0.006, w));
		float deg = a / TAU * 360.0;
		found = max(found, step(0.0, e) * step(e, 0.085) * line((fract(deg) - 0.5) * r * TAU / 360.0 - 0.5 * r * TAU / 360.0, 0.0035, w));
		found = max(found, step(0.022, e) * step(e, 0.063) * step(0.5, fract(deg / 10.0)) * step(0.5, fract(deg * 0.5)));
	}
	// The sign.
	float sign_ = mod(2.0 + k + 24.0, 12.0);
	vec2 tile = vec2(mod(sign_, 4.0), floor(sign_ / 4.0));
	vec2 uv = vec2(x / 2.62 + 0.5, (y + 1.28) / 2.62);
	if (uv.x > 0.004 && uv.x < 0.996 && uv.y > 0.004 && uv.y < 0.996) {
		float d = texture(signs, (tile + uv) / vec2(4.0, 3.0)).r - 0.48; // A hair wider than Dürer's lines.
		float soft = max(fwidth(d), 0.012);
		found = max(found, smoothstep(-soft * 0.8, soft * 0.8, d));
	}
	// Beside it, a star in a ring, on either side.
	vec2 q = vec2(abs(x) - 2.12, y);
	float ring = length(q);
	float medal = max(inside(star(q, 0.30, 8.0), w), max(line(ring - 0.40, 0.008, w), line(ring - 0.36, 0.004, w)));
	medal = max(medal * (1.0 - inside(0.07 - ring, w)), inside(0.035 - ring, w));
	for (int j = -1; j <= 1; j += 2) {
		vec2 s = q - vec2(0.0, float(j) * 0.86);
		medal = max(medal, inside(star(s, 0.13, 8.0), w));
		medal = max(medal, line(s.x, 0.003, w) * step(abs(s.y), 0.36));
	}
	found = max(found, medal);
	// Small stars wherever the drawing leaves room.
	vec2 grid_ = vec2(a * 22.0, r * 2.1);
	vec2 cell = floor(grid_);
	vec2 off = (fract(grid_) - 0.5 - (vec2(grain(vec3(cell, 1.0)), grain(vec3(cell, 2.0))) - 0.5) * 0.7) / vec2(22.0 / r, 2.1);
	float free = step(0.35, abs(length(vec2(abs(x) - 2.12, y)) - 0.2) + 0.2) * step(abs(y), 1.25);
	vec2 heart = vec2(x, y) - off; // And not on a line of the figure.
	heart = vec2(heart.x / 2.62 + 0.5, (heart.y + 1.28) / 2.62);
	if (heart == clamp(heart, vec2(0.02), vec2(0.98))) {
		free *= step(textureLod(signs, (tile + heart) / vec2(4.0, 3.0), 3.0).r, 0.02);
	}
	found = max(found, inside(star(off, 0.024 + 0.02 * grain(vec3(cell, 3.0)), 6.0), w) * step(0.35, grain(vec3(cell, 4.0))) * free);
	return found;
}

float landing_gold(float w) {
	int which = distance(own.xz, middles[0]) < distance(own.xz, middles[1]) ? 0 : 1;
	vec2 p = own.xz - middles[which];
	float r = length(p);
	float a = atan(p.x, p.y) - ways[which];
	if (r > 3.02) { // A tread.
		float turn = ways[which];
		float across = p.x * cos(turn) - p.y * sin(turn);
		float edge = 1.13 - abs(across);
		float cell = fract(across * 5.0) - 0.5;
		return max(line(edge - 0.06, 0.008, w), line(edge - 0.09, 0.004, w));
	}
	float found = max(line(r - 2.86, 0.010, w), max(line(r - 2.80, 0.004, w), line(r - 2.34, 0.007, w)));
	found = max(found, line(r - 0.86, 0.010, w));
	// A sun with straight rays and waving ones.
	float s = a / TAU * 24.0;
	float near_ = abs(fract(s) - 0.5);
	float wave = 0.22 * sin((r - 0.86) * 9.0) * smoothstep(0.86, 1.1, r);
	float n = mod(floor(s), 2.0);
	float off = (fract(s) - 0.5 + n * wave * 0.55) * TAU / 24.0 * r;
	float wide = 0.10 * smoothstep(n > 0.5 ? 2.22 : 2.05, 0.9, r);
	float ray = inside(wide - abs(off), w) * step(0.90, r);
	ray *= n > 0.5 ? 1.0 : 1.0 - inside(wide * 0.42 - abs(off), w) * 0.85;
	found = max(found, ray);
	// Twelve circles between the rings, each with its star.
	float t = a / TAU * 24.0;
	vec2 c = vec2((fract(t) - 0.5) * TAU / 24.0 * 2.57, r - 2.57);
	found = max(found, max(line(length(c) - 0.165, 0.006, w), inside(star(c, 0.12, mod(floor(t), 2.0) > 0.5 ? 8.0 : 5.0), w)));
	// The rose in the middle.
	float petal = 0.0;
	for (int k = 0; k < 3; k++) {
		float m = 6.0 + float(k) * 2.0;
		float b = abs(fract(a / TAU * m + float(k) * 0.5) - 0.5) * 2.0;
		float reach = (0.30 + 0.21 * float(k)) * (0.66 + 0.34 * sqrt(max(1.0 - b * b, 0.0)));
		petal = max(petal, line(r - reach, 0.006, w));
		petal = max(petal, line((b - 1.0) * PI / m * r, 0.004, w) * step(reach * 0.55, r) * step(r, reach * 0.68));
	}
	found = max(found, petal);
	return max(found, inside(0.09 - r, w));
}

void fragment() {
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float w = max(length(fwidth(own.xz)) * 0.6, 0.0006);
	float drawn = landing ? landing_gold(w) : band_gold(w);
	float far = distance(CAMERA_POSITION_WORLD, at);
	// The gold stands a hair above the stone.
	vec2 slope = vec2(dFdx(drawn), dFdy(drawn)) * smoothstep(7.0, 1.5, far) * 0.35;
	vec3 n = normalize(facing + (INV_VIEW_MATRIX * vec4(-slope.x, slope.y, 0.0, 0.0)).xyz);
	vec3 bend = vec3(cloud(own * 2.1), 0.0, cloud(own * 2.1 + 30.0)) * 1.6;
	mat3 lie = mat3(vec3(0.80, 0.0, 0.60), vec3(0.0, 1.0, 0.0), vec3(-0.60, 0.0, 0.80));
	vec3 q = lie * own + bend;
	float vein = cloud(q * 1.9) * 0.36 + cloud(lie * q * 4.7) * 0.28 + cloud(q * 11.3 + 9.0) * 0.21 + cloud(lie * q * 27.0) * 0.15;
	vec3 lapis = mix(stone, pale, smoothstep(0.36, 0.66, vein));
	lapis += vec3(0.10, 0.13, 0.22) * smoothstep(0.030, 0.0, abs(cloud(q * 1.3 + 50.0) - 0.5)) * smoothstep(0.45, 0.65, vein) * 0.6; // Pale veins.
	vec2 speck = fract(own.xz * 110.0) - 0.5;
	float fleck = step(0.975, grain(vec3(floor(own.xz * 110.0), 6.0))) * smoothstep(0.10, 0.0, length(speck) - 0.12 - 0.24 * grain(vec3(floor(own.xz * 110.0), 7.0))) * smoothstep(0.5, 0.75, cloud(own * 3.0 + 20.0)) * smoothstep(6.0, 2.0, far);
	drawn = max(drawn, fleck * 0.7);
	vec3 bent = reflect(-view, normalize(n + vec3(cloud(own * 9.0) - 0.5, 0.0, cloud(own * 9.0 + 5.0) - 0.5) * 0.02));
	float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	// The figures are left faint in the polish, or nobody could tell them from the signs.
	vec3 milk = textureLod(milky_way, heaven_uv(bent * sky), 1.0).rgb;
	vec3 polish = heaven_air(bent) * 1.3 + milk * milk * 1.4 + leaf * textureLod(figures, heaven_uv(bent * sky), 3.0).r * 0.10;
	vec3 soft = heaven_mirror(bent, 4.5);
	vec3 toward = finale_key_a.w < 0.0 ? finale_key_a.xyz : normalize(finale_key_a.xyz - at);
	float wide = pow(max(dot(n, normalize(view + toward)), 0.0), 10.0);
	vec3 light = finale_light(at, n, COLOR.r, vec2(1.0), 0.2);
	vec3 to_lamp = lamp - at;
	float away = length(to_lamp);
	vec3 warm = lamp_color * clamp(dot(n, to_lamp / away) * 0.8 + 0.2, 0.0, 1.0) / (0.35 + away * away * 0.22);
	float worn = 0.72 + 0.4 * cloud(own * 7.0);
	vec3 dark = lapis * (light * 1.1 + warm * 0.9) + polish * (0.10 + 0.75 * edge);
	vec3 bright = gold * worn * (soft * 1.9 + light * 0.60 + warm * 0.9 + finale_key_a_color.rgb * wide * 0.5) + soft * edge * 0.7;
	ALBEDO = vec3(0.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = mix(dark, bright, drawn) * mix(0.55, 1.0, COLOR.r);
}
