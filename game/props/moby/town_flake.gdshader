shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Snow that falls by itself. Each flake starts at its own place in the box `space`.
uniform vec3 space = vec3(4.0, 3.8, 10.0);

void vertex() {
	vec3 own = INSTANCE_CUSTOM.xyz;
	float speed = 0.35 + INSTANCE_CUSTOM.w * 0.25;
	vec3 at = own * space;
	at.y = mod(at.y - TIME * speed, space.y);
	at.x += sin(TIME * 0.7 + own.z * 40.0) * 0.12;
	at.z += cos(TIME * 0.5 + own.x * 40.0) * 0.12;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX * vec4(at, 1.0));
}

void fragment() {
	if (length(UV - 0.5) > 0.5) {
		discard;
	}
	ALBEDO = vec3(0.34, 0.4, 0.48);
}
