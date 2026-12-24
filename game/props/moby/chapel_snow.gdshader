shader_type spatial;
// Snow going by outside the tall windows. Each flake keeps to its own fall.
render_mode unshaded, shadows_disabled, cull_disabled;

uniform vec3 room = vec3(17.0, 9.6, 1.5);
uniform float storm = 0.1;

varying float fade;

void vertex() {
	vec3 own = INSTANCE_CUSTOM.xyz;
	float t = TIME * mix(0.5, 1.4, INSTANCE_CUSTOM.w);
	vec3 at;
	// Dividing by whole crossings keeps the motion smooth where it starts over.
	at.y = fract(own.y - t * 0.13) * room.y;
	at.x = (fract(own.x + t * 0.022 + sin(TIME * 0.9 + own.z * 20.0) * 0.004) - 0.5) * room.x;
	at.z = (own.z - 0.5) * room.z + sin(t * 1.7 + own.x * 30.0) * 0.12;
	vec4 seen = VIEW_MATRIX * MODEL_MATRIX * vec4(at, 1.0);
	seen.xy += VERTEX.xy * mix(0.6, 1.5, own.x);
	POSITION = PROJECTION_MATRIX * seen;
	VERTEX = seen.xyz;
	fade = 0.55 + 0.45 * own.z;
}

void fragment() {
	if (length(UV - 0.5) > 0.5) {
		discard;
	}
	ALBEDO = vec3(0.60, 0.68, 0.80) * fade;
}
