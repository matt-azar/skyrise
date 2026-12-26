// Wet carved stone, for the people in the mud and for the hound. The points' colors: red is how open a place
// is. On the hound green is tooth and claw, and blue tongue and gum.
#include "b12_wet.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"

uniform vec3 color : source_color = vec3(0.5);
uniform vec3 mud : source_color = vec3(0.16, 0.11, 0.07);
uniform float carved = 0.0; // 1 for people and beasts, which have the marks of figure_carving.gdshaderinc.
uniform float hound = 0.0;
uniform float muddy = 0.0; // How far mud covers what is low or level.
uniform float ground = -100.0; // Where the mud begins, in the world.
uniform float gloss = 1.0;
uniform float gullet = 0.0; // A dull heat in the throat.
uniform vec2 seen = vec2(1.0);
uniform float rim = 0.12;
uniform vec4 wiped = vec4(0.0, 0.0, 0.0, 0.001); // Where a hand has wiped it, in the world, and how wide.
uniform float wiping = 0.0;

varying vec3 at;
varying vec3 facing;
varying vec3 inside;
varying flat vec4 one;
varying vec3 carved_at;
varying vec3 carved_normal;
varying float shape;
varying flat mat3 turn;

void stone(vec3 camera, bool front, vec4 points, mat4 view_matrix, out vec3 albedo, out vec3 emission, out vec3 normal, out float roughness) {
	vec3 n = normalize(front || hound > 0.5 ? facing : -facing);
	vec3 view = normalize(camera - at);
	float far = distance(camera, at);
	float open = points.r;
	// Chisel marks and pores, which fade with distance.
	float fine = exp(-far * 0.09);
	float a = b12_cloud3(inside * 11.0);
	float b = b12_cloud3(inside * 11.0 + vec3(0.35, 0.0, 0.0));
	float c = b12_cloud3(inside * 11.0 + vec3(0.0, 0.0, 0.35));
	vec3 bent = n + vec3(a - b, 0.0, a - c) * mix(0.55, 0.2, carved) * fine;
	float strands = 0.5;
	if (hound > 0.5) { // Hairs, cut into the locks, finer and finer as the eye comes near.
		float bare = 1.0 - max(points.g, points.b);
		vec3 q = inside + (vec3(a, b, c) - 0.5) * 0.05; // They don't run quite straight.
		vec3 along = mix(vec3(1.0, 1.0, 0.13), vec3(1.0, 0.13, 1.0), smoothstep(0.55, 0.8, abs(n.z)));
		float sum = 0.0;
		float whole = 0.0;
		for (int i = 0; i < 3; i++) {
			float many = i == 0 ? 24.0 : i == 1 ? 75.0 : 210.0;
			float shown = exp(-far * (i == 0 ? 0.05 : i == 1 ? 0.12 : 0.32));
			if (shown < 0.04) {
				break;
			}
			vec3 p = q * along * many;
			float h = b12_cloud3(p);
			vec3 slope = vec3(h - b12_cloud3(p + vec3(0.45, 0.0, 0.0)), 0.0, 0.0) + (along.y > 0.5 ? vec3(0.0, h - b12_cloud3(p + vec3(0.0, 0.45, 0.0)), 0.0) : vec3(0.0, 0.0, h - b12_cloud3(p + vec3(0.0, 0.0, 0.45))));
			bent += slope * (i == 0 ? 0.9 : 1.15) * shown * bare;
			sum += h * shown;
			whole += shown;
		}
		strands = mix(0.5, sum / max(whole, 0.001), bare);
	}
	bent = normalize(bent);
	float soft = b12_cloud3(inside * 2.3) * 0.6 + a * 0.4;
	vec3 base = color;
	if (hound * points.g > 0.01) { // Horn: grained lengthwise, stained by the mud and dark where it leaves the toe.
		float grain = b12_cloud3(inside * vec3(26.0, 15.0, 2.2) + (vec3(a, b, c) - 0.5) * 0.5);
		vec3 horn = mix(vec3(0.1, 0.068, 0.042), vec3(0.4, 0.34, 0.24), smoothstep(0.25, 0.75, grain * 0.6 + soft * 0.4) * smoothstep(0.3, 1.0, points.g));
		base = mix(base, horn, clamp(points.g, 0.0, 1.0));
	}
	base = mix(base, vec3(0.075, 0.018, 0.014), points.b * hound);
	base *= mix(0.65, 1.2, soft) * mix(0.3, 1.0, max(open, carved * 0.7));
	float worn = 1.0;
	float grit = 0.5;
	if (carved > 0.5) {
		vec3 made = figure_worked(base, carved_at, normalize(front ? carved_normal : -carved_normal), turn, open, shape, far, one.z, bent, worn);
		grit = clamp(dot(made, vec3(1.0)) / max(dot(base, vec3(1.0)), 0.001) * 0.55, 0.0, 1.0);
		base = made;
	}
	base *= mix(1.0, smoothstep(0.12, 0.85, strands) * 2.0, exp(-far * 0.12)); // Dark between the hairs, gray at their tips.
	// Mud on what lies low, and washed into the hollows.
	float patch_ = b12_cloud3(inside * vec3(3.1, 2.1, 3.1) + 4.0) * 0.62 + mix(a, 0.2 + (1.0 - grit) * 0.7, carved * 0.7) * 0.38;
	float dirt = muddy * smoothstep(mix(0.42, 0.47, carved), mix(0.66, 0.57, carved), patch_ + 0.42 * smoothstep(0.42, 0.0, at.y - ground) + (1.0 - open) * 0.3 - 0.08 + max(muddy - 1.0, 0.0));
	dirt *= 1.0 - wiping * smoothstep(wiped.w, wiped.w * 0.6, distance(at, wiped.xyz) + (soft - 0.5) * 0.05);
	base = mix(base, mud * mix(0.7, 1.2, soft), clamp(dirt, 0.0, 0.93));
	// Rain runs down it in threads.
	float run = b12_cloud(vec2((at.x + at.z) * 13.0, at.y * 1.4 + TIME * 0.9 + soft * 2.0));
	float film = gloss * mix(0.55, 1.0, smoothstep(0.4, 0.75, run));
	film *= mix(1.0, 0.35 + 0.9 * worn, carved);
	vec3 light = finale_light(at, bent, open, seen * one.xy, 0.22);
	float edge = pow(1.0 - clamp(dot(bent, view), 0.0, 1.0), 4.0);
	vec3 shine = b12_air(at, reflect(-view, bent)) * (0.07 + 0.38 * edge) * film * open * smoothstep(0.1, 0.7, strands + 0.2);
	// Small lights that the rain strikes from it.
	vec2 spot = (abs(n.y) > 0.6 ? at.xz : vec2(at.x + at.z, at.y)) * 24.0;
	float beat = TIME * 5.0 + b12_grain(floor(spot)) * 9.0;
	float hit = step(0.965, b12_grain(floor(spot) + floor(beat) * 1.7)) * smoothstep(0.3, 0.05, length(fract(spot) - 0.5)) * (1.0 - fract(beat));
	shine += (finale_key_a_color.rgb * 0.05 + finale_sky.rgb * 0.8) * hit * clamp(n.y + 0.4, 0.0, 1.0) * open * fine * gloss * 0.6;
	albedo = base;
	emission = base * light + shine + finale_key_a_color.rgb * rim * edge * open * seen.x * one.x * (0.35 + 0.65 * clamp(dot(-view, normalize(finale_key_a.xyz - at)), 0.0, 1.0)) * 0.6;
	emission += vec3(0.16, 0.018, 0.006) * gullet * points.b * hound * 0.55;
	emission += b12_haze(camera, at);
	normal = normalize((view_matrix * vec4(bent, 0.0)).xyz);
	roughness = mix(0.7, 0.24, film);
}
