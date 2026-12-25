shader_type spatial;
render_mode cull_back;
// One of Specimen 9's eyes: dark and wet, with a ring that shows where it looks.

uniform vec3 look = vec3(0.0, 0.0, 1.0);
uniform float wide = 0.5; // How open the ring is.

varying vec3 on;

void vertex() {
	on = normalize(VERTEX);
}

void fragment() {
	float off = acos(clamp(dot(normalize(on), normalize(look)), -1.0, 1.0));
	float ring = smoothstep(wide - 0.12, wide, off) * (1.0 - smoothstep(wide + 0.06, wide + 0.26, off));
	ALBEDO = vec3(0.012, 0.009, 0.018) + vec3(0.085, 0.05, 0.13) * ring;
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	float spark = smoothstep(0.91, 0.935, dot(NORMAL, normalize(vec3(-0.38, 0.55, 0.74))));
	float small = smoothstep(0.985, 0.992, dot(NORMAL, normalize(vec3(0.4, -0.3, 0.86))));
	EMISSION = vec3(0.95, 0.95, 1.0) * (spark * 0.9 + small * 0.35) + vec3(0.2, 0.15, 0.36) * ring * 0.1;
}
