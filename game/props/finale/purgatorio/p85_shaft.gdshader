shader_type spatial;
// Shafts of the low sun between the leaves: sheets of air that lie along its light and ask the map where it falls.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p85_sun.gdshaderinc"

uniform float strength = 0.05;
varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec2 side = abs(UV * 2.0 - 1.0);
	vec3 way = at - CAMERA_POSITION_WORLD;
	float far = length(way);
	float fade = pow(abs(max(1.0 - side.x * side.x, 0.0) * max(1.0 - side.y * side.y, 0.0)), 2.6) * smoothstep(0.12, 0.45, abs(dot(facing, way / far))) * smoothstep(0.8, 3.0, far);
	if (fade < 0.002) {
		discard;
	}
	float dust = 0.75 + 0.25 * sin(at.x * 2.1 + TIME * 0.2) * sin(at.y * 1.7 - TIME * 0.15);
	float toward = 0.35 + 1.3 * pow(clamp(dot(way / far, sun_way), 0.0, 1.0), 2.0);
	ALBEDO = finale_key_a_color.rgb * sunlight(at, 0.05, 1) * fade * dust * toward * strength;
}
