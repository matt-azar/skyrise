// The club's pool, worked out the same way by its tiles, its surface, the windows
// of the gallery and the swimmer's eyes. The water itself is never drawn: each
// works out how much of it lies in the way. GymPool sets all of these.
//
// Heights here count from the floor of the lowest storey, as in tools/floors/gym_kit.py.

uniform float ground = 72.0;
uniform float clock = 0.0;
uniform float murk = 1.0; // Less through goggles and with clean filters.
uniform float lamps = 1.0;
uniform vec3 lamp_color : source_color = vec3(0.72, 0.93, 1.0);
uniform vec3 above_color : source_color = vec3(1.0, 0.95, 0.86); // Light from the hall.
uniform float above = 1.0;
uniform float waves = 0.0; // Height of the wave machine's waves, in meters.
uniform vec4 rings[20]; // x, z, seconds since it began, strength.
uniform sampler2D net_picture : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wave_picture : filter_linear_mipmap_anisotropic, repeat_enable;

const vec3 LOW = vec3(10.6, 0.0, -12.5);
const vec3 HIGH = vec3(18.1, 3.88, 12.5);
const float TOP = 3.88;
const vec3 LOSS = vec3(0.21, 0.034, 0.022); // For each meter. Red goes first.
const vec3 LAMPS[8] = vec3[](
	vec3(18.04, 2.5, -10.0), vec3(18.04, 2.5, -5.0), vec3(18.04, 2.7, 0.0), vec3(18.04, 3.25, 5.0),
	vec3(18.04, 3.25, 9.5), vec3(10.66, 3.25, 4.0), vec3(10.66, 3.25, 8.5), vec3(14.35, 1.9, -12.44));

// Clear water still has its color.
float tint() {
	return 0.55 + 0.45 * murk;
}

float bottom_at(float z) {
	return mix(0.28, 2.68, clamp((z + 3.0) / 6.0, 0.0, 1.0));
}

// The net of light on the bottom, about 1 on average.
float net(vec2 at, float blur) {
	float a = textureLod(net_picture, at * 0.27 + vec2(0.013, 0.019) * clock, blur).r;
	float b = textureLod(net_picture, at.yx * 0.31 + vec2(-0.017, 0.011) * clock + 0.37, blur).r;
	float line = min(a, b);
	return line * line * 5.5 + 0.35;
}

// How far the wave machine lifts the surface. GymPool.swell() is the same.
float swell(vec2 at) {
	return waves * (sin(at.y * 1.15 + clock * 2.1) * 0.62 + sin(at.y * 2.3 + at.x * 0.7 + clock * 3.1) * 0.25
			+ sin(at.x * 1.3 - clock * 1.4) * 0.13);
}

// How the surface leans, as (dh/dx, dh/dz).
vec2 lean(vec2 at) {
	vec2 a = texture(wave_picture, at * 0.145 + vec2(0.011, 0.007) * clock).rg - 0.5;
	vec2 b = texture(wave_picture, at.yx * 0.31 + vec2(-0.013, 0.021) * clock).gr - 0.5;
	vec2 sum = (a + b) * (0.13 + waves * 1.1);
	sum.y += waves * (0.72 * cos(at.y * 1.15 + clock * 2.1) + 0.57 * cos(at.y * 2.3 + at.x * 0.7 + clock * 3.1));
	for (int i = 0; i < 20; i++) {
		if (rings[i].w > 0.0) {
			vec2 way = at - rings[i].xy;
			float away = length(way);
			float d = away - rings[i].z * 0.95;
			float age = rings[i].z;
			sum += way / max(away, 0.02) * sin(d * 17.0) * exp(-d * d * (9.0 / (1.0 + age))) * rings[i].w
					* exp(-age * 0.75) / (0.6 + away) * smoothstep(0.0, 0.08, away);
		}
	}
	return sum;
}

// Meters of water on the line between two points.
float water_between(vec3 from, vec3 to) {
	vec3 way = to - from;
	vec3 flat_way = mix(way, vec3(0.00001), lessThan(abs(way), vec3(0.00001)));
	vec3 a = (LOW - from) / flat_way;
	vec3 b = (HIGH - from) / flat_way;
	vec3 near = min(a, b);
	vec3 far = max(a, b);
	float start = max(max(near.x, near.y), max(near.z, 0.0));
	float end = min(min(far.x, far.y), min(far.z, 1.0));
	return max(end - start, 0.0) * length(way);
}

