// The weather over Rome, shared by the painted ceiling and the painted horizon.
// `Rome` sets these: how stormy it is, how far the stars show, and a flash of lightning.
uniform float storm : hint_range(0.0, 1.0) = 0.7;
uniform float flash = 0.0;
uniform vec2 flash_at = vec2(0.0);

float hash(vec2 p) {
	p = round(p * 64.0) / 64.0; // Or some cards round one corner two ways, and edges show.
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1.0, 0.0) + 0.5)), f.x), mix(hash(floor(i + vec2(0.0, 1.0) + 0.5)), hash(floor(i + vec2(1.0, 1.0) + 0.5)), f.x), f.y);
}

float clouds(vec2 p) {
	return value(p) * 0.52 + value(p * 2.03 + 7.1) * 0.26 + value(p * 4.1 + 3.7) * 0.14 + value(p * 8.3) * 0.08;
}

float stars(vec2 p) {
	vec2 cell = floor(p);
	float which = hash(cell);
	vec2 middle = vec2(hash(cell + 3.1), hash(cell + 9.7)) * 0.7 + 0.15;
	return step(0.8, which) * smoothstep(0.075 * which, 0.0, length(fract(p) - middle)) * (0.4 + which * 0.8);
}

// Where the painted ceiling meets a painted wall, both fade into this.
const vec3 HAZE = vec3(0.085, 0.092, 0.125);

// The sky at a point on a plane overhead, in meters.
vec3 sky(vec2 at) {
	float cover = clouds(at * 0.16 + TIME * vec2(0.012, 0.005) * (0.4 + storm));
	float thick = smoothstep(0.62 - storm * 0.42, 0.95 - storm * 0.3, cover);
	vec3 clear = vec3(0.022, 0.034, 0.075) + stars(at * 3.2) * vec3(0.85, 0.92, 1.0);
	vec3 cloud = mix(vec3(0.05, 0.06, 0.09), vec3(0.15, 0.155, 0.185), clouds(at * 0.33 - TIME * 0.008));
	vec3 lit = vec3(0.75, 0.82, 1.0) * flash * exp(-distance(at, flash_at) * 0.16) * (0.35 + cover);
	return mix(clear, cloud, thick) + lit;
}

// The painted ceiling at a point, hazy toward the building's outside walls.
vec3 ceiling(vec2 at) {
	vec2 edge = vec2(19.8, 14.8) - abs(at);
	return mix(HAZE * (1.0 + flash), sky(at), smoothstep(0.0, 3.2, min(edge.x, edge.y)));
}
