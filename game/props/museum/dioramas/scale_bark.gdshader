shader_type spatial;
// The diamond leaf scars of a scale tree.
varying vec3 place;

void vertex() {
	place = VERTEX;
}

float scar(vec2 at) {
	vec2 cell = abs(fract(at) - 0.5);
	return cell.x + cell.y;
}

void fragment() {
	vec2 at = vec2(atan(place.x, place.z) / TAU * 14.0, place.y * 7.0);
	float d = min(scar(at), scar(at + 0.5));
	float groove = smoothstep(0.36, 0.5, d);
	float pit = 1.0 - smoothstep(0.04, 0.09, d);
	ALBEDO = mix(vec3(0.17, 0.15, 0.09), vec3(0.035, 0.035, 0.022), max(groove, pit * 0.8));
	ALBEDO *= 0.8 + 0.4 * fract(sin(dot(floor(at * 2.0), vec2(12.9, 78.2))) * 43758.5);
	ROUGHNESS = 0.75;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0.0, (d - 0.3) * 1.3, 0.0, 0.0)).xyz);
}
