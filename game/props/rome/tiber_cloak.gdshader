shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, world_vertex_coords;
// Caesar's cloak, afloat. It rides the same swells as the eyes do.

#include "tiber_waves.gdshaderinc"

uniform vec3 at = vec3(0.0); // In the river.
uniform float turn = 0.0;
uniform float held = 0.0; // Dragged along beside the swimmer.
uniform float bolt = 0.0;
uniform vec3 light_at = vec3(0.0, 4.0, -100.0);
varying vec3 place;
varying float fold;

vec3 cloth(vec2 uv) {
	vec2 flat_at = (uv - 0.5) * vec2(1.7, 2.3) * mix(vec2(1.0), vec2(0.42, 1.0), held);
	float gather = 0.05 * sin(uv.x * 26.0 + sin(uv.y * 5.0) * 2.0) + 0.05 * sin(uv.y * 14.0 + uv.x * 6.0 + clock * 1.3);
	float bulge = 0.24 * exp(-dot(uv - 0.5, uv - 0.5) * 16.0); // What it covers.
	flat_at.x += 0.12 * sin(uv.y * 7.0 + clock * 1.1);
	vec2 round = vec2(cos(turn) * flat_at.x + sin(turn) * flat_at.y, -sin(turn) * flat_at.x + cos(turn) * flat_at.y);
	vec2 p = at.xz + round;
	return vec3(p.x, river(p) + 0.02 + gather + bulge - 0.07 * smoothstep(0.3, 0.5, max(abs(uv.x - 0.5), abs(uv.y - 0.5))), p.y);
}

void vertex() {
	place = cloth(UV);
	vec3 a = cloth(UV + vec2(0.02, 0.0)) - place;
	vec3 b = cloth(UV + vec2(0.0, 0.02)) - place;
	NORMAL = normalize(cross(b, a));
	if (NORMAL.y < 0.0) NORMAL = -NORMAL;
	fold = sin(UV.x * 26.0 + sin(UV.y * 5.0) * 2.0);
	VERTEX = globe_at + (place - eye) * SMALL;
}

void fragment() {
	vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 to_light = normalize(light_at - place);
	float warm = max(dot(up, to_light) * 0.6 + 0.4, 0.0);
	float gleam = pow(max(dot(reflect(normalize(place - eye), up), to_light), 0.0), 20.0);
	// Wet wool: small creases, dark where the water lies in them.
	float crease = sin(UV.x * 71.0 + sin(UV.y * 23.0 + UV.x * 9.0) * 1.6) * 0.5 + sin(UV.y * 57.0 + sin(UV.x * 31.0) * 1.3) * 0.5;
	vec3 color = vec3(0.085, 0.004, 0.008) * (0.45 + 0.55 * up.y) * (0.72 + 0.28 * fold) * (0.82 + 0.18 * crease);
	color += vec3(0.115, 0.012, 0.007) * warm * warm * (0.8 + 0.2 * crease) + vec3(0.9, 0.35, 0.18) * gleam * 0.30 * (0.6 + 0.4 * crease);
	ALBEDO = color * (1.0 + bolt * 2.2) + vec3(0.2, 0.2, 0.26) * bolt * max(up.y, 0.0) * 0.4;
}
