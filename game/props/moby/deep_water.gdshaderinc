// The sea on level 53. Nothing draws the water itself: everything works out how much of it lies
// between itself and the eye, and what light reaches it. MobyDeep.water() sets all of these.
// Lengths are in metres. `bed` is the height of the sand.

const int LAMPS = 6;
const vec2 SHAFT = vec2(0.6, 4.2); // Where the last daylight comes down, on the plan
const vec3 LOST = vec3(0.27, 0.112, 0.092); // How much of each color a metre of water takes
const vec3 DARK = vec3(0.0011, 0.0052, 0.0092); // The water below, and the water above
const vec3 DIM = vec3(0.0044, 0.0190, 0.0300);
const vec3 DAY = vec3(0.26, 0.66, 0.74); // What is left of the daylight

uniform float bed = 0.0;
uniform vec4 lamps[6]; // Where each is, and how far it reaches
uniform vec3 lamp_colors[6];
uniform vec4 pulse = vec4(0.0); // A ring of light on the bed: x, z, radius, strength
uniform vec4 swimmer = vec4(0.0, -99.0, 0.0, 0.0); // The player's feet, and how fast they go
uniform sampler2D grain : filter_linear_mipmap, repeat_enable; // Clouds, ripples' slope x and z, a net of light

// The moving net of light. About 0 to 1.
float caustic(vec2 at) {
	float a = texture(grain, at * 0.115 + vec2(TIME * 0.011, TIME * 0.006)).a;
	float b = texture(grain, at * 0.087 + vec2(0.4 - TIME * 0.009, TIME * 0.012)).a;
	return min(a, b) * 2.6;
}

// How much daylight comes down here, before the net.
float day_at(vec3 world) {
	vec2 off = world.xz - SHAFT;
	return exp(-dot(off, off) / 24.0) * (0.55 + 0.09 * (world.y - bed));
}

// All light but the day's on a surface. `lean` is the way most of it comes from.
vec3 lit_by(vec3 world, vec3 normal, out vec3 lean) {
	float up = normal.y * 0.5 + 0.5;
	vec3 light = vec3(0.036, 0.115, 0.148) * (0.4 + 0.6 * up * up);
	lean = vec3(0.0, 0.004, 0.0);
	for (int i = 0; i < LAMPS; i++) {
		vec3 way = lamps[i].xyz - world;
		float away = length(way) + 0.001;
		float near = max(1.0 - away / max(lamps[i].w, 0.01), 0.0);
		if (near > 0.0) {
			way /= away;
			vec3 here = lamp_colors[i] * near * near / (0.35 + away * away * 0.22);
			light += here * (max(dot(normal, way), 0.0) * 0.85 + 0.15);
			lean += way * dot(here, vec3(0.333));
		}
	}
	return light;
}

vec3 kept(float water) {
	return exp(-LOST * water);
}

// The color of the water itself along a line of sight that ends after `far` metres.
vec3 air(vec3 eye, vec3 way, float far) {
	vec3 color = mix(DARK, DIM, smoothstep(-0.5, 0.9, way.y)) * (1.0 - exp(-0.13 * far));
	// The shaft of daylight: how near the line passes to its middle.
	vec2 off = eye.xz - SHAFT;
	float flat_way = dot(way.xz, way.xz) + 0.0001;
	float at = clamp(-dot(off, way.xz) / flat_way, 0.0, far);
	vec2 near = off + way.xz * at;
	float high = clamp((eye.y + way.y * at - bed) / 5.6, 0.0, 1.0);
	float through = min(far, 3.2 / sqrt(flat_way));
	color += DAY * 0.021 * exp(-dot(near, near) / 11.0 - 0.13 * at) * through * (0.35 + 0.9 * high);
	for (int i = 0; i < LAMPS; i++) { // A halo around each lamp
		if (lamps[i].w > 0.0) {
			vec3 to = eye - lamps[i].xyz;
			float b = dot(to, way);
			float h = sqrt(max(dot(to, to) - b * b, 0.0) + 0.05);
			color += lamp_colors[i] * 0.011 * (atan((far + b) / h) - atan(b / h)) / h * exp(-0.16 * max(-b, 0.0));
		}
	}
	return color;
}

// Glow of the small living lights that a ring of sound wakes.
float ringing(vec3 world) {
	float off = length(world.xz - pulse.xy) - pulse.z;
	return pulse.w * exp(-off * off * (off > 0.0 ? 9.0 : 0.8));
}

float speck(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

// Dark colors next to each other show as bands without this.
vec3 dither(vec3 color, vec2 pixel) {
	return max(color * (0.95 + 0.1 * speck(pixel)) + (speck(pixel + 7.0) - 0.5) * 0.00035, vec3(0.0));
}
