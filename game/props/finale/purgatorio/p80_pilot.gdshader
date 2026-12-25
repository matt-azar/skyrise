shader_type spatial;
// The angel's boat, seen from afar: white light in the shape of wings.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform float strength = 1.0;

varying float up;

void vertex() {
	up = VERTEX.y;
}

void fragment() {
	// The mast is thinner than a dot, so its normal can come to nothing and its color run below 0.
	vec3 out_of = NORMAL / max(length(NORMAL), 0.001);
	float rim = pow(clamp(1.0 - abs(dot(out_of, normalize(VIEW))), 0.0, 1.0), 1.5);
	vec3 white = mix(vec3(1.0, 0.93, 0.82), vec3(1.0), smoothstep(0.5, 4.0, up));
	ALBEDO = white * (0.7 + 1.0 * rim + 0.7 * smoothstep(1.0, 5.0, up)) * mix(0.35, 1.0, clamp(COLOR.r, 0.0, 1.0)) * strength;
}
