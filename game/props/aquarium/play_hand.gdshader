shader_type spatial;
// A hand laid on the glass of the kelp tank, lit by the green water. The fingers bend as the
// hand's points are marked by tools/assets/aquarium_pool.py: UV.x is how far past the knuckles.

uniform vec4 lift = vec4(0.0); // How far each finger is off the glass.
uniform vec3 water : source_color = vec3(0.35, 0.62, 0.4);
uniform float cloth = 0.0;

void vertex() {
	float beyond = UV.x * 0.1;
	if (beyond > 0.0) {
		int which = clamp(int(UV.y * 4.0 + 0.5) - 1, 0, 3);
		float bend = -lift[which] * 9.0;
		bend = abs(bend) < 0.05 ? 0.05 : bend;
		float turn = bend * beyond;
		float c = cos(turn);
		float s = sin(turn);
		VERTEX = vec3(VERTEX.x, VERTEX.y * c - (1.0 - c) / bend, VERTEX.z + beyond - s / bend - VERTEX.y * s);
		NORMAL = vec3(NORMAL.x, NORMAL.y * c + NORMAL.z * s, NORMAL.z * c - NORMAL.y * s);
	}
}

void fragment() {
	vec3 base = COLOR.rgb * COLOR.rgb * 2.0;
	ALBEDO = base;
	ROUGHNESS = mix(0.55, 0.9, cloth);
	SPECULAR = 0.3;
	// The tank is the lamp: it shines around the edges of the hand.
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	EMISSION = base * water * (0.16 + 0.9 * edge);
}
