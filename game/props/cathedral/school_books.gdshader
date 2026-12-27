shader_type spatial;
// Rows of old books drawn as one mesh. Each copy has its leather in its color. In
// its custom data: how many painted bands, how worn, and whether it has a title.

uniform vec3 gilt : source_color = vec3(0.78, 0.6, 0.28);
uniform vec3 paper : source_color = vec3(0.70, 0.62, 0.45);
uniform bool banded = false; // The bands are in the mesh, at 0.14, 0.36, 0.58 and 0.8.

varying flat vec3 leather;
varying flat vec3 kind;

void vertex() {
	leather = COLOR.rgb;
	kind = INSTANCE_CUSTOM.xyz;
}

void fragment() {
	// UV.x is 0 to 1 across the spine, 2 on a board, and from 3 on the leaves.
	vec3 color = leather;
	float shine = 0.0;
	if (UV.x < 1.5 && banded) {
		float near = 1.0;
		near = min(near, abs(UV.y - 0.14));
		near = min(near, abs(UV.y - 0.36));
		near = min(near, abs(UV.y - 0.58));
		near = min(near, abs(UV.y - 0.8));
		float seen = 1.0 - clamp(fwidth(UV.y) * 60.0, 0.0, 1.0);
		float rule = step(0.036, near) * step(near, 0.05) * step(0.25, kind.y);
		float label = step(0.4, kind.z) * step(0.63, UV.y) * step(UV.y, 0.75);
		color = mix(color, color * 0.45 + vec3(0.03, 0.0, 0.0), label);
		float letters = label * step(abs(UV.y - 0.69), 0.022) * step(abs(UV.x - 0.5), 0.3) * step(0.4, fract(UV.x * 9.0 + kind.x * 7.0));
		shine = max(rule, letters) * seen;
		color = mix(color, gilt, shine * (1.0 - kind.y * 0.5));
		color *= 1.0 + step(near, 0.012) * 0.3 - step(0.022, near) * step(near, 0.034) * 0.35;
	} else if (UV.x < 1.5) {
		float bands = 3.0 + floor(kind.x * 3.0);
		float along = UV.y * bands;
		float edge = abs(fract(along) - 0.5) * 2.0;
		float seen = 1.0 - clamp(fwidth(along) * 3.0, 0.0, 1.0);
		color *= 1.0 + seen * (smoothstep(0.82, 0.9, edge) * 0.35 - smoothstep(0.7, 0.8, edge) * (1.0 - smoothstep(0.8, 0.86, edge)) * 0.45);
		float title = step(0.4, kind.z) * step(floor(along), bands - 1.5) * step(bands - 2.5, floor(along)) * step(edge, 0.55) * step(abs(UV.x - 0.5), 0.36);
		shine = title * seen * (0.4 + 0.6 * step(0.45, fract(UV.x * 7.0 + floor(fract(along) * 6.0) * 0.37)));
		color = mix(color, gilt, shine * (1.0 - kind.y * 0.6));
		color *= 1.0 - 0.55 * pow(abs(UV.x - 0.5) * 2.0, 5.0);
		color = mix(color, color * 1.5 + 0.03, kind.y * smoothstep(0.93, 1.0, UV.y));
	} else if (UV.x > 2.5) {
		float leaf = fract(sin(floor((UV.x - 3.0) * 26.0) * 91.7 + kind.y * 40.0) * 437.5);
		color = paper * (0.72 + 0.28 * leaf) * (0.85 + 0.15 * kind.y);
	}
	ALBEDO = color;
	ROUGHNESS = mix(0.72, 0.4, shine);
	METALLIC = shine * 0.5;
}
