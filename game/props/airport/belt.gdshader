shader_type spatial;
// Moving rubber. UV is meters across and along; `gone` is how far it has run.
// kind 0: a walkway's ribbed pallets. 1: a carousel's overlapping scales. 2: a handrail.

uniform int kind = 0;
uniform float gone = 0.0;
uniform float width = 1.0;

float line(float at, float wide) {
	float soft = fwidth(at);
	return 1.0 - smoothstep(wide - soft, wide + soft, abs(at));
}

void fragment() {
	vec2 at = vec2(UV.x, UV.y - gone);
	vec3 color = vec3(0.045);
	float rough = 0.7;
	float seen = 1.0 - smoothstep(0.004, 0.012, fwidth(at.x));
	if (kind == 0) {
		float rib = abs(fract(at.x / 0.017) - 0.5) * 2.0;
		color = mix(vec3(0.17), mix(vec3(0.05), vec3(0.30), smoothstep(0.3, 0.7, rib)), seen);
		float pallet = fract(at.y / 0.4);
		color *= mix(1.0, 0.25, line((pallet - 0.5) * 0.4, 0.004));
		float edge = min(at.x, width - at.x);
		color = mix(color, vec3(0.75, 0.52, 0.03), 1.0 - smoothstep(0.028, 0.03, edge));
		rough = 0.5;
	} else if (kind == 1) {
		float middle = at.x - width * 0.5;
		float bow = at.y + middle * middle * 0.55;
		float scale = fract(bow / 0.36);
		color = vec3(0.05) + vec3(0.055) * scale;
		color *= mix(0.25, 1.0, smoothstep(0.0, 0.035, scale));
		color += vec3(0.05) * smoothstep(0.955, 0.985, scale);
		rough = 0.62;
	} else {
		float mark = fract(at.y / 1.9);
		color = vec3(0.028) + vec3(0.02) * smoothstep(0.01, 0.0, abs(mark - 0.5));
		color += vec3(0.3) * step(abs(mark - 0.5), 0.004) * step(abs(UV.x - width * 0.5), 0.02);
		rough = 0.42;
	}
	ALBEDO = color;
	ROUGHNESS = rough;
}
