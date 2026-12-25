shader_type spatial;
// Rain that stands in the rock. It mirrors the sky and the wall.
render_mode unshaded, shadows_disabled;
#include "purgatorio_sky.gdshaderinc"
#include "p81_livid.gdshaderinc"

uniform sampler2D waves : repeat_enable, filter_linear_mipmap;
uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap;
uniform float wall_at = -2.6; // Where the cliff stands, along x.

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 way = normalize(at - CAMERA_POSITION_WORLD);
	vec2 blow = vec2(0.011, 0.007) * TIME;
	vec2 s = (texture(waves, at.xz * 0.35 + blow).rg + texture(waves, at.zx * 0.83 - blow * 1.7).rg - 1.0) * 0.022;
	vec3 normal = normalize(vec3(s.x, 1.0, s.y));
	vec3 back = reflect(way, normal);
	back.y = abs(back.y);
	vec3 color = purgatorio_sky(back, 1.0);
	if (back.x < -0.02) {
		float far = (wall_at - at.x) / back.x;
		vec3 hit = at + back * far;
		float gray = mix(0.6, level(texture(rock_color, hit.zy * 0.2, 2.0).rgb), 0.3);
		float bed = fract((hit.y + 0.75 * sin(hit.z * 0.16)) / 1.9);
		vec3 stone = livid(hit, gray, 0.4, 0.5 + 0.5 * sin(hit.y * 1.5 + 0.6 * sin(hit.z * 0.4)), 1.0) * mix(1.3, 2.1, sunlit) * (0.45 + 0.65 * smoothstep(0.0, 6.0, hit.y)) * (1.0 - 0.4 * smoothstep(0.08, 0.0, bed));
		color = mix(color, stone, smoothstep(0.0, 0.06, -back.x - 0.02) * smoothstep(60.0, 40.0, hit.y));
	}
	float edge = 0.04 + 0.96 * pow(abs(1.0 - max(dot(-way, normal), 0.0)), 5.0);
	vec3 deep = mix(vec3(0.035, 0.045, 0.065), vec3(0.11, 0.085, 0.06), sunlit);
	ALBEDO = mix(deep, color, clamp(edge * 1.3 + 0.22, 0.0, 1.0));
}
