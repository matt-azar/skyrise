shader_type spatial;
// Katydid's shadow where the sun's own shadows don't reach: 45 m from the camera and beyond.
// Each point of ground looks back toward the sun, and is dark if she is in the way.
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, ambient_light_disabled, cull_disabled;

uniform sampler2D heights : filter_linear, repeat_disable;
uniform float size = 615.0;
uniform vec3 middle;
uniform vec3 ship; // Level with her waist.
uniform vec3 sun_at;
uniform float strength = 1.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at.y = middle.y + textureLod(heights, (at.xz - middle.xz) / size + 0.5, 0.0).r + 0.04;
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 lifted = at + (eye - at) * 0.035; // Clear of the coarser land far away.
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(lifted, 1.0);
}

float bar(vec2 p, vec2 a, vec2 b, float wide, float soft) {
	vec2 along = b - a;
	float t = clamp(dot(p - a, along) / dot(along, along), 0.0, 1.0);
	return 1.0 - smoothstep(wide - soft, wide + soft, length(p - a - along * t));
}

float block(vec2 p, vec2 middle_of, vec2 half_size, float soft) {
	vec2 q = abs(p - middle_of) - half_size;
	return 1.0 - smoothstep(-soft, soft, max(q.x, q.y));
}

void fragment() {
	vec3 to_sun = normalize(sun_at);
	float along = dot(ship - at, to_sun);
	vec3 off = at + to_sun * along - ship;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to_sun));
	vec2 p = vec2(dot(off, side), dot(off, cross(to_sun, side)));
	float soft = 0.08 + along * 0.0055; // The sun is half a degree wide.
	float dark = max(block(p, vec2(0.0, -0.85), vec2(1.9, 0.75), soft), block(p, vec2(0.0, 1.05), vec2(1.45, 1.35), soft));
	vec2 q = vec2(abs(p.x), p.y);
	dark = max(dark, bar(q, vec2(1.5, -0.4), vec2(3.3, -2.7), 0.13, soft));
	dark = max(dark, bar(q, vec2(0.0, -0.4), vec2(0.0, -2.7), 0.16, soft));
	dark *= step(0.0, along) * strength;
	dark *= smoothstep(30.0, 40.0, length(CAMERA_POSITION_WORLD - at)); // Nearer, the sun does it.
	ALBEDO = mix(vec3(1.0), vec3(0.07, 0.075, 0.09), dark);
}
