shader_type spatial;
// The pavement of the track: white slabs worn by feet, with lanes, a key pattern, two lines and the moons
// inlaid in colored marble and brass. COLOR.a is 0 on the pavement, and 1 on the parapet.
#include "res://game/finale/finale_light.gdshaderinc"
#include "p83_light.gdshaderinc"
#include "res://game/finale/finale_sides.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D second_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 second_tint : source_color = vec4(1.0);
uniform float meters = 2.6;
uniform float second_meters = 1.6;
uniform float bright = 1.0;
uniform float depth = 0.5;
uniform vec3 green : source_color = vec3(0.10, 0.24, 0.19);
uniform vec3 red : source_color = vec3(0.42, 0.13, 0.12);
uniform vec3 gold : source_color = vec3(0.83, 0.62, 0.27);
uniform float passed = 0.0; // How far round the lap the player has come. The moons behind them shine.

const float START = 324.0;
const float FINISH = 296.0;
const float LAP = 332.0;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float line(float x, float half_, float w) {
	return 1.0 - smoothstep(half_ - w, half_ + w, abs(x));
}

// A Greek key, one turn for each unit of x, y from 0 to 1.
float key_pattern(vec2 p, float w) {
	p.x = fract(p.x);
	vec2 q = floor(vec2(p.x * 8.0, p.y * 7.0));
	int row = int(6.0 - q.y);
	int column = int(q.x);
	int rows[7] = {255, 1, 125, 69, 117, 5, 253}; // Eight dots each.
	return float((rows[clamp(row, 0, 6)] >> (7 - column)) & 1);
}

// Whether a layer of this strength shows here or in a neighboring point, which has to read the same textures.
bool counts(float strength) {
	return strength + fwidth(strength) > 0.002;
}

