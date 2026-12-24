shader_type spatial;
render_mode cull_back, depth_draw_opaque;
// Black water in a stone bowl. Each entry of `rings` is a place, when it began and how strong.

uniform vec4 rings[8];
uniform float now = 0.0;
varying vec2 spot;

float height(vec2 at) {
	float h = 0.0;
	for (int i = 0; i < 8; i++) {
		float age = now - rings[i].z;
		if (rings[i].w <= 0.0 || age < 0.0 || age > 3.0) { continue; }
		float away = length(at - rings[i].xy);
		float front = away - age * 0.22;
		h += rings[i].w * sin(front * 95.0) * exp(-front * front * 260.0) * exp(-age * 1.5);
	}
	return h;
}

void vertex() { spot = VERTEX.xz; }

void fragment() {
	vec2 e = vec2(0.004, 0.0);
	float h = height(spot);
	vec2 slope = vec2(height(spot + e.xy) - h, height(spot + e.yx) - h) / e.x * 0.012;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(-slope.x, 1.0, -slope.y, 0.0)).xyz);
	ALBEDO = vec3(0.012, 0.02, 0.024) + vec3(0.25, 0.3, 0.3) * max(h, 0.0) * 0.35;
	ROUGHNESS = 0.04;
	SPECULAR = 0.8;
}
