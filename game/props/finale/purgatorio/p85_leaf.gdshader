shader_type spatial;
// Sprays of leaves and blossom, lit through by the low sun. One card for each, folded along its twig.
render_mode cull_disabled, alpha_to_coverage;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p85_sun.gdshaderinc"
#include "p85_leaf.gdshaderinc"
#include "p85_bend.gdshaderinc"

uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tilts : filter_linear_mipmap, repeat_disable;
uniform float larger = 1.0; // For the plain ones far away, of which there are fewer.
uniform float glow = 1.0; // How much light comes through.
uniform float grow = 9.0; // Leaves whose time is later than this are not out yet.
uniform float ends = 99.0; // When blossom falls.
uniform float sway = 1.0;
uniform float bare = 0.0; // The part of the leaves that has gone.
uniform mat4 hinge = mat4(1.0); // Where the bough that bends stands, if these are its leaves.

varying vec3 at;
varying vec3 facing;
varying vec3 across;
varying vec3 along;
varying vec2 cell_uv;
varying flat vec4 mine; // Openness, tone, and whether it is blossom.
varying float sun_there; // On Low the sun is asked for at the corners alone.

void vertex() {
	int cell = int(INSTANCE_CUSTOM.x + 0.5);
	vec4 box = CELLS[cell];
	float out_ = smoothstep(0.0, 0.05, grow - INSTANCE_CUSTOM.w) * smoothstep(0.0, 0.03, ends - INSTANCE_CUSTOM.w * 0.08);
	out_ *= smoothstep(bare - 0.12, bare, fract(INSTANCE_CUSTOM.z * 7.31) + 0.0001);
	cell_uv = (vec2(float(cell % 4), float(cell / 4)) + mix(box.xy, box.zw, UV)) * 0.25;
	vec3 p = VERTEX * vec3(box.z - box.x, box.w - box.y, box.w - box.y) * larger * out_;
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	// The wind comes over in slow swells, and each spray shivers by itself.
	float swell = sin(TIME * 0.55 + origin.x * 0.16 + origin.z * 0.21) * 0.5 + 0.5;
	float own = INSTANCE_CUSTOM.z * 6.28;
	float reach = VERTEX.y * VERTEX.y * sway;
	p.z += reach * (sin(TIME * 1.3 + own) * 0.045 + sin(TIME * 4.1 + own * 3.0) * 0.018 * swell);
	p.x += reach * (sin(TIME * 1.1 + own * 2.0) * 0.040 + sin(TIME * 5.3 + own) * 0.012 * swell);
	VERTEX = p;
	at = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	mat3 turned = mat3(MODEL_MATRIX);
	facing = normalize(turned * NORMAL);
	across = normalize(turned * vec3(1.0, 0.0, 0.0));
	along = normalize(turned * vec3(0.0, 1.0, 0.0));
	if (arch != 0.0) {
		mat4 back = inverse(hinge);
		vec2 turn;
		float foot = (back * vec4(origin, 1.0)).z; // A spray turns as one, with the wood it stands on.
		vec3 q = (back * vec4(at, 1.0)).xyz;
		vec3 there = bend_down(vec3(0.0, 0.0, foot), turn);
		at = (hinge * vec4(there + bend_way(q - vec3(0.0, 0.0, foot), turn), 1.0)).xyz;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
		mat3 bent = mat3(hinge) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, turn.x, turn.y), vec3(0.0, -turn.y, turn.x)) * mat3(back);
		facing = normalize(bent * facing);
		across = normalize(bent * across);
		along = normalize(bent * along);
	}
	mine = vec4(INSTANCE_CUSTOM.y, INSTANCE_CUSTOM.z, cell == 3 || cell == 7 ? 1.0 : 0.0, 0.0);
	sun_there = finale_detail < 0.25 ? sunlight(at, 0.10, 0) : 0.0;
}

void fragment() {
	vec4 paint = texture(leaves, cell_uv);
	float size = length(fwidth(cell_uv)) * 2048.0;
	ALPHA = clamp(paint.a * (1.0 + clamp(size - 1.0, 0.0, 6.0) * 0.22), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = cell_uv * 2048.0;
	bool low_ = finale_detail < 0.25;
	if (low_ && ALPHA < 0.2) { // Most of a card is empty.
		discard;
	}
	vec4 tilt = texture(tilts, cell_uv);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec2 lean = (tilt.rg * 2.0 - 1.0) * 1.1;
	vec3 n = normalize(facing + across * lean.x - along * lean.y);
	float front = sign(dot(facing, view));
	n *= front; // Toward the eye.
	vec3 color = paint.rgb * mix(0.72, 1.28, mine.y);
	color = mix(color, color * vec3(1.35, 1.05, 0.55), smoothstep(0.80, 1.0, fract(mine.y * 5.7)) * 0.6 * (1.0 - mine.z)); // Some turn yellow.
	float open = mine.x;
	float seen = low_ ? sun_there : sunlight(at, 0.10, 0);
	float onto = dot(n, sun_way);
	vec3 sun = finale_key_a_color.rgb * seen;
	vec3 around = mix(finale_ground.rgb, finale_sky.rgb, n.y * 0.5 + 0.5) * open * open;
	vec3 light = color * (around + sun * max(onto, 0.0) * 0.85 + finale_key_b_color.rgb * max(dot(n, finale_key_b.xyz), 0.0) * open);
	// Light through the leaf is yellower, and strongest when looking toward the sun.
	vec3 through = mix(pow(abs(color), vec3(0.75)) * vec3(1.25, 1.18, 0.30), color * vec3(1.05, 0.95, 0.85), mine.z);
	float toward = pow(clamp(dot(-view, sun_way), 0.0, 1.0), 3.0);
	light += through * sun * max(-onto * 0.8 + 0.2, 0.0) * tilt.b * glow * (0.55 + 0.9 * toward);
	// Even in the shade some of it comes through.
	light += through * finale_key_a_color.rgb * (0.05 + 0.07 * mine.z * (glow - 1.0)) * open * open * (1.0 + toward);
	float glint = pow(max(dot(n, normalize(view + sun_way)), 0.0), 26.0) * (1.0 - mine.z);
	light += finale_key_a_color.rgb * vec3(1.0, 0.95, 0.85) * glint * seen * 0.13;
	ALBEDO = color * 0.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.7;
	SPECULAR = 0.1;
	EMISSION = light;
	AO = open;
	AO_LIGHT_AFFECT = 0.6;
}
