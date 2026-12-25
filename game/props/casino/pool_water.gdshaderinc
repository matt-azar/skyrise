// The Oasis Deck's pool. The water itself is never drawn: whatever lies in it works out how
// much of it is in the way, which needs neither the depth nor the screen texture and so costs
// little. CasinoPoolBasin sets `ground`, `rings`, `lamps` and `gold`.
//
// Heights count from the floor of level 63, as in tools/floors/casino_pool.py.

uniform float ground = 252.0;
uniform float lamps = 1.0;
uniform float gold = 0.0; // The night the comet comes back, the lamps turn gold.
uniform vec4 rings[8]; // x, z, seconds since it began, strength
uniform sampler2D net_picture : filter_linear_mipmap, repeat_enable;
uniform sampler2D wave_picture : filter_linear_mipmap, repeat_enable;
uniform sampler2D sky_picture : filter_linear_mipmap, repeat_enable;

const vec3 LOW = vec3(12.45, 1.25, 0.35);
const vec3 HIGH = vec3(17.72, 3.9, 9.65);
const float TOP = 3.9;
const vec3 LOSS = vec3(0.30, 0.055, 0.035); // For each meter. Red goes first.
const vec3 DEEP = vec3(0.010, 0.17, 0.25); // What far water looks like
const vec3 LAMPS[6] = vec3[](vec3(13.1, 3.42, 4.33), vec3(12.72, 3.42, 8.04), vec3(14.11, 3.42, 9.58), vec3(16.45, 3.42, 8.14), vec3(17.66, 3.42, 4.74), vec3(16.41, 3.42, 1.82)); // The same as in pool_basin.gd

vec3 lamp_color() {
	return mix(vec3(0.62, 0.95, 1.0), vec3(1.5, 0.95, 0.35), gold) * lamps;
}

// The net of light on the bottom, about 1 on average.
float net(vec2 at, float blur) {
	float a = textureLod(net_picture, at * 0.27 + vec2(0.013, 0.019) * TIME, blur).r;
	float b = textureLod(net_picture, at.yx * 0.31 + vec2(-0.017, 0.011) * TIME + 0.37, blur).r;
	float line = min(a, b);
	return line * line * 5.5 + 0.35;
}

// How the surface leans, as (dh/dx, dh/dz).
vec2 lean(vec2 at) {
	vec2 a = texture(wave_picture, at * 0.17 + vec2(0.011, 0.007) * TIME).rg - 0.5;
	vec2 b = texture(wave_picture, at.yx * 0.36 + vec2(-0.013, 0.021) * TIME).gr - 0.5;
	vec2 sum = (a + b) * 0.13;
	for (int i = 0; i < 8; i++) {
		if (rings[i].w > 0.0) {
			vec2 way = at - rings[i].xy;
			float away = length(way);
			float d = away - rings[i].z * 0.95;
			float age = rings[i].z;
			sum += way / max(away, 0.02) * sin(d * 17.0) * exp(-d * d * (9.0 / (1.0 + age))) * rings[i].w * exp(-age * 0.75) / (0.6 + away) * smoothstep(0.0, 0.08, away);
		}
	}
	return sum;
}

// Meters of water on the line from the eye to a point.
float water_between(vec3 from, vec3 to) {
	vec3 way = to - from;
	way = mix(way, vec3(0.00001), lessThan(abs(way), vec3(0.00001)));
	vec3 a = (LOW - from) / way;
	vec3 b = (HIGH - from) / way;
	vec3 near = min(a, b);
	vec3 far = max(a, b);
	float start = max(max(near.x, near.y), max(near.z, 0.0));
	float end = min(min(far.x, far.y), min(far.z, 1.0));
	return max(end - start, 0.0) * length(way);
}

// What is left of a color after so much water, with the water's own glow.
vec3 through(vec3 color, float water) {
	float hidden = 1.0 - exp(-water * 0.115);
	return color * exp(-LOSS * water) * (1.0 - hidden * 0.5) + DEEP * mix(vec3(1.0), vec3(3.0, 0.8, 0.35), gold * 0.6) * hidden * (0.35 + 0.65 * lamps);
}

vec3 lamp_light(vec3 at, vec3 normal) {
	float sum = 0.0;
	for (int i = 0; i < 6; i++) {
		vec3 to = LAMPS[i] - at;
		float away = length(to);
		sum += max(dot(normal, to / away) * 0.75 + 0.25, 0.0) / (away * away + 0.5);
	}
	return lamp_color() * sum;
}

// Light on something under water, from the deck and from the lamps.
vec3 light_under(vec3 at, vec3 normal, float blur) {
	float down = max(TOP - at.y, 0.0);
	float lines = net(at.xz * 1.5 + at.y * vec2(0.5, 0.3), blur + max(1.0 - down, 0.0) * 1.5);
	vec3 over = vec3(0.62, 0.66, 0.85) * exp(-LOSS * down) * (0.3 + 0.7 * (normal.y * 0.5 + 0.5)) * mix(1.0, lines, 0.8);
	return over * 0.45 + lamp_light(at, normal) * mix(1.0, lines, 0.4) * 0.95;
}

// The painted night over the deck. `at` counts from this pool's ground; the ceiling is at 9.15.
vec3 night(vec2 at, float shimmer) {
	vec3 star = texture(sky_picture, at / 8.0).rgb;
	vec3 color = mix(vec3(0.010, 0.022, 0.085), vec3(0.030, 0.045, 0.135), smoothstep(0.35, 0.8, star.b));
	float blink = 0.75 + 0.25 * sin(TIME * 1.3 + at.x * 9.0 + at.y * 13.0);
	return color + (star.r * vec3(0.55, 0.6, 0.8) + star.g * vec3(1.3, 1.2, 1.0) * blink) * shimmer;
}
