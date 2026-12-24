shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
// Stars, the furthest trees, and now and then a shooting star.

#include "elsewhere.gdshaderinc"
#include "forest_air.gdshaderinc"

uniform vec3 streak_from = vec3(0.0, 1.0, 0.0);
uniform vec3 streak_to = vec3(1.0, 1.0, 0.0);
uniform float streak = -1.0; // How far across it has come, from 0 to 1.

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float stars(vec3 way, float fine, float rare) {
	// Cells on a cube, so they never bunch up overhead.
	vec3 size = abs(way);
	vec2 at = size.y > max(size.x, size.z) ? way.xz / size.y : size.x > size.z ? way.zy / size.x + 7.0 : way.xy / size.z + 13.0;
	at *= fine;
	vec2 cell = floor(at);
	float luck = hash(cell);
	if (luck < rare) {
		return 0.0;
	}
	vec2 spot = vec2(hash(cell + 3.1), hash(cell + 8.7)) * 0.7 + 0.15;
	float bright = pow(hash(cell + 1.3), 5.0) * 1.8 + 0.18;
	float twinkle = 0.8 + 0.2 * sin(TIME * (1.0 + 3.0 * hash(cell + 5.5)) + luck * 60.0);
	return smoothstep(0.075, 0.0, distance(fract(at), spot)) * bright * twinkle;
}

float treeline(vec3 way, float base, float tall, float wide, float seed) {
	float turn = atan(way.z, way.x) * wide;
	float cell = floor(turn);
	float top = 0.0;
	for (float i = -1.0; i < 2.0; i += 1.0) {
		float luck = hash(vec2(cell + i, seed));
		float across = abs(turn - cell - i - 0.5 - (luck - 0.5) * 0.7);
		float steps = 0.05 * fract(across * 9.0 + luck);
		top = max(top, (0.45 + 0.55 * hash(vec2(cell + i, seed + 4.0))) * (1.0 - across * 1.35) + steps * step(across, 0.7));
	}
	return smoothstep(0.004, -0.004, way.y - base - top * tall);
}

void fragment() {
	float depth = FRAGCOORD.z;
	if (!elsewhere(world, CAMERA_POSITION_WORLD, VIEW_MATRIX, PROJECTION_MATRIX, depth)) {
		discard;
	}
	DEPTH = depth;
	vec3 way = normalize(world - CAMERA_POSITION_WORLD);
	vec3 low = mist(way);
	vec3 color = mix(vec3(0.012, 0.02, 0.042), vec3(0.004, 0.007, 0.018), clamp(way.y, 0.0, 1.0));
	vec3 band = normalize(vec3(0.5, 0.35, -0.8));
	float milky = exp(-pow(dot(way, band) * 3.6, 2.0)) * (0.35 + 0.9 * cloud(way.xz * 5.0 + way.y * 3.0));
	color += vec3(0.022, 0.026, 0.036) * milky;
	color += vec3(0.85, 0.92, 1.0) * (stars(way, 34.0, 0.55) * 1.3 + stars(way, 90.0, 0.55 - milky * 0.3) * 0.35);
	if (streak >= 0.0 && streak <= 1.0) {
		vec3 a = normalize(streak_from);
		vec3 b = normalize(streak_to);
		vec3 side = normalize(cross(a, b));
		vec3 along = normalize(cross(side, a));
		float span = acos(clamp(dot(a, b), -1.0, 1.0));
		float place = atan(dot(way, along), dot(way, a)) / span;
		float off = abs(dot(way, side));
		float tail = smoothstep(streak - 0.45, streak, place) * step(place, streak);
		color += vec3(0.8, 0.95, 1.0) * tail * smoothstep(0.0035 * tail + 0.0004, 0.0, off) * 2.2 * smoothstep(1.0, 0.75, streak);
	}
	color = mix(color, low, exp(-max(way.y, 0.0) * 7.0) * 0.9);
	color = mix(color, low * 0.72, treeline(way, 0.10, 0.16, 17.0, 2.0));
	color = mix(color, low * 0.5, treeline(way, 0.03, 0.17, 11.0, 9.0));
	color = mix(color, low, smoothstep(0.16, -0.02, way.y));
	ALBEDO = color;
}
