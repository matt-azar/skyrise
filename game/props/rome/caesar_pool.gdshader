shader_type spatial;
render_mode blend_mix, depth_draw_opaque;
// The pool in the atrium, with rain falling into it as hard as the storm is.
uniform float rain = 0.7;
uniform float flash = 0.0;
varying vec2 at;

vec2 hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

vec2 rings(vec2 p, float size, float speed, float seed) {
	vec2 cell = floor(p / size);
	vec2 push = vec2(0.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 c = floor(cell + vec2(float(x), float(y)) + 0.5);
			vec2 luck = hash(c + seed);
			float beat = TIME * speed + luck.x * 7.0;
			vec2 now = hash(c + seed + floor(beat) * 3.7);
			float age = fract(beat);
			vec2 way = p - (c + 0.2 + 0.6 * now) * size;
			float away = length(way);
			float ring = away - age * size * 0.9;
			push += way / max(away, 0.001) * sin(ring * 95.0) * exp(-ring * ring * 900.0) * (1.0 - age) * step(luck.y, rain * 1.2);
		}
	}
	return push;
}

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	vec2 push = rings(at, 0.34, 1.1, 1.0) + rings(at, 0.23, 1.4, 9.0) * 0.8;
	push += 0.12 * vec2(sin(at.x * 5.0 + TIME * 0.7), cos(at.y * 6.0 - TIME * 0.6));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(push.x * 0.4, 1.0, push.y * 0.4)), 0.0)).xyz);
	ALBEDO = vec3(0.02, 0.06, 0.07);
	EMISSION = vec3(0.02, 0.035, 0.05) * (1.0 + 2.0 * abs(push.x + push.y)) + vec3(0.16, 0.19, 0.26) * flash * (0.4 + abs(push.x));
	ROUGHNESS = 0.06;
	METALLIC = 0.1;
	SPECULAR = 0.8;
	ALPHA = 0.78;
}
