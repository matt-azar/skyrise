shader_type spatial;
render_mode cull_disabled;
// Plaster bandage wound round something, only as far as `wound`. See children_cast.gd.

uniform sampler2D ink : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float wound = 1.0;
uniform float winds = 6.0;
uniform vec2 size = vec2(0.3, 0.2);

void fragment() {
	float along = UV.y * winds + UV.x;
	if (along > wound * (winds + 1.05)) {
		discard;
	}
	float turn = fract(along);
	vec2 cloth = UV * size * 420.0;
	float weave = 0.5 + 0.25 * (sin(cloth.x * 6.283) + sin(cloth.y * 6.283));
	float edge = smoothstep(0.0, 0.09, turn) * smoothstep(1.0, 0.985, turn);
	float cloud = 0.5 + 0.5 * sin(UV.x * 19.0 + sin(UV.y * 11.0) * 2.0);
	vec3 plaster = vec3(0.86, 0.83, 0.75) * (0.93 + 0.05 * weave + 0.03 * cloud) * mix(0.74, 1.0, edge);
	vec4 mark = texture(ink, UV);
	ALBEDO = mix(plaster, mark.rgb, mark.a);
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, (1.0 - edge) * -0.6, 0.0, 0.0)).xyz);
}
