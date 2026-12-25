shader_type spatial;
// The stones of light: discs of gold and pearl that lie on the water, one for each instance.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;

uniform vec3 gold : source_color = vec3(1.0, 0.68, 0.28);
uniform vec3 pearl : source_color = vec3(0.85, 0.93, 1.0);

varying vec4 state; // How far it is laid, how warm from a foot, and its own chance.

void vertex() {
	state = INSTANCE_CUSTOM;
}

float line(float d, float w, float px) {
	return smoothstep(w + px, w - px * 0.3, abs(d)) * clamp(w / px * 1.6, 0.0, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p) * 1.35;
	float a = atan(p.x, p.y);
	float px = fwidth(r) + 0.001;
	float laid = state.x;
	float grown = smoothstep(0.0, 1.0, laid);
	float shown = smoothstep(grown * 1.4 + 0.02, grown * 1.4 - 0.15, r) * step(0.001, laid);
	float turn = a + TIME * 0.05 * (state.z > 0.5 ? 1.0 : -1.0);
	float rays = pow(abs(cos(turn * 6.0)), 8.0);
	float body = smoothstep(1.0, 0.97, r);
	float sheen = 0.5 + 0.5 * sin(r * 9.0 + a * 2.0 + TIME * 0.5 + state.z * 20.0);
	vec3 color = mix(pearl, gold, 0.35 + 0.4 * sheen) * body * (0.16 + 0.16 * exp(-r * 2.5));
	color += gold * (line(r - 0.97, 0.022, px) * 1.2 + line(r - 0.86, 0.008, px) * 0.8 + line(r - 0.36, 0.012, px) * 0.9);
	color += gold * rays * smoothstep(0.86, 0.2, r) * smoothstep(0.12, 0.38, r) * 0.45;
	color += mix(gold, vec3(1.0), 0.6) * exp(-r * r * 22.0) * 0.5;
	color += mix(gold, pearl, 0.5) * exp(-max(r - 0.97, 0.0) * 9.0) * smoothstep(1.35, 1.0, r) * step(0.97, r) * 0.16;
	color *= 1.05 + 0.08 * sin(TIME * 0.9 + state.z * 40.0) + state.y * 2.1;
	float fresh = smoothstep(0.0, 0.5, laid) * (1.0 - smoothstep(0.5, 1.0, laid));
	ALBEDO = color * (1.0 + fresh * 2.5);
	ALPHA = clamp(shown, 0.0, 1.0);
}
