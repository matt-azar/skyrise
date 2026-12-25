shader_type spatial;
// The player's hand, with the last of the seven marks across its palm.
render_mode unshaded, shadows_disabled, fog_disabled;

uniform float white = 0.0; // Within the fire, rather than before it.
uniform float mark = 1.0;
uniform float gone = 0.0; // The mark lifts off as it goes.
uniform vec3 at = vec3(0.0); // Where the mark is on the mesh.

varying vec3 own;
varying vec3 facing;

void vertex() {
	own = VERTEX;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	float edge = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float open = mix(0.45, 1.0, COLOR.r);
	vec3 skin = mix(vec3(0.46, 0.20, 0.11), vec3(0.86, 0.60, 0.44), open);
	float flicker = 0.85 + 0.15 * sin(TIME * 11.0) * sin(TIME * 7.0);
	vec3 fire = skin * (vec3(0.10, 0.07, 0.09) + vec3(2.4, 0.95, 0.30) * clamp(n.x * 0.5 + 0.45, 0.0, 1.0) * flicker) + vec3(2.2, 0.8, 0.15) * pow(abs(edge), 3.0);
	vec3 pale = skin * (1.0 + 0.5 * n.y) * vec3(1.35, 1.2, 1.0) + vec3(0.9, 0.75, 0.5) * pow(abs(edge), 2.0);
	ALBEDO = mix(fire, pale, white);
	vec3 off = own - at;
	float line = smoothstep(0.0045, 0.001, abs(off.z + off.x * 0.35)) * smoothstep(0.034, 0.024, abs(off.x));
	ALBEDO += vec3(3.5, 2.6, 1.4) * line * mark * (1.0 - gone);
}
