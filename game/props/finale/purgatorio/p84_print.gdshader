shader_type spatial;
// A footprint in the dust, a little darker than what lies around it.
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled;

varying float left;

void vertex() {
	left = INSTANCE_CUSTOM.r;
	VERTEX.y += 0.0;
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 2.0 * left, UV.y * 2.0 - 1.0);
	float sole = length(vec2((p.x - 0.05 + p.y * 0.10) / 0.62, (p.y + 0.34) / 0.60));
	float heel = length(vec2(p.x / 0.44, (p.y - 0.62) / 0.33));
	float arch = length(vec2((p.x - 0.14) / 0.34, (p.y - 0.2) / 0.5));
	float inside = max(max(smoothstep(1.0, 0.86, sole), smoothstep(1.0, 0.84, heel)), smoothstep(1.0, 0.7, arch) * 0.7);
	float wall = max(smoothstep(0.62, 0.95, sole) * smoothstep(1.02, 0.95, sole), smoothstep(0.62, 0.95, heel) * smoothstep(1.02, 0.95, heel));
	float far = smoothstep(16.0, 8.0, distance(CAMERA_POSITION_WORLD, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
	ALBEDO = vec3(1.0 - (inside * 0.34 + wall * 0.26 * smoothstep(-0.6, 0.6, p.x * left)) * far);
}
