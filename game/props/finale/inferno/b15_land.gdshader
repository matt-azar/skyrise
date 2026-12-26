shader_type spatial;
// The ground, the walls of Dis and the vault, in the light of the fires. It takes what finale_rock.gdshader takes.
#include "b15_fire.gdshaderinc"
#include "res://game/finale/finale_three.gdshaderinc"

uniform sampler2D rock_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D second_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D second_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 second_tint : source_color = vec4(1.0);
uniform float bright = 1.0;
uniform float meters = 3.0;
uniform float second_meters = 2.0;
uniform float depth = 1.0;
uniform float shine = 0.0;
uniform float iron = 0.0; // Plates and rivets, on the walls and the vault.
uniform float keyed = 1.0; // How much of the key lights it takes.
uniform float gray = 0.0; // Takes the color out of the rock.

const float LOW_ROUGH = 16.0; // How far off the picture of bumps is read on Low, in meters.

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 w = three_sides(n);
	bvec3 shown = three_shown(w);
	vec3 p = place / meters;
	vec3 near = three(rock_color, p, w, shown);
	float away = distance(CAMERA_POSITION_WORLD, place);
	vec3 far = finale_detail > 0.0 ? three(rock_color, p.zxy * 0.23 + 0.37, w.zxy, shown.zxy)
			: b15_soft_three(rock_color, p.zxy * 0.23 + 0.37, w.zxy, away * 0.46 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * meters));
	float wide = dot(far, vec3(0.333));
	near = mix(near, vec3(dot(near, vec3(0.333))), gray);
	vec3 color = near * mix(vec3(0.45), vec3(1.7), smoothstep(0.2, 0.75, wide)) * tint.rgb * bright;
	vec3 bent = n;
	if (finale_detail > 0.0 || b15_within(away, LOW_ROUGH)) { // On Low only what is near.
		bent += depth * three_bend(rock_normal, p, w, shown) * (finale_detail > 0.0 ? 1.0 : smoothstep(LOW_ROUGH, LOW_ROUGH * 0.6, away));
	}
	float gloss = 1.0;
	if (iron > 0.0) {
		// Along the wall and up it.
		vec3 q = place - origin;
		float along = abs(n.y) > 0.75 ? q.x : atan(q.x / 35.0, (-6.0 - q.z) / 44.0) * 39.6;
		vec2 cell = vec2(along / 1.65, q.y / 1.13);
		cell.x += 0.5 * mod(floor(cell.y), 2.0);
		vec2 in_cell = fract(cell);
		vec2 off = min(in_cell, 1.0 - in_cell) * vec2(1.65, 1.13);
		float seam = min(off.x, off.y);
		float id = fract(sin(dot(floor(cell), vec2(41.3, 17.7))) * 4375.5);
		vec3 east = normalize(cross(vec3(0.0, 1.0, 0.0), n) + vec3(0.0001));
		float seen_near = smoothstep(46.0, 14.0, away);
		if (seen_near > 0.0 && seam < 0.15) {
			vec2 row = vec2(fract((off.x < off.y ? q.y : along) / 0.19) - 0.5, (seam - 0.075) / 0.19);
			float rivet = smoothstep(0.24, 0.17, length(row));
			vec2 slope = rivet * row * 5.0 * seen_near;
			bent += (off.x < off.y ? east * slope.y + vec3(0.0, slope.x, 0.0) : east * slope.x + vec3(0.0, slope.y, 0.0)) * 0.7;
		}
		bent += (east * (id - 0.5) + vec3(0.0, fract(id * 7.0) - 0.5, 0.0)) * 0.16; // No two plates lie quite alike.
		color *= mix(1.0, 0.25, smoothstep(0.03, 0.012, seam)) * mix(0.75, 1.25, id);
		color = mix(color, color * vec3(0.55, 0.5, 0.5), smoothstep(0.35, 0.75, far.r * 1.6));
		gloss = 0.4 + 0.8 * id;
	}
	bent = normalize(bent);
	float open = COLOR.r;
	vec4 there = b15_there(place);
	vec3 light = finale_light(place, bent, open, COLOR.gb * keyed, 0.12) + b15_light_of(there, place, bent, open);
	float glint = 0.0;
	if (shine > 0.0) {
		vec3 view = (CAMERA_POSITION_WORLD - place) / max(away, 0.001);
		vec3 way = normalize(there.xyz + vec3(0.0, 0.0001, 0.0));
		glint = pow(max(dot(bent, normalize(view + way)), 0.0), 22.0) * there.w * gloss;
	}
	// Between the plates of the ground it still burns.
	float ember = 1.0 - COLOR.a;
	float hot = 0.0;
	if (ember > 0.1) {
		float beat = 0.7 + 0.3 * sin(TIME * 0.9 + place.x * 1.7 + sin(place.z * 1.3) * 2.0);
		hot = smoothstep(0.35, 0.95, ember + (wide - 0.5) * 0.5) * beat * fires;
	}
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
	AO = open;
	AO_LIGHT_AFFECT = 0.5;
	EMISSION = color * light + b15_red(there.w) * glint * shine * open + mix(vec3(0.9, 0.05, 0.004), vec3(1.0, 0.28, 0.04), hot) * hot * 1.7;
}
