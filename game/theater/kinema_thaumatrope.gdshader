shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// A card with a bird on one side and a cage on the other, or both at once.

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;
uniform float both = 0.0; // The eye has given up telling them apart.
uniform float flutter = 0.0; // Which side is showing just now, 0 or 1.
uniform float card = 1.0; // 1 for the real card, 0 for what the eye makes of it.

vec3 side(vec2 at, float which) {
	return texture(sheet, vec2((at.x + which) * 0.5, at.y)).rgb;
}

void fragment() {
	vec2 place = UV * 2.0 - 1.0;
	float far = length(place);
	float soft = fwidth(far);
	vec3 bird = side(UV, 0.0);
	vec3 cage = side(UV, 1.0);
	vec3 color;
	float body = 1.0 - smoothstep(0.985 - soft, 0.985 + soft, far);
	if (card > 0.5) {
		color = FRONT_FACING ? bird : side(vec2(UV.x, 1.0 - UV.y), 1.0);
	} else {
		vec3 joined = mix((bird + cage) * 0.5, min(bird, cage), 0.55);
		color = mix(mix(bird, cage, flutter), joined, both);
		body *= mix(1.0, 0.93 - 0.35 * pow(abs(place.y), 3.0), both); // Edge on, it lets the room through.
	}
	ALBEDO = color * vec3(0.95, 0.88, 0.76);
	EMISSION = ALBEDO * 0.12;
	ROUGHNESS = 0.85;
	ALPHA = body;
}
