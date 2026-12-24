shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Fireflies, each a small glow that turns to the eye. They stay in the jar until `loose` says otherwise.
uniform float loose = 0.0; // 0 in the jar, 1 all over the garden.
uniform vec3 reach = vec3(4.4, 1.3, 3.8);
uniform vec3 middle = vec3(1.4, 1.2, -0.4);
varying float shine;

void vertex() {
	vec4 luck = INSTANCE_CUSTOM;
	float t = TIME * (0.25 + 0.2 * luck.w);
	vec3 drift = vec3(sin(t + luck.x * 40.0) + 0.5 * sin(t * 2.3 + luck.y * 30.0), sin(t * 1.3 + luck.z * 50.0), cos(t * 0.9 + luck.y * 60.0) + 0.5 * cos(t * 2.1 + luck.x * 20.0));
	vec3 inside = vec3(0.0, 0.075, 0.0) + drift * vec3(0.018, 0.035, 0.018);
	vec3 outside = middle + (luck.xyz * 2.0 - 1.0) * reach * 0.8 + drift * vec3(0.5, 0.25, 0.5);
	float gone = smoothstep(luck.w * 0.6, luck.w * 0.6 + 0.4, loose); // One after another
	vec3 place = mix(inside, outside, gone);
	place.y += sin(gone * PI) * 0.4;
	float beat = sin(TIME * (1.4 + luck.x) + luck.y * 80.0);
	shine = smoothstep(0.1, 0.9, beat) + 0.06;
	float size = mix(0.012, 0.045, gone) * (0.6 + 0.6 * shine);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX * vec4(place, 1.0));
	VERTEX *= size;
}

void fragment() {
	float far = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.75, 1.0, 0.35) * shine * (exp(-far * far * 5.0) * 0.7 + smoothstep(0.3, 0.1, far) * 1.8) * step(far, 1.0);
}
