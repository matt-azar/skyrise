shader_type spatial;
render_mode unshaded, shadows_disabled;
// The clock of light: spokes with a bright end that drift off and come back.

uniform float away = 0.0;

varying float tip;

void vertex() {
	float seed = fract(float(INSTANCE_ID) * 0.618);
	tip = smoothstep(0.03, 0.05, VERTEX.z);
	VERTEX.xy *= 1.0 + 2.2 * tip;
	VERTEX.z += away * (0.25 + 0.75 * seed);
	VERTEX.x += away * 0.25 * sin(TIME * 0.9 + seed * 30.0);
	VERTEX.y += away * 0.25 * cos(TIME * 0.7 + seed * 50.0);
}

void fragment() {
	ALBEDO = mix(vec3(0.34, 0.28, 0.55), vec3(1.0, 0.95, 1.0), tip) * 1.2;
}
