shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
// Frost on the wall of the cold room. It has drawn the sky from the roof of the lot, and one
// more star, which is somewhere else each time.
uniform vec2 traveler = vec2(0.3, 0.6);
varying vec2 at;

float chance(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

float cloud(vec2 p) {
	vec2 i = floor(p), f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(chance(i), chance(floor(i + vec2(1, 0) + 0.5)), f.x), mix(chance(floor(i + vec2(0, 1) + 0.5)), chance(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

// Feathers that grow in from the edges.
float feather(vec2 p) {
	float sum = 0.0;
	for (int i = 0; i < 4; i++) {
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 1.9 + 3.1;
		sum += abs(cloud(p * vec2(1.0, 4.0)) - 0.5) * (1.1 - float(i) * 0.2);
	}
	return sum / 2.2;
}

float star(vec2 p, vec2 place, float size) {
	vec2 d = p - place;
	float r = length(d);
	float a = atan(d.y, d.x);
	float arms = pow(abs(cos(a * 3.0)), 14.0);
	return smoothstep(size, 0.0, r) * (0.25 + arms) + smoothstep(size * 0.22, 0.0, r);
}

float line(vec2 p, vec2 a, vec2 b) {
	vec2 along = b - a;
	float t = clamp(dot(p - a, along) / dot(along, along), 0.06, 0.94);
	return smoothstep(0.006, 0.002, length(p - a - along * t));
}

void vertex() { at = UV; }

void fragment() {
	vec2 p = vec2(at.x * 1.7, 1.0 - at.y);
	float edge = min(min(at.x, 1.0 - at.x) * 1.7, min(at.y, 1.0 - at.y));
	float rime = smoothstep(0.3, 0.0, edge + (cloud(p * 5.0) - 0.5) * 0.18);
	float ice = feather(p * 3.0);
	float haze = 0.16 + rime * (0.35 + ice * 0.6);
	// The Dipper, as Mel paints it
	const vec2 dipper[7] = vec2[](vec2(0.42, 0.72), vec2(0.58, 0.77), vec2(0.7, 0.71), vec2(0.83, 0.66), vec2(0.87, 0.52), vec2(1.06, 0.53), vec2(1.09, 0.69));
	float drawn = 0.0;
	for (int i = 0; i < 7; i++) {
		drawn += star(p, dipper[i], 0.034);
		if (i < 6) { drawn += line(p, dipper[i], dipper[i + 1]) * 0.35; }
	}
	drawn += line(p, dipper[6], dipper[3]) * 0.35;
	for (int i = 0; i < 26; i++) {
		vec2 place = vec2(chance(vec2(float(i), 1.0)) * 1.6 + 0.05, chance(vec2(float(i), 2.0)) * 0.9 + 0.05);
		drawn += star(p, place, 0.008 + 0.014 * chance(vec2(float(i), 3.0))) * 0.8;
	}
	vec2 way = vec2(traveler.x * 1.7, traveler.y);
	float trail = smoothstep(0.012, 0.0, abs(p.y - way.y - (p.x - way.x) * 0.35)) * smoothstep(way.x - 0.32, way.x, p.x) * step(p.x, way.x);
	drawn += star(p, way, 0.045) * 1.3 + trail * 0.4;
	ALBEDO = vec3(0.82, 0.92, 0.97);
	ROUGHNESS = 0.35;
	SPECULAR = 0.7;
	EMISSION = vec3(0.35, 0.5, 0.6) * clamp(drawn, 0.0, 1.0) * 0.35;
	ALPHA = clamp(haze + drawn, 0.0, 0.95) * smoothstep(0.0, 0.16, edge + (cloud(p * 7.0) - 0.5) * 0.12);
}
