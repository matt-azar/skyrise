shader_type spatial;
render_mode unshaded, fog_disabled;
// A band of colored light as a prism spreads it, with bright or missing lines.

uniform vec4 lines[10]; // Place, width, strength; a positive strength adds light.
uniform float base = 1.0; // How bright the unbroken band is.
uniform float middle = 0.5; // Where the band is brightest.

vec3 hue(float x) {
	vec3 c = clamp(vec3(abs((1.0 - x) * 4.6 - 3.0) - 1.0, 2.0 - abs((1.0 - x) * 4.6 - 2.0), 2.0 - abs((1.0 - x) * 4.6 - 4.0)), 0.0, 1.0);
	return c * c * smoothstep(-0.02, 0.1, x) * smoothstep(1.02, 0.9, x);
}

void fragment() {
	float x = UV.x;
	float amount = base * exp(-pow((x - middle) * 2.2, 2.0));
	for (int i = 0; i < 10; i++) {
		float near = exp(-pow((x - lines[i].x) / max(lines[i].y, 0.0005), 2.0));
		amount = lines[i].z > 0.0 ? amount + near * lines[i].z : amount * (1.0 + near * lines[i].z);
	}
	float edge = smoothstep(0.0, 0.06, UV.y) * smoothstep(1.0, 0.94, UV.y);
	ALBEDO = pow(hue(x), vec3(1.4)) * amount * edge * (0.96 + 0.04 * sin(UV.y * 90.0));
}
