shader_type spatial;
// A sauce in a pan, on a flat disc in x and z. It simmers in small quick bubbles while it
// is thin, and in few, slow, large ones as it thickens, which is how to judge it.

uniform vec3 color : source_color = vec3(0.4, 0.12, 0.06);
uniform vec3 froth : source_color = vec3(0.75, 0.42, 0.25);
uniform float boil : hint_range(0.0, 1.0) = 0.0;
uniform float thick : hint_range(0.0, 1.0) = 0.0;
uniform float radius = 0.12;
uniform float swirl = 0.0;

varying vec3 at;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

// How a layer of bubbles tilts the surface, and how much film is there.
vec3 bubbles(vec2 p, float size, float pace, float salt) {
	vec2 cell = floor(p / size);
	vec3 best = vec3(0.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 id = floor(cell + vec2(float(x), float(y)) + 0.5);
			float luck = hash(id + salt);
			float clock = TIME * pace * (0.6 + 0.8 * luck) + luck * 9.0;
			float turn = floor(clock);
			float age = fract(clock);
			if (hash(id + salt + turn * 1.7) > boil * 0.85) {
				continue;
			}
			vec2 middle = (id + 0.25 + 0.5 * vec2(hash(id + turn), hash(id.yx + turn + 4.0))) * size;
			float wide = size * 0.52 * sqrt(age) * (0.55 + 0.45 * luck);
			vec2 off = p - middle;
			float far = length(off) / max(wide, 0.0001);
			if (far < 1.0 && age < 0.94) {
				best = vec3(off / max(wide, 0.0001) * smoothstep(1.0, 0.8, far) * 1.15, smoothstep(0.55, 0.98, far));
			}
		}
	}
	return best;
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	float angle = swirl * (1.0 - length(at.xz) / radius * 0.6);
	vec2 p = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * at.xz;
	vec3 small = bubbles(p, mix(0.011, 0.02, thick), mix(2.6, 0.9, thick), 3.0);
	vec3 large = bubbles(p + 0.31, mix(0.022, 0.044, thick), mix(1.7, 0.45, thick), 11.0);
	vec3 one = large.z + length(large.xy) > 0.0 ? large : small;
	vec2 ripple = vec2(noise(p * 90.0 + TIME * 0.8), noise(p * 90.0 - TIME * 0.7 + 7.0)) - 0.5;
	vec2 tilt = one.xy + ripple * 0.12 * (1.0 - thick * 0.7);
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(vec3(tilt.x, 1.0, tilt.y)), 0.0)).xyz);
	float edge = smoothstep(0.93, 1.0, length(at.xz) / radius);
	float foam = boil * (1.0 - thick) * smoothstep(0.55, 0.75, noise(p * 60.0 + TIME * 0.3)) * 0.35;
	ALBEDO = mix(color, froth, clamp(one.z * 0.45 + foam + edge * 0.25 * boil, 0.0, 1.0));
	ROUGHNESS = mix(0.16, 0.07, thick);
	SPECULAR = 0.6;
}
