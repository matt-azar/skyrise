shader_type spatial;
// The same thread when the sun is up: a seam of gold in the stone, for eyes that are open.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;

uniform float strength = 0.0;

varying float kind;

void vertex() {
	kind = UV2.x;
	vec3 side = normalize(cross(NORMAL, vec3(0.0, 1.0, 0.0)) + vec3(1e-12));
	float wander = 0.05 * sin(UV.x * 3.1) + 0.03 * sin(UV.x * 7.7 + 1.0);
	VERTEX += side * (UV.y * 0.07 + wander);
	VERTEX.y += 0.03;
}

void fragment() {
	if (kind > 0.5) {
		discard;
	}
	// It runs like a crack: thick and thin, with little turns.
	float bend = 0.22 * sin(UV.x * 17.0) + 0.16 * sin(UV.x * 31.0 + 2.0) + 0.10 * sin(UV.x * 67.0);
	float wide = 0.26 + 0.14 * sin(UV.x * 4.3) + 0.08 * sin(UV.x * 23.0);
	float across = clamp(1.0 - abs(UV.y - bend) / wide, 0.0, 1.0);
	float glint = pow(0.5 + 0.5 * sin(UV.x * 5.0 - TIME * 1.1), 6.0);
	ALBEDO = mix(vec3(0.42, 0.17, 0.02), vec3(0.95, 0.56, 0.12), across) * (0.8 + 1.8 * glint);
	ALPHA = strength * smoothstep(0.0, 0.35, across);
}
