shader_type spatial;
// Painted sheet metal that has stood in the desert: faded, streaked and rusting at the seams.
uniform vec3 paint : source_color = vec3(0.6, 0.2, 0.15);
uniform float wear : hint_range(0.0, 1.0) = 0.4;
uniform sampler2D rust : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D marks : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying vec3 way;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = abs(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz));
}

void fragment() {
	vec2 on = way.y > 0.7 ? world.xz : vec2(way.z > way.x ? world.x : world.z, -world.y);
	vec3 old = texture(rust, on * 0.6).rgb * vec3(4.2, 3.2, 2.6);
	vec3 a = texture(marks, on * 0.55).rgb;
	vec3 c = texture(marks, on * 1.7 + 0.31).rgb;
	// Rust starts in patches with ragged edges, and runs down from them.
	float worst = a.r * 0.72 + c.b * 0.28;
	float bare = smoothstep(1.0 - wear * 0.8, 1.06 - wear * 0.8, worst);
	float run = smoothstep(0.62, 1.0, c.g) * smoothstep(0.45, 0.85, a.r) * 0.6;
	float chalk = a.g * 0.6 + c.b * 0.4;
	vec3 faded = mix(paint, vec3(dot(paint, vec3(0.3, 0.55, 0.15))) * 1.25 + 0.02, 0.1 + chalk * 0.2) * (0.72 + chalk * 0.42);
	faded = mix(faded, old * 0.75, run);
	ALBEDO = mix(faded, old * (0.55 + c.b * 0.7), bare);
	ROUGHNESS = mix(0.5 + chalk * 0.15, 0.93, max(bare, run));
	METALLIC = 0.1;
	SPECULAR = 0.35;
}
