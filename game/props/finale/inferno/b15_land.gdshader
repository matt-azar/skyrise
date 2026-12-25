shader_type spatial;
// The ground, the walls of Dis and the vault, in the light of the fires. It takes what finale_rock.gdshader takes.
#include "b15_fire.gdshaderinc"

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

varying vec3 place;
varying vec3 facing;

vec3 three(sampler2D from, vec3 p, vec3 w) {
	return texture(from, p.zy).rgb * w.x + texture(from, p.xz).rgb * w.y + texture(from, p.xy).rgb * w.z;
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 p = place / meters;
	vec3 near = three(rock_color, p, w);
	vec3 far = three(rock_color, p.zxy * 0.23 + 0.37, w.zxy);
	float wide = dot(far, vec3(0.333));
	near = mix(near, vec3(dot(near, vec3(0.333))), gray);
	vec3 color = near * mix(vec3(0.45), vec3(1.7), smoothstep(0.2, 0.75, wide)) * tint.rgb * bright;
	vec2 bump_x = texture(rock_normal, p.zy).xy * 2.0 - 1.0;
	vec2 bump_y = texture(rock_normal, p.xz).xy * 2.0 - 1.0;
	vec2 bump_z = texture(rock_normal, p.xy).xy * 2.0 - 1.0;
	vec3 bent = n + depth * (vec3(0.0, bump_x.y, bump_x.x) * w.x + vec3(bump_y.x, 0.0, bump_y.y) * w.y + vec3(bump_z.x, bump_z.y, 0.0) * w.z);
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
		vec2 row = vec2(fract((off.x < off.y ? q.y : along) / 0.19) - 0.5, (seam - 0.075) / 0.19);
		float rivet = smoothstep(0.24, 0.17, length(row));
		float seen_near = smoothstep(46.0, 14.0, distance(CAMERA_POSITION_WORLD, place));
		vec3 east = normalize(cross(vec3(0.0, 1.0, 0.0), n) + vec3(0.0001));
		vec2 slope = rivet * row * 5.0 * seen_near;
		bent += (off.x < off.y ? east * slope.y + vec3(0.0, slope.x, 0.0) : east * slope.x + vec3(0.0, slope.y, 0.0)) * 0.7;
		bent += (east * (id - 0.5) + vec3(0.0, fract(id * 7.0) - 0.5, 0.0)) * 0.16; // No two plates lie quite alike.
		color *= mix(1.0, 0.25, smoothstep(0.03, 0.012, seam)) * mix(0.75, 1.25, id);
		color = mix(color, color * vec3(0.55, 0.5, 0.5), smoothstep(0.35, 0.75, far.r * 1.6));
		gloss = 0.4 + 0.8 * id;
	}
	bent = normalize(bent);
	float open = COLOR.r;
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	vec4 there = b15_there(place);
	vec3 light = finale_light(place, bent, open, COLOR.gb * keyed, 0.12) + b15_light(place, bent, open);
	vec3 way = normalize(vec3(there.x, there.y, there.z) + vec3(0.0, 0.0001, 0.0));
	float glint = pow(max(dot(bent, normalize(view + way)), 0.0), 22.0) * there.w * gloss;
	// Between the plates of the ground it still burns.
	float ember = 1.0 - COLOR.a;
	float beat = 0.7 + 0.3 * sin(TIME * 0.9 + place.x * 1.7 + sin(place.z * 1.3) * 2.0);
	float hot = smoothstep(0.35, 0.95, ember + (wide - 0.5) * 0.5) * beat * fires;
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
	AO = open;
	AO_LIGHT_AFFECT = 0.5;
	EMISSION = color * light + b15_red(there.w) * glint * shine * open + mix(vec3(0.9, 0.05, 0.004), vec3(1.0, 0.28, 0.04), hot) * hot * 1.7;
}
