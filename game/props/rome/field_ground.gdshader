shader_type spatial;
// The ground at Philippi: withered grass, worn to earth where the armies walked, with wheel
// ruts and puddles. `worn` is painted from above by tools/rome/field_models.py.

uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D worn : filter_linear_mipmap, repeat_disable;

varying vec2 plan;

void vertex() {
	plan = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	TANGENT = normalize(vec3(1.0, -NORMAL.x / max(NORMAL.y, 0.1), 0.0));
	BINORMAL = normalize(cross(NORMAL, TANGENT));
}

void fragment() {
	vec2 at = (plan + vec2(8.0, 15.0)) / vec2(28.0, 30.0);
	vec3 marks = texture(worn, at).rgb;
	vec3 green = texture(grass, plan * 0.5).rgb * vec3(0.66, 0.68, 0.44);
	vec3 brown = texture(earth, plan * 0.42).rgb * vec3(0.72, 0.64, 0.56);
	float bare = smoothstep(0.35, 0.65, marks.r + (dot(green, vec3(0.33)) - 0.25) * 0.6);
	vec3 color = mix(green, brown, bare);
	float rut = marks.g * mix(0.35, 1.0, bare);
	color *= 1.0 - rut * 0.55;
	float wet = smoothstep(0.35, 0.8, marks.b);
	color *= 1.0 - wet * 0.5;
	ALBEDO = color;
	ROUGHNESS = mix(0.96, 0.12, wet);
	SPECULAR = mix(0.3, 0.6, wet);
	vec2 dot_size = vec2(1.5 / 1120.0, 1.5 / 1200.0);
	vec2 lip = vec2(texture(worn, at + vec2(dot_size.x, 0.0)).g - texture(worn, at - vec2(dot_size.x, 0.0)).g,
			texture(worn, at + vec2(0.0, dot_size.y)).g - texture(worn, at - vec2(0.0, dot_size.y)).g);
	vec3 bumps = mix(texture(grass_bumps, plan * 0.5).rgb, texture(earth_bumps, plan * 0.42).rgb, bare);
	bumps.rg += vec2(lip.x, -lip.y) * 0.45;
	NORMAL_MAP = mix(clamp(bumps, 0.0, 1.0), vec3(0.5, 0.5, 1.0), wet);
}
