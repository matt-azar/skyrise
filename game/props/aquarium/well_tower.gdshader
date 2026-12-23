shader_type spatial;
// Lit windows, far down in the dark. Eyes need time to find them.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

uniform float seen = 0.0;
uniform int dark = -1; // The window that has gone out.
uniform float dark_amount = 0.0;

varying vec4 light;
varying float away;

void vertex() {
	light = INSTANCE_CUSTOM;
	if (INSTANCE_ID == dark) {
		light.rgb *= 1.0 - dark_amount;
	}
	light.rgb *= 0.88 + 0.12 * sin(TIME * (0.3 + light.a) + light.a * 90.0);
	if (light.a > 1.5) { // The lamp at the tip.
		light.rgb *= smoothstep(0.55, 1.0, sin(TIME * 1.25));
	}
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	away = distance(world, CAMERA_POSITION_WORLD);
}

void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float shape = (1.0 - smoothstep(0.35, 1.0, p.x)) * (1.0 - smoothstep(0.35, 1.0, p.y));
	ALBEDO = light.rgb * shape * seen * exp(-away * 0.028);
}
