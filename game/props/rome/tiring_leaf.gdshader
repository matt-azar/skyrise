shader_type spatial;
render_mode cull_disabled;
// A leaf of the prompt-book. It lies flat to the right at 0 and to the left at 1, and bends on the way.
uniform sampler2D front : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D back : source_color, filter_linear_mipmap_anisotropic;
uniform float turn : hint_range(0.0, 1.0) = 0.0;
uniform float wide = 0.27;
uniform float glow = 0.16;

vec2 bent(float along) {
	float lift = sin(turn * PI);
	vec2 at = vec2(0.0);
	for (int i = 0; i < 12; i++) { // Follow the paper out from the spine.
		float t = (float(i) + 0.5) / 12.0 * along;
		float angle = turn * PI + lift * (0.9 - 1.8 * t) * -0.9 + (1.0 - lift) * 0.5 * exp(-t * 7.0) * (turn < 0.5 ? 1.0 : -1.0);
		at += vec2(cos(angle), sin(angle)) * wide * along / 12.0;
	}
	return at;
}

void vertex() {
	vec2 at = bent(UV.x);
	vec2 near = bent(max(UV.x - 0.03, 0.0)) - bent(min(UV.x + 0.03, 1.0));
	VERTEX.x = at.x;
	VERTEX.y = at.y;
	NORMAL = normalize(vec3(near.y, -near.x, 0.0));
	TANGENT = vec3(1.0, 0.0, 0.0);
}

void fragment() {
	vec3 paper = FRONT_FACING ? texture(front, UV).rgb : texture(back, vec2(1.0 - UV.x, UV.y)).rgb;
	ALBEDO = paper;
	ROUGHNESS = 0.85;
	EMISSION = paper * glow;
}
