shader_type spatial;
render_mode unshaded;
// Bronze, polished once. It gives back the light of the room, and never who is in it.
uniform float polish : hint_range(0.0, 1.0) = 0.0;
varying vec3 world;
varying vec3 out_way;

float hash(vec2 p) {
	p = round(p * 64.0) / 64.0; // Or some cards round one corner two ways, and edges show.
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1.0, 0.0) + 0.5)), f.x), mix(hash(floor(i + vec2(0.0, 1.0) + 0.5)), hash(floor(i + vec2(1.0, 1.0) + 0.5)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_way = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 at = (UV - 0.5) * 2.0;
	float stain = value(at * 5.0 + world.z) * 0.6 + value(at * 13.0) * 0.4;
	vec3 up = normalize(out_way + vec3(value(at * 3.0) - 0.5, value(at * 3.0 + 9.0) - 0.5, value(at * 3.0 + 4.0) - 0.5) * 0.14);
	vec3 ray = reflect(normalize(world - CAMERA_POSITION_WORLD), up);
	vec3 there = world + ray / max(abs(ray.x), 0.15) * 7.0; // The wall across the way
	vec3 room = mix(vec3(0.030, 0.022, 0.016), vec3(0.10, 0.11, 0.14), smoothstep(-0.1, 0.7, ray.y));
	for (int i = 0; i < 4; i++) { // Torches, a long way in
		vec2 off = vec2(there.z - (float(i) * 3.1 - 1.0), there.y - (world.y + 1.0));
		room += vec3(1.0, 0.50, 0.18) * 0.16 / (dot(off, off) * mix(1.0, 2.2, polish) + 0.45) * (0.9 + 0.1 * sin(TIME * 7.0 + float(i) * 2.0));
	}
	float dull = mix(0.45 + 0.45 * stain, 1.0, polish);
	vec3 bronze = mix(vec3(0.60, 0.42, 0.24), vec3(0.95, 0.70, 0.42), polish);
	float brushed = 0.92 + 0.08 * value(vec2(length(at) * 90.0, atan(at.y, at.x) * 2.0));
	vec3 color = room * bronze * dull * brushed * 1.25;
	color = mix(color, vec3(0.035, 0.055, 0.042), smoothstep(0.62, 0.8, stain) * (1.0 - polish) * 0.7); // Verdigris
	color += vec3(0.27, 0.145, 0.05) * polish * (0.55 + 0.45 * smoothstep(0.9, -0.6, length(at + vec2(0.35, 0.45)))) * brushed; // Bright metal, warm from the torches
	ALBEDO = color * mix(0.55, 1.0, smoothstep(1.0, 0.86, length(at)));
}
