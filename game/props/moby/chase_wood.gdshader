shader_type spatial;
// The whaleboat, her gear, and everything else in the chase that isn't sea or whale.
// Vertex color is paint, and its alpha is roughness.
render_mode cull_disabled;

uniform sampler2D grain : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float wet = 0.0;
uniform float grained = 1.0;
uniform float glow = 0.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float swim = 0.0; // A shark's tail, in radians
uniform float flutter = 0.0; // A flag's
uniform bool beats = false; // Birds: INSTANCE_CUSTOM is wing angle, and how folded they are

void vertex() {
	if (beats) {
		float out_ = max(abs(VERTEX.x) - 0.03, 0.0);
		float a = INSTANCE_CUSTOM.x;
		float fold = INSTANCE_CUSTOM.y;
		float side = sign(VERTEX.x);
		float elbow = max(out_ - 0.26, 0.0);
		VERTEX.y += sin(a) * out_ * 0.95 - sin(a - 0.9) * elbow * 0.75 * step(0.0, 1.0);
		VERTEX.x -= side * (1.0 - cos(a)) * out_ * 0.6 + side * out_ * fold * 0.86;
		VERTEX.z += fold * out_ * 0.42;
	}
	if (swim != 0.0) {
		float d = VERTEX.z + 1.6;
		VERTEX.x += sin(swim - d * 1.5) * d * d * 0.028;
	}
	if (flutter != 0.0) {
		VERTEX.x += sin(flutter - VERTEX.z * 7.0) * VERTEX.z * 0.16;
		VERTEX.y -= VERTEX.z * VERTEX.z * 0.08;
	}
}

void fragment() {
	float g = texture(grain, UV * vec2(1.6, 0.42)).r;
	vec3 c = COLOR.rgb * tint * mix(1.0, g * 1.32, grained);
	ALBEDO = c * mix(1.0, 0.62, wet);
	ROUGHNESS = mix(COLOR.a, COLOR.a * 0.42, wet);
	SPECULAR = 0.45;
	EMISSION = c * glow;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
