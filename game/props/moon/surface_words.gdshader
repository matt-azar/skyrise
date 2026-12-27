shader_type spatial;
// Words, numbers and the station's mark, painted on what stands outside. UV2 is their place on the stencil.
render_mode depth_draw_never;

uniform float day = 1.0;
uniform sampler2D stencil : filter_linear_mipmap_anisotropic, repeat_disable;

varying vec3 way;

void vertex() {
	way = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	ALBEDO = pow(clamp(COLOR.rgb, 0.0, 1.0), vec3(2.2));
	ALPHA = smoothstep(0.25, 0.65, texture(stencil, UV2).r); // Fully covered: sunlit white would shine through even a little.
	ROUGHNESS = 0.7;
	EMISSION = ALBEDO * vec3(0.42, 0.405, 0.37) * day * (0.41 - 0.31 * normalize(way).y);
}
