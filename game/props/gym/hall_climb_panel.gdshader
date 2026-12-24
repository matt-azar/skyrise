shader_type spatial;
// Plywood panels of the climbing wall: flat paint, seams, and a grid of holes
// for bolts. UV is the place on the wall in meters, UV2 the place in the facet.

void fragment() {
	vec2 cell = UV / vec2(0.2, 0.2);
	cell.x += 0.5 * mod(floor(cell.y), 2.0);
	float d = length((fract(cell) - 0.5) * 0.2);
	float soft = fwidth(UV.x) + fwidth(UV.y);
	float hole = (1.0 - smoothstep(0.0055 - soft * 0.5, 0.0055 + soft * 0.5, d)) * (1.0 - smoothstep(0.006, 0.03, soft));
	vec3 edges = vec3(UV2, 1.0 - UV2.x - UV2.y);
	vec3 wide = fwidth(edges);
	vec3 near = edges / max(wide, vec3(0.0001));
	float seam = 1.0 - smoothstep(0.4, 1.5, min(near.x, min(near.y, near.z)));
	vec3 paint = COLOR.rgb;
	paint = mix(paint, paint * 0.72, seam * 0.7);
	ALBEDO = mix(paint, vec3(0.06, 0.07, 0.1), hole * 0.85);
	ROUGHNESS = 0.78;
}
