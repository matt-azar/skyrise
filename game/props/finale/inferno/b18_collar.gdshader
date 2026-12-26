shader_type spatial;
// Ice and snow that have gathered round a neck, or along the lip of a gap. The points' alpha is how much lies there: at its edge it thins out
// in crystals, so that no outline shows on the lake.
render_mode unshaded, shadows_disabled, depth_draw_never;
#include "res://game/finale/finale_light.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic; // Snow.
uniform sampler2D frost : repeat_enable, filter_linear_mipmap_anisotropic;

uniform vec2 seen = vec2(0.6, 0.9); // How much of the level's two key lights reaches it.
uniform float snowy = 1.0; // At 0 it is clear ice.
uniform vec3 thin : source_color = vec3(0.58, 0.735, 0.82); // Where little lies.
uniform vec3 tint : source_color = vec3(0.86, 0.925, 0.98);

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(MODEL_MATRIX) * NORMAL;
}

void fragment() {
	vec4 rime = texture(frost, at.xz / 1.9);
	vec4 fine = texture(frost, at.xz / 0.55 + 0.4);
	vec3 normal = normalize(facing + vec3((rime.r - 0.35) * 0.5, 0.001, (fine.r - 0.35) * 0.5));
	vec3 light = finale_light(at, normal, COLOR.r, seen, 0.35);
	float lies = COLOR.a * 1.35 - 0.55 * (1.0 - clamp(rime.r * 0.8 + fine.r * 0.7 + rime.b * 0.3, 0.0, 1.0)) * (1.0 - COLOR.a * 0.7);
	vec3 snow = texture(rock_color, at.xz / 1.1).rgb * tint * (0.82 + 0.45 * rime.r);
	ALBEDO = mix(thin, snow, smoothstep(0.3, 0.8, lies)) * light;
	ALPHA = smoothstep(0.0, 0.75, lies) * (0.97 - 0.04 * (1.0 - snowy));
}
