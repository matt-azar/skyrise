shader_type spatial;
render_mode world_vertex_coords;
// Loose nuts and bolts. They lie where the crew dropped them until the field takes them up.

uniform float lift = 0.0;
uniform float clock = 0.0;
uniform vec3 middle = vec3(-9.0, 204.0, -8.6);
uniform vec4 paint : source_color = vec4(0.6, 0.61, 0.6, 1.0);

void vertex() {
	vec3 home = MODEL_MATRIX[3].xyz;
	vec4 own = INSTANCE_CUSTOM;
	float up = smoothstep(own.x * 0.35, own.x * 0.35 + 0.5, lift);
	vec3 from = home - middle;
	float swing = up * sin(clock * (0.05 + own.y * 0.06) + own.z * 6.28) * 0.8;
	mat2 around = mat2(vec2(cos(swing), sin(swing)), vec2(-sin(swing), cos(swing)));
	vec3 there = middle + vec3((around * from.xz).x, from.y, (around * from.xz).y);
	there.y += up * (0.9 + own.w * 3.1 + 0.18 * sin(clock * (0.4 + own.z) + own.x * 6.28));
	float turn = up * clock * (0.4 + own.y * 1.5) + 0.0;
	vec3 axis = normalize(own.xyz - 0.45);
	vec3 part = VERTEX - home;
	float c = cos(turn), s = sin(turn);
	VERTEX = there + part * c + cross(axis, part) * s + axis * dot(axis, part) * (1.0 - c);
	NORMAL = NORMAL * c + cross(axis, NORMAL) * s + axis * dot(axis, NORMAL) * (1.0 - c);
}

void fragment() {
	ALBEDO = paint.rgb;
	METALLIC = 0.75;
	ROUGHNESS = 0.42;
}
