shader_type spatial;
// A leaf of parchment that bends as it turns. The mesh is flat: x from 0 at the fold to 1 at the edge, z from
// -0.5 to 0.5. `turn` 0 lies on the right with its front up, 1 on the left with its back up.
render_mode cull_disabled;

uniform sampler2D front : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D back : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 front_part = vec2(0.0, 1.0); // Where the page is across its picture
uniform vec2 back_part = vec2(0.0, 1.0);
uniform float has_front = 0.0;
uniform float has_back = 0.0;
uniform vec2 page = vec2(0.2, 0.3);
uniform vec2 heaps = vec2(0.02, 0.02); // Height of the leaves on the left and on the right
uniform float turn = 0.0;
uniform float glow = 0.3;
uniform vec3 plain : source_color = vec3(0.84, 0.78, 0.64);

const int STEPS = 14;

float angle_at(float along) {
	return PI * smoothstep(0.0, 1.0, clamp(turn * 1.45 - 0.45 * along, 0.0, 1.0));
}

void vertex() {
	float along = VERTEX.x;
	vec2 at = vec2(0.0);
	for (int i = 0; i < STEPS; i++) {
		float a = angle_at((float(i) + 0.5) / float(STEPS) * along);
		at += vec2(cos(a), sin(a)) * along / float(STEPS);
	}
	float a = angle_at(along);
	float heap = mix(heaps.y, heaps.x, turn);
	float bulge = page.x * 0.035;
	float rest = heap * (1.0 - exp(-9.0 * along)) + bulge * sin(along * PI);
	float slope = (heap * 9.0 * exp(-9.0 * along) + bulge * PI * cos(along * PI)) / page.x;
	float side = cos(a);
	VERTEX = vec3(at.x * page.x, at.y * page.x + rest, VERTEX.z * page.y);
	NORMAL = normalize(vec3(-sin(a) - slope * abs(side), side, 0.0));
	TANGENT = vec3(0.0, 0.0, 1.0);
	UV = vec2(along, UV.y);
}

void fragment() {
	float blank = 1.0 - (FRONT_FACING ? has_front : has_back);
	vec2 part = FRONT_FACING ? front_part : back_part;
	float across = FRONT_FACING ? UV.x : 1.0 - UV.x;
	vec2 at = vec2(mix(part.x, part.y, across), UV.y);
	vec3 seen = mix(FRONT_FACING ? texture(front, at).rgb : texture(back, at).rgb, plain, blank);
	seen *= mix(0.42, 1.0, smoothstep(0.0, 0.09, UV.x)); // Into the fold
	ALBEDO = seen;
	EMISSION = seen * glow;
	ROUGHNESS = 0.72;
	SPECULAR = 0.25;
}
