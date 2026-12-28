shader_type spatial;
render_mode cull_disabled;
// As b16_bark.gdshader, for the strips that curl away: both of their sides are seen.
// Black lagging that has cracked and lifted like bark. Its pattern runs along each pipe (UV: turns round it, and 0.9 m along).
// Deep in the cracks near a boiler or the channel it still glows a little.
#include "res://game/finale/finale_grain.gdshaderinc"

uniform sampler2D bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float base = -74.0; // The level's floor in the world.
uniform vec3 tint : source_color = vec3(0.62, 0.56, 0.52);

varying vec3 at;

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(finale_grain, (i + f + 0.5) / GRAIN_DOTS, 0.0).r;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vec3(0.0, base, 0.0);
	vec3 along = abs(NORMAL.y) < 0.7 ? normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL)) : vec3(1.0, 0.0, 0.0);
	TANGENT = along;
	BINORMAL = cross(NORMAL, along);
}

void fragment() {
	vec3 skin = texture(bark, UV).rgb;
	float gray = dot(skin, vec3(0.33));
	// Where the bark is gone there is painted canvas in turns, pale and scorched.
	float worn = smoothstep(0.60, 0.66, soft(vec2(UV.x * 3.0, UV.y * 1.6) + floor(at.xz * 0.4) * 3.7) * 0.7 + soft(UV * vec2(9.0, 7.0)) * 0.3);
	float turns = 0.75 + 0.25 * smoothstep(0.0, 0.12, abs(fract(UV.y * 5.0 + UV.x) - 0.5));
	vec3 canvas = vec3(0.20, 0.165, 0.13) * turns * (0.6 + 0.7 * soft(UV * 23.0));
	ALBEDO = mix(tint * gray * (0.35 + 1.2 * gray), canvas, worn);
	ROUGHNESS = mix(0.62, 0.9, worn);
	SPECULAR = 0.4;
	NORMAL_MAP = mix(texture(bumps, UV).xyz, vec3(0.5, 0.5, 1.0), worn * 0.8);
	NORMAL_MAP_DEPTH = 1.5;
	float hot = exp(-max(12.9 - at.x, 0.0) * 0.55) + exp(-min(abs(at.x + 12.9), at.x > -13.6 ? abs(at.z - 27.2) : 9.0) * 1.7) * exp(-at.y * 1.1);
	float deep = smoothstep(0.20, 0.06, gray) * (1.0 - worn);
	EMISSION = vec3(1.0, 0.16, 0.02) * deep * hot * 0.35 * (0.6 + 0.4 * sin(TIME * 0.7 + at.x * 1.7 + at.z));
}
