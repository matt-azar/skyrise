shader_type spatial;
// The thread that is seen with the eyes shut. UV.x is meters along it, UV.y from -1 to 1 across. The mesh has the
// middle line, NORMAL is the way it runs, and UV2.x is 0 for the glow on the ground and 1 for the thread itself.
render_mode unshaded, blend_add, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled, cull_disabled;

uniform float shut = 0.0;
uniform float here = 0.0; // How far along it the player is.
uniform vec3 color : source_color = vec3(1.0, 0.70, 0.28);
uniform float bright = 1.0;

varying float far;
varying float kind;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 to = CAMERA_POSITION_WORLD - at;
	far = length(to);
	kind = UV2.x;
	vec3 side = normalize(cross(NORMAL, kind > 0.5 ? to : vec3(0.0, 1.0, 0.0)) + vec3(1e-12));
	float wide = kind > 0.5 ? 0.045 + far * 0.0035 : 0.62;
	at += side * UV.y * wide;
	at.y += kind * (0.05 + 0.02 * sin(UV.x * 2.2 + TIME * 1.3));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	float across = abs(UV.y);
	float runs = 0.5 + 0.5 * sin(UV.x * 1.9 - TIME * 3.4);
	float bead = pow(0.5 + 0.5 * sin(UV.x * 7.3 - TIME * 2.1 + sin(UV.x * 1.7) * 2.0), 10.0);
	float near = exp(-far * 0.055) + 0.10 * exp(-far * 0.012);
	float behind = smoothstep(-9.0, -1.0, UV.x - here); // It fades where the player has been.
	float light;
	if (kind > 0.5) {
		light = (exp(-across * across * 14.0) * 1.8 + exp(-across * 3.5) * 0.35) * (0.8 + 0.45 * runs + 1.2 * bead) * (near * 1.5 + 0.06);
	} else {
		light = pow(abs(1.0 - across), 2.0) * 0.13 * (0.7 + 0.5 * runs) * near;
	}
	ALBEDO = mix(color, vec3(1.0, 0.92, 0.72), kind * exp(-across * 5.0)) * light * bright * 2.3;
	ALPHA = clamp(shut * mix(0.35, 1.0, behind), 0.0, 1.0);
}
