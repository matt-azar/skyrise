// The numbered corridor's own light. Everything in it repeats every BAY meters
// and darkens with distance from the camera, so a jump of one bay cannot be seen.

const float BAY = 3.6;
const float X0 = -19.8;
const float NORTH = -7.5;
const float SOUTH = -5.3;
const float HIGH = 2.6;

uniform sampler2D floor_picture : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ceiling_picture : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_picture : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plaster_picture : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plaster_bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float base_y = 0.0; // The floor's height in the world.
uniform int shift = 0;

float fade(float away) {
	return exp(-max(away - 3.0, 0.0) * 0.105);
}

// Light from the panels of the three nearest bays, plus what the room gives back.
vec3 light_at(vec3 p, vec3 n) {
	float bay = floor((p.x - X0) / BAY);
	float sum = 0.0;
	for (float k = -2.0; k <= 2.0; k += 1.0) {
		vec3 way = vec3(X0 + (bay + k + 0.5) * BAY, HIGH + 0.05, (NORTH + SOUTH) * 0.5) - p;
		float far2 = dot(way, way);
		way /= sqrt(far2);
		sum += max(dot(n, way), 0.0) * max(way.y, 0.0) / (far2 + 0.35);
	}
	vec3 bounce = mix(vec3(0.30, 0.265, 0.21), vec3(0.27, 0.27, 0.25), clamp(n.y * 0.5 + 0.5, 0.0, 1.0));
	return vec3(0.96, 0.94, 0.84) * sum * 3.4 + bounce * 1.1;
}

float panel(vec2 at) { // Whether a point of the ceiling is a light.
	float x = mod(at.x - X0, BAY) - BAY * 0.5;
	return step(abs(x), 0.6) * step(abs(at.y - (NORTH + SOUTH) * 0.5), 0.15);
}

vec3 wall_color(vec3 p) {
	vec3 paint = vec3(0.66, 0.59, 0.44);
	if (p.y < 0.09) {
		return vec3(0.045, 0.031, 0.021);
	}
	if (p.y < 0.985) {
		return texture(wood_picture, vec2((p.x + p.z) / 1.2, -p.y)).rgb;
	}
	if (p.y < 1.03) {
		return vec3(0.25, 0.175, 0.095);
	}
	return paint * texture(plaster_picture, vec2(p.x, -p.y) / 1.2).rgb * 1.09;
}

int door_kind(int n, int north) { // 0 dark, 1 warm, 2 cool, 3 warm with somebody's coat.
	if (north == 1 && (n == 3 || n == 6 || n == 9 || n == 13)) {
		return 1;
	}
	int turn = (n * 7 + north * 3 + (n / 5) * 2) % 9;
	return turn == 1 ? 1 : (turn == 3 ? 2 : (turn == 7 ? 3 : 0));
}

// Frosted glass, seen in the pane's own 0 to 1.
vec3 glass_color(int kind, vec2 uv) {
	float grain = fract(sin(dot(floor(uv * vec2(90.0, 130.0)), vec2(12.9898, 78.233))) * 43758.5453) * 0.05;
	if (kind == 0) {
		return vec3(0.115, 0.135, 0.125) * (0.85 + 0.3 * uv.y) + grain * 0.12;
	}
	vec3 hue = kind == 2 ? vec3(0.40, 0.56, 0.55) : vec3(0.95, 0.60, 0.27);
	float glow = 0.55 + 0.5 * smoothstep(1.1, 0.2, distance(uv, vec2(0.6, 0.85)));
	if (kind == 3) {
		float pole = smoothstep(0.045, 0.01, abs(uv.x - 0.36)) * step(uv.y, 0.86);
		float coat = smoothstep(0.24, 0.12, abs(uv.x - 0.36 - 0.03 * sin(uv.y * 5.0)) * (1.25 - uv.y * 0.55)) * smoothstep(0.78, 0.7, uv.y);
		glow *= 1.0 - 0.72 * max(pole, coat);
	}
	return hue * glow * 0.8 + grain;
}
