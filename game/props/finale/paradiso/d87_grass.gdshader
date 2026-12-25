shader_type spatial;
// The turf's grass and flowers, which all lean up to the light. A tuft's own phase is in its place.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

uniform vec3 root : source_color = vec3(0.05, 0.12, 0.04);
uniform vec3 tip : source_color = vec3(0.4, 0.62, 0.2);
uniform float tall = 0.3;
uniform bool petals = false; // Colors are in the points.
uniform bool leaves = false; // Leaves on a stem: `root` and `tip` are dark and light ones.

varying vec3 at;
varying float up;
varying float tone;
varying vec3 facing;
varying vec4 paint;

void vertex() {
	paint = COLOR;
	vec3 base = MODEL_MATRIX[3].xyz;
	tone = fract(sin(dot(base.xz + base.y, vec2(12.9, 78.2))) * 43758.5);
	up = clamp(VERTEX.y / tall, 0.0, 1.0);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = sin(TIME * 0.8 + base.x * 0.7 + base.z * 0.9) + 0.5 * sin(TIME * 1.9 + base.z * 2.3 + tone * 6.0);
	float bend = (leaves ? 0.012 : 0.05) * up;
	at += vec3(wave, 0.0, wave * 0.6) * bend;
	at.y += up * up * (leaves ? 0.0 : 0.05 + 0.03 * sin(TIME * 0.6 + base.z * 0.5)); // Drawn upward.
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0));
}

void fragment() {
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 n = normalize(facing);
	n *= sign(dot(n, view));
	vec3 color = petals ? paint.rgb : mix(root, tip * mix(0.7, 1.25, tone), leaves ? mix(0.35, 1.0, tone) : up);
	vec3 soft = petals || leaves ? normalize(n + vec3(0.0, 0.5, 0.0)) : normalize(vec3(0.0, 1.0, 0.0) + view * 0.3);
	float open = petals ? 1.0 : mix(0.55, 1.0, up);
	vec3 light = finale_light(at, soft, open, vec2(1.0), 0.45);
	// Light comes through what is thin.
	vec3 way = normalize(finale_key_b.xyz - at);
	light += finale_key_b_color.rgb * pow(max(dot(-view, way), 0.0), 2.0) * 0.35 * open;
	ALBEDO = vec3(0.0);
	float gloss = leaves ? pow(max(dot(n, normalize(view + way)), 0.0), 22.0) * 0.12 : 0.0;
	EMISSION = color * light + gloss * finale_key_b_color.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
