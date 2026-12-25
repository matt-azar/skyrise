shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Turns sums from xray_solid into the same kind of picture as art/textures/hospital_xray.

uniform sampler2D blank : filter_linear;

float grain(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
}

void fragment() {
	vec3 sums = vec3(0.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			sums += texture(TEXTURE, UV + vec2(float(x), float(y)) * TEXTURE_PIXEL_SIZE * 0.7).rgb / 9.0;
		}
	}
	float thick = sums.r * 1.5 + max(sums.b - sums.g, 0.0) * 2.6;
	thick = 5.4 * (1.0 - exp(-thick / 3.6)) * (1.0 + grain(UV * 91.0) * 0.07) + abs(grain(UV * 37.0)) * 0.03;
	float marks = texture(blank, UV).r;
	bool strip = UV.y > 0.9 && UV.x < 0.6;
	COLOR = vec4(vec3(strip ? marks : max(sqrt(clamp(thick / 6.0, 0.0, 1.0)), marks)), 1.0);
}
