shader_type spatial;
// Letters cut into stone, or raised and gilded, from a picture of them. Only the letters are
// drawn. Their edges are bent toward or away from the light, so they read as carved.
render_mode depth_draw_never, shadows_disabled;
#include "finale_light.gdshaderinc"

uniform sampler2D words : repeat_disable, filter_linear_mipmap_anisotropic; // White on black.
uniform vec2 size = vec2(1.0); // In meters.
uniform vec3 color : source_color = vec3(0.6);
uniform float raised = -1.0; // 1 stands out, -1 is cut in.
uniform float edge = 0.0022; // How wide the slope at the edge of a letter is, in meters.
uniform float steep = 1.1;
uniform float roughness : hint_range(0.0, 1.0) = 0.8;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform float shine = 0.0;
uniform float faint = 0.03; // What can be read of them without any light.
uniform vec2 seen = vec2(1.0);
uniform float shown : hint_range(0.0, 1.0) = 1.0; // At 0 the stone is blank.

varying vec3 at;
varying mat3 turn;

float ink(vec2 uv) {
	return texture(words, uv).r;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	turn = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
}

void fragment() {
	vec2 slope = vec2(0.0);
	float near = 0.0;
	for (int i = 0; i < 8; i++) {
		float angle = float(i) * 0.7854;
		vec2 way = vec2(cos(angle), sin(angle));
		float there = ink(UV + vec2(way.x, -way.y) * edge / size);
		slope += way * there;
		near += there * 0.125;
	}
	vec3 normal = normalize(turn * normalize(vec3(-slope * raised * steep, 1.0)));
	// The near wall of a cut keeps the light from its bottom.
	vec3 way = finale_key_a.w < 0.0 ? finale_key_a.xyz : finale_key_a.xyz - at;
	vec2 over = normalize(way * turn + vec3(0.0, 0.0, 0.001)).xy;
	float open = raised > 0.0 ? 1.0 : mix(0.45, 1.0, ink(UV + vec2(over.x, -over.y) * edge * 1.6 / size)) * mix(1.0, 0.8, near);
	vec3 light = finale_light(at, normal, open, seen, 0.1);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float glint = pow(max(dot(normal, normalize(view + normalize(way))), 0.0), 24.0) * shine * (finale_key_a.w < 0.0 ? 1.0 : clamp(1.0 - length(way) / max(finale_key_a.w, 0.01), 0.0, 1.0));
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	ROUGHNESS = roughness;
	METALLIC = metal;
	EMISSION = color * light + color * finale_key_a_color.rgb * glint * seen.x + color * faint;
	ALPHA = smoothstep(0.3, 0.7, ink(UV)) * shown;
}
