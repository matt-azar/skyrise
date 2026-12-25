shader_type spatial;
// Laurel leaves and petals in the wind, always round whoever looks. INSTANCE_CUSTOM is where each one is in its box.
render_mode cull_disabled, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p83_wind.gdshaderinc"

uniform float speed = 3.4; // Meters a second.
uniform float wide = 15.0;

varying vec3 at;
varying flat float kind;
varying flat float shown;

void vertex() {
	vec3 seed = INSTANCE_CUSTOM.xyz;
	kind = INSTANCE_CUSTOM.w;
	vec3 size = vec3(wide, 4.6, wide);
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 wind = p83_wind_way(eye) * speed * (0.75 + 0.5 * kind);
	vec3 moved = seed * size + vec3(sin(TIME * 0.9 + seed.z * 40.0) * 0.5, sin(TIME * 1.3 + seed.x * 50.0) * 0.4 - TIME * 0.12, cos(TIME * 0.8 + seed.y * 40.0) * 0.5);
	// The box goes with the eye, and what leaves it on one side comes in on the other.
	float along = -atan(eye.z, eye.x);
	moved += wind * TIME;
	vec3 q = mod(moved - eye, size) - size * 0.5;
	q.y += 1.0;
	shown = smoothstep(0.5, 0.36, length(q / size)) * smoothstep(0.35, 0.9, length(q));
	float a = TIME * (3.0 + kind * 5.0) + seed.x * 60.0;
	float b = TIME * (2.0 + seed.y * 4.0) + seed.z * 60.0;
	mat3 spin = mat3(vec3(cos(a), sin(a), 0.0), vec3(-sin(a), cos(a), 0.0), vec3(0.0, 0.0, 1.0)) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(b), sin(b)), vec3(0.0, -sin(b), cos(b)));
	at = eye + q + spin * VERTEX * vec3(0.8, 1.0, 0.62) * shown;
	NORMAL = normalize(spin * NORMAL);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
}

void fragment() {
	vec3 color = kind > 0.45 ? vec3(0.16, 0.20, 0.07) : vec3(0.80, 0.62, 0.58);
	vec3 normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	normal = FRONT_FACING ? normal : -normal;
	ALBEDO = color;
	EMISSION = color * finale_light(at, normal, 1.0, vec2(1.0), 0.4);
	ROUGHNESS = 0.6;
}
