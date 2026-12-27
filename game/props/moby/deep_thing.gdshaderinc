// Everything solid on the sea floor. The color is at the corners of the mesh. Corner alpha
// says how far a plant may sway, or how much of something shines.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "deep_water.gdshaderinc"
#ifdef HUNG
#include "deep_through.gdshaderinc"
#endif
#include "deep_rock.gdshaderinc"

uniform vec3 tint = vec3(1.0);
uniform float sway = 0.0; // Metres
uniform float shine = 0.0; // For metal and wet things
uniform vec3 glow = vec3(0.0);
uniform vec4 awake = vec4(0.0); // For patches of living lights: how awake each is
uniform bool patches = false;
uniform bool cliff = false;
uniform float jerk = 0.0; // Shakes a chain

varying vec3 world;
varying vec3 way_up;
varying vec3 lit;
varying vec3 haze;
varying float far;
varying float day;
varying vec3 own;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way_up = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (sway > 0.0) {
		float loose = COLOR.a * sway;
		vec2 push = world.xz - swimmer.xz;
		float near = max(1.0 - length(push) / 1.1, 0.0) * step(abs(world.y - swimmer.y - 1.0), 2.0);
		world.x += (sin(TIME * 0.62 + world.z * 0.9 + world.y * 0.8) + 0.4 * sin(TIME * 0.23 + world.x)) * loose;
		world.z += cos(TIME * 0.51 + world.x * 0.8 + world.y * 0.7) * loose * 0.8;
		world.xz += normalize(push + vec2(0.001)) * near * 0.45 * COLOR.a;
	}
	if (jerk != 0.0) {
		world.x += sin(world.y * 3.1 - TIME * 17.0) * jerk;
		world.z += cos(world.y * 2.3 - TIME * 13.0) * jerk * 0.6;
	}
#ifdef HUNG
	world = below_deck(world, CAMERA_POSITION_WORLD);
	POSITION = through(world, CAMERA_POSITION_WORLD, VIEW_MATRIX, PROJECTION_MATRIX);
#endif
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	vec3 lean;
	lit = lit_by(world, way_up, lean);
	day = day_at(world) * (0.3 + 0.7 * max(way_up.y, 0.0));
	vec3 to = world - CAMERA_POSITION_WORLD;
	far = length(to);
	haze = air(CAMERA_POSITION_WORLD, to / max(far, 0.001), far);
	own = glow * COLOR.a;
	if (patches) {
		float up = COLOR.a;
		int n = int(INSTANCE_CUSTOM.x + 0.5);
		float mine = n == 0 ? awake.x : (n == 1 ? awake.y : (n == 2 ? awake.z : awake.w));
		float run = fract(up * 1.2 - TIME * 0.35 + INSTANCE_CUSTOM.y);
		own = mix(vec3(0.02, 0.30, 0.34), vec3(0.16, 0.12, 0.5), INSTANCE_CUSTOM.z) * up * (0.05 + mine * (0.5 + 1.6 * exp(-run * 5.0)));
	}
	own += vec3(0.02, 0.22, 0.25) * ringing(world) * (sway > 0.0 ? 1.0 : 0.12);
}

void fragment() {
#ifdef HUNG
	if (in_stairwell(world, CAMERA_POSITION_WORLD)) {
		discard;
	}
#endif
	vec3 normal = normalize(way_up) * (FRONT_FACING ? 1.0 : -1.0);
	vec2 flat_at = abs(normal.y) > 0.6 ? world.xz : (abs(normal.x) > abs(normal.z) ? world.zy : world.xy);
	float cloud = texture(grain, flat_at * 1.7).r;
	float fine = texture(grain, flat_at * 7.0).r;
	vec3 base = COLOR.rgb * COLOR.rgb * tint * (0.7 + 1.3 * cloud + 0.8 * fine);
	vec3 light = lit + DAY * day * (0.45 + 1.5 * caustic(world.xz + world.y * 0.3));
	vec3 color = base * light;
	if (cliff) {
		color = rock_color(flat_at, COLOR.rgb * COLOR.rgb * 2.1, light);
	}
	if (shine > 0.0) {
		vec3 eye = normalize(world - CAMERA_POSITION_WORLD);
		float edge = pow(1.0 - abs(dot(eye, normal)), 3.0);
		color += light * shine * (0.15 + edge) * (0.5 + cloud);
	}
	ALBEDO = dither((color + own) * kept(far) + haze, FRAGCOORD.xy);
}
