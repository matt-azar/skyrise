shader_type spatial;
// A portrait whose painted eyes slide to one side. Only the irises seem to
// move, because the pull fades out before the lids.
render_mode depth_draw_opaque;

uniform sampler2D canvas : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 eyes = vec4(0.4, 0.3, 0.6, 0.3); // Left x and y, right x and y.
uniform float shape = 0.8; // Width over height.
uniform vec2 gaze = vec2(0.0); // From -1 to 1.

vec2 pull(vec2 uv, vec2 eye, float apart) {
	vec2 away = (uv - eye) / vec2(apart * 0.24, apart * 0.13 * shape);
	return gaze * vec2(apart * 0.07, apart * 0.025 * shape) * smoothstep(1.0, 0.25, length(away));
}

void fragment() {
	float apart = eyes.z - eyes.x;
	vec2 at = UV - pull(UV, eyes.xy, apart) - pull(UV, eyes.zw, apart);
	ALBEDO = texture(canvas, at).rgb;
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
}
