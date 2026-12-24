shader_type spatial;
render_mode cull_disabled;
// A thin copper sheet hanging by its top edge. `shake` sends waves down it.

uniform float shake = 0.0;

varying vec3 at;

float bend(vec2 p) {
	float down = clamp(0.95 - p.y, 0.0, 1.9);
	return shake * down * (sin(TIME * 31.0 - down * 7.0) * 0.045 + sin(TIME * 47.0 + p.x * 6.0 - down * 11.0) * 0.022);
}

void vertex() {
	at = VERTEX;
	float here = bend(VERTEX.xy);
	NORMAL = normalize(NORMAL + sign(NORMAL.z) * vec3(-(bend(VERTEX.xy + vec2(0.02, 0.0)) - here) / 0.02, -(bend(VERTEX.xy + vec2(0.0, 0.02)) - here) / 0.02, 0.0));
	VERTEX.z += here;
}

void fragment() {
	float dents = sin(at.x * 9.0 + sin(at.y * 5.0)) * sin(at.y * 7.0 + 1.3);
	ALBEDO = mix(vec3(0.45, 0.24, 0.14), vec3(0.19, 0.30, 0.25), smoothstep(0.35, 0.95, dents * 0.5 + 0.5) * 0.6);
	NORMAL = normalize(NORMAL + vec3(dents * 0.06, sin(at.x * 13.0) * 0.05, 0.0));
	METALLIC = 0.75;
	ROUGHNESS = 0.38 + dents * 0.1;
}
