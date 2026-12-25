shader_type spatial;
// The sky seen from the bottom of the shaft of rock, behind the stars: night, with the first of the morning in it.
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

uniform float dawn = 0.0;

varying vec3 at;

float grain(vec3 p) {
	return fract(sin(dot(floor(p), vec3(127.1, 311.7, 74.7))) * 43758.55);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 way = normalize(at - CAMERA_POSITION_WORLD);
	vec3 low = mix(vec3(0.010, 0.022, 0.055), vec3(0.022, 0.040, 0.095), dawn);
	vec3 high = vec3(0.004, 0.010, 0.032);
	vec3 color = mix(low, high, smoothstep(0.55, 1.0, way.y));
	// Dust of stars too small to have a name.
	vec3 q = at * 3.1;
	float bright = grain(q);
	vec3 in_ = fract(q) - 0.5;
	float band = exp(-pow(abs(dot(at.xz - MODEL_MATRIX[3].xz, vec2(0.8, 0.6)) * 0.3), 2.0));
	color += vec3(0.75, 0.82, 1.0) * step(0.965 - 0.05 * band, bright) * smoothstep(0.35, 0.05, length(in_)) * 0.30 * fract(bright * 713.0);
	color += vec3(0.035, 0.04, 0.055) * band;
	ALBEDO = color;
}
