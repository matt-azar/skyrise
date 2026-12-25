shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Rain or snow falling again and again in a small space.

uniform float high = 0.4;
uniform float speed = 1.0;
uniform vec3 tint : source_color = vec3(0.7, 0.78, 0.82);

void vertex() {
	float down = fract(TIME * speed * (0.8 + 0.4 * INSTANCE_CUSTOM.x) + INSTANCE_CUSTOM.y);
	VERTEX.y += (1.0 - down) * high;
	VERTEX.x += sin(TIME * 2.0 + INSTANCE_CUSTOM.y * 40.0) * 0.02 * INSTANCE_CUSTOM.z;
}

void fragment() {
	ALBEDO = tint;
}
