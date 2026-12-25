shader_type spatial;
// Whoever is in Malebolge: lead, or lead under gilding. A crowd's own data say how much of the two
// lights reaches each, how it differs, and how much leaf it has. Alone it uses `seen` and `gilt`.
render_mode cull_disabled, fog_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "b17_ditch.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec3 color : source_color = vec3(0.4);
uniform vec3 leaf : source_color = vec3(0.46, 0.325, 0.15);
uniform float gilt = 0.0; // From 0 to 1.
uniform bool many = false;
uniform vec2 seen = vec2(1.0);
uniform float rim = 0.35; // Light along the outline, as in an engraving.
uniform float sheen = 0.25; // Of bare lead or wet skin.
uniform bool lead_within = false; // The back of its surfaces is bare lead.
uniform vec3 glow : source_color = vec3(0.0);
uniform float grains = 1.0; // More for giants.
uniform float drown = -1000.0; // Below this height it is black with pitch.

varying vec3 own;
varying vec3 at;
varying vec3 facing;
varying vec3 local_normal;
varying vec3 local_place;
varying float shape;
varying flat vec4 mine;

float grain(vec3 p) {
	return fract(sin(dot(p, vec3(12.99, 78.23, 37.72))) * 43758.55);
}

float cloud(vec3 p) {
	if (grain_is_read()) {
		return grain_read_3(p);
	}
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(grain(i), grain(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(grain(floor(i + vec3(0, 1, 0) + 0.5)), grain(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y);
	float high = mix(mix(grain(floor(i + vec3(0, 0, 1) + 0.5)), grain(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(grain(floor(i + vec3(0, 1, 1) + 0.5)), grain(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y);
	return mix(low, high, f.z);
}

void vertex() {
	mine = many ? INSTANCE_CUSTOM : vec4(seen, 0.5, gilt);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_normal = NORMAL;
	local_place = VERTEX * grains;
	shape = figure_open(NORMAL, UV2, CUSTOM0.xy).w;
	own = VERTEX * grains + mine.z * 37.0;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float open = COLOR.r;
	vec3 n = normalize((FRONT_FACING ? facing : -facing) + vec3(0.0, 0.0002, 0.0));
	float far = distance(CAMERA_POSITION_WORLD, at);
	bool low_card = finale_detail < 0.25;
	// On Low noise finer than the dots of the screen is left out for its middle value.
	float soft = cloud(own * 4.0) * 0.5;
	soft += (low_card && far > 45.0 ? 0.5 : cloud(own * 15.0)) * 0.32;
	soft += (low_card && far > 12.0 ? 0.5 : cloud(own * 47.0)) * 0.18;
	// Hammered, so that the light breaks on it.
	float fine = max(exp(-far * 0.12) - mix(0.3, 0.0, finale_detail), 0.0) / mix(0.7, 1.0, finale_detail);
	vec3 dent = vec3(0.0);
	if (fine > 0.0) {
		dent = vec3(cloud(own * 21.0) - 0.5, cloud(own * 21.0 + 7.3) - 0.5, cloud(own * 21.0 + 3.1) - 0.5);
	}
	vec3 bent = normalize(n + dent * mix(0.25, 0.55, mine.w) * fine);
	// The chisel's marks, wear and dirt that all the finale's people have.
	vec3 carved = normalize(FRONT_FACING ? local_normal : -local_normal);
	vec3 plain = carved;
	float gloss;
	float metallic = 0.0;
	vec3 rock;
	if (low_card && many && far > 40.0) {
		// On Low the far crowd is a few dots each: the same without the pictures.
		float hollow = max(-shape, 0.0);
		rock = 0.925 * mix(vec3(1.0), vec3(0.30, 0.26, 0.22), clamp(grime * (hollow * 1.1 + (1.0 - open) * 0.75 - 0.035), 0.0, 0.92)) * (1.0 + wear * max(shape, 0.0) * 0.7);
		gloss = clamp(1.0 - hollow - (1.0 - open) * 0.6, 0.0, 1.0);
	} else {
		rock = figure_carving(vec3(1.0), 0.0, open, shape, local_place, vec3(0.0, 1.0, 0.0), far, mine.z, carved, gloss, metallic);
	}
	bent = normalize(bent + mat3(MODEL_MATRIX) * (carved - plain) / max(length(MODEL_MATRIX[1].xyz), 0.01) * mix(1.0, 0.5, mine.w));
	float left = smoothstep(0.0, 0.14, mine.w * 1.25 - 0.47 + (soft - 0.5) * 1.1 + (open - 0.6) * 0.25) * step(0.01, mine.w);
	left = max(left, (1.0 - COLOR.a) * smoothstep(0.2, 0.4, soft));
	if (lead_within && !FRONT_FACING) {
		left *= 1.0 - step(0.5, COLOR.a);
	}
	vec3 base = mix(color * mix(0.65, 1.3, soft) * mix(0.78, 1.2, mine.z), leaf * mix(0.6, 1.2, soft), left) * mix(0.12, 1.0, open) * rock * 1.15;
	float black = smoothstep(0.35, 0.0, at.y - drown + (soft - 0.5) * 0.7);
	base = mix(base, vec3(0.012, 0.010, 0.009), black);
	vec3 low;
	if (low_card) {
		vec3 way;
		vec3 ditch = ditch_near(at, way);
		low = ditch_on(ditch, way, bent);
	} else {
		low = ditch_light(at, bent);
	}
	vec3 light = finale_light(at, bent, open, mine.xy * vec2(1.0 / (1.0 + 3.0 * dot(low, vec3(0.4))), 1.0), 0.15) + low * open;
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 way_a = normalize(finale_key_a.xyz - at);
	vec3 way_b = normalize(finale_key_b.xyz - at);
	float fall_b = pow(clamp(1.0 - pow(abs(distance(finale_key_b.xyz, at) / max(finale_key_b.w, 0.01)), 2.0), 0.0, 1.0), 2.0);
	float tight = mix(20.0, 30.0, max(left, black));
	float shiny = pow(max(dot(bent, normalize(view + way_a)), 0.0), tight) * mine.x;
	float shiny_b = pow(max(dot(bent, normalize(view + way_b)), 0.0), tight) * mine.y * fall_b;
	float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	vec3 polish = mix(vec3(sheen), leaf * 2.2, left) * mix(1.0, gloss, 0.7) + black * 0.35;
	// Leaf mirrors what is around it more than it takes the light.
	vec3 back = reflect(-view, bent);
	vec3 around = mix(finale_ground.rgb * 0.5 + low * 0.4, finale_sky.rgb * 1.2, smoothstep(-0.3, 0.7, back.y))
			+ finale_key_a_color.rgb * 0.30 * pow(max(dot(back, way_a), 0.0), 3.0) * mine.x + finale_key_b_color.rgb * 0.85 * pow(max(dot(back, way_b), 0.0), 7.0) * mine.y * fall_b;
	ALBEDO = base * 0.4 * exp(-far * 0.03);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = mix(0.8, 0.4, max(left, black));
	SPECULAR = 0.3;
	AO = open;
	AO_LIGHT_AFFECT = 0.6;
	vec4 before = pit_air(CAMERA_POSITION_WORLD, at);
	EMISSION = mix(glow * open + base * light * mix(1.0, 0.30, left) * (FRONT_FACING ? 1.0 : 0.35) + leaf * around * left * rock * open * open * mix(0.35, 1.0, soft) * (FRONT_FACING ? 0.85 : 0.2) + open * polish * (finale_key_a_color.rgb * shiny + finale_key_b_color.rgb * shiny_b + low * 0.2 * left)
			+ open * edge * rim * (finale_key_a_color.rgb * (0.25 + mine.x) * 0.5 * smoothstep(-0.4, 0.5, dot(n, way_a)) + low * 0.8) * mix(vec3(0.6), leaf, left), before.rgb, before.a);
}
