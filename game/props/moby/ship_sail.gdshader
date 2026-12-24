shader_type spatial;
render_mode cull_disabled;
// Set sails: patched cloth that lets the dusk through and stirs a little.

uniform sampler2D cloth : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stitches : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float wind = 1.0;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * (sin(world.y * 2.1 + world.z * 1.3 + TIME * 1.1) * 0.012 + sin(world.z * 4.3 - TIME * 1.9) * 0.005) * wind;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec3 canvas = texture(cloth, UV * 0.25).rgb * COLOR.rgb;
	ALBEDO = canvas;
	NORMAL_MAP = texture(stitches, UV * 0.25).xyz;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	BACKLIGHT = vec3(0.42, 0.39, 0.33) * canvas;
	EMISSION = canvas * vec3(0.030, 0.038, 0.050); // The windows' light, coming through.
}
