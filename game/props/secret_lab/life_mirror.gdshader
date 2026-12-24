shader_type spatial;
render_mode cull_back;
// A sheet of polished steel. It shows a soft picture of the habitat, and where
// Specimen 9 stands, worked out rather than drawn again. It does not show anyone else.

uniform vec3 guest = vec3(0.0, 0.0, 1.0); // Across, height of its middle, and distance in front
uniform vec2 wide = vec2(0.17, 0.24);
uniform float there = 1.0;
uniform float flash = 0.0;

varying vec3 on;
varying vec3 eye;

void vertex() {
	on = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

float spot(vec2 at, vec2 middle, float size) {
	return 1.0 - smoothstep(size * 0.8, size * 1.15, length(at - middle));
}

void fragment() {
	vec3 way = normalize(on - eye);
	way.z = -way.z;
	float bend = 0.02 * sin(on.y * 23.0) + 0.012 * sin(on.x * 31.0);
	way.x += bend;
	float up = on.y + way.y * 2.6 / max(way.z, 0.2);
	vec3 seen = mix(vec3(0.2, 0.24, 0.13), vec3(0.6, 0.57, 0.46), smoothstep(-0.06, 0.12, up));
	seen = mix(seen, vec3(0.78, 0.76, 0.68), smoothstep(0.9, 1.6, up));
	vec2 at = (on + way * guest.z / max(way.z, 0.15)).xy - guest.xy;
	at /= wide;
	float body = 1.0 - smoothstep(0.9, 1.12, length(at * vec2(1.0 + 0.35 * at.y, 1.0)));
	body *= there;
	vec3 fur = mix(vec3(0.85, 0.75, 0.6), vec3(0.5, 0.42, 0.55), smoothstep(-0.05, 0.25, at.y));
	seen = mix(seen, fur, body * 0.92);
	float eyes = max(spot(at, vec2(0.0, 0.5), 0.17), max(spot(at, vec2(-0.45, 0.36), 0.14), spot(at, vec2(0.45, 0.36), 0.14)));
	seen = mix(seen, vec3(0.02), eyes * body);
	seen += vec3(0.7, 0.6, 1.0) * flash * body * (0.4 + 0.6 * spot(fract(at * 2.5), vec2(0.5), 0.2));
	ALBEDO = seen * 0.72;
	METALLIC = 0.0;
	ROUGHNESS = 0.3;
	SPECULAR = 0.6;
	EMISSION = seen * 0.12;
}
