shader_type spatial;
// Wet footprints. INSTANCE_CUSTOM.r is when each was made, against `now`.
render_mode shadows_disabled, depth_draw_never;

uniform sampler2D foot : filter_linear_mipmap;
uniform float now = 0.0;
uniform float dry = 60.0;

varying flat float age;
varying flat float mirror;

void vertex() {
	age = (now - INSTANCE_CUSTOM.r) / dry;
	mirror = INSTANCE_CUSTOM.g;
	if (age < 0.0 || age > 1.0) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	float shape = texture(foot, vec2(mix(UV.x, 1.0 - UV.x, mirror), UV.y)).r;
	ALBEDO = vec3(0.30, 0.36, 0.36);
	ROUGHNESS = 0.02;
	SPECULAR = 1.0;
	// Dries from the edges inward.
	ALPHA = smoothstep(age * 0.9, age * 0.9 + 0.25, shape) * 0.42 * (1.0 - smoothstep(0.55, 1.0, age));
}
