shader_type spatial;
// Geryon's breast, trunk and tail. It is carved straight along +Z, and laid along a spine of points here.
// "The back, and breast, and both the sides it had depicted o'er with nooses and with shields."
#include "b16_fire.gdshaderinc"

const int BONES = 32;
uniform vec3 spine[32]; // One for each meter, from z = 3 back.
uniform vec3 ups[32];
uniform float lit = 1.0; // A little light of its own, so that the colors can be seen in the dark.

varying vec3 inside;
varying vec3 at;
varying vec3 facing;
varying vec3 along;

vec3 curve(vec3 a, vec3 b, vec3 c, vec3 d, float t) {
	return 0.5 * (2.0 * b + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t + (3.0 * b - a - 3.0 * c + d) * t * t * t);
}

void vertex() {
	inside = VERTEX;
	float f = clamp(3.0 - VERTEX.z, 0.0, float(BONES) - 1.001);
	int i = int(f);
	float t = f - float(i);
	int p = max(i - 1, 0);
	int q = min(i + 1, BONES - 1);
	int r = min(i + 2, BONES - 1);
	vec3 middle = curve(spine[p], spine[i], spine[q], spine[r], t);
	vec3 before = curve(spine[p], spine[i], spine[q], spine[r], min(t + 0.1, 1.0));
	vec3 behind = curve(spine[p], spine[i], spine[q], spine[r], max(t - 0.1, 0.0));
	along = normalize(behind - before); // Forward.
	vec3 side = normalize(cross(mix(ups[i], ups[q], t), along) + vec3(1e-12));
	vec3 up = cross(along, side);
	VERTEX = middle + side * VERTEX.x + up * VERTEX.y;
	NORMAL = normalize(side * NORMAL.x + up * NORMAL.y + along * NORMAL.z);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

float ring(float d, float r, float wide) {
	return smoothstep(wide, wide * 0.55, abs(d - r));
}

// One field of the pattern, from -1 to 1. The number says which of the two it is.
vec3 field(vec2 p, float kind, float dye, out float thread) {
	const vec3 DYES[6] = vec3[](vec3(0.010, 0.032, 0.115), vec3(0.150, 0.012, 0.010), vec3(0.200, 0.100, 0.014), vec3(0.010, 0.058, 0.042), vec3(0.022, 0.014, 0.012), vec3(0.060, 0.014, 0.046));
	vec3 ground = DYES[int(mod(dye, 6.0))];
	vec3 line = DYES[int(mod(dye + 2.0, 6.0))] * 1.3;
	vec3 other = DYES[int(mod(dye + 4.0, 6.0))];
	float d = length(p);
	float a = atan(p.y, p.x);
	vec3 c = ground;
	thread = 0.0;
	if (kind < 0.5) { // A wheel, with spokes and a hub.
		float disc = smoothstep(0.86, 0.82, d);
		c = mix(c, other, disc);
		c = mix(c, line, ring(d, 0.80, 0.08));
		float spoke = smoothstep(0.28, 0.12, abs(sin(a * 4.0)) * d * 1.6) * step(0.24, d) * step(d, 0.74);
		c = mix(c, ground * 0.7, spoke);
		c = mix(c, line, ring(d, 0.50, 0.05));
		c = mix(c, line, smoothstep(0.24, 0.20, d));
		c = mix(c, ground, smoothstep(0.11, 0.08, d));
		thread = max(ring(d, 0.80, 0.09), smoothstep(0.24, 0.2, d));
	} else { // A knot of two bands, over and under.
		float three = 0.56 + 0.22 * cos(a * 4.0);
		float four = 0.56 - 0.22 * cos(a * 4.0);
		float one = ring(d, three, 0.10);
		float two = ring(d, four, 0.10);
		float over = step(0.0, sin(a * 4.0));
		c = mix(c, other, smoothstep(0.96, 0.92, d));
		c = mix(c, over > 0.5 ? line : ground, over > 0.5 ? one : two);
		c = mix(c, over > 0.5 ? ground : line, (over > 0.5 ? two : one) * (1.0 - (over > 0.5 ? one : two)));
		c = mix(c, line, smoothstep(0.16, 0.12, d));
		thread = max(one, two);
	}
	return c;
}

void fragment() {
	// Around it, and along it. The fields get smaller with the trunk.
	float thick = mix(0.2, 0.95, smoothstep(-24.0, -3.0, inside.z));
	float a = atan(inside.x, inside.y);
	float round_ = thick > 0.62 ? 10.0 : thick > 0.36 ? 6.0 : 4.0;
	float size = 6.2832 * thick / round_;
	vec2 p = vec2(a / 6.2832 * round_, inside.z / size);
	p.x += 0.5 * mod(floor(p.y), 2.0);
	vec2 cell = floor(p);
	vec2 q = (fract(p) - 0.5) * 2.0;
	float thread;
	float kind = mod(cell.x + cell.y * 0.0 + floor(f_hash(cell + 3.0) * 2.0), 2.0);
	vec3 color = field(q * 1.04, kind, floor(f_hash(vec2(cell.y, mod(cell.x, round_)) + 9.0) * 6.0), thread);
	// Borders woven between them.
	float border = smoothstep(0.90, 0.96, max(abs(q.x), abs(q.y)));
	color = mix(color, mix(vec3(0.20, 0.11, 0.022), vec3(0.018, 0.010, 0.014), step(0.5, fract((p.x + p.y) * 5.0))), border);
	// Worn, and thinner toward the belly.
	float worn = f_cloud(vec2(a * 6.0, inside.z * 3.0)) * 0.6 + f_cloud(vec2(a * 21.0, inside.z * 11.0)) * 0.4;
	float belly = smoothstep(2.1, 2.7, abs(a));
	color = mix(color, vec3(0.085, 0.052, 0.032), belly * 0.85);
	color *= 0.04 + 0.52 * worn;
	color = mix(color, vec3(0.05, 0.02, 0.015), smoothstep(-23.8, -25.0, inside.z)); // The points.
	// Scales.
	vec2 s = vec2(a * thick * 19.0, inside.z * 16.0);
	s.x += 0.5 * mod(floor(s.y), 2.0);
	vec2 f = fract(s) - vec2(0.5, 0.15);
	float scale = clamp(1.0 - length(f * vec2(1.0, 0.75)) * 1.25, 0.0, 1.0);
	vec3 up = normalize(facing);
	vec3 side = normalize(cross(up, along) + vec3(1e-12));
	vec3 normal = normalize(up - side * f.x * 0.34 + along * (f.y - 0.2) * 0.38 * smoothstep(0.0, 0.2, scale));
	float open = COLOR.r;
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 way = normalize(finale_key_a.xyz - at);
	vec3 light = finale_light(at, normal, open, vec2(1.0), 0.2);
	light += vec3(0.95, 0.66, 0.46) * lit * (0.25 + 0.65 * clamp(dot(normal, view), 0.0, 1.0)) * open * 0.24;
	float gloss = pow(max(dot(normal, normalize(view + way)), 0.0), 34.0);
	float edge = pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 3.0);
	ALBEDO = color * mix(0.7, 1.0, scale) * mix(0.4, 1.0, open);
	EMISSION = ALBEDO * light + finale_key_a_color.rgb * (gloss * 0.10 + edge * 0.02) * open * (0.5 + thread);
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	ROUGHNESS = 0.42;
	SPECULAR = 0.5;
	AO = open;
	AO_LIGHT_AFFECT = 0.5;
}
