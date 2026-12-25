shader_type spatial;
// Dust that the wind carries low over the ground, in long thin sheets.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "p84.gdshaderinc"

uniform float thick = 0.2;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 along = vec2(dot(at.xz, vec2(0.81, -0.58)), dot(at.xz, vec2(0.58, 0.81)));
	float veil = p84_clouds(vec2(along.x * 0.22 - TIME * 0.32, along.y * 0.9 + UV.y * 1.6)) * 0.6 + p84_clouds(vec2(along.x * 0.75 - TIME * 0.75, along.y * 2.0 + UV.y * 4.0)) * 0.4;
	veil = smoothstep(0.42, 0.85, veil);
	float edges = smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x) * pow(clamp(UV.y, 0.0, 1.0), 1.5) * smoothstep(1.0, 0.6, UV.y); // It is gone before it meets the ground, where its foot would show as a straight line.
	float near = smoothstep(1.2, 4.5, distance(CAMERA_POSITION_WORLD, at));
	vec3 view = normalize(at - CAMERA_POSITION_WORLD);
	vec3 a = finale_key_a_color.rgb * (0.16 + 0.5 * pow(max(dot(view, normalize(finale_key_a.xyz)), 0.0), 4.0));
	vec3 b = finale_key_b_color.rgb * (0.16 + 0.9 * pow(max(dot(view, normalize(finale_key_b.xyz)), 0.0), 4.0));
	ALBEDO = vec3(0.85, 0.8, 0.74) * (finale_sky.rgb * 0.7 + a + b + p84_warm(at, vec3(0.0, 1.0, 0.0)) * 0.5);
	ALPHA = veil * edges * near * thick;
}
