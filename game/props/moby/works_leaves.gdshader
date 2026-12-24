shader_type spatial;
// Bible leaves in the pot. They bob in the oil, and shrivel from wax to brown fritters.

uniform float done = 0.0;
uniform float heat = 0.0;

varying float own;

void vertex() {
	own = INSTANCE_CUSTOM.x;
	float shrink = mix(1.0, 0.55, smoothstep(0.1, 1.0, done));
	float curl = smoothstep(0.2, 0.9, done);
	vec3 at = VERTEX * shrink;
	at.y += curl * (at.x * at.x * 5.0 - at.z * at.z * 3.0);
	float time = TIME * (1.2 + own);
	float toss = 0.15 + heat;
	at.y += (sin(time * 3.0 + own * 40.0) * 0.012 + sin(time * 5.3 + own * 17.0) * 0.006) * toss;
	at.x += sin(time * 0.9 + own * 23.0) * 0.02 * toss;
	at.z += cos(time * 0.8 + own * 31.0) * 0.02 * toss;
	VERTEX = at;
}

void fragment() {
	float cooked = clamp(done * 1.25 - own * 0.25, 0.0, 1.0);
	vec3 color = mix(vec3(0.76, 0.69, 0.51), vec3(0.42, 0.22, 0.07), smoothstep(0.0, 0.65, cooked));
	ALBEDO = mix(color, vec3(0.10, 0.045, 0.015), smoothstep(0.6, 1.0, cooked));
	ROUGHNESS = 0.4;
}
