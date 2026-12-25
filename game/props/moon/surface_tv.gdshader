shader_type spatial;
// The television on the Earth set: a gray picture that rolls now and then.
render_mode unshaded;

uniform sampler2D picture : source_color, filter_linear;
uniform float on = 1.0;

float luck(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec2 bent = uv - 0.5;
	uv += bent * dot(bent, bent) * 0.10;
	float roll = smoothstep(0.90, 1.0, fract(TIME * 0.07));
	uv.y = fract(uv.y + roll);
	uv.x += 0.012 * sin(uv.y * 40.0 + TIME * 9.0) * roll;
	float gray = texture(picture, uv).r;
	gray = gray * 1.15 + (luck(floor(uv * vec2(260.0, 200.0)) + floor(TIME * 24.0)) - 0.5) * 0.16;
	gray *= 0.86 + 0.14 * sin(uv.y * 620.0);
	float edge = smoothstep(0.5, 0.44, max(abs(bent.x), abs(bent.y)));
	ALBEDO = mix(vec3(0.022, 0.026, 0.025), vec3(0.74, 0.86, 1.0) * max(gray, 0.0) * edge, on);
}
