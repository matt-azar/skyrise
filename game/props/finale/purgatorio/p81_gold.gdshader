shader_type spatial;
// The same thread when the sun is up: a seam of gold in the stone, for eyes that are open.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;

uniform float strength = 0.0;

varying float kind;

void vertex() {
	kind = UV2.x;
	vec3 side = normalize(cross(NORMAL, vec3(0.0, 1.0, 0.0)));
	float wander = 0.05 * sin(UV.x * 3.1) + 0.03 * sin(UV.x * 7.7 + 1.0);
	VERTEX += side * (UV.y * (0.035 + 0.018 * sin(UV.x * 4.3)) + wander);
	VERTEX.y += 0.03;
}

void fragment() {
	if (kind > 0.5) {
		discard;
	}
	float across = 1.0 - abs(UV.y);
	float glint = pow(0.5 + 0.5 * sin(UV.x * 5.0 - TIME * 1.1), 6.0);
	ALBEDO = mix(vec3(0.62, 0.36, 0.10), vec3(1.0, 0.80, 0.42), across) * (0.7 + 1.6 * glint);
	ALPHA = strength * smoothstep(0.0, 0.5, across) * 0.9;
}