// Light from the lamps under water on something there.
vec3 lamp_light(vec3 at, vec3 normal) {
	float sum = 0.0;
	for (int i = 0; i < 8; i++) {
		vec3 to = LAMPS[i] - at;
		float away = length(to);
		sum += max(dot(normal, to / away) * 0.85 + 0.15, 0.0) / (away * away + 0.35) * exp(-away * 0.09);
	}
	return lamp_color * lamps * sum * 1.25;
}

// Light that reaches a tile under water from above and from the lamps.
vec3 light_under(vec3 at, vec3 normal, float blur) {
	float down = max(TOP - at.y, 0.0);
	float up = normal.y * 0.5 + 0.5;
	float lines = net(at.xz + at.y * vec2(0.35, 0.21), blur + max(1.0 - down, 0.0) * 1.5);
	vec3 over = above_color * above * exp(-LOSS * down * 1.4) * (0.25 + 0.75 * up) * mix(1.0, lines, 0.8);
	// The lamps shimmer too, but softer.
	return over * 0.42 + lamp_light(at, normal) * mix(1.0, lines, 0.35);
}

// The color a glazed tile of the basin has at a point.
vec3 tile_color(vec3 at, vec3 normal, float width) {
	vec3 white = vec3(0.80, 0.86, 0.86);
	vec3 cobalt = vec3(0.012, 0.085, 0.42);
	vec2 plan = abs(normal.y) > 0.5 ? at.xz : abs(normal.x) > 0.5 ? at.zy : at.xy;
	vec2 cell = plan / 0.15;
	vec2 edge = abs(fract(cell) - 0.5) * 0.15;
	float grout = smoothstep(0.0685, 0.0735, max(edge.x, edge.y)) * clamp(0.028 / max(width, 0.0001), 0.0, 1.0);
	vec2 id = floor(cell);
	float shade = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
	float blue = 0.0;
	float e = max(width, 0.002);
	float lane = min(min(abs(at.x - 11.85), abs(at.x - 14.35)), abs(at.x - 16.85));
	if (normal.y > 0.5) {
		blue = (1.0 - smoothstep(0.125 - e, 0.125 + e, lane)) * (1.0 - smoothstep(10.5 - e, 10.5 + e, abs(at.z)));
		blue = max(blue, (1.0 - smoothstep(0.5 - e, 0.5 + e, lane)) * (1.0 - smoothstep(0.125 - e, 0.125 + e, abs(abs(at.z) - 10.375))));
		// Where the bottom starts to fall, and where it stops.
		blue = max(blue, (1.0 - smoothstep(0.06 - e, 0.06 + e, abs(abs(at.z) - 3.0))) * 0.8);
	} else {
		blue = smoothstep(3.55 - e, 3.55 + e, at.y);
		if (abs(normal.z) > 0.5) { // The cross at the end of each lane
			blue = max(blue, (1.0 - smoothstep(0.125 - e, 0.125 + e, lane)) * step(0.6, at.y));
			blue = max(blue, (1.0 - smoothstep(0.4 - e, 0.4 + e, lane)) * (1.0 - smoothstep(0.1 - e, 0.1 + e, abs(at.y - 3.05))));
		}
	}
	vec3 color = mix(white, cobalt, blue) * (0.9 + 0.2 * shade);
	return mix(color, mix(vec3(0.62, 0.68, 0.68), cobalt * 1.6, blue), grout * 0.8);
}

// How much of what lies behind some water is hidden by it, and the glow of the
// water itself. `color` gets the glow, ready to add; the return value hides.
float haze(vec3 from, vec3 to, float water, out vec3 color) {
	vec3 way = normalize(to - from);
	float hidden = 1.0 - exp(-water * 0.075 * murk);
	float high = clamp((from.y + way.y * min(water, 6.0) * 0.5) / TOP, 0.0, 1.0);
	color = (vec3(0.006, 0.075, 0.16) * above * 0.8 + vec3(0.004, 0.10, 0.23) * lamps) * mix(0.55, 1.2, high) * hidden;
	// Each lamp lights the water around it.
	float halo = 0.0;
	for (int i = 0; i < 8; i++) {
		vec3 to_lamp = LAMPS[i] - from;
		float along = dot(to_lamp, way);
		float off = sqrt(max(dot(to_lamp, to_lamp) - along * along, 0.0)) + 0.12;
		halo += (atan((water - along) / off) + atan(along / off)) / off * exp(-max(along, 0.0) * 0.12);
	}
	color += lamp_color * vec3(0.55, 0.95, 1.0) * halo * lamps * 0.011 * (0.4 + 0.6 * murk);
	return hidden;
}