void fragment() {
	bool low = finale_detail < 0.25; // On Low, layers that don't show are not read. High and Medium read them all.
	vec3 n = normalize(facing);
	vec3 w = pow(abs(n), vec3(5.0));
	w = sides_that_count(w);
	float r = length(at.xz);
	float a = degrees(atan(-at.z, at.x));
	a += a < 0.0 ? 360.0 : 0.0;
	float dots = length(fwidth(at)) * 0.7;
	vec3 stone = three(rock_color, at / meters, w);
	vec3 slow = at.zxy / meters * 0.21 + 0.31;
	vec3 wide;
	if (low) {
		wide = texture(rock_color, slow.xy + slow.z * 0.5).rgb; // From above, and askew for the sides of the parapet.
	} else {
		wide = three(rock_color, slow, w.zxy);
	}
	vec3 color = mix(stone, vec3(dot(stone, vec3(0.333))) * vec3(1.04, 1.0, 0.94), 0.6) * mix(0.8, 1.25, wide.g) * tint.rgb * bright;
	float metal = 0.0;
	float rough = 0.62;
	float paved = 1.0 - COLOR.a;
	float grass = 0.0;
	float shine = 0.0;
	if (paved > 0.5) {
		// Slabs in rings, each row set off from the last.
		float ring = (r - 32.6) / 1.4;
		float row = floor(ring);
		float across = 2.4 + step(0.5, fract(row * 0.5)) * 0.0;
		float turn = a / across + fract(row * 0.38);
		float slab = floor(turn);
		vec2 inside = vec2((0.5 - abs(fract(turn) - 0.5)) * across * 0.01745 * r, (0.5 - abs(fract(ring) - 0.5)) * 1.4);
		float own = grain(vec2(slab, row));
		color *= mix(0.72, 1.06, own) * mix(vec3(1.05, 0.98, 0.87), vec3(0.97, 0.99, 1.02), grain(vec2(row, slab + 7.0)));
		color *= mix(vec3(0.95, 0.90, 0.82), vec3(1.0), smoothstep(0.30, 0.52, wide.r * 0.6 + stone.g * 0.4)); // Rust out of the stone.
		float joint = 1.0 - smoothstep(0.004, 0.012 + dots, min(inside.x, inside.y) - (wide.r - 0.5) * 0.012);
		// Lanes.
		float lanes = 0.0;
		for (int i = 0; i < 5; i++) {
			lanes = max(lanes, line(r - (33.55 + float(i) * 1.28), 0.022, dots * 0.5));
		}
		float open_track = smoothstep(29.0, 32.0, abs(a - 22.5) + 25.0);
		color = mix(color, red * 1.5 * mix(0.7, 1.2, stone.g), lanes * 0.75 * smoothstep(0.25, 0.4, wide.r + 0.1));
		// The key along the wall.
		float band = line(r - 32.98, 0.30, dots * 0.5);
		vec2 q = vec2(a * 0.01745 * 32.98 / 0.62, (r - 32.72) / 0.52);
		float border = band * step(0.0, q.y) * step(q.y, 1.0);
		float mark = key_pattern(q, dots);
		mark = mix(mark, 0.6, smoothstep(0.02, 0.09, dots));
		color = mix(color, green * mix(0.7, 1.4, stone.g), border * mark * 0.92);
		color = mix(color, green * mix(0.7, 1.4, stone.g), max(line(r - 32.67, 0.02, dots * 0.5), line(r - 33.29, 0.02, dots * 0.5)));
		// The rim's band.
		color = mix(color, red * mix(0.75, 1.35, stone.g), line(r - 39.18, 0.09, dots * 0.5) * 0.9);
		color = mix(color, green * mix(0.75, 1.35, stone.g), line(r - 39.40, 0.03, dots * 0.5) * 0.9);
		// Beyond it, on the balcony, rays in two marbles.
		if (r > 39.5) {
			float ray = step(0.5, fract(a / 3.0)) * smoothstep(39.5, 39.6, r);
			float rung = step(0.5, fract((r - 39.5) / 1.5));
			color = mix(color, vec3(0.62, 0.52, 0.47) * stone * 1.1, abs(ray - rung) * 0.55 * smoothstep(2.0, 0.0, fwidth(a)));
		}
		// The line one starts from: green, white and red. The line one comes to: a chequer with gold.
		float on = step(33.32, r) * step(r, 39.06);
		float start = (a - START) * 0.01745 * r;
		color = mix(color, green * mix(0.7, 1.4, stone.g), line(start + 0.02, 0.10, dots * 0.5) * on);
		color = mix(color, vec3(0.95, 0.93, 0.88) * stone * 1.2, line(start - 0.17, 0.08, dots * 0.5) * on);
		color = mix(color, red * mix(0.7, 1.4, stone.g), line(start - 0.35, 0.10, dots * 0.5) * on);
		float finish = (a - FINISH) * 0.01745 * r;
		float check = abs(step(0.5, fract(finish / 0.72 + 0.25)) - step(0.5, fract((r - 33.32) / 0.717)));
		float chequer = line(finish, 0.36, dots * 0.5) * on;
		color = mix(color, mix(vec3(0.95, 0.93, 0.88) * stone * 1.2, red * mix(0.7, 1.4, stone.g), check), chequer);
		float wires = max(line(finish - 0.42, 0.03, dots * 0.5), line(finish + 0.42, 0.03, dots * 0.5)) * on;
		color = mix(color, gold * mix(0.7, 1.2, stone.g), wires);
		metal = wires;
		// Fourteen moons on the way round, each fuller than the last.
		float s = mod(a - START, 360.0);
		float which = floor(s / LAP * 14.0);
		if (s < LAP && r < 39.0 && r > 33.4) {
			float to = START + (which + 0.5) / 14.0 * LAP;
			vec2 m = vec2((mod(a - to + 180.0, 360.0) - 180.0) * 0.01745 * r, r - 36.2) / 0.62;
			float far = length(m);
			float edge = dots * 1.2;
			float phase = (which + 1.0) / 14.0;
			float disc = 1.0 - smoothstep(1.0 - edge, 1.0 + edge, far);
			float rim = 1.0 - smoothstep(0.045 - edge * 0.5, 0.045 + edge, abs(far - 1.10));
			float turned = cos(phase * PI) * sqrt(max(1.0 - m.y * m.y, 0.0));
			float lit = smoothstep(-edge, edge, m.x - turned);
			color = mix(color, vec3(0.055, 0.075, 0.14) * mix(0.7, 1.4, stone.g), disc);
			color = mix(color, vec3(0.96, 0.88, 0.70) * mix(0.75, 1.15, stone.g), disc * lit);
			color = mix(color, gold * mix(0.7, 1.2, stone.g), rim);
			metal = max(metal, rim);
			shine = disc * lit * smoothstep(-0.01, 0.01, passed - (which + 0.5) / 14.0);
		}
		// Worn paler where they run, darker toward the edges, with a few grains of dust.
		float worn = exp(-pow(abs((r - 36.2) / 1.9), 2.0));
		color *= mix(0.86, 1.06, worn);
		color *= 1.0 - joint * 0.55;
		rough = mix(0.66, 0.42, worn);
		float corner = smoothstep(0.95, 0.35, COLOR.r) + smoothstep(39.0, 40.5, r) * 0.3 + smoothstep(33.2, 32.3, r) * 0.25;
		float verge = smoothstep(76.0, 84.0, a) * smoothstep(112.0, 104.0, a) * smoothstep(38.6 , 40.2, r + (wide.r - 0.5) * 2.0);
		grass = clamp(smoothstep(0.80, 1.05, joint * 0.62 + corner * 0.5 + (wide.r - 0.4) * 0.9) * 0.9 + verge, 0.0, 1.0);
	} else {
		rough = 0.7;
		float streak = texture(rock_color, vec2(a * 0.12, at.y * 0.06)).g;
		color *= mix(vec3(0.74, 0.75, 0.78), vec3(1.05), smoothstep(0.25, 0.5, streak));
	}
	if (!low || counts(grass)) {
		vec3 turf = three(second_color, at / second_meters, w) * second_tint.rgb;
		color = mix(color, turf, grass);
	}
	metal *= 1.0 - grass;
	rough = mix(rough, 0.95, grass);
	float dist = distance(CAMERA_POSITION_WORLD, at);
	vec2 bump = vec2(0.0);
	if (!low || dist < 16.0) { // Farther off it only shimmers.
		bump = (texture(rock_normal, at.xz / meters).xy * 2.0 - 1.0) * (low ? smoothstep(16.0, 9.0, dist) : 1.0);
	}
	vec3 bent = normalize(n + depth * mix(0.5, 1.4, grass) * vec3(bump.x, 0.0, bump.y) * abs(n.y));
	vec2 seen = vec2(COLOR.g * p83_bars(at), COLOR.b);
	vec3 light = finale_light(at, bent, COLOR.r, seen, 0.08);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float ga = pow(max(dot(bent, normalize(view + finale_key_a.xyz)), 0.0), 90.0) * seen.x;
	float gb = pow(max(dot(bent, normalize(view + finale_key_b.xyz)), 0.0), 60.0) * seen.y;
	float graze = pow(abs(1.0 - max(dot(bent, view), 0.0)), 4.0);
	ALBEDO = color * (1.0 - metal * 0.6);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.35;
	AO = COLOR.r;
	EMISSION = color * light + (finale_key_a_color.rgb * ga * 0.5 + finale_key_b_color.rgb * gb * 0.7) * (1.0 - rough) * (1.0 + metal * 3.0) * mix(vec3(1.0), color, metal)
			+ finale_sky.rgb * graze * (1.0 - rough) * COLOR.r * 0.5 + vec3(1.0, 0.9, 0.68) * shine * 0.55;
}
