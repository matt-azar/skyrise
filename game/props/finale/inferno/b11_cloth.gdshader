shader_type spatial;
// Torn cloth that has caught on a stone. It hangs from its upper edge, and lifts as the wind takes it.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "b11_core.gdshaderinc"

uniform vec3 color : source_color = vec3(0.5, 0.45, 0.45);
uniform float wind = 0.1; // From hanging, 0, to straight out, 1.
uniform float seed = 0.0;
uniform float gone = 0.0; // Let go, it dwindles.

varying vec3 at;
varying vec3 facing;

// Where a point of the cloth is, by how far across and down it is, in meters.
vec3 hangs(float x, float l) {
	float lift = mix(0.06, 1.42, wind);
	float fast = mix(1.6, 13.0, wind);
	float beat = sin(TIME * fast - l * 6.5 + seed + x * 2.0) * 0.6 + sin(TIME * fast * 1.63 - l * 10.0 + seed * 3.0) * 0.4;
	float wave = beat * l * mix(0.05, 0.17, wind);
	vec3 down = vec3(0.0, -cos(lift), sin(lift));
	vec3 side = vec3(0.0, sin(lift), cos(lift));
	float fold = sin(x * 17.0 + seed) * 0.035 * smoothstep(0.0, 0.3, l) * (1.0 - 0.5 * wind);
	return vec3(x * (1.0 - 0.18 * l) + 0.05 * sin(l * 4.0 + TIME * 1.3 + seed) * l, 0.0, 0.0) + down * l * (0.93 + 0.07 * beat * wind) + side * (wave + fold);
}

void vertex() {
	float x = VERTEX.x;
	float l = UV.y;
	VERTEX = hangs(x, l);
	NORMAL = normalize(cross(hangs(x, l + 0.02) - VERTEX, hangs(x + 0.02, l) - VERTEX) + vec3(1e-12));
	VERTEX *= 1.0 - gone;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	float torn = UV.y + 0.16 * abs(sin(UV.x * 21.0 + seed)) + 0.09 * sin(UV.x * 57.0 + seed * 2.0);
	if (torn > 1.32 || (length((UV - vec2(0.55, 0.75)) * vec2(1.0, 0.45)) < 0.05)) {
		discard;
	}
	vec3 n = normalize(facing);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	n = dot(n, view) < 0.0 ? -n : n;
	vec3 way = core_way(at);
	vec3 light = finale_light(at, n, 0.8, vec2(0.4, 0.0), 0.2) + core_light(at, n, way);
	light += finale_key_b_color.rgb * clamp(-dot(n, way), 0.0, 1.0) * 0.16; // Some comes through.
	float weave = 0.86 + 0.14 * sin(UV.x * 420.0) * sin(UV.y * 420.0);
	ALBEDO = color * weave;
	ROUGHNESS = 0.95;
	EMISSION = color * weave * light + core_rim(n, view, way) * color * 0.4;
}
