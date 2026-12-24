shader_type spatial;
// Everything small in the hold and forecastle, on one material. The colors come with the
// mesh from MobyHoldKit: COLOR.a is how much wood grain shows, UV roughness and metal,
// UV2 glow and which way the grain runs (0 along x, 1 along y, 2 along z).
uniform sampler2D planks : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
instance uniform float power = 1.0; // For flames.
varying vec3 at;
varying vec3 way;
varying float shade;

void vertex() {
	at = VERTEX;
	way = NORMAL;
	shade = 1.0;
}

void fragment() {
	float run = UV2.y;
	vec3 p = run < 0.5 ? at : (run < 1.5 ? at.yxz : at.zyx);
	vec3 n = abs(run < 0.5 ? way : (run < 1.5 ? way.yxz : way.zyx));
	vec2 across = vec2(p.x * 0.55, n.y > n.z ? p.z : p.y);
	vec3 old = texture(planks, across * vec2(1.0, 0.8) + vec2(0.13, 0.37)).rgb;
	float light = dot(old, vec3(0.34, 0.5, 0.16)) / 0.075;
	float fine = dot(texture(planks, across * vec2(2.7, 4.3) + 0.21).rgb, vec3(0.34, 0.5, 0.16)) / 0.075;
	vec3 color = COLOR.rgb;
	ALBEDO = color * mix(1.0, clamp(0.35 + 0.42 * light + 0.23 * fine, 0.25, 1.9), COLOR.a);
	ROUGHNESS = clamp(UV.x + (1.0 - clamp(fine, 0.0, 1.5)) * 0.12 * COLOR.a, 0.05, 1.0);
	METALLIC = UV.y;
	SPECULAR = 0.4;
	EMISSION = COLOR.rgb * UV2.x * power;
}
