shader_type spatial;
// A painted portrait whose eyes slide toward whoever looks. Each eye's little
// patch of paint is pushed sideways, most at its middle.
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 eyes = vec4(-1.0); // Two centers on the picture.
uniform vec2 reach = vec2(0.03, 0.014);
instance uniform vec2 gaze = vec2(0.0);

vec2 push(vec2 uv, vec2 eye) {
	float r = length((uv - eye) / reach);
	float w = max(0.0, 1.0 - r * r);
	return -gaze * reach * vec2(0.42, 0.3) * w * w * step(0.0, eye.x);
}

void fragment() {
	vec2 uv = UV + push(UV, eyes.xy) + push(UV, eyes.zw);
	vec3 paint = texture(picture, uv).rgb;
	ALBEDO = paint * 0.92;
	EMISSION = paint * 0.05;
	ROUGHNESS = 0.62;
	SPECULAR = 0.3;
}
