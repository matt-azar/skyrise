shader_type spatial;
// Colored water in a show globe with a lamp behind it. A new color sinks and curls
// through the old one as `mixed` goes from 0 to 1.

uniform vec3 water : source_color = vec3(0.05, 0.15, 0.8);
uniform vec3 added : source_color = vec3(0.05, 0.15, 0.8);
uniform float mixed = 1.0;
uniform float level = 0.3;
uniform float top = 0.3;

varying vec3 at;

float curl(vec3 p) {
	return sin(p.x * 23.0 + 3.0 * sin(p.y * 17.0 - TIME * 0.9)) * cos(p.z * 21.0 + 2.0 * sin(p.y * 13.0 + TIME * 0.6));
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float front = (top - at.y) / top; // 0 at the top.
	float busy = 4.0 * mixed * (1.0 - mixed);
	float sunk = smoothstep(-0.25, 0.25, mixed * 1.5 - 0.25 - front + 0.3 * busy * curl(at));
	vec3 color = mix(water, added, clamp(sunk, 0.0, 1.0));
	float full = 1.0 - smoothstep(level - 0.001, level + 0.001, at.y);
	color = mix(mix(color, vec3(1.0), 0.75) * 0.4, color, full);
	float hot = exp(-pow((1.0 - face) * 1.6, 2.0));
	ALBEDO = color * 0.3;
	EMISSION = color * (0.12 + 0.85 * hot) + vec3(1.0, 0.85, 0.6) * pow(face, 14.0) * 0.12 * full;
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
}
