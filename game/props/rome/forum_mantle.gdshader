shader_type spatial;
render_mode cull_disabled;
// Caesar's mantle. The rents are cut out of it, with frayed and darkened edges.

const int RENTS = 14;
uniform vec4 rents[RENTS]; // Across and down in meters, half its length, and its lean.
uniform int shown = -1; // The rent being pointed at.
uniform vec2 size = vec2(1.7, 1.55);
uniform sampler2D weave : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

varying float fold;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	float loose = UV.y * UV.y;
	VERTEX.z += sin(TIME * 0.7 + UV.x * 5.0) * 0.012 * loose + sin(TIME * 1.3 + UV.x * 11.0) * 0.004 * loose;
}

void fragment() {
	vec2 at = UV * size;
	float edge = 1.0;
	float lit = 0.0;
	for (int i = 0; i < RENTS; i++) {
		vec4 rent = rents[i];
		if (rent.z <= 0.0) {
			continue;
		}
		vec2 p = at - rent.xy;
		p = vec2(p.x * cos(rent.w) + p.y * sin(rent.w), -p.x * sin(rent.w) + p.y * cos(rent.w));
		float along = clamp(abs(p.y) / rent.z, 0.0, 1.0);
		float open = rent.z * 0.26 * sqrt(1.0 - along) * (0.8 + 0.4 * sin(p.y * 210.0 + rent.x * 50.0));
		float d = max(abs(p.x) - open, abs(p.y) - rent.z);
		edge = min(edge, d);
		if (i == shown) {
			lit = smoothstep(0.03, 0.006, d);
		}
	}
	if (edge < 0.0 + 0.0025 * sin(at.y * 900.0 + at.x * 400.0)) {
		discard;
	}
	vec3 cloth = vec3(0.36, 0.022, 0.032) * (0.72 + 0.5 * texture(weave, at * 1.6).r);
	float border = smoothstep(0.004, 0.0, abs(at.y - size.y + 0.09) - 0.022) + smoothstep(0.004, 0.0, abs(at.y - size.y + 0.04) - 0.004);
	cloth = mix(cloth, vec3(0.42, 0.27, 0.08), clamp(border, 0.0, 1.0) * 0.8);
	// Dark about the rents, and running down from them.
	float dark = smoothstep(0.055, 0.0, edge) * 0.75;
	cloth *= 1.0 - dark;
	ALBEDO = cloth + vec3(0.5, 0.2, 0.08) * lit * 0.5;
	EMISSION = vec3(0.7, 0.22, 0.08) * lit * 0.25;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
