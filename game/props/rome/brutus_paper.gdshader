shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// A letter in the dark. The ink can only be read where `gleam` falls on it.
uniform sampler2D page : source_color, filter_linear_mipmap_anisotropic;
uniform vec2 gleam_at = vec2(0.5);
uniform float gleam = 0.0;
uniform float read = 0.0; // How far down the page has been read, which stays a little clearer.

void fragment() {
	vec4 seen = texture(page, UV);
	if (seen.a < 0.4) {
		discard;
	}
	float near = exp(-dot((UV - gleam_at) * vec2(1.3, 2.6), (UV - gleam_at) * vec2(1.3, 2.6)) * 3.2) * gleam;
	float kept = 0.16 * smoothstep(read + 0.06, read - 0.06, UV.y) * step(0.01, read);
	ALBEDO = seen.rgb * vec3(0.45, 0.5, 0.62);
	EMISSION = seen.rgb * (vec3(0.022, 0.028, 0.045) + vec3(0.9, 0.95, 1.0) * near * 0.95 + vec3(0.8, 0.9, 1.1) * kept);
	ROUGHNESS = 0.9;
}
