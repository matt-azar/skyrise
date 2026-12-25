shader_type spatial;
// The page: vellum under white silver leaf, with what is written flat on it in ink and lapis. What
// stands up from it is p92_gold. Its map has ink, lapis, how open a place is, and the sun on it.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p92_heaven.gdshaderinc"

uniform sampler2D page_map : repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic; // Marble, for the clouds in it.
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D second_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic; // Skin.
uniform sampler2D second_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 player = vec3(0.0, -100.0, 0.0);
uniform vec4 word_light = vec4(0.0); // The middle of the new word and how bright it is.

varying vec3 place;
varying vec3 facing;

vec3 chance(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec2 at = UV * vec2(88.0, 88.0) + vec2(-37.0, -57.0); // In meters.
	vec4 map = texture(page_map, UV);
	vec2 inside = smoothstep(vec2(-0.004), vec2(0.004), UV) * smoothstep(vec2(1.004), vec2(0.996), UV);
	map = mix(vec4(0.0, 0.0, 1.0, 1.0), map, inside.x * inside.y);
	float near = exp(-distance(CAMERA_POSITION_WORLD, place) * 0.06);
	float ink = smoothstep(0.12, 0.75, map.r) * 0.9 * mix(1.0, 1.0, near);
	float lapis = smoothstep(0.35, 0.65, map.g);
	// The lines a scribe rules before writing. Birds sit on them.
	float line = abs(fract((at.y - 24.0) / 2.35 + 0.5) - 0.5) * 2.35;
	float thin = max(fwidth(at.y), 0.012);
	float ruled = smoothstep(0.03 + thin, 0.02, line) * step(-25.2, at.x) * step(at.x, 34.0) * step(at.y, 25.0);
	vec2 post = abs(vec2(at.x + 24.6, at.x - 33.4));
	float thin_x = max(fwidth(at.x), 0.012);
	ruled = max(ruled, smoothstep(0.03 + thin_x, 0.02, min(post.x, post.y)));
	ruled *= clamp(0.05 / max(thin, thin_x), 0.25, 1.0);
	vec3 n = normalize(facing);
	vec3 right = normalize(vec3(1.0, 0.0, 0.0) - n * n.x + vec3(0.0001));
	vec3 down = cross(right, n);
	// Skin and its veins.
	float wide = texture(rock_color, at / 23.0).g;
	float fine = texture(rock_color, at.yx / 5.3 + 0.3).g;
	vec3 skin = texture(second_color, at / 1.1).rgb;
	vec2 pores = texture(second_normal, at / 0.9).xy * 2.0 - 1.0;
	vec2 waves = texture(rock_normal, at / 9.0).xy * 2.0 - 1.0;
	// Leaves of silver, laid in rows, each a little apart from the next in tone and tilt.
	vec2 grid = at / 1.45 + vec2(floor(at.y / 1.45) * 0.41, 0.0);
	vec3 own = chance(floor(grid));
	vec2 on = fract(grid);
	float soft = clamp(1.5 - max(fwidth(grid.x), fwidth(grid.y)) * 2.2, 0.0, 1.0);
	own = mix(vec3(0.5), own, soft);
	float lap = smoothstep(0.035, 0.0, min(on.x, on.y)) * soft;
	float worn = smoothstep(0.50, 0.72, fine * 0.42 + own.z * 0.22 + lap * 0.25 + (1.0 - wide) * 0.42 - 0.08);
	float silver = (1.0 - worn * 0.8) * (1.0 - lapis);
	vec3 vellum = vec3(0.74, 0.735, 0.71) * mix(0.86, 1.1, wide) * mix(0.93, 1.05, skin.g);
	vec3 leaf = vec3(0.80, 0.83, 0.89) * mix(0.915, 1.05, own.x) * mix(0.9, 1.06, wide);
	vec3 color = mix(vellum, leaf, silver);
	color = mix(color, vec3(0.42, 0.47, 0.62), lap * 0.35 * silver);
	vec3 blue = mix(vec3(0.009, 0.026, 0.135), vec3(0.03, 0.085, 0.36), smoothstep(0.35, 0.7, fine * 0.6 + wide * 0.4));
	color = mix(color, blue, lapis);
	color = mix(color, vec3(0.10, 0.13, 0.33), ruled * 0.62 * (1.0 - lapis));
	color = mix(color, vec3(0.022, 0.036, 0.14), ink);
	vec3 bent = normalize(n + right * (pores.x * 0.10 * near + waves.x * 0.07 + (own.x - 0.5) * 0.06 * silver) + down * (pores.y * 0.10 * near + waves.y * 0.07 + (own.y - 0.5) * 0.06 * silver));
	float open = COLOR.r * map.b;
	vec2 seen = vec2(COLOR.g * map.a, COLOR.b);
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	bool back = dot(n, view) < -0.12; // Not FRONT_FACING: the sheet's points run the other way.
	if (back) {
		bent = -bent;
		n = -n;
		silver *= 0.25;
		color = vec3(0.74, 0.73, 0.70) * mix(0.8, 1.05, wide);
	}
	vec3 light = finale_light(place, bent, open, seen, 0.08);
	vec3 through = finale_key_a_color.rgb * clamp(-dot(bent, finale_key_a.xyz), 0.0, 1.0) * seen.x * vec3(0.55, 0.47, 0.36) * 0.6;
	vec3 to = reflect(-view, bent);
	float edge = pow(1.0 - clamp(dot(bent, view), 0.0, 1.0), 5.0);
	vec3 mirrored = heaven_soft(to) * mix(open * open, open, 0.35);
	vec3 half_way = normalize(view + finale_key_a.xyz);
	float spot = pow(max(dot(bent, half_way), 0.0), 70.0) * seen.x;
	float gloss = silver * 0.34 + lapis * 0.10 + (1.0 - silver) * 0.05 + edge * 0.35;
	vec3 lit = color * (light + through) * (1.0 - silver * 0.22) + mirrored * gloss * mix(vec3(1.0), color * 1.15, 0.4) + finale_key_a_color.rgb * spot * (silver * 0.35 + lapis * 0.2);
	// Gilded edges of the sheet.
	float rim = min(min(at.x + 49.0, 74.0 - at.x), min(at.y + 68.0, 78.0 - at.y));
	float gilt = smoothstep(0.42, 0.34, rim);
	lit = mix(lit, vec3(0.80, 0.50, 0.15) * (light * 0.8 + heaven_soft(to) * 0.7 * open), gilt);
	// A page glows softly round the word that was written on it.
	vec3 from = place - word_light.xyz;
	lit += color * vec3(1.0, 0.80, 0.42) * word_light.w * exp(-dot(from * vec3(0.05, 0.1, 0.16), from * vec3(0.05, 0.1, 0.16)) * 1.0) * (0.35 + 0.65 * map.b);
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	EMISSION = lit;
}
