// The light and mist of the forest in room 2513, shared by everything in it.

const vec3 MOON = vec3(-0.52, 0.5, -0.69); // Toward it.
const vec3 MOONLIGHT = vec3(0.30, 0.40, 0.56);
const vec3 SKYLIGHT = vec3(0.075, 0.105, 0.15);
const vec3 EARTHLIGHT = vec3(0.02, 0.028, 0.03);

float hash(vec2 p) {
	p = round(p * 64.0) / 64.0; // Or some cards round one corner two ways, and edges show.
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float soft_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

float cloud(vec2 p) {
	return soft_noise(p) * 0.5 + soft_noise(p * 2.1 + 7.3) * 0.3 + soft_noise(p * 4.3 + 1.7) * 0.2;
}

// What the mist looks like in a direction: paler toward the moon.
vec3 mist(vec3 way) {
	float moonward = max(dot(normalize(way.xz + 1e-5), normalize(MOON.xz)), 0.0);
	return mix(vec3(0.021, 0.034, 0.046), vec3(0.085, 0.115, 0.14), moonward * moonward * 0.8 + 0.08);
}

// Mist fills the wood thinly and lies thicker in a low, drifting layer.
const float LAYER = 0.85;

float mist_share(vec3 world, vec3 eye, float ground) {
	vec3 way = world - eye;
	float far = length(way);
	float low = exp(-max(world.y - ground, 0.0) * 0.16);
	float thin = far * far * 0.0011 * (0.35 + low) + far * 0.012 * low;
	// How much of the way to here runs through the low layer.
	float top = ground + LAYER;
	float down = max(eye.y - world.y, 0.05);
	float share = clamp((top - world.y) / down, 0.0, 1.0);
	vec2 at = mix(world.xz, eye.xz, share * 0.5);
	vec2 drift = vec2(TIME * 0.06, TIME * 0.025);
	float puff = smoothstep(0.35, 0.8, cloud(at * 0.33 + drift) * 0.75 + cloud(at * 0.95 - drift * 1.7) * 0.4);
	thin += min(far * share, 9.0) * share * (0.05 + 0.42 * puff);
	return 1.0 - exp(-thin);
}

vec3 night_light(vec3 normal) {
	return mix(EARTHLIGHT, SKYLIGHT, normal.y * 0.5 + 0.5) + MOONLIGHT * max(dot(normal, normalize(MOON)), 0.0) * 0.5;
}
