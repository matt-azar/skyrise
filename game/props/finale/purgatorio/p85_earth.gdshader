shader_type spatial;
// The turned earth in the ring. `hole` opens it in the middle, `mound` closes it over the fruit, `wet` is the water on it.
#include "res://game/finale/finale_light.gdshaderinc"
#include "p85_sun.gdshaderinc"

uniform sampler2D soil : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D soil_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float hole = 0.0;
uniform float mound = 0.0;
uniform float wet = 0.0;
uniform float heave = 0.0; // The ground lifting where the trunk comes.

varying vec3 at;
varying vec2 flat_at;

float rise(vec2 p) {
	float r = length(p) * (1.0 + 0.10 * sin(atan(p.y, p.x + 0.0001) * 3.0 + 1.0));
	float h = hole * (0.075 * exp(-(r - 0.33) * (r - 0.33) * 100.0) - 0.17 * smoothstep(0.25, 0.10, r));
	h += mound * 0.085 * exp(-pow(abs(r / 0.24), 2.0));
	return h + heave * 0.22 * exp(-pow(abs(r / 0.9), 2.0));
}

void vertex() {
	flat_at = VERTEX.xz;
	float e = 0.02;
	float h = rise(flat_at);
	vec3 n = vec3(rise(flat_at + vec2(e, 0.0)) - h, 0.0, rise(flat_at + vec2(0.0, e)) - h) / -e;
	VERTEX.y += h;
	NORMAL = normalize(NORMAL + n);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = flat_at * 1.1;
	vec3 paint = texture(soil, uv).rgb * vec3(0.42, 0.46, 0.50) * 0.62;
	vec2 bump = texture(soil_normal, uv).xy * 2.0 - 1.0;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz + vec3(bump.x, 0.0, bump.y) * 0.9);
	float r = length(flat_at);
	float fresh = max(hole, mound) * smoothstep(0.52, 0.30, r); // What was just dug is darker.
	float damp = clamp(wet * smoothstep(0.75, 0.25, r + bump.x * 0.08), 0.0, 1.0);
	paint *= mix(1.0, 0.6, max(fresh * 0.8, damp));
	float open = 1.0 - hole * 0.72 * smoothstep(0.26, 0.08, r);
	float seen = sunlight(at + n * 0.03, 0.06, 1) * mix(1.0, 0.45, hole * smoothstep(0.24, 0.10, r));
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 light = mix(finale_ground.rgb, finale_sky.rgb, n.y * 0.5 + 0.5) * open * open + finale_key_a_color.rgb * seen * clamp(dot(n, sun_way) * 1.1 + 0.05, 0.0, 1.0);
	light += finale_key_b_color.rgb * max(dot(n, finale_key_b.xyz), 0.0) * open;
	ALBEDO = paint;
	ROUGHNESS = mix(0.95, 0.4, damp);
	SPECULAR = 0.2;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	EMISSION = paint * light + finale_key_a_color.rgb * seen * damp * pow(max(dot(n, normalize(view + sun_way)), 0.0), 40.0) * 0.16;
}
