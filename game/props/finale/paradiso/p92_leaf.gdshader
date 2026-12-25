shader_type spatial;
// The other leaves of the book, painted, with the light coming through where the sun is behind them.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p92_heaven.gdshaderinc"

uniform sampler2D painting : source_color, repeat_enable, filter_linear_mipmap_anisotropic; // Alpha is how much of it is gold.
uniform sampler2D clouds : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 scale = vec2(1.0);
uniform vec2 move = vec2(0.0);
uniform float ghost = 0.35; // How much shows through from the other side.
uniform float strong = 1.0;

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	bool front = FRONT_FACING;
	vec3 n = normalize(front ? facing : -facing);
	vec4 paint = texture(painting, UV * scale + move);
	float wide = texture(clouds, UV * vec2(2.1, 3.3)).g;
	float fine = texture(clouds, UV.yx * vec2(9.0, 7.0)).g;
	vec3 skin = vec3(0.77, 0.78, 0.80) * mix(0.82, 1.1, wide) * mix(0.94, 1.05, fine);
	vec3 color = mix(skin, paint.rgb, (front ? 1.0 : ghost) * strong);
	color *= mix(0.9, 1.08, wide);
	float gold = paint.a * (front ? 1.0 : 0.0) * strong;
	vec2 seen = COLOR.gb;
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	vec3 bent = normalize(n + vec3(wide - 0.5, fine - 0.5, wide - fine) * 0.16);
	vec3 light = finale_light(place, bent, COLOR.r, seen, 0.12);
	float behind = clamp(-dot(n, finale_key_a.xyz), 0.0, 1.0) * seen.x;
	vec3 through = finale_key_a_color.rgb * behind * vec3(0.95, 0.80, 0.58) * 0.62 * (1.0 - gold);
	vec3 to = reflect(-view, bent);
	float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 4.0);
	vec3 mirrored = heaven_soft(to) * COLOR.r;
	vec3 lit = color * light * mix(1.0, 0.5, gold) + color * through + mirrored * (0.07 + edge * 0.25 + 0.25 * (1.0 - gold) * smoothstep(0.55, 0.2, fine) * 0.4);
	lit += color * mirrored * gold * 1.25;
	vec2 rim = min(UV, 1.0 - UV);
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	EMISSION = lit;
}
