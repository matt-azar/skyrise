shader_type spatial;
// The leaves of the garden. The low sun shines through them. The points' red is how deep in the
// crown a spray is, green how high over the ground and blue its own tone.
render_mode unshaded, cull_disabled, world_vertex_coords, shadows_disabled;
#include "p86_day.gdshaderinc"

uniform sampler2D leaves : source_color, repeat_disable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float grown = 1.0; // Of the blossom on the bare tree.
uniform float blossom = 0.0;

varying vec3 at;
varying vec3 lit;
varying vec3 through;

void vertex() {
	VERTEX += windy(VERTEX, 0.10 + COLOR.g * 0.20, TIME) * (COLOR.g * 0.8 + 0.2);
	at = VERTEX;
	vec3 n = normalize(NORMAL);
	float open = COLOR.r;
	vec3 sun = finale_key_b_color.rgb;
	float facing = clamp(dot(n, finale_key_b.xyz) * 0.75 + 0.35, 0.0, 1.0);
	float reach = smoothstep(0.25, 0.95, open);
	lit = mix(finale_ground.rgb, finale_sky.rgb, n.y * 0.5 + 0.5) * open * open * 1.3 + sun * facing * reach * 0.62 + finale_key(finale_key_a, finale_key_a_color.rgb, at, n, 0.4) * open * 0.6;
	vec3 view = normalize(at - CAMERA_POSITION_WORLD);
	through = sun * reach * (0.12 + 0.85 * pow(max(dot(view, finale_key_b.xyz), 0.0), 3.0));
}

void fragment() {
	vec4 leaf = texture(leaves, UV);
	vec2 dots = vec2(textureSize(leaves, 0)) * fwidth(UV);
	float far = max(0.0, log2(max(dots.x, dots.y)));
	float alpha = leaf.a * (1.0 + far * 0.28);
	if (blossom > 0.5) {
		vec2 from = fract(UV * 2.0) - 0.5;
		// It opens from the foot of the tree to its crown, and each spray from its middle.
		float open = clamp(grown * 2.4 - COLOR.g * 0.9 - COLOR.b * 0.5, 0.0, 1.0);
		alpha *= step(length(from), open * 0.75);
		vec3 card = cross(dFdx(at), dFdy(at)); // One seen from its edge would only be a streak.
		vec3 view = at - CAMERA_POSITION_WORLD;
		alpha *= smoothstep(0.10, 0.30, abs(dot(card, view)) / max(length(card) * length(view), 1e-9));
	}
	vec3 color = leaf.rgb * tint.rgb * mix(mix(vec3(0.62, 0.86, 0.72), vec3(1.02, 1.05, 0.72), COLOR.b), vec3(0.66, 0.60, 1.02) * mix(0.82, 1.08, COLOR.b), blossom);
	vec3 glows = color * mix(vec3(1.7, 1.7, 0.7), vec3(1.05, 0.80, 1.05), blossom);
	ALBEDO = color * lit + glows * through;
	ALPHA = alpha;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
}
